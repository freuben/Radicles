# 5a. One structural command at a time

Decided 8 Dec 2026 (ideation and answers the same day). Built in four PRs;
the first is described under "Built".

## The problem

Commands that build or remove things (an effect, a block, a track, a bus,
a load) run in small steps and pause between them while the server catches
up. Nothing stopped a second such command from running in one of those
pauses, so two could interleave, each working on what it read before the
pause (review C2). A command waiting for an answer that never came waited
for ever without a word (C3). A load that failed part way could leave a
strip muted. Errors went to SuperCollider's own messages only, and code
that failed was posted as if it had run (C6). Loads and morphs changed
session settings across their waits, and a morph could outlive its strip
(C9).

## Decisions

1. **What waits its turn:** every command that adds or removes something
   (effects, blocks, tracks, buses, a send being made), the loads and
   morphs, `imp`. Everything that only moves a value stays immediate:
   `vol`, `pan`, `fxset`, mute, solo, `snd` on a send that exists, sliders,
   controllers.
2. **A load with a glide:** the next command waits only while the load
   builds, not for its glide. (18 Nov still holds: a value command wins for
   its own parameter; a new load on the same strip stops the old one.)
3. **Seeing a command wait:** nothing under a second; after that one line
   saying which command waits for which.
4. **The time limit:** 10 seconds for everything, as a setting
   (`Radicles.waitLimit`), because computers differ in speed. No separate
   limit for loading. When it runs out the performer is told what did not
   finish and the command carries on from there; nothing is undone.
   (8 Dec: 10 seconds is enough for his RAVE models.)
5. **Errors** go where the commands' code is posted (the post window is
   not projected). Code that failed stays in the log, with a line after it
   saying so.
6. **A way out:** a command that drops everything still waiting; the
   command that is running is not interrupted. It is called `drop` (decided 8 Dec).
7. **Also in 5a,** as its own PR: a load or morph carries its own time and
   folder and never changes the session's (`Radicles.fadeTime`,
   `BStore.playFolder`); removing a track or stopping a block stops what
   is still running on it.

## Order of building

1. Time limits and errors that reach the performer (this note's "Built").
2. The stress case and the "is there sound" checks; the stress case is
   seen to fail before 3.
3. Turn-taking, the "waits for" line, the command that drops what waits.
4. Loads carry their own time and folder; removal stops what is running.

Model: Fable for 1, 3 and 4; the sound checks in 2 can go to Opus.

## Built

### PR 1: time limits and errors (8 Dec 2026)

- `Radicles.await(cond, what)` replaces `cond.wait` in the 64 places where
  a command waits to be called back. The time allowed is
  `Radicles.waitLimit` (10) plus the longest fade time in use, since what
  is waited for may fade something out first. **The limit is on nothing
  happening, not on the whole wait:** a wait for something made of many
  steps (every effect of a session, a strip with several reverbs to
  remove) goes on while code is posted or other waits are answered, and
  runs out only when nothing has happened for the time allowed. Then:
  `// !! <what> did not finish (nothing happened for N seconds): carrying
  on without it`.
- One wait keeps no limit on purpose: a block started "in sync" waits for
  its start to be given (`Block.play`, `timecond`).
- `Radicles.problem(string)` is the one way to tell the performer: one
  `WARNING:` line in SuperCollider's post window. (First built as `// !!`
  comment lines in the generated code; changed on 9 Dec 2026, see "What is
  said is not generated code" below. Where this note writes `// !! …`, read
  the `WARNING:` line.)
- `radcode` and `radlog` run code through `radrun`: code that does not
  compile or fails as it runs is said on the next line, and the command
  carries on with nil (before, an error ended the command's routine and
  left its callers waiting).
- **A SuperCollider fault met on the way (3.14.1, checked 8 Dec):** an
  error caught by `try` in the middle of an expression (`left = left ++
  this.method`, and the method fails) leaves that expression's values on
  the stack; the code that called the `try` then goes wrong (a value where
  a name should be). So:
  - `radrun` runs the code in a routine of its own (a stack of its own); a
    wait in the code is passed on to the caller;
  - `Radicles.guard(what, onFail, func)` (a failure inside is posted, said,
    and `onFail` is called) is used **only as the whole body of a forked
    routine**, where nothing returns to a caller: `Block.play`'s routine
    and the three forms of `tload`;
  - code that must clean up in the middle uses `protect`, which lets the
    error go on (`applyTrack`).
- `Block.play`: a block number below 1, and a start replaced by a newer one
  while the block was being made, now call back.
- `tload` that fails part way: mute and output go back to what they were
  before the load, and it is said; the timed form stops its glides, puts
  its times and fade times back and calls back.
- An unknown command is named (`no command called x`); a command that does
  not take what was typed says what it takes.

Left for later PRs of 5a (the independent review's points included):

- The 138 waits for the server itself (`server.sync`) have no limit yet.
  They only hang when the server has stopped or does not answer; the
  proposal is one `Radicles.sync` that says so once and does not wait
  again while the server is away.
- One limit for everything, as decided: a single step that takes longer
  than the limit with nothing posted meanwhile (a large model loading) is
  said to be stuck while it is still loading, and the next step starts.
  The limit is raised with `Radicles.waitLimit`.
- The fade time added to the limit is the longest of any Ndef, so one
  strip with a very long fade makes every wait patient; and an effect
  removed with a long fade of its own no longer counts once it is cleared.
  The fade of the thing waited for would be exact.
- After a wait runs out, a late answer can end the next wait in the same
  loop early (the loops share one Condition). Turn-taking (PR 3) gives each
  command its own.
- A call back that itself fails is called a second time by `guard`.
- A block start that fails does not free the buffer it loaded.
- `errors: true` in a test turns the whole error check off for that test;
  naming the expected error would be tighter.
- (Done, 9 Dec 2026: the old `.warn` messages are `.radwarn` and go
  through `Radicles.problem`.)

### PR 2: the stress case and the sound checks (8 Dec 2026)

- `Tests/cases/stress.scd`: commands typed while another is still at work.
  No snapshot (what is posted depends on timing; new test option
  `snapshot: false`): the mixer's lists, the document check and "no error
  posted" decide. Seven short tests, and 40 commands chosen at random (the
  same every run) typed one at a time, with up to 0.2 s between them, and
  with no time between them.
- **Seen to fail before turn-taking** (cloud, 8 Dec), which until now was
  only read from the code: two effects typed together for one strip (the
  first is listed but is not in its strip); an effect and its removal typed
  together (the effect stays); an effect for a track that is being removed
  (listed for a track that is gone, and an error). These are marked known
  until PR 3. The 40 commands with up to 0.2 s between them passed.
- `~radSound` and `~radSilent` (in `Tests/RadTest.scd`) read the level of an
  Ndef's output on the server. 21 existing tests also check what is heard
  after their commands; a new case `sound` covers sound files, mute, solo,
  sends and `t rm`. No snapshot changed.
- Left out of the sound checks: `blk stop` during a `blkload` crossfade (the
  old sound may go on for the crossfade's time: to be heard and decided);
  `st 2 8` (the check comes before the fade ends); patterns.

- What the stress check does not look at yet (the independent review, for
  PR 3): the lists `specs`, `masterNdefs`, `trackNames` and `inputs`; that
  a removed effect's or track's Ndef is really gone from the server; the
  `inTrack` and `spaceTrack` Ndefs; blocks are looked up by position; and
  whether what should play is heard.

### PR 3: commands take turns (9 Dec 2026)

- **What takes a turn** (`RadTurn.names`): `start`, `asm`, `t`, `b`, `in`,
  `in2`; `fx`, `fxload`, `loadfx`, `csload`, `csfree`, `tload`, `load`,
  `imp`; `blk`, `blkn`, `pl`, `pl2`, `plpv`, `lp`, `lp2`, `lppv`, `st`,
  `pn`, `blkload`, `metro`, `run`; `mod`, and the commands that take a
  modulator off (`unmod…`); `snd` and `sndry` when they make or clear a
  send. A modulator put on with a value command (`vol t 1 sin`, `pan`,
  `trim`, `fxset`, `blkset`, `sndset`) takes its turn in the engine, where
  it is made (`Function:radturn`). Everything else runs at once, as
  before: `vol`, `pan`, `trim`, `mute`, `solo`, `fxset`, `blkset` with
  values, `modvol` and the like (they look at a modulator or move its
  values), the lag and fade commands, saves, `sload`, `snd` for a send that
  is there, the forms that only list (`tload`, `fxload pch`), `kill`,
  `drop`.
- **How:** the call window gives such a command a turn (`RadTurn.take`). If
  none is at work it runs at once; else it waits in order. A command typed
  by a command (a session load) runs as part of that command's turn.
- **How a turn knows it has finished.** The command's function runs in a
  `RadSourceEnvir` that carries the turn (`~radTurn`), and every routine
  made inside inherits it (as the source of a command already was). The
  engine starts its routines with `.radfork`, which counts them into the
  turn; the turn ends when the command's function has returned and every
  counted routine has ended. The server's boot calls back from outside:
  `RadTurn.keep` carries the turn over it.
- **Not counted on purpose** (plain `.fork`): what only waits for a fade to
  end before tidying up (a stopped block's buffer and fade time, a removed
  effect's buffer), and the mixer window's own routines. So `st 1 30` does
  not hold the next command for 30 seconds.
- **A load holds its turn while it builds, not while it glides** (decision
  2): `RadTurn.built` where the glide or crossfade starts (`fxload`,
  `blkload`, `csload`, `tload`). A load made of loads takes a hold first
  (`RadTurn.hold`) so that the inner ones do not end the turn early.
- **A track load that fades the whole track out first** gives its turn up
  for the fade (`RadTurn.pause`) and takes a turn again before it builds
  (`RadTurn.resume`), ahead of commands typed meanwhile.
- **A turn in which nothing happens** for the time a wait is given (the
  limit and the longest fade time) is said (`// !! <command> did not
  finish…: the next command can start`) and the next command starts.
- **Seeing it:** a command still waiting after a second posts one line,
  `// <command> waits for <the command at work>` (`RadTurn.showAfter`).
- **`drop`** drops the commands that wait and names them; the command at
  work finishes. A load waiting to build after its fade-out is not dropped.
- **Not in turns yet:** what the mixer window's buttons and menus start
  (they call the engine, not the call window; the GUI rebuild), `rec`,
  `fxbypass`, `outmenu`, `inmenu`. A removal with a long fade time of its
  own (`t rm` on a strip given `fade t 1 20`) holds its turn for the fade.
- **`(a & b)`** is unchanged: its parts start together, as they always
  have (two sound files started on one line). A line with a part that
  takes turns takes one turn as a whole and holds it until every part has
  ended (through a glide too, so one part that glides does not end the
  turn while another builds); inside it the parts run at the same time, so
  parts that work on the same strip can still get in each other's way, as
  before. Other commands wait for the whole line. A line of commands that
  only move values does not wait.
- **A start or a stop for the block that is being started now does not
  wait** (issue #51 stays as it was): `pl 1 a` then `st 1` cancels the
  start while it loads, `pl 1 a` then `pl 1 b` plays only b. A stop also
  takes away the starts of its block that are still waiting.
- **A queued block start looks in the Play folder of the moment it was
  typed** (`pl 2` typed while it waits does not move it; used by PR 4).
- **An effect for a strip that is not there** (removed while the command
  waited) is said: `// !! Track not found: track2`.

After the independent review (9 Dec 2026), also:

- An error in a counted routine: `protect` is not used to notice it. Twice
  on the dev Mac, after an error had gone through `protect` in a routine of
  a turn, sclang stopped (once it ended, once it hung; 1 run in about 17,
  not reproduced since). `RadTurn.prAlways` puts a handler on the routine
  instead: it runs where the error is thrown, nothing is unwound, and the
  error goes on to be posted as before.
- A server still booting is not a turn that has stalled.
- **Left, known:**
  - No way to end the command at work by hand: `drop` only drops what
    waits; a turn that has lost count ends when its time runs out (the
    limit and the longest fade time in use: with `fade t 3 60`, 70
    seconds). A question for Federico: should `drop` typed again end the
    command at work?
  - Not in turns: the RAVE set-up commands (`brave`, `bafter`, `bmuslat1`,
    `braven`: the model loads from a call back, and a large model takes
    longer than the limit), the record-buffer commands (`@`, `fr`, `sr`,
    `lr`), `mapouts`, `rymerout`, `prec`, `ndef x <> N`; `mod` (HID) takes
    a turn that ends at once.
  - A routine holding its turn for a load made of loads that is stopped
    from the mixer window keeps its hold: the turn then ends when its
    routines end, not at "built".
  - Turns held for a fade besides `t rm`: an effect with buffers replaced
    (its slot's fade), a pattern started over a sound-file block, a bypass
    inside `csload … none`.
  - `snd t 1 1 2 -6` for a send to bus 2 that sits in slot 2 takes a turn
    though it only moves a level (sends are found by slot).
  - A session `load` now holds its turn (it did not); no test has a saved
    session to load yet.

### PR 4: loads carry their own, and stop when their strip is taken (9 Dec 2026)

- **The time** was already the load's own: since "Time in Radicles" (19 Nov)
  a load holds the fade time of the things it loads onto
  (`Radicles.holdFade`) and no longer sets `Radicles.fadeTime`. Nothing to
  change.
- **The folder.** A block preset whose sound file is in another Play folder
  than the one in use used to change `BStore.playFolder` while the block
  started and put the old one back, so a folder chosen meanwhile was lost.
  The start now carries the folder (`Block.play(… folder:)`, down to
  `BStore.add`, `addAll`, `addRaw`, `getPlayPath`), and the session's is
  never touched. A block start also keeps the folder that was in use when
  it was typed, whatever is chosen while its file loads.
- **Stopping what is still running.** Already there when the review's
  finding was taken up: removing a track or bus, removing or replacing an
  effect, stopping or removing a block each stop the loads running on
  them. Added: `csload` on a strip stops a `tload` still running on it (it
  went on moving the strip under the new load), and killing the mixer
  stops every load running on it.
- **Left as it is:** `fxload` or `blkload` during a `tload` of the same
  track does not stop the track load; the track load goes on with the
  rest. A send's glide to a bus that is removed meanwhile is not stopped.

## What is said is not generated code (9 Dec 2026)

Federico's decision, after seeing warnings as `// !!` lines in the code:

- The generated code is what is projected in a performance; a warning or a
  failure is a note to the performer, not part of the piece. He can always
  see SuperCollider's post window while performing and does not project it.
- So everything said this way (the old warnings, now `.radwarn`, and the 5a
  failures: "did not finish", "failed", "Track not found") is one
  `WARNING:` line in SuperCollider's post window and nothing else: not in
  the Radicles post window or document, not sent by OSC, not in the code
  log.
- Nothing is kept. `Radicles.problems` (the last 50) is gone: sessions hold
  state, not what happened on the way, and the post window can be saved as
  text after a gig. If a history of a performance is built later, whether
  each command's outcome belongs in it is a question for that note.
- Tests hear what is said through `Radicles.problemCapture` (nil unless a
  test sets it, as `postCapture` is for code). The harness keeps every one
  in `~radSaid` for checks and writes each as a `// !!` line in the
  snapshot of the command that was running, so a snapshot still shows what
  a command says.

The notes that are not problems (`Radicles.say`: "blk 2 waits for blk 1",
"dropped: …", "nothing is waiting", "the server answers again", "the tload
on track1 is stopped by this csload…") left the generated code the same
day, on his word: each is a plain line in SuperCollider's post window.
Tests hear them through the same listener (`~radNotes`); they are in no
snapshot, since when they come depends on timing.
