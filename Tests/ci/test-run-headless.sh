#!/usr/bin/env bash
# Checks run-headless.sh's own parts that need no sclang: it refuses a folder
# under RadiclesStable, and the language configuration it writes for its folder.
#   Tests/ci/test-run-headless.sh
# Works on copies of the script in made-up folders (with spaces in their names)
# under a temporary folder. Exit code 0 = all passed.
set -uo pipefail
CI=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/radtest-script.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT
TMP=$(cd "$TMP" && pwd) # as the script will see it (no doubled slashes)
failures=0
pass() { echo "ok   $1"; }
fail() { echo "FAIL $1"; failures=$((failures + 1)); }

# A made-up Radicles folder with the script in it.
make_rad() {
  mkdir -p "$1/Tests/ci" "$1/Tests/results" "$1/Classes/Radicles"
  cp "$CI/run-headless.sh" "$1/Tests/ci/"
  touch "$1/Classes/Radicles/Radicles.sc" "$1/Tests/results/keep.txt"
}

# 1. The stable folder is refused, before the results folder is touched.
STABLE="$TMP/Application Support/RadiclesStable/Radicles"
make_rad "$STABLE"
out=$(RADTEST_DRYRUN=1 RADTEST_USER_CONF=/nonexistent "$STABLE/Tests/ci/run-headless.sh" check smoke 2>&1)
code=$?
[ $code -ne 0 ] && pass "stable folder: non-zero exit ($code)" || fail "stable folder: exit code 0"
case $out in
  *"This is the stable version ($STABLE): tests never run from it."*) pass "stable folder: message" ;;
  *) fail "stable folder: message was: $out" ;;
esac
[ -f "$STABLE/Tests/results/keep.txt" ] && pass "stable folder: results kept" || fail "stable folder: results deleted"
# Also with RADTEST_CONF set (the old way must not get round it).
RADTEST_CONF=/nonexistent "$STABLE/Tests/ci/run-headless.sh" >/dev/null 2>&1 \
  && fail "stable folder with RADTEST_CONF: exit code 0" || pass "stable folder with RADTEST_CONF: refused"

# 2. The configuration: only the Radicles path is replaced.
DEV="$TMP/Application Support/work tree/Radicles"
make_rad "$DEV"
OLD="$TMP/Application Support/downloaded-quarks"
mkdir -p "$OLD/Radicles" "$OLD/RadiclesLibs" "$OLD/My Quark"
cat > "$TMP/user conf.yaml" <<EOF
includePaths:
    -   $OLD/XML
    -   $OLD/RadiclesLibs
    -   $OLD/Radicles
    -   $OLD/My Quark
excludePaths:
    []
postInlineWarnings: false
excludeDefaultPaths: false
EOF
cat > "$TMP/expected.yaml" <<EOF
includePaths:
    -   $OLD/XML
    -   $OLD/RadiclesLibs
    -   '$DEV'
    -   $OLD/My Quark
excludePaths:
    []
postInlineWarnings: false
excludeDefaultPaths: false
EOF
out=$(RADTEST_DRYRUN=1 RADTEST_USER_CONF="$TMP/user conf.yaml" "$DEV/Tests/ci/run-headless.sh" 2>&1)
code=$?
[ $code -eq 0 ] && pass "configuration: dry run exit 0" || fail "configuration: dry run exit $code: $out"
echo "$out" | sed 1d > "$TMP/got.yaml"
if diff -u "$TMP/expected.yaml" "$TMP/got.yaml"; then pass "configuration: only the Radicles path replaced"
else fail "configuration: differs (above)"; fi
conf=$(echo "$out" | sed -n '1s/^RADTEST_CONF=//p')
[ -n "$conf" ] && [ ! -e "$conf" ] && pass "configuration: temporary file removed" \
  || fail "configuration: temporary file '$conf' left behind"
[ -f "$DEV/Tests/results/keep.txt" ] && pass "configuration: dry run leaves results" || fail "configuration: dry run deleted results"

# 3. A Radicles folder under another name is found by its Classes/Radicles/Radicles.sc.
OTHER="$TMP/elsewhere/radicles-checkout"
mkdir -p "$OTHER/Classes/Radicles" && touch "$OTHER/Classes/Radicles/Radicles.sc"
printf 'includePaths:\n    -   %s\n    -   "%s"\n' "$OLD/RadiclesLibs" "$OTHER" > "$TMP/other.yaml"
out=$(RADTEST_DRYRUN=1 RADTEST_USER_CONF="$TMP/other.yaml" "$DEV/Tests/ci/run-headless.sh" 2>&1 | sed 1d)
want=$(printf 'includePaths:\n    -   %s\n    -   %s' "$OLD/RadiclesLibs" "'$DEV'")
[ "$out" = "$want" ] && pass "configuration: Radicles found by its class file" || fail "configuration: got: $out"

# 4. No Radicles path at all: stops with a message.
printf 'includePaths:\n    -   %s\n' "$OLD/RadiclesLibs" > "$TMP/none.yaml"
out=$(RADTEST_DRYRUN=1 RADTEST_USER_CONF="$TMP/none.yaml" "$DEV/Tests/ci/run-headless.sh" 2>&1)
code=$?
[ $code -ne 0 ] && [[ $out == *"No Radicles include path"* ]] && pass "configuration: no Radicles path refused" \
  || fail "configuration: no Radicles path: exit $code, $out"

# 5. RADTEST_CONF still wins.
out=$(RADTEST_DRYRUN=1 RADTEST_CONF="$TMP/mine.yaml" RADTEST_USER_CONF="$TMP/user conf.yaml" "$DEV/Tests/ci/run-headless.sh" 2>&1 | head -1)
[ "$out" = "RADTEST_CONF=$TMP/mine.yaml" ] && pass "RADTEST_CONF used as given" || fail "RADTEST_CONF: got $out"

echo
[ $failures -eq 0 ] && echo "All passed." || echo "$failures failed."
exit $((failures > 0))
