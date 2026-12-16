// Step 6 (sessions), piece 2: the global parts of a session in the document
// (docs/design/step6-sessions.md, "The design", 1). As for strip values,
// they are read from the running system when the document is read
// (RadUnit.refresh, RadUnit.fromSystem): no hook. Every test of the suite
// also runs the document check after each command, which now covers them.
// No snapshots: what matters is the document, not the code posted.

// the document as it is read now (a copy: RadDoc.current is not changed)
~radSdDoc = { RadUnit.refresh(RadDoc.current.copy) };

// tempo: bpm and whether the clock was made
~radTest.("global-tempo",
	setup: ["start 2"],
	cmds: ["clock", "bpm 80"],
	check: {
		var tempo = ~radSdDoc.().at(\tempo);
		(tempo == (bpm: 80, clock: true)) or: { "tempo: " ++ tempo.cs }
	},
	snapshot: false
);

// no clock made: the tempo says so
~radTest.("global-tempo-no-clock",
	setup: ["start 2"],
	check: {
		var tempo = ~radSdDoc.().at(\tempo);
		(tempo.notNil and: { tempo[\clock] == false }) or: { "tempo: " ++ tempo.cs }
	},
	snapshot: false
);

// the session's times: mixlag, ctllag, fxlag, blklag
~radTest.("global-times",
	setup: ["start 2"],
	cmds: ["mixlag 0.2", "ctllag 0.1", "fxlag 1", "blklag 2"],
	check: {
		var times = ~radSdDoc.().at(\times);
		(times == (mixLag: 0.2, ctlLag: 0.1, fxLag: 1, blkLag: 2)) or: { "times: " ++ times.cs }
	},
	snapshot: false
);

// the libraries selected (imp), Main first
~radTest.("global-libraries",
	setup: ["start 2"],
	cmds: ["imp [Main, MarkLib]"],
	check: {
		var libs = ~radSdDoc.().at(\libraries);
		(libs == ["Main", "MarkLib"]) or: { "libraries: " ++ libs.cs }
	},
	snapshot: false
);

// the order of the strips, by name (a gap is kept)
~radTest.("global-order",
	setup: ["start 3 1"],
	cmds: [["t rm 2", 3]],
	check: {
		var order = ~radSdDoc.().at(\order);
		(order == [\track1, \track3, \bus1, \master]) or: { "order: " ++ order.cs }
	},
	snapshot: false
);

// buffers: a sound file by name and Play folder, an @ buffer by size;
// never a buffer number or a path
~radTest.("global-buffers",
	setup: ["start 2"],
	cmds: [["lp 1 marilyn1", 3], ["@ 2", 2]],
	check: {
		var buffers = ~radSdDoc.().at(\buffers) ? [];
		case
		{ buffers.any{|b| b.isKindOf(Dictionary) and: { b[\play] == \marilyn1 } and: { b[\folder].isNumber } }.not } {
			"no sound file marilyn1: " ++ buffers.cs }
		{ buffers.any{|b| b.isKindOf(Dictionary) and: { b[\rec].notNil or: { b[\alloc].notNil } } }.not } {
			"no @ buffer: " ++ buffers.cs }
		{ buffers.cs.contains("/") } { "a path: " ++ buffers.cs }
		{ true }
	},
	snapshot: false
);

// a sound file keeps the Play folder it was read from: after `pl 1` the
// file read from folder 0 still says folder 0 (fix from the review)
~radTest.("global-buffers-folder",
	setup: ["start 2", ["lp 1 marilyn1", 3]],
	cmds: ["pl 1"],
	check: {
		var buffers = ~radSdDoc.().at(\buffers) ? [], file;
		file = buffers.detect{|b| b.isKindOf(Dictionary) and: { b[\play] == \marilyn1 } };
		case
		{ BStore.playFolder != 1 } { "pl 1 did not change the Play folder: " ++ BStore.playFolder }
		{ file.isNil } { "no sound file marilyn1: " ++ buffers.cs }
		{ file[\folder] != 0 } { "marilyn1 read from folder 0 says folder " ++ file[\folder].cs }
		{ true }
	},
	snapshot: false
);

// controllers: a fader mapped to a MIDI controller, by what it drives;
// a line that triggers a command
~radTest.("global-controllers",
	setup: ["start 2"],
	cmds: ["vol t 2 midicc_(19)", "(osc /radtestglobal <> fx t 1 pch)"],
	check: {
		var ctls = ~radSdDoc.().at(\controllers) ? [];
		case
		{ ctls.any{|c| c[\drives] == \track2 and: { c[\control] == \volume } and: { c[\type] == \midicc } }.not } {
			"no mapping of track2's volume: " ++ ctls.cs }
		{ ctls.any{|c| c[\command].notNil and: { c[\type] == \osc } }.not } {
			"no command line: " ++ ctls.cs }
		{ true }
	},
	teardown: { OSCdef.freeAll },
	snapshot: false
);

// record settings: the record inputs, none at the start; dirinrec sets them
~radTest.("global-record",
	setup: ["start 2 1"],
	code: {
		~radSdBefore = ~radSdDoc.().at(\record);
		Radicles.cW.callFunc("dirinrec [1]"); 1.wait;
		~radSdAfter = ~radSdDoc.().at(\record);
	},
	check: {
		case
		{ ~radSdBefore != () } { "record before dirinrec: " ++ ~radSdBefore.cs }
		{ ~radSdAfter != (inputs: ["Inputs 1-2"]) } { "record after dirinrec [1]: " ++ ~radSdAfter.cs }
		{ true }
	},
	snapshot: false
);

// the master's hardware outputs (mapouts)
~radTest.("global-master-outputs",
	setup: ["start 2"],
	cmds: [["mapouts [2,1]", 2]],
	check: {
		var outputs = ~radSdDoc.().at([\master, \outputs]);
		(outputs == [2, 1]) or: { "master outputs: " ++ outputs.cs }
	},
	snapshot: false
);

// the master's limiter: on at the start; off once taken away (no command
// does that: code)
~radTest.("global-master-limiter",
	setup: ["start 2"],
	code: {
		~radSdBefore = ~radSdDoc.().at([\master, \limiter]);
		Ndef('spaceMaster')[1] = nil; 1.wait;
		~radSdAfter = ~radSdDoc.().at([\master, \limiter]);
	},
	check: {
		([~radSdBefore, ~radSdAfter] == [1, 0]) or: { "limiter before, after: " ++ [~radSdBefore, ~radSdAfter].cs }
	},
	snapshot: false
);

// outputs as they are at the start: one to one
~radTest.("global-master-outputs-default",
	setup: ["start 2"],
	check: {
		var outputs = ~radSdDoc.().at([\master, \outputs]);
		(outputs == [1, 2]) or: { "master outputs: " ++ outputs.cs }
	},
	snapshot: false
);

// the call window: its text, and whether the mixer window is open
~radTest.("global-call-window",
	setup: ["start 2"],
	code: { Radicles.cW.text.string = "vol t 1 -3\n\"quoted\" \\ fx t 1 pch" },
	check: {
		var cw = ~radSdDoc.().at(\callWindow);
		case
		{ cw.isNil or: { cw[\text] != "vol t 1 -3\n\"quoted\" \\ fx t 1 pch" } } { "callWindow: " ++ cw.cs }
		{ [true, false].includes(cw[\mixer]).not } { "mixer window: " ++ cw[\mixer].cs }
		{ true }
	},
	snapshot: false
);

// made with: for the check after load, not applied. The version is the
// startup line's, without the folder
~radTest.("global-made",
	setup: ["start 2"],
	check: {
		var made = ~radSdDoc.().at(\made) ? (), line = Radicles.versionLine(Radicles.versionInfo, "/nowhere");
		case
		{ made[\radicles].isString.not or: { made[\radicles].isEmpty } } { "radicles: " ++ made[\radicles].cs }
		{ line != ("Radicles " ++ made[\radicles] ++ " · /nowhere") and: {
			line != ("Radicles " ++ made[\radicles] ++ " · /nowhere · edited") } } {
			"radicles: " ++ made[\radicles].cs ++ ", startup line: " ++ line }
		{ made[\radicles].contains(Platform.userHomeDir) or: { made[\radicles].contains("nowhere") } } { "a folder: " ++ made[\radicles] }
		{ made[\sampleRate].isNumber.not or: { made[\sampleRate] != Server.default.sampleRate } } { "sampleRate: " ++ made[\sampleRate].cs }
		{ made[\outputs] != Server.default.options.numOutputBusChannels } { "outputs: " ++ made[\outputs].cs }
		{ true }
	},
	snapshot: false
);

// the call window read outside the GUI's thread: no window is asked (that
// is only allowed on AppClock); the answer is the last one read there
~radTest.("global-call-window-off-appclock",
	setup: ["start 2"],
	code: {
		Radicles.cW.text.string = "first";
		~radSdDoc.();
		Radicles.cW.text.string = "second";
		~radSdOff = nil;
		Routine {
			try { ~radSdOff = RadUnit.fromSystem.at(\callWindow) } {|e| ~radSdOff = e.errorString };
		}.play(SystemClock);
		1.wait;
	},
	check: {
		case
		{ ~radSdOff.isKindOf(Dictionary).not } { "read off AppClock: " ++ ~radSdOff.cs }
		{ ~radSdOff[\text] != "first" } { "text read off AppClock: " ++ ~radSdOff[\text].cs }
		{ ~radSdDoc.().at([\callWindow, \text]) != "second" } { "text read on AppClock: " ++ ~radSdDoc.().at([\callWindow, \text]).cs }
		{ true }
	},
	snapshot: false
);

// whether the mixer window is open (windows: on the Mac)
~radTest.("global-mixer-window",
	setup: ["start 2"],
	code: {
		~radSdSeen = [~radSdDoc.().at([\callWindow, \mixer])];
		Radicles.cW.callFunc("mix"); 2.wait;
		~radSdSeen = ~radSdSeen.add(~radSdDoc.().at([\callWindow, \mixer]));
		Radicles.cW.callFunc("nomix"); 2.wait;
		~radSdSeen = ~radSdSeen.add(~radSdDoc.().at([\callWindow, \mixer]));
	},
	check: { (~radSdSeen == [false, true, false]) or: { "mixer window closed, open, closed: " ++ ~radSdSeen.cs } },
	gui: true,
	snapshot: false
);

// the global parts are read without a mixer too (before start)
~radTest.("global-no-mixer",
	check: {
		var doc = RadUnit.fromSystem;
		case
		{ doc.at(\times).isNil } { "no times: " ++ doc.data.cs }
		{ doc.at(\libraries).isNil } { "no libraries: " ++ doc.data.cs }
		{ doc.at(\tempo).isNil } { "no tempo: " ++ doc.data.cs }
		{ RadUnit.check.notEmpty } { "check: " ++ RadUnit.check.collect(_[\address]).cs }
		{ true }
	},
	snapshot: false
);

// the document check covers the global parts: a document whose global parts
// differ from the running system gives exactly those differences
~radTest.("global-check-differences",
	setup: ["start 2", "clock", "bpm 80", "mixlag 0.2", ["mapouts [2,1]", 2]],
	check: {
		var doc = ~radSdDoc.(), diff, addresses;
		(doc.data[\tempo] ? ())[\bpm] = 90;
		(doc.data[\times] ? ())[\mixLag] = 1;
		doc.data[\libraries] = (doc.data[\libraries] ? []) ++ ["NoSuchLib"];
		(doc.at(\master) ? ())[\outputs] = [1, 2];
		diff = RadDoc.diff(doc, RadUnit.fromSystem);
		addresses = diff.collect(_[\address]).asSet;
		case
		{ addresses != Set["tempo.bpm", "times.mixLag", "libraries", "master.outputs.0", "master.outputs.1"] } {
			"differences: " ++ diff.collect{|d| [d[\address], d[\old], d[\new]] }.cs }
		{ (diff.detect{|d| d[\address] == "tempo.bpm" } ? ())[\new] != 80 } { "tempo.bpm now: " ++ diff.cs }
		{ RadUnit.check.notEmpty } { "check: " ++ RadUnit.check.collect(_[\address]).cs }
		{ true }
	},
	snapshot: false
);

// a document with the global parts writes as code and reads back the same
~radTest.("global-document-file",
	setup: ["start 2 1", "clock", "bpm 80", "imp [Main, MarkLib]", ["lp 1 marilyn1", 3],
		"vol t 2 midicc_(19)", "(osc /radtestglobal <> fx t 1 pch)", "dirinrec [1]", ["mapouts [2,1]", 2]],
	code: { Radicles.cW.text.string = "vol t 1 -3\n\"quoted\" \\ fx t 1 pch" },
	check: {
		var doc = ~radSdDoc.(), path = "/tmp/radtest_doc/globals.scd", back;
		doc.write(path);
		back = RadDoc.read(path);
		File.delete(path);
		case
		{ back.isNil } { "not read" }
		{ RadDoc.diff(doc, back).notEmpty } { "differences: " ++ RadDoc.diff(doc, back).collect(_[\address]).cs }
		{ [\made, \order, \libraries, \tempo, \times, \buffers, \controllers, \record, \callWindow].reject{|k| doc.at(k).notNil }.notEmpty } {
			"missing: " ++ [\made, \order, \libraries, \tempo, \times, \buffers, \controllers, \record, \callWindow].reject{|k| doc.at(k).notNil }.cs }
		{ true }
	},
	teardown: { OSCdef.freeAll },
	snapshot: false
);
