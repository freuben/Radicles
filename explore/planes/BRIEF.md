# Brief: prototype "Planes": one DPlane, one APlane, one GPlane

*For Federico to read before anything is built. Nothing starts until he says so.*

- **Line:** prototype. Never a pull request, never merged. It ends in a short note and something to hear and see. A kept idea is rebuilt later from `dev`, with a design note and tests.
- **Model:** Opus. The pieces are small and each can be heard and checked.
- **Go-ahead:** Federico's answers on 11 Dec 2026 (below), once he approves this brief.
- **Copy of the code:** branch `explore/planes` from `dev`, in a worktree of its own (never the main checkout).

## What a plane is here

From Federico's draft ("Planes, Sparks and Points", Oct 2026): a **plane** says *what*. It is a set of values that change over time and hold what is true now, with no events of its own. **Sparks** (when), **sieves** (filters) and **points** (sound per spark) come later and are not built here.

Each value of a plane is a control bus. A plane from a file or a generator sets its buses from the language; a plane from analysis writes them on the server. Without points, a plane is **heard by a block following it**: a block's argument is mapped to a plane's value through a mapping.

## Commands

Shape: type of plane, plane number, kind, then the file or input.

| Command | Does | Values |
| --- | --- | --- |
| `dpl 1 midi tune` | DPlane 1 plays the MIDI file `tune` (SimpleMIDIFile, in wslib) on the Radicles clock, looping. The values change at each note. | `pitch` (MIDI note), `vel` (0–127), `dur` (seconds) |
| `apl 1 pch track1` or `apl 1 pch in1` | APlane 1 tracks pitch and amplitude of a track's output (`track1`) or a hardware input (`in1`, the microphone). One kind, both values. | `freq` (Hz), `amp` (0–1), `found` (1 when a pitch was found, 0 in silence or noise) |
| `gpl 1 rand` | GPlane 1 makes random values at a rate | `val` (0–1) |
| `gpl 1 rand weights1` | the same, chosen by weight from the data file `weights1` | `val` |
| `plmap dpl1 block1 miditofreq` | block 1 follows DPlane 1 through the mapping file `miditofreq` | |
| `plmap dpl1 block1 pitch freq` | quick form, no file: block 1's `freq` follows `pitch` as it is, unscaled | |
| `plunmap dpl1 block1` | the block stops following, and keeps its last values | |
| `dpl 1 stop`, `apl 1 stop`, `gpl 1 stop` | the plane stops; its buses keep their last values | |
| `plwin` | opens the planes window | |

Every command posts the SuperCollider code it runs, like all Radicles commands. Names are given without `.scd` or `.mid`, as elsewhere in Radicles. The exact words (`plunmap`, `plwin`, the `stop` form, the GPlane's rate argument) are the prototype's best guess. The note lists them for Federico to choose.

## Files

- **A mapping file** (`miditofreq`) says which plane value drives which block argument, with a conversion, and whether the argument follows the value continuously (`\follow`) or reads it once per note (`\sample`, useful once there are points):
  ```
  (
  desc: "MIDI notes to a sine block",
  map: [
    pitch: [\freq, {|v| v.midicps}],
    vel:   [\amp,  {|v| v / 127}],
    dur:   [\lag,  {|v| v.min(1)}]
  ],
  mode: \follow
  )
  ```
  The same file works for any plane with those values, on any block with those arguments.
- **A plane data file** (`weights1`) holds values and their weights for `gpl rand`, in the same `(desc:, …)` shape.
- **Where they will live**, for the planes design note (recommended, not built here): mappings and plane data are library units, one file each, in the new layout: `<library>/Files/PlaneMap/<name>.scd` and `<library>/Files/PlaneData/<name>.scd`. MIDI files are material, like sound files: `RadiclesFiles/MIDIFiles/`.
- **In the prototype** everything lives in its own folder, `explore/planes/`, which includes a small MIDI file the prototype writes itself, `tune`, so it works with nothing else. A full path to any `.mid` also works.

## The planes window

One row per plane: its name and kind, then one slider and number per value, moving about 15 times a second. It only shows values and never sets them.

## Done when

1. In a normal session (`Radicles.start`, `start 2`, a sine block on track 1, `lp 2 marilyn1` on track 2):
   - **DPlane:** `dpl 1 midi tune` and `plmap dpl1 block1 miditofreq` play the tune as a gliding sine line. Long notes slide slowly into the next, because `dur` sets the glide.
   - **APlane:** `apl 1 pch track2` with a mapping makes the sine follow `marilyn1`'s pitch, and its loudness follow her amplitude.
   - **GPlane:** `gpl 1 rand` drives an argument with random values.
   - **Window:** `plwin` shows all three moving.
2. `explore/planes/NOTE.md`:
   - what each plane showed, and what was easy or hard;
   - what it suggests for the draft's open questions (token, clock, how values map to arguments, follow or sample, where planes appear in the mixer, the document and the GUI);
   - what it means for the points prototype;
   - a ten-minute **Try this** list with exact commands and what to hear and see.

   Plus `explore/planes/README.md` (switching to the branch and back).
3. A few tests of the posted code and of the buses taking values. They run in the cloud, with the whole suite run once to show nothing else broke.
4. **Nothing runs on the Mac** while Federico is using it. A compile check is fine. The note says what still needs hearing on the Mac.

## Rules for this session

- Decisions that are Federico's (names, syntax, behaviour a performer notices) are built on the best guess and listed in the note with a recommended answer.
- It touches no file the other builders are writing today (the mixer, the library reader, the startup line): commands go in a new file of their own.
- It never writes into RadiclesLibs or RadiclesFiles.
- Stage files by exact name; the repository is public.
- Commit and push the branch, with the model's attribution line.
- About 5–6 hours, in order D, A, G, so the DPlane can be heard first if the day runs short.

## Report back

What was built; each command with the code it posts; the Try this list; run links; questions for Federico with a recommended answer; anything not done.
