# Step 6. Sessions

**Decided 11 Dec 2026** (written 10 Dec, ahead of step 5b; Federico's
answers are at the end and are worked into the text). **Model: Fable.**
Nothing is built from this note until 5b is done.

Row G of the plan: a whole session saved and brought back with every
setting, checked after loading; autosave and rebuild after a crash (moved
here from step 7 on 18 Nov); buffers that survive a server restart. Review
findings C8 and P3.

## What changes for the performer

- **`save name` and `load name` stay.** `save` writes a folder you can
  read. `load` brings back everything: strips, effects, sources playing,
  sends, buses, master, modulators, tempo, libraries, controllers.
- **`load` works over a running session** (today it silently does nothing
  unless Radicles was just started): the sound fades out, the session is
  cleared and the new one is built and fades in. `load gig2 gig1` first
  saves what is playing as `gig1`.
- **While it loads** the code of each stage is posted as today, and
  SuperCollider's post window (not projected) says where it is:

  ```
  load gig1: 2 of 8, strips and blocks
  load gig1: 3 of 8, sound files and sources (4)
  load gig1: all settings identical (7.4 s)
  ```

- **"All settings identical"** means: after loading, Radicles reads the
  running system again and compares it with the file, value by value. If
  anything differs it is listed instead, one line each:
  `track2.fx.1.args.pitchRatio: saved 0.5, now 1`. Missing sound files,
  libraries or controllers are named; the rest still loads.
- **Autosave.** The session is written by itself as you play. You do not
  see or hear it.
- **After a crash of the sound server** Radicles says so, starts the
  server again and rebuilds the session as it was at the moment of the
  crash. Sound files start from their beginning; loops recorded live come
  back, because each recording is written to disk when it ends. After a
  crash of SuperCollider itself, or of the Mac, `recover` brings back the
  last autosave.
- New words: `autosave`, `recover`, `nosrc` after `load`, and a second
  name after `load` (questions 2 to 5).

## What exists today

**`save` / `load`** (`Radicles.savePreset`, `loadPreset`;
`AssemblagePresets.sc`, `prepWritePreset`):

- Every session is one entry in one file, `Settings/Presets/Radicles.scd`,
  as nested lists by place: how many tracks and buses, every Ndef's values
  as pairs, effects, `busArr`, the solo, rec and output lists, the live
  blocks, the controller lists, the call window's text. It is read by
  running the file.
- `load` only acts when no mixer exists. `load name` builds the mixer;
  `load name run` also starts the blocks; `run` starts them later.
- It is not built on the document. The document
  (`RadDoc`, `RadUnit*.sc`) holds strips, effects and playing blocks, and
  `tsave` / `tload` already save and rebuild a whole strip from it, in a
  fixed order, with a readable file, a data-only reader and a format
  number. It holds nothing global yet: no tempo, libraries, controllers,
  buffers, outputs, record settings, patterns or stopped blocks.

**The session tests** (`Tests/cases/sessions.scd`): each is a pair run in
two fresh SuperColliders (build and save; load and compare a fingerprint
taken from the Ndefs and lists, not from the document). Passing: `mixer`,
`fx`, `mod`, `blocks`, `sends`, `addtrack`, `solo`, `load-keeps-limiter`,
`times`. **Known gaps, five:**

| Test | What does not come back |
| --- | --- |
| `blockmod` | a modulator's own settings |
| `buffers` | wavetable blocks |
| `tempo` | tempo |
| `libs` | the selected libraries |
| `over` | loading over a running session |

(The plan says seven; added tracks and the limiter were fixed since.)

**Read from the code, not yet seen to fail** (piece 1 writes the test):
strip names with a gap. After `t rm 2` the mixer has `track1` and `track3`;
`save` keeps only the count, so `load` would give `track1` and `track2`.

Also: a controller line that triggers commands is saved as the code of the
function made from it, and that code is run on load; the line that was
typed is not kept. Patterns and stopped blocks are saved today (from the
live-block list) but do not come back: loading a pattern posts `Message 'at'
not understood`, a stopped block `Message 'setnnil' not understood` and
loses its values (found by the step 6 piece 1 tests, 14 Dec 2026); piece 5
brings them back.

**A server crash today** (C8). SuperCollider the language survives, with
every Ndef's function and values and all of Radicles' lists. The server
comes back empty. Only the blocks' position buses are reset
(`Block.doOnServerBoot`). The buffer lists (`BufferSystem`, `BStore`) still
name buffers that are gone, and "File already allocated" hands back a dead
one: blocks would play silence. Buffer numbers only count up and wrap to 0
over whatever is there. The one way out is `kill`, which recompiles and
loses the session. Since 5a the waits say "the server does not answer"
instead of hanging.

## The design

**1. A session is the whole document, written to a file.** The Ndefs own
the values; the document is read from the running system when it is saved
(18 Nov). Step 6 adds the global parts to it, so that one Event holds
everything:

| Part | What is kept |
| --- | --- |
| Strips, by name (gaps included) | what a track preset holds (chain, trim, volume, pan, mute, lags, modulators, sends by bus, output), plus what presets never hold: solo, record arm, and what feeds the strip by name (`input: [\block3]`) |
| Blocks, by number | each block as `blksave` writes it, with its number; stopped blocks; patterns (name and data; they start from their beginning) |
| Buses, master | as strips; the master's limiter and its hardware outputs (`outputs`, `mapouts`) |
| Modulators | inside what they drive, with their own settings (as presets do). Modulator numbers are not kept: a load gives new ones |
| Buffers | sound files by name and Play folder; `@` buffers by size; recordings by the file they were kept in. Never a buffer number or a full path |
| Tempo, times | `bpm`, the clock; `mixlag`, `ctllag`, `fxlag`, `blklag` |
| Libraries | the libraries selected (`imp`) |
| Controllers | each mapping by what it drives (strip and control by name) with its type and range; a line that triggers commands as it was typed |
| Record settings | the record inputs |
| Call window | its text, and whether the mixer window was open |
| Made with | Radicles version, sample rate, number of outputs: for the check, not applied |

**2. The folder and the file.**

```
RadiclesFiles/Settings/Sessions/
  gig1/
    session.scd          always: the document
  autosave/              written by Radicles (see 7)
```

```
// Radicles session · format 1 · saved 2026-12-10 21:14:03 · Radicles v0.7.0 · 48000 Hz
(format: 1, type: \session, session: (
	made: (radicles: "v0.7.0", sampleRate: 48000, outputs: 2),
	libraries: ["Main", "MarkLib"],
	tempo: (bpm: 80, clock: true),
	times: (mixLag: 0.05, ctlLag: 0.05, fxLag: 0.5, blkLag: 0.5),
	order: [\track1, \track3, \bus1, \master],
	strips: (track1: (volume: -6, solo: 0, rec: 0, input: [\block1],
		sends: (bus1: (level: -12)), chain: (fx: (1: (def: \pch, …))), …), …),
	blocks: (block1: (def: \loop, args: (…), buffer: (play: \drums1, folder: 0)), …),
	buffers: […], controllers: […], record: (…), callWindow: "…"
))
```

- The same readable form and the same data-only reader as presets
  (`RadLiteral`: the file is never run), with the format number and the
  converter hook that exist. A folder, so that later parts (scenes, times:
  step 7) are files beside `session.scd`.
- Written to a temporary file and then renamed, so a crash in the middle of
  a save never leaves half a file.
- **Sound is not copied into the session.** Sound files are named. A
  recording that a block plays is written once, as `blksave … keep` already
  does, to `SoundFiles/Play/recordings`, and named.

**3. The order of loading.** One path for `load`, for the autosave and for
the rebuild after a crash. Each stage ends when the server has confirmed it
(`Radicles.sync`), says its line, and has the 5a time limit: a stage where
nothing happens is said and the load carries on.

1. Read and check the file; say what this Mac lacks (files, libraries,
   UGens, another sample rate or number of outputs).
2. Libraries, tempo, times.
3. Strips and blocks made by name, silent (the master is held down).
4. Buffers, then sources: each waits until it plays.
5. Effect chains.
6. Strip values and their modulators.
7. Sends; then solo, record arm, outputs and the limiter.
8. Controllers. Then the check (5), and the master fades in.

Stages 4 to 7 are the four parts of `tload` (`prApplySource`,
`applyChain`, `prApplyStripValues`, `prApplySends`), run stage by stage
across all strips instead of strip by strip, so that every buffer is
loaded before anything sounds. In a session a block keeps its number, so
the cases `tload` leaves out (a block feeding two tracks, or none) do not
arise.

**Turn-taking (5a).** A load takes one turn and holds it to the end.
Commands that build wait and are named ("waits for load gig1"); `drop`
drops them. A value command (`vol`, `fxset`, a fader) acts at once and
wins for its parameter; the check then lists it as a difference, which is
true.

**4. Loading over a running session.** No question is asked. With a second
name (`load gig2 gig1`) the running session is first saved under it, as
`save gig1` would. Without one, nothing is saved by name, but a copy is kept
in `autosave/` (not in the Sessions folder, not a named session; a few
thousandths of a second), so a load typed by mistake can be undone with
`recover`. Then: fade the master out (2 seconds; `load gig2 0` at once); stop the loads and glides that are running;
clear everything (strips, blocks, modulators, controllers, buffers, the
document) **without recompiling**; then the order above. This "clear" is
new as one tested thing (today the parts exist separately, and `kill`
recompiles); the rebuild after a crash uses it too. Changing only what
differs between two sessions is step 7.

**5. The check after load.** The system is read into a new document and
compared with the file (`RadDoc.diff`, with a small tolerance for
numbers). Not compared: where a sound file is playing, a random value
(kept as its code), modulator numbers. The check can only see what the
document holds, so the tests do not rely on it: they keep the fingerprint
taken straight from the Ndefs and lists.

**6. Buffers after a server restart** (C8). When the server boots, the
buffer lists are emptied and it is said. Each buffer has a real count of
its users instead of being freed after a fixed wait. A new buffer takes a
number that is free, never one in use. The posted code keeps its form
(`~buffer3 = Buffer.read(…)`).

**6a. Recordings written to disk** (question 6). When a live recording
ends (`sr`, `lr`, `@`), the server writes it to `SoundFiles/Record` in its
own disk thread, never the audio thread (about 11 MB for 30 seconds of
stereo). The session names that file, so a rebuild after a crash brings the
loop back. The files do not pile up:

- when the buffer is freed, its file is deleted, unless the whole session
  is being recorded with its history;
- a clean end deletes those that are left;
- at start, those that no unclosed autosave names are deleted;
- `keep` still writes to `SoundFiles/Play/recordings`, and those are never
  deleted.

**7. Autosave.**

- **When:** at the end of every turn (something was built or removed),
  and every 30 seconds if any value changed. Nothing is written when
  nothing changed.
- **Where:** `Settings/Sessions/autosave/`, one file for the running
  session; the last five earlier ones are kept with their time.
- **What it costs:** reading the document is a few thousandths of a second
  for a medium session (measured in the November review), writing the file
  about the same. It happens in the language, not in the sound server, so
  the sound cannot click; a controller move or a pattern event in that
  moment is late by that much. A test fails if it takes more than 20 ms
  for 8 tracks and 10 effects. It writes no sound.
- A clean end (`kill`, quitting) marks the autosave as closed.
- **On by default** (question 4): it is only needed after a crash nobody
  planned for. The rebuild after a server crash does not use it (8); it is
  for a crash of SuperCollider or the Mac. `autosave off`, `autosave on`,
  `autosave 10` (seconds), `autosave` says its state.
- It also keeps which buses and buffer numbers were in use, for the
  prototype below (8).

**8. Rebuild after a crash.**

- **The server dies, the language lives.** Radicles notices the server has
  gone and writes the document at once: the values are still in the
  language, so nothing up to the crash is lost. Then: clear (as in 4),
  boot the server, load that document, fade in. It does not try to revive
  the old Ndefs in place: the server's buses and buffers start again from
  nothing, and a half-alive mixer is what the load order exists to avoid.
- **It dies again within a minute:** no second rebuild; it is said, and
  `recover` is left to you (a session that itself kills the server would
  go round for ever).
- **SuperCollider or the Mac dies.** At the next start Radicles finds an
  autosave that was not closed and says one line: `an autosaved session
  from 21:14 was not closed: recover loads it`. Nothing loads by itself.
- **The language dies, the server keeps playing** (Federico, 11 Dec): can
  `recover` bring the session back without stopping the sound? A new
  language cannot take over the old nodes as they are, but it can keep
  clear of the buses and buffers the autosave says were in use, build the
  session beside the old sound, crossfade, and free the old. **A prototype
  after piece 9**, not part of step 6.

## In and out

**In:** the global parts in the document; the folder and file; `save` and
`load` on them; loading over a running session; the check; the five known
gaps and the one read from the code; buffers after a restart; recordings
written to disk; autosave;
rebuild after a crash; old sessions still loading; the help text.

**Out,** and why:

- Scenes, session morph, undo, changing only what differs, `savetime`
  (where a sound file was playing): step 7.
- `savecode`, `savestate`, `codelog` as parts of a session folder (the
  plan's task 2): nothing in step 6 needs them. The research log stays
  what it is and is not replayed after a crash; the autosave is the way
  back.
- Sharing a session with someone else, and asking before its code runs:
  when sharing exists (question 7).
- Sound files and models kept by name instead of by Play folder number
  and model number: named in "One Mac, two versions" as its own piece. A
  session keeps what presets keep.
- Send slots that stay put (5b, question 2); points as sources (step 8).
- Taking over a server that kept playing after the language died: a
  prototype after piece 9 (see 8).

## One Mac, two versions

- Sessions are in `Settings/Sessions`, which the private RadiclesFiles
  repository tracks: a session saved on stage reaches `dev` and the other
  Mac with "I rehearsed". They are small text files.
- `Settings/Sessions/autosave/` must be ignored there (it changes at every
  command, like the histories): one more line in that note's `.gitignore`.
- The stable and the dev version each have their own RadiclesFiles, so
  each has its own autosave: `recover` in the stable version can never
  load what the dev version wrote.
- A session written by a newer `dev` reaches the stable files only at a
  release, with the code that reads it. A file from a newer format is
  already said ("made with a newer Radicles").
- Recordings a session names are sound, not in git: `missing` lists them
  and they are copied by hand (that note's question 6).
- The file's first line uses the version from that note's startup line.
  Step 6 does not wait for that note; its piece 1 (each version finds its
  own files) should be released before or with step 6.

## The pieces, in order

Each is one PR; its tests are round trips in a fresh SuperCollider, seen
to fail first. Opus builds by default. Fable builds 5, 7 and 9: each runs
over many waits, across every strip, inside one turn, and a mistake there
is a session that comes back wrong or silent on stage. Every engine piece
gets a fresh Fable reviewer.

| # | What | Model | Tests |
| --- | --- | --- | --- |
| 1 | Tests first, marked known: strip names with a gap; a session pair for patterns, stopped blocks, `@` buffers, controllers, record arm, outputs; a test that kills the server and checks fingerprint and sound; the fingerprint also reads what it lacks (outputs, record inputs) | Opus | themselves |
| 2 | The global parts in the document, read from the system; the document check covers them | Opus; Fable reviews | `document`, `strips`, `stress` unchanged; no snapshot changes |
| 3 | Buffers after a server restart: lists emptied at boot, user counts, free numbers | Fable (C8: timing, three registries) | after a killed server a sound file plays again; the three "freed while in use" sequences; `block-*`, `sound` unchanged |
| 4 | `save` writes the session folder (safe write); `load` with no name lists both kinds | Opus | the file is the snapshot; it reads back as data only |
| 5 | `load` on a fresh start: the ordered build, the stage lines | Fable | the session tests that pass today still pass in the new format; `blockmod`, `buffers`, `tempo`, `libs` and piece 1's pairs leave known one by one |
| 6 | The check after load, and what is named as missing | Opus | a file changed by hand gives exactly that difference; a missing sound file, library, controller |
| 7 | Clear without recompiling; `load` over a running session | Fable | `over` leaves known; after the clear the server holds no node or buffer of the old session; a load typed during a load |
| 7a | Recordings written to disk when they end; deleted when their buffer is freed, at a clean end and at start (6a) | Opus; Fable reviews | a recorded loop is named in the session and plays after load; its file goes when the buffer is freed; `keep` files stay; no file is written while recording |
| 8 | Autosave | Opus; Fable reviews | a pair: build, wait, end without saving; fresh start, `recover`, compare; the 20 ms limit; nothing written when nothing changed |
| 9 | Rebuild after a server crash | Fable | piece 1's killed-server test passes; a second crash does not loop |
| 10 | Old sessions still load; the converter framework with a sample old file; help text; the plan and `CLAUDE.md` brought up to date | Opus | a sample old session loads and is said to be old |
| 11 | A real session of Federico's on the Mac, then the `dev` → `master` PR | lead, Federico | "all settings identical", by ear |

**Side by side:** 2 and 3 (the document's files; the buffer files), with 1
before both. After 4: 6 and 8 beside the main line 5, 7, 9. Pieces 1 to 3
need none of the answers below.

## Risks

| Risk | Answer |
| --- | --- |
| Stages undo each other (as the limiter did) | one order, each stage confirmed; the check; the fingerprint in the tests |
| The check passes because the document forgot something | the tests' fingerprint is read from the Ndefs and lists, not from the document |
| A load on stage fails half way and leaves silence | every stage carries on and says what it left; the master fades in whatever happened; the session before it was autosaved |
| Autosave makes a controller or pattern late | measured, with a limit in the tests; nothing written when nothing changed; `autosave off` |
| The rebuild after a crash crashes again | once only; then it is said and left to `recover` |
| The server will not boot (sample rate changed by a headset) | said, with the reason the server gives; `recover` when it is back |
| A sound file or model is missing, or folder numbers differ on this Mac | named before anything is built; the rest loads; `missing` before travelling |
| A session saved by `dev` cannot be read by the stable version | two RadiclesFiles; files move at a release; the newer format is said |
| Clearing without a recompile leaves something behind | the test counts nodes, buffers and Ndefs after a clear; the long-session checks of the review |
| A large model takes longer than the time limit | as in 5a: said as not finished while it loads; `Radicles.waitLimit` |
| The posted code of a load is hundreds of projected lines | as today's `load` and `tload`; grouping it under one heading is with step 7's scenes |

## Answers (Federico, 11 Dec 2026)

1. The session folder: **yes**, as recommended.
2. `load name` brings everything back: **agreed**, with `run` and `nosrc`
   as recommended.
3. Loading over a running session: no question window. **The old session
   is not saved by name unless asked:** `load gig2 gig1` saves it as `gig1`
   first. A copy is still kept in `autosave/` so a mistaken load can be
   undone (the lead's suggestion, said to him 11 Dec). Fade 2 seconds each
   way; `load gig2 0` at once.
4. Autosave: **yes, on by default** (he asked why: it matters only after a
   crash nobody planned for, and costs a few thousandths of a second).
5. Rebuild after a server crash: **by itself, once.** The typed command is
   **`recover`** (he weighed `reboot` and kept `recover`). Getting a session
   back from a server that kept playing after the language died: **a
   prototype after piece 9.**
6. Live recordings: **written to disk when they end, and deleted when their
   buffer is freed** (his rule), unless the whole session is recorded with
   its history (6a, piece 7a).
7. An Ndef of his own: **yes**, as recommended.

The questions as they were asked:

1. **The session folder.** `Settings/Sessions/<name>/session.scd`, in the
   form above; sound files named, never copied; a recording a block plays
   written once to `SoundFiles/Play/recordings`, as `keep` does.
   *Recommended: yes.* The other choice is the recording inside the
   session folder: then it would sit in the tracked Settings folder, and
   sound does not belong in git.
2. **What `load name` does.** Today `load name` builds the mixer without
   starting the blocks and `load name run` starts them. A session is
   everything. *Recommended: `load name` brings everything back, sources
   playing; `load name run` is accepted and means the same; `load name
   nosrc` builds without starting the sources (as `tload … nosrc`), and
   `run` starts them, as now.*
3. **Loading over a running session:** fade out, clear, build, fade in,
   without asking first (a question window on stage is worse than a load
   that can be taken back), the old session autosaved so `recover` gets it
   back. *Recommended: yes, with a fade of 2 seconds each way; `load name
   0` at once.* The plan said "ask".
4. **Autosave:** on by default; at every build or removal and every 30
   seconds when values changed; `autosave off`, `autosave on`, `autosave
   10` (seconds), `autosave` says its state. *Recommended: yes.*
5. **After a crash of the server:** rebuild by itself, at once, or only
   when you type `recover`? *Recommended: by itself (on stage every second
   counts), once; `recover` typed for everything else: after SuperCollider
   or the Mac died, to get back the session a load replaced, or after a
   second crash.* The name `recover` is yours.
6. **Loops recorded live** (`sr`, `lr`, `@`). A server crash takes the
   sound in them, and no autosave can write sound every few seconds.
   *Recommended: when a recording ends, the server writes it to disk in the
   background (`SoundFiles/Record`, about 11 MB for 30 seconds of stereo),
   so the rebuild brings the loop back.* If no: after a crash those blocks
   come back silent and are named.
7. **An Ndef of your own feeding a track** (`ndef x <> 3`). `tsave` leaves
   it out and names it. *Recommended for sessions: its code is kept as text
   and run when the session loads, with one line saying so; every session
   in your own Sessions folder counts as yours.* (Presets already keep a
   modulator's function this way.) The plan's question about asking before
   running someone else's code then waits until sessions can be shared.

Taken as the sensible default, said here so they can be overruled:

- A session brings back solo and record arm (presets never do). It never
  starts a recording.
- Controller mappings come back with the session. A line that triggers
  commands is kept as typed, so `mute 2` in it stays "the second strip":
  the load restores the mixer's order, so it is the same strip. A
  controller that is not connected is named and its mapping waits.
- Modulator numbers are not kept.
- The call window's text comes back only when loading on a fresh start; a
  load over a running session leaves what you have typed.
- `save` on a name that exists asks before replacing, as now.
- An old session (in `Presets/Radicles.scd`) still loads: `load name`
  looks in the new folder first, then there, and loads it with today's
  code on a fresh start, saying it is old and that `save` writes it in the
  new form.
- Sound files start from their beginning (until `savetime`, step 7).
