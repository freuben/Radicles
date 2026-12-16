// The travel check, missing (design note "One Mac, two versions", piece 4).
// Radicles.missing reads every preset this Radicles can load (the
// performer's own and the libraries') and says which sound files and
// impulse responses they name are not on this Mac. It is said, not
// generated code; it changes and copies nothing.
//
// These tests make a RadiclesFiles and a RadiclesLibs of their own in the
// temporary folder (made-up presets, sound files and impulse responses) and
// give them to Radicles.missing(files, libs); the real RadiclesFiles is
// never written. What it says is put in the snapshot as "//" lines (said
// lines are in no snapshot by themselves), and the checks make sure it was
// said, that no code was posted and that nothing on disk changed.

// a made-up parent folder holding RadiclesFiles and RadiclesLibs, with the
// given files: [relative path, contents]; answers the parent. prefix: the
// start of the parent's name (one with a space in it, for that test)
~radMissMake = {|entries, prefix = "radtest_missing_"|
	var parent = Platform.defaultTempDir +/+ (prefix ++ 1e8.rand.asInteger);
	~radMissParent = parent;
	entries.do{|entry|
		var path = parent +/+ entry[0];
		File.mkdir(path.dirname);
		File.use(path, "w", {|f| f.write(entry[1] ? "") });
	};
	parent
};

~radMissClean = {
	~radMissParent !? {|p|
		if(p.contains("radtest_missing_"), { ("rm -rf " ++ p.shellQuote).systemCmd });
	};
	~radMissParent = nil;
};

// every file and folder under the parent, with its size and time: what must
// not change
~radMissState = {|parent|
	("find " ++ parent.shellQuote ++ " -print").unixCmdGetStdOut.split($\n)
	.reject(_.isEmpty).sort.collect{|path|
		path.drop(parent.size) ++ " " ++ File.mtime(path) ++ " " ++ if(File.type(path) == \regular, { File.fileSize(path) }, { "dir" })
	}
};

// runs Radicles.missing on the made-up folders; keeps what it answered, what
// it said and what it posted; then puts the lines in the snapshot
~radMissRun = {
	var parent = ~radMissParent, posted = [], old = Radicles.postCapture, notesBefore = ~radNotes.size;
	~radMissBefore = ~radMissState.(parent);
	Radicles.postCapture = {|str, channel| posted = posted.add(str); old.(str, channel) };
	~radMissLines = Radicles.missing(parent +/+ "RadiclesFiles", parent +/+ "RadiclesLibs");
	Radicles.postCapture = old;
	~radMissPosted = posted;
	~radMissSaid = ~radNotes.drop(notesBefore);
	~radMissAfter = ~radMissState.(parent);
	(~radMissLines ? []).do{|line| old.("// " ++ line, \radpost) };
};

// answers true, or what is wrong
~radMissCheck = {
	case
	{ ~radMissLines.isKindOf(Array).not or: { ~radMissLines.isEmpty } } { "missing answered " ++ ~radMissLines.cs }
	{ ~radMissPosted.notEmpty } { "code was posted: " ++ ~radMissPosted.first }
	{ ~radMissSaid != ~radMissLines } { "said " ++ ~radMissSaid.cs ++ ", answered " ++ ~radMissLines.cs }
	{ ~radMissBefore != ~radMissAfter } { "something changed on disk" }
	{ true }
};

~radMissUnit = {|kind, def, rest|
	"// unit preset · made up for the tests\n(format: 1, type: 'unit', unit: (kind: '" ++ kind
	++ "', def: '" ++ def ++ "', args: (amp: 0.5)" ++ rest ++ "))\n"
};

// sound files and impulse responses that are there, and presets naming them
~radMissPresent = [
	["RadiclesFiles/SoundFiles/Play/0/drums1.wav", "x"],
	["RadiclesFiles/SoundFiles/Play/2/pad1.aiff", "x"],
	["RadiclesFiles/SoundFiles/Play/recordings/rec_one.wav", "x"],
	["RadiclesFiles/SoundFiles/IR/hall1.wav", "x"],
	["RadiclesFiles/Models/RAVE/voice.ts", "x"],
	["RadiclesFiles/Settings/Presets/units/block/loop/warm.scd",
		~radMissUnit.("block", "loop", ", buffer: (play: 'drums1', folder: 0)")],
	// a recording kept with a block preset
	["RadiclesFiles/Settings/Presets/units/block/loop/kept.scd",
		~radMissUnit.("block", "loop", ", buffer: (play: 'rec_one', folder: 'recordings')")],
	["RadiclesFiles/Settings/Presets/units/filter/convrev1/hall.scd",
		~radMissUnit.("filter", "convrev1", ", data: (ir: 'hall1', fftsize: 2048)")],
	// an older preset keeps a sound file without its folder: found in any
	["RadiclesFiles/Settings/Presets/Bstore.scd",
		"[ [ 'test', [ [ 'play', 'audio', 'pad1' ], [ 'alloc', 'alloc0', [ 44100, 2 ] ] ] ] ]"]
];

~radTest.("missing-some",
	code: {
		~radMissMake.(~radMissPresent ++ [
			// block presets: one file there, one not; several buffers, one in
			// a Play folder this Mac does not have
			["RadiclesFiles/Settings/Presets/units/block/loop/cold.scd",
				~radMissUnit.("block", "loop", ", buffer: (play: 'drums9', folder: 0)")],
			["RadiclesFiles/Settings/Presets/units/block/vosc/multi.scd",
				~radMissUnit.("block", "vosc", ", buffer: [ (play: 'pad1', folder: 2), (cue: 'gone', folder: 3) ]")],
			// a chain preset and a track preset (its chain and its source)
			["RadiclesFiles/Settings/Presets/units/chain/wide.scd",
				"(format: 1, type: 'chain', chain: (fx: (1: (kind: 'filter', def: 'convrev1', args: (), data: (ir: 'hall2', fftsize: 2048)))))"],
			["RadiclesFiles/Settings/Presets/units/track/vox.scd",
				"(format: 1, type: 'track', track: (from: 'track', volume: 0, chain: (fx: (2: (kind: 'filter', def: 'convrev1', args: (), data: (ir: 'hall2', fftsize: 2048))))," ++
				" source: [ (kind: 'block', def: 'loop', args: (), buffer: (play: 'drums9', folder: 0)) ]))"],
			// older presets: an impulse response, a sound file with no folder
			["RadiclesFiles/Settings/Presets/Filter.scd",
				"[ [ 'revTest1', [ 'convrev1', [ [ 'filterMaster_1_1', [ 'mix', 1.0 ], nil, [ 'convrev', 'oldhall', 2048 ] ] ], nil ] ] ]"],
			["RadiclesFiles/Settings/Presets/Radicles.scd",
				"[ [ 'gig1', [ [ [ 'block1', 'loop', [ 'play', 'audio', 'lost1' ] ] ] ] ] ]"],
			// a file that is not plain data is not run, and is named
			["RadiclesFiles/Settings/Presets/Store.scd", "[ Color(1, 0, 0) ]"],
			// a library's preset; a hidden folder is not a library
			["RadiclesLibs/LibA/Settings/Presets/units/block/loop/libwarm.scd",
				~radMissUnit.("block", "loop", ", buffer: (play: 'libdrum', folder: 1)")],
			["RadiclesLibs/.git/Settings/Presets/units/block/loop/hidden.scd",
				~radMissUnit.("block", "loop", ", buffer: (play: 'hidden', folder: 1)")]
		]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

~radTest.("missing-nothing",
	code: {
		~radMissMake.(~radMissPresent ++ [
			["RadiclesLibs/LibA/Settings/Presets/units/chain/room.scd",
				"(format: 1, type: 'chain', chain: (fx: (1: (kind: 'filter', def: 'convrev1', args: (), data: (ir: 'hall1')))))"]
		]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// no presets at all, and no libraries folder
~radTest.("missing-no-presets",
	code: {
		~radMissMake.([["RadiclesFiles/SoundFiles/Play/0/drums1.wav", "x"]]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// no RadiclesFiles folder at all: nothing was checked, not an all-clear
~radTest.("missing-no-files-folder",
	code: {
		~radMissMake.([["RadiclesLibs/LibA/Files/readme.txt", "x"]]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// no presets of the performer's, but a library's: said first, then what the
// library's presets need (not a plain all-clear)
~radTest.("missing-only-libraries",
	code: {
		~radMissMake.([
			["RadiclesFiles/SoundFiles/IR/hall1.wav", "x"],
			["RadiclesLibs/LibA/Settings/Presets/units/chain/room.scd",
				"(format: 1, type: 'chain', chain: (fx: (1: (kind: 'filter', def: 'convrev1', args: (), data: (ir: 'hall1')))))"],
			["RadiclesLibs/LibA/Settings/Presets/units/chain/hall.scd",
				"(format: 1, type: 'chain', chain: (fx: (1: (kind: 'filter', def: 'convrev1', args: (), data: (ir: 'hall2')))))"]
		]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// a presets folder with no preset in it (only a folder and a file that is
// not a preset): nothing was checked, not an all-clear
~radTest.("missing-empty-presets",
	code: {
		~radMissMake.([
			["RadiclesFiles/SoundFiles/Play/0/drums1.wav", "x"],
			["RadiclesFiles/Settings/Presets/units/block/loop/notes.txt", "x"]
		]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// a block that plays with PV_PlayBuf (looppv) reads its sound file from
// Play/scpv/<folder>, as the engine does (BStore.getDirPath): one there,
// one only in Play/0 (so missing where the block looks)
~radTest.("missing-scpv",
	code: {
		~radMissMake.([
			["RadiclesFiles/SoundFiles/Play/scpv/0/drums2.wav", "x"],
			["RadiclesFiles/SoundFiles/Play/0/drums3.wav", "x"],
			["RadiclesFiles/Settings/Presets/units/block/looppv/there.scd",
				~radMissUnit.("block", "looppv", ", buffer: (play: 'drums2', folder: 0)")],
			["RadiclesFiles/Settings/Presets/units/track/pv.scd",
				"(format: 1, type: 'track', track: (from: 'track', volume: 0," ++
				" source: [ (kind: 'block', def: 'looppv', args: (), buffer: (play: 'drums3', folder: 0)) ]))"]
		]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// the folders' path has a space in it
~radTest.("missing-space-in-path",
	code: {
		~radMissMake.(~radMissPresent ++ [
			["RadiclesFiles/Settings/Presets/units/block/loop/cold.scd",
				~radMissUnit.("block", "loop", ", buffer: (play: 'drums9', folder: 0)")],
			["RadiclesLibs/Lib A/Settings/Presets/units/block/loop/libwarm.scd",
				~radMissUnit.("block", "loop", ", buffer: (play: 'libdrum', folder: 1)")]
		], "radtest_missing_ with space ");
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// an empty preset file names no file, but is not skipped: it could not be
// read, so it is said
~radTest.("missing-empty-preset-file",
	code: {
		~radMissMake.(~radMissPresent ++ [
			["RadiclesFiles/Settings/Presets/units/block/loop/blank.scd", ""]
		]);
		~radMissRun.();
	},
	check: { ~radMissCheck.() },
	teardown: { ~radMissClean.() }
);

// sessions (step 6 piece 6): the sound files a session's blocks play and the
// recordings it names (buffers: (rec: N, file: name), kept in
// SoundFiles/Play/recordings, piece 7a) are checked like the presets'. A
// recording is sound, not in git: it is copied by hand. The autosave is not
// a session of the performer's and is not read.
~radMissSession = {|blocks, buffers|
	"// Radicles session · format 1 · made up for the tests\n(format: 1, type: \\session, session: (" ++
	"libraries: [\"Main\"], order: [\\track1, \\master], blocks: (" ++ blocks ++ "), buffers: [" ++ buffers ++ "]))\n"
};
~radTest.("missing-session",
	code: {
		~radMissMake.(~radMissPresent ++ [
			["RadiclesFiles/SoundFiles/Play/recordings/gig1_at2.wav", "x"],
			["RadiclesFiles/Settings/Sessions/gig1/session.scd", ~radMissSession.(
				"block1: (kind: \\block, def: \\loop, buffer: (play: \\drums1, folder: 0)), " ++
				"block2: (kind: \\block, def: \\loop, buffer: (play: \\gone1, folder: 0))",
				"(play: \\drums1, folder: 0), (rec: 1, seconds: 2, file: \\gig1_at1), (rec: 2, seconds: 2, file: \\gig1_at2)")],
			// an @ buffer that kept no recording names no file
			["RadiclesFiles/Settings/Sessions/gig2/session.scd", ~radMissSession.(
				"block1: (kind: \\block, def: \\loop, buffer: (rec: 1))", "(rec: 1, seconds: 2)")],
			["RadiclesFiles/Settings/Sessions/autosave/session.scd", ~radMissSession.(
				"block1: (kind: \\block, def: \\loop, buffer: (play: \\gone2, folder: 0))", "")]
		]);
		~radMissRun.();
	},
	check: {
		var ok = ~radMissCheck.(), lines = ~radMissLines ? [];
		case
		{ ok != true } { ok }
		{ lines.any{|line| line.contains("gig1_at1") && line.contains("session gig1") }.not } {
			"the recording the session names is not said: " ++ lines.cs }
		{ lines.any{|line| line.contains("gone1") && line.contains("session gig1") }.not } {
			"the sound file the session's block plays is not said: " ++ lines.cs }
		{ lines.any{|line| line.contains("gig1_at2") || line.contains("gone2") || line.contains("autosave") } } {
			"a file that is there, or the autosave's, is said: " ++ lines.cs }
		{ true }
	},
	teardown: { ~radMissClean.() }
);

// the command, on the folders in use: it says its answer and posts no code
// (what it says depends on the Mac, so the snapshot holds none of it)
~radTest.("missing-command",
	cmds: ["missing"],
	check: {
		var said = ~radNotes.select{|line| line.beginsWith("missing: ") };
		if(said.isEmpty, { "missing said nothing" }, { true })
	}
);
