// 5b, piece 1 (Dec 2026, docs/design/step5b-structure-by-name.md): the
// faults the note found by reading the code, where a strip or a block is
// found by its place in a list and the place moves. Each test says what is
// right; one that fails today is marked known with the piece that fixes it.
// No snapshot is kept: what is posted while a track is being made depends
// on timing, and the code these commands post changes in pieces 4 and 7.

// a strip's solo, record arm and mute as the mixer keeps them, read by its
// name (the mixer's lists by place, today; worked out from the strip's
// record after piece 2)
~rad5bState = {|name|
	var az = Radicles.aZ, names = (az.mixTrackNames ? []).collect(_.asSymbol), i = names.indexOf(name.asSymbol);
	i !? { (solo: (az.soloStates ? [])[i], rec: (az.recStates ? [])[i], mute: (az.muteStates ? [])[i]) }
};

// the document's strip, values refreshed from the running system
~rad5bStrip = {|name| RadUnit.refresh(RadDoc.current.copy).at(name) ? () };

// type a command as the call window would, in a routine of its own
~rad5bType = {|cmd| { Radicles.cW.callFunc(cmd) }.fork(AppClock) };

// wait until nothing has been posted for `quiet` seconds
~rad5bQuiet = {|quiet = 4, limit = 60|
	var last = Main.elapsedTime, t0 = last, before = Radicles.postCapture;
	Radicles.postCapture = {|str, channel, source| last = Main.elapsedTime; before.value(str, channel, source) };
	while({ (Main.elapsedTime - last) < quiet and: { (Main.elapsedTime - t0) < limit } }, { 0.05.wait });
	Radicles.postCapture = before;
	if(Server.default.serverRunning, { Server.default.sync });
};

// `t add`, and `cmd` typed while the new track is being made. Before piece 2
// that was the moment the new track's place had gone into the mixer's lists
// and the list of strips had not followed. With records by name there is no
// such moment: `cmd` is typed as soon as the new track is in the list of
// strips (or after 3 s). The "at once" test below types with no wait at all.
~rad5bWhileAdding = {|cmd|
	var az = Radicles.aZ, t0;
	~rad5bType.("t add");
	t0 = Main.elapsedTime;
	while({
		(az.soloStates.size <= az.mixTrackNames.size)
		and: { az.mixTrackNames.collect(_.asSymbol).includes(\track3).not }
		and: { (Main.elapsedTime - t0) < 3 }
	}, { 0.001.wait });
	~rad5bType.(cmd);
	~rad5bQuiet.();
};

// ---- Fault 1: solo, mute or rec typed during `t add` lands a place out ----
// With 2 tracks and a bus, `t add` puts the new track's place before bus 1
// in the state lists, makes the track (several waits), and only then brings
// the list of strips up to date. A solo for bus 1 typed meanwhile is found
// at bus 1's old place, which is now the new track's.

~radTest.("solo-typed-while-a-track-is-added",
	setup: ["start 2"],
	code: { ~rad5bWhileAdding.("solo b 1") },
	check: {
		var bus = ~rad5bState.(\bus1), track = ~rad5bState.(\track3);
		case
		{ track.isNil } { "track 3 was not made: " ++ Radicles.aZ.mixTrackNames.cs }
		{ bus[\solo] != 1 or: { track[\solo] != 0 } } {
			"solo: bus1 " ++ bus[\solo].cs ++ ", track3 " ++ track[\solo].cs ++ " (soloStates " ++ Radicles.aZ.soloStates.cs ++ ")" }
		{ ~rad5bStrip.(\bus1)[\solo] != 1 } { "the document's bus1: " ++ ~rad5bStrip.(\bus1).cs }
		{ true }
	},
	snapshot: false
);

~radTest.("solo-typed-at-once-after-t-add",
	// the same, typed with no wait, while addTrack is still in its own waits
	setup: ["start 2"],
	code: { ~rad5bType.("t add"); ~rad5bType.("solo b 1"); ~rad5bQuiet.() },
	check: {
		var bus = ~rad5bState.(\bus1), track = ~rad5bState.(\track3);
		case
		{ track.isNil } { "track 3 was not made: " ++ Radicles.aZ.mixTrackNames.cs }
		{ bus[\solo] != 1 or: { track[\solo] != 0 } } {
			"solo: bus1 " ++ bus[\solo].cs ++ ", track3 " ++ track[\solo].cs ++ " (soloStates " ++ Radicles.aZ.soloStates.cs ++ ")" }
		{ true }
	},
	snapshot: false
);

~radTest.("mute-typed-while-a-track-is-added",
	setup: ["start 2"],
	code: { ~rad5bWhileAdding.("mute b 1") },
	check: {
		var bus = ~rad5bState.(\bus1), track = ~rad5bState.(\track3);
		case
		{ track.isNil } { "track 3 was not made: " ++ Radicles.aZ.mixTrackNames.cs }
		{ Ndef(\bus1).get(\mute) != 1 or: { Ndef(\track3).get(\mute) != 0 } } {
			"the Ndefs' mute: bus1 " ++ Ndef(\bus1).get(\mute) ++ ", track3 " ++ Ndef(\track3).get(\mute) }
		{ bus[\mute] != 1 or: { track[\mute] != 0 } } {
			"the mixer's mute: bus1 " ++ bus[\mute].cs ++ ", track3 " ++ track[\mute].cs ++ " (muteStates " ++ Radicles.aZ.muteStates.cs ++ ")" }
		{ true }
	},
	snapshot: false
);

~radTest.("rec-typed-while-a-track-is-added",
	setup: ["start 2"],
	code: { ~rad5bWhileAdding.("recen b 1") },
	check: {
		var bus = ~rad5bState.(\bus1), track = ~rad5bState.(\track3);
		case
		{ track.isNil } { "track 3 was not made: " ++ Radicles.aZ.mixTrackNames.cs }
		{ bus[\rec] != 1 or: { track[\rec] != 0 } } {
			"rec: bus1 " ++ bus[\rec].cs ++ ", track3 " ++ track[\rec].cs ++ " (recStates " ++ Radicles.aZ.recStates.cs ++ ")" }
		{ true }
	},
	snapshot: false
);

// ---- Fault 2: a send's modulator after an earlier send is cleared ----
// Track 1 sends to bus 1 (slot 1) and bus 2 (slot 2); slot 2 is modulated.
// `snd t 1 1 0` clears slot 1, so bus 2's send is now slot 1 (slots follow
// bus order: question 2 of the note, they stay so). The modulator is kept by
// its old slot number, 2.

// the modulator is reached by the send's slot as it is now
~radTest.("send-mod-reached-after-an-earlier-send-is-cleared",
	setup: ["start 2 2", "snd t 1 1 1 -6", "snd t 1 2 2 -9", "sndset t 1 2 sin", "snd t 1 1 0"],
	cmds: ["modsndset t 1 1 [freq, 3]"],
	check: {
		var sends = ~rad5bStrip.(\track1)[\sends], mod = sends !? { sends[\bus2] } !? {|send| send[\mod] };
		case
		{ mod.isNil or: { mod[\type] != \sin } } { "track1's sends: " ++ sends.cs }
		{ mod[\args].isNil or: { mod[\args][\freq] != 3 } } { "the modulator's settings: " ++ mod.cs }
		{ true }
	},
	snapshot: false,
	known: "5b piece 4: the modulator is kept by its old slot (2), so slot 1 finds none"
);

// clearing that send clears its modulator too
~radTest.("send-mod-cleared-with-its-send-after-an-earlier-send-is-cleared",
	setup: ["start 2 2", "snd t 1 1 1 -6", "snd t 1 2 2 -9", "sndset t 1 2 sin", "snd t 1 1 0"],
	cmds: [["snd t 1 1 0", 2]],
	check: {
		var sends = ~rad5bStrip.(\track1)[\sends];
		case
		{ sends.notNil } { "track1 still sends: " ++ sends.cs }
		{ (ModMap.modNodes ? []).any{|m| m[1] == Ndef('busIn2') } } {
			"bus 2's input is still modulated: " ++ (ModMap.modNodes ? []).select{|m| m[1] == Ndef('busIn2') }.collect{|m| m[0..2] }.cs }
		{ true }
	},
	snapshot: false,
	known: "5b piece 4: the send is cleared but its modulator, kept by its old slot, is left running"
);

// ---- Fault 3: Block.play holds a block's place across its waits ----
// A block started in sync waits for its start without limit. Block 1
// removed meanwhile moves block 3 to the second place; the start then puts
// its sound in whatever is at block 3's old place (block 4).
~radTest.("block-start-in-sync-after-a-lower-block-is-removed",
	setup: ["start 4"],
	code: {
		~rad5bBlocksBefore = Block.ndefs.collect(_.key);
		Block.play(3, \sine, sync: true);
		1.wait;
		Radicles.cW.callFunc("blk rm 1");
		~rad5bQuiet.(2);
		Block.syncStart(3);
		~rad5bQuiet.(2);
	},
	check: {
		var keys = Block.ndefs.collect(_.key), index = Block.indexOfBlock(3);
		case
		{ ~rad5bBlocksBefore != [\block1, \block2, \block3, \block4] } { "blocks at the start: " ++ ~rad5bBlocksBefore.cs }
		{ keys != [\block2, \block3, \block4] } { "blocks: " ++ keys.cs }
		{ Ndef(\block4).source.notNil } { "block 4 was started: " ++ Ndef(\block4).source.cs }
		{ Ndef(\block3).source.isNil } { "block 3 has nothing in it" }
		{ index.isNil or: { Block.liveBlocks[index].isNil } or: { Block.liveBlocks[index][1] != \sine } } {
			"block 3 is not listed as playing: " ++ Block.liveBlocks.cs }
		{ true }
	},
	snapshot: false,
	known: "5b piece 6: the start uses block 3's old place, now block 4's"
);

// ---- The engine works the mixer window (C5) ----
// Only the mixer window sets a widget's value with its action; the engine
// does the work itself and the window is told (pieces 3 and 5). Read from
// the source: lines that are comments are left out.
~rad5bSourceLines = {|test|
	var found = [];
	PathName(Radicles.mainPath +/+ "Classes").deepFiles.do{|path|
		if(path.extension == "sc" and: { path.fileName != "AssemblageGUI.sc" }, {
			File.readAllString(path.fullPath).split($\n).do{|line, i|
				var code = line.stripWhiteSpace;
				if(code.beginsWith("//").not and: { test.(code) }, {
					found = found.add(path.fileName ++ ":" ++ (i + 1) ++ ": " ++ code) });
			};
		});
	};
	found
};

// no button's value is set with its action outside the window
~radTest.("only-the-window-sets-valueAction",
	check: {
		var found = ~rad5bSourceLines.({|code| code.contains("valueAction") });
		found.isEmpty or: { "valueAction set outside AssemblageGUI.sc: " ++ found.join("; ") }
	},
	snapshot: false, docCheck: false,
	known: "5b piece 3: setMute, setSolo, setRec and setSpace press the window's buttons"
);

// the engine does not make a send through the window's send menu
~radTest.("only-the-window-works-the-send-menu",
	check: {
		var found = ~rad5bSourceLines.({|code| code.contains("setBusIns.(") });
		found.isEmpty or: { "the send menu worked outside AssemblageGUI.sc: " ++ found.join("; ") }
	},
	snapshot: false, docCheck: false,
	known: "5b piece 5: setSend chooses in the window's send menu"
);
