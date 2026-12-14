#!/usr/bin/env bash
# Run a share of the test cases one after another and keep every case's
# results. Used by the GitHub workflow (.github/workflows/tests.yml), which
# splits the suite across several machines ("shards").
#   Tests/ci/run-shard.sh cases <shard> <shards>        # list this shard's cases
#   Tests/ci/run-shard.sh plan [shards]                 # the split, with predicted minutes
#                                                       # (default: SHARDS in tests.yml)
#   Tests/ci/run-shard.sh run <shard> <shards> [case] [test]
#   Tests/ci/run-shard.sh summary                       # Markdown summary so far
#   Tests/ci/run-shard.sh times <job log>               # each case's seconds, from a run's log
# Cases are the files in Tests/cases/, shared out by the seconds each took in
# the cloud (Tests/ci/case-seconds.txt) so the shards finish at about the same
# time; a new case file is picked up automatically, estimated from its number
# of tests. Refresh case-seconds.txt with `times` (see the file's header).
# With [case], shard 1 runs only that case (and [test]); other shards run nothing.
# run-headless.sh empties Tests/results at the start of every case, so after
# each case its results are copied to $RADTEST_OUT (default Tests/results-all),
# with that case's output in <case>.out. Exit code 0 = no case failed.
set -uo pipefail
CI=$(cd "$(dirname "$0")" && pwd)
TESTS=$(cd "$CI/.." && pwd)
OUT=${RADTEST_OUT:-$TESTS/results-all}

SECONDS_FILE=$CI/case-seconds.txt
SETUP_MINUTES=3 # each shard's machine: checkout, restoring the cached build, setup

weights() { # "<seconds> <case> [estimated]" for every case file, longest first
  for f in "$TESTS"/cases/*.scd; do
    echo "$(grep -c '~radTest\.(' "$f") $(basename "$f" .scd)"
  done | awk -v secs="$SECONDS_FILE" '
    BEGIN { while ((getline l < secs) > 0) {
              if (l ~ /^[ \t]*(#|$)/) continue
              split(l, a, " "); known[a[1]] = a[2] } }
    { tests[$2] = ($1 > 0 ? $1 : 1); order[++k] = $2 }
    END { # average seconds per test, over the cases that have a measured time
          for (c in tests) if (c in known) { t += known[c]; n += tests[c] }
          avg = (n > 0 ? t / n : 30)
          for (i = 1; i <= k; i++) { c = order[i]
            if (c in known) print known[c], c
            else printf "%d %s estimated\n", tests[c] * avg + 0.5, c } }' |
    sort -k1,1nr -k2,2
}

split_cases() { # shards: "<shard> <seconds> <case> [estimated]", greedy: longest case to the lightest shard
  weights | awk -v n="$1" '
    { best = 1; for (i = 2; i <= n; i++) if (load[i] < load[best]) best = i
      load[best] += $1; print best, $0 }'
}

cases_for() { # shard shards
  split_cases "$2" | awk -v shard="$1" '$1 == shard { print $3 }'
}

plan() { # shards: each shard's cases and predicted minutes (tests plus setup)
  split_cases "$1" | awk -v n="$1" -v setup="$SETUP_MINUTES" '
    { load[$1] += $2; list[$1] = list[$1] " " $3 ($4 == "estimated" ? "(est.)" : ""); total += $2 }
    END { for (i = 1; i <= n; i++) {
            m = load[i] / 60 + setup; if (m > worst) worst = m
            printf "shard %2d: %5.1f min (%4.1f tests + %d setup):%s\n", i, m, load[i] / 60, setup, list[i] }
          printf "%d shards: about %.0f minutes for the run (the slowest shard), plus the build job;", n, worst
          printf " %.0f minutes of tests in all\n", total / 60 }'
}

case_times() { # job log (gh run view <id> --log): "<case> <seconds>" from the "=== case" lines' timestamps
  awk -F '\t' '
    function secs(s,   h) { # hh:mm:ss.f of an ISO timestamp, in seconds (the next day if it went back)
      match(s, /T[0-9][0-9]:[0-9][0-9]:[0-9.]+Z/); if (!RSTART) return -1
      h = substr(s, RSTART + 1, RLENGTH - 2)
      return substr(h, 1, 2) * 3600 + substr(h, 4, 2) * 60 + substr(h, 7) }
    { line = $3; t = secs(line); if (t < 0) next
      if (t < last[$1]) day[$1] += 86400; last[$1] = t; t += day[$1]
      ended = (line ~ /=== case / || line ~ /RADTEST SHARD (passed|FAILED)/)
      if (ended && cur[$1] != "") printf "%s %d\n", cur[$1], t - start[$1] + 0.5
      if (line ~ /=== case /) { c = line; sub(/.*=== case /, "", c); sub(/[ \r].*/, "", c); cur[$1] = c; start[$1] = t }
      else if (ended) cur[$1] = "" }' "$1" | sort
}

summary() {
  local f n st total
  echo "### Radicles tests${RADTEST_TITLE:+, $RADTEST_TITLE}"
  echo
  if ! ls "$OUT"/*.out >/dev/null 2>&1; then
    echo "No case ran (or none finished): see the job log."; return
  fi
  echo "| result | tests |"; echo "|---|---|"
  for st in pass updated known skipped fail error; do
    total=0
    for f in "$OUT"/*.out; do
      n=$(sed -n "/^RADTEST SUMMARY/,\$s/^  $st: \([0-9][0-9]*\)\$/\1/p" "$f" | head -1)
      total=$((total + ${n:-0}))
    done
    [ "$total" -gt 0 ] && echo "| $st | $total |"
  done
  echo
  echo "Cases: $(for f in "$OUT"/*.out; do basename "$f" .out; done | tr '\n' ' ')"
  if [ -s "$OUT/failed-cases.txt" ]; then
    echo; echo "**Failed:**"; echo; echo '```'
    for f in "$OUT"/*.out; do
      sed -n -E '/^RADTEST SUMMARY/,$ { /^  FAILED /p; }; /^RADTEST \[[0-9]+\/[0-9]+\] ERROR /p' "$f"
    done
    sed 's/^/  case did not finish: /' "$OUT/no-summary.txt" 2>/dev/null
    echo '```'
    echo; echo "Logs, and .actual.txt files next to changed snapshots, are in this run's results artifact."
  fi
}

case "${1:-}" in
  cases) cases_for "$2" "$3" ;;
  plan) plan "${2:-$(sed -n 's/^ *SHARDS: *\([0-9][0-9]*\).*/\1/p' "$TESTS/../.github/workflows/tests.yml" | head -1)}" ;;
  times) case_times "$2" ;;
  summary) summary ;;
  run)
    shard=$2; shards=$3; only_case=${4:-}; only_test=${5:-}
    if [ -n "$only_case" ]; then
      [ "$shard" = 1 ] && cases=("$only_case") || cases=()
    else
      mapfile -t cases < <(cases_for "$shard" "$shards")
    fi
    rm -rf "$OUT"; mkdir -p "$OUT"; : > "$OUT/failed-cases.txt"
    echo "RADTEST SHARD $shard/$shards: ${cases[*]:-(nothing to run)}"
    for c in "${cases[@]}"; do
      if [ ! -f "$TESTS/cases/$c.scd" ]; then
        echo "RADTEST no such case: Tests/cases/$c.scd"; echo "$c" >> "$OUT/failed-cases.txt"; continue
      fi
      echo; echo "=== case $c"
      "$CI/run-headless.sh" check "$c" ${only_test:+"$only_test"} 2>&1 | tee "$OUT/$c.out"
      status=${PIPESTATUS[0]}
      [ -d "$TESTS/results" ] && cp -R "$TESTS/results/." "$OUT/"
      if ! grep -q '^RADTEST SUMMARY' "$OUT/$c.out"; then
        echo "$c" >> "$OUT/no-summary.txt"; status=1
      fi
      [ "$status" -ne 0 ] && echo "$c" >> "$OUT/failed-cases.txt"
    done
    echo
    if [ -s "$OUT/failed-cases.txt" ]; then
      echo "RADTEST SHARD FAILED cases: $(tr '\n' ' ' < "$OUT/failed-cases.txt")"; exit 1
    fi
    echo "RADTEST SHARD passed"
    ;;
  *) sed -n '2,18p' "$0"; exit 2 ;;
esac
