// Step 6 (sessions), piece 4: `save name` also writes the session folder
// Settings/Sessions/<name>/session.scd (docs/design/step6-sessions.md, "The
// design", 2): the whole document, in the readable form of presets, read
// back as data only (the file is never run), written to a temporary file
// and then moved into place. `load` with no name lists both kinds: the
// session folders and the old sessions (Settings/Presets/Radicles.scd).
// Loading the folder is piece 5 (sessions-step6.scd); `save` still writes
// the old entry beside it.

// the session file's text as a snapshot: what changes with the day, the Mac
// or the version (the date, Radicles' version, the sample rate, the number
// of outputs) is masked, after checking that it is there
~radSsMask = {|text|
	var lines, first;
	var head = "^// Radicles session · format 1 · saved [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2} · Radicles .+ · [0-9]+ Hz$";
	lines = text.split($\n);
	first = lines[0] ? "";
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
	// made: on one line, whatever the version's length (a longer one is
	// written over several lines: seen on a branch with a longer version)
	text = lines.join("\n");
	text.findRegexp("made: \\(\\s*radicles: \"<version>\"[^)]*\\)").do{|m|
		text = text.replace(m[1], m[1].split($\n).collect(_.stripWhiteSpace).join(" ")
			.replace("( ", "(").replace(" )", ")")) };
	text.split($\n)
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
		//(the old entry is still written, beside the folder that load reads)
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
// list; a session folder only in the new one. The two lines are plain
// lines to the performer (Radicles.say): the snapshot holds them, with only
// this test's names (the folders on a Mac hold other sessions)
~radSsOwn = {|line|
	var cut = line.find(": "), names;
	names = line.copyToEnd(cut + 2).split($,).collect(_.stripWhiteSpace)
	.select{|name| name.beginsWith("radtest_session_") };
	line.keep(cut + 2) ++ if(names.isEmpty, { "none" }, { names.join(", ") })
};
~radTest.("session-list",
	setup: ["start 2", ["save radtest_session_both", 2]],
	code: {
		var data = PresetFile.read(\radicles, 'radtest_session_both');
		PresetFile.write(\radicles, 'radtest_session_oldonly', data, false, path: 0, post: false);
		RadUnit.writeSession('radtest_session_newonly', RadUnit.sessionData);
		~radSsNotesBefore = ~radNotes.size;
		Radicles.cW.callFunc("load");
		1.wait;
		~radSsLines = ~radNotes.copyToEnd(~radSsNotesBefore).select{|l|
			l.beginsWith("Sessions: ") or: { l.beginsWith("Old sessions: ") } };
		~radSsLines.do{|l| Radicles.postCapture.value(~radSsOwn.(l), \radpost) };
	},
	check: {
		var lines = ~radSsLines ? [], new, old;
		new = lines.detect{|l| l.beginsWith("Sessions: ") };
		old = lines.detect{|l| l.beginsWith("Old sessions: ") };
		case
		{ lines.size != 2 or: { new.isNil } or: { old.isNil } } { "lines: " ++ lines.cs }
		{ new.contains("radtest_session_both").not or: { new.contains("radtest_session_newonly").not } } { "sessions: " ++ new }
		{ new.contains("radtest_session_oldonly") } { "an old session among the folders: " ++ new }
		{ old.contains("radtest_session_both").not or: { old.contains("radtest_session_oldonly").not } } { "old: " ++ old }
		{ old.contains("radtest_session_newonly") } { "a folder among the old sessions: " ++ old }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session_both', 'radtest_session_oldonly', 'radtest_session_newonly']) }
);

// 5. Building the session's data fails (a document that cannot be read):
// the old entry is still written, as before piece 4; the folder is not,
// and that is said in one line, with no error dump. (The document check is
// off: the test breaks the document on purpose, and puts it back.)
~radTest.("session-data-fails",
	setup: ["start 2"],
	code: {
		var doc = RadDoc.current;
		~radSsSaidBefore = ~radSaid.size;
		RadDoc.current = RadDoc((format: 1, strips: 5));
		Radicles.cW.callFunc("save radtest_session_broken");
		2.wait;
		RadDoc.current = doc;
	},
	check: {
		var said = ~radSaid.copyToEnd(~radSsSaidBefore ? 0).select{|s| s.contains("radtest_session_broken") };
		case
		{ PresetFile.read(\radicles, 'radtest_session_broken').isNil } { "the old entry was not written" }
		{ File.exists(~radSsPath.("radtest_session_broken")) } { "a session file was written" }
		{ said.size != 1 or: { said[0].contains("not written").not } } { "said: " ++ said.cs }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session_broken']) },
	docCheck: false,
	snapshot: false
);

// 6. The safe write when its check fails or throws, or when session.scd
// is a folder: false, the temporary file goes, the old file stays, one
// warning, no error dump (an error posted fails any test)
~radTest.("session-safe-write-checks",
	setup: ["start 2"],
	code: {
		var path = ~radSsPath.("radtest_session_check"), folder = ~radSsPath.("radtest_session_folder");
		~radSsSaidBefore = ~radSaid.size;
		File.mkdir(path.dirname);
		File.use(path, "w", {|f| f.write("old") });
		~radSsThrows = RadUnit.prSafeWrite(path, "new", {|back| nil + 1 });
		~radSsFalse = RadUnit.prSafeWrite(path, "new", {|back| false });
		~radSsTextAfter = File.readAllString(path);
		~radSsTmpLeft = File.exists(path ++ ".tmp");
		//(session.scd a folder: mv would move the file into it)
		File.mkdir(folder);
		~radSsIntoFolder = RadUnit.writeSession('radtest_session_folder', RadUnit.sessionData);
		~radSsFolderLeft = File.type(folder) == \directory and: { File.exists(folder +/+ "session.scd.tmp").not }
			and: { (folder +/+ "*").pathMatch.isEmpty };
		//(a session that does not read back as written: one warning, not two)
		~radSsOdd = RadUnit.writeSession('radtest_session_odd', (format: 1, type: \session, session: Event.new.add("odd key" -> 1)));
	},
	check: {
		var said = ~radSaid.copyToEnd(~radSsSaidBefore ? 0);
		case
		{ ~radSsThrows != false } { "a check that throws: " ++ ~radSsThrows.cs }
		{ ~radSsFalse != false } { "a check that fails: " ++ ~radSsFalse.cs }
		{ ~radSsTextAfter != "old" } { "the old file changed: " ++ ~radSsTextAfter.cs }
		{ ~radSsTmpLeft } { "the temporary file was left" }
		{ ~radSsIntoFolder.notNil } { "written into a folder" }
		{ ~radSsFolderLeft.not } { "the folder in session.scd's place was changed" }
		{ said.select{|s| s.contains("radtest_session_folder") }.size != 1 } { "said for the folder: " ++ said.cs }
		{ ~radSsOdd.notNil } { "a session that does not read back was written" }
		{ said.select{|s| s.contains("radtest_session_odd") }.size != 1 } { "said for the read-back: " ++ said.cs }
		{ true }
	},
	teardown: { ~radSessionClean.(['radtest_session_check', 'radtest_session_folder', 'radtest_session_odd']) },
	snapshot: false
);

// 7. The name autosave is kept for the autosave (piece 8): save autosave
// refuses, in a plain line, and writes nothing
~radTest.("session-save-autosave",
	setup: ["start 2"],
	code: {
		var file = Radicles.filesPath +/+ "Settings/Sessions/autosave/session.scd";
		~radSsOldBefore = PresetFile.read(\radicles, \autosave).cs;
		~radSsFileBefore = File.exists(file).if({ File.readAllString(file) });
		~radSsSaidBefore = ~radSaid.size;
		Radicles.cW.callFunc("save autosave");
		1.wait;
		~radSsOldAfter = PresetFile.read(\radicles, \autosave).cs;
		~radSsFileAfter = File.exists(file).if({ File.readAllString(file) });
	},
	check: {
		var said = ~radSaid.copyToEnd(~radSsSaidBefore ? 0);
		case
		{ ~radSsOldAfter != ~radSsOldBefore } { "the old entry autosave changed" }
		{ ~radSsFileAfter != ~radSsFileBefore } { "the autosave file changed" }
		{ said.any{|s| s.contains("autosave") }.not } { "not said: " ++ said.cs }
		{ true }
	},
	snapshot: false
);
