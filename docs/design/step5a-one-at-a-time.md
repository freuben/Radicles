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
5. **Errors** go where the commands' code is posted (the post window is
   not projected). Code that failed stays in the log, with a line after it
   saying so.
6. **A way out:** a command that drops everything still waiting; the
   command that is running is not interrupted. Its name is still open
   (suggestions: `drop`, `skip`, `unqueue`).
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
  a command waits to be called back. The time given is `Radicles.waitLimit`
  (10) plus the longest fade time in use, since what is waited for may fade
  something out first. When it runs out: `// !! <what> did not finish in N
  seconds: carrying on without it`.
- One wait keeps no limit on purpose: a block started "in sync" waits for
  its start to be given (`Block.play`, `timecond`).
- `Radicles.problem(string)` is the one way to tell the performer: a
  `// !! ` comment line through `radpost` (post window, document, code log,
  OSC). `Radicles.problems` keeps the last 50.
- `radcode` and `radlog` run code through `radrun`: code that does not
  compile or fails as it runs is said on the next line, and the command
  carries on with nil (before, an error ended the command's routine and
  left its callers waiting).
- `Radicles.guard(what, onFail, func)`: a failure inside is posted, said,
  and `onFail` is called. Used around `Block.play`'s routine and both forms
  of `tload`.
- `Block.play`: a block number below 1, and a start replaced by a newer one
  while the block was being made, now call back.
- `tload` that fails part way: mute and output go back to what they were
  before the load, and it is said; the timed form puts its times and fade
  times back and calls back.
- An unknown command is named (`no command called x`); a command that does
  not take what was typed says what it takes.

Left for later PRs of 5a:

- The 138 waits for the server itself (`server.sync`) have no limit yet.
  They only hang when the server has stopped or does not answer; the
  proposal is one `Radicles.sync` that says so once and does not wait
  again while the server is away.
- After a wait runs out, a late answer can end the next wait in the same
  loop early (the loops share one Condition). Turn-taking (PR 3) gives each
  command its own.
- The 400 or so `.warn` messages still go to SuperCollider's messages only;
  moving them to `Radicles.problem` is mechanical work (Opus).
