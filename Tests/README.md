# Radicles tests

These tests check that Radicles commands keep generating the same SuperCollider code, and that the code runs. Each test types a few commands, records everything posted on the two channels, and compares it with an approved snapshot:

- `radpost`: discrete actions (commands, mute, effects), shown in the main document, post window and OSC.
- `radpostcont`: continuous control (knobs, faders, controllers), shown in the post window only.

A test fails if the generated code differs from its snapshot, if SuperCollider posts an error, or if its check (for example "track 1's volume is -10") is false.

## Run the tests on a Mac

In the SuperCollider IDE:

```
~radTestMode = \check;   // \update rewrites the snapshots instead
~radTestCase = nil;      // or one file from cases/, e.g. "step1-regressions"
~radTestOnly = nil;      // or one test name
(Radicles.mainPath +/+ "Tests/run.scd").load;
```

Each test runs in its own fresh `sclang` with a muted server on port 57150 (`~radTestPort = 57160;` chooses another), so your own session and server are not touched. Some tests briefly open a mixer window. A summary is posted at the end, and logs are in `Tests/results/`.

## Run the tests from a Mac terminal (Claude Code)

```
Tests/ci/run-headless.sh                         # check everything (about 2 hours)
Tests/ci/run-headless.sh check track-presets     # one case
Tests/ci/run-headless.sh update track-presets track-save-file   # rewrite one snapshot
```

The tests use the classes of the folder the script is in: the script writes a temporary copy of your `sclang_conf.yaml` with its Radicles include path replaced by its own folder (every other path kept) and gives it to sclang; `RADTEST_CONF=/path/to/conf.yaml` uses that file instead. It refuses to run from a folder under `RadiclesStable` (the stable version). `Tests/ci/test-run-headless.sh` checks both, without sclang. GUI tests run here and briefly open windows. Mac-only runs happen overnight.

Two runs can go at the same time if they are in different checkouts (worktrees) and use different ports: the test server's port is `RADTEST_PORT` (default 57150), and each run stops only its own port's server.

```
RADTEST_PORT=57160 /path/to/worktree/Tests/ci/run-headless.sh check track-presets
```

To test a branch without switching the checkout, make a worktree of it outside the Radicles folder and run the worktree's own script like this. Results go to `Tests/results/` in the folder the script is in, so each checkout has its own. Never run two at once in the same checkout: that folder is deleted at the start of every run.

## Run the tests in the cloud workspace (Linux, no sound card)

```
Tests/ci/build-sc-linux.sh     # once per workspace, ~25 min
Tests/ci/run-headless.sh       # check
Tests/ci/run-headless.sh update step1-regressions
```

The headless build has no GUI and no neural-model extensions. Tests marked `gui: true` are skipped there. The placeholder classes in `ci/headless-classes` are copied outside the Quark, so users never compile them.

## Automatic runs on GitHub

Every pull request into `dev` or `master` runs the tests on GitHub's machines (the workflow is `.github/workflows/tests.yml`). It uses the same headless setup as the cloud workspace: no GUI, so `gui: true` tests are skipped, and stand-in sound files instead of the real RadiclesFiles, so the impulse-response tests show as known. A new push to the same pull request stops the older run.

- **First run, or after `Tests/ci/build-sc-linux.sh` changes:** SuperCollider is built from source (about 25 minutes) and kept; later runs reuse it.
- **The tests** are split across 11 machines (`SHARDS` in the workflow), each running a share of the files in `cases/` one after another (about 23 minutes; the longest case, `load-transition`, takes 20 of them on its own). Cases are shared out by how long each took in the cloud, listed in `ci/case-seconds.txt`; a new case file is included automatically, estimated from its number of tests. `Tests/ci/run-shard.sh plan` prints the split with the predicted minutes per machine. When cases have grown, refresh the times from a full run: `gh run view <run id> -R freuben/Radicles --log > run.log`, then `Tests/ci/run-shard.sh times run.log` prints the new lines for `ci/case-seconds.txt`.
- **Results:** the pull request shows a green tick or a red cross. Click *Details*, then *Summary*: each machine lists its pass, known, skipped and failed counts and the failed tests. At the bottom of the summary page, *Artifacts* has each machine's results folder (logs, each case's output, and `.actual.txt` next to every snapshot that changed) to download.
- **One case by hand:** on GitHub, open the *Actions* tab, choose *Tests*, then *Run workflow*. Pick the branch, type a case (a file name from `cases/` without `.scd`, e.g. `track-presets`) and, if you like, one test name; leave both empty to run everything.

## Write a test

Add it to a file in `cases/`:

```
~radTest.("vol-track",
	setup: ["start 2"],              // run first, not snapshotted
	cmds: ["vol t 1 -10"],           // snapshotted
	check: { Ndef('track1').get('volume') == -10 }
);
```

Other options: `code:` (actions with no command, such as moving a knob from code), `teardown:` (remove presets the test saved, named `radtest_*`), `gui: true`, `noWarnings: true`. A command entry can be `["cmd", seconds]` to wait a fixed time.

Then run it in update mode to write its snapshot, read the snapshot, and commit it.

## Checking that there is sound

A snapshot only compares the code a command posts, so a test passes even if nothing is heard. Some tests also check the sound: they measure the level of a strip, a block or the master on the test server (the server is muted at its output, after the master, so this does not change what they measure). Three helpers in `RadTest.scd` do it, for use in `check:` or `code:`:

- `~radSound.(\track1)` is true if there is sound on track 1. Otherwise it gives a message such as "no sound on track1 (level 0.0)", which is what the check returns to fail. A slow machine can take a moment to start a sound, so it keeps listening for up to 5 seconds before it gives up.
- `~radSilent.(\track1)` is true if track 1 is silent. It waits half a second, listens, and listens again a second later if there is still sound (a fade ending). A stop or a removal fades out (half a second unless set otherwise), so the test's own waits must cover the fade.
- `~radLevel.(\track1)` gives the level itself (the average over a tenth of a second). It is 0 if the thing is not there.

Use the names the mixer uses: `\master`, `\track1`, `\bus1`, `\block1`. Give a list to check several at once: `~radSound.([\block1, \track1, \master])`. They only tell sound from silence, never a particular level. Combine one with a test's other checks like this:

```
check: {
	var sound;
	case
	{ Ndef('track1').get('volume') != -10 } { "volume " ++ Ndef('track1').get('volume') }
	{ (sound = ~radSound.(\track1)) != true } { sound }
	{ true }
}
```

A test whose posted code doesn't matter, only its sound, can say `snapshot: false` (see `cases/sound.scd`).

## When a snapshot changes

A changed snapshot means the generated code changed. In a pull request it shows as red (old) and green (new) lines next to the code change. Since 9 Dec 2026 the team merges into `dev` (see `docs/working-as-a-team.md`): a changed snapshot must be intended, checked by the reviewer session, and named in the evening report, where Federico tries it. Refactors must leave every snapshot unchanged.

Snapshots are approved on SuperCollider 3.14.1. Older versions print arrays with inner spaces (`[ 1, 2 ]`), so some snapshots differ cosmetically there.
