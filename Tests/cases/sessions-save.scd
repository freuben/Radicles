// Step 6 (sessions), piece 4: `save name` also writes the session folder
// Settings/Sessions/<name>/session.scd (docs/design/step6-sessions.md, "The
// design", 2): the whole document, in the readable form of presets, read
// back as data only (the file is never run), written to a temporary file
// and then moved into place. `load` with no name lists both kinds: the
// session folders and the old sessions (Settings/Presets/Radicles.scd).
// Loading from the new file is piece 5: `load name` still loads the old
// entry, which `save` still writes.

// the session file's text as a snapshot: what changes with the day, the Mac
// or the version (the date, Radicles' version, the sample rate, the number
// of outputs) is masked, after checking that it is there
~radSsMask = {|text|
	var lines = text.split($\n), first = lines[0] ? "";
	var head = "^// Radicles session · format 1 · saved [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2} · Radicles .+ · [0-9]+ Hz$";
	if(head.matchRegexp(first), {
		lines[0] = "// Radicles session · format 1 · saved <date> · Radicles <version> · <rate> Hz" });
	lines = lines.collect{|line|
		var out = line;
		[["radicles: \"[^\"]*\"", "radicles: \"<version>\""], ["sampleRate: [0-9.]+", "sampleRate: <rate>"],
			["outputs: [0-9]+", "outputs: <outputs>"]].do{|pair|
			out.findRegexp(pair[0]).do{|m| out = out.replace(m[1], pair[1]) };
		};
		out
	};
	lines
};
// post the masked text into the snapshot, line by line
~radSsPost = {|path|
	var text = File.exists(path).if({ File.readAllString(path) }, { "(no file)" });
	~radSsMask.(text).do{|line| if(line.notEmpty, { Radicles.postCapture.value(line, \radpost) }) };
};
~radSsPath = {|name| Radicles.filesPath +/+ "Settings" +/+ "Sessions" +/+ name +/+ "session.scd" };

// 1. The file is the snapshot: the strips with their chain, values and
// sends, a block, the times; the header and made with what was saved with.
~radTest.("session-save-file",
	setup: ["start 2 1", "blk 1 sine", "blkset 1 freq 330", "fx t 1 pch", "fxset t 1 1 pitchRatio 0.5",
		"vol t 1 -6", "pan t 1 -0.3", "snd t 1 1 1 -9", "mixlag 0.2"],
	cmds: [["save radtest_session", 2]],
	code: { ~radSsPost.(~radSsPath.("radtest_session")) },
	check: {
		var path = ~radSsPath.("radtest_session"), text, session, first;
		text = File.exists(path).if({ File.readAllString(path) }, { "" });
		first = text.split($\n)[0] ? "";
		session = RadUnit.readSession('radtest_session');
		case
		{ text.isEmpty } { "no session file" }
		{ ~radSsMask.(first)[0] != "// Radicles session · format 1 · saved <date> · Radicles <version> · <rate> Hz" } {
			"header: " ++ first }
		{ File.exists(path ++ ".tmp") } { "the temporary file was left" }
		{ session.isNil } { "the file does not read back" }
		{ (session[\strips] ? ())[\track1].isNil or: { session[\strips][\track1][\volume] != -6 } } {
			"track1: " ++ (session[\strips] ? ())[\track1].cs }
		{ (session[\blocks] ? ())[\block1].isNil } { "blocks: " ++ session[\blocks].cs }
		{ (session[\times] ? ())[\mixLag] != 0.2 } { "times: " ++ session[\times].cs }
		{ session[\made].isNil or: { session[\made][\radicles].isString.not } } { "made: " ++ session[\made].cs }
		//(the old entry is still written: load reads it until piece 5)
		{ PresetFile.read(\radicles, 'radtest_session').isNil } { "the old session entry was not written" }
		{ text.contains(Radicles.filesPath) } { "a path in the file" }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session']) }
);

// 2. It reads back as data only: a session file with code in it is not run.
~radTest.("session-read-data-only",
	setup: ["start 2"],
	code: {
		var path = ~radSsPath.("radtest_session_code");
		~radSsRan = nil;
		File.mkdir(path.dirname);
		File.use(path, "w", {|f| f.write(
			"// Radicles session · format 1\n(format: 1, type: \\session, session: (made: { ~radSsRan = true; 1 }.value, order: [\\track1]))\n") });
		~radSsRead = RadUnit.readSession('radtest_session_code');
		~radSsReadMissing = RadUnit.readSession('radtest_session_none');
	},
	check: {
		case
		{ ~radSsRan == true } { "the file's code was run" }
		{ ~radSsRead.notNil } { "a file with code was read: " ++ ~radSsRead.cs }
		{ ~radSsReadMissing.notNil } { "a missing session was read" }
		{ ~radSaid.any{|s| s.contains("radtest_session_code") }.not } { "not said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session_code']) },
	snapshot: false
);

// 3. The safe write: when the write fails, the old file stays whole and
// nothing is left half written. (A folder in the temporary file's place
// makes the write fail, as a full disk would.)
~radTest.("session-safe-write",
	setup: ["start 2", "vol t 1 -6"],
	code: {
		var path = ~radSsPath.("radtest_session_safe");
		~radSsFirst = RadUnit.writeSession('radtest_session_safe', RadUnit.sessionData);
		~radSsBefore = File.exists(path).if({ File.readAllString(path) }, { "" });
		Radicles.cW.callFunc("vol t 1 -12");
		1.wait;
		File.mkdir(path ++ ".tmp");
		~radSsSecond = RadUnit.writeSession('radtest_session_safe', RadUnit.sessionData);
		~radSsAfter = File.exists(path).if({ File.readAllString(path) }, { "" });
		("rm -rf " ++ (path ++ ".tmp").shellQuote).systemCmd;
		~radSsThird = RadUnit.writeSession('radtest_session_safe', RadUnit.sessionData);
		~radSsLast = RadUnit.readSession('radtest_session_safe');
	},
	check: {
		case
		{ ~radSsFirst.isNil } { "the first write failed" }
		{ ~radSsBefore.isEmpty } { "no file after the first write" }
		{ ~radSsSecond.notNil } { "the failed write said it wrote" }
		{ ~radSsAfter != ~radSsBefore } { "the old file changed when the write failed" }
		{ ~radSaid.any{|s| s.contains("radtest_session_safe") }.not } { "the failed write was not said: " ++ ~radSaid.cs }
		{ ~radSsThird.isNil } { "the write after the failure failed" }
		{ ~radSsLast.isNil or: { ~radSsLast[\strips][\track1][\volume] != -12 } } {
			"after a good write: " ++ (~radSsLast !? { ~radSsLast[\strips][\track1] }).cs }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session_safe']) },
	snapshot: false
);

// 4. load with no name lists both kinds: the session folders and the old
// sessions. A name saved now is in both; an old session only in the old
// list; a session folder only in the new one.
~radTest.("session-list",
	setup: ["start 2", ["save radtest_session_both", 2]],
	cmds: ["load"],
	code: {
		var data = PresetFile.read(\radicles, 'radtest_session_both');
		PresetFile.write(\radicles, 'radtest_session_oldonly', data, false, path: 0, post: false);
		RadUnit.writeSession('radtest_session_newonly', RadUnit.sessionData);
		~radSsLines = Radicles.sessionListLines;
	},
	check: {
		var lines = ~radSsLines ? [], new, old;
		new = lines.detect{|l| l.beginsWith("Sessions: ") };
		old = lines.detect{|l| l.beginsWith("Old sessions: ") };
		case
		{ new.isNil or: { old.isNil } } { "lines: " ++ lines.cs }
		{ new.contains("radtest_session_both").not or: { new.contains("radtest_session_newonly").not } } { "sessions: " ++ new }
		{ new.contains("radtest_session_oldonly") } { "an old session among the folders: " ++ new }
		{ old.contains("radtest_session_both").not or: { old.contains("radtest_session_oldonly").not } } { "old: " ++ old }
		{ old.contains("radtest_session_newonly") } { "a folder among the old sessions: " ++ old }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session_both', 'radtest_session_oldonly', 'radtest_session_newonly']) }
);
