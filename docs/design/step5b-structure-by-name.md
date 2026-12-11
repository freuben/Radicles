# 5b. Structure by name

**Decided, 10 Dec 2026** (Federico's answers are at the end). Model: Fable.

Row F of the plan: one record per strip (mute, solo, rec, output, sends),
blocks by tag, and the engine stops calling the mixer's widgets, as far as
sessions (step 6) need it. Review findings C4 and C5; old issue #28.

## What changes for the performer

**Nothing that is typed, and nothing that is heard,** apart from the faults
below going away. Without the mixer window, every command posts the code it
posts today: no snapshot changes.

Two things change, both only when the mixer window is open:

- **A typed `snd` that makes a send** posts the same code as without the
  window: the send is made at its level. Today, with the window open, the
  command works the window's send menu, which makes the send at -inf and
  moves the level a moment later. One snapshot changes
  (`mixer-window/gui-snd-level`).
- **A typed `snd` for a bus the strip already sends to** moves the level, as
  it does without the window. Today the menu answers "This bus is already
  assigned to this track". The menu keeps that message for a choice made
  with the mouse.

`mute`, `solo` and `rec` post the same lines with and without the window
already; that stays.

If question 1 is answered yes, the names of a send's controls change in the
posted code (`'vol2'` becomes `'volTrack2'`); that is the only change to what
is projected, and it is its own PR.

## What exists today

**Lists side by side, read by place in the mixer** (`Assemblage.sc`,
`AssemblageMixer.sc`):

- `mixTrackNames` is the order of the strips (tracks, buses, master). Beside
  it, each as long as it or one shorter: `soloStates`, `muteStates`,
  `recStates`, `outputSettings` (no place for the master), `mixTrackNdefs`,
  `sysChans`. `setMute`, `setSolo`, `setRec` and `setTrackOut` find the
  strip's place with `getMixTrackIndex` and write at that place.
- `autoAddTrack` puts a new place into the four state lists first, then
  makes the strip (several waits), and only then brings `mixTrackNames` up
  to date. `removeTrack` takes a place out of each.
- `muteStates` repeats a value the Ndef owns (`Ndef('track1').set('mute',
  1)` typed in the IDE leaves it wrong). Solo, rec and output are in no
  Ndef: the lists are the only place they are kept.
- **Sends** are in `busArr`: one place per bus number (`busArr[busNum-1]`),
  each holding the senders' Ndefs in order. A sender's controls on the bus's
  input are named by its place in that order: `vol1`, `lag1`, `ramp1`,
  `vol2` … (`Collection:busFunc`). A strip's **send slots** are not kept
  anywhere: slot 2 is "the second bus this strip sends to, in bus order"
  (`prepareModSend`, `sendSlotBus`). A send's modulator is kept in
  `modSendArr` by that slot number.
- **Blocks** already answer to their number (`blk 3` is `block3` wherever
  it sits: `Block.indexOfBlock`, decided 18 Nov). Behind that there are
  still four lists by place (`ndefs`, `blocks`, `liveBlocks`, `timecond`);
  `Block.play` finds its place once and uses it again after its waits, and
  the mixer window reads `liveBlocks` by place.
- **The document** already keys strips by name and sends by bus
  (`RadUnitStrips.sc`): it looks each list up through the name every time it
  is read. The old `save` writes `recStates`, `outputSettings` and
  `soloStates` as lists by place (`AssemblagePresets.sc`, `prepWritePreset`),
  and `restoreSoloStates` gives up when the count of strips differs.

**The engine works the window** (C5). With the mixer open, `setMute`,
`setSolo`, `setRec` and `setSpace` press the button
(`muteButArr[i].valueAction = value`) and the button's action does the
work; `setSend` chooses in the send menu (`setBusIns`) and the menu's action
makes the send, by another route than `Assemblage:bus`. Without the window
the engine does the work itself. The cloud tests the second path; Federico
performs on the first. `mixer-window.scd` holds three faults that only
showed with the window open (18 Nov).

**What position has cost so far:**

- Fixed, each with its test: send levels after a sender leaves
  (`strip-send-removed-keeps-other-level`; `prRenumberSends` now moves the
  values by hand), block numbers after `blk rm` (`track-add-after-remove`,
  `rm-block`), solo after a track is added (`strip-added-with-solo`), a
  middle strip removed (`strip-removed-middle`), the send level with the
  window open (`gui-snd-level`). Each fix added code that keeps two lists in
  step; none took the cause away.
- **Read from the code, not yet seen to fail** (the first PR writes the
  tests):
  1. `t add` with `solo b 1` (or `mute`, `rec`) typed while the track is
     being made. Solo and mute do not take turns (5a), and between the new
     place going into the lists and `mixTrackNames` following, every strip
     after the new one is one place out: the solo is written on the new
     track's place.
  2. A send's modulator after an earlier send is cleared. Track 1 sends to
     bus 1 and bus 2, the send in slot 2 has a modulator; `snd t 1 1 0`
     clears slot 1, bus 2's send becomes slot 1, and `modSendArr` still says
     slot 2: the modulator can no longer be reached, and clearing the send
     leaves it running.
  3. `Block.play` holds a place across a file load; a lower-numbered block
     removed meanwhile would move it. Turn-taking keeps most of this out; a
     block started in sync waits without limit.

## The design

**1. One record per strip, by name.** The mixer keeps `strips`: a dictionary
from the strip's name (`track1`, `bus2`, `master`) to a plain Event:

```
track1: (solo: 0, rec: 0, output: \master,
         sends: (bus1: (mod: nil), bus3: (mod: nil)))
```

- It holds only what no Ndef holds: solo, record arm, the output to the
  master, which buses the strip sends to, and each send's modulator. Mute is
  not in it: the Ndef owns it and it is read there. Levels and times stay in
  the Ndefs.
- The record is made in the same moment the strip's name enters
  `trackNames` and is removed with it. There is no place to keep in step, so
  fault 1 cannot happen.
- `soloStates`, `recStates`, `outputSettings`, `muteStates`, `busArr` and
  `modSendArr` stop being kept. For the code that still reads them (the
  present mixer window, the old `save` and `load`) they become answers
  worked out from the records in mixer order, so nothing else has to change
  in the same PR.
- A send is found by its bus. A slot number that is typed is worked out as
  today (question 2).

**2. Blocks by tag.** One record per block, kept by its tag: `block3: (ndef:,
channels:, live:, cond:)`. A start takes the record once and keeps it across
its waits. `Block.ndefs`, `blocks` and `liveBlocks` stay as answers in
number order for what reads them.

**3. The engine does the work; the window is told.** One path, window or
no window:

- `setMute`, `setSolo`, `setRec` and `setSend` always do the work
  themselves, then say what changed: `changed(\strip, name, key)`.
- The mixer window listens and shows it (a button's value set without its
  action). It keeps its views by strip name, not in lists by place.
- A button or menu in the window calls the same engine method a command
  calls, with its own source (`\button`, `\menu`), so the code is posted as
  now. The window never keeps a state of its own.
- A value set straight on an Ndef (mute from the IDE) tells nobody
  (`NodeProxy:set` does not notify): the window compares at its own rate, as
  it does for the meters.
- This is the present window made to follow, not the rebuilt window (5c).
  5c then replaces it without touching the engine.

**4. What this gives step 6.** A session has to write and rebuild every
strip. After 5b: everything a strip has outside its Ndefs is in one record
under its name, so the document reads it without counting places, and a
load can set solo, rec, output and sends on a strip by name in any order,
with or without the window. `rec` is added to the document's strip (it is
not read today). The document check and the stress check compare the
records as well.

## In and out

**In:** the strip records (solo, rec, output, sends and their modulators);
mute read from the Ndef; block records; the five engine methods that work
through widgets; the document reading the records, with `rec`; the tests.

**Out,** and why:

- **`vol 2 -6` still means the second strip in the mixer** (after `t rm 2`
  that is track 3). It is a way of typing, looked up when typed, and not
  kept anywhere. Controller mappings that hold such a command are a
  question for the sessions note.
- The lists `tracks`, `specs`, `masterNdefs`, `space`, `inputs`: lists of
  pairs already searched by name. Effects: slots are already named.
- The modulators' own lists (`ModMap.modNodes`, `modInfoArr`): sessions
  need modulators in the document; that belongs to the step 6 note.
- The old `save` / `load` format: keeps working, replaced in step 6.
- The mixer window's layout and its other windows (5c); what the window's
  menus do out of turn (5a's list); commands from one table.

## The pieces, in order

Each is one PR, with its tests seen to fail first. Opus builds by default;
Fable builds the two pieces where sends are made and blocks start, because
both run over several waits and have broken before (#137, #51).

| # | What | Model | Tests |
| --- | --- | --- | --- |
| 1 | The tests for faults 1–3, marked known; the stress check also compares solo, rec, output and sends by name; a check that no class outside `AssemblageGUI.sc` sets `valueAction` (fails today) | Opus | themselves |
| 2 | Strip records for solo, rec and output; mute from the Ndef; the old lists as answers; the document reads the record, with `rec` | Opus | fault 1 passes; `strips`, `track-bus-removal`, `stress`, the old `sessions` cases unchanged |
| 3 | `mute`, `solo`, `rec`: the engine does the work and tells; the window's buttons call the engine; views by name | Opus | a listener is told once per change (cloud); typed with the window open, the button shows it and the code is posted once (Mac) |
| 4 | Sends in the record: `busArr` and `modSendArr` go; `bus`, `removeBus`, the send modulators | Fable | fault 2 passes; `strip-send*`, `sound`, `mixer-ramps`, `track-presets` unchanged |
| 5 | `setSend`: one path; the send menu calls the engine | Fable | `gui-snd-level` posts the no-window code (its snapshot changes, named in the evening report); a send made from the menu is heard (Mac) |
| 6 | Block records by tag | Fable | fault 3's test; `block-*`, `rm-commands`, `source-gui` unchanged |
| 7 | Only if question 1 is yes: send controls named by sender | Fable | every snapshot with a send changes, and only in those names; old presets and sessions read |

Every piece touches the engine, so each gets a fresh Fable reviewer. Pieces
3 and 5 need the Mac's overnight slot. Then the `dev` → `master` PR.

## Risks

| Risk | Answer |
| --- | --- |
| A reader of an old list nobody remembered | the old names stay as answers until every reader has moved; each is searched for before it goes |
| The posted code changes by accident | pieces 2–4 and 6 must leave every snapshot as it is; a changed one is a bug |
| The window path is tested only on the Mac | the listener test and the `valueAction` check run in the cloud; the window tests run overnight before 3 and 5 merge |
| The window is told from a routine that is not on the GUI clock | the window defers what it shows; the engine never waits for it |
| A button calls the engine, the engine tells the window, the window sets the button: a loop | the window sets values without actions; the test counts the posted lines |
| A send made from the menu now takes the engine's order (level first, #137) and sounds different | it is the order that was fixed for typed sends; heard in the evening list |
| Old sessions and presets hold lists by place | read as before, through the answers in mixer order; the `sessions` cases stay as they are |
| Sessions turn out to need more by name (modulators) | named above as the step 6 note's question; 5b does not grow |

## Open questions for Federico

1. **Send controls named by sender in the posted code?** Today
   `Ndef('busIn1').set('vol2', -12)`: the 2 is track 2's place among bus 1's
   senders, and it changes when an earlier sender leaves. By name it would
   be `Ndef('busIn1').set('volTrack2', -12)` (and `lagTrack2`,
   `rampTrack2`; a bus sending to a bus: `volBus1`). It takes away the
   renumbering, and the line that sets every sender's level again after each
   change. It changes what is projected for every send (45 snapshots) and
   old presets and sessions are converted as they are read. The review asked
   this (its question 9) and suggested 5b. Sessions do not need it.
   *Recommended: yes, as the last piece (7), in the form `volTrack2`.* If
   no, nothing else in this note changes.
2. **Send slots: worked out, or kept?** Today the slot in `snd t 1 2 3 -6`
   and `sndset t 1 2 -3` is not a place of its own: slot 2 is the strip's
   second send in bus order. Clear slot 1 and the old slot 2 is now slot 1
   (effect slots do not move like this). And `snd t 1 2 3 -6` on a strip
   with no sends makes slot 1, whatever was typed. *Recommended: leave it
   as it is in 5b.* The record keeps sends by bus, as presets already do; a
   kept slot could be added to it later without changing files already
   saved. If slots should stay put like effect slots, that is a change to
   what `sndset t 1 2` means and wants its own short note.

Taken as the sensible default, said here so they can be overruled: the
record is the engine's and the document reads it (nothing is routed through
the document, 18 Nov); mute typed on the Ndef shows in the window; `vol 2`
stays a mixer position; a typed `snd` with the window open behaves as
without it.

## Federico's answers (10 Dec 2026)

1. **Send controls are named by sender: yes,** in the form `volTrack2`, as
   the last piece (7), in its own PR. Pieces 1 to 6 start now.
2. **Send slots stay as they are in 5b** (worked out from bus order).
   Slots that stay put would be a change to what `sndset t 1 2` means and
   want their own short note.

The defaults listed above stand.
