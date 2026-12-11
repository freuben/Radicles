// Planes prototype (branch explore/planes, 11 Dec 2026; brief in
// explore/planes/BRIEF.md, note in explore/planes/NOTE.md). Never merged.
// The code each command posts, and the planes' buses taking values.

// a plane's values now (its bus), or nil when it has none
~radPlVals = {|key, n| Ndef(key).bus !? {|bus| bus.getnSynchronous(n) } };
// a block's argument: what its node map holds
~radPlArg = {|key, param| Ndef(key).nodeMap.at(param) };
// a playing plane's Tdef would go on setting its Ndef while the test's
// server quits ("/n_set Node not found"): stop them after each test, and
// wait for a set already sent (it is timed a server latency ahead)
~radPlStop = { Tdef(\dpl1).stop; Tdef(\gpl1).stop; if(thisThread.isKindOf(Routine), { 0.5.wait }) };

// DPlane: the tune plays on the clock; its values are a note of the tune
~radTest.("dpl-midi",
	setup: ["start 2"],
	cmds: [["dpl 1 midi tune", 3]],
	check: {
		var vals = ~radPlVals.(\dpl1, 3);
		case
		{ Plane.at(\dpl1).isNil } { "no dpl1 in Plane.all" }
		{ Tdef(\dpl1).isPlaying.not } { "Tdef('dpl1') is not playing" }
		{ vals.isNil } { "Ndef('dpl1') has no bus" }
		{ [55, 57, 59, 60, 62, 64, 65, 67, 69, 71, 72].includes(vals[0].round.asInteger).not } { "pitch is not a note of the tune: " ++ vals.cs }
		{ vals[1] <= 0 } { "vel is 0 (no note playing yet?): " ++ vals.cs }
		{ vals[2] <= 0 } { "dur is 0: " ++ vals.cs }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// a sine block follows the DPlane through the mapping file miditofreq:
// freq from pitch, mul from vel, glided by dur
~radTest.("dpl-map-file",
	setup: ["start 2", "blk 1 sine", ["dpl 1 midi tune", 1]],
	cmds: [["plmap dpl1 block1 miditofreq", 2]],
	check: {
		var freq = ~radPlVals.(\dpl1_block1_freq, 1), sound;
		case
		{ ~radPlArg.(\block1, \freq) != Ndef(\dpl1_block1_freq) } { "block1's freq is not mapped: " ++ ~radPlArg.(\block1, \freq).cs }
		{ ~radPlArg.(\block1, \mul) != Ndef(\dpl1_block1_mul) } { "block1's mul is not mapped: " ++ ~radPlArg.(\block1, \mul).cs }
		{ freq.isNil or: { freq[0] < 190 } or: { freq[0] > 530 } } { "the freq followed is not the tune's: " ++ freq.cs }
		{ (sound = ~radSound.(\block1)) != true } { sound }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// a stopped DPlane keeps its values
~radTest.("dpl-stop",
	setup: ["start 2", ["dpl 1 midi tune", 2]],
	cmds: ["dpl 1 stop"],
	code: { ~radPlBefore = ~radPlVals.(\dpl1, 3); 2.5.wait; ~radPlAfter = ~radPlVals.(\dpl1, 3) },
	check: {
		case
		{ Tdef(\dpl1).isPlaying } { "Tdef('dpl1') still plays" }
		{ ~radPlBefore != ~radPlAfter } { "the values changed after stop: " ++ [~radPlBefore, ~radPlAfter].cs }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// GPlane: random values at a rate, between 0 and 1, changing
~radTest.("gpl-rand",
	setup: ["start 2"],
	cmds: [["gpl 1 rand 8", 1.5]],
	code: { ~radPlSeen = 10.collect{ var v = ~radPlVals.(\gpl1, 1); 0.13.wait; v[0] } },
	check: {
		case
		{ ~radPlSeen.any{|v| v < 0 or: { v > 1 } } } { "values outside 0-1: " ++ ~radPlSeen.cs }
		{ ~radPlSeen.asSet.size < 3 } { "the values do not change: " ++ ~radPlSeen.cs }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// GPlane chosen by weight from the data file weights1: only its values
~radTest.("gpl-weights",
	setup: ["start 2"],
	cmds: [["gpl 1 rand weights1 8", 1.5]],
	code: { ~radPlSeen = 10.collect{ var v = ~radPlVals.(\gpl1, 1); 0.13.wait; v[0] } },
	check: {
		case
		{ ~radPlSeen.any{|v| [0, 0.25, 0.5, 0.75, 1].any{|w| w == v }.not } } { "values not in weights1: " ++ ~radPlSeen.cs }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// the quick form: block1's mul follows gpl1's val as it is (fixed1 always
// gives 0.5)
~radTest.("plmap-quick",
	setup: ["start 2", "blk 1 sine", ["gpl 1 rand fixed1", 1.5]],
	cmds: [["plmap gpl1 block1 val mul", 1]],
	check: {
		var val = ~radPlVals.(\gpl1_block1_mul, 1);
		case
		{ ~radPlArg.(\block1, \mul) != Ndef(\gpl1_block1_mul) } { "block1's mul is not mapped: " ++ ~radPlArg.(\block1, \mul).cs }
		{ val.isNil or: { val[0] != 0.5 } } { "the mul followed is not 0.5: " ++ val.cs }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// plunmap: the block keeps its last value, the mapping goes
~radTest.("plunmap-keeps",
	setup: ["start 2", "blk 1 sine", ["gpl 1 rand fixed1", 1.5], ["plmap gpl1 block1 val mul", 1]],
	cmds: [["plunmap gpl1 block1", 1]],
	check: {
		case
		{ ~radPlArg.(\block1, \mul) != 0.5 } { "block1's mul is not 0.5: " ++ ~radPlArg.(\block1, \mul).cs }
		{ Plane.maps.notEmpty } { "mappings left: " ++ Plane.maps.cs }
		{ Ndef(\gpl1_block1_mul).source.notNil } { "the mapping's Ndef is still there" }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// a second mapping of the same argument replaces the first
~radTest.("plmap-replaces",
	setup: ["start 2", "blk 1 sine", ["gpl 1 rand fixed1", 1], ["dpl 1 midi tune", 1], ["plmap dpl1 block1 pitch freq", 1]],
	cmds: [["plmap gpl1 block1 randtofreq", 1]],
	check: {
		case
		{ ~radPlArg.(\block1, \freq) != Ndef(\gpl1_block1_freq) } { "block1's freq: " ++ ~radPlArg.(\block1, \freq).cs }
		{ Plane.maps.size != 1 } { "mappings: " ++ Plane.maps.cs }
		{ Ndef(\dpl1_block1_freq).source.notNil } { "the old mapping's Ndef is still there" }
		{ true }
	},
	noWarnings: true,
	teardown: ~radPlStop
);

// what is wrong is said: no such plane, value or argument
~radTest.("plmap-wrong",
	setup: ["start 2", "blk 1 sine", ["gpl 1 rand", 1]],
	cmds: ["plmap gpl9 block1 val freq", "plmap gpl1 block1 pitch freq", "plmap gpl1 block1 val amp", "plmap gpl1 block7 val freq", "plunmap gpl1 block1"],
	check: { Plane.maps.isEmpty or: { "mappings: " ++ Plane.maps.cs } },
	teardown: ~radPlStop
);

// APlane: pitch and amplitude of track 2 (marilyn1; in the cloud a 220 Hz tone)
~radTest.("apl-track",
	setup: ["start 2", ["lp 2 marilyn1", 2]],
	cmds: [["apl 1 pch track2", 2]],
	check: {
		var vals = ~radPlVals.(\apl1, 3);
		case
		{ vals.isNil } { "Ndef('apl1') has no bus" }
		{ vals[1] <= 0.001 } { "no amplitude: " ++ vals.cs }
		{ vals[0] < 50 or: { vals[0] > 2000 } } { "freq out of range: " ++ vals.cs }
		{ (vals[2] == 0 or: { vals[2] == 1 }).not } { "found is not 0 or 1: " ++ vals.cs }
		{ true }
	},
	noWarnings: true
);

// a sine block follows the APlane through pitchtofreq; stop keeps the values
~radTest.("apl-map-and-stop",
	setup: ["start 2", "blk 1 sine", ["lp 2 marilyn1", 2], ["apl 1 pch track2", 1]],
	cmds: [["plmap apl1 block1 pitchtofreq", 1.5], "apl 1 stop"],
	code: { ~radPlBefore = ~radPlVals.(\apl1, 3); 1.wait; ~radPlAfter = ~radPlVals.(\apl1, 3) },
	check: {
		var freq = ~radPlVals.(\apl1_block1_freq, 1), sound;
		case
		{ ~radPlArg.(\block1, \freq) != Ndef(\apl1_block1_freq) } { "block1's freq is not mapped: " ++ ~radPlArg.(\block1, \freq).cs }
		{ freq.isNil or: { freq[0] < 50 } or: { freq[0] > 2000 } } { "the freq followed: " ++ freq.cs }
		{ Ndef(\apl1).paused.not } { "Ndef('apl1') is not paused" }
		{ ~radPlBefore != ~radPlAfter } { "the values changed after stop: " ++ [~radPlBefore, ~radPlAfter].cs }
		{ (sound = ~radSound.(\block1)) != true } { sound }
		{ true }
	},
	noWarnings: true
);

// the planes window shows the planes (needs windows: on the Mac)
~radTest.("plwin",
	setup: ["start 2", ["dpl 1 midi tune", 1], ["gpl 1 rand", 1]],
	cmds: [["plwin", 1]],
	check: { Window.allWindows.any{|w| w.name == "Planes" } or: { "no Planes window" } },
	teardown: { ~radPlStop.value; defer { Window.allWindows.do{|w| if(w.name == "Planes", { w.close }) } } },
	gui: true,
	noWarnings: true
);
