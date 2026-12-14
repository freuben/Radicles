#!/usr/bin/env bash
# Run the Radicles tests from a terminal: the cloud workspace (Linux, headless)
# or a Mac (Claude Code, or by hand).
#   Tests/ci/run-headless.sh [check|update] [case] [test]
# Linux: starts JACK with its dummy driver if needed; GUI tests are skipped.
# Mac: uses the SuperCollider app's sclang (or $SCLANG); no JACK; GUI tests run
# and briefly open windows. Each test runs in its own sclang with a muted
# server on port $RADTEST_PORT (default 57150), so a SuperCollider session
# already open isn't touched.
# Two runs at once are fine from two different checkouts (worktrees) with
# different ports, e.g. RADTEST_PORT=57160 for the second: each run kills only
# its own port's server. Never two runs in the SAME checkout: they share its
# Tests/results folder, which is deleted at the start.
# Two runs at once also share RadiclesLibs: library-files, library-presets and
# preset-libraries make and remove its RadTestLib, handout-3-fx writes to its
# UserLib. Those cases must not overlap in two runs.
# Prints a diff for each snapshot that changed. Exit code 0 = all passed.
#
# The classes tested are this script's own folder's. On a Mac it writes a
# language configuration for that: the user's sclang_conf.yaml with its
# Radicles include path (the one ending in /Radicles, or holding
# Classes/Radicles/Radicles.sc) replaced by this folder, every other path kept;
# a temporary file, removed at the end, passed to sclang and to each test's
# child sclang. So testing a worktree is just running its own script with its
# own RADTEST_PORT. RADTEST_CONF, when set, is used instead. On Linux (the
# cloud) sclang's own configuration is used, as before.
#   RADTEST_USER_CONF  the configuration to start from (default: the user's)
#   RADTEST_DRYRUN=1   print the configuration that would be used and stop
# It refuses to run from a folder under RadiclesStable (the stable version).
set -uo pipefail
TESTS=$(cd "$(dirname "$0")/.." && pwd)
RAD=$(cd "$TESTS/.." && pwd)
# Tests never run from the stable version (checked before anything is deleted).
for dir in "$RAD" "$(cd "$RAD" && pwd -P)"; do
  case "/$dir/" in
    */RadiclesStable/*)
      echo "This is the stable version ($RAD): tests never run from it. Use the dev checkout or a worktree." >&2
      exit 3 ;;
  esac
done
# This folder's own language configuration (Mac, or RADTEST_USER_CONF given).
if [ -z "${RADTEST_CONF:-}" ]; then
  if [ -n "${RADTEST_USER_CONF:-}" ]; then
    userconf=$RADTEST_USER_CONF
  elif [ "$(uname)" = "Darwin" ]; then
    userconf="$HOME/Library/Application Support/SuperCollider/sclang_conf.yaml"
  else
    userconf=
  fi
  if [ -n "$userconf" ]; then
    if [ ! -f "$userconf" ]; then
      echo "No language configuration at $userconf: set RADTEST_CONF or RADTEST_USER_CONF." >&2
      exit 2
    fi
    tmpdir=${TMPDIR:-/tmp}
    RADTEST_CONF=$(mktemp "${tmpdir%/}/radtest-conf.XXXXXX") || exit 2
    trap 'rm -f "$RADTEST_CONF"' EXIT
    # In includePaths, a "- path" entry (plain or quoted) that is a Radicles
    # folder becomes this folder; everything else is copied as it is.
    awk -v rad="$RAD" '
      function unquote(v) {
        if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
        return v }
      function israd(v) {
        sub(/\/+$/, "", v)
        return (v ~ /(^|\/)Radicles$/) || (system("test -f \"" v "/Classes/Radicles/Radicles.sc\"") == 0) }
      /^[^ \t#-]/ { inc = ($0 ~ /^includePaths:/) }
      inc && /^[ \t]*-[ \t]+/ {
        match($0, /^[ \t]*-[ \t]+/); lead = substr($0, 1, RLENGTH)
        val = substr($0, RLENGTH + 1); sub(/[ \t]+$/, "", val)
        if (israd(unquote(val))) {
          q = rad; gsub(/\047/, "\047\047", q)
          print lead "\047" q "\047"; found = 1; next } }
      { print }
      END { if (!found) exit 1 }' "$userconf" > "$RADTEST_CONF" || {
      echo "No Radicles include path in $userconf: set RADTEST_CONF." >&2
      exit 2; }
  fi
fi
if [ -n "${RADTEST_DRYRUN:-}" ]; then
  echo "RADTEST_CONF=${RADTEST_CONF:-}"
  [ -n "${RADTEST_CONF:-}" ] && cat "$RADTEST_CONF"
  exit 0
fi
# The children read it from the environment (Tests/run.scd).
[ -n "${RADTEST_CONF:-}" ] && export RADTEST_CONF
if [ "$(uname)" = "Darwin" ]; then
  SCLANG=${SCLANG:-/Applications/SuperCollider.app/Contents/MacOS/sclang}
else
  SCLANG=${SCLANG:-sclang}
  if ! pgrep -x jackd >/dev/null; then
    setsid jackd -r -d dummy -r 48000 -p 512 -C 2 -P 2 >/tmp/radtest-jackd.log 2>&1 < /dev/null &
    sleep 2
  fi
fi
export RADTEST_PORT=${RADTEST_PORT:-57150}
case $RADTEST_PORT in
  ''|*[!0-9]*) echo "RADTEST_PORT must be a port number, not '$RADTEST_PORT'" >&2; exit 2 ;;
esac
rm -rf "$TESTS/results"
cd /tmp
"$SCLANG" ${RADTEST_CONF:+-l "$RADTEST_CONF"} "$TESTS/run.scd" "${1:-check}" ${2:-} ${3:-} 2>&1 | grep --line-buffered -E "^RADTEST|^  "
status=${PIPESTATUS[0]}
# NUL-separated, so paths with spaces ("Application Support" on a Mac) stay whole.
while IFS= read -r -d '' actual; do
  rel=${actual#$TESTS/results/}; snap="$TESTS/snapshots/${rel%.actual.txt}.txt"
  echo; echo "--- diff for ${rel%.actual.txt} (snapshot vs this run)"
  diff -u "$snap" "$actual" 2>/dev/null || [ -f "$snap" ] || echo "(no approved snapshot yet)"
done < <(find "$TESTS/results" -name '*.actual.txt' -print0 2>/dev/null)
exit $status
