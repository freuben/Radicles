// 5a, first part (Dec 2026, docs/design/step5a-one-at-a-time.md): nothing
// waits for ever, and what goes wrong is said to the performer: a WARNING
// line in SuperCollider's post window, not part of the generated code
// (9 Dec 2026). Tests hear it in ~radSaid (Tests/child.scd).

~rad5aSays = {|index, words| ~radSaid[index] !? {|said| said.contains(words) } ? false };

// a wait that is never answered ends when its time runs out (the limit and
// the longest fade time), says what did not finish, and the routine carries
// on; a wait that is answered in time says nothing
~radTest.("a-wait-has-a-limit",
	code: {
		var cond = Condition(false), t0 = Main.elapsedTime;
		Radicles.waitLimit = 1 - Radicles.fadeTime;
		~rad5aBack = Radicles.await(cond, "a step that never ends");
		~rad5aTook = Main.elapsedTime - t0;
		cond = Condition(false);
		{ 0.2.wait; cond.test = true; cond.signal }.fork;
		~rad5aInTime = Radicles.await(cond, "a step that ends");
		Radicles.waitLimit = 10 },
	check: {
		case
		{ ~rad5aBack != false } { "the wait that ran out returned " ++ ~rad5aBack.cs }
		{ ~rad5aTook < 0.9 or: { ~rad5aTook > 3 } } { "it took " ++ ~rad5aTook.round(0.01) ++ " seconds, not 1" }
		{ ~rad5aInTime != true } { "the wait that was answered returned " ++ ~rad5aInTime.cs }
		{ ~radSaid.size != 1 } { "said: " ++ ~radSaid.cs }
		{ ~rad5aSays.(0, "a step that never ends did not finish").not } { "said: " ++ ~radSaid.cs }
		{ true }
	}
);

// the time limit can be changed, and a fade time in use is added to it
~radTest.("the-limit-is-a-setting",
	check: {
		var before = Radicles.waitAllowance, more;
		Radicles.waitLimit = 25;
		more = Radicles.waitAllowance;
		Radicles.waitLimit = 10;
		case
		{ Radicles.waitLimit != 10 } { "the limit: " ++ Radicles.waitLimit }
		{ (before - (10 + Radicles.fadeTime)).abs > 1e-6 } { "the time a wait is given: " ++ before ++ ", not 10 and the fade time" }
		{ ((more - before) - 15).abs > 1e-6 } { "with a limit of 25: " ++ more }
		{ true }
	}
);

// code that fails as it runs, and code that is not right, are said on the
// line after; the command carries on (before, the error ended it there)
~radTest.("code-that-fails-is-said",
	code: {
		"1.radNoSuchThing;".radcode;
		~rad5aAfter = 1;
		"this is not code (".radcode;
		~rad5aAfter = 2;
		~rad5aGood = "3 + 4".radcode },
	check: {
		case
		{ ~rad5aAfter != 2 } { "the code stopped after the failure: " ++ ~rad5aAfter.cs }
		{ ~rad5aGood != 7 } { "code that is right returned " ++ ~rad5aGood.cs }
		{ ~rad5aSays.(0, "this code failed").not or: { ~rad5aSays.(0, "radNoSuchThing").not } } { "said: " ++ ~radSaid.cs }
		{ ~rad5aSays.(1, "did not run").not } { "said: " ++ ~radSaid.cs }
		{ ~radSaid.size != 2 } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	errors: true
);

// a command that does not exist is named; one that exists but does not take
// what was typed says what it takes
~radTest.("an-unknown-command-is-named",
	setup: ["nosuchcommand 1", "mixlag banana banana"],
	check: {
		case
		{ ~rad5aSays.(0, "no command called nosuchcommand").not } { "said: " ++ ~radSaid.cs }
		{ ~rad5aSays.(1, "mixlag does not take").not or: { ~rad5aSays.(1, "It takes: ").not }
			or: { ~rad5aSays.(1, "nothing | num").not } } { "said: " ++ ~radSaid.cs }
		{ true }
	}
);

// starting a block that cannot be there calls back (before: whoever waited
// for it waited for ever), and so does a start that fails part way
~radTest.("a-block-start-that-fails-calls-back",
	setup: ["start 2"],
	code: {
		var cond = Condition(false);
		Block.play(0, \sine, action: { ~rad5aNone = true });
		Block.play(1, \sine, nil, \oops, action: { ~rad5aFailed = true; cond.test = true; cond.signal });
		~rad5aWaited = Radicles.await(cond, "the block's start") },
	check: {
		case
		{ ~rad5aNone != true } { "block 0: no call back" }
		{ ~rad5aSays.(0, "no block 0").not } { "said: " ++ ~radSaid.cs }
		{ ~rad5aFailed != true or: { ~rad5aWaited != true } } { "a start that failed did not call back" }
		{ ~radSaid.any{|said| said.contains("starting block 1 failed") }.not } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	errors: true
);

// a tload that fails part way: the strip's mute goes back to what it was
// (the preset mutes first, so it was left muted), it is said, and the load
// still calls back
~radTest.("a-load-that-fails-puts-mute-back",
	setup: ["start 2"],
	code: {
		var cond = Condition(false);
		RadUnit.morphTrack(\track, 1, (mute: 1, sends: 5), 0, \none, action: { cond.test = true; cond.signal });
		~rad5aBack = Radicles.await(cond, "the load") },
	check: {
		var strip = RadUnit.readStrip(\track1, Radicles.aZ);
		case
		{ ~rad5aBack != true } { "the load did not call back" }
		{ strip[\mute] == 1 } { "track 1 is left muted" }
		{ ~radSaid.any{|said| said.contains("tload track1 failed") }.not } { "said: " ++ ~radSaid.cs }
		{ ~radSaid.any{|said| said.contains("mute and output are put back") }.not } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	errors: true
);

// code that fails in the middle of a line does not upset the code that
// called it: in SuperCollider 3.14.1 an error caught by try leaves the
// values of the line it was thrown in on the stack, and the caller then
// goes wrong (a value where a name should be). Failed code runs on a stack
// of its own.
~radTest.("failed-code-leaves-the-caller-right",
	code: {
		var list = [1];
		list = list ++ ["[2] ++ 5.radNoSuchThing".radcode];
		~rad5aList = list;
		~rad5aSum = 3 + "4 + 5.radNoSuchThing".radcode.isNil.binaryValue;
		~rad5aWaited = "0.1.wait; 7".radcode },
	check: {
		case
		{ ~rad5aList != [1, nil] } { "the list: " ++ ~rad5aList.cs }
		{ ~rad5aSum != 4 } { "the sum: " ++ ~rad5aSum.cs }
		{ ~rad5aWaited != 7 } { "code with a wait returned " ++ ~rad5aWaited.cs }
		{ true }
	},
	errors: true
);

// a wait for the server has the time limit too (Radicles.sync, in place of
// the 135 server.sync): a server that does not answer is said once, the
// waits after it are short ones while it is away, and when the server
// answers again the waits are whole again and that is said
~radTest.("a-server-that-does-not-answer-is-said-once",
	setup: ["start 2"],
	code: {
		var gone = Server(\radtestGone, NetAddr("127.0.0.1", 57199)), t0, lines = List.new, before;
		Radicles.waitLimit = 1;
		~rad5aSyncAllowed = Radicles.waitAllowance;
		t0 = Main.elapsedTime;
		~rad5aSyncFirst = Radicles.sync(gone);
		~rad5aSyncTook = Main.elapsedTime - t0;
		t0 = Main.elapsedTime;
		3.do{ ~rad5aSyncLater = Radicles.sync(gone) };
		~rad5aSyncLaterTook = Main.elapsedTime - t0;
		~rad5aSyncAway = Radicles.serverAway;
		~rad5aSyncSaid = ~radSaid.copy;
		~rad5aSyncBack = Radicles.sync(Server.default);
		~rad5aSyncAwayAfter = Radicles.serverAway;
		before = Radicles.postCapture;
		Radicles.postCapture = {|str, channel, source| lines.add(str.asString); before.value(str, channel, source) };
		Radicles.sync(Server.default);
		Radicles.postCapture = before;
		~rad5aSyncPosted = lines;
		gone.remove;
		Radicles.waitLimit = 10 },
	check: {
		case
		{ ~rad5aSyncFirst != false } { "the wait for a server that is not there returned " ++ ~rad5aSyncFirst.cs }
		{ ~rad5aSyncTook < (~rad5aSyncAllowed - 0.2) or: { ~rad5aSyncTook > (~rad5aSyncAllowed + 2) } } {
			"it took " ++ ~rad5aSyncTook.round(0.01) ++ " seconds, not " ++ ~rad5aSyncAllowed }
		{ ~rad5aSyncLater != false or: { ~rad5aSyncLaterTook > 1 } } {
			"the three waits after it took " ++ ~rad5aSyncLaterTook.round(0.01) ++ " seconds" }
		{ ~rad5aSyncAway != true } { "the server was not known to be away" }
		{ ~rad5aSyncSaid.size != 1 or: { ~rad5aSyncSaid[0].contains("the server does not answer").not } } {
			"said: " ++ ~rad5aSyncSaid.cs }
		{ ~rad5aSyncBack != true } { "the wait for the server that is there returned " ++ ~rad5aSyncBack.cs }
		{ ~rad5aSyncAwayAfter != false } { "the server was still thought away" }
		{ ~radNotes.includesEqual("the server answers again").not } { "notes: " ++ ~radNotes.cs }
		{ ~rad5aSyncPosted.any{|line| line.contains("the server answers again") } } {
			"the note was posted as code: " ++ ~rad5aSyncPosted.cs }
		{ ~radSaid.size != 1 } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	snapshot: false
);

// a warning or a failure is said to the performer, and is not part of the
// generated code (what is projected): nothing of it goes where code goes
~radTest.("what-is-said-is-not-generated-code",
	setup: ["asm 1"],
	code: {
		var lines = List.new, before = Radicles.postCapture;
		Radicles.postCapture = {|str, channel, source| lines.add(str.asString); before.value(str, channel, source) };
		"an old warning".radwarn;
		Radicles.problem("a failure of some kind");
		Radicles.cW.callFunc("fx 9 1 lpf");
		1.wait;
		Radicles.postCapture = before;
		~rad5aNotCode = lines },
	check: {
		case
		{ ~radSaid.includesEqual("an old warning").not or: { ~radSaid.includesEqual("a failure of some kind").not } } {
			"said: " ++ ~radSaid.cs }
		{ ~radSaid.size < 3 } { "fx on a track that is not there said nothing: " ++ ~radSaid.cs }
		{ ~rad5aNotCode.any{|line| line.contains("!!") or: { ~radSaid.any{|said| line.contains(said) } } } } {
			"posted as code: " ++ ~rad5aNotCode.cs }
		{ true }
	},
	snapshot: false
);

// a library file that is there and does not load is said (decided 8 Dec
// 2026: RAVE's specs had passed what SuperCollider compiles in one piece
// of code, the file did not load, and nothing said so). Once for each file,
// and again if it breaks again after loading; a file that is not there is
// left to the messages there were.
~radTest.("a-library-file-that-does-not-load-is-said",
	code: {
		var path = Platform.defaultTempDir +/+ "RadTestLib/Files/SpecFiles/Filter.scd";
		var write = {|text| File.use(path, "w", {|file| file.write(text) }) };
		File.mkdir(path.dirname);
		ModFile.failedFiles = nil;
		write.("[ [\\one, [1, 2]], [\\two, [3 4 ]");
		~rad5aLibBroken = ModFile.loadFile(path);
		ModFile.loadFile(path);
		~rad5aLibSaidOnce = ~radSaid.copy;
		write.(ModFile.fileText([[\one, [1, 2]]]));
		~rad5aLibGood = ModFile.loadFile(path);
		write.("[ [\\one, ");
		ModFile.loadFile(path);
		~rad5aLibSaidAgain = ~radSaid.copy;
		File.delete(path);
		~rad5aLibGone = ModFile.loadFile(path);
		~rad5aLibSaidGone = ~radSaid.copy;
	},
	check: {
		case
		{ ~rad5aLibBroken.notNil } { "the broken file gave " ++ ~rad5aLibBroken.cs }
		{ ~rad5aLibSaidOnce.size != 1 } { "said (twice read): " ++ ~rad5aLibSaidOnce.cs }
		{ ~rad5aLibSaidOnce[0].contains("the library file RadTestLib/Files/SpecFiles/Filter.scd did not load").not } { "said: " ++ ~rad5aLibSaidOnce.cs }
		{ ~rad5aLibGood != [[\one, [1, 2]]] } { "the good file gave " ++ ~rad5aLibGood.cs }
		{ ~rad5aLibSaidAgain.size != 2 } { "said (broken again): " ++ ~rad5aLibSaidAgain.cs }
		{ ~rad5aLibGone.notNil or: { ~rad5aLibSaidGone.size != 2 } } { "a file that is not there: " ++ ~rad5aLibSaidGone.cs }
		{ true }
	},
	errors: true,
	snapshot: false
);
