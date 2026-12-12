# One Mac, two versions

**Decided in part, 10 Dec 2026:** the decisions of 9 Dec are recorded;
questions 1 and 2 are answered (at the end) and pieces 1 to 4 may be built;
questions 3 to 13 are still open and are needed before piece 6. Model: Fable.

## The problem

Until now there were two Macs with two jobs: a dev Mac where everything is
built and tested, and a performance Mac that only gets `master`. Federico
travels and often takes one Mac, so the Mac he has with him must do both
jobs: perform with a version that is known to work, and try the day's work.
And his own files (presets, settings) were never carried from one Mac to
the other: RadiclesFiles is a plain folder on each.

## Decisions (Federico, 9 Dec 2026)

1. **No more dev Mac and performance Mac.** Every Mac holds two versions of
   Radicles: a **stable** one at the current release tag (what he performs
   with) and the **`dev`** checkout (and other branches) for trying the
   day's work. The same pair for RadiclesLibs.
2. **Switching:** SuperCollider compiles the folder its language
   configuration names. Two configurations, "stable" and "dev": pick one,
   recompile.
3. **Nothing touches the stable folder except a release,** and not in the
   days before a gig. Sessions and tests never use it.
4. **RadiclesFiles becomes a private GitHub repository.** Its Settings
   folder is tracked; SoundFiles and Models are too big and are ignored.
5. **Presets saved on stage** land in the stable folder's files as
   uncommitted changes. When he says "I rehearsed", Claude commits them, so
   they reach `dev` and the other Mac.
6. **A check before travelling** lists the sound files and models his
   presets need that this Mac does not have.
7. **Radicles posts its version and folder at startup,** so he always sees
   which one is running.
8. **The morning briefing asks** which Mac he is on, when it is free for
   tests, and whether Mac tests may run tonight. Overnight Mac runs happen
   only with his yes, with a reminder to his phone to leave the Mac on and
   awake. (This replaces decision 13 of "Working as a team", where
   overnight runs were the rule.)

The rest of this note works out the details. Everything below is a
proposal until he answers the questions at the end.

## What the code does today

- **The Radicles folder** is found from where the class was compiled
  (`Radicles.mainPath`), so a checkout anywhere uses its own `Files/`.
  This already works for a second folder.
- **The libraries folder** (`Radicles.libPath`) is asked from the Quarks
  system by name and is always `downloaded-quarks/RadiclesLibs`, whichever
  Radicles folder was compiled. A second Radicles would read, and write
  presets into, the same libraries.
- **The performer's files** (`Radicles.filesPath`) are always
  `Extensions/RadiclesFiles`. A second Radicles would share them.
- So the release that is stable today (v0.6.0) cannot be given its own
  libraries or files. **The stable folder is only separate from the first
  release that carries the change in "How each version finds its folders".**
- The code log reads its version from `downloaded-quarks/Radicles`
  whichever folder is running: under the stable version it would record
  the wrong one.
- `Radicles.version` says 0.0.4 and so does the Quark file; the releases
  are tagged v0.6.0.

What writes into RadiclesFiles (all of it would land in the stable copy
when the stable version runs):

| Folder | Written by |
| --- | --- |
| `Settings/Presets/units/…` | `fxsave`, `blksave`, chain and track presets (one file each) |
| `Settings/Presets/*.scd` | the older presets, one file per kind (ten files) |
| `Settings/CallWindow/` | the call window's settings and its history (added to as commands are typed) |
| `Settings/GlobalHistory/` | history |
| `Settings/Sessions/` | sessions (empty until the sessions step) |
| `SoundFiles/Record/` | recordings |
| `SoundFiles/Play/recordings/` | the sound file kept with a block preset that holds a recording |
| `Logs/` | the code log (research log) |

And outside RadiclesFiles: `fxsave <def> <name> <lib>` copies a preset into
that library in RadiclesLibs. The tests write too: their own folders in
`SoundFiles/Play`, a history file, a log, and a temporary library in
RadiclesLibs.

## The folders on a Mac

The dev folders stay exactly where they are. The stable version gets one
new folder that holds everything of its own:

```
~/Library/Application Support/SuperCollider/
  sclang_conf.yaml              the stable configuration (the default)
  sclang_conf_dev.yaml          the dev configuration
  downloaded-quarks/
    Radicles/                   dev: the main checkout, on `dev` (as today)
    RadiclesLibs/               dev: on its `dev` branch
    wslib/  XML/                shared
  Extensions/
    RadiclesFiles/              dev's files: a clone, on its `dev` branch
    sc3-plugins/ nnmodel/ …     shared
  RadiclesStable/
    Radicles/                   at the release tag (v0.x.y)
    RadiclesLibs/               at the same tag
    RadiclesFiles/              stable's files: a clone, on `master`
```

- Only one folder in `downloaded-quarks` can be called `Radicles`, and it
  stays the dev checkout: the sessions' copies, the tests, Claude Code's
  project and its memory are all tied to that path. The stable folder does
  not need to be a Quark: SuperCollider compiles any folder a
  configuration names.
- **The stable folders are their own clones,** not worktrees of the dev
  checkout. A worktree shares its history with the checkout it came from,
  so work in the dev checkout (or deleting it) could reach the stable one.
- The sessions' own copies stay outside both, as now.

**The two configurations** are two small files. Each lists `XML`, `wslib`
and one Radicles folder; neither lists the other's. (RadiclesLibs holds no
classes, so listing it changes nothing.)

```
# sclang_conf.yaml (stable)          # sclang_conf_dev.yaml
includePaths:                        includePaths:
  - …/downloaded-quarks/XML            - …/downloaded-quarks/XML
  - …/downloaded-quarks/wslib          - …/downloaded-quarks/wslib
  - …/RadiclesStable/Radicles          - …/downloaded-quarks/Radicles
```

- **Switching in the IDE:** Preferences > Interpreter > "Active config
  file", choose one, then Language > Reboot Interpreter. (To be checked on
  the Mac in the first piece of work: a recompile alone may not read the
  other file.) The IDE remembers the choice, so it stays on stable until
  he changes it.
- **Which one is the default** (`sclang_conf.yaml`, what SuperCollider uses
  when nothing is chosen) is question 3. Proposed: stable, because starting
  the wrong version by accident costs more on stage than in a test run.
- **Tests never use the default.** The test script writes its own
  configuration for the folder it is in and passes it to sclang, and stops
  with a message if that folder is under `RadiclesStable`. (This also
  removes today's step of copying and editing the configuration by hand
  for each copy.)
- **Shared by both versions:** SuperCollider itself, sc3-plugins, the
  neural-model plugin, VSTPlugin, wslib, XML, and everything else in
  `Extensions`. Updating any of these changes the stable version too, so
  it follows the same rule: not in the days before a gig.

## How each version finds its folders

Proposed: **each version looks next to itself first.**

- If the folder that holds the compiled Radicles also holds `RadiclesLibs`,
  that is `libPath`; if it also holds `RadiclesFiles`, that is `filesPath`.
- Otherwise, as today: `downloaded-quarks/RadiclesLibs` and
  `Extensions/RadiclesFiles`.

So the stable version, in `RadiclesStable/`, finds the two folders beside
it and nothing else. The dev checkout finds RadiclesLibs beside it (where
it is today) and its files in `Extensions`. A session's copy, somewhere
else, finds nothing beside it and falls back to the dev folders, never to
the stable ones. No setting to keep in step, nothing to type.

The alternative is a line in a settings file for each version. It is more
flexible and one more thing that can be wrong on stage; not proposed.

**Sound files and models: one copy on each Mac.** They are 31 GB on this
Mac (26 GB of models, 5 GB of sound files) and it has about 60 GB free: two
copies are not possible, and not needed. A sound file or a model is read
the same way by every version. Proposed: the real `SoundFiles` and `Models`
folders stay where they are (in `Extensions/RadiclesFiles`), and the stable
RadiclesFiles holds links to them. No code changes for this, and no 31 GB
to move. What this means: recordings made on stage land in the one
`Record` folder, and the tests' own folders (`radtest_…`, made and removed
by each run) are made in the one `Play` folder. Nothing else of dev's
writes there.

## RadiclesFiles as a repository

A new **private** repository, `RadiclesFiles`, on his GitHub account. Two
branches, as in Radicles:

- **`master`:** the stable version's files. Only two things change it:
  presets he saved while running the stable version ("I rehearsed"), and a
  release.
- **`dev`:** the dev version's files. It gets everything from `master`,
  plus whatever he saves while trying `dev`.

Each Mac has **two clones, one per version**, each on its own branch
(the layout above). They must not be one folder: a newer Radicles may write
a preset or a session in a form the stable one cannot read, and the stable
version must never meet such a file on stage. Files only go from `dev` to
`master` at a release, together with the code that reads them.

**What is tracked:** everything in `Settings`. On this Mac that is about
30 small text files, 220 KB in all:

| In `Settings` | What it is | On this Mac |
| --- | --- | --- |
| `Presets/units/filter/<def>/` | effect presets, one file each | 8 files, 5 effects |
| `Presets/units/chain/` | effect-chain presets | 4 files |
| `Presets/units/track/` | track presets | 8 files |
| `Presets/units/block/<def>/` | block presets | none yet |
| `Presets/*.scd` | the older presets, one file per kind | 10 files |
| `CallWindow/Settings/` | the call window's settings | 1 file |
| `CallWindow/History/`, `GlobalHistory/` | histories | 2 files (question 5) |
| `Sessions/` | sessions | empty |

**What is not:** `SoundFiles` (5 GB: `Play` 2.8 GB in a dozen folders,
`Record` 2.2 GB, `IR` 41 MB), `Models` (26 GB: about 150 model files in
three folders, most over 100 MB, which GitHub refuses anyway) and `Logs`
(research logs stay on the computer they were made on).

The `.gitignore`:

```
# too big for git: carried by hand, checked with the travel check
/SoundFiles
/Models
# research logs stay on this computer
/Logs/
# histories differ on every Mac (question 5)
/Settings/CallWindow/History/
/Settings/GlobalHistory/
# what the tests make
radtest*
.DS_Store
```

(`/SoundFiles` and `/Models` have no closing slash on purpose: in the
stable clone they are links, and git only ignores a link when the pattern
is written this way.)

- The repository is private, so files there may carry his own names. The
  Radicles repository is public: nothing from RadiclesFiles is quoted in
  its notes, reports or tests.
- The tests in the cloud keep using their stand-in RadiclesFiles and never
  get access to the private repository.
- A new clone has no `SoundFiles`, `Models`, `Logs` or (while it is empty)
  `Sessions` folder. Setting up a Mac makes them; Radicles should also
  start without them and say what is missing.

## A release

As now, a release is a `dev` → `master` pull request that Federico merges,
and a tag. With this note the tag goes on three repositories: Radicles,
RadiclesLibs, and RadiclesFiles (where `dev` is merged into `master` at the
same moment, so the files a new version writes arrive with the code that
reads them).

Then, on each Mac, when he says so and Radicles is not running:

1. "I rehearsed" first, if the stable files have uncommitted changes
   (nothing of his is ever overwritten by a release).
2. In `RadiclesStable/Radicles` and `RadiclesStable/RadiclesLibs`: fetch,
   and check out the tag. The folder is never on a branch; it only moves
   from tag to tag.
3. In `RadiclesStable/RadiclesFiles`: pull `master`.
4. He restarts the interpreter and reads the startup line.

One script does 1 to 3 and stops at the first thing that is not as
expected (uncommitted code in a stable folder, a tag that is missing in
one of the three). **Going back** is the same script with the previous
tag: because the files carry the tag too, the stable version can be put
back together with the files it could read.

## "I rehearsed"

When he says it, the lead (or a script it runs) does this, and reports it
in a few lines:

1. **In `RadiclesStable/RadiclesFiles`:** lists what changed in `Settings`
   (new, changed and deleted files), commits it on `master` as
   "Rehearsal, <date>, <Mac>", and pushes. Committing changes no file in
   the folder.
2. **In the dev files (`Extensions/RadiclesFiles`):** fetches, merges
   `master` into `dev`, pushes. The presets from the stage are now in the
   dev version.
3. **In `RadiclesStable/RadiclesLibs`:** if he saved a preset into a
   library on stage (`fxsave <def> <name> <lib>`), the folder has changes
   too. They are committed on a branch made from the tag and put into
   RadiclesLibs `dev` by pull request. (RadiclesLibs is public, as library
   presets already are.)
4. **Sound that git does not carry:** a block preset that keeps a recording
   also wrote a sound file (`SoundFiles/Play/recordings`). The report names
   these, since the other Mac needs them copied (question 6).
5. **On the other Mac,** next time he is on it: its stable files pull
   `master` and its dev files pull `dev`. Pulling `master` between releases
   is safe when both Macs are at the same tag, since those presets were
   written by that same version; it is the one thing besides a release
   that changes a stable folder, and it happens only when he says so.

If the same preset was changed on both sides, the merge stops and the lead
shows him both; nothing is lost, since both are commits.

Presets he saves while trying the dev version are uncommitted changes in
the dev files. The lead commits them on `dev` with the evening's update of
the main checkout, and names them in the report.

## The travel check

Proposed command: **`missing`** (the name is his: question 7).

- **What it reads:** every preset the running version can load: his own
  (`Settings/Presets/units`, and sessions once they exist) and the
  libraries' presets. From each it takes the sound it names: the sound
  file of a block (`play`, `cue`, with its `Play` folder), a recording
  kept with a preset, an impulse response (`ir`), and a model.
- **What it checks:** that each of those files is on this Mac, in
  `SoundFiles/Play/<folder>`, `SoundFiles/IR` or `Models/<kind>`.
- **What it prints** (said, not generated code, like the "waits for"
  line):

```
missing: 3 files that presets need are not on this Mac
  SoundFiles/Play/<folder>/<file>.wav    block preset <def> <name>
  SoundFiles/IR/<name>.wav               track preset <name>, chain preset <name>
  Models/RAVE/<model>.ts                 block preset <def> <name>
```

  or `missing: nothing. Every file the presets need is on this Mac.`
- It can also be run without the call window (`Radicles.missing`), so the
  lead can run it for the Mac he is taking and put the result in the
  morning list.
- It changes nothing and copies nothing. Copying 31 GB between Macs stays
  a job done by hand (a disk, or over the network).

Two things found while reading the code, to settle when it is built:

- **Models are loaded by number** (`rave 1 3` is the third file in the
  folder's listing), and a `Play` folder appears to be kept in a preset by
  its number too (`folder: 0`). On a Mac that lacks one model or one
  folder, the numbers after it mean something else. The check has to
  compare by name, and where a preset keeps only a number it should say
  that the two Macs' folders differ. Keeping names in presets is a
  separate piece of work.
- How a preset names its model has to be confirmed (none of his presets on
  this Mac names a sound file or model in the newer form yet, apart from
  four that keep a `Play` folder number).

## The startup line

Posted in the post window when Radicles starts, after the call window
opens. Proposed wording:

```
Radicles v0.7.0 (stable) · ~/Library/Application Support/SuperCollider/RadiclesStable/Radicles
```

```
Radicles dev (v0.7.0 + 12 changes, a1b2c3d) · ~/Library/Application Support/SuperCollider/downloaded-quarks/Radicles
```

- The first part comes from git in the folder that was compiled: exactly
  at a tag, it says the tag and "(stable)"; otherwise the branch, how many
  changes after the last tag, and the short commit.
- If code in the folder has been changed and not committed, the line ends
  with "· edited". In the stable folder neither should happen, so there
  each is a warning line of its own:
  `// !! the stable folder is not at a release tag`, or, at a release
  tag with edits, `// !! the stable folder has edits` (decided 12 Dec
  2026). When both, only the first is said.
- A second line names the files and libraries in use, shortened the same
  way: `files: …/RadiclesStable/RadiclesFiles · libraries:
  …/RadiclesStable/RadiclesLibs`.
- If git cannot be asked: `Radicles (version unknown) · <folder>`.
- `Radicles.version` answers the same line, and the code log's first
  lines use it (today the log can name the wrong folder's version).
- The post window is not projected and scrolls away. Question 8: should
  the call window's title say it too (`Radicles v0.7.0`, `Radicles dev`)?
- The line changes with every commit and every Mac, so it must stay out of
  the tests' snapshots.

## The morning briefing

Three questions are added to the morning list:

1. **Which Mac are you on?** The lead reads the computer's name and asks
   him to confirm, rather than asking from nothing.
2. **When is it free for tests today?**
3. **May Mac tests run tonight?** Only with a yes. Then, at the hour he
   names, a reminder goes to his phone: "Radicles tests run tonight on
   <Mac>: leave it on, plugged in, lid open." The run keeps the Mac awake
   itself (`caffeinate`), but cannot stop a closed lid from putting it to
   sleep. Without a yes, Mac-only tests wait for the next free time and
   the morning list says what is waiting.

He also gives the dates of gigs when they are known, so "the days before
a gig" has dates (question 9).

## What changes in the documents

Not edited here; listed for when this note is decided.

`CLAUDE.md`:

- **"Two Macs"** is rewritten as "One Mac, two versions": the layout, the
  two configurations, the rule that nothing touches `RadiclesStable`
  except a release (and "I rehearsed", which only commits). "RadiclesFiles
  is not synced" becomes: Settings is in the private repository, sound
  files and models are checked with `missing`.
- **The dev Mac checklist** becomes a checklist for any Mac: the dev
  folders as now, then the stable folder (three clones, the links, the
  stable configuration), then `missing`, then the smoke test.
- **"Releases"**: "the performance Mac only gets `master`" becomes "the
  stable folder only gets release tags"; the tag goes on three
  repositories; the release list is "try this with the stable version".
- **"Federico's Mac"**: "don't recompile or switch branches while he has
  Radicles running" stays for the main checkout; added: never run
  anything in `RadiclesStable`; say which version the IDE is set to after
  any test.
- **"Tests"**: the paragraph on copying `sclang_conf.yaml` for a worktree
  goes (the script writes its own); "the folder sclang compiles" is no
  longer the default configuration.
- **"Code"**: `Radicles.filesPath` and `libPath` are found next to the
  compiled folder first.

`docs/working-as-a-team.md`:

- **"The dev Mac"** becomes "The Mac": the main checkout is still his and
  on `dev`; the stable folder is added as out of bounds.
- **"The working day"**: the three morning questions; "he names the time
  the dev Mac is free" becomes the second of them.
- **Decision 13** (overnight is the rule) is marked as replaced: overnight
  only with his yes that morning, with the reminder.
- **"What stays as it is"**: "the performance Mac" becomes "the stable
  version".

Also: a line in `docs/decisions.md` for 9 Dec; `docs/status.md`;
`Tests/README.md` (the script's own configuration; the stable folder is
refused); `docs/terms-of-reference.md` where it names the two Macs.

## Pieces of work, in order

| # | What | Who | Tests |
| --- | --- | --- | --- |
| 1 | Each version finds its libraries and files next to itself; the code log reads its version from the compiled folder; one test that names `Extensions/RadiclesFiles` directly uses `filesPath` | Opus; Fable reviews (it is where every file is read from) | the rule as a function of a folder, tried on made-up folders: both beside it, one, none; seen to fail first. No snapshot changes |
| 2 | The startup line and `Radicles.version` | Opus | the wording as a function of what git answers (at a tag, after a tag, on a branch, edited, no git); a check that it is in no snapshot |
| 3 | The test script writes its own configuration and refuses a folder under `RadiclesStable`; check that the IDE's "Active config file" switch works as described | Opus | the script run from a made-up `RadiclesStable/Radicles` stops with the message; a normal run passes |
| 4 | `missing` | Opus | made-up presets that name files that are and are not there; the printed list is the snapshot |
| 5 | A release with 1 to 4 (`dev` → `master`, the tag). The first tag a stable folder can use | Federico merges | the full suite, cloud and Mac |
| 6 | The private repository: he creates it; the lead shows him the list of files of the first commit before anything is pushed, then pushes `master` and `dev` with the `.gitignore` | **Federico by hand** (creating it), lead | the list he reads |
| 7 | The scripts for a release into the stable folder and for "I rehearsed", each with a mode that only says what it would do | Opus; Fable reviews | run on throwaway repositories in a temporary folder: a clean release, uncommitted presets, a conflict, a missing tag |
| 8 | This Mac: RadiclesLibs gets a `dev` branch; `Extensions/RadiclesFiles` becomes the dev clone; `RadiclesStable` is made (three clones, the links, the stable configuration) | lead, with his yes, when Radicles is not running. **Federico by hand:** choose the configuration in the IDE, restart, read the startup line, play for ten minutes in each version | the smoke test under the dev configuration; the startup line under each; `missing` |
| 9 | The other Mac: the same as 8, from the checklist; then `missing`, and copying what it lists | **Federico by hand,** with Claude Code on that Mac | as 8 |
| 10 | The documents (previous section); the morning questions in the briefing template; the reminder | lead; he reads the changes to `CLAUDE.md` before they are merged | none |

1 to 4 do not depend on each other and can be built side by side. Nothing
changes for the performer until 8: until then both Macs work as today.

## Risks, and what answers each

| Risk | Answer |
| --- | --- |
| The wrong version runs on stage | the startup line (and the window title, if he wants it); stable is the default configuration; the IDE keeps its choice |
| A session or a test runs in the stable folder | the test script refuses it and never uses the default configuration; sessions work only in their own copies; the rule is in `CLAUDE.md` |
| The stable folder is separate in name only: today's release reads the dev libraries and files | it is set up only from the first release that carries piece 1 |
| The dev version writes a file the stable one cannot read | two clones on two branches; files go from `dev` to `master` only at a release, with the code |
| A release overwrites presets saved on stage | the release script commits them first ("I rehearsed") and stops on anything unexpected |
| A release goes wrong before a gig | no releases in the days before a gig; going back is the same script with the previous tag, for code and files together |
| His own files become public by mistake | the repository is private; nothing of it is quoted in the public one; cloud tests use the stand-in; Claude shows the file list before the first push |
| The histories, written at every command, make every merge a conflict | not tracked (question 5) |
| The disk fills (60 GB free here) | one copy of sound files and models on each Mac |
| A link to the sound files does not behave like a folder somewhere in the code | tried in piece 8 with the stable version before any gig: a sound file, an impulse response, a model, a recording |
| Tests make and remove their folders in the one `Play` folder | they only touch names starting with `radtest`; unchanged from today |
| A plugin or SuperCollider update changes the stable version | same rule as a release: not in the days before a gig |
| The two Macs have different sound files or models, and numbers mean different files | `missing` compares by name and says when folders differ |
| He forgets to say "I rehearsed" | the morning list says when a stable folder has uncommitted presets |
| The Mac sleeps during an overnight run | only with his yes; the reminder; the run keeps it awake; a run that stopped is reported, not hidden |

## Questions for Federico

Each with a recommended answer.

1. **The layout:** the dev folders stay where they are; the stable version
   lives in one new folder, `RadiclesStable`, in SuperCollider's support
   folder, with its own Radicles, RadiclesLibs and RadiclesFiles.
   *Recommended: yes.*
2. **Finding the folders:** each version uses the RadiclesLibs and
   RadiclesFiles next to it, and otherwise the places used today.
   *Recommended: yes, rather than a settings file.*
3. **The default configuration** (what SuperCollider compiles when nothing
   is chosen): stable or dev? *Recommended: stable.* The dev one is
   `sclang_conf_dev.yaml`; the tests always name their own.
4. **One copy of the sound files and models on each Mac,** used by both
   versions through links. *Recommended: yes.* (Two copies would need
   another 31 GB.)
5. **The histories** (the call window's and the global one): tracked or
   not? *Recommended: not tracked.* They are written at every command,
   differ on every Mac and would conflict at every merge. If he uses them
   as a record, they can be kept per Mac instead.
6. **Recordings kept with block presets** are sound files, so git does not
   carry them. *Recommended: for now "I rehearsed" and `missing` name
   them and they are copied by hand; decide again once such presets are
   used on stage.*
7. **The name of the travel check.** *Recommended: `missing`.* Others:
   `travel`, `need`.
8. **The startup line:** is the wording above right, and should the call
   window's title carry the version too? *Recommended: yes to both; the
   title says `Radicles v0.7.0` or `Radicles dev`.*
9. **"The days before a gig":** how many? *Recommended: three, counted
   from the gig dates he gives in the morning.*
10. **The first commit of RadiclesFiles:** the two Macs' Settings have
    never been brought together. Which is the starting point?
    *Recommended: the Mac he performs with is the first commit; the
    other's Settings are added as a second one, and he is shown every
    file that differs.*
11. **"I rehearsed" commits and pushes straight to the private
    repository,** without a pull request, and stops to ask only when the
    same preset changed on both sides. *Recommended: yes; it is his data,
    not code.*
12. **RadiclesLibs gets a `dev` branch,** like Radicles, so that the dev
    version's libraries can change without touching the stable ones.
    *Recommended: yes.*
13. **Who creates the private repository:** he does, or he tells the lead
    to. *Recommended: he does (two minutes on GitHub), so its settings
    are his.*

## Federico's answers (10 Dec 2026)

1. **The layout: yes.** The dev folders stay where they are; the stable
   version lives in the new `RadiclesStable` folder with its own Radicles,
   RadiclesLibs and RadiclesFiles.
2. **Finding the folders: next to itself,** and otherwise the places used
   today; no settings file.

Also on 10 Dec: `Radicles.version` is corrected to the release's number
and kept in step with the tag at each release.

Questions 3 to 13 are still open. They are needed from piece 6 on (the
private repository and the set-up of each Mac); pieces 1 to 4 do not
depend on them, apart from the name `missing` (question 7), which is
built last of the four and waits for its answer.
