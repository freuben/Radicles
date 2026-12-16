#!/usr/bin/env bash
# Checks tools/release-stable.sh and tools/i-rehearsed.sh on throwaway git
# repositories ("One Mac, two versions", piece 7). Shell and git only: no
# SuperCollider, no audio, no network.
#   tools/test-release-scripts.sh
# Everything happens under a new temporary folder (RADTEST_TMP names the
# folder to make it in; default $TMPDIR or /tmp). HOME is pointed there too,
# so the scripts' default folders are made-up ones; the "GitHub" of each
# repository is a bare repository in the same folder. Exit code 0 = all passed.
set -uo pipefail
export GIT_OPTIONAL_LOCKS=0 # the checks themselves never write to a folder
TOOLS=$(cd "$(dirname "$0")" && pwd)
RELEASE="$TOOLS/release-stable.sh"
REHEARSED="$TOOLS/i-rehearsed.sh"
PARENT=${RADTEST_TMP:-${TMPDIR:-/tmp}}
mkdir -p "$PARENT" || exit 2
BASE=$(mktemp -d "$PARENT/radicles-release-test.XXXXXX") || exit 2
BASE=$(cd "$BASE" && pwd -P)
trap 'rm -rf "$BASE"' EXIT
failures=0
pass() { echo "ok   $1"; }
fail() { echo "FAIL $1"; failures=$((failures + 1)); }

# Git sees only this folder's configuration, never the user's.
export GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL="$BASE/gitconfig"
cat > "$GIT_CONFIG_GLOBAL" <<'EOF'
[user]
	name = Radicles Test
	email = test@example.invalid
[init]
	defaultBranch = master
[advice]
	detachedHead = false
[commit]
	gpgsign = false
[tag]
	gpgsign = false
EOF
# "Is Radicles running?" asks pgrep: a stand-in answers "no" unless FAKE_SCLANG is set.
mkdir -p "$BASE/bin"
printf '#!/bin/sh\n[ -n "${FAKE_SCLANG:-}" ] && { echo 4242; exit 0; }\nexit 1\n' > "$BASE/bin/pgrep"
chmod +x "$BASE/bin/pgrep"
export PATH="$BASE/bin:$PATH"
export RADICLES_MAC="Test Mac"
unset RADICLES_STABLE RADICLES_DEV_FILES FAKE_SCLANG

T="$BASE/case"
g() { git -C "$1" "${@:2}"; }
q() { git -C "$1" "${@:2}" >/dev/null 2>&1; }
commit_all() { q "$1" add -A && q "$1" commit -m "$2"; }

# A fresh set of folders for each case:
#   $T/remotes/<repo>.git   stand-ins for GitHub
#   $T/work/<repo>          the team's side (what is merged and tagged on GitHub)
#   $HOME/.../RadiclesStable/{Radicles,RadiclesLibs,RadiclesFiles}   at v0.1.0
#   $HOME/.../Extensions/RadiclesFiles                               on dev
# GitHub already has v0.2.0 in all three.
setup() {
  rm -rf "$T"; mkdir -p "$T/remotes" "$T/work"
  export HOME="$T/home"
  SC="$HOME/Library/Application Support/SuperCollider"
  STABLE="$SC/RadiclesStable"
  DEVFILES="$SC/Extensions/RadiclesFiles"
  local r
  for r in Radicles RadiclesLibs RadiclesFiles; do
    git init -q --bare "$T/remotes/$r.git"
    git clone -q "$T/remotes/$r.git" "$T/work/$r" 2>/dev/null
  done
  W="$T/work"
  mkdir -p "$W/Radicles/Classes" && echo "// v1" > "$W/Radicles/Classes/Radicles.sc"
  commit_all "$W/Radicles" "first"
  mkdir -p "$W/RadiclesLibs/FedLib/Filter" "$W/RadiclesLibs/FedLib/Settings/Presets/units/filter/lpf"
  echo "unit" > "$W/RadiclesLibs/FedLib/Filter/lpf.scd"
  echo "preset a" > "$W/RadiclesLibs/FedLib/Settings/Presets/units/filter/lpf/a.scd"
  commit_all "$W/RadiclesLibs" "first"
  local F="$W/RadiclesFiles"
  printf '/SoundFiles\n/Models\n/Logs/\n/Settings/CallWindow/History/\n/Settings/GlobalHistory/\nradtest*\n.DS_Store\n' > "$F/.gitignore"
  mkdir -p "$F/Settings/Presets/units/filter/lpf" "$F/Settings/CallWindow/Settings"
  echo "preset one" > "$F/Settings/Presets/units/filter/lpf/one.scd"
  echo "window" > "$F/Settings/CallWindow/Settings/settings.scd"
  commit_all "$F" "first"
  for r in Radicles RadiclesLibs RadiclesFiles; do q "$W/$r" tag -a v0.1.0 -m v0.1.0; done
  q "$F" branch dev
  for r in Radicles RadiclesLibs RadiclesFiles; do q "$W/$r" push -q origin --all && q "$W/$r" push -q origin --tags; done

  # This Mac: the stable folder at v0.1.0, the dev files on dev.
  mkdir -p "$STABLE" "$SC/Extensions"
  for r in Radicles RadiclesLibs; do
    git clone -q "$T/remotes/$r.git" "$STABLE/$r" 2>/dev/null && q "$STABLE/$r" checkout --detach v0.1.0
  done
  git clone -q -b master "$T/remotes/RadiclesFiles.git" "$STABLE/RadiclesFiles" 2>/dev/null
  git clone -q -b dev "$T/remotes/RadiclesFiles.git" "$DEVFILES" 2>/dev/null
  mkdir -p "$DEVFILES/SoundFiles/Play/recordings" "$DEVFILES/Models"
  ln -s "$DEVFILES/SoundFiles" "$STABLE/RadiclesFiles/SoundFiles"
  ln -s "$DEVFILES/Models" "$STABLE/RadiclesFiles/Models"

  # The next release on GitHub: v0.2.0 (files: dev merged into master).
  echo "// v2" > "$W/Radicles/Classes/Radicles.sc"; commit_all "$W/Radicles" "second"
  echo "unit 2" > "$W/RadiclesLibs/FedLib/Filter/lpf.scd"; commit_all "$W/RadiclesLibs" "second"
  q "$F" checkout dev; echo "preset two" > "$F/Settings/Presets/units/filter/lpf/two.scd"
  commit_all "$F" "a dev preset"; q "$F" checkout master; q "$F" merge --no-edit dev
  for r in Radicles RadiclesLibs RadiclesFiles; do
    q "$W/$r" tag -a v0.2.0 -m v0.2.0; q "$W/$r" push -q origin --all; q "$W/$r" push -q origin --tags
  done
}

# A fingerprint of every file, link and folder under $T (contents, modes, links).
fingerprint() {
  (cd "$T" && {
    find . -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256
    find . -print | LC_ALL=C sort | while IFS= read -r p; do
      if [ -L "$p" ]; then echo "link $p -> $(readlink "$p")"
      else echo "$( [ -d "$p" ] && echo d || echo f)$( [ -x "$p" ] && echo x) $p"; fi
    done
  } | shasum -a 256)
}

# What a performer would notice, for stops that come after fetching (a fetch
# only adds to git's own records): every file outside .git in the clones,
# where each clone is (commit and branch), and GitHub's stand-ins byte for byte.
state() {
  (cd "$T" && {
    find home -path '*/.git' -prune -o -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256
    find remotes -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256
    for d in "$STABLE/Radicles" "$STABLE/RadiclesLibs" "$STABLE/RadiclesFiles" "$DEVFILES"; do
      echo "$d $(git -C "$d" rev-parse HEAD 2>/dev/null) $(git -C "$d" symbolic-ref -q HEAD 2>/dev/null)"
    done
  } | shasum -a 256)
}

at() { g "$1" rev-parse -q --verify "$2^{commit}" 2>/dev/null; }
head_of() { g "$1" rev-parse -q --verify HEAD 2>/dev/null; }
clean() { [ -z "$(g "$1" status --porcelain)" ]; }
has() { [[ $1 == *"$2"* ]]; }

# Runs a script; its output in $out, its exit code in $code.
run() { out=$("$@" 2>&1); code=$?; }

check_scripts() {
  [ -x "$RELEASE" ] && pass "release-stable.sh is there" || fail "release-stable.sh is missing ($RELEASE)"
  [ -x "$REHEARSED" ] && pass "i-rehearsed.sh is there" || fail "i-rehearsed.sh is missing ($REHEARSED)"
}

echo "== the scripts"
check_scripts
for s in "$RELEASE" "$REHEARSED"; do
  [ -f "$s" ] && { bash -n "$s" && pass "$(basename "$s"): parses" || fail "$(basename "$s"): does not parse"; }
done

echo "== 1. a clean release (v0.1.0 to v0.2.0)"
setup
run "$RELEASE" v0.2.0
[ $code -eq 0 ] && pass "exit 0" || fail "exit $code: $out"
[ "$(head_of "$STABLE/Radicles")" = "$(at "$STABLE/Radicles" v0.2.0)" ] && pass "Radicles at v0.2.0" || fail "Radicles not at v0.2.0"
[ "$(head_of "$STABLE/RadiclesLibs")" = "$(at "$STABLE/RadiclesLibs" v0.2.0)" ] && pass "RadiclesLibs at v0.2.0" || fail "RadiclesLibs not at v0.2.0"
g "$STABLE/Radicles" symbolic-ref -q HEAD >/dev/null && fail "Radicles is on a branch" || pass "Radicles on no branch"
[ "$(g "$STABLE/RadiclesFiles" symbolic-ref -q --short HEAD)" = master ] && pass "files on master" || fail "files not on master"
[ "$(head_of "$STABLE/RadiclesFiles")" = "$(at "$T/remotes/RadiclesFiles.git" master)" ] && pass "files at GitHub's master" || fail "files not at GitHub's master"
[ -f "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/two.scd" ] && pass "files: the release's preset is there" || fail "files: two.scd missing"
clean "$STABLE/Radicles" && clean "$STABLE/RadiclesLibs" && clean "$STABLE/RadiclesFiles" && pass "all three clean" || fail "not clean"
has "$out" "v0.2.0" && has "$out" "release-stable.sh v0.1.0" && pass "says the tag and how to go back" || fail "message: $out"
has "$out" "Reboot Interpreter" && pass "says to restart the interpreter" || fail "no restart line: $out"
# Run again at the same tag: nothing to do, still exit 0.
run "$RELEASE" v0.2.0
[ $code -eq 0 ] && pass "again at the same tag: exit 0" || fail "again: exit $code: $out"

echo "== 2. going back (v0.2.0 to v0.1.0, then forward again)"
run "$RELEASE" v0.1.0
[ $code -eq 0 ] && pass "exit 0" || fail "exit $code: $out"
[ "$(head_of "$STABLE/Radicles")" = "$(at "$STABLE/Radicles" v0.1.0)" ] && pass "Radicles at v0.1.0" || fail "Radicles not at v0.1.0"
[ "$(head_of "$STABLE/RadiclesLibs")" = "$(at "$STABLE/RadiclesLibs" v0.1.0)" ] && pass "RadiclesLibs at v0.1.0" || fail "RadiclesLibs not at v0.1.0"
[ "$(head_of "$STABLE/RadiclesFiles")" = "$(at "$STABLE/RadiclesFiles" v0.1.0)" ] && pass "files at v0.1.0" || fail "files not at v0.1.0"
[ ! -e "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/two.scd" ] && pass "files: the newer preset is gone from the folder" || fail "two.scd still there"
[ "$(at "$T/remotes/RadiclesFiles.git" master)" = "$(at "$T/remotes/RadiclesFiles.git" v0.2.0)" ] && pass "GitHub's master untouched" || fail "GitHub's master moved"
has "$out" "back" && pass "says it went back" || fail "message: $out"
# A rehearsal while back: committed on a branch of its own, never on master.
echo "preset one, on stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
run "$REHEARSED"
[ $code -eq 0 ] && pass "rehearsal while back: exit 0" || fail "rehearsal while back: exit $code: $out"
branch=$(g "$STABLE/RadiclesFiles" symbolic-ref -q --short HEAD)
case $branch in rehearsal-*) pass "rehearsal while back: on branch $branch" ;; *) fail "rehearsal while back: on '$branch'" ;; esac
[ -n "$branch" ] && [ "$(at "$T/remotes/RadiclesFiles.git" "$branch")" = "$(head_of "$STABLE/RadiclesFiles")" ] && pass "rehearsal while back: branch pushed" || fail "rehearsal while back: branch not on GitHub"
[ "$(at "$T/remotes/RadiclesFiles.git" master)" = "$(at "$T/remotes/RadiclesFiles.git" v0.2.0)" ] && pass "rehearsal while back: master untouched" || fail "rehearsal while back: master moved"
has "$out" "$branch" && pass "rehearsal while back: names the branch" || fail "message: $out"
st=$(state)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "$branch" && [ "$(state)" = "$st" ] && pass "forward again: stops, names the rehearsal branch, nothing changed" || fail "forward again: exit $code: $out"
run "$RELEASE" v0.2.0 --leave-rehearsal-branches
[ $code -eq 0 ] && pass "forward again, --leave-rehearsal-branches: exit 0" || fail "forward again: exit $code: $out"
[ "$(g "$STABLE/RadiclesFiles" symbolic-ref -q --short HEAD)" = master ] && [ "$(head_of "$STABLE/Radicles")" = "$(at "$STABLE/Radicles" v0.2.0)" ] \
  && pass "forward again: at v0.2.0, files on master" || fail "forward again: not at v0.2.0 on master"

echo "== 3. uncommitted presets (\"I rehearsed\" first, then the release)"
setup
echo "preset one, changed on stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
mkdir -p "$STABLE/RadiclesFiles/Settings/Presets/units/track"
echo "stage track" > "$STABLE/RadiclesFiles/Settings/Presets/units/track/stage.scd"
echo "wav" > "$DEVFILES/SoundFiles/Play/recordings/take1.wav"
run "$RELEASE" v0.2.0
[ $code -eq 0 ] && pass "exit 0" || fail "exit $code: $out"
msg=$(g "$T/remotes/RadiclesFiles.git" log --format=%s master | grep '^Rehearsal' | head -1)
has "$msg" "Rehearsal, " && has "$msg" "Test Mac" && pass "committed as \"$msg\"" || fail "no rehearsal commit on GitHub's master ($msg)"
[ "$(g "$T/remotes/RadiclesFiles.git" show master:Settings/Presets/units/track/stage.scd 2>/dev/null)" = "stage track" ] && pass "new preset on GitHub's master" || fail "new preset not on master"
[ "$(g "$T/remotes/RadiclesFiles.git" show dev:Settings/Presets/units/filter/lpf/one.scd 2>/dev/null)" = "preset one, changed on stage" ] && pass "changed preset reached GitHub's dev" || fail "changed preset not on dev"
[ "$(cat "$DEVFILES/Settings/Presets/units/track/stage.scd" 2>/dev/null)" = "stage track" ] && pass "new preset in the dev files" || fail "new preset not in the dev files"
[ "$(cat "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd")" = "preset one, changed on stage" ] && pass "stage preset kept in the stable files" || fail "stage preset lost"
[ -f "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/two.scd" ] && pass "release's preset there too" || fail "two.scd missing"
clean "$STABLE/RadiclesFiles" && pass "stable files clean" || fail "stable files not clean"
[ "$(head_of "$STABLE/Radicles")" = "$(at "$STABLE/Radicles" v0.2.0)" ] && pass "Radicles at v0.2.0" || fail "Radicles not at v0.2.0"
has "$out" "take1.wav" && pass "names the recording git does not carry" || fail "recording not named: $out"

echo "== 4. a conflict (the same preset changed here and on the other Mac)"
setup
echo "one, from the other Mac" > "$W/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
commit_all "$W/RadiclesFiles" "Rehearsal on the other Mac"; q "$W/RadiclesFiles" push -q origin master
echo "one, from this Mac" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
before_master=$(at "$T/remotes/RadiclesFiles.git" master)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && pass "stops (exit $code)" || fail "exit 0"
has "$out" "Settings/Presets/units/filter/lpf/one.scd" && pass "names the preset" || fail "preset not named: $out"
has "$out" "both" && pass "says it changed on both sides" || fail "message: $out"
[ ! -e "$STABLE/RadiclesFiles/.git/MERGE_HEAD" ] && pass "no merge left half-done" || fail "merge left in progress"
clean "$STABLE/RadiclesFiles" && pass "stable files clean" || fail "stable files not clean"
[ "$(cat "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd")" = "one, from this Mac" ] && pass "this Mac's preset still in the folder" || fail "this Mac's preset lost"
g "$STABLE/RadiclesFiles" log --format=%s -1 | grep -q '^Rehearsal' && pass "this Mac's preset is a commit" || fail "not committed"
[ "$(at "$T/remotes/RadiclesFiles.git" master)" = "$before_master" ] && pass "GitHub's master unchanged" || fail "GitHub's master changed"
[ "$(head_of "$STABLE/Radicles")" = "$(at "$STABLE/Radicles" v0.1.0)" ] && [ "$(head_of "$STABLE/RadiclesLibs")" = "$(at "$STABLE/RadiclesLibs" v0.1.0)" ] \
  && pass "code and libraries still at v0.1.0" || fail "code or libraries moved"

echo "== 5. a missing tag"
setup
for r in Radicles RadiclesLibs; do echo x >> "$W/$r/README"; commit_all "$W/$r" third; q "$W/$r" tag -a v0.3.0 -m v0.3.0; q "$W/$r" push -q origin --all; q "$W/$r" push -q origin --tags; done
echo "preset on stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
fp=$(fingerprint)
run "$RELEASE" v0.3.0
[ $code -ne 0 ] && pass "stops (exit $code)" || fail "exit 0"
has "$out" "RadiclesFiles" && has "$out" "v0.3.0" && pass "names the repository and the tag" || fail "message: $out"
[ "$(fingerprint)" = "$fp" ] && pass "nothing changed, anywhere" || fail "something changed"
run "$RELEASE" v9.9.9
[ $code -ne 0 ] && has "$out" "v9.9.9" && pass "a tag that is nowhere: stops" || fail "v9.9.9: exit $code: $out"
[ "$(fingerprint)" = "$fp" ] && pass "a tag that is nowhere: nothing changed" || fail "v9.9.9: something changed"

echo "== 6. other things that are not as expected"
setup
fp=$(fingerprint)
FAKE_SCLANG=1 run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "running" && pass "SuperCollider running: stops" || fail "running: exit $code: $out"
[ "$(fingerprint)" = "$fp" ] && pass "SuperCollider running: nothing changed" || fail "running: something changed"
echo "// edited" >> "$STABLE/Radicles/Classes/Radicles.sc"; fp=$(fingerprint)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "Classes/Radicles.sc" && pass "edited code in the stable folder: stops, names the file" || fail "edited code: exit $code: $out"
[ "$(fingerprint)" = "$fp" ] && pass "edited code: nothing changed" || fail "edited code: something changed"
setup
echo "notes" > "$STABLE/RadiclesFiles/notes.txt"; fp=$(fingerprint)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "notes.txt" && pass "a file outside Settings: stops, names it" || fail "outside Settings: exit $code: $out"
[ "$(fingerprint)" = "$fp" ] && pass "a file outside Settings: nothing changed" || fail "outside Settings: something changed"
run "$REHEARSED"
[ $code -ne 0 ] && [ "$(fingerprint)" = "$fp" ] && pass "\"I rehearsed\" also stops on it, nothing changed" || fail "i-rehearsed outside Settings: exit $code"
setup
q "$STABLE/RadiclesFiles" checkout -b something-else; fp=$(fingerprint)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "something-else" && [ "$(fingerprint)" = "$fp" ] && pass "files on another branch: stops, nothing changed" || fail "other branch: exit $code: $out"
setup; rm -rf "$STABLE/RadiclesLibs"; fp=$(fingerprint)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "RadiclesLibs" && [ "$(fingerprint)" = "$fp" ] && pass "a stable folder missing: stops, nothing changed" || fail "missing folder: exit $code: $out"
run "$RELEASE"
[ $code -ne 0 ] && has "$out" "tag" && pass "no tag given: says how to use it" || fail "no tag: exit $code: $out"

echo "== 7. library presets saved on stage"
setup
echo "lib preset b" > "$STABLE/RadiclesLibs/FedLib/Settings/Presets/units/filter/lpf/b.scd"; fp=$(fingerprint)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "i-rehearsed.sh" && [ "$(fingerprint)" = "$fp" ] && pass "release stops before taking them out, nothing changed" || fail "release with lib preset: exit $code: $out"
run "$REHEARSED"
[ $code -eq 0 ] && pass "\"I rehearsed\": exit 0" || fail "i-rehearsed: exit $code: $out"
lb=$(g "$STABLE/RadiclesLibs" symbolic-ref -q --short HEAD)
case $lb in rehearsal-*) pass "libraries: on branch $lb" ;; *) fail "libraries: on '$lb'" ;; esac
[ -n "$lb" ] && [ "$(g "$T/remotes/RadiclesLibs.git" show "$lb:FedLib/Settings/Presets/units/filter/lpf/b.scd" 2>/dev/null)" = "lib preset b" ] && pass "libraries: branch pushed with the preset" || fail "libraries: branch not on GitHub"
has "$out" "pull request" && pass "says a pull request into dev is next" || fail "message: $out"
st=$(state)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "$lb" && [ "$(state)" = "$st" ] && pass "release still stops: the branch is not in v0.2.0, nothing changed" || fail "release after lib rehearsal: exit $code: $out"
run "$RELEASE" v0.2.0 --leave-rehearsal-branches
[ $code -eq 0 ] && [ "$(head_of "$STABLE/RadiclesLibs")" = "$(at "$STABLE/RadiclesLibs" v0.2.0)" ] && pass "--leave-rehearsal-branches: released" || fail "--leave-rehearsal-branches: exit $code: $out"
setup
echo "changed unit" > "$STABLE/RadiclesLibs/FedLib/Filter/lpf.scd"; fp=$(fingerprint)
run "$REHEARSED"
[ $code -ne 0 ] && has "$out" "FedLib/Filter/lpf.scd" && [ "$(fingerprint)" = "$fp" ] && pass "a changed unit file (not a preset): stops, nothing changed" || fail "changed unit: exit $code: $out"

echo "== 8. dry runs change nothing"
setup
echo "preset one, changed on stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
echo "new" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/new.scd"
echo "wav" > "$DEVFILES/SoundFiles/Play/recordings/take1.wav"
fp=$(fingerprint)
run "$RELEASE" v0.2.0 --dry-run
[ $code -eq 0 ] && pass "release --dry-run: exit 0" || fail "release --dry-run: exit $code: $out"
[ "$(fingerprint)" = "$fp" ] && pass "release --dry-run: byte for byte unchanged" || fail "release --dry-run: something changed"
has "$out" "would" && has "$out" "new.scd" && has "$out" "v0.2.0" && pass "release --dry-run: says what it would do" || fail "release --dry-run: $out"
run "$REHEARSED" --dry-run
[ $code -eq 0 ] && [ "$(fingerprint)" = "$fp" ] && pass "i-rehearsed --dry-run: exit 0, unchanged" || fail "i-rehearsed --dry-run: exit $code"
has "$out" "new.scd" && has "$out" "one.scd" && has "$out" "take1.wav" && pass "i-rehearsed --dry-run: lists the presets and the recording" || fail "i-rehearsed --dry-run: $out"
run "$RELEASE" v0.1.0 -n
[ $code -eq 0 ] && [ "$(fingerprint)" = "$fp" ] && pass "-n (going nowhere new): unchanged" || fail "-n: exit $code: $out"
# A dry run stops where the real run would, still changing nothing.
run "$RELEASE" v9.9.9 --dry-run
[ $code -ne 0 ] && has "$out" "v9.9.9" && [ "$(fingerprint)" = "$fp" ] && pass "release --dry-run, missing tag: stops, unchanged" || fail "dry run missing tag: exit $code: $out"
echo "lib preset" > "$STABLE/RadiclesLibs/FedLib/Settings/Presets/units/filter/lpf/c.scd"; fp=$(fingerprint)
run "$REHEARSED" --dry-run
[ $code -eq 0 ] && [ "$(fingerprint)" = "$fp" ] && has "$out" "c.scd" && pass "i-rehearsed --dry-run with a library preset: unchanged, named" || fail "lib dry run: exit $code: $out"
run "$RELEASE" v0.2.0 --dry-run
[ $code -ne 0 ] && has "$out" "c.scd" && [ "$(fingerprint)" = "$fp" ] && pass "release --dry-run with a library preset: stops as the real run would, unchanged" || fail "dry run lib preset: exit $code: $out"

echo "== 9. GitHub out of reach, and other things found in review (16 Dec)"
offline() { mv "$T/remotes/$1.git" "$T/remotes/$1.away"; }
online() { mv "$T/remotes/$1.away" "$T/remotes/$1.git"; }
LP="FedLib/Settings/Presets/units/filter/lpf"
# A library rehearsal branch whose push failed is pushed by the next run.
setup
echo "lib preset b" > "$STABLE/RadiclesLibs/$LP/b.scd"
offline RadiclesLibs; run "$REHEARSED"; online RadiclesLibs
[ $code -ne 0 ] && has "$out" "again when online" && pass "libraries offline: stops, says to run it again when online" || fail "libraries offline: exit $code: $out"
lb=$(g "$STABLE/RadiclesLibs" symbolic-ref -q --short HEAD)
st=$(state)
run "$RELEASE" v0.2.0 --leave-rehearsal-branches
[ $code -ne 0 ] && has "$out" "$lb" && has "$out" "not on GitHub" && [ "$(state)" = "$st" ] \
  && pass "release will not leave a branch that is not on GitHub, nothing changed" || fail "release leaving an unpushed branch: exit $code: $out"
run "$REHEARSED"
[ $code -eq 0 ] && [ -n "$lb" ] && [ "$(at "$T/remotes/RadiclesLibs.git" "$lb")" = "$(head_of "$STABLE/RadiclesLibs")" ] \
  && pass "libraries: the next run pushes the branch" || fail "libraries rerun: exit $code, branch '$lb' not on GitHub: $out"
run "$RELEASE" v0.2.0 --leave-rehearsal-branches
[ $code -eq 0 ] && pass "then the release leaves it, as asked" || fail "release after push: exit $code: $out"
# The same for the files' rehearsal branch after going back.
setup
run "$RELEASE" v0.2.0; run "$RELEASE" v0.1.0
echo "preset one, on stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
offline RadiclesFiles; run "$REHEARSED"; online RadiclesFiles
[ $code -ne 0 ] && pass "files while back, offline: stops" || fail "files while back offline: exit $code: $out"
run "$REHEARSED"
fb=$(g "$STABLE/RadiclesFiles" symbolic-ref -q --short HEAD)
[ $code -eq 0 ] && [ -n "$fb" ] && [ "$(at "$T/remotes/RadiclesFiles.git" "$fb")" = "$(head_of "$STABLE/RadiclesFiles")" ] \
  && pass "files while back: the next run pushes the branch" || fail "files while back rerun: exit $code, '$fb': $out"
# On master: fetch fails, then push fails; the next run gets the presets there.
setup
echo "offline preset" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/off.scd"
offline RadiclesFiles; run "$REHEARSED"; online RadiclesFiles
[ $code -ne 0 ] && has "$out" "Could not reach GitHub" && g "$STABLE/RadiclesFiles" log -1 --format=%s | grep -q '^Rehearsal' \
  && pass "fetch fails: stops, the presets are a commit" || fail "fetch fails: exit $code: $out"
chmod -R a-w "$T/remotes/RadiclesFiles.git"; run "$REHEARSED"; chmod -R u+w "$T/remotes/RadiclesFiles.git"
[ $code -ne 0 ] && has "$out" "Could not push" && pass "push fails: stops, says so" || fail "push fails: exit $code: $out"
run "$REHEARSED"
[ $code -eq 0 ] && [ "$(g "$T/remotes/RadiclesFiles.git" show master:Settings/Presets/units/filter/lpf/off.scd 2>/dev/null)" = "offline preset" ] \
  && pass "the next run pushes them" || fail "rerun after push failure: exit $code: $out"
# A preset name with a space is in Settings.
setup
echo "spaced" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/my preset.scd"
run "$REHEARSED"
[ $code -eq 0 ] && [ "$(g "$T/remotes/RadiclesFiles.git" show "master:Settings/Presets/units/filter/lpf/my preset.scd" 2>/dev/null)" = "spaced" ] \
  && pass "a preset name with a space: committed and pushed" || fail "space in name: exit $code: $out"
# git status failing never reads as "no changes".
setup
echo "not an index" > "$STABLE/Radicles/.git/index"; fp=$(fingerprint)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "Could not read" && [ "$(fingerprint)" = "$fp" ] && pass "git status fails: stops, nothing changed" || fail "status fails: exit $code: $out"
# A release to a tag older than the newest on master: the files would be ahead of the code.
setup
for r in Radicles RadiclesLibs RadiclesFiles; do echo x >> "$W/$r/three"; commit_all "$W/$r" third; q "$W/$r" tag -a v0.3.0 -m v0.3.0; q "$W/$r" push -q origin --all; q "$W/$r" push -q origin --tags; done
st=$(state)
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "v0.3.0" && [ "$(state)" = "$st" ] && pass "forward to a tag that is not the newest: stops, names the newer one, nothing changed" \
  || fail "forward to v0.2.0 with v0.3.0 on master: exit $code, files at $(g "$STABLE/RadiclesFiles" describe --tags 2>/dev/null): $out"
# A conflict after leaving an older release: the files go back where they were.
setup
echo "mine" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"; commit_all "$STABLE/RadiclesFiles" "local, not pushed"
q "$STABLE/RadiclesFiles" checkout --detach v0.1.0
echo "other" > "$W/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"; commit_all "$W/RadiclesFiles" other; q "$W/RadiclesFiles" push -q origin master
before=$(head_of "$STABLE/RadiclesFiles")
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && has "$out" "both" && [ "$(head_of "$STABLE/RadiclesFiles")" = "$before" ] && ! g "$STABLE/RadiclesFiles" symbolic-ref -q HEAD >/dev/null \
  && clean "$STABLE/RadiclesFiles" && pass "conflict: the files are back where they were (no branch, v0.1.0)" \
  || fail "conflict: files left on '$(g "$STABLE/RadiclesFiles" symbolic-ref -q --short HEAD)': exit $code: $out"
# A merge that fails without a conflict says so, not "both sides".
setup
touch "$STABLE/RadiclesFiles/.git/index.lock"
run "$RELEASE" v0.2.0
[ $code -ne 0 ] && ! has "$out" "both sides" && has "$out" "index.lock" && [ "$(head_of "$STABLE/Radicles")" = "$(at "$STABLE/Radicles" v0.1.0)" ] \
  && pass "release: a merge failure that is not a conflict has its own message" || fail "release merge failure: exit $code: $out"
run "$REHEARSED"
[ $code -ne 0 ] && ! has "$out" "both sides" && has "$out" "index.lock" && pass "i-rehearsed: the same" || fail "i-rehearsed merge failure: exit $code: $out"
rm -f "$STABLE/RadiclesFiles/.git/index.lock"
# The dev files: uncommitted, on another branch, a conflict: the stable part is done, the rest left for the lead.
setup
dev_before=$(at "$T/remotes/RadiclesFiles.git" dev)
echo "trying dev" > "$DEVFILES/Settings/Presets/units/filter/lpf/trying.scd"
echo "stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/stage.scd"
run "$REHEARSED"
[ $code -eq 0 ] && has "$out" "left for the lead" && [ -f "$DEVFILES/Settings/Presets/units/filter/lpf/trying.scd" ] \
  && [ "$(at "$T/remotes/RadiclesFiles.git" dev)" = "$dev_before" ] && [ -n "$(g "$T/remotes/RadiclesFiles.git" log --format=%s master | grep '^Rehearsal')" ] \
  && pass "dev files with uncommitted presets: stable part done, dev left for the lead" || fail "dirty dev files: exit $code: $out"
setup
q "$DEVFILES" checkout -b trying-something
echo "stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/stage.scd"
run "$REHEARSED"
[ $code -eq 0 ] && has "$out" "left for the lead" && has "$out" "trying-something" && [ "$(g "$DEVFILES" symbolic-ref -q --short HEAD)" = trying-something ] \
  && pass "dev files on another branch: left for the lead" || fail "dev files off branch: exit $code: $out"
setup
q "$W/RadiclesFiles" checkout dev; echo "one, on dev" > "$W/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
commit_all "$W/RadiclesFiles" "dev change"; q "$W/RadiclesFiles" push -q origin dev
dev_before=$(at "$T/remotes/RadiclesFiles.git" dev)
echo "one, on stage" > "$STABLE/RadiclesFiles/Settings/Presets/units/filter/lpf/one.scd"
run "$REHEARSED"
[ $code -eq 0 ] && has "$out" "left for the lead" && has "$out" "one.scd" && [ ! -e "$DEVFILES/.git/MERGE_HEAD" ] && clean "$DEVFILES" \
  && [ "$(at "$T/remotes/RadiclesFiles.git" dev)" = "$dev_before" ] && pass "a conflict between master and dev: no half-done merge, left for the lead" \
  || fail "dev merge conflict: exit $code: $out"

echo
[ $failures -eq 0 ] && echo "All passed." || echo "$failures failed."
exit $((failures > 0))
