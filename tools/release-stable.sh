#!/usr/bin/env bash
# A release into the stable folder ("One Mac, two versions",
# docs/design/one-mac-two-versions.md, "A release"). Also the way back.
#
#   tools/release-stable.sh v0.8.0             put the stable version at v0.8.0
#   tools/release-stable.sh v0.8.0 --dry-run   only say what it would do (-n); changes nothing
#   tools/release-stable.sh v0.7.0             going back: the same, with the previous tag
#
# Run it when SuperCollider is not running, never in the days before a gig.
# 1. Checks everything first: the three folders in RadiclesStable are there,
#    SuperCollider is not running, the tag is on GitHub for Radicles,
#    RadiclesLibs and RadiclesFiles, the code has no edits, the files have no
#    changes outside Settings. Anything else: it stops, having changed nothing.
# 2. "I rehearsed" first (tools/i-rehearsed.sh), if the stable files have
#    presets saved on stage, so nothing of yours is ever overwritten.
# 3. RadiclesFiles: brings in GitHub's master (or, going back, the files at
#    the tag). If the same preset changed on both sides it stops, says which,
#    and puts the files back where they were. If master already holds a newer
#    release than the tag, it stops (the files would be ahead of the code).
# 4. Radicles and RadiclesLibs: fetch, and check out the tag (never a branch).
# Then restart the interpreter and read the startup line.
#
# Library presets saved on stage are kept on a rehearsal branch by
# i-rehearsed.sh; while that branch is not in the tag, the release stops,
# because it would take them out of the stable folder. They are safe on
# GitHub: --leave-rehearsal-branches releases anyway (not while a branch is
# only on this Mac because its push failed: i-rehearsed.sh pushes it).
# Never asks a question; exit code 0 = done, 1 = stopped, 2 = wrong use.
set -uo pipefail
NAME="release"
source "$(dirname "$0")/stable-common.sh" || exit 2

tag=""; leave=0
for arg in "$@"; do
  case $arg in
    -n|--dry-run) DRY=1 ;;
    --leave-rehearsal-branches) leave=1 ;;
    -h|--help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "$NAME: unknown option '$arg'."; tag=""; break ;;
    *) [ -z "$tag" ] && tag=$arg || { echo "$NAME: one tag only."; tag=""; break; } ;;
  esac
done
if [ -z "$tag" ]; then
  echo "Use: tools/release-stable.sh <tag> [--dry-run]   (a release tag, e.g. v0.8.0)"
  exit 2
fi
[ $DRY -eq 1 ] && say "dry run: only saying what would be done; nothing is changed."

# ---- 1. Look first; change nothing until everything is as expected.
for d in "$RAD" "$LIBS" "$FILES"; do
  is_repo "$d" || stop "$d is not there (or is not a git clone)." "The stable folder needs Radicles, RadiclesLibs and RadiclesFiles. Nothing was changed."
done
pgrep -x sclang >/dev/null 2>&1 && stop "SuperCollider is running (sclang)." \
  "Quit SuperCollider, then run this again. Nothing was changed."

read_changes "$RAD"; edits=$CHANGES
[ -n "$edits" ] && stop "The stable Radicles has edits, which it never should:" \
  "$(describe_changes "$edits")" "Nothing was changed. Ask the lead."
[ -n "$(branch_of "$RAD")" ] && stop "The stable Radicles is on branch '$(branch_of "$RAD")'; it only ever moves from tag to tag." \
  "Nothing was changed. Ask the lead."

read_changes "$LIBS"; lib_presets=$CHANGES
unexpected=$(echo "$lib_presets" | grep -Ev '^.. [^/]+/Settings/Presets/' || true)
[ -n "$unexpected" ] && stop "The stable libraries have changes that are not presets:" \
  "$(describe_changes "$unexpected")" "Nothing was changed. Ask the lead."
[ -n "$lib_presets" ] && stop "The stable libraries have presets saved into a library on stage:" \
  "$(describe_changes "$lib_presets")" \
  "Run tools/i-rehearsed.sh first: it keeps them on a branch on GitHub." \
  "(A release would take them out of the stable folder.) Nothing was changed."
lib_branch=$(branch_of "$LIBS")
case $lib_branch in
  ""|rehearsal-*) ;;
  *) stop "The stable libraries are on branch '$lib_branch', not at a release." "Nothing was changed. Ask the lead." ;;
esac

files_branch=$(branch_of "$FILES")
case $files_branch in
  ""|master|rehearsal-*) ;;
  *) stop "The stable files are on branch '$files_branch', not master." "Nothing was changed. Ask the lead." ;;
esac
read_changes "$FILES"
unexpected=$(echo "$CHANGES" | grep -v '^.. Settings/' || true)
[ -n "$unexpected" ] && stop "The stable files have changes outside Settings, which a release does not expect:" \
  "$(describe_changes "$unexpected")" "Nothing was changed. Ask the lead."
read_changes "$FILES" Settings; files_changes=$CHANGES

# The tag, on GitHub, for all three.
missing=()
rad_tag=""; libs_tag=""; files_tag=""
for d in "$RAD" "$LIBS" "$FILES"; do
  c=$(remote_tag "$d" "$tag") || stop "Could not reach GitHub for $(basename "$d")." "Nothing was changed. Run this again when online."
  [ -z "$c" ] && missing+=("$(basename "$d")")
  local_c=$(commit_of "$d" "refs/tags/$tag")
  [ -n "$c" ] && [ -n "$local_c" ] && [ "$c" != "$local_c" ] && \
    stop "Tag $tag of $(basename "$d") is not the same here as on GitHub (it was moved)." "Nothing was changed. Ask the lead."
  case $d in "$RAD") rad_tag=$c ;; "$LIBS") libs_tag=$c ;; *) files_tag=$c ;; esac
done
if [ ${#missing[@]} -gt 0 ]; then
  stop "Tag $tag is not on GitHub for: ${missing[*]}." \
    "A release puts the same tag on Radicles, RadiclesLibs and RadiclesFiles. Nothing was changed."
fi

from=$(where "$RAD")
# Going back is when the tag is older than what the stable Radicles is at now.
if [ "$(commit_of "$RAD" HEAD)" = "$rad_tag" ]; then direction=same
elif contains "$RAD" "$rad_tag" HEAD; then direction=back
else direction=forward; fi
# The files go with the code: forward, they get GitHub's master (which holds
# the tag); back, they are put at the tag itself. At the same tag they stay
# as they are: on master, or at the tag after going back.
if [ $direction = back ] || { [ $direction = same ] && [ "$files_branch" != master ]; }; then files_mode=tag
else files_mode=master; fi

if [ $DRY -eq 1 ]; then
  case $direction in
    same) say "the stable Radicles is already at $tag." ;;
    back) say "would go back from $from to $tag (code, libraries and files)." ;;
    *) say "would go from $from to $tag (code, libraries and files)." ;;
  esac
  if [ -n "$files_changes" ]; then
    say "first, \"I rehearsed\" (the stable files have presets saved on stage):"
    "$TOOLS_DIR/i-rehearsed.sh" --dry-run | grep -v 'dry run' | sed 's/^/  /'
  fi
  [ -n "$lib_branch" ] && say "the stable libraries are on $lib_branch (presets from a rehearsal): it would stop if $tag does not contain it, unless --leave-rehearsal-branches."
  case $files_branch in rehearsal-*) say "the stable files are on $files_branch (a rehearsal after going back): it would stop if the files it brings do not contain it, unless --leave-rehearsal-branches." ;; esac
  if [ $files_mode = master ] && [ -n "$(commit_of "$FILES" "refs/tags/$tag")" ]; then
    newer=$(g "$FILES" tag --merged origin/master --no-merged "$tag" 2>/dev/null | tr '\n' ' ')
    [ -n "$newer" ] && say "would stop: the files' master (as last fetched) already holds a newer release than $tag: $newer"
  fi
  if [ $files_mode = tag ]; then
    say "would put the stable files at $tag (no branch)."
  else
    say "would fetch the stable files and bring in GitHub's master (it holds $tag); if the same preset changed on both sides it would stop and say which."
  fi
  say "would fetch Radicles and RadiclesLibs and check out $tag in both."
  say "dry run: nothing was changed."
  exit 0
fi

# ---- 2. Fetch (this changes nothing in the folders' files).
for d in "$RAD" "$LIBS" "$FILES"; do
  g "$d" fetch -q --tags origin 2>/dev/null || stop "Could not fetch $(basename "$d") from GitHub." "The folders' files were not changed. Run this again when online."
done
for d in "$RAD" "$LIBS" "$FILES"; do
  [ -n "$(commit_of "$d" "refs/tags/$tag")" ] || stop "Tag $tag did not arrive in $(basename "$d")." "The folders' files were not changed. Ask the lead."
done

# Forward, the files get GitHub's master: if it already holds a newer release
# than the tag, the files would be ahead of the code.
if [ $files_mode = master ]; then
  newer=$(g "$FILES" tag --merged origin/master --no-merged "$tag" 2>/dev/null | tr '\n' ' ')
  [ -n "$newer" ] && stop "GitHub's master of RadiclesFiles already holds a newer release than $tag: ${newer% }." \
    "Bringing it in would put the files ahead of the code. Release the newest tag (then, to have $tag," \
    "go back to it with this same script), or ask the lead. Nothing was changed."
fi

# ---- 3. "I rehearsed" first.
if [ -n "$files_changes" ]; then
  say "first, \"I rehearsed\": the stable files have presets saved on stage."
  "$TOOLS_DIR/i-rehearsed.sh" | sed 's/^/  /'
  [ "${PIPESTATUS[0]}" -eq 0 ] || stop "\"I rehearsed\" stopped (above), so the release did not go on." \
    "The code and libraries are still at $from."
  files_branch=$(branch_of "$FILES")
  read_changes "$FILES"
  [ -n "$CHANGES" ] && stop "The stable files still have changes after \"I rehearsed\"." "The code and libraries are still at $from. Ask the lead."
fi

# ---- Rehearsal branches the release would leave behind.
left=(); unpushed=()
note_left() { # folder, branch, name
  left+=("$3 branch $2")
  [ "$(remote_branch "$1" "$2")" = "$(commit_of "$1" HEAD)" ] || unpushed+=("$3 branch $2")
}
if [ -n "$lib_branch" ] && ! contains "$LIBS" HEAD "$libs_tag"; then note_left "$LIBS" "$lib_branch" RadiclesLibs; fi
if [ $files_mode = tag ]; then files_to=$files_tag
else files_to=$(commit_of "$FILES" origin/master); fi
case $files_branch in
  rehearsal-*) contains "$FILES" HEAD "$files_to" || note_left "$FILES" "$files_branch" RadiclesFiles ;;
esac
if [ ${#unpushed[@]} -gt 0 ]; then
  stop "Presets from a rehearsal are on a branch that is not on GitHub (its push failed): ${unpushed[*]}." \
    "They are only on this Mac, and a release would take them out of the stable folder." \
    "Run tools/i-rehearsed.sh when online (it pushes the branch), then this again." \
    "The code and libraries are still at $from."
fi
if [ ${#left[@]} -gt 0 ]; then
  if [ $leave -eq 0 ]; then
    stop "Presets from a rehearsal are on a branch that $tag does not contain: ${left[*]}." \
      "A release would take them out of the stable folder. They are safe on GitHub." \
      "Ask the lead to merge them first, or run again with --leave-rehearsal-branches." \
      "The code and libraries are still at $from."
  fi
  say "leaving ${left[*]} on GitHub, as asked (--leave-rehearsal-branches)."
fi

# ---- 4. The files first: if they stop, the code has not moved, and the files
# go back to where they were.
files_was=$(commit_of "$FILES" HEAD); files_was_branch=$(branch_of "$FILES")
files_back() {
  if [ -n "$files_was_branch" ]; then g "$FILES" checkout -q "$files_was_branch" 2>/dev/null
  else g "$FILES" checkout -q --detach "$files_was" 2>/dev/null; fi
}
if [ $files_mode = tag ]; then
  g "$FILES" checkout -q --detach "$tag" || stop "Could not put the stable files at $tag." "The code and libraries are still at $from. Ask the lead."
  say "stable files: at $tag."
else
  contains "$FILES" "$files_tag" origin/master || stop "Tag $tag of RadiclesFiles is not on GitHub's master." \
    "The code and libraries are still at $from. Ask the lead."
  if [ "$files_branch" != master ]; then
    g "$FILES" checkout -q master || stop "Could not put the stable files on master." "The code and libraries are still at $from. Ask the lead."
  fi
  if ! contains "$FILES" origin/master HEAD; then
    try_merge "$FILES" origin/master || { r=$?; files_back; stop_merge $r \
      "The stable files are back where they were ($(where "$FILES")); the code and libraries are still at $from."; }
  fi
  if [ -n "$(g "$FILES" rev-list origin/master..HEAD 2>/dev/null)" ]; then
    g "$FILES" push -q origin HEAD:master 2>/dev/null || say "could not push the stable files' merge to GitHub: the lead pushes it."
  fi
  say "stable files: GitHub's master, which holds $tag."
fi

# ---- 5. The code and the libraries: the tag, never a branch.
for d in "$RAD" "$LIBS"; do
  g "$d" checkout -q --detach "$tag" || stop "Could not check out $tag in $(basename "$d")." "Ask the lead: the folders may now be at different versions."
done
[ "$(commit_of "$RAD" HEAD)" = "$rad_tag" ] && [ "$(commit_of "$LIBS" HEAD)" = "$libs_tag" ] \
  || stop "After the release the code or the libraries are not at $tag." "Ask the lead."

case $direction in
  same) say "the stable version was already at $tag: code, libraries and files are up to date." ;;
  back) say "went back from $from to $tag: code, libraries and files." ;;
  *) say "the stable version is now at $tag: code, libraries and files (it was at $from)." ;;
esac
say "restart SuperCollider's interpreter (Language > Reboot Interpreter) and read the startup line: it should say Radicles $tag (stable)."
[ $direction != same ] && say "to go back: tools/release-stable.sh $from"
exit 0
