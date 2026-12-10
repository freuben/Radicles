// RadTest: helpers shared by the test driver (run.scd) and the per-test child (child.scd).
// Loaded with: (Radicles.mainPath +/+ "Tests/RadTest.scd").load
// Defines environment variables only; nothing here is compiled into the class library.

~radTestDir = PathName(thisProcess.nowExecutingPath).pathOnly;
~radTests = ~radTests ? [];

// Register a test. Used in Tests/cases/*.scd:
//   ~radTest.("vol-track", setup: ["start 2"], cmds: ["vol t 1 -10"],
//       check: { Ndef('track1').get('volume') == -10 });
// setup: commands run first, not snapshotted.
// cmds: commands whose posted code is snapshotted. An entry may be
//   "cmd" or ["cmd", seconds] to wait a fixed time instead of the quiet-wait.
// check: function returning true, or a String explaining the failure.
// gui: true = needs windows; skipped where there is no GUI (cloud).
// cloud: false = needs something the cloud build lacks (MIDI, a plugin that
//   needs FFTW such as Tartini); skipped where there is no GUI, like gui.
// code: optional function run after cmds (for actions with no command,
//   e.g. moving a mixer knob from code); its posts are snapshotted too.
//   It runs inside a Routine, so it may .wait.
// teardown: function that removes anything the test saved (presets, files);
//   runs before setup (in case an earlier run crashed) and after the check.
// noWarnings: true = fail if Radicles posts a WARNING during the test.
// docCheck: false = skip the document consistency check (Document Model,
//   step 1): after every command the session's document, values refreshed,
//   must equal one rebuilt from the running system; a difference fails the
//   test and names the command and the address. Use only with a reason.
// anyOrder: true = compare each command's posted code in any order (sorted
//   before snapshotting), for commands that run at the same time, such as
//   "(lp 1 & lp 2 & fx 1 pch)", whose posts race.
// serverMayExit: true = the test stops the server on purpose. Otherwise a
//   server that was running after setup and is not at the check fails the
//   test with "the server exited during the test".
// errors: true = the test makes SuperCollider post an error on purpose (code
//   that fails, to see that the performer is told). Otherwise any error
//   posted fails the test.
// snapshot: false = the posted code is not compared or kept (a test whose
//   commands overlap on purpose, so what is posted depends on timing); only
//   its check, the document check and "no error posted" decide.
// timeout: seconds the whole test may take before it is stopped (150 when
//   none is given), for a test that types many commands.
// known: a String naming a reported problem (e.g. "issue #39"). The test still
//   runs, but a failure is listed as KNOWN instead of FAIL, and a pass is
//   flagged so the marker can be removed.
~radTest = {|name, setup, cmds, check, gui = false, code, teardown, noWarnings = false, known, note, cloud = true, docCheck = true, anyOrder = false, serverMayExit = false, errors = false, snapshot = true, timeout|
	~radTests = ~radTests.add((
		name: name.asString,
		caseFile: ~radTestCurrentCase,
		setup: setup ? [],
		cmds: cmds ? [],
		check: check,
		gui: gui or: { cloud.not },
		code: code,
		teardown: teardown,
		noWarnings: noWarnings,
		docCheck: docCheck,
		anyOrder: anyOrder,
		serverMayExit: serverMayExit,
		errors: errors,
		snapshot: snapshot,
		timeout: timeout,
		known: known,
		note: note
	));
};

// Snapshot text for a list of captured blocks:
// [ (cmd: "vol t 1 -10", radpost: [..], radpostcont: [..]), ... ]
~radTestFormat = {|blocks|
	var str = "";
	blocks.do{|b|
		str = str ++ ">> " ++ b[\cmd] ++ "\n";
		[\radpost, \radpostcont].do{|ch|
			str = str ++ "== " ++ ch ++ " ==\n";
			if(b[ch].isEmpty, {
				str = str ++ "(none)\n";
			}, {
				b[ch].do{|s| str = str ++ ~radTestNormalise.(s) ++ "\n"};
			});
		};
		str = str ++ "\n";
	};
	str;
};

// Remove details that change between runs or machines without meaning anything.
~radTestNormalise = {|s|
	s = s.asString;
	// tabs and trailing spaces
	s = s.replace("\t", "    ");
	s = s.split($\n).collect{|line| line.stripWhiteSpace.isEmpty.if({""}, {
		var end = line.size - 1;
		while({ end >= 0 and: { line[end].isSpace } }, { end = end - 1 });
		line.copyRange(0, end)
	})}.join("\n");
	// Numbers measured from timing (a timed recording's length, for example) vary
	// from run to run in the 3rd decimal, so numbers with 6 or more decimals are
	// rounded to 2 decimals. Typed values (0.5, -10) are never that long.
	s = {|str|
		var out = "", pos = 0;
		str.findRegexp("-?[0-9]+\\.[0-9]{6,}").do{|m|
			out = out ++ str.copyRange(pos, m[0] - 1) ++ m[1].asFloat.round(0.01).asString;
			pos = m[0] + m[1].size;
		};
		out ++ str.copyToEnd(pos)
	}.(s);
	// A timed recording's loop rate is measured from the clock, so it can differ
	// in any decimal between runs: compare it as "measured", not by value.
	s = {|str|
		var out = "", pos = 0, key = "'triggerRate', ";
		str.findRegexp("'triggerRate', -?[0-9.e-]+").do{|m|
			out = out ++ str.copyRange(pos, m[0] - 1) ++ key ++ "<measured>";
			pos = m[0] + m[1].size;
		};
		out ++ str.copyToEnd(pos)
	}.(s);
	// A load keeps a sound file's place (blkload, tload): it sets startPos to
	// where the file is, which is measured, then puts it back. A line that
	// only sets startPos is compared as "measured", not by value.
	s = {|str|
		var out = "", pos = 0;
		str.findRegexp("\\.set\\('startPos', [^,()]*\\);").do{|m|
			out = out ++ str.copyRange(pos, m[0] - 1) ++ ".set('startPos', <measured>);";
			pos = m[0] + m[1].size;
		};
		out ++ str.copyToEnd(pos)
	}.(s);
	// recording file names carry the date and time (27_10_2026_10_50_12)
	s = {|str|
		var out = "", pos = 0;
		str.findRegexp("[0-9]{2}_[0-9]{2}_[0-9]{4}_[0-9]{2}_[0-9]{2}_[0-9]{2}").do{|m|
			out = out ++ str.copyRange(pos, m[0] - 1) ++ "<date_time>";
			pos = m[0] + m[1].size;
		};
		out ++ str.copyToEnd(pos)
	}.(s);
	// absolute paths to the Radicles folders
	[Radicles.mainPath, Radicles.libPath, Radicles.filesPath].do{|p|
		if(p.notNil, { s = s.replace(p.asString, "<" ++ p.asString.basename ++ ">") });
	};
	s;
};

~radTestSnapshotPath = {|t|
	~radTestDir +/+ "snapshots" +/+ t[\caseFile] +/+ (t[\name] ++ ".txt");
};

~radTestResultsDir = { ~radTestDir +/+ "results" };

~radTestReadFile = {|path|
	var f, str;
	if(File.exists(path), {
		f = File(path, "r"); str = f.readAllString; f.close; str;
	}, { nil });
};

~radTestWriteFile = {|path, str|
	var f;
	File.mkdir(PathName(path).pathOnly);
	f = File(path, "w"); f.write(str); f.close;
};

// ---- UserLib kept while a test writes to it ----
// A test that writes its own unit to RadiclesLibs' UserLib (the handout's
// own effect and blocks) keeps a copy of UserLib/Files on disk first, in a
// temporary folder outside RadiclesLibs, and compares and puts it back at
// the end. A copy left by a run that stopped half way is put back when the
// next test starts (child.scd), so UserLib is always left as it was in git.
~radUserLibRoot = { Radicles.libPath +/+ "UserLib/Files" };
~radUserLibCopy = { Platform.defaultTempDir +/+ "radtest-UserLib-Files" };
// a folder's files or folders, as paths inside it, in order
~radFolderList = {|root, type = "f"|
	if(File.exists(root).not, { [] }, {
		("find " ++ root.shellQuote ++ " -mindepth 1 -type " ++ type).unixCmdGetStdOut
		.split($\n).reject(_.isEmpty).sort.collect{|path| path.copyToEnd(root.size + 1) }
	})
};
// [[path inside it, text], ...]
~radFolderFiles = {|root| ~radFolderList.(root).collect{|name| [name, File.readAllString(root +/+ name)] } };
~radUserLibKeep = {
	~radUserLibPutBack.();
	File.mkdir(~radUserLibCopy.().dirname);
	("cp -R " ++ ~radUserLibRoot.().shellQuote ++ " " ++ ~radUserLibCopy.().shellQuote).systemCmd;
};
// UserLib/Files as the copy has it, then the copy removed: files that were
// not there go, those that changed or went are written back, folders that
// were not there go
~radUserLibPutBack = {
	var root = ~radUserLibRoot.(), copy = ~radUserLibCopy.(), kept;
	if(Radicles.libPath.notNil and: { File.exists(copy) }, {
		kept = ~radFolderList.(copy);
		~radFolderList.(root).do{|name| if(kept.includesEqual(name).not, { File.delete(root +/+ name) }) };
		kept.do{|name|
			var text = File.readAllString(copy +/+ name);
			if(File.exists(root +/+ name).not or: { File.readAllString(root +/+ name) != text }, {
				~radTestWriteFile.(root +/+ name, text) });
		};
		kept = ~radFolderList.(copy, "d");
		~radFolderList.(root, "d").reverse.do{|name|
			if(kept.includesEqual(name).not, { File.deleteAll(root +/+ name) }) };
		File.deleteAll(copy);
	});
};
// true if UserLib/Files is as it was kept, or what changed; then put back
~radUserLibSame = {
	var now = ~radFolderFiles.(~radUserLibRoot.()), was = ~radFolderFiles.(~radUserLibCopy.()), result;
	result = if(now.cs == was.cs, { true }, {
		"UserLib changed: " ++ (now.collect(_[0]).asSet -- was.collect(_[0]).asSet).asArray.cs
		++ " added, " ++ (was.collect(_[0]).asSet -- now.collect(_[0]).asSet).asArray.cs ++ " gone, "
		++ now.select{|item| was.any{|old| old[0] == item[0] and: { old[1] != item[1] } } }.collect(_[0]).cs
		++ " changed" });
	~radUserLibPutBack.();
	result
};

// ---- Is there sound? (for check: and code:, which run inside a Routine) ----
// A snapshot compares the code a command posts, so a test passes even if the
// result is silence. These read the level of an Ndef's output on the server.
// Ndef names: \master, \track1, \bus1, \block1, \spaceTrack1, \inTrack1 ...
// The server's volume (muted for the tests) is applied after the master, at
// the hardware output, so it does not change these levels.

// The RMS over 0.1 s of one channel of an Ndef's bus. 0 when the Ndef, its
// bus or the channel is not there, or the server is not running. Takes about
// 0.4 s. (From ~radMrLevel in cases/mixer-ramps.scd.)
~radLevel = {|key = \master, chan = 0|
	var ndef, index, bus, synth, value, waited = 0;
	//looked up without making it (Ndef(key) would make an empty one)
	ndef = Ndef.dictFor(Server.default).envir.at(key.asSymbol);
	index = ndef !? {|proxy| proxy.bus } !? {|ndefBus|
		if(ndefBus.rate == \audio and: { chan < ndefBus.numChannels }, { ndefBus.index + chan }) };
	if(index.notNil and: { Server.default.serverRunning }, {
		bus = Bus.control(Server.default, 1);
		//the RMS over the last 0.1 s (a follower ripples with a sine)
		synth = { Out.kr(bus, A2K.kr((RunningSum.ar(InFeedback.ar(index, 1).squared, 4800) / 4800).sqrt)) }.play;
		//the meter must be running before its 0.3 s: on a slow machine it was
		//not, and the level read 0 (mixer-ramps.scd, Nov 2026)
		Server.default.sync;
		0.3.wait;
		bus.get{|v| value = v };
		//an answer that never comes must not hang the check
		while({ value.isNil and: { waited < 2 } }, { 0.02.wait; waited = waited + 0.02 });
		synth.free; bus.free;
	});
	value ? 0
};

// one key or a list of keys
~radLevelKeys = {|key|
	if(key.isArray and: { key.isString.not }, { key }, { [key] }).collect(_.asSymbol)
};

// "Is there sound?": true, or a String saying where there is none (what a
// check returns on failure). key may be a list: every one must sound. On a
// slow machine the sound may arrive late (the cloud, 27 Nov 2026), so each is
// read again for up to about 5 s until there is some.
~radSound = {|key = \master, chan = 0|
	var result = true;
	~radLevelKeys.(key).do{|one|
		var value, t0;
		if(result == true, {
			t0 = Main.elapsedTime;
			value = ~radLevel.(one, chan);
			while({ (value > 0.001).not and: { (Main.elapsedTime - t0) < 5 } }, {
				0.1.wait;
				value = ~radLevel.(one, chan);
			});
			if((value > 0.001).not, {
				result = "no sound on " ++ one ++ " (level " ++ value.round(0.0001) ++ ")";
			});
		});
	};
	result
};

// "Is it silent?": true, or a String saying where there is sound. Waits
// `wait` seconds first, then reads each key, and once more 1 s later if
// there is still some (a fade ending). A stop or a removal fades out over the
// fade time (0.5 s unless set): the test's own waits and `wait` must cover
// it. An Ndef that is not there is silent.
~radSilent = {|key = \master, chan = 0, wait = 0.5|
	var result = true;
	wait.wait;
	~radLevelKeys.(key).do{|one|
		var value;
		if(result == true, {
			value = ~radLevel.(one, chan);
			if((value < 0.0005).not, { 1.wait; value = ~radLevel.(one, chan) });
			if((value < 0.0005).not, {
				result = "sound on " ++ one ++ " (level " ++ value.round(0.0001) ++ "), expected silence";
			});
		});
	};
	result
};

// Load every case file (registers tests). caseFilter: nil or a case file name.
~radTestLoadCases = {|caseFilter|
	~radTests = [];
	(~radTestDir +/+ "cases/*.scd").pathMatch.sort.do{|path|
		var case = PathName(path).fileNameWithoutExtension;
		if(caseFilter.isNil or: { caseFilter.asString == case }, {
			~radTestCurrentCase = case;
			path.load;
		});
	};
	~radTests;
};
