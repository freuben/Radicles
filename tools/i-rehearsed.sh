#!/usr/bin/env bash
# "I rehearsed": keeps the presets saved on stage with the stable version
# ("One Mac, two versions", docs/design/one-mac-two-versions.md, "I rehearsed").
#
#   tools/i-rehearsed.sh            do it
#   tools/i-rehearsed.sh --dry-run  only say what it would do (-n); changes nothing
#
# 1. RadiclesStable/RadiclesFiles: lists what changed in Settings, commits it on
#    master as "Rehearsal, <date>, <Mac>" and pushes it. No file in the folder
#    changes. If the same preset changed on the other Mac too, it stops and says
#    which: nothing is lost, both are commits.
# 2. The dev files (Extensions/RadiclesFiles): merges master into dev and pushes,
#    so the presets from the stage are in the dev version too.
# 3. RadiclesStable/RadiclesLibs: presets saved into a library on stage are
#    committed on a branch of their own (rehearsal-…) and pushed; the lead puts
#    them into RadiclesLibs dev by pull request.
# 4. Names the recordings kept with block presets since the last commit: git
#    does not carry sound files, so they are copied to the other Mac by hand.
# It stops, before changing anything, on a change it does not expect (anything
# outside Settings in the files, anything but presets in the libraries).
# Never asks a question; exit code 0 = done, 1 = stopped, 2 = wrong use.
set -uo pipefail
NAME="i-rehearsed"
source "$(dirname "$0")/stable-common.sh" || exit 2

for arg in "$@"; do
  case $arg in
    -n|--dry-run) DRY=1 ;;
    -h|--help) sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "$NAME: unknown option '$arg'. Use: tools/i-rehearsed.sh [--dry-run]"; exit 2 ;;
  esac
done
[ $DRY -eq 1 ] && say "dry run: only saying what would be done; nothing is changed."

# ---- Look first; change nothing until everything is as expected.
is_repo "$FILES" || stop "The stable files are not there (or not a git clone): $FILES"
files_branch=$(branch_of "$FILES")
case $files_branch in
  master|rehearsal-*|"") ;;
  *) stop "The stable files are on branch '$files_branch', not master: $FILES" \
          "Nothing was changed. Ask the lead." ;;
esac
unexpected=$(changes "$FILES" | grep -v '^.. Settings/' || true)
[ -n "$unexpected" ] && stop "The stable files have changes outside Settings, which this does not expect:" \
  "$(describe_changes "$unexpected")" "Nothing was changed. Ask the lead."
files_changes=$(changes "$FILES" Settings)

lib_changes=""
if is_repo "$LIBS"; then
  unexpected=$(changes "$LIBS" | grep -Ev '^.. [^/]+/Settings/Presets/' || true)
  [ -n "$unexpected" ] && stop "The stable libraries have changes that are not presets, which this does not expect:" \
    "$(describe_changes "$unexpected")" "Nothing was changed. Ask the lead."
  lib_changes=$(changes "$LIBS")
  lib_branch=$(branch_of "$LIBS")
  case $lib_branch in
    rehearsal-*|"") ;;
    *) [ -n "$lib_changes" ] && stop "The stable libraries are on branch '$lib_branch', not at a release: $LIBS" \
         "Nothing was changed. Ask the lead." ;;
  esac
fi

today=$(date '+%-d %b %Y')
mac=$(mac_name)
message="Rehearsal, $today, $mac"
new_branch="rehearsal-$(date '+%Y-%m-%d-%H%M')-$(slug "$mac")"

# Recordings kept with block presets since the files' last commit.
recordings=""
rec_dir="$FILES/SoundFiles/Play/recordings"
if [ -d "$rec_dir" ]; then
  since=$(g "$FILES" log -1 --format=%ct 2>/dev/null || echo 0)
  while IFS= read -r f; do
    [ -n "$f" ] && [ "$(mtime "$f")" -ge "$since" ] && recordings+="SoundFiles/Play/recordings/${f#"$rec_dir"/}"$'\n'
  done < <(find -L "$rec_dir" -type f ! -name '.*' 2>/dev/null | LC_ALL=C sort)
fi

# ---- 1. The stable files.
master_moved=0
if [ -z "$files_changes" ]; then
  say "stable files: no new, changed or deleted presets."
else
  say "stable files: $(presets "$files_changes") saved on stage:"
  describe_changes "$files_changes"
fi
if [ "$files_branch" = master ]; then
  if [ $DRY -eq 1 ]; then
    [ -n "$files_changes" ] && say "would commit them on master as \"$message\", bring in what the other Mac pushed, and push to GitHub (if the same preset changed on both sides it would stop and say which)."
  else
    if [ -n "$files_changes" ]; then
      g "$FILES" add -A -- Settings && g "$FILES" commit -q -m "$message" \
        || stop "Could not commit the presets in $FILES." "The presets are still in the folder, uncommitted. Ask the lead."
      say "committed them on master as \"$message\"."
    fi
    g "$FILES" fetch -q origin \
      || stop "Could not reach GitHub for the stable files." "Presets are kept in the folder (as a commit if there were any); run this again when online."
    if ! contains "$FILES" origin/master HEAD; then
      if ! g "$FILES" merge -q --no-edit origin/master >/dev/null 2>&1; then
        both=$(g "$FILES" diff --name-only --diff-filter=U)
        g "$FILES" merge --abort 2>/dev/null
        stop "These presets were changed here and on the other Mac (both sides):" \
          "$(echo "$both" | sed 's/^/    /')" \
          "Nothing is lost: this Mac's versions are a commit in the stable files (still in the folder, as you saved them);" \
          "the other Mac's are on GitHub. The lead shows you both and you choose."
      fi
    fi
    if [ -n "$(g "$FILES" rev-list origin/master..HEAD 2>/dev/null)" ]; then
      g "$FILES" push -q origin HEAD:master \
        || stop "Could not push the stable files to GitHub." "The presets are a commit in the folder; run this again when online."
      say "pushed to GitHub (master)."
      master_moved=1
    fi
  fi
elif [ -n "$files_changes" ]; then
  # Gone back to an older release (no branch), or already on a rehearsal branch.
  target=${files_branch:-$new_branch}
  if [ $DRY -eq 1 ]; then
    say "the stable files are not on master (an older release was put back), so it would commit them on branch $target, not master, and push that branch."
  else
    if [ -z "$files_branch" ]; then
      g "$FILES" checkout -q -b "$target" || stop "Could not make branch $target in $FILES." "The presets are still in the folder, uncommitted."
    fi
    g "$FILES" add -A -- Settings && g "$FILES" commit -q -m "$message" \
      || stop "Could not commit the presets in $FILES." "The presets are still in the folder, uncommitted. Ask the lead."
    g "$FILES" push -q -u origin "$target" \
      || stop "Could not push branch $target of the stable files to GitHub." "The presets are a commit in the folder; run this again when online."
    say "the stable files are not on master (an older release was put back): committed as \"$message\" on branch $target and pushed. The lead puts it into master."
  fi
fi

# ---- 2. The dev files: master into dev.
lead_notes=()
if [ "$files_branch" = master ]; then
  if ! is_repo "$DEV_FILES"; then
    lead_notes+=("the dev files are not there ($DEV_FILES): master was not merged into dev.")
  elif [ "$(branch_of "$DEV_FILES")" != dev ]; then
    lead_notes+=("the dev files are on '$(branch_of "$DEV_FILES")', not dev: master was not merged into dev.")
  elif [ -n "$(changes "$DEV_FILES")" ]; then
    lead_notes+=("the dev files have uncommitted changes (saved while trying dev): master is merged into dev after the lead commits them.")
  elif [ $DRY -eq 1 ]; then
    say "would merge master into dev in the dev files and push, so the presets from the stage are in the dev version too."
  else
    if ! g "$DEV_FILES" fetch -q origin; then
      lead_notes+=("could not reach GitHub for the dev files: master was not merged into dev.")
    elif ! { contains "$DEV_FILES" origin/dev HEAD || g "$DEV_FILES" merge -q --ff-only origin/dev >/dev/null 2>&1; }; then
      lead_notes+=("the dev files and GitHub's dev have both moved on: master was not merged into dev.")
    elif ! contains "$DEV_FILES" origin/master HEAD && ! g "$DEV_FILES" merge -q --no-edit origin/master >/dev/null 2>&1; then
      both=$(g "$DEV_FILES" diff --name-only --diff-filter=U | tr '\n' ' ')
      g "$DEV_FILES" merge --abort 2>/dev/null
      lead_notes+=("these presets differ in master and dev: $both; master was not merged into dev.")
    else
      if [ -n "$(g "$DEV_FILES" rev-list origin/dev..HEAD 2>/dev/null)" ]; then
        if g "$DEV_FILES" push -q origin HEAD:dev; then say "dev files: master merged into dev and pushed."
        else lead_notes+=("could not push the dev files: master is merged into dev on this Mac only."); fi
      else
        say "dev files: already have everything in master."
      fi
    fi
  fi
fi

# ---- 3. Presets saved into a library on stage.
if [ -n "$lib_changes" ]; then
  say "stable libraries: $(presets "$lib_changes") saved into a library on stage:"
  describe_changes "$lib_changes"
  lib_target=${lib_branch:-$new_branch}
  if [ $DRY -eq 1 ]; then
    say "would commit them on branch $lib_target of RadiclesLibs (made from $(where "$LIBS")) and push that branch; the lead then opens a pull request into RadiclesLibs dev."
  else
    if [ -z "$lib_branch" ]; then
      g "$LIBS" checkout -q -b "$lib_target" || stop "Could not make branch $lib_target in $LIBS." "The library presets are still in the folder, uncommitted."
    fi
    g "$LIBS" add -A -- ':(glob)*/Settings/Presets/**' && g "$LIBS" commit -q -m "$message" \
      || stop "Could not commit the library presets in $LIBS." "They are still in the folder, uncommitted. Ask the lead."
    g "$LIBS" push -q -u origin "$lib_target" \
      || stop "Could not push branch $lib_target of RadiclesLibs." "The library presets are a commit in the folder; run this again when online."
    say "committed them on branch $lib_target of RadiclesLibs and pushed it; next, the lead opens a pull request into RadiclesLibs dev."
  fi
fi

# ---- 4. Sound files git does not carry.
if [ -n "$recordings" ]; then
  say "recordings kept with presets since the last commit (git does not carry sound files: copy them to the other Mac by hand):"
  while IFS= read -r r; do [ -n "$r" ] && item "$r"; done <<< "$recordings"
fi

for n in ${lead_notes[@]+"${lead_notes[@]}"}; do say "left for the lead: $n"; done
if [ $DRY -eq 1 ]; then
  say "dry run: nothing was changed."
else
  [ $master_moved -eq 1 ] && say "on the other Mac, next time: its stable files pull master and its dev files pull dev (ask the lead)."
  say "done."
fi
exit 0
