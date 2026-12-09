// 5a, part 3 (Dec 2026, docs/design/step5a-one-at-a-time.md): commands that
// add or remove something take turns; commands that move a value never
// wait; a command that has waited a second says what it waits for; a load
// holds its turn only while it builds, not while it glides or fades; drop
// drops what is waiting. (That commands typed together leave the mixer whole
// is the stress case.) What is posted depends on timing here, so no snapshot
// is kept: the checks decide.

~radTnClean = {
	(RadUnit.presetRoot +/+ "filter/*/radtest_tn*.scd").pathMatch.do{|path| File.delete(path) };
	(RadUnit.presetRoot +/+ "block/*/radtest_tn*.scd").pathMatch.do{|path| File.delete(path) };
	File.delete(RadUnit.chainPresetPath('radtest_tnc'));
	File.delete(RadUnit.trackPresetPath('radtest_tnt'));
};
// everything posted while func runs, as one list of lines
~radTnPosted = {|func|
	var lines = List.new, before = Radicles.postCapture;
	Radicles.postCapture = {|str, channel, source| lines.add(str.asString); before.value(str, channel, source) };
	func.value;
	Radicles.postCapture = before;
	lines
};
~radTnType = {|cmd| { Radicles.cW.callFunc(cmd) }.fork(AppClock); 0.02.wait };
~radTnHasFx = {|tag| (Radicles.aZ.filters ? []).any{|item| item[0] == tag } };
// wait until no command is at work or waiting (or the limit)
~radTnSettle = {|limit = 30|
	var t0 = Main.elapsedTime;
	while({ (RadTurn.current.notNil or: { RadTurn.queue.notEmpty }) and: { (Main.elapsedTime - t0) < limit } }, { 0.1.wait });
	Main.elapsedTime - t0
};

// a second command typed while the first builds waits, and runs after it
~radTest.("the-second-command-waits",
	setup: ["start 2"],
	code: {
		~radTnType.("fx t 1 1 pch");
		~radTnType.("fx t 1 2 dl1");
		~radTnAtWork = RadTurn.current !? {|turn| turn.what };
		~radTnWaiting = RadTurn.waiting;
		~radTnSettle.();
	},
	check: {
		case
		{ ~radTnAtWork != "fx t 1 1 pch" } { "at work: " ++ ~radTnAtWork.cs }
		{ ~radTnWaiting != ["fx t 1 2 dl1"] } { "waiting: " ++ ~radTnWaiting.cs }
		{ ~radTnHasFx.(\filterTrack_1_1).not or: { ~radTnHasFx.(\filterTrack_1_2).not } } { "effects: " ++ Radicles.aZ.filters.collect(_[0]).cs }
		{ (Radicles.problems ? []).notEmpty } { "said: " ++ Radicles.problems.first }
		{ true }
	},
	snapshot: false
);

// a command that moves a value does not wait: it is done while the
// command before it is still building
~radTest.("a-value-command-does-not-wait",
	setup: ["start 2 1", "blk 1 sine", "snd t 1 1 1 -6"],
	code: {
		~radTnType.("fx t 1 1 pch");
		~radTnType.("vol t 1 -12");
		~radTnType.("snd t 1 1 1 -20"); //the send is there: only its level moves
		~radTnWaiting = RadTurn.waiting;
		//(the volume is set a moment after it is typed: which command is
		//at work when it arrives)
		~radTnStill = nil;
		block {|break|
			300.do{
				~radTnVol = Ndef(\track1).get(\volume);
				if(~radTnVol == -12, { ~radTnStill = RadTurn.current !? {|turn| turn.what }; break.value });
				0.01.wait;
			};
		};
		~radTnSettle.();
	},
	check: {
		case
		{ ~radTnVol != -12 } { "the volume was not set: " ++ ~radTnVol }
		{ ~radTnStill != "fx t 1 1 pch" } { "the volume waited for the effect (at work when it was set: " ++ ~radTnStill.cs ++ ")" }
		{ ~radTnWaiting.notEmpty } { "waiting: " ++ ~radTnWaiting.cs }
		{ RadUnit.readStrip(\track1)[\sends] != (bus1: (level: -20)) } { "sends: " ++ RadUnit.readStrip(\track1)[\sends].cs }
		{ true }
	},
	snapshot: false
);

// a command that has waited (a second in use; none here) says what it
// waits for, once
~radTest.("a-waiting-command-says-so",
	setup: ["start 2"],
	code: {
		RadTurn.showAfter = 0;
		~radTnLines = ~radTnPosted.({
			~radTnType.("fx t 1 1 pch");
			~radTnType.("fx t 2 1 dl1");
			~radTnSettle.();
			0.5.wait;
		});
		RadTurn.showAfter = 1;
	},
	check: {
		var said = ~radTnLines.select{|line| line.contains("waits for") };
		case
		{ said.size != 1 } { "said: " ++ said.cs }
		{ said[0] != "// fx t 2 1 dl1 waits for fx t 1 1 pch" } { "said: " ++ said[0].cs }
		{ ~radTnHasFx.(\filterTrack_2_1).not } { "the second effect was not made" }
		{ true }
	},
	snapshot: false
);

// drop: the commands that wait are dropped and named; the one at work
// finishes; with nothing waiting it says so
~radTest.("drop-drops-what-waits",
	setup: ["start 2"],
	code: {
		~radTnLines = ~radTnPosted.({
			~radTnType.("fx t 1 1 pch");
			~radTnType.("fx t 1 2 dl1");
			~radTnType.("fx t 2 1 pch");
			~radTnType.("drop");
			~radTnSettle.();
			1.wait;
			~radTnType.("drop");
			0.3.wait;
		});
	},
	check: {
		var fx = (Radicles.aZ.filters ? []).collect(_[0]);
		case
		{ fx != [\filterTrack_1_1] } { "effects: " ++ fx.cs }
		{ ~radTnLines.includesEqual("// dropped: fx t 1 2 dl1, fx t 2 1 pch").not } { "posted: " ++ ~radTnLines.select{|line| line.beginsWith("//") }.cs }
		{ ~radTnLines.includesEqual("// nothing is waiting").not } { "posted: " ++ ~radTnLines.select{|line| line.beginsWith("//") }.cs }
		{ true }
	},
	snapshot: false
);

// a load holds its turn while it builds, not while it glides: an effect
// typed after an fxload with 12 seconds of glide is made at once
~radTest.("a-glide-does-not-hold-the-next-command",
	setup: ["start 2", "fx t 1 pch", "fxset t 1 1 pitchRatio 0.5", "fxsave t 1 1 radtest_tn", "fxset t 1 1 pitchRatio 2"],
	code: {
		~radTnType.("fxload t 1 1 radtest_tn 12 glide");
		~radTnType.("fx t 2 1 dl1");
		~radTnTook = ~radTnSettle.();
		~radTnMid = Ndef(\filterTrack_1_1).get(\pitchRatio);
	},
	check: {
		case
		{ ~radTnTook > 6 } { "the next command waited " ++ ~radTnTook.round(0.1) ++ " seconds" }
		{ ~radTnHasFx.(\filterTrack_2_1).not } { "the effect typed after the load was not made" }
		{ (Radicles.problems ? []).notEmpty } { "said: " ++ Radicles.problems.first }
		{ true }
	},
	teardown: ~radTnClean,
	snapshot: false
);

// the same for the other loads: a block, a chain, a track (crossfades of
// 12 seconds)
~radTest.("crossfades-do-not-hold-the-next-command",
	setup: ["start 3", "blk 1 sine", "blkset 1 freq 500", "blksave 1 radtest_tn", "blkset 1 freq 330",
		"fx t 2 pch", "fxset t 2 1 pitchRatio 0.5", "cssave t 2 radtest_tnc", "vol t 2 -6", "tsave t 2 radtest_tnt",
		"fxset t 2 1 pitchRatio 2", "vol t 2 0"],
	code: {
		~radTnType.("blkload 1 radtest_tn 12");
		~radTnType.("fx t 1 1 dl1");
		~radTnTook = [~radTnSettle.()];
		~radTnType.("csload t 2 radtest_tnc 12");
		~radTnType.("fx t 1 2 dl1");
		~radTnTook = ~radTnTook.add(~radTnSettle.());
		~radTnType.("fxset t 2 1 pitchRatio 2");
		~radTnType.("tload t 2 radtest_tnt 12");
		~radTnType.("fx t 1 3 dl1");
		~radTnTook = ~radTnTook.add(~radTnSettle.());
	},
	check: {
		case
		{ ~radTnTook.any{|took| took > 6 } } { "the commands after blkload, csload, tload waited " ++ ~radTnTook.round(0.1) ++ " seconds" }
		{ [\filterTrack_1_1, \filterTrack_1_2, \filterTrack_1_3].any{|tag| ~radTnHasFx.(tag).not } } { "effects: " ++ Radicles.aZ.filters.collect(_[0]).cs }
		{ (Radicles.problems ? []).notEmpty } { "said: " ++ Radicles.problems.first }
		{ true }
	},
	teardown: ~radTnClean,
	snapshot: false
);

// a track load that fades the whole track out first (the default track
// onto one that plays: its block and effect go after the fade): a command
// typed during the fade-out does not wait for it, and the load still builds
// afterwards
~radTest.("a-fade-out-does-not-hold-the-next-command",
	setup: ["start 2", "blk 1 sine", "fx t 1 pch"],
	code: {
		~radTnType.("tload t 1 default 5");
		~radTnType.("fx t 2 1 dl1");
		~radTnTook = ~radTnSettle.(4);
		~radTnMade = ~radTnHasFx.(\filterTrack_2_1);
		~radTnStillThere = ~radTnHasFx.(\filterTrack_1_1);
		8.wait;
		~radTnSettle.();
	},
	check: {
		case
		{ ~radTnMade.not } { "the effect typed during the fade-out was not made (waited " ++ ~radTnTook.round(0.1) ++ " s)" }
		{ ~radTnStillThere.not } { "the load built before its fade-out was over" }
		{ ~radTnHasFx.(\filterTrack_1_1) } { "the load did not build afterwards: track 1's effect is still there" }
		{ Ndef(\block1).source.notNil } { "the load did not build afterwards: block 1 still plays" }
		{ (Radicles.problems ? []).notEmpty } { "said: " ++ Radicles.problems.first }
		{ true }
	},
	snapshot: false
);

// a turn in which nothing happens for the time a wait is given is said,
// and the next command starts
~radTest.("a-turn-that-stalls-is-said",
	setup: ["start 2"],
	code: {
		Radicles.waitLimit = 1 - Radicles.waitAllowance + Radicles.waitLimit;
		RadTurn.take("a command that stalls", { { 60.wait }.radfork });
		~radTnType.("fx t 1 1 pch");
		~radTnTook = ~radTnSettle.(10);
		Radicles.waitLimit = 10;
	},
	check: {
		case
		{ ~radTnTook > 6 } { "the stalled turn was not ended: " ++ ~radTnTook.round(0.1) ++ " seconds" }
		{ (Radicles.problems ? []).any{|said| said.contains("a command that stalls did not finish") }.not } { "said: " ++ Radicles.problems.cs }
		{ ~radTnHasFx.(\filterTrack_1_1).not } { "the next command did not run" }
		{ true }
	},
	snapshot: false
);

// (a & b): the parts start together, as they always have. The line is one
// turn: the two files load at the same time (neither waits for the other),
// and a command typed after the line waits for the whole of it
~radTest.("an-and-line-starts-its-parts-together",
	setup: ["start 2"],
	code: {
		var both;
		~radTnType.("(lp 1 drums1 & lp 2 marilyn1)");
		~radTnLine = RadTurn.current !? {|turn| turn.what };
		~radTnQueued = RadTurn.waiting;
		//(typed and looked at in one step; on a fast computer the files may
		//have loaded already, and then there is nothing to wait for)
		{ ~radTnLineDone = RadTurn.current.isNil;
			Radicles.cW.callFunc("fx t 1 1 pch");
			~radTnAfter = RadTurn.waiting }.fork(AppClock);
		0.05.wait;
		~radTnSettle.();
	},
	check: {
		var sound;
		case
		{ ~radTnLineDone.not and: { ~radTnLine != "(lp 1 drums1 & lp 2 marilyn1)" } } { "at work: " ++ ~radTnLine.cs }
		{ ~radTnQueued.notEmpty } { "a part of the line waited for the other: " ++ ~radTnQueued.cs }
		{ ~radTnLineDone.not and: { ~radTnAfter != ["fx t 1 1 pch"] } } { "the command after the line did not wait for it: " ++ ~radTnAfter.cs }
		{ ~radTnHasFx.(\filterTrack_1_1).not } { "the command after the line was not run" }
		{ (sound = ~radSound.([\block1, \block2])) != true } { sound }
		{ (Radicles.problems ? []).notEmpty } { "said: " ++ Radicles.problems.first }
		{ true }
	},
	snapshot: false
);

// After the independent review (9 Dec 2026).

// a modulator put on with a value command (vol t 1 sin) is something made:
// it waits its turn. Looking at a modulator (modvol) and the forms that
// only list (tload, fxload pch) do not wait, nor does a line of commands
// that only move values
~radTest.("what-waits-and-what-does-not",
	setup: ["start 2"],
	code: {
		~radTnType.("fx t 1 1 pch");
		~radTnType.("vol t 1 sin");
		~radTnMod = RadTurn.waiting;
		~radTnType.("modvol t 1");
		~radTnType.("tload");
		~radTnType.("fxload pch");
		~radTnType.("(mute t 1 & vol t 2 -9)");
		~radTnOthers = RadTurn.waiting;
		~radTnSettle.();
	},
	check: {
		case
		{ ~radTnMod != ["vol t 1 sin"] } { "the modulator did not wait: " ++ ~radTnMod.cs }
		{ ~radTnOthers.any{|cmd| cmd != "vol t 1 sin" } } { "waiting after the others: " ++ ~radTnOthers.cs }
		{ (ModMap.modNodes ? []).isEmpty } { "the modulator was not made" }
		{ Ndef(\track2).nodeMap.at(\volume) != -9 } { "the line of values was not run: " ++ Ndef(\track2).nodeMap.at(\volume) }
		//(modvol was typed before the modulator was made: that is said)
		{ (Radicles.problems ? []).any{|said| said != "no modulation in this track" } } { "said: " ++ Radicles.problems.cs }
		{ true }
	},
	snapshot: false
);

// a stop takes away the start of its block that waits (nothing is heard
// of it), and an effect for a strip that is not there is said
~radTest.("a-stop-takes-a-waiting-start-away",
	setup: ["start 2"],
	code: {
		~radTnType.("fx t 1 1 pch");
		~radTnType.("lp 1 drums1");
		~radTnType.("st 1");
		~radTnAfterStop = RadTurn.waiting;
		//(commands typed after a stop, or after drop, still wait and run)
		~radTnType.("fx t 2 1 dl1");
		~radTnType.("fx t 2 2 pch");
		~radTnSettle.();
		~radTnType.("fx t 9 1 pch");
		~radTnSettle.();
	},
	check: {
		case
		{ ~radTnAfterStop.includesEqual("lp 1 drums1") } { "the start still waited: " ++ ~radTnAfterStop.cs }
		{ (Block.liveBlocks ? [])[0].notNil } { "block 1 was started" }
		{ ~radTnHasFx.(\filterTrack_2_1).not or: { ~radTnHasFx.(\filterTrack_2_2).not } } { "the commands typed after the stop were lost: " ++ Radicles.aZ.filters.collect(_[0]).cs }
		{ (Radicles.problems ? []) != ["Track not found: track9"] } { "said: " ++ Radicles.problems.cs }
		{ true }
	},
	snapshot: false
);

// a routine of a command that fails ends its part of the turn there (the
// error is posted as it always was), and the next command starts
~radTest.("a-failure-in-a-turn-ends-it",
	code: {
		10.do{|i|
			RadTurn.take("fails " ++ i, { { var list; 0.01.wait; list = [1, 2] ++ nil.last }.radfork });
			0.1.wait;
		};
		~radTnAfterFailures = RadTurn.current;
		RadTurn.take("works", { { 0.01.wait; ~radTnWorked = true }.radfork });
		0.2.wait;
	},
	check: {
		case
		{ ~radTnAfterFailures.notNil } { "a turn that failed was still at work: " ++ ~radTnAfterFailures.what }
		{ ~radTnWorked != true } { "the command after the failures did not run" }
		{ true }
	},
	errors: true,
	snapshot: false
);
