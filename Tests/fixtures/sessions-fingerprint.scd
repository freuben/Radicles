// The session fingerprint and the save/load pair, shared by
// cases/sessions.scd and cases/sessions-step6.scd (loaded by both).
// The fingerprint is read from the Ndefs and Radicles' lists, never from the
// document (step 6 note, "The check after load": the tests do not rely on it).

~radAuditDir = "/tmp/radaudit";
File.mkdir(~radAuditDir);

// A description of the running session, as key -> string.
~radFp = {
	var fp = (), az = Radicles.aZ, ndefs;
	var str = {|x| x.cs.replace(" ", "") };
	// a modulator as what it is (its code and settings), not its number
	var modDesc = {|proxy| "mod(" ++ proxy.source.cs.replace(" ", "").keep(80) ++ "," ++
		proxy.controlKeysValues.collect{|v| if(v.isNumber, { v.round(0.0001) }, { v }) }.cs ++ ")" };
	// a bus input's controls are named by sender (5b piece 7): their order is
	// the order the senders joined, which a load need not keep
	var busSort = {|pairs, key| if(key.asString.beginsWith("busIn"), { pairs.sort{|a, b| a[0].asString <= b[0].asString } }, { pairs }) };
	if(az.notNil, {
		fp[\tracks] = str.(az.mixTrackNames);
		fp[\channels] = str.(az.mixTrackNdefs.collect{|n| [n.key, n.numChannels] });
		fp[\filters] = str.(az.filters);
		fp[\muteStates] = str.(az.muteStates);
		fp[\soloStates] = str.(try { az.soloStates });
		fp[\recStates] = str.(try { az.recStates });
		// outputs (step 6 piece 1): where each strip goes (master or not) and
		// the master's hardware outputs (mapouts), with the code of the Ndef
		// that routes them
		fp[\outputs] = str.(try { [az.outputSettings, az.mastOutArr] });
		fp[\masterOut] = str.(try { Ndef.dictFor(Server.default).envir[\masterOut] !? {|n| n.source } });
		// the record inputs (step 6 piece 1)
		fp[\recInputs] = str.(try { az.recInputArr });
	}, { fp[\assemblage] = "nil" });
	ndefs = Ndef.dictFor(Server.default).envir;
	// every Ndef that exists, whether it has a source and its control values
	ndefs.keys.asArray.sort.do{|k|
		var n = ndefs[k];
		// masterOut only routes the outputs (load builds it; its code is in
		// fp[\masterOut]); the master's limiter (wet1 on spaceMaster) has its
		// own test in sessions.scd
		// modulators are compared through what they drive (their numbers can
		// change on load), see modDesc
		// an Ndef that is only a name is nothing in the session (step 6
		// piece 5): one that was cleared (a removed strip's or block's stays in
		// the list of Ndefs), or one that was only asked for (`@` asks for
		// the metronome's clock). It has no bus, no source and no values. A
		// block that plays nothing is not one of these: it has its bus.
		// a recording block (recblock1) is kept by its channels only: a
		// session never starts a recording (step 6 piece 7a: the recording
		// comes back in its @ buffer)
		if(k.asString.beginsWith("recblock"), {
			fp[("ndef_" ++ k).asSymbol] = str.([n.numChannels]);
		}, {
		if(k != \masterOut and: { k.asString.beginsWith("mod").not } and: {
			(n.isNeutral and: { n.source.isNil } and: { n.controlKeysValues.isEmpty }).not }, {
		fp[("ndef_" ++ k).asSymbol] = str.([
			n.source.notNil,
			busSort.(n.controlKeysValues.collect{|v|
				case
				{ v.isNumber } { v.round(0.0001) }
				{ v.isKindOf(NodeProxy) } { modDesc.(v) }
				{ v }
			}
				.clump(2).reject{|kv| k == \spaceMaster and: { kv[0] == \wet1 } }, k).flatten
		]);
		});
		});
	};
	fp[\liveBlocks] = str.(Block.liveBlocks);
	fp[\bstoreIDs] = str.(try { BStore.bstoreIDs });
	fp[\hidInfo] = str.(try { HIDMap.hidInfoArr.collect{|i| i.keep(5) } });
	fp[\hidCmds] = str.(try { HIDMap.hidCmds });
	fp[\ctlLag] = str.(Radicles.ctlLag);
	fp[\mixLag] = str.(Radicles.mixLag);
	fp[\bpm] = str.(try { Radicles.bpm });
	fp[\libs] = str.(try { Radicles.excludeLibs });
	fp[\callWindow] = str.(try { Radicles.cW.text.string });
	fp
};

~radFpSave = {|name|
	var f = File(~radAuditDir +/+ name ++ ".fp", "w");
	f.write(~radFp.().asCompileString); f.close;
	true
};

// Compare with the saved fingerprint: true, or a list of differences.
~radFpCompare = {|name|
	var path = ~radAuditDir +/+ name ++ ".fp", saved, now, diffs = [];
	if(File.exists(path).not, {
		"no fingerprint saved for " ++ name ++ ": run the -save test first"
	}, {
		saved = File.readAllString(path).interpret;
		now = ~radFp.();
		(saved.keys ++ now.keys).asArray.asSet.asArray.sort.do{|k|
			if(saved[k] != now[k], {
				diffs = diffs.add(k ++ "\n      saved:  " ++ (saved[k] ? "(missing)").keep(220)
					++ "\n      loaded: " ++ (now[k] ? "(missing)").keep(220));
			});
		};
		(diffs.isEmpty) or: { diffs.size.asString ++ " differences:\n    " ++ diffs.join("\n    ") }
	})
};

// The check after a load (step 6 piece 6): a session folder that loaded
// says "loaded, all settings identical", and no setting differs. True, or
// what was said instead. (A load of an old session, with no folder, says
// no such line: nothing to check.)
~radFpIdentical = {|preset|
	var head = "load " ++ preset ++ ": ", loaded, differ;
	loaded = ~radNotes.select{|line| line.beginsWith(head ++ "loaded") };
	differ = ~radSaid.select{|line| line.beginsWith(head) };
	case
	{ loaded.isEmpty } { true }
	{ loaded.any{|line| line.beginsWith(head ++ "loaded, all settings identical (") }.not or: {
		differ.notEmpty } } {
		"the check after the load: " ++ (loaded ++ differ).join(" | ") }
	{ true }
};

// A pair: <name>-save builds and saves, <name>-load starts fresh and loads.
// loadCheck (optional): a function run after the fingerprints are the same,
// in the check's routine (it may wait); true or a String, like a check.
// cleanup (optional): a function run at the end of both tests, before the
// server quits (to stop a pattern: a note sent while it quits is an error).
~radAuditPair = {|name, build, loadCmds, known, loadCheck, cleanup|
	var preset = ("radaudit_" ++ name);
	// teardown runs before setup (removes the previous run's preset, so `save`
	// does not ask to overwrite) and after the check (keeps it for -load)
	~radTest.(name ++ "-save",
		setup: build ++ [["save " ++ preset, 2]],
		check: { ~radAuditSaved = true; ~radFpSave.(name) },
		teardown: {
			cleanup.value;
			if(~radAuditSaved != true, {
			try { PresetFile.remove(\radicles, preset.asSymbol, false, path: 0, post: false) };
			//(and its session folder, piece 4: else save asks before replacing it)
			~radSessionFolderClean.(preset);
		}) });
	~radTest.(name ++ "-load",
		setup: loadCmds ? [["load " ++ preset ++ " run", 15]],
		check: {
			var same = ~radFpCompare.(name), identical = ~radFpIdentical.(preset);
			case
			{ same != true } { same }
			{ identical != true } { identical }
			{ loadCheck.notNil } { loadCheck.value }
			{ true }
		},
		teardown: cleanup,
		known: known);
};
