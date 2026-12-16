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
	snapshot: false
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
	snapshot: false
);

// ---- Piece 4: sends are in the strip's record, by bus ----
// track1: (solo: 0, rec: 0, output: \master, sends: (bus1: (mod: nil), bus2: (mod: aModulator)))
// The list the mixer kept before (busArr: one place per bus number, each
// with the bus's input and its senders in order) is worked out from the
// records for what still reads it, in the form it had. modSendArr (the send
// modulators by slot) is gone: a send's modulator is found by its bus.
~radTest.("sends-are-in-the-strip-record",
	setup: ["start 2 2", "snd t 1 1 1 -6", "snd t 2 1 1 -9", "snd t 1 2 2 -3", "sndset t 1 2 sin"],
	check: {
		var az = Radicles.aZ, one = az.stripAt(\track1, \sends), two = az.stripAt(\track2, \sends);
		var mod = one !? { one[\bus2] } !? {|send| send[\mod] };
		case
		{ one.isNil or: { one.keys.asArray.sort != [\bus1, \bus2] } } { "track1's record: " ++ az.strips[\track1].cs }
		{ two.isNil or: { two.keys.asArray != [\bus1] } } { "track2's record: " ++ az.strips[\track2].cs }
		{ az.stripAt(\bus1, \sends).notNil or: { az.stripAt(\master, \sends).notNil } } {
			"bus1 and the master send nowhere: " ++ az.strips[\bus1].cs ++ ", " ++ az.strips[\master].cs }
		{ one[\bus1][\mod].notNil or: { mod.isKindOf(NodeProxy).not } } { "the sends' modulators: " ++ one.cs }
		{ az.busArr != [[\busIn1, [Ndef(\track1), Ndef(\track2)]], [\busIn2, [Ndef(\track1)]]] } { "busArr: " ++ az.busArr.cs }
		{ az.findSndModNdef(\track, 1, 2) !== mod or: { az.findSndModNdef(\track, 1, 1).notNil } } {
			"the modulator by slot: " ++ [az.findSndModNdef(\track, 1, 1), az.findSndModNdef(\track, 1, 2)].cs }
		{ true }
	},
	snapshot: false
);

// a send cleared leaves the record, and the senders after it keep their order
~radTest.("sends-leave-the-strip-record",
	setup: ["start 3 2", "snd t 1 1 1 -6", "snd t 2 1 1 -9", "snd t 3 1 1 -12", "snd t 2 2 2 -3"],
	code: {
		var az = Radicles.aZ;
		Radicles.cW.callFunc("snd t 1 1 0"); ~rad5bQuiet.(1);
		~rad5bAfterOne = (busArr: az.busArr,
			sends: [\track1, \track2, \track3].collect{|name| az.stripAt(name, \sends) !? {|sends| sends.keys.asArray.sort } });
		Radicles.cW.callFunc("snd t 2 2 0"); ~rad5bQuiet.(1);
		Radicles.cW.callFunc("b rm 1"); ~rad5bQuiet.(2);
	},
	check: {
		var az = Radicles.aZ, sends = [\track1, \track2, \track3].collect{|name| az.stripAt(name, \sends) };
		case
		{ ~rad5bAfterOne[\sends] != [nil, [\bus1, \bus2], [\bus1]] } { "after snd t 1 1 0 the records' sends: " ++ ~rad5bAfterOne[\sends].cs }
		{ ~rad5bAfterOne[\busArr] != [[\busIn1, [Ndef(\track2), Ndef(\track3)]], [\busIn2, [Ndef(\track2)]]] } {
			"after snd t 1 1 0 busArr: " ++ ~rad5bAfterOne[\busArr].cs }
		{ sends.any(_.notNil) } { "the tracks still send: " ++ sends.cs }
		{ az.busArr.flat.any(_.notNil) } { "busArr: " ++ az.busArr.cs }
		{ az.mixTrackNames != [\track1, \track2, \track3, \bus2, \master] } { "strips: " ++ az.mixTrackNames.cs }
		{ true }
	},
	snapshot: false
);

// ---- modsndset on a send with no modulator (Federico, 11 Dec 2026) ----
// It says so and does nothing else (it was an error): "No modulator on this
// send", or "No send in this slot" where the slot has no send at all.
~radTest.("modsndset-without-a-modulator-says-so",
	setup: ["start 2 1", "snd t 1 1 1 -6"],
	code: {
		~rad5bSaidBefore = ~radSaid.size;
		["modsndset t 1 1 [freq, 3]", "modsndset 1 1 [freq, 3]", "modsndset t 1 [freq, 3]", "modsndset t 2 1 [freq, 3]"].do{|cmd|
			Radicles.cW.callFunc(cmd); 0.5.wait };
	},
	check: {
		var said = ~radSaid.drop(~rad5bSaidBefore);
		case
		// a send with no modulator (three forms), then a slot with no send
		{ said.size != 4 or: { said.keep(3).any{|line| line.contains("No modulator on this send").not } }
			or: { said[3].contains("No send in this slot").not } } { "said: " ++ said.cs }
		{ Ndef(\busIn1).get(\volTrack1) != -6 } { "the send's level: " ++ Ndef(\busIn1).get(\volTrack1) }
		{ true }
	},
	snapshot: false
);

// the same for the forms that read a modulator's settings
~radTest.("modsndset-read-without-a-modulator-says-so",
	setup: ["start 2 1", "snd t 1 1 1 -6"],
	code: {
		var posted = List.new, before = Radicles.postCapture;
		~rad5bSaidBefore = ~radSaid.size;
		Radicles.postCapture = {|str, channel, source| posted.add(str); before.value(str, channel, source) };
		// a send with no modulator (four forms), then a slot with no send
		["modsndset t 1 1", "modsndset t 1", "modsndset 1 1", "modsndset 1", "modsndset t 2 1"].do{|cmd|
			Radicles.cW.callFunc(cmd); 0.5.wait };
		Radicles.postCapture = before;
		~rad5bPosted = posted.asArray;
	},
	check: {
		var said = ~radSaid.drop(~rad5bSaidBefore);
		case
		{ said.size != 5 or: { said.keep(4).any{|line| line.contains("No modulator on this send").not } }
			or: { said[4].contains("No send in this slot").not } } { "said: " ++ said.cs }
		{ ~rad5bPosted.notEmpty } { "posted: " ++ ~rad5bPosted.cs }
		{ true }
	},
	snapshot: false
);

// ---- The modulators of a removed strip's sends are cleared as before ----
// in the order they were made (not slot order): the posted code does not change
~radTest.("strip-removed-clears-send-mods-in-the-order-made",
	setup: ["start 1 2", "snd t 1 1 1 -6", "snd t 1 2 2 -6", "sndset t 1 2 sin", "sndset t 1 1 sin"],
	code: {
		var az = Radicles.aZ, posted = List.new, before = Radicles.postCapture;
		~rad5bMods = [az.findSndModNdef(\track, 1, 2), az.findSndModNdef(\track, 1, 1)].collect(_.cs);
		Radicles.postCapture = {|str, channel, source| posted.add(str); before.value(str, channel, source) };
		Radicles.cW.callFunc("t rm 1"); ~rad5bQuiet.(2);
		Radicles.postCapture = before;
		~rad5bPosted = posted.asArray;
	},
	check: {
		var clears = ~rad5bPosted.select{|line| ~rad5bMods.any{|mod| line.beginsWith(mod ++ ".clear(") } };
		case
		{ ~rad5bMods.includesEqual("nil") or: { ~rad5bMods[0] == ~rad5bMods[1] } } { "the modulators: " ++ ~rad5bMods.cs }
		{ clears.size != 2 or: { clears[0].beginsWith(~rad5bMods[0]).not } or: { clears[1].beginsWith(~rad5bMods[1]).not } } {
			"cleared " ++ clears.cs ++ ", the modulators in the order made: " ++ ~rad5bMods.cs }
		{ true }
	},
	snapshot: false
);

// a modulated send taken off by another way than `snd ... 0` (the window's
// send menu, the old load): its modulator is still cleared with the strip
~radTest.("strip-removed-clears-the-mod-of-a-send-taken-off-elsewhere",
	setup: ["start 2 1", "snd t 1 1 1 -6", "sndset t 1 1 sin"],
	code: {
		var az = Radicles.aZ, posted = List.new, before = Radicles.postCapture;
		~rad5bMods = [az.findSndModNdef(\track, 1, 1).cs];
		az.removeBus(1, 1, \track); 1.wait;  // as the send menu does
		Radicles.postCapture = {|str, channel, source| posted.add(str); before.value(str, channel, source) };
		Radicles.cW.callFunc("t rm 1"); ~rad5bQuiet.(2);
		Radicles.postCapture = before;
		~rad5bPosted = posted.asArray;
	},
	check: {
		var clears = ~rad5bPosted.select{|line| line.beginsWith(~rad5bMods[0] ++ ".clear(") };
		case
		{ ~rad5bMods[0] == "nil" } { "no modulator was made" }
		{ clears.size != 1 } { "the modulator's clear lines: " ++ clears.cs ++ " in " ++ ~rad5bPosted.cs }
		{ true }
	},
	snapshot: false
);

// a send modulated twice: both modulators are cleared with the strip, in the
// order they were made, as before
~radTest.("strip-removed-clears-both-mods-of-a-send-modulated-twice",
	setup: ["start 2 1", "snd t 1 1 1 -6"],
	code: {
		var az = Radicles.aZ, posted = List.new, before = Radicles.postCapture;
		~rad5bMods = 2.collect{
			Radicles.cW.callFunc("sndset t 1 1 sin"); ~rad5bQuiet.(3);
			az.findSndModNdef(\track, 1, 1).cs };
		Radicles.postCapture = {|str, channel, source| posted.add(str); before.value(str, channel, source) };
		Radicles.cW.callFunc("t rm 1"); ~rad5bQuiet.(2);
		Radicles.postCapture = before;
		~rad5bPosted = posted.asArray;
	},
	check: {
		var clears = ~rad5bPosted.select{|line| ~rad5bMods.any{|mod| line.beginsWith(mod ++ ".clear(") } };
		case
		{ ~rad5bMods.includesEqual("nil") or: { ~rad5bMods[0] == ~rad5bMods[1] } } { "the modulators: " ++ ~rad5bMods.cs }
		{ clears.size != 2 or: { clears[0].beginsWith(~rad5bMods[0]).not } or: { clears[1].beginsWith(~rad5bMods[1]).not } } {
			"cleared " ++ clears.cs ++ ", the modulators in the order made: " ++ ~rad5bMods.cs }
		{ true }
	},
	snapshot: false
);

// a track preset whose send has no modulator takes the send's modulators off:
// none of them is kept for the strip's removal (a modulator made since could
// have the same name: track 2's volume here, which must go on being modulated)
~radTest.("strip-removed-after-a-preset-took-its-send-mods-off",
	setup: ["start 2 1", "snd t 1 1 1 -6", "tsave t 1 radtest_5b4mod", "sndset t 1 1 sin", "sndset t 1 1 sin",
		["tload t 1 radtest_5b4mod", 8], ["vol t 2 sin", 2]],
	code: {
		var posted = List.new, before = Radicles.postCapture;
		~rad5bVolMod = (ModMap.modNodes ? []).detect{|m| m[1] == Ndef(\track2) } !? {|m| m[0] };
		Radicles.postCapture = {|str, channel, source| posted.add(str); before.value(str, channel, source) };
		Radicles.cW.callFunc("t rm 1"); ~rad5bQuiet.(2);
		Radicles.postCapture = before;
		~rad5bPosted = posted.asArray;
	},
	check: {
		var clears = ~rad5bPosted.select{|line| line.beginsWith("Ndef('mod") and: { line.contains(".clear(") } };
		case
		{ ~rad5bVolMod.isNil } { "track 2's volume was not modulated: " ++ (ModMap.modNodes ? []).collect{|m| m[0..2] }.cs }
		{ Radicles.aZ.mixTrackNames.includes(\track1) } { "track 1 was not removed" }
		{ clears.notEmpty } { "modulators cleared with track 1: " ++ clears.cs }
		{ ~rad5bVolMod.source.isNil } { "track 2's modulator was cleared: " ++ ~rad5bVolMod.cs }
		{ true }
	},
	teardown: { File.delete(RadUnit.trackPresetPath('radtest_5b4mod')) },
	snapshot: false
);

// ---- Possibly an older fault: a modulated send cleared, another sender moves up ----
// Track 1 (vol1, modulated) and track 2 (vol2) sent to bus 1 (named by
// place, before piece 7). `snd t 1 1 0`
// takes the modulator off in a routine of its own, after the send is gone
// and track 2's level has moved to vol1: the late unmap set vol1 (found in
// the review of piece 4). Since piece 5 the send goes once its modulator is off.
~radTest.("send-level-kept-when-a-modulated-send-before-it-is-cleared",
	setup: ["start 2 1", "snd t 1 1 1 -6", "snd t 2 1 1 -9", "sndset t 1 1 sin"],
	cmds: [["snd t 1 1 0", 3]],
	check: {
		var level = Ndef('busIn1').get('volTrack2'), mods = (ModMap.modNodes ? []).select{|m| m[1] == Ndef('busIn1') };
		case
		{ level != -9 } { "track 2's send level (volTrack2): " ++ level.cs }
		{ mods.notEmpty } { "bus 1's input is still modulated: " ++ mods.collect{|m| m[0..2] }.cs }
		{ true }
	},
	snapshot: false
);

// ---- A load tells what it changed (Federico, 11 Dec 2026) ----
// A preset or session load sets solo and record arm on the strips' records;
// it tells its dependants as the commands do (changed(\strip, name, key)),
// so the mixer window shows it without being rebuilt (mixer-window.scd).
~radTest.("a-load-tells-solo-and-rec",
	setup: ["start 2 1", "solo t 1", "recen t 2"],
	code: {
		var az = Radicles.aZ, told = List.new, listener = {|obj, what ...args| told.add([what] ++ args) };
		az.writeTracksPreset('radtest_5b4'); 1.wait;
		["unsolo t 1", "recdis t 2", "solo b 1"].do{|cmd| Radicles.cW.callFunc(cmd); 1.wait };
		az.addDependant(listener);
		az.loadTracksPreset('radtest_5b4');
		6.wait;
		az.removeDependant(listener);
		~rad5bTold = told.asArray;
	},
	check: {
		var az = Radicles.aZ, told = ~rad5bTold.select{|item| item[0] == \strip }.collect(_.drop(1));
		var expected = [[\track1, \solo], [\bus1, \solo], [\track2, \rec]];
		case
		{ az.soloStates != [1, 0, 0, 0] or: { az.recStates != [0, 1, 0, 1] } } {
			"after the load: solo " ++ az.soloStates.cs ++ ", rec " ++ az.recStates.cs }
		// each strip whose solo or rec the load changed, once; no other
		{ expected.any{|item| told.count{|t| t == item } != 1 } or: { told.size != expected.size } } { "told: " ++ ~rad5bTold.cs }
		{ true }
	},
	teardown: { try { PresetFile.remove(\tracks, 'radtest_5b4', false, path: 0, post: false) } },
	snapshot: false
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
	snapshot: false
);

// The same with no wait at all: block 1 is removed in the moment after the
// start is given, before the start's routine runs. Block 4 plays and must
// be left as it is.
~radTest.("block-start-when-a-lower-block-is-removed-at-once",
	setup: ["start 4", "blk 4 sine"],
	code: {
		Block.play(3, \noise);
		Block.remove(1);
		~rad5bQuiet.(2);
	},
	check: {
		var keys = Block.ndefs.collect(_.key), live = {|n| Block.indexOfBlock(n) !? {|i| Block.liveBlocks[i] } };
		case
		{ keys != [\block2, \block3, \block4] } { "blocks: " ++ keys.cs }
		{ Ndef(\block3).source.isNil } { "block 3 has nothing in it" }
		{ live.(3).isNil or: { live.(3)[1] != \noise } } { "block 3 is not listed as noise: " ++ Block.liveBlocks.cs }
		{ live.(4).isNil or: { live.(4)[1] != \sine } or: { live.(4)[0] != \block4 } } {
			"block 4 is not listed as sine: " ++ Block.liveBlocks.cs }
		{ Block.blocks.collect(_[0]) != keys } { "Block.blocks: " ++ Block.blocks.cs }
		{ true }
	},
	snapshot: false
);

// Blocks removed out of number order: the numbers typed afterwards still
// mean the blocks they meant, and the lists still answer in number order.
~radTest.("blocks-removed-out-of-order-keep-their-numbers",
	setup: ["start 5", "blk 2 sine", "blk 4 sine"],
	code: {
		Radicles.cW.callFunc("blk rm 4");
		~rad5bQuiet.(2);
		Radicles.cW.callFunc("blk rm 1");
		~rad5bQuiet.(2);
		Radicles.cW.callFunc("blk 5 noise");
		~rad5bQuiet.(2);
		Radicles.cW.callFunc("blk stop 2");
		~rad5bQuiet.(2);
	},
	check: {
		var keys = Block.ndefs.collect(_.key), live = {|n| Block.indexOfBlock(n) !? {|i| Block.liveBlocks[i] } };
		case
		{ keys != [\block2, \block3, \block5] } { "blocks: " ++ keys.cs }
		{ Block.blocks.collect(_[0]) != keys } { "Block.blocks: " ++ Block.blocks.cs }
		{ Block.liveBlocks.size != keys.size } { "liveBlocks: " ++ Block.liveBlocks.cs }
		{ Ndef(\block5).source.isNil or: { live.(5).isNil } or: { live.(5)[1] != \noise } } {
			"block 5 is not playing noise: " ++ Block.liveBlocks.cs }
		{ Ndef(\block2).source.notNil } { "block 2 was not stopped" }
		{ Ndef(\block3).source.notNil or: { live.(3).notNil } } { "block 3 was started: " ++ Block.liveBlocks.cs }
		{ true }
	},
	snapshot: false
);

// `blk 5 sine` on a number that is not there yet makes block 5 and starts
// it; `blk add`, given in the same moment, takes the same number (5) and
// makes its block a moment later. The block made first is kept: the start
// still shows as playing on it, and block 5 is listed once.
~radTest.("block-add-while-the-same-number-is-made-and-started",
	setup: ["start 4"],
	code: {
		var made = false, before = Radicles.postCapture, t0;
		Radicles.postCapture = {|str, channel, source|
			//(its fade time posted: its record is put after one more sync)
			if(str.asString.contains("Ndef('block5').fadeTime"), { made = true });
			before.value(str, channel, source) };
		Block.play(5, \sine);
		t0 = Main.elapsedTime;
		//block 5 is being made: then blk add, which takes number 5 too
		while({ made.not and: { (Main.elapsedTime - t0) < 5 } }, { 0.001.wait });
		Radicles.postCapture = before;
		~rad5bAddMade = made;
		Block.add(1);
		~rad5bQuiet.(2);
	},
	check: {
		var keys = Block.ndefs.collect(_.key), live = {|n| Block.indexOfBlock(n) !? {|i| Block.liveBlocks[i] } };
		case
		{ ~rad5bAddMade.not } { "block 5 was not being made" }
		{ keys != [\block1, \block2, \block3, \block4, \block5] } { "blocks: " ++ keys.cs }
		{ Ndef(\block5).source.isNil } { "block 5 has nothing in it" }
		{ live.(5).isNil or: { live.(5)[1] != \sine } } { "block 5 is not listed as sine: " ++ Block.liveBlocks.cs }
		{ true }
	},
	snapshot: false
);

// ---- Piece 3: the engine tells what changed on a strip ----
// mute, solo and rec do the work themselves, window or no window, and then
// tell their dependants: changed(\strip, name, key). The mixer window is one
// (mixer-window.scd); here a listener stands in for it, with no window.

// type each command, wait until it is done; what each told and posted, and
// with what source
~rad5bTyped = {|cmds|
	var az = Radicles.aZ, told = List.new, posted = List.new, before = Radicles.postCapture, listener, result;
	listener = {|obj, what ...args| told.add([what] ++ args) };
	az.addDependant(listener);
	Radicles.postCapture = {|str, channel, source| posted.add([str, source]); before.value(str, channel, source) };
	result = cmds.collect{|cmd|
		told.clear; posted.clear;
		~rad5bType.(cmd); ~rad5bQuiet.(1);
		(cmd: cmd, told: told.asArray.copy, posted: posted.asArray.copy)
	};
	Radicles.postCapture = before;
	az.removeDependant(listener);
	result
};

~radTest.("strip-changes-are-told",
	setup: ["start 2 1"],
	code: {
		~rad5bResult = ~rad5bTyped.(["mute t 1", "solo b 1", "recen t 2",
			"unmute t 1", "unsolo b 1", "recdis t 2", "mute t 9", "solo m 1"]);
	},
	check: {
		var expected = [
			[[\strip, \track1, \mute]], [[\strip, \bus1, \solo]], [[\strip, \track2, \rec]],
			[[\strip, \track1, \mute]], [[\strip, \bus1, \solo]], [[\strip, \track2, \rec]],
			[], []  // no track 9; the master is not soloed: nothing changed, nobody told
		];
		var wrong = ~rad5bResult.detect{|r, i| r[\told] != expected[i] };
		var mutes = ~rad5bResult.collect{|r| r[\posted].select{|p| p[0].contains("set('mute'") } };
		case
		{ wrong.notNil } { "'" ++ wrong[\cmd] ++ "' told " ++ wrong[\told].cs }
		{ mutes.collect(_.size) != [1, 0, 0, 1, 0, 0, 0, 0] } { "mute lines posted: " ++ mutes.cs }
		{ mutes[0][0] != ["Ndef('track1').set('mute', 1);", \typed] } { "mute t 1 posted " ++ mutes[0].cs }
		{ Ndef(\track1).get(\mute) != 0 or: { Radicles.aZ.stripAt(\bus1, \solo) != 0 } or: { Radicles.aZ.stripAt(\track2, \rec) != 0 } } {
			"not back: mute " ++ Ndef(\track1).get(\mute) ++ ", solo " ++ Radicles.aZ.stripAt(\bus1, \solo) ++ ", rec " ++ Radicles.aZ.stripAt(\track2, \rec) }
		{ true }
	},
	snapshot: false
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
	snapshot: false, docCheck: false
);

// the engine does not make a send through the window's send menu
~radTest.("only-the-window-works-the-send-menu",
	check: {
		var found = ~rad5bSourceLines.({|code| code.contains("setBusIns.(") });
		found.isEmpty or: { "the send menu worked outside AssemblageGUI.sc: " ++ found.join("; ") }
	},
	snapshot: false, docCheck: false
);

// ---- Piece 5: a send is made by the engine, window or no window ----
// setSend always does the work itself (it used to choose in the window's
// send menu when the window was open) and then tells what changed:
// changed(\strip, name, \sends), once per command, for the strip whose sends
// or send levels it changed. The mixer window is one listener (it shows the
// send menus and knobs again); here a listener stands in for it.
~radTest.("send-changes-are-told",
	setup: ["start 2 1"],
	code: {
		~rad5bResult = ~rad5bTyped.(["snd t 1 1 1 -6", "snd t 1 1 1 -9", "snd t 2 1 1 -3", "snd t 1 1 0", "snd t 9 1 1 -6"]);
	},
	check: {
		var expected = [
			[[\strip, \track1, \sends]], [[\strip, \track1, \sends]], [[\strip, \track2, \sends]],
			[[\strip, \track1, \sends]],
			[]  // no track 9: nothing changed, nobody told
		];
		var told = ~rad5bResult.collect{|r| r[\told].select{|t| t[0] == \strip } };
		var wrong = told.detectIndex{|t, i| t != expected[i] };
		case
		{ wrong.notNil } { "'" ++ ~rad5bResult[wrong][\cmd] ++ "' told " ++ ~rad5bResult[wrong][\told].cs }
		{ Ndef(\busIn1).get(\volTrack2) != -3 } { "track 2's send level (volTrack2): " ++ Ndef(\busIn1).get(\volTrack2).cs }
		{ true }
	},
	snapshot: false
);

// ---- A send's modulator taken off by its number (review of piece 4) ----
// `unmod mod 1` (ModMap.unmapAt) takes the modulator off without the send's
// record knowing. With no modulator left, the next one made takes the same
// name (mod1): here track 2's volume. Removing track 1 then cleared it.
~radTest.("send-mod-unmapped-by-number-leaves-the-record",
	setup: ["start 2 1", "snd t 1 1 1 -6", ["sndset t 1 1 sin", 2]],
	code: {
		var az = Radicles.aZ, posted = List.new, before = Radicles.postCapture;
		~rad5bSendMod = az.findSndModNdef(\track, 1, 1);
		Radicles.cW.callFunc("unmod mod 1"); ~rad5bQuiet.(2);
		~rad5bAfterUnmod = az.findSndModNdef(\track, 1, 1);
		Radicles.cW.callFunc("vol t 2 sin"); ~rad5bQuiet.(2);
		~rad5bVolMod = (ModMap.modNodes ? []).detect{|m| m[1] == Ndef(\track2) } !? {|m| m[0] };
		Radicles.postCapture = {|str, channel, source| posted.add(str); before.value(str, channel, source) };
		Radicles.cW.callFunc("t rm 1"); ~rad5bQuiet.(2);
		Radicles.postCapture = before;
		~rad5bPosted = posted.asArray;
	},
	check: {
		var clears = ~rad5bPosted.select{|line| line.beginsWith("Ndef('mod") and: { line.contains(".clear(") } };
		case
		{ ~rad5bSendMod.isNil } { "the send was not modulated" }
		{ ~rad5bAfterUnmod.notNil } { "the send's record still has its modulator: " ++ ~rad5bAfterUnmod.cs }
		{ ~rad5bVolMod.isNil } { "track 2's volume was not modulated: " ++ (ModMap.modNodes ? []).collect{|m| m[0..2] }.cs }
		{ Radicles.aZ.mixTrackNames.includes(\track1) } { "track 1 was not removed" }
		{ clears.notEmpty } { "modulators cleared with track 1: " ++ clears.cs }
		{ ~rad5bVolMod.source.isNil } { "track 2's modulator was cleared: " ++ ~rad5bVolMod.cs }
		{ true }
	},
	snapshot: false
);

// the same for a modulator whose target has gone (ModMap.clearLooseMods,
// as clearing an effect's modulators runs it): the send's record forgets it
~radTest.("send-mod-cleared-as-loose-leaves-the-record",
	setup: ["start 2 1", "snd t 1 1 1 -6", ["sndset t 1 1 sin", 2]],
	code: {
		var az = Radicles.aZ, cond = Condition(false);
		~rad5bSendMod = az.findSndModNdef(\track, 1, 1);
		// the send's input goes from under its modulator, as a cleared Ndef would
		Ndef(\busIn1).source = nil;
		ModMap.clearLooseMods({ cond.test = true; cond.signal });
		Radicles.await(cond, "clearing the loose modulators");
		~rad5bQuiet.(1);
		~rad5bAfterLoose = az.findSndModNdef(\track, 1, 1);
	},
	check: {
		case
		{ ~rad5bSendMod.isNil } { "the send was not modulated" }
		{ (ModMap.modNodes ? []).any{|m| m[0] === ~rad5bSendMod } } { "the modulator is still mapped" }
		{ ~rad5bAfterLoose.notNil } { "the send's record still has its modulator: " ++ ~rad5bAfterLoose.cs }
		{ true }
	},
	snapshot: false, docCheck: false
);

// ---- A preset load tells the sends once (review of piece 5) ----
// The load takes every send off, then makes the preset's sends and sets
// their levels. It tells once per strip after taking them off, and once per
// strip after the levels are set (it told once per send, and before the
// levels: the window was rebuilt mid-load and its knobs showed the levels
// the sends were made with).
~radTest.("a-load-tells-the-sends-once",
	setup: ["start 2 2", "snd t 1 1 1 -6", "snd t 1 2 2 -9", "snd t 2 1 1 -12"],
	code: {
		var az = Radicles.aZ, events = List.new, before = Radicles.postCapture, listener;
		az.writeTracksPreset('radtest_5b5'); 1.wait;
		Radicles.cW.callFunc("snd t 1 1 1 -20"); 1.wait;
		listener = {|obj, what, name, key| if(what == \strip and: { key == \sends }, { events.add([\told, name]) }) };
		az.addDependant(listener);
		Radicles.postCapture = {|str, channel, source| events.add([\posted, str]); before.value(str, channel, source) };
		az.loadTracksPreset('radtest_5b5');
		~rad5bQuiet.(3);
		Radicles.postCapture = before;
		az.removeDependant(listener);
		~rad5bEvents = events.asArray;
	},
	check: {
		var told = ~rad5bEvents.select{|e| e[0] == \told }.collect(_[1]);
		var lastTold = ~rad5bEvents.indexOf(~rad5bEvents.reverse.detect{|e| e[0] == \told });
		var lastLevel = ~rad5bEvents.indexOf(~rad5bEvents.reverse.detect{|e| e[0] == \posted and: { e[1].beginsWith("Ndef('busIn") } and: { e[1].contains(".set(") } });
		case
		{ [\track1, \track2].any{|name| told.count{|t| t == name } != 2 } or: { told.size != 4 } } { "told: " ++ told.cs }
		{ lastLevel.isNil or: { lastTold.isNil } or: { lastTold < lastLevel } } {
			"told before the levels were set: " ++ ~rad5bEvents.cs }
		{ Ndef(\busIn1).get(\volTrack1) != -6 } { "track 1's send level: " ++ Ndef(\busIn1).get(\volTrack1).cs }
		{ true }
	},
	teardown: { try { PresetFile.remove(\tracks, 'radtest_5b5', false, path: 0, post: false) } },
	snapshot: false
);
