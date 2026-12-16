# Working as a team (proposal)

Status: **decided, 9 Dec 2026, for a two-week trial** (from 10 Dec; a
review on 24 Dec). Federico answered every question on 9 Dec; his answers
are recorded below. `CLAUDE.md` and the other documents are rewritten to
match in a separate pull request, which he reads before it is merged.
Model: Fable wrote the proposal; Opus recorded the answers.

## Why

Federico, 9 Dec: development feels slow, and he has become the bottleneck.
He wants to work as CTO and artistic director with a team, not with one
developer: ideation, testing in rehearsal and performance, and two contacts
in a working day, one at its start and one towards its end.

Where the time went on 9 Dec, as an example:

- Six pull requests waited for him and were merged by hand, in order.
  Because anything a performer sees waited for him, they were stacked on
  each other, and the stack gave merge conflicts.
- The whole test suite takes an hour in the cloud.
- One session did everything, one piece after another, and the strongest
  model did the mechanical work too.
- Questions reached him one at a time.

## What stays as it is

- Federico decides the vision, the names, the syntax and how Radicles
  behaves. Only the time of asking changes.
- `master` is his. Releases, tags, the performance Mac and the days before a
  gig are as they are in `CLAUDE.md`.
- Nothing a performer types changes without his agreement. New behaviour
  comes with tests that fail without it.
- Nothing is built from an idea that is still being explored.

## The working day

**Morning (Federico and the lead).**

- Ideation on whatever he brings.
- The lead shows the day's list: each piece of work, its line (see below),
  its model, and the decisions it needs, each with a recommended answer.
- **What he approves on that list is the go-ahead for the day.** His answers
  to its questions count as go-ahead too. Anything not on the list is still
  ideation.
- **The list is a queue, longer than the day** (14 Dec). It is in plan
  order and holds more than the team can finish: the next main-line pieces,
  a side line, and what follows them. It is sized in hours with the measured
  figure, not by counting what is waiting: a piece takes about 2 to 2.5
  hours from brief to reviewed (build 45 to 60 minutes, cloud run 20 to 40,
  review a few minutes, fixes about 40), so a day is three to four main-line
  pieces and a side line. Reviews of work already built take minutes and do
  not fill a day. The lead writes the hours beside the list.
- **Every question the day needs is on the list:** wording, names, models,
  the Mac's time, overnight runs. The lead thinks the day through before
  showing it. A question that could have been asked in the morning and was
  not is the lead's mistake, and still waits for the evening.
- He names the time the dev Mac is free for tests that need it, in the
  morning or when he stops using it.
- The briefing ends when he has answered. After that the lead sends
  nothing until the evening report.

**During the day (the team).**

- No interruptions, and no messages: no progress notes, no "the review is
  back", no questions. A session that meets a decision that is his writes
  the question on the evening list, with a recommended answer, and takes
  other work. The one exception: something is broken on `master` or on his
  Mac. If he writes during the day, the lead answers that and nothing more.
- **Building does not wait for his yes** (14 Dec). A piece that changes what
  a performer sees or hears is finished, reviewed and held as a draft pull
  request; the next piece in the queue is built on top of it. The evening
  report asks all the yes-questions together. If he says no to an early
  piece, the pieces built on it are reworked: that cost is accepted.
- **The day does not end when the list does.** If the queue runs out, the
  team carries on in plan order with pieces that follow a decided note,
  held as drafts, as on a day he is away. It never stops early.
- Cloud runs are staggered, the main line first: eight started together
  on 14 Dec only queued.
- Each piece of work has its own session, its own branch and its own copy of
  the code. Tests run in the cloud.
- The team merges into `dev` (see "Merging into `dev`").

**Evening (the lead's report).** At a fixed time, about 18:00 unless he
names another in the morning; not when the work runs out. Work that
finishes after it goes in the next report. It ends with the usage figures
(the weekly limits, read from the app). One message, in this order:

1. **Try this:** one list for the whole day, in an order that plays through,
   about ten minutes, saying what he should hear or see. The dev Mac's
   checkout is on `dev`: one recompile, one pass. A day he skips carries
   over into the next list.
2. **Merged today:** one line each, in plain language.
3. **Decisions for tomorrow:** grouped, each with a recommended answer.
4. **Not finished or set aside,** and why.
5. **Prototypes:** what each showed, and what there is to hear or see.

## The team

| Role | Model | What it does |
| --- | --- | --- |
| Lead | Fable in the morning, Opus in the day (14 Dec) | plans the day, writes the briefs, checks results against the code and the test runs (a report is not proof), merges, writes the evening report, raises the release question |
| Designer | Fable | design notes, and anything that changes the plan |
| Builder | Opus by default | builds one piece from a decided note or a clear brief, test first |
| Builder, hard engine pieces | Fable | turn-taking, anything asynchronous, the hard parts of sessions; the lead decides which pieces these are |
| Reviewer | Fable, a fresh session | reads every change a performer sees or hears, and every engine change, before it is merged; answers the principles' checklist |
| Chores | a smaller model | watching test runs, collecting results, copying snapshots |

Rules for choosing a model:

- The cheapest model whose result can be checked.
- A piece Opus has failed twice goes up to Fable; it is not tried a third
  time.
- Sessions are short and start from a written brief. No session waits idle
  for a test run.
- Every piece of work still names its model, in the day's list and in its
  pull request.
- **The lead's chat** (14 Dec): Federico selects Fable for the morning
  conversation (ideation, design, anything that changes the plan) and Opus
  once the list is approved. Checking runs, merging, tagging, wording
  questions and the evening report are Opus work: the merge rules are
  mechanical and the review verdicts come from Fable sessions whatever the
  chat is on. A fresh lead chat each morning, started from the last evening
  report: a long chat re-reads its whole history at every turn.
- **Reviews are briefed narrowly:** the brief says what to read and what
  not to (only the last fix of a piece already reviewed; the hand-made
  parts of a mechanical change, with a test or script for the rest). Small
  unrelated changes can share one fresh reviewer session.
- A piece the note assigns to Fable may be built by Opus when it has clear
  tests for "done"; a Fable session reviews it, and it goes up to Fable
  after two failures.

## Three lines of work

- **The main line:** step 5b (structure by name), then step 6 (sessions).
  One builder at a time, since it is the engine, but several pieces in a
  day, each built on the one before (see "During the day"). 5b also makes later steps parallel:
  anything that only reads the document (the windows as observers, the
  protocol, the browser interface) can be built apart from the engine once
  the document is stable.
- **Side lines:** real development in files the main line does not touch.
  Each has its own design note and merges into `dev`. First candidate:
  library files, one file per unit. Side lines are chosen by the files they
  touch: two sessions never write the same files.
- **Prototypes:** to find out what an idea is. On `explore/<idea>` branches,
  never merged, ending in a short note and something to hear or see. An idea
  that is kept is rebuilt from `dev` with its note and tests. One or two at
  a time, on topics Federico chooses or approves in the morning. Prototyping
  points is not building points: step 8 still comes after sessions.

Design notes for later steps can be drafted ahead by the designer, so his
questions arrive in batches.

**Releases.** At the end of a main-line step the lead opens the
`dev` → `master` pull request and asks when he can rehearse. Only the next
main-line step waits for that answer; side lines and prototypes carry on.

## Merging into `dev`

The team merges a pull request into `dev` when all of these hold:

1. It follows a decided design note, the morning list, or is a fix.
2. The whole suite has passed in the cloud on its last commit.
3. A fresh reviewer session has read it, if a performer would see or hear
   the change or it touches the engine, and what the reviewer found is
   acted on or written down.
4. Every changed snapshot is intended, and the evening report says which
   changed and why.
5. Tests that only run on the Mac (windows) have passed in the Mac's time
   slot, if the change touches windows.

`dev` may then hold something Federico does not like when he tries it. The
answer is a new change the next day (or a revert), not a change to `master`:
nothing reaches `master` without him.

## The dev Mac

- **The main checkout is Federico's and is always on `dev`.** Sessions never
  work in it; they work in their own copies. His uncommitted files there
  (drafts, the review report) are never touched, and files are still staged
  by exact name.
- The lead updates the main checkout to the latest `dev` before the evening
  report, when he is not running Radicles, and says that the IDE needs
  Language > Recompile Class Library.
- Tests run in the cloud. What needs the Mac (window tests, anything the
  cloud cannot do) is collected and run in the time he names each morning,
  with the Mac kept awake.
- Cloud runs are checked every few minutes, not watched continuously (on
  9 Dec continuous watching used up GitHub's hourly allowance).

## Design notes

Drafted in the repository: a file in `docs/design/` on a branch, marked as
a draft with its open questions. His answers go into the note; merging it
is the decision, and it gets a line in `docs/decisions.md`. The claude.ai
Project is for talking and ideation and holds nothing that must be
remembered.

## Risks, and what answers each

| Risk | Answer |
| --- | --- |
| Work drifts from Federico's taste (on 9 Dec, 760 changes were built from one line of an overnight list and reversed when he saw them) | behaviour is decided in the morning, before building; one evening list to try; `master` is his |
| More is built on a wrong guess before he sees it | a session that is unsure does not build; small pull requests; a day's work, not a week's, between his looks |
| A session says "done" and it is not | the lead checks the code and the test runs; the reviewer is a fresh session; the whole suite must pass |
| Opus gets timing in the engine subtly wrong | test first; Fable reviews; the hardest pieces stay with Fable |
| Two sessions change the same files | side lines are chosen by files; one writer per set of files |
| Prototypes are built on ground that moves | they are thrown away; only the note is kept |
| Cost: several sessions use more of the weekly allowance | Opus by default, short sessions, no waiting; the lead reports usage in the evening if it can be read; a limit on sessions at once (question below) |
| The pace of parallel work is less than hoped | expected: about twice today's pace, not five times; the main line cannot be split much |

## What has to be built first

1. Each test run on its own port and results folder, so runs can overlap on
   the Mac (in the plan since 18 Nov, not built). Opus.
2. The cloud suite split into more parts, to bring a whole run well under
   an hour. Opus.
3. The main checkout put on `dev`; the copies the sessions work in set up
   outside it. Lead.
4. A template for a brief, and one for the evening report. Lead.
5. The documents rewritten (next section). Lead; Federico reads the changes
   to `CLAUDE.md` before they are merged.

## What changes in which document

| Document | Now | Becomes |
| --- | --- | --- |
| `CLAUDE.md`, How we work | Federico merges; Claude merges only when no snapshot changes | "Merging into `dev`" above |
| | stop and ask | queue the question for the evening; never interrupt |
| | a "yes" about behaviour is not a go-ahead | the morning list is the go-ahead |
| | exploratory branches only when he asks | prototypes, on topics he chooses |
| | design notes drafted in the claude.ai Project | drafted in the repository |
| | every pull request ends with "Try this" | a pull request says in a line or two what to try; the evening report has the one list |
| `CLAUDE.md`, Releases | checked at the start of every session; no new step before the answer | the lead checks; only the main line waits |
| `CLAUDE.md`, Which model does what | Fable builds the engine, the document model, sessions, the parser; Opus subagents never run tests | "The team" above; builders start their own cloud runs |
| | a second look for engine work or large changes | also for everything a performer sees or hears |
| `CLAUDE.md`, Two Macs, Federico's Mac, Tests | all work in the one checkout; ask before a full run; never two runs at once | "The dev Mac" above; two runs at once only when each has its own port |
| `docs/README.md` | how notes get here from claude.ai | notes are drafted here |
| `docs/terms-of-reference.md` | Federico reviews each pull request (a step, and part of "done"); two-week cycles of one to three items, two in progress at most; a session handoff; working sessions in the claude.ai Project | the working day above; "done" means tried by him in the evening list or in rehearsal; the decision rights table stays |
| `docs/implementation-plan.md` | one step after another; "Fable" against 5b and sessions; a Mac run before merging window changes; "Federico tries each window before it is merged" | the three lines of work; models by the team's rule; the Mac's time slot; he tries the windows in the evening list |
| `docs/decisions.md` | the 18 Nov lines on merging and models | new lines for 9 Dec, the old ones marked as replaced |
| `docs/status.md` | workflow points "still to discuss" | settled, with a pointer here |
| `Tests/README.md` | a changed snapshot is approved by his merge; don't run two at once | a changed snapshot is named in the evening report; a port per run |

## Decisions (Federico, 9 Dec 2026)

1. The team merges everything into `dev`, after the tests and an independent
   review of every change a performer sees. `master` stays his.
2. A decision that is his, met in the middle of the day, is queued for the
   evening; he is not interrupted.
3. The morning list is the go-ahead.
4. Prototypes are a regular part of the week, on topics he chooses.
5. A main line, side lines and prototypes.
6. Only the main line waits for the release answer.
7. Opus builds; Fable leads, designs, reviews, and builds the hardest engine
   pieces.
8. The main checkout is his, on `dev`; Mac tests in a time he names.
9. Design notes are drafted in the repository.

Also agreed: the out-of-date parts of the documents are rewritten to match
(the table above).

Also decided on 9 Dec, on the questions the proposal left open:

10. **A two-week trial,** then a short review (pace, cost, what went wrong,
    what he missed) and this note is changed.
11. **At most three sessions building at once** (one main line, one side
    line, one prototype), plus the lead and short reviewer sessions; raised
    once a week's usage has been seen.
12. **The first side line is library files,** one file per unit, starting
    with its design note (from `design/draft-library-files.md`). **The
    first prototype is points.** *(Changed 10 Dec: he chose GUI clients
    over OSC first, then planes on 11 Dec; points come after planes.)*
13. **The dev Mac's time is overnight:** Mac-only tests run after the
    evening report, with the Mac kept awake; their results are in the
    morning list. The morning says so only when it differs. *(Changed
    10 Dec: the morning asks which Mac he is on, when it is free, and
    whether tests may run overnight; Mac tests run only in the time he
    names, and never while he is using the Mac.)*
14. **The evening report is also kept as a file,** `docs/daily/<date>.md`,
    written knowing that the repository is public.
15. **Days he is away:** the team carries on from the last approved list
    and the plan, builds nothing that needs a new decision, and the
    evening lists add up until he is back. He says the evening before
    whether the next day is a working day (16 Dec).
16. **Reverting:** when he tries something and does not want it, he says
    so and the lead takes it out of `dev` the next morning, with a line in
    `docs/decisions.md`; the idea goes back to ideation.

## Changes after 14 Dec 2026

On 10 Dec and again on 14 Dec the day's list was finished by noon, and on
14 Dec the lead wrote to him during the day as each result came in.
Federico, 14 Dec: "I make all of the decisions for the day in the morning,
then you get on with work for 7-8 hours, then you write an evening report
and I test things, then some work can also happen overnight." Why it
happened: the list was sized by what was waiting, not in hours; the main
line stopped at each decision that was his; and the lead took "the list is
done" for "the day is done". The changes are marked "(14 Dec)" above:

17. **The morning list is a queue longer than the day,** sized in hours
    with the measured figure, and holds every question the day needs.
18. **No messages between the briefing and the evening report.**
19. **Pieces that need his yes are held as drafts and built upon;** the
    day never stops early.
20. **The evening report is at a fixed time,** about 18:00, and gives the
    usage figures.
21. **Fable is kept for what needs it:** the morning conversation, design,
    reviews with narrow briefs, the hardest engine pieces. The lead's chat
    is on Opus in the day; a fresh lead chat each morning.

## Changes after 16 Dec 2026

On 15 Dec nothing was built: the lead's chat works only when it receives a
message, and none came. Federico, 16 Dec, chose to decide the evening
before:

22. **A day without a briefing is decided the evening before.** The
    evening report asks whether the next day is a working day. If he says
    "carry on tomorrow", the lead sets a wake-up for 09:00; the team works
    through the approved queue, builds nothing that needs a new decision,
    and the report comes at 18:00. Without that line, nothing runs that
    day.
