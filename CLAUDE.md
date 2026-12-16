# Radicles – working notes for Claude

Radicles is a live-coding and performance environment for SuperCollider 3.14.1
(a Quark). Federico Reuben is its author, artistic lead and lead user; Claude is
senior engineer and project manager. This file holds what every coding
session needs.

**How we work** is decided in `docs/working-as-a-team.md` (9 Dec 2026, a
two-week trial from 10 Dec, review on 24 Dec). This file is the short form;
if the two disagree, the note wins and this file is fixed.

**Design notes:** the decided ones are in `docs/` (start with
`docs/status.md`, `docs/design-principles.md` and
`docs/working-as-a-team.md`; the plan is `docs/implementation-plan.md`, each
step's note is in `docs/design/`). Drafts are written in the repository too:
a file in `docs/design/` on a branch, marked as a draft with its open
questions. Merging it is the decision. The claude.ai Project is for talking
and holds nothing that must be remembered. Federico's own uncommitted drafts
in `docs/design/draft-*.md` are his: never commit or change them.

## How we work: a team, two contacts a day

Federico is CTO and artistic director. Claude works as a team: a lead
session, builder sessions, reviewer sessions. He is in touch twice a day.

- **Morning.** Ideation on what he brings. The lead shows the day's list:
  each piece of work, its line, its model, and the decisions it needs, each
  with a recommended answer. **What he approves on the list is the go-ahead
  for the day;** his answers to its questions count too. Anything not on the
  list is still ideation: no code, no branches, no pull requests.
  - **The list is a queue longer than the day,** in plan order, sized in
    hours: a piece takes about 2 to 2.5 hours from brief to reviewed, so a
    day is three to four main-line pieces and a side line. Reviews of
    finished work take minutes and do not fill a day.
  - **Every question the day needs is on it** (wording, names, models, the
    Mac's time, overnight runs). Think the day through first.
  - The briefing ends when he has answered.
- **During the day: 7 to 8 hours of work, and no messages.** No progress
  notes, no "the review is back", no questions. A decision that is his
  (behaviour a performer notices, a name, anything hard to undo) goes on the
  evening list with a recommended answer, and the work carries on. The one
  exception: something broken on `master` or on his Mac. If he writes,
  answer that and nothing more.
  - **Building does not wait for his yes.** A piece a performer would
    notice is finished, reviewed and held as a draft pull request, and the
    next piece is built on top of it. A "no" means rework; that is accepted.
  - **The day does not end when the list does.** Carry on in plan order
    with pieces that follow a decided note, held as drafts. Never write the
    evening report early.
  - Stagger cloud runs, the main line first.
- **Evening.** At about 18:00 (or the time he names), not when the work
  runs out. One report from the lead, also kept as `docs/daily/<date>.md`
  (public: write it knowing that); it ends with the usage figures:
  1. **Try this:** one list for the whole day, in an order that plays
     through, about ten minutes, saying what he should hear or see. A
     skipped day carries over.
  2. Merged today, one line each, in plain language.
  3. Decisions for tomorrow, grouped, each with a recommended answer.
  4. Not finished or set aside, and why.
  5. Prototypes: what each showed, and what there is to hear or see.
- **Days he is away:** he says the evening before whether the next day is
  a working day (the evening report asks). If it is, the lead sets a
  wake-up for 09:00 and carries on from the approved queue, building
  nothing that needs a new decision; the evening lists add up. Without
  that line, nothing runs that day.
- **Reverting:** when he says "take it out", the lead reverts it in `dev`
  the next morning, with a line in `docs/decisions.md`; the idea goes back
  to ideation.
- Small fixes he asks for directly are approved work already.

**Three lines of work.**

- **The main line:** step 5b, then step 6 (sessions). One builder at a
  time, several pieces a day, each built on the one before.
- **Side lines:** real development in files the main line does not touch,
  each with its own design note, merged into `dev`. Two sessions never
  write the same files. First: library files, one file per unit.
- **Prototypes:** on `explore/<idea>` branches, on topics he chooses or
  approves. Never a pull request, never merged; each ends in a short note
  and something to hear or see. A kept idea is rebuilt from `dev` with its
  note and tests. So far: GUI clients over OSC (10 Dec, kept for step 8),
  planes (11 Dec). Prototyping is not building: step 8 still comes after
  sessions.
- At most three sessions build at once (one per line), plus the lead and
  short reviewer sessions.

**Branches and pull requests.** Branch from `dev`; pull requests into
`dev`; one coherent change each, with its tests. Never push to or merge
into `master`.

**The team merges into `dev`** when all of these hold:

1. It follows a decided design note, the morning list, or is a fix.
2. The whole suite has passed in the cloud on its last commit.
3. A fresh reviewer session has read it, if a performer would see or hear
   the change or it touches the engine; what it found is acted on or
   written down.
4. Every changed snapshot is intended and named in the evening report.
5. If it touches windows, the Mac-only tests have passed (overnight).

**Pull request descriptions** in plain language: what changes for the
performer, the decisions it follows, tests, cloud and Mac results, the
model, and a line or two on what to try. The day's full "Try this" is in
the evening report.

**Commands people already type don't change** unless agreed. New behaviour
comes with tests, checked to fail without the change.

## Releases: `dev` to `master`

`master` must not fall behind: Federico tests on the performance Mac, and
that only gets `master`. Raising it is the lead's job, not his.

- At the end of each main-line step, or after about a week of work, the
  lead opens a `dev` → `master` pull request with a "try this on the
  performance Mac" list and asks when he can rehearse with it. He merges;
  the lead tags the merge (`v0.x.y`, the same tag on RadiclesLibs).
- **Only the next main-line step waits** for his answer ("not this week,
  carry on" is one). Side lines and prototypes carry on.
- Not in the days before a gig (see Two Macs).

## Which model does what

Every piece of work names its model, in the day's list and in its pull
request. The rule: the cheapest model whose result can be checked.

| Role | Model | What it does |
| --- | --- | --- |
| Lead | Fable in the morning, Opus in the day | plans the day, writes briefs, checks results against the code and the test runs (a report is not proof), merges, writes the evening report, raises releases |
| Designer | Fable | design notes, anything that changes the plan |
| Builder | Opus | builds one piece from a decided note or a clear brief, test first; starts its own cloud runs |
| Builder, hard engine pieces | Fable | turn-taking, anything asynchronous, the hard parts of sessions; the lead decides which |
| Reviewer | Fable, a fresh session | every change a performer sees or hears and every engine change, before merging; answers the principles' checklist |
| Chores | a smaller model | watching test runs, collecting results, copying snapshots |

- A piece Opus has failed twice goes up to Fable, not a third try.
- **Fable is kept for what needs it.** Federico selects Fable in the lead's
  chat for the morning conversation and Opus once the list is approved;
  a fresh lead chat each morning, from the last evening report. Reviews get
  narrow briefs that say what not to read. A piece with clear tests for
  "done" is built by Opus and reviewed by Fable, whatever its note says.
- Sessions are short and start from a written brief that names the files
  and what done looks like. No session waits idle for a test run; cloud
  runs are checked every few minutes, never watched continuously (that
  used up GitHub's hourly allowance on 9 Dec).

## Two Macs

- **Dev Mac** (research-group laptop): Radicles development and Mac-only
  testing happen here. **Its main checkout is Federico's and is always on
  `dev`:** sessions never work in it; each works in its own copy (a
  worktree outside the Radicles folder, see Tests). The lead brings it up to
  the latest `dev` before the evening report, when he is not running
  Radicles, and says that the IDE needs Language > Recompile Class Library.
  His uncommitted files there are never touched; stage files by exact name,
  never a folder (the repository is public).
- **Performance Mac** (Federico's own laptop, for rehearsals and gigs): runs
  `master`, plus a gig tag before gigs. New features reach it through a
  `dev` → `master` pull request, then a pull and a class-library recompile
  there. Don't change it close to a gig.
- **RadiclesFiles is not synced** between the Macs. It lives in
  `~/Library/Application Support/SuperCollider/Extensions/RadiclesFiles`; if a
  test fails because a file is missing, name the file.
- **Mac-only tests** run in the time he names: the morning asks which Mac
  he is on, when it is free, and whether tests may run overnight (always
  with his yes). Overnight runs start after the evening report, with the Mac
  kept awake; results go in the morning list. While he is using the Mac
  (trying something, rehearsing), no team test runs on it, even on a day
  he called free.

Dev Mac setup checklist:

1. Xcode command-line tools.
2. SuperCollider 3.14.1 and sc3-plugins.
3. The Radicles Quark as a git checkout on `dev`.
4. RadiclesLibs.
5. RadiclesFiles.
6. Homebrew, then `gh auth login`.
7. Claude Code, opened on the Quark folder.
8. The smoke test: `Tests/ci/run-headless.sh check smoke`.

## Federico's Mac

- Don't recompile the class library, run tests, or switch the main checkout
  while he has Radicles running or is about to perform: outside the
  overnight time, ask first (on the evening list).
- His SuperCollider tabs hold his own work: never overwrite them.
- A Bluetooth headset or Zoom can change the audio device's sample rate and stop
  servers booting; the tests' muted server uses port 57150 (`RADTEST_PORT`).
- For long runs keep the Mac awake: `caffeinate -dimsu -t <seconds>`.

## Tests

Snapshot tests of the code each command posts, plus checks; see
`Tests/README.md`.

```
Tests/ci/run-headless.sh [check|update] [case] [test]
```

- Tests use the classes, cases and snapshots of the folder sclang compiles
  (`Radicles.mainPath`, the folder `Radicles.sc` was compiled from). On the
  Mac that is the folder the test script is in.
- To test a branch without switching that checkout: make a worktree outside
  the Radicles folder and run the worktree's own `Tests/ci/run-headless.sh`
  with its own `RADTEST_PORT` (the script writes a configuration for the
  folder it is in; `RADTEST_CONF` overrides it). Its results go to the
  worktree's `Tests/results/`. The script refuses to run under
  `RadiclesStable`.
- **Two runs at once on the Mac** only from different checkouts with
  different ports (`RADTEST_PORT=57160` for the second); never two in the
  same checkout (its results folder is deleted at the start of a run).
  Tests run in the cloud by default:
  `gh workflow run tests.yml --ref <branch> [-f case=<case>] [-f test=<test>]`;
  a changed snapshot can be taken from the run's artifacts
  (`gh run download`).
- New test: `update` to write its snapshot, read the snapshot, then `check`.
- A changed snapshot is a change in what performers see: intended, or a bug.
- A snapshot must not depend on timing (asynchronous posts land in another
  command's block on a slower or faster machine): give the command a fixed wait
  (`["cmd", 3]`) or check in `code:` instead.
- `known: "reason"` marks a reported problem; `gui: true` tests need windows
  (skipped in the cloud, run on the Mac); `docCheck` compares the document with
  the running system after every command.
- Federico performs at 48 kHz (the RAVE models' rate): set the Mac's audio
  device to 48 kHz for test runs. Two tests fail at 44.1 kHz.
- Full suite: about 650 tests; about an hour in the cloud, 2+ hours on the
  Mac. Run the cases a change touches first; the whole suite in the cloud
  before merging.

## Code

- `Classes/Radicles/` commands (`RadiclesCmds*.sc`, registered by type
  signature in the call window); `Classes/Assemblage/` the mixer engine and GUI;
  `Classes/Block.sc` sources; `Classes/RadDoc.sc`, `RadUnit*.sc` the document
  model (units, presets, chains, strips, tracks, morphs, libraries).
- `Files/` is the Main library: one file per unit, `Files/<Type>/<name>.scd`
  (`desc:`, `def:` with `->` specs, `specs:`). Other libraries are in the RadiclesLibs repo; selected with `imp`
  (`Radicles.excludeLibs`). The performer's data (presets, sound files,
  settings) is in RadiclesFiles, outside this repo (`Radicles.filesPath`).
- **Commands generate code.** Everything a command does is posted and run
  through `.radcode` (or `radpost` / `radpostcont`), so the post window shows
  what ran. Don't call Ndefs silently. (It is a transparent record, not a
  replayable one: Radicles' own lists are not in the posted code. Getting a
  state back is what sessions are for.)
- **Document model:** the Ndefs own the values; the document tracks the
  structure and everything a session needs, so sessions can be saved and
  loaded. Values are read from the running system when the document is read;
  hooks keep only structure in step; nothing is routed through the document
  (the "ownership switch" was dropped on 18 Nov 2026). Strips are keyed by
  name, never by position in Assemblage's lists.

## SuperCollider gotchas met so far

- Strings: compare with `==`, `includesEqual`, `indexOfEqual`; `includes` and
  `indexOf` use identity (library names, folder names).
- Nothing may follow `^` in a block (it won't compile).
- GUI work on `AppClock` (`defer`, `fork(AppClock)`); `Server.default.sync` only
  inside a Routine.
- `NodeProxy:lag` rebuilds the proxy (a crossfade): wait its fade time before
  setting values meant to glide.
- Qt windows placed before they are shown count the title bar differently
  (about 20 px); window position work is deferred to the GUI rebuild.
- A closure made in a loop and deferred sees the loop variable's last value
  if the variable is declared outside the loop: declare it inside.
- `.interpret` returns nil on a compile error and the code after it carries
  on.
- `Condition.wait` has no timeout: a completion function that is skipped on a
  failure path hangs the routine without a trace. Every failure path calls
  back.
- `NodeProxy:set` does not notify dependants; a window can't listen to an
  Ndef's values, it must compare or be told.
- Removing from a collection inside its own `do` skips items.
- `select`, `reject` and `collect` on a `List` give an Array, and `add` on
  an Array does not always change it: keep a list a List
  (`List.newFrom(list.reject{…})`).
- Controls named by position (`vol1`, `vol2`) keep their old values in the
  node map when the function is rebuilt with fewer of them: set them again.
- `try` leaves the stack wrong when the error is thrown in the middle of an
  expression (`left = left ++ this.method`): the caller then fails in
  unrelated ways. Use `Radicles.guard` only as the whole body of a forked
  routine; run code that may fail with `radrun` (its own routine); clean
  up with `protect`. A `try` that is a whole statement does not help either
  when the error is rethrown inside it (`loadPath` of a broken file): run
  such code in a routine of its own, as `ModFile.loadUnit` does.
