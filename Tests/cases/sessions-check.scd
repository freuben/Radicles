// Step 6 (sessions), piece 6: the check after load, and what is named as
// missing (docs/design/step6-sessions.md, "The design", 3 and 5). After a
// load the running system is read into a session, as save reads it, and
// compared with the file: "load gig1: loaded, all settings identical
// (7.4 s)", or the settings that differ, one line each
// ("load gig1: track1.nosuch: saved 3, not there now"). What this Mac does
// not have (a sound file, a library, a recording, a controller that is not
// connected) is named, and the rest still loads; what was left out is not
// counted again as a difference.
// Every pair of sessions.scd and sessions-step6.scd also checks that its
// load said "all settings identical" (~radAuditPair).
// Pairs: <name>-save builds and saves, <name>-load starts a fresh
// SuperCollider and loads. Run the whole case, in order.

(~radTestDir +/+ "fixtures/sessions-fingerprint.scd").load;

// the lines said (problems) and the notes of a load, from its own head on
~radChkSaid = {|name| ~radSaid.select{|line| line.beginsWith("load " ++ name ++ ": ") } };
~radChkNotes = {|name| ~radNotes.select{|line| line.beginsWith("load " ++ name ++ ": ") } };

// 1. A session that loads whole is said to be identical, and nothing differs.
~radAuditPair.("chksame", ["start 2 1", "blk 1 sine", "blkset 1 freq 330", ["lp 2 drums1", 3],
	"fx t 1 pch", "fxset t 1 1 pitchRatio 0.5", "vol t 2 -7", "pan t 1 0.25", "snd t 1 1 1 -6"],
	loadCheck: {
		var notes = ~radChkNotes.("radaudit_chksame");
		case
		{ notes.any{|line| line.beginsWith("load radaudit_chksame: loaded, all settings identical (") }.not } {
			"the load did not say that all settings are identical: " ++ notes.cs }
		{ ~radChkSaid.("radaudit_chksame").notEmpty } {
			"the load said: " ++ ~radChkSaid.("radaudit_chksame").cs }
		{ true }
	});

// 2. A session file changed by hand, in a way a load cannot bring back (a
// value a strip does not have): the check says exactly that difference, and
// nothing else.
~radTest.("chkedit-save",
	setup: ["start 2", "vol t 1 -6", ["save radaudit_chkedit", 2]],
	code: {
		var path = RadUnit.sessionPath(\radaudit_chkedit), text;
		text = File.exists(path).if({ File.readAllString(path) }, { "" });
		~radChkEditFound = (text.findAll("volume: -6") ? []).size;
		File.use(path, "w", {|file| file.write(text.replace("volume: -6", "nosuch: 3, volume: -6")) });
	},
	check: {
		var text = File.readAllString(RadUnit.sessionPath(\radaudit_chkedit));
		case
		{ ~radChkEditFound != 1 } { "the file holds volume: -6 " ++ ~radChkEditFound ++ " times, not once" }
		{ text.contains("nosuch: 3").not } { "the file was not changed" }
		{ true }
	},
	snapshot: false,
	teardown: { if(~radChkEditFound != 1, { ~radSessionClean.(["radaudit_chkedit"]) }) });
~radTest.("chkedit-load",
	setup: [["load radaudit_chkedit", 15]],
	check: {
		var said = ~radChkSaid.("radaudit_chkedit"), notes = ~radChkNotes.("radaudit_chkedit");
		~radChkLoaded = true;
		case
		{ said != ["load radaudit_chkedit: track1.nosuch: saved 3, not there now"] } {
			"the load said " ++ said.cs ++ ", not the one difference" }
		{ notes.any{|line| line.beginsWith("load radaudit_chkedit: loaded (") and: {
			line.contains("1 setting differs from the file") } }.not } {
			"the last line does not say that 1 setting differs: " ++ notes.cs }
		{ Ndef(\track1).get(\volume) != -6 } { "track1's volume is " ++ Ndef(\track1).get(\volume) }
		{ true }
	},
	snapshot: false,
	//(teardown also runs before setup: the session is removed only after the load)
	teardown: { if(~radChkLoaded == true, { ~radSessionClean.(["radaudit_chkedit"]) }) });

// 3. What this Mac does not have is named, and the rest loads: a sound file
// (block 2's), a library, a recording (@1's kept file), a controller that
// is not connected (no MIDI device: a stand-in says none is), a controller
// for a strip the session does not have, and another sample rate. Then the
// rest is identical: nothing is counted twice.
~radTest.("chkmiss-save",
	setup: ["start 2", "blk 1 sine", ["lp 2 drums1", 3], "fx t 1 pch", ["@ 2", 2], "vol t 2 midicc_(19)",
		["save radaudit_chkmiss", 3]],
	code: {
		var path = RadUnit.sessionPath(\radaudit_chkmiss), data, session, rec;
		data = File.exists(path).if({ RadLiteral.read(File.readAllString(path)) });
		session = data !? { data[\session] };
		~radChkMissMade = session.notNil and: { session[\blocks][\block2][\buffer].isKindOf(Dictionary) };
		if(~radChkMissMade, {
			session[\blocks][\block2][\buffer][\play] = \radtest_nofile;
			//(and in the session's list of buffers)
			session[\buffers].do{|form| if(form.isKindOf(Dictionary) and: { form[\play] == \drums1 }, {
				form[\play] = \radtest_nofile }) };
			session[\libraries] = session[\libraries] ++ ["RadtestNoLib"];
			rec = session[\buffers].detect{|form| form.isKindOf(Dictionary) and: { form[\rec] == 1 } };
			rec !? { rec[\file] = \radtest_norec };
			session[\controllers] = session[\controllers] ++ [(drives: \track9, control: \volume,
				type: \midicc, spec: [-inf, 6], extra: 20)];
			session[\made][\sampleRate] = 12345;
			~radChkMissMade = rec.notNil and: { RadUnit.writeSession(\radaudit_chkmiss, data).notNil };
		});
	},
	check: { ~radChkMissMade == true or: { "the session file could not be made" } },
	snapshot: false,
	teardown: { if(~radChkMissMade != true, { ~radSessionClean.(["radaudit_chkmiss"]) }) });
~radTest.("chkmiss-load",
	code: {
		RadUnit.sessionDevices = { (midi: false, hid: false) };
		Radicles.cW.callFunc("load radaudit_chkmiss");
		20.wait;
	},
	check: {
		var said = ~radChkSaid.("radaudit_chkmiss"), notes = ~radChkNotes.("radaudit_chkmiss"), sound;
		var has = {|lines, words| lines.any{|line| words.every{|word| line.contains(word) } } };
		~radChkLoaded = true;
		case
		{ has.(said, ["SoundFiles/Play/", "/radtest_nofile is not on this Mac", "block2"]).not } {
			"the sound file was not named: " ++ said.cs }
		{ has.(said, ["no library RadtestNoLib"]).not } { "the library was not named: " ++ said.cs }
		{ has.(said, ["recordings/radtest_norec.wav is not on this Mac"]).not } {
			"the recording was not named: " ++ said.cs }
		{ has.(said, ["drives track9 volume", "left out"]).not } {
			"the controller for a strip that is not there was not named: " ++ said.cs }
		{ has.(said, ["saved at 12345 Hz"]).not } { "the other sample rate was not said: " ++ said.cs }
		{ has.(notes, ["no MIDI controller is connected", "track2 volume"]).not } {
			"the controller that is not connected was not named: " ++ notes.cs }
		{ has.(said, ["differ", "saved "]) or: { has.(said, [": saved "]) } } {
			"what was left out was counted as a difference: " ++ said.cs }
		{ has.(notes, ["loaded, all settings identical except what was left out above ("]).not } {
			"the last line does not say the rest is identical: " ++ notes.cs }
		//(the rest loaded: block 1 plays on track 1 through its effect, the
		//fader of track 2 is mapped)
		{ (Radicles.aZ.filters ? []).size != 1 } { "the effect on track 1 did not come back" }
		{ (HIDMap.hidInfoArr ? []).size != 1 } { "the controller of track 2 did not come back" }
		{ (sound = ~radSound.(\track1)) != true } { sound }
		{ true }
	},
	snapshot: false,
	teardown: {
		RadUnit.sessionDevices = nil;
		if(~radChkLoaded == true, { ~radSessionClean.(["radaudit_chkmiss"]) });
	});

// 4. A controller mapped with its own mul (review of piece 6): the session
// keeps the range with mul applied, and the load maps it with mul 1. The
// check does not compare mul, add, min, val and warp, so a clean load is
// identical. (No command maps with mul: the mapping is made as code.)
~radTest.("chkmul-save",
	setup: ["start 2"],
	code: {
		"HIDMap.map(Ndef('track2'), 'volume', 'midicc', [-90, 6], 19, nil, 2);".radcode;
		1.wait;
		Radicles.cW.callFunc("save radaudit_chkmul");
		3.wait;
	},
	check: {
		var path = RadUnit.sessionPath(\radaudit_chkmul);
		var text = File.exists(path).if({ File.readAllString(path) }, { "" });
		~radChkMulSaved = text.contains("mul: 2");
		~radChkMulSaved or: { "the session does not keep the mapping's mul: " ++ text.keep(-400) }
	},
	snapshot: false,
	teardown: { if(~radChkMulSaved != true, { ~radSessionClean.(["radaudit_chkmul"]) }) });
~radTest.("chkmul-load",
	setup: [["load radaudit_chkmul", 15]],
	check: {
		var identical = ~radFpIdentical.("radaudit_chkmul");
		~radChkLoaded = true;
		case
		{ identical != true } { identical }
		{ (HIDMap.hidInfoArr ? []).size != 1 } { "the mapping did not come back" }
		{ true }
	},
	snapshot: false,
	teardown: { if(~radChkLoaded == true, { ~radSessionClean.(["radaudit_chkmul"]) }) });

// 5. A block that plays with PV_PlayBuf (looppv) reads its file from
// Play/scpv/<folder> (review of piece 6): a clean load is identical, and
// missing does not list the file. The test writes its own file there
// (a copy of drums1, named radtest_scpv1) and removes it at the end.
~radChkPvFile = { Radicles.filesPath +/+ "SoundFiles/Play/scpv/0/radtest_scpv1.wav" };
~radChkPvMake = {
	var path = ~radChkPvFile.();
	File.mkdir(path.dirname);
	if(File.exists(path).not, {
		("cp " ++ (Radicles.filesPath +/+ "SoundFiles/Play/0/drums1.wav").shellQuote ++ " " ++ path.shellQuote).systemCmd });
};
~radTest.("chkpv-save",
	setup: ["start 2"],
	code: {
		~radChkPvMake.();
		Radicles.cW.callFunc("blk 1 looppv radtest_scpv1");
		4.wait;
		Radicles.cW.callFunc("save radaudit_chkpv");
		3.wait;
	},
	check: {
		var path = RadUnit.sessionPath(\radaudit_chkpv);
		var text = File.exists(path).if({ File.readAllString(path) }, { "" });
		~radChkPvSaved = text.contains("radtest_scpv1") and: { text.contains("looppv") };
		~radChkPvSaved or: { "the session does not hold the looppv block and its file" }
	},
	snapshot: false,
	teardown: {
		if(~radChkPvSaved != true, {
			~radSessionClean.(["radaudit_chkpv"]);
			File.delete(~radChkPvFile.());
		})
	});
~radTest.("chkpv-load",
	code: {
		~radChkPvMake.();
		Radicles.cW.callFunc("load radaudit_chkpv");
		15.wait;
		~radChkPvMissing = Radicles.missingLines;
	},
	check: {
		var identical = ~radFpIdentical.("radaudit_chkpv");
		~radChkLoaded = true;
		case
		{ ~radChkNotes.("radaudit_chkpv").isEmpty } { "the session did not load" }
		{ identical != true } { identical }
		{ ~radChkPvMissing.any{|line| line.contains("radtest_scpv1") } } {
			"missing lists the scpv file: " ++ ~radChkPvMissing.cs }
		{ true }
	},
	snapshot: false,
	teardown: {
		if(~radChkLoaded == true, {
			~radSessionClean.(["radaudit_chkpv"]);
			File.delete(~radChkPvFile.());
		})
	});
