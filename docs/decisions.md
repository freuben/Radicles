# Decisions

One line per decision, newest first: the date, what was decided, and where
it is written up. Design notes and PRs hold the reasoning; this page is the
index, so a decision can be found without reading a conversation.

| Date | Decision | Where |
| --- | --- | --- |
| 16 Dec 2026 | Days without a briefing: he decides the evening before. "Carry on tomorrow" means the lead sets a wake-up for 09:00 and the team works from the approved queue, building nothing that needs a new decision, with the report at 18:00; otherwise nothing runs that day. | `working-as-a-team.md`, "Changes after 16 Dec 2026" |
| 16 Dec 2026 | 5b pieces 5 and 7 accepted (a typed `snd` sounds at its level; send controls named by sender, `volTrack2`); the six drafts (#188, #191–#195) are merged into `dev` in order after a re-review of #195's fixes. | evening report 14 Dec |
| 16 Dec 2026 | Live recordings (`sr`, `lr`, `@`) are kept as decided on 11 Dec: written to disk when they end (step 6 piece 7a, moved up to follow piece 5), not by an option on `save`. Until 7a, an `@` buffer comes back empty after a server restart; with it, its sound comes back from the file. | `design/step6-sessions.md` |
| 16 Dec 2026 | Step 6 piece 5 is built by Fable, as its note says. `modspec` is fixed after the gig. The RadiclesLibs conversion is built but not merged before the gig (that repository has only `master`, which the performance Mac pulls). | morning list 16 Dec |
| 16 Dec 2026 | The gig on 19 Dec is played on v0.7.0 if his rehearsal today goes well; v0.6.0 stays the fallback; nothing reaches `master` or RadiclesLibs' `master` before the 20th. | PR #184 |
| 14 Dec 2026 | The working day, after two days that ended at noon: the morning list is a queue longer than the day, sized in hours, with every question the day needs; no messages between the briefing and the evening report; pieces that need his yes are held as drafts and built upon; the evening report is at about 18:00 with the usage figures; the lead's chat is on Fable in the morning and Opus in the day. | `working-as-a-team.md`, "Changes after 14 Dec 2026" |
| 14 Dec 2026 | `missing` says `missing: no presets found in RadiclesFiles/Settings/Presets. Nothing was checked.` when no preset is found, and ends the line `Only the libraries' presets were checked.` when only libraries have presets; the "Class not found" warning for a mistyped type is put back; `sinekey`'s third note (never glides) is fixed after the gig. | PR #186, #187; evening report 14 Dec |
| 14 Dec 2026 | The release pull request comes from a branch fixed at the release commit (`release/v0.7.0`), so `dev` keeps moving while it waits. | PR #184 |
| 12 Dec 2026 | Main converted to unit files (library files, piece 6): the RAVE block entries in Main with no definition (134 in `SpecFiles/Block.scd` and `DescriptionFiles/Block.scd`, `ravein` … `dravenoise2`) are old and deprecated and are dropped (git keeps them; RAVE units live in the RAVE library); `pch3`, `harm` and `harm2` get descriptions ("pitch shifter following the pitch of a sound input, scaled by its amplitude", "harmoniser: four pitch shifters, each with its own settings", "harmoniser: four pitch shifters sharing one window, dispersion and lag"). | `design/library-files.md`, piece 6 PR |
| 12 Dec 2026 | The stable version also warns `// !! the stable folder has edits` when its folder is at a release tag but tracked code is edited; not at a tag and edited, only the tag warning is said. | `design/one-mac-two-versions.md` |
| 11 Dec 2026 | Step 6, sessions: a session is a folder under `Settings/Sessions`; `load name` brings everything back; loading over a session asks nothing and saves the old one only with a second name (`load gig2 gig1`), keeping a hidden copy; autosave on by default; after a server crash it rebuilds by itself once, and `recover` is typed for the rest; live recordings are written to disk and deleted when freed; own Ndefs kept as code. A language-crash takeover is a prototype after piece 9. | `design/step6-sessions.md`, #164 |
| 11 Dec 2026 | Release v0.7.0 on 12 Dec from that day's `dev` (5b pieces 1–3, library files 1–5, one-Mac 1–3 and the startup line); rehearse on it 13–15 Dec with v0.6.0 as the fallback; freeze from 16 Dec for the gig on 19 Dec; two Macs until after the gig. | evening report 11 Dec |
| 11 Dec 2026 | While Fable is unavailable (until 14 Dec), work that needs Fable (5b pieces 4–7 and every review) waits; nothing merges on another model's review. | evening report 11 Dec |
| 11 Dec 2026 | `refresh` and `update` do nothing in the stable version except say so. | `design/one-mac-two-versions.md` |
| 11 Dec 2026 | The startup line as the note words it; the call window's title says `Radicles v0.x.y` or `Radicles dev`. The travel check is called `missing`. | `design/one-mac-two-versions.md`, #175 |
| 11 Dec 2026 | The converter is `SynthDefFile.convert("<Library>")` (a library must be named); old library files keep loading; converting deletes nothing. | `design/library-files.md`, #176 |
| 11 Dec 2026 | 5b: `modsndset` says "No modulator on this send" or "No send in this slot"; loads tell the mixer window; the master's record arm is kept in the document; a repeated command posts again; `setSpace` does nothing. | `design/step5b-structure-by-name.md` |
| 11 Dec 2026 | `sinekey` and `sinekey2`: each slider gets its own range (`lag` `[0, 0.1]`, `inv3` from its definition), when Main is converted. | `design/library-files.md` |
| 11 Dec 2026 | Documents-only pull requests skip the test suite. | `working-as-a-team.md` |
| 11 Dec 2026 | The GUI clients prototype has answered its question; the GUI waits for step 8, after sessions, and starts from its note (feed first). Next prototype: planes (DPlane from a MIDI file, APlane pitch and amplitude, GPlane random), heard through blocks following them. | `explore/gui-clients`, `explore/planes` |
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
