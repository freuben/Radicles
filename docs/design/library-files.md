# Library files: one file per unit

Status: **Decided in part, 10 Dec 2026: questions 1 and 2 are answered (at
the end) and pieces 1 to 5 may be built; question 6 answered 11 and 12 Dec
(at the end), piece 6 built 12 Dec. Model: Fable.**
The first side line. It builds on Federico's draft of the same name
(`draft-library-files.md`, 23 Nov): everything decided or observed there is
kept. Where this note proposes something different or new it says
**(new)** or **(differs)**.

## What changes

**For the performer: nothing typed, heard or seen.** `fx`, `blk`, `fxs`,
`blks`, `imp`, the menus and the windows are as they are. The posted code
is meant to be the same character for character, so **no snapshot should
change**; any that does is listed in its PR as a finding, not accepted.

Two things a performer could notice:

- A unit file with a mistake in it takes out **that unit only**, and the
  warning names it (`the library file RAVE/Files/Filter/nnt.scd did not
  load: …`, today's sentence). Today one mistake takes out every unit of
  the library file.
- No unit can be left quietly without sliders and ramps: there is no
  separate spec copy to forget.

**For someone writing a library:**

- A unit is one file, `Files/Filter/pch.scd`, holding its definition with
  the `->` specs and its description. Edit it, save, use it: no recompile,
  as today.
- `SynthDefFile.write(\filter, \myfx, {…}, "what it does")` is typed as
  before and writes that one file. `SynthFiles`, `SpecFiles` and
  `DescriptionFiles` are no longer written.
- git shows one changed file per changed unit; two people editing two
  units no longer conflict.

## What exists today

- A library is a folder with `Files/`: Main is `Radicles/Files`, the others
  are the folders of RadiclesLibs (`EmptyLib`, `FedLib`, `MarkLib`, `RAVE`,
  `SpectralLib`, `UserLib`). `imp` calls `Radicles.selLibs`, which sets
  `Radicles.excludeLibs`.
- All reading and writing is in `Classes/ModFile.sc`: `ModFile` (`whichFile`,
  `loadLibs`, `array`, `read`, `write`, `remove`, `loadFile`, `fileText`)
  and `SynthFile`, `SpecFile`, `DescriptionFile`, `SynthDefFile`,
  `ControlFile`, `DataFile`, `PresetFile`.
- **Nothing is loaded when Radicles starts.** Every `SynthFile.read` or
  `SpecFile.read` loads the whole file of Main and of each selected
  library, each time; Main comes first and the first unit of a name wins.
- `SynthDefFile.write` is the only thing that writes units, and only when
  someone evaluates it by hand (no command does). It writes the definition
  to `SynthDefFiles`, then three copies: the plain function
  (`Function:specFunc`, in `Extensions/extFunction.sc`) to `SynthFiles`,
  the specs (`Function:specArr`, plus an `extraArgs` list) to `SpecFiles`,
  the description to `DescriptionFiles`. It asks in a window before
  replacing a unit.
- Since PR #138 these files are written one unit per line; files written
  before still hold everything on a few lines (every file looked at here
  still does).
- Three places read `SynthFiles/<Type>.scd` by its path, not through
  `SynthFile`: `RadUnit.libraryOf` (`RadUnitPresets.sc`),
  `RadUnit.prLibraryNames` (`RadUnitLibraries.sc`) and `Space.initSpace`.

**Counted on 10 Dec** (by a script reading the files, not by SuperCollider;
piece 1 repeats it properly): 192 units with a definition, 139 in Main and
53 in RadiclesLibs. The copies differ from the definitions in these ways:

- Ten RAVE effects (`nnt4D`, `nntImprov`, `afterImprov`, …) have specs
  for controls that are not arguments (`sig1`, `sig2`, …), given through
  `extraArgs`. They exist only in `SpecFiles`.
- `sinekey` and `sinekey2` have `lag = 0.01 => [0, 0.1]` in the definition
  (`=>`, not `->`); the spec is only in the copy.
- Main's `SpecFiles/Block.scd` and `DescriptionFiles/Block.scd` hold about
  130 entries for RAVE blocks (`i1ravein`, `dravedc`, …) that have no
  definition in any library.
- Three effects in Main have no description (`pch3`, `harm`, `harm2`).

Reading the code, `Function:spec` also looks fragile in two ways (to be
shown by a test, not yet seen to go wrong): a spec ends at the first `]`,
so a `[` inside a spec's function cuts it short; and specs are given to the
arguments in order, so an argument without a spec before one with a spec
would shift the names.

## The design

**1. Layout.** A folder for each type, a file for each unit, named after
the unit:

```
Files/Filter/pch.scd
Files/Block/sine.scd
Files/Space/pan2.scd
```

The same in every library (`RadiclesLibs/RAVE/Files/Filter/nnt.scd`). File
names keep the unit's capitals. Two units in one folder may not differ only
by capitals (macOS would see one file); the converter checks.

**2. A unit file** is a small piece of SuperCollider:

```supercollider
(
desc: "simple pitch shift",
def: {arg pitchRatio = 1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }],
		winSize = 0.02 -> [0.01, 3];
	PitchShift.ar(\in, winSize, pitchRatio);
}
)
```

- `def` is exactly what is in `SynthDefFiles` today.
- `desc` may be left out (`fxs` then shows `??`, as today).
- **(new)** `specs: [['sig1', [0, 1]], …]` is optional, for controls that
  are not arguments. Only the ten RAVE effects need it. Without it their
  sliders would be lost, so "the definition is the one source" needs this
  addition.

**3. Loading.** `SynthFile.read`, `SpecFile.read`, `DescriptionFile.read`
and `SynthDefFile.read` keep their names, arguments and results, so nothing
that calls them changes. Asked for a unit, they read its one file and work
out the plain function and the specs from it. The list of names is the
list of files.

**(differs)** The draft suggested working everything out in memory when
Radicles starts. This note proposes working it out **when a unit is
read**, as files are read today: no start-up work at all, an edited file
is used at once, and nothing in memory can be out of date. It should be
quicker than today (one small file, not the whole library). Piece 2
measures `fx` and `fxs` before and after; if it is slower, a memory of
what was read is added then.

**(new)** The reading of `->` is rewritten to count brackets, and keeps
today's spacing so the plain function's text does not change.

**4. `imp`** is unchanged: same command, same libraries, same order (Main
first, then RadiclesLibs' folders; the first unit of a name wins).

**5. Old files keep loading (differs: the draft said "in one go").** A
library may hold unit files, old files, or both; in one library a unit
file wins over an old entry of the same name. So Mark's and students'
libraries work without anyone converting them, and the draft's question
"do libraries exist outside RadiclesLibs?" no longer has to be answered
first.

**6. Writing.** `SynthDefFile.write` and `SynthDefFile.remove` write and
delete one unit file. Written to a library that still has old files, they
leave the old files as they are: the unit file is added beside them and
wins; `remove` refuses a name that is also in the old files (decided
10 Dec: libraries are converted only by the converter, after a release
carries the reader). Main is not written here. **(new)** The library
can be given by name (`"RAVE"`); numbers work as before; the default is
still UserLib. **(new)** The question window before replacing stays, with
an argument to skip it, so it can be run without the IDE.

**7. The converter (new):** `SynthDefFile.convert("MarkLib")`. For each
unit it writes the unit file from the four old ones, then reads it back
and compares with what the old files gave: function text, specs,
description. It lists every difference and every entry without a
definition, and converts nothing it cannot match. It removes the old files
only when told to.

**8. Moving the libraries over.** Main is converted in one PR in this
repository (reader and files travel together). RadiclesLibs is converted
in its own PR there, and **its old files stay for one release**: the
performance Mac's Radicles cannot read unit files until the release that
carries the reader. A second small PR removes them afterwards.

**Not in this side line:** modulators (`ControlFiles/Modulation.scd`),
`DataFiles`, `SpecFiles/Common.scd`, `SynthFiles/Point.scd` and presets.
Each is one file with no copies, so nothing drifts. "Commands as text
files" (design principles, open) stays its own question.

## Files touched

- `Classes/ModFile.sc`, `Extensions/extFunction.sc`, one line of
  `Classes/Space.sc`.
- `Files/` here and in RadiclesLibs.
- Tests: a new case file `Tests/cases/library-files.scd`; `Tests/child.scd`
  (it puts UserLib back after each test and must also remove new unit
  files).
- Help: `SynthDefFile`, `SynthFile`, `SpecFile`.

**Clear of the main line, with one exception.** Nothing in
`Classes/Assemblage/`, `RadDoc.sc` or the commands changes: they call
`SynthFile.read` and the others, which answer as before. The exception is
two methods of the document model that read `SynthFiles/<Type>.scd` by
path, `RadUnit.libraryOf` and `RadUnit.prLibraryNames`, about ten lines.
They must ask `ModFile` instead before any old file is removed (piece 5).
The lead places that PR between two main-line pieces, or gives it to the
main-line session. Pieces 1 to 4 do not wait for it.

## Pieces of work

Each is one PR. Opus builds; a fresh Fable session reviews 2, 3 and 6
(everything loads through them).

1. **The `->` reader and the count.** `Function:spec` counts brackets.
   Tests: a `[` inside a spec's function, an argument without a spec
   between two with, comments in the argument list (the first two fail
   today, if the reading above is right). A check lists, for every unit
   of Main and RadiclesLibs, where the copies differ from the definition:
   the list goes to Federico. Opus.
2. **Reading unit files** (`ModFile.sc`). Tests: a temporary library in
   the new layout: its effect loads with `fx` and posts the same code as
   the same unit in the old layout; specs and description are read; a
   broken unit file is named and the other units still load; a library
   with both kinds. All fail without the change (the unit is not found).
   Timing of `fx` and `fxs` in the PR. Opus.
3. **Writing and removing.** Tests: `SynthDefFile.write` leaves one file
   and no copies; `remove` deletes it; a write beside old files leaves
   them byte for byte; `remove` refuses a name in the old files; Main is
   refused; the existing tests that write to UserLib pass and leave it as
   it was. Opus.
4. **The converter.** Tests: a temporary old library gives the same
   function text, specs and description for every unit after converting;
   a unit whose copy differs is listed and left alone. Opus.
5. **The two `RadUnit` methods and `Space`** ask `ModFile`. Tests: the
   `library-presets` and `preset-libraries` cases repeated with a
   new-layout library (they fail without the change). Opus; placed by the
   lead.
6. **Main converted.** No new behaviour: the whole suite, with no snapshot
   changed, is the test. Needs the answers to question 6. Opus runs the
   converter; Fable reads the list. **Built 12 Dec 2026** (see "Piece 6, as
   built" below).
7. **RadiclesLibs converted** (PR there, old files kept); after the
   release, the PR that removes them. Opus.

## Risks and answers

| Risk | Answer |
| --- | --- |
| The worked-out function differs from the stored copy by a space, and posted code changes | the converter compares every unit before anything is removed; the whole suite must pass with no snapshot changed |
| The performance Mac pulls RadiclesLibs before the Radicles that reads it | old files stay in RadiclesLibs for one release; same tag on both |
| Reading many small files is slow | nothing is read at start, today or after; measured in piece 2 |
| Specs that exist only in a copy are lost | `specs:` in the unit file; the count in piece 1 finds them all |
| A student's old library | old files keep loading; `SynthDefFile.convert` when they want |
| The side line and the main line meet in `RadUnit` | one small PR, placed by the lead; nothing else crosses |
| Half-converted libraries confuse | a write converts the whole library; a unit file always wins |

## Open questions for Federico

1. **The folders.** `Files/Filter/pch.scd`, with `SynthDefFiles`,
   `SynthFiles`, `SpecFiles` and `DescriptionFiles` gone from a converted
   library? Or keep the name you know, `Files/SynthDefFiles/Filter/pch.scd`?
   *Recommended: `Files/Filter/`, shorter to find and to type.*
2. **The unit file.** `(desc: "…", def: {…})` with an optional `specs:`,
   as above? The alternative is the bare function with the description as
   a first comment line; it reads lighter but has no place for the RAVE
   `sig` specs. *Recommended: `desc` / `def` / `specs`.* Are those the
   names you want?
3. **The converter's name:** `SynthDefFile.convert("MarkLib")`?
   *Recommended: yes.*
4. **Old files load for good?** *Recommended: yes for reading (it is
   today's code); writing always makes unit files.*
5. **RadiclesLibs keeps its old files for one release,** then they are
   removed. *Recommended: yes.*
6. **What the count found.** (a) The `sig` specs of the ten RAVE effects
   move into `specs:`. (b) `sinekey` and `sinekey2`: `=>` becomes `->` in
   the definition, keeping the spec the copy has. (c) The 130 or so RAVE
   block entries in Main with no definition are dropped (git keeps them).
   (d) The three effects without a description stay without. *Recommended:
   yes to all four; piece 1 gives the full list before anything moves.*
7. **`SynthDefFile.write`:** a library by name, and an argument to skip
   the question window? *Recommended: yes to both; the window stays the
   default.*
8. **Modulators and data files** the same way later
   (`Files/Modulation/sin.scd`)? *Recommended: not now; decide after this
   has been used for a while.*

## Federico's answers (10 Dec 2026)

1. **The folders: `Files/Filter/pch.scd`.** `SynthDefFiles`, `SynthFiles`,
   `SpecFiles` and `DescriptionFiles` go from a converted library.
2. **The unit file: `(desc: "…", def: {…})` with an optional `specs:`.**

5. **Writing keeps the old files until the release** (asked in the
   evening). A `SynthDefFile.write` adds or replaces one unit file beside
   the old library files and never changes or deletes them; the unit file
   wins in the readers. `remove` deletes only a unit file, and refuses when
   the name is also in the old files. Libraries are converted only by the
   converter (piece 4), once a release carries the reader, so a Radicles
   that cannot read unit files (the performance Mac's `master`) keeps every
   unit. Main is never written here (piece 6 converts it).

Questions 3, 4, 7 and 8 were open here (3 and 4 were decided 11 Dec, see
`docs/decisions.md`; question 6 is answered below). None of them stops pieces 1 to 5; until
they are answered the pieces follow the recommended answers (the
converter's name, old files still read), and each can be changed before
piece 6. Piece 6 (Main converted) waits for question 6, which gets its
full list from piece 1.

## Federico's answers on question 6 (11 and 12 Dec 2026)

- (a) The RAVE effects' `sig` specs move into `specs:` when RadiclesLibs is
  converted (piece 7); they are not in Main.
- (b) `sinekey` and `sinekey2`: `=>` becomes `->`, and each slider gets its
  own range: `lag` `[0, 0.1]`, `sinekey2`'s `inv3` the range of its
  definition, `[-24, 24]` in steps of 12 (11 Dec).
- (c) Every RAVE entry in Main is old and deprecated: dropped (12 Dec).
- (d) The three effects get a description after all (12 Dec): `pch3`
  "pitch shifter following the pitch of a sound input, scaled by its
  amplitude", `harm` "harmoniser: four pitch shifters, each with its own
  settings", `harm2` "harmoniser: four pitch shifters sharing one window,
  dispersion and lag".

## Piece 6, as built (12 Dec 2026)

- Main's 139 units (38 blocks, 84 effects, 17 spaces) are unit files in
  `Files/Block/`, `Files/Filter/` and `Files/Space/`, written by the piece 4
  converter's own steps (`ModFile.prConvertUnit`, `ModFile.prWriteUnit`)
  from a one-off script; `SynthDefFile.convert` still refuses Main. Each
  file was read back and checked against the old files before writing.
- Removed: `SynthDefFiles/`, `DescriptionFiles/`, and `Block.scd`,
  `Filter.scd`, `Space.scd` of `SynthFiles/` and `SpecFiles/`. Kept:
  `SynthFiles/Point.scd`, `SpecFiles/Common.scd`, `ControlFiles/`,
  `DataFiles/`.
- Dropped: the 134 RAVE block entries of `SpecFiles/Block.scd` and
  `DescriptionFiles/Block.scd` (no definition anywhere). Main had no other
  RAVE entry.
- Posted code: 43 units' plain functions lose the spaces at the ends of
  lines that their old copies had (two of them, `chr1` and `chr2`, a
  non-breaking space). The test snapshots already ignore ordinary trailing
  spaces; the non-breaking one shows in three snapshots. `sinekey` and
  `sinekey2` post `lag = 0.01` and get `lag`'s slider and ramp.
- **(new)** `test1` and `test2` (test blocks): their old copies had other
  line breaks in the argument list than their definitions. Only the line
  breaks of the definitions were changed, so their plain functions and
  specs read exactly as before.
- The test `main-units-read-back` (`library-files`) compares every Main unit
  with a record of what the old files gave
  (`Tests/fixtures/main-units-v0.7.0.scd`).
