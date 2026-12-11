# Planes prototype: switching to it and back

A prototype on the branch `explore/planes` (11 Dec 2026). It is never merged; what it showed is in `NOTE.md`, and the brief it follows is `BRIEF.md`.

## Try it on the dev Mac

When you are not performing and SuperCollider is not running Radicles:

```
cd ~/Library/Application\ Support/SuperCollider/downloaded-quarks/Radicles
git status                  # your own drafts stay where they are: they are untracked
git fetch origin
git switch explore/planes
```

Then in the SuperCollider IDE: **Language > Recompile Class Library**, and play the "Try this" list in `NOTE.md`.

The first `dpl 1 midi tune` writes the prototype's own MIDI file, `explore/planes/tune.mid` (it is ignored by git, so it never shows as a change).

## Back to dev

```
git switch dev
```

Then **Language > Recompile Class Library** again. Nothing the prototype did stays: it writes nothing into RadiclesFiles or RadiclesLibs, and `tune.mid` is ignored by git (delete it if you like).

## What is on the branch

- `Classes/Plane.sc`, `DPlane.sc`, `APlane.sc`, `GPlane.sc`: the planes (they replace the old stubs on this branch only).
- `Classes/Radicles/RadiclesCmdsPlanes.sc`: the commands `dpl`, `apl`, `gpl`, `plmap`, `plunmap`, `plwin`, registered by one line in `RadiclesCmdsBase.sc` (`this.loadPlaneCmds;`).
- `explore/planes/`: the mapping files (`miditofreq`, `pitchtofreq`, `randtofreq`), the plane data files (`weights1`, and `fixed1` for the tests), this README, the note and the brief.
- `Tests/cases/explore-planes.scd` and its snapshots.
