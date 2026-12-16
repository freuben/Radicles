// 5b, piece 7 (decided by Federico, 10 Dec 2026; docs/design/step5b-structure-by-name.md,
// question 1): a send's controls on its bus's input are named by the
// sender, not by its place among the bus's senders. Track 2's send to bus 1
// is Ndef('busIn1') volTrack2, lagTrack2, rampTrack2 (it was vol1 or vol2,
// whichever place track 2 had); a bus sending to a bus is volBus1. When a
// sender leaves, the others keep their names and levels: nothing is
// renumbered, and no line sets the other senders' levels again. Presets and
// sessions saved with the old names are read: the names are converted as
// they are read.

~radSbnSend = {|key, bus = 1| Ndef(("busIn" ++ bus).asSymbol).nodeMap.at(key) };

// type a command and keep the lines it posts
~radSbnPosted = {|cmd, wait = 3|
	var lines = List.new, before = Radicles.postCapture;
	Radicles.postCapture = {|str, channel, source| lines.add(str); before.value(str, channel, source) };
	Radicles.cW.callFunc(cmd);
	wait.wait;
	Radicles.postCapture = before;
	lines.asArray
};

// a send's controls are named by its sender, whatever its place on the bus
~radTest.("send-controls-named-by-sender",
	setup: ["start 3 1", "snd t 3 1 1 -6", "snd t 1 1 1 -12"],
	cmds: ["snd t 2 1 1 -20"],
	check: {
		var got = [\volTrack3, \volTrack1, \volTrack2].collect{|key| ~radSbnSend.(key) };
		case
		{ got != [-6, -12, -20] } { "levels by sender (track 3, 1, 2): " ++ got.cs }
		{ ~radSbnSend.(\vol1).notNil or: { ~radSbnSend.(\vol3).notNil } } {
			"a level by place: " ++ [~radSbnSend.(\vol1), ~radSbnSend.(\vol2), ~radSbnSend.(\vol3)].cs }
		{ (RadUnit.readSends(\track2) ? ())[\bus1] != (level: -20) } { "the document: " ++ RadUnit.readSends(\track2).cs }
		{ true }
	}
);

// a new sender joins: the senders already there are not set again
~radTest.("send-added-sets-only-its-own-level",
	setup: ["start 2 1", "snd t 1 1 1 -6"],
	code: { ~radSbnLines = ~radSbnPosted.("snd t 2 1 1 -12") },
	check: {
		var sets = ~radSbnLines.select{|line| line.contains("busIn1") and: { line.contains(".set(") } };
		case
		{ sets.any{|line| line.contains("Track1") or: { line.contains("vol1") } } } {
			"track 1's send was set again: " ++ sets.cs }
		{ ~radSbnSend.(\volTrack1) != -6 or: { ~radSbnSend.(\volTrack2) != -12 } } {
			"levels: " ++ [~radSbnSend.(\volTrack1), ~radSbnSend.(\volTrack2)].cs }
		{ true }
	}
);

// two senders, the first leaves: the second keeps its name, its level and
// its own time, and no line sets it (or anyone else) again
~radTest.("first-sender-leaves-the-others-keep-their-names",
	setup: ["start 3 1", ["snd t 1 1 1 -6", 2], ["snd t 2 1 1 -12", 2], ["snd t 3 1 1 -20", 2], "sndlag t 2 1 2"],
	code: { ~radSbnLines = ~radSbnPosted.("snd t 1 1 0") },
	check: {
		var sets = ~radSbnLines.select{|line| line.contains("busIn1") and: { line.contains("set(") } };
		case
		{ ~radSbnSend.(\volTrack2) != -12 or: { ~radSbnSend.(\volTrack3) != -20 } } {
			"levels of tracks 2 and 3: " ++ [~radSbnSend.(\volTrack2), ~radSbnSend.(\volTrack3)].cs }
		{ ~radSbnSend.(\lagTrack2) != 2 } { "track 2's own time: " ++ ~radSbnSend.(\lagTrack2).cs }
		{ sets.any{|line| line.contains("Track2") or: { line.contains("Track3") } or: { line.contains("vol1") } } } {
			"the other senders were set again: " ++ sets.cs }
		{ [\volTrack1, \lagTrack1, \rampTrack1].any{|key| ~radSbnSend.(key).notNil } } {
			"track 1's values stayed on the bus: " ++ [\volTrack1, \lagTrack1, \rampTrack1].collect{|key| ~radSbnSend.(key) }.cs }
		{ Ndef(\busIn1).controlKeys.includes(\volTrack1) } { "track 1 is still in the bus's function" }
		{ [\track2, \track3].collect{|name| (RadUnit.readSends(name) ? ())[\bus1] } != [(level: -12, lag: 2), (level: -20)] } {
			"the document: " ++ [\track2, \track3].collect{|name| RadUnit.readSends(name) }.cs }
		{ true }
	}
);

// a sender that left and comes back starts from the defaults (its old
// level and time are not kept on the bus)
~radTest.("sender-back-starts-from-the-defaults",
	setup: ["start 2 1", ["snd t 1 1 1 -6", 2], ["snd t 2 1 1 -12", 2], "sndlag t 1 1 3", ["snd t 1 1 0", 3]],
	cmds: [["snd t 1 1 1", 2]],
	check: {
		var lag = ~radSbnSend.(\lagTrack1);
		case
		{ lag.notNil and: { lag != 0.05 } } { "track 1 took its old sndlag back: " ++ lag }
		{ ~radSbnSend.(\volTrack2) != -12 } { "track 2's level: " ++ ~radSbnSend.(\volTrack2) }
		{ true }
	}
);

// a bus sending to a bus: volBus1
~radTest.("bus-send-named-by-the-bus",
	setup: ["start 2 2"],
	cmds: ["snd b 1 1 2 -9", "sndset b 1 1 -3"],
	check: {
		case
		{ ~radSbnSend.(\volBus1, 2) != -3 } { "bus 1's send to bus 2: " ++ ~radSbnSend.(\volBus1, 2).cs }
		{ ~radSbnSend.(\vol1, 2).notNil } { "a level by place: " ++ ~radSbnSend.(\vol1, 2) }
		{ true }
	}
);

// the mixer's send knob and sndlag find the send by its sender
~radTest.("send-knob-and-sndlag-by-sender",
	setup: ["start 3 1", "snd t 2 1 1 -6", "snd t 3 1 1 -12"],
	cmds: ["sndlag t 3 1 2", "sndset t 3 1 -15", "mixlag 0.5"],
	check: {
		case
		{ ~radSbnSend.(\volTrack3) != -15 } { "track 3's level: " ++ ~radSbnSend.(\volTrack3) }
		{ ~radSbnSend.(\volTrack2) != -6 } { "track 2's level: " ++ ~radSbnSend.(\volTrack2) }
		{ ~radSbnSend.(\lagTrack2) != 0.5 or: { ~radSbnSend.(\lagTrack3) != 0.5 } } {
			"mixlag on the sends: " ++ [~radSbnSend.(\lagTrack2), ~radSbnSend.(\lagTrack3)].cs }
		{ true }
	},
	teardown: { Radicles.mixLag = 0.05 }
);

// a modulated send is found by its sender; clearing an earlier send leaves
// it on the same control
~radTest.("send-mod-on-the-senders-control",
	setup: ["start 2 1", ["snd t 1 1 1 -6", 2], ["snd t 2 1 1 -12", 2], ["sndset t 2 1 sin", 2]],
	cmds: [["snd t 1 1 0", 3]],
	check: {
		var mods = (ModMap.modNodes ? []).select{|m| m[1] == Ndef('busIn1') };
		case
		{ mods.size != 1 or: { mods[0][2] != \volTrack2 } } { "the bus's modulators: " ++ mods.collect{|m| m[0..2] }.cs }
		{ Ndef(\busIn1).nodeMap.at(\volTrack2).isKindOf(NodeProxy).not } { "volTrack2: " ++ Ndef(\busIn1).nodeMap.at(\volTrack2).cs }
		{ true }
	},
	snapshot: false
);

// ---- presets and sessions saved with the names by place ----
// The old send settings, as `save` and the mixer presets wrote them before
// piece 7: the bus's senders in their order, and the bus input's values
// named by place. Track 3 joined bus 1 first (vol1, -6), then track 2 (vol2,
// -12, its own time 2).
~radSbnOldBuses = {
	[[[\busIn1, [Ndef(\track3), Ndef(\track2)]]],
		[[\vol1, -6, \lag1, 0.05, \vol2, -12, \lag2, 2]]]
};
~radSbnCheckOld = {
	case
	{ ~radSbnSend.(\volTrack3) != -6 } { "track 3's level: " ++ ~radSbnSend.(\volTrack3).cs }
	{ ~radSbnSend.(\volTrack2) != -12 } { "track 2's level: " ++ ~radSbnSend.(\volTrack2).cs }
	{ ~radSbnSend.(\lagTrack2) != 2 } { "track 2's own time: " ++ ~radSbnSend.(\lagTrack2).cs }
	{ [\vol1, \vol2, \lag1, \lag2].any{|key| ~radSbnSend.(key).notNil } } {
		"values by place on the bus: " ++ [\vol1, \vol2, \lag1, \lag2].collect{|key| ~radSbnSend.(key) }.cs }
	{ [\track3, \track2].collect{|name| (RadUnit.readSends(name) ? ())[\bus1] } != [(level: -6), (level: -12, lag: 2)] } {
		"the document: " ++ [\track3, \track2].collect{|name| RadUnit.readSends(name) }.cs }
	{ true }
};

// a mixer preset (writeTracksPreset) saved with the old names
~radTest.("old-mixer-preset-send-names-are-read",
	setup: ["start 3 1"],
	code: {
		var az = Radicles.aZ, data = az.prepWritePreset;
		data[2] = ~radSbnOldBuses.();
		PresetFile.write(\tracks, 'radtest_sbn_old', data, false, post: false);
		az.loadTracksPreset('radtest_sbn_old');
		8.wait;
	},
	check: { ~radSbnCheckOld.() },
	teardown: { try { PresetFile.remove(\tracks, 'radtest_sbn_old', false, path: 0, post: false) } },
	snapshot: false
);

// a session (`save`) saved with the old names, a controller mapped to a
// send's level among them, loaded in a fresh SuperCollider
~radTest.("old-session-send-names-save",
	setup: ["start 3 1", "snd t 3 1 1 -6", "snd t 2 1 1 -12", ["save radtest_sbn_session", 2]],
	code: {
		var data = PresetFile.read(\radicles, 'radtest_sbn_session');
		data[1][2] = ~radSbnOldBuses.();
		data[3] = [[[Ndef(\busIn1), \vol2, \osc, [-60, 0], ['/radtestsbn']]], data[3][1]];
		PresetFile.write(\radicles, 'radtest_sbn_session', data, false, path: 0, post: false);
		//an old session has no session folder: `load` reads a folder first
		//(step 6, piece 5), so the one `save` wrote is removed
		~radSessionFolderClean.('radtest_sbn_session');
		~radSbnSaved = true;
	},
	check: { ~radSbnSaved == true },
	teardown: { if(~radSbnSaved != true, {
		~radSessionClean.(['radtest_sbn_session']) }) },
	snapshot: false
);
~radTest.("old-session-send-names-load",
	setup: [["load radtest_sbn_session run", 15]],
	check: {
		var old = ~radSbnCheckOld.(), hids = (HIDMap.hidInfoArr ? []).select{|item| item[0] == Ndef(\busIn1) };
		~radSbnLoaded = true;
		case
		{ old != true } { old }
		{ hids.size != 1 or: { hids[0][1] != \volTrack2 } } { "the controller on the send: " ++ hids.collect(_.keep(2)).cs }
		{ true }
	},
	//(teardown also runs before setup: the session is removed only after the check)
	teardown: { if(~radSbnLoaded == true, {
		~radSessionClean.(['radtest_sbn_session']) }) },
	snapshot: false
);
