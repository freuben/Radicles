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
set -uo pipefail
TESTS=$(cd "$(dirname "$0")/.." && pwd)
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
