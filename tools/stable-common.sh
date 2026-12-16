# Shared by tools/release-stable.sh and tools/i-rehearsed.sh (sourced, not run).
# "One Mac, two versions" (docs/design/one-mac-two-versions.md), piece 7.
#
# The folders, as in the note; each can be overridden for a test:
#   RADICLES_STABLE      the stable folder (RadiclesStable, with Radicles,
#                        RadiclesLibs and RadiclesFiles in it)
#   RADICLES_DEV_FILES   the dev version's files (Extensions/RadiclesFiles)
#   RADICLES_MAC         the Mac's name in a rehearsal's commit message
SC_SUPPORT="$HOME/Library/Application Support/SuperCollider"
STABLE=${RADICLES_STABLE:-$SC_SUPPORT/RadiclesStable}
DEV_FILES=${RADICLES_DEV_FILES:-$SC_SUPPORT/Extensions/RadiclesFiles}
RAD="$STABLE/Radicles"
LIBS="$STABLE/RadiclesLibs"
FILES="$STABLE/RadiclesFiles"
TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

export GIT_OPTIONAL_LOCKS=0   # reading a folder's state never writes to it
export GIT_TERMINAL_PROMPT=0  # never wait for a password: fail instead
export GIT_MERGE_AUTOEDIT=no  # a merge never opens an editor

DRY=0
say() { echo "$NAME: $*"; }
item() { echo "      $*"; }
# Stops the script: what was found, then (optionally) what it means.
stop() {
  echo "$NAME: STOPPED. $1"
  shift
  local line
  for line in "$@"; do echo "$line" | sed 's/^/  /'; done
  exit 1
}

g() { git -C "$1" -c core.quotePath=false "${@:2}"; }
is_repo() { [ -d "$1" ] && [ "$(g "$1" rev-parse --show-toplevel 2>/dev/null)" = "$(cd "$1" && pwd -P)" ]; }
branch_of() { g "$1" symbolic-ref -q --short HEAD 2>/dev/null; }
commit_of() { g "$1" rev-parse -q --verify "$2^{commit}" 2>/dev/null; }
short() { g "$1" rev-parse --short "$2" 2>/dev/null; }
# The tag HEAD is exactly at, or its short commit.
where() {
  local t
  t=$(g "$1" describe --tags --exact-match HEAD 2>/dev/null) && { echo "$t"; return; }
  [ -n "$(branch_of "$1")" ] && echo "branch $(branch_of "$1") ($(short "$1" HEAD))" || short "$1" HEAD
}
# Is commit $2 already contained in commit $3 (both known in folder $1)?
contains() { [ -n "$2" ] && [ -n "$3" ] && g "$1" merge-base --is-ancestor "$2" "$3" 2>/dev/null; }

# Every change git sees in folder $1 (new, changed, deleted; ignored files
# left out), optionally only under the paths given, into CHANGES: one
# "XY path" line each, the path as it is (no quotes, spaces kept). If git
# cannot say, the script stops: a failure never reads as "no changes".
read_changes() {
  local raw entry skip=0
  CHANGES=""
  if ! raw=$(g "$1" status --porcelain -z -uall -- "${@:2}" 2>/dev/null | tr '\0' '\n'; exit "${PIPESTATUS[0]}"); then
    stop "Could not read the state of $1 (git status failed):" \
      "$(g "$1" status 2>&1 | head -2)" "It stopped there. Ask the lead."
  fi
  while IFS= read -r entry; do
    [ $skip -eq 1 ] && { skip=0; continue; }   # the old name of a rename
    [ -z "$entry" ] && continue
    case ${entry:0:1} in R|C) skip=1 ;; esac
    CHANGES+="$entry"$'\n'
  done <<< "$raw"
  CHANGES=${CHANGES%$'\n'}
}
# The same lines, said plainly: "new      Settings/…".
describe_changes() {
  local line xy path what
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    xy=${line:0:2}; path=${line:3}
    case $xy in
      '??'|A*) what="new" ;;
      *D*) what="deleted" ;;
      *) what="changed" ;;
    esac
    item "$(printf '%-8s %s' "$what" "$path")"
  done <<< "$1"
}
count_lines() { [ -z "$1" ] && echo 0 || echo "$1" | grep -c .; }
presets() { local n; n=$(count_lines "$1"); [ "$n" -eq 1 ] && echo "1 preset" || echo "$n presets"; }

# The commit a tag names on GitHub ("" if the tag is not there); fails if
# GitHub cannot be asked. Asking changes nothing in the folder.
remote_tag() {
  local out
  out=$(g "$1" ls-remote origin "refs/tags/$2" "refs/tags/$2^{}" 2>/dev/null) || return 1
  # An annotated tag is listed twice; the "^{}" line is the commit it names.
  echo "$out" | awk '{ if ($2 ~ /\^\{\}$/) peeled=$1; else plain=$1 } END { print (peeled != "" ? peeled : plain) }'
}
# The commit branch $2 is at on GitHub ("" if it is not there); fails if
# GitHub cannot be asked.
remote_branch() {
  local out
  out=$(g "$1" ls-remote origin "refs/heads/$2" 2>/dev/null) || return 1
  echo "$out" | awk 'NR==1 {print $1}'
}

# Merges $2 into folder $1. Returns 0 when done; 1 on a conflict (the files
# in MERGE_BOTH), 2 on any other failure (git's words in MERGE_ERROR). Either
# way no merge is left half-done.
try_merge() {
  MERGE_BOTH=""; MERGE_ERROR=""
  local out
  out=$(g "$1" merge -q --no-edit "$2" 2>&1) && return 0
  MERGE_BOTH=$(g "$1" diff --name-only --diff-filter=U 2>/dev/null)
  if g "$1" rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1; then
    g "$1" merge --abort >/dev/null 2>&1
  fi
  [ -n "$MERGE_BOTH" ] && return 1
  MERGE_ERROR=$(echo "$out" | grep -v '^[[:space:]]*$' | head -3)
  return 2
}

mac_name() {
  [ -n "${RADICLES_MAC:-}" ] && { echo "$RADICLES_MAC"; return; }
  scutil --get ComputerName 2>/dev/null || hostname -s 2>/dev/null || echo "this Mac"
}
slug() { echo "$1" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-//; s/-$//'; }
if stat --version >/dev/null 2>&1; then mtime() { stat -c %Y "$1" 2>/dev/null || echo 0; }  # GNU (the cloud)
else mtime() { stat -f %m "$1" 2>/dev/null || echo 0; }; fi                                 # macOS

# Stops after try_merge failed ($1 = its return code); the lines after it
# say where things are.
stop_merge() {
  if [ "$1" -eq 1 ]; then
    stop "These presets were changed here and on the other Mac (both sides):" \
      "$(echo "$MERGE_BOTH" | sed 's/^/    /')" \
      "Nothing is lost: this Mac's versions are a commit in the stable files (in the folder, as you saved them);" \
      "the other Mac's are on GitHub. The lead shows you both and you choose." "${@:2}"
  fi
  stop "Could not bring GitHub's master into the stable files. It is not a conflict; git said:" \
    "$(echo "$MERGE_ERROR" | sed 's/^/    /')" "${@:2}" "Ask the lead."
}

# Pushes rehearsal branch $2 of folder $1 ($3 names it) if GitHub does not
# have it as it is here: a push that failed before is made now.
push_rehearsal_branch() {
  local remote
  remote=$(remote_branch "$1" "$2") \
    || stop "Could not reach GitHub for $3." "The presets are a commit on branch $2 in the folder; run this again when online."
  [ "$remote" = "$(commit_of "$1" HEAD)" ] && return 0
  if [ $DRY -eq 1 ]; then say "would push branch $2 of $3 (GitHub does not have it as it is here)."; return 0; fi
  g "$1" push -q -u origin "$2" 2>/dev/null \
    || stop "Could not push branch $2 of $3 to GitHub." "The presets are a commit on that branch in the folder; run this again when online."
  say "pushed branch $2 of $3 to GitHub."
}
