# Decisions

One line per decision, newest first: the date, what was decided, and where
it is written up. Design notes and PRs hold the reasoning; this page is the
index, so a decision can be found without reading a conversation.

| Date | Decision | Where |
| --- | --- | --- |
| 10 Dec 2026 | Library files: one file per unit at `Files/<Type>/<name>.scd` holding `(desc:, def:, specs:)`; a write adds a unit file beside the old library files and deletes nothing until a release carries the reader. | `design/library-files.md`, #160 and piece 3 |
| 10 Dec 2026 | One Mac, two versions: the stable version lives in `RadiclesStable`; each Radicles finds its libraries and files beside itself; tests never run from the stable folder. | `design/one-mac-two-versions.md`, #161, #168, #171 |
| 10 Dec 2026 | Step 5b: strips by name; send controls named by their sender (`volTrack2`) as the last piece; send slots as today. | `design/step5b-structure-by-name.md`, #159 |
| 9 Dec 2026 | Working as a team, for a two-week trial from 10 Dec (review 24 Dec): two contacts a day (the morning list is the go-ahead; one evening report with one "Try this", also in `docs/daily/`); no interruptions in between; the team merges into `dev` after the whole suite and an independent review; `master` stays Federico's. Replaces the 18 Nov lines on merging and models. | `working-as-a-team.md`; `CLAUDE.md` |
| 9 Dec 2026 | Three lines of work: the main line (5b, then sessions), side lines in other files (first: library files, one file per unit), prototypes never merged (first: points). At most three sessions build at once. Only the main line waits for the release answer. | same |
| 9 Dec 2026 | Opus builds by default; Fable leads, designs, reviews and builds the hardest engine pieces; a smaller model for chores. | same |
| 9 Dec 2026 | The dev Mac's main checkout is Federico's, always on `dev`; sessions work in their own copies; Mac-only tests run overnight. | same |
| 9 Dec 2026 | Design notes are drafted in the repository; merging the note is the decision. | same; `docs/README.md` |
| 9 Dec 2026 | What is said to the performer (warnings, failures, notes) is not generated code: one line in SuperCollider's post window, nothing kept. | `design/step5a-one-at-a-time.md`, #152 |
| 9 Dec 2026 | `(a & b)` starts its parts together, as it always has; the line takes one turn as a whole. | `design/step5a-one-at-a-time.md`, PR 3 |
| 8 Dec 2026 | 5a: the command that drops what waits is `drop`; one time limit of 10 seconds is enough (RAVE models included). | same |
| 8 Dec 2026 | `tlag t 4` means every track, as `vollag t 4` does. | #148 |
| 8 Dec 2026 | Whole-number parameters travel as the slider would move them, with the spec's rounding or function applied. | same |
| 8 Dec 2026 | A warning when a library file fails to load. Library files: eventually one file per unit (design note needed, not urgent). | same; `design/draft-library-files.md` |
| 8 Dec 2026 | `afterImprovLag` and `afterImprovLag2` keep their names for now. | RadiclesLibs #3 |
| 8 Dec 2026 | Tests run in the cloud; the dev Mac only writes new or changed snapshots; Mac runs are collected and asked for once. | `status.md`, Test suite |
| 18 Nov 2026 | The Ndefs own the values; the document tracks structure and what a session needs. The "ownership switch" is dropped. | `implementation-plan.md`, "Order of work after the 18 Nov review" |
| 18 Nov 2026 | Sessions before the GUI rebuild; the GUI later, as a client (another computer, perhaps a browser). Points after sessions. | same |
| 18 Nov 2026 | A command during a load or a morph: structural commands wait their turn; a value command wins for its own parameter; a new load or morph on the same strip stops the old one. | same; built in 5a |
| 18 Nov 2026 | After a server crash the session should be rebuilt (autosave and recovery move into the sessions step). | same |
| 18 Nov 2026 | `dev` is released to `master` after every step; Claude raises it. | `CLAUDE.md`, "Releases" |
| 18 Nov 2026 | (Replaced 9 Dec.) Every piece of work names its model: Fable for design, the engine, sessions, the parser and reviews; Opus for work that is easy to check. The session stays on Fable; Claude hands Opus work to Opus subagents itself. | `CLAUDE.md`, "Which model does what" |
| 18 Nov 2026 | (Replaced 9 Dec.) Claude may merge into `dev` itself when no snapshot changes and the tests pass. | `CLAUDE.md`, "How we work" |
| 18 Nov 2026 | Tests run automatically on GitHub (Actions). | plan, row D |
| 18 Nov 2026 | Performances and test runs are at 48 kHz. | `CLAUDE.md`, "Tests" |
| 18 Nov 2026 | `tload default`: no source, output to the master; `nosrc` keeps the source. | `design/step4-track-presets.md`, #102 |
| 17 Nov 2026 | A track preset keeps the output to the master as it was saved. | `design/step4-track-presets.md`, #101 |

Earlier decisions are in the design notes of each step (`design/`), under
"Decisions" or "Questions for Federico".
