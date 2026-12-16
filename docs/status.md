# Where the work stands

16 Dec 2026 (`master` is at `v0.7.0`, tagged 16 Dec: 5b pieces 1–3, library files 1–5, one Mac pieces 1–3). This page is the
short version of where things are.

## How we work

Since 9 Dec 2026 (a two-week trial from 10 Dec, review on 24 Dec): a team
of Claude sessions with two contacts a day with Federico; the team merges
into `dev`, Federico releases to `master`. See
[working-as-a-team.md](working-as-a-team.md) and `CLAUDE.md`. Design notes
are drafted in the repository ([README.md](README.md)).

## Document Model: steps

See [implementation-plan.md](implementation-plan.md) for what each step
contains.

| Step | What | State |
| --- | --- | --- |
| Before 1 | test harness (#64 and earlier), central code path `.radcode` | done |
| 1 | the document (`RadDoc`, safe reader `RadLiteral`), effects as units, `fxsave` / `fxload` / `fxmorph`, bypass, library presets | done, #67–#74 |
| 2 | blocks as units, `blksave` / `blkload` / `blkmorph`, block position, recordings kept with `keep` | done, #75–#84 |
| 3 | strip values in the document, `cssave` / `csload` / `csmorph` / `csmorphtime` | done, #85–#87 |
| 4 | track presets `tsave` / `tload` / `tmorph` / `tmorphtime`; presets load the libraries they need; the output to the master and `tload default` | done, #89–#92, #101, #102 |
| Time | `fade N` reaches everything, own fade times (first PR); loading a preset is a crossfade: `fxload` / `blkload` / `csload` / `tload` take a time and `xfade`, `glide` or `none`, and the `morph` words and own morph times are removed (second PR, [design/time-fade-crossfade-glide.md](design/time-fade-crossfade-glide.md)); the mixer's moves are ramps: volume, trim, sends and pan move as steady moves with a typed time per control (`vollag`, `trimlag`, `sndlag`, `panlag`, all at once with `mixlag`) and a native time for the window, MIDI, HID and OSC (`ctllag`) ([design/mixer-ramps.md](design/mixer-ramps.md)); an effect's and a block's parameters can travel: each has its own time, off until asked (`fxlag`, `blklag`, a value with a time, `on`), with `lag N` for the whole session and `tlag` for one strip, sessions keep `fxlag N` and `blklag N`, a spec with a function travels when it has 30 steps or more, and `glide` in loads uses these ramps ([design/lags-blocks-effects.md](design/lags-blocks-effects.md)) | fades built 19–20 Nov (#112–#118); mixer ramps built 21 Nov (#121–#125); lags on blocks and effects built 22–23 Nov, merged 27 Nov (#130–#134) |
| Fixes after v0.5.0 | a new send can no longer stay silent, `snd` typed again only moves the level (#137); library files written one unit per line, so a library can hold more specs (#138); `afterImprovLag` and `afterImprovLag2` in the RAVE library (RadiclesLibs #3) | done; released as `v0.5.1` (8 Dec, #139, with whole-number steps #141 and 5a part 1 #142) |
| Review | read-only review of code, plans and workflow (18 Nov); the order below follows it | done |
| Fixes | the bugs the review confirmed (names with a dash, ranges with a modulator, send levels, block numbers, track and bus removal), and removing spelled `rm` | done, #105–#110; **release 1** is `v0.2.0` (19 Nov, #111) |
| Tests | automatic runs on GitHub for every PR, in four parallel parts (about 45 minutes); a server that exits during a test is reported as that | done, #104, #116; `doctor` not built |
| 5a | one structural command at a time; timeouts; errors reach the performer ([design/step5a-one-at-a-time.md](design/step5a-one-at-a-time.md)) | done: #142, #144, #146, #149, #151, #152 (what is said is not generated code); released as `v0.6.0` (9 Dec, #153) |
| 5b | structure by name (one record per strip), as far as sessions need ([design/step5b-structure-by-name.md](design/step5b-structure-by-name.md)) | done: pieces 1–3 (#165, #166, #170, released in `v0.7.0`), 4 (#185), 5–7 (#188, #191, #192) |
| 6 | sessions, with autosave and rebuild after a crash ([design/step6-sessions.md](design/step6-sessions.md), decided 11 Dec) | pieces 1–3 done (#193, #194, #195); piece 4 (`save` writes the session folder) a draft, #199; piece 5 (`load`) being built |
| 8, 7, 5c, 5d | points (after sessions); scenes, session morph, undo; the windows as observers; the protocol, network and browser UI | later; order decided when sessions are done. Points are prototyped meanwhile (9 Dec) |
| Side line | library files, one file per unit ([design/library-files.md](design/library-files.md)) | pieces 1–5 done (#167, #169, #173, #174, #176), released in `v0.7.0`; piece 6 (Main converted, #183) done; piece 7 (RadiclesLibs) next, not merged before the gig |
| Side line | one Mac, two versions ([design/one-mac-two-versions.md](design/one-mac-two-versions.md)) | pieces 1–3 done (#168, #171, #175: the startup line), released in `v0.7.0`; 4 (`missing`, #186) and 7 (the release and "I rehearsed" scripts, #198) done; 6 and 8 need him |

Releases: `v0.2.0` (19 Nov, #111: steps 1 to 4, `rm`, the removal fixes), `v0.3.0` (20 Nov, #119: the fades, loads as crossfades), `v0.4.0` (21 Nov, #127: the mixer ramps), `v0.5.0` (27 Nov, #136: the lags on blocks and effects). `v0.5.1` (8 Dec, #139: the send fix, larger libraries, whole-number steps, time limits and errors that are said). `v0.6.0` (9 Dec, #153: step 5a, `tlag t 4` for every track, the library-file warning). `v0.7.0` (12 Dec: 5b pieces 1–3, library files 1–5, one Mac pieces 1–3 and the startup line). `master` is at `v0.7.0` once merged.


## Decided along the way that later steps must keep

- Window position jumps after a preset load (#88, closed): not patched;
  handled when the windows are rebuilt (5c).
- The Ndefs own the values; the document tracks structure and what a session
  needs; nothing is routed through it (18 Nov).
- Several blocks feeding one track (`blkget 1 1`): deferred.
- Channel modes and panners (#44): `channels` and `space` stay read-only in
  the document until #44 is designed.
- Paths in presets and sessions are always relative to the Radicles folders.

## Open

- Workflow: settled on 9 Dec ([working-as-a-team.md](working-as-a-team.md)); parallel test runs on the Mac need a port per run (not built).
- Lags on blocks and effects: `tlag t 4` means every track (#148, done);
  whole-number parameters travel as the slider would move them (#141,
  done).
  Still open: a shifted range (`adjVol`) arriving at 1.99 and stepping to
  2.0 (left unless it is heard); `afterImprovLag` and `afterImprovLag2`
  (names kept for now) not yet heard (the dev Mac lacks the model `after0`);
  `pch3` presets saved before #134 with an input other than 0 read one
  input lower.
- Inputs, new tracks and the mixer window's send menu put the function into
  the Ndef first and the values after, the order that let a send stay silent
  (#137). No fault seen there; to change in the future, not urgent (8 Dec).
- How library files are managed: eventually one file per unit instead of
  four (8 Dec); a design note is needed (draft
  `design/draft-library-files.md`), not urgent. A library file that does
  not load is said (#147, done).
- The native time's default (`ctllag`, 50 ms): to be judged by ear in
  rehearsal; 20 ms is the other candidate.
- 5a, questions left for Federico: should `drop` typed again end the
  command at work; which of the commands not yet in turns matter now (the
  RAVE set-up commands, the record-buffer commands, the mixer window's
  buttons: listed in the 5a note). `blk stop` during a long `blkload`
  crossfade: to hear and decide.
- Then 5b and sessions.
- The review report (`docs/reviews/2026-11-review.md`) is not committed
  until Federico has read it.
- Whether the `Plane` classes stay as stubs until the points design note.
- `Radicles.version` answers the startup line, asked from git once per
  start (11 Dec); `Radicles.quark` says 0.7.0, changed with each release.
- Issues #42 (points and planes), #43 (installation guide link), #44
  (channel modes), #45 (sharing and replaying code logs).

## Test suite

About 650 tests in 42 cases. Every PR runs the full suite on GitHub: about
600 run there (the last run, on #125: 587 pass, 15 known) and 45 that need
windows are skipped; those run on the dev Mac. The last full Mac run was on
18 Nov (#101, about 2 h 20); since then the Mac runs the cases a change
touches; since 8 Dec the cloud runs the tests and the Mac only writes new
or changed snapshots. Two tests fail when the Mac's audio device is at 44.1 kHz instead
of 48.
