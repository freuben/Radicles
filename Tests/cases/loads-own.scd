// 5a, part 4 (Dec 2026, docs/design/step5a-one-at-a-time.md): a load carries
// its own sound-file folder and never changes the session's; a load that is
// still running stops when another load takes its strip or the mixer goes.

~radOwnClean = {
	(RadUnit.presetRoot +/+ "block/*/radtest_own*.scd").pathMatch.do{|path| File.delete(path) };
	File.delete(RadUnit.chainPresetPath('radtest_ownc'));
	File.delete(RadUnit.trackPresetPath('radtest_ownt'));
	BStore.playFolder = 0;
};
~radOwnSettle = {|limit = 30|
	var t0 = Main.elapsedTime;
	while({ (RadTurn.current.notNil or: { RadTurn.queue.notEmpty }) and: { (Main.elapsedTime - t0) < limit } }, { 0.1.wait });
};

// a block preset finds its sound file in the folder it was saved from,
// though another folder is in use; the folder in use stays as it is
~radTest.("a-block-load-finds-its-own-folder",
	setup: ["start 2", ["lp 1 drums1", 2], "blksave 1 radtest_own", ["lp 1 marilyn1", 2], "pl 1"],
	cmds: [["blkload 1 radtest_own", 3]],
	check: {
		var unit = RadUnit.readBlock(\block1) ? (), sound;
		case
		{ unit[\buffer] != (play: \drums1, folder: 0) } { "block 1 plays " ++ unit[\buffer].cs }
		{ BStore.playFolder != 1 } { "the folder in use is " ++ BStore.playFolder ++ ", not 1" }
		{ (sound = ~radSound.([\block1, \track1])) != true } { sound }
		{ true }
	},
	teardown: ~radOwnClean,
	snapshot: false
);

// the folder changed while a block load is at work (the source menu, a
// line of code) stays changed: the load used to put the old one back
~radTest.("a-load-does-not-put-the-folder-back",
	setup: ["start 2", ["lp 1 drums1", 2], "blksave 1 radtest_own", ["lp 1 marilyn1", 2]],
	code: {
		{ Radicles.cW.callFunc("blkload 1 radtest_own") }.fork(AppClock);
		0.02.wait;
		~radOwnAtWork = RadTurn.current.notNil;
		BStore.playFolder = 1;
		~radOwnSettle.();
		2.wait;
	},
	check: {
		var unit = RadUnit.readBlock(\block1) ? ();
		case
		{ ~radOwnAtWork.not } { "the load was not at work when the folder was changed" }
		{ BStore.playFolder != 1 } { "the folder in use is " ++ BStore.playFolder ++ ", not 1" }
		{ unit[\buffer] != (play: \drums1, folder: 0) } { "block 1 plays " ++ unit[\buffer].cs }
		{ true }
	},
	teardown: ~radOwnClean,
	snapshot: false
);

// a chain load on a strip stops a track load still running on it (it went
// on moving the strip's values under the new load)
~radTest.("a-chain-load-stops-a-track-load",
	setup: ["start 2", "fx t 2 pch", "fxset t 2 1 pitchRatio 0.5", "cssave t 2 radtest_ownc", "vol t 2 -12",
		"tsave t 2 radtest_ownt", "vol t 2 0", "fxset t 2 1 pitchRatio 2"],
	code: {
		{ Radicles.cW.callFunc("tload t 2 radtest_ownt 8 glide") }.fork(AppClock);
		2.wait;
		~radOwnRunning = RadUnit.prTrackMorphs[\track2].notNil;
		{ Radicles.cW.callFunc("csload t 2 radtest_ownc none") }.fork(AppClock);
		0.5.wait;
		~radOwnSettle.();
		~radOwnStopped = RadUnit.prTrackMorphs[\track2].isNil;
		1.wait;
	},
	check: {
		case
		{ ~radOwnRunning.not } { "the track load was not running" }
		{ ~radOwnStopped.not } { "the track load went on after csload" }
		{ Ndef(\filterTrack_2_1).get(\pitchRatio) != 0.5 } { "pitchRatio " ++ Ndef(\filterTrack_2_1).get(\pitchRatio) }
		{ Ndef(\track2).fadeTime != 0.5 } { "track 2's fade time was not put back: " ++ Ndef(\track2).fadeTime }
		{ true }
	},
	teardown: ~radOwnClean,
	snapshot: false
);

// a chain load that stops a track load while it fades the whole track out
// does not leave the track silent: its volume goes back, and it is said
~radTest.("a-chain-load-during-a-fade-out-puts-the-volume-back",
	setup: ["start 2", ["blk 2 sine", 2], "fx t 2 pch", "cssave t 2 radtest_ownc", "vol t 2 -12"],
	code: {
		var lines = List.new, before = Radicles.postCapture;
		Radicles.postCapture = {|str, channel, source| lines.add(str.asString); before.value(str, channel, source) };
		{ Radicles.cW.callFunc("tload t 2 default 8") }.fork(AppClock);
		2.wait;
		~radOwnFading = RadUnit.prTrackMorphs[\track2] !? {|morph| morph[\silentAt].notNil } ? false;
		{ Radicles.cW.callFunc("csload t 2 radtest_ownc none") }.fork(AppClock);
		0.5.wait;
		~radOwnSettle.();
		2.wait;
		Radicles.postCapture = before;
		~radOwnPosted = lines;
	},
	check: {
		case
		{ ~radOwnFading.not } { "the track was not fading out" }
		{ RadUnit.prTrackMorphs[\track2].notNil } { "the track load went on after csload" }
		{ Ndef(\track2).nodeMap.at(\volume) != -12 } { "track 2's volume: " ++ Ndef(\track2).nodeMap.at(\volume) }
		{ ~radNotes.any{|line| line.contains("is stopped by this csload") }.not } { "nothing was said" }
		{ ~radOwnPosted.any{|line| line.contains("is stopped by this csload") } } { "the note was posted as code" }
		{ true }
	},
	teardown: ~radOwnClean,
	snapshot: false
);

// a block start that waits its turn looks in the Play folder of when it
// was typed: pl N typed meanwhile does not move it
~radTest.("a-waiting-start-keeps-its-folder",
	setup: ["start 2"],
	code: {
		var folder = BStore.playFolder;
		{ Radicles.cW.callFunc("fx t 1 1 pch") }.fork(AppClock);
		0.02.wait;
		{ Radicles.cW.callFunc("lp 1 drums1") }.fork(AppClock);
		0.02.wait;
		~radOwnWaited = RadTurn.waiting.copy;
		BStore.playFolder = folder + 1;
		~radOwnSettle.();
		2.wait;
		BStore.playFolder = folder;
	},
	check: {
		var sound;
		case
		{ ~radOwnWaited != ["lp 1 drums1"] } { "the start did not wait: " ++ ~radOwnWaited.cs }
		{ (Block.liveBlocks ? [])[0].isNil } { "block 1 was not started" }
		{ (sound = ~radSound.([\block1])) != true } { sound }
		{ true }
	},
	snapshot: false
);

// loads still running stop when the mixer is killed
~radTest.("loads-stop-when-the-mixer-goes",
	setup: ["start 2", "fx t 2 pch", "vol t 2 -12", "tsave t 2 radtest_ownt", "vol t 2 0"],
	code: {
		{ Radicles.cW.callFunc("tload t 2 radtest_ownt 8 glide") }.fork(AppClock);
		2.wait;
		~radOwnRunning = RadUnit.prTrackMorphs[\track2].notNil;
		Radicles.aZ.kill;
		~radOwnStopped = RadUnit.prTrackMorphs.isEmpty;
		9.wait;
	},
	check: {
		case
		{ ~radOwnRunning.not } { "the track load was not running" }
		{ ~radOwnStopped.not } { "the track load went on after the mixer was killed" }
		{ true }
	},
	teardown: ~radOwnClean,
	snapshot: false
);
