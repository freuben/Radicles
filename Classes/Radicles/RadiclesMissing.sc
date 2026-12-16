// Radicles: the travel check, missing (design note "One Mac, two versions",
// "The travel check"). Part of the Radicles class: the class and its
// variables are in Radicles.sc.
//
// Reads every preset this Radicles can load: the performer's own
// (<RadiclesFiles>/Settings/Presets: the unit, chain and track presets in
// units/, and the older presets, one file per kind) and each library's
// (<RadiclesLibs>/<lib>/Settings/Presets, the same). From each it takes the
// files it names, and says which of them are not on this Mac:
//   a sound file (play:, cue:) in SoundFiles/Play/<folder>, found by its
//     name without the extension, as a block finds it; a recording kept
//     with a block preset is one of these (folder: 'recordings'). A block
//     that plays with PV_PlayBuf (playpv, looppv) reads its file from
//     SoundFiles/Play/scpv/<folder> (BStore.setBufferID, getDirPath): its
//     file is looked for there
//   an impulse response (ir:, or [\convrev, name, size] in older presets)
//     in SoundFiles/IR/<name>.wav
// Older presets keep a sound file by its name only ([\play, \audio, name]),
// without its Play folder: a block plays it from the folder in use. Those
// are missing only when no Play folder holds them, and are said apart.
// A Play folder is a folder's name ("0", "1", "recordings"), not a place in
// a listing, so folder: 0 is checked by name like any other.
// It also reads the performer's sessions (step 6 piece 6:
// <RadiclesFiles>/Settings/Sessions/<name>/session.scd; the autosave is not
// one of them): the sound files their blocks play, and the recordings they
// name (buffers: (rec: 1, file: name), kept in SoundFiles/Play/recordings
// by save, piece 7a). Recordings are sound, not in git: copied by hand.
// No preset names a model: models are loaded by command (rave 1 3) and an
// effect uses the one loaded (Radicles.modelNum), so none are checked.
// Files are read with RadLiteral: a preset is only ever data, never run.
// When no preset is found at all, it says that nothing was checked (never
// an all-clear); when the performer has none but a library has, it says so
// first, then what the libraries' presets need. It changes and copies nothing. What it says is not
// generated code (Radicles.say, like "blk 2 waits for blk 1").
//   Radicles.missing                     says the list (and answers it)
//   Radicles.missing(files, libs)        for other folders (the tests)
//   Radicles.missingFile(kind, name, folder)   one file (a session's load)

+ Radicles {

	// says what is missing, one line at a time; answers the lines
	*missing {arg files, libs;
		var lines = this.missingLines(files, libs);
		lines.do{|line| this.say(line) };
		^lines
	}

	// the lines missing says, for the RadiclesFiles folder files and the
	// RadiclesLibs folder libs (the ones in use when not given)
	*missingLines {arg files, libs;
		^this.prMissingWords(this.missingFind(files, libs))
	}

	// what is missing: (files: [[shown path, [who, ...]], ...] (with their
	// folder), loose: [[name, [who, ...]], ...] (older presets, no folder),
	// unread: [shown path of a preset file, ...]), each sorted; presets: how
	// many preset files were found (read or not), sessions included, own: how
	// many of them are the performer's, sessions: how many are sessions,
	// shown: the performer's presets folder as it is shown
	*missingFind {arg files, libs;
		var needs = (), loose = (), unread = [], sources, note, play, playDirs, hasFile, listing = (), presets = 0, own = 0;
		var sessions = 0;
		if(files.isNil or: { libs.isNil }, {
			if(filesPath.isNil or: { libPath.isNil }, { this.new });
			files = files ? filesPath;
			libs = libs ? libPath;
		});
		// (no files folder: one that is nowhere, so nothing is found in it)
		files = (files ? "/nonexistent/RadiclesFiles").asString.withoutTrailingSlash;
		play = files +/+ "SoundFiles" +/+ "Play";
		// the presets folders: [folder, shown as, library or nil]
		sources = [[files +/+ "Settings" +/+ "Presets", "RadiclesFiles/Settings/Presets", nil]]
		++ this.prMissingLibraries(libs).collect{|lib|
			[libs.asString +/+ lib +/+ "Settings" +/+ "Presets",
				"RadiclesLibs/" ++ lib ++ "/Settings/Presets", lib] };
		// the names (without extension) of the files in a folder, read once
		hasFile = {|dir, name|
			var names = listing[dir.asSymbol];
			if(names.isNil, {
				names = if(File.exists(dir), {
					PathName(dir).files.collect{|file| file.fileNameWithoutExtension }
				}, { [] });
				listing[dir.asSymbol] = names;
			});
			names.includesEqual(name.asString)
		};
		// every Play folder (and scpv's own), for files kept without one
		playDirs = this.prMissingPlayDirs(play);
		// one file a preset names: kind \play or \scpv (folder nil: kept
		// without one) or \ir
		note = {|who, kind, name, folder|
			var shown, there;
			name = name.asString;
			case
			{ kind == \ir } {
				shown = "SoundFiles/IR/" ++ name ++ ".wav";
				there = File.exists(files +/+ "SoundFiles" +/+ "IR" +/+ name ++ ".wav");
				if(there.not, { needs[shown.asSymbol] = (needs[shown.asSymbol] ? Set[]).add(who) });
			}
			{ folder.notNil } {
				if(kind == \scpv, { folder = "scpv/" ++ folder.asString });
				shown = "SoundFiles/Play/" ++ folder.asString ++ "/" ++ name;
				there = hasFile.(play +/+ folder.asString, name);
				if(there.not, { needs[shown.asSymbol] = (needs[shown.asSymbol] ? Set[]).add(who) });
			}
			{
				there = playDirs.any{|dir| hasFile.(dir, name) };
				if(there.not, { loose[name.asSymbol] = (loose[name.asSymbol] ? Set[]).add(who) });
			};
		};
		sources.do{|source|
			var dir = source[0], shownDir = source[1], lib = source[2];
			var whoFor = {|words| if(lib.isNil, { words }, { words ++ " (" ++ lib ++ ")" }) };
			var read = {|path, shown|
				var data = this.prMissingRead(path);
				presets = presets + 1;
				if(lib.isNil, { own = own + 1 });
				if(data == \unread, { unread = unread.add(shown); nil }, { data })
			};
			// the older presets: [[key, data], ...] in <Kind>.scd
			this.prMissingFiles(dir).do{|path|
				var kind = PathName(path).fileNameWithoutExtension, data;
				data = read.(path, shownDir ++ "/" ++ PathName(path).fileName);
				if(data.isArray and: { data.isString.not }, {
					data.do{|item|
						var who;
						if(item.isArray and: { item.isString.not } and: { item.notEmpty } and: { this.prMissingIsName(item[0]) }, {
							who = whoFor.("older " ++ kind ++ " preset " ++ item[0]);
							this.prMissingScan(item.drop(1), {|kind, name, folder| note.(who, kind, name, folder) });
						}, {
							who = whoFor.("older " ++ kind ++ " presets");
							this.prMissingScan(item, {|kind, name, folder| note.(who, kind, name, folder) });
						});
					};
				}, {
					data !? {
						var who = whoFor.("older " ++ kind ++ " presets");
						this.prMissingScan(data, {|kind, name, folder| note.(who, kind, name, folder) });
					};
				});
			};
			// unit, chain and track presets: units/<kind>/<def>/<name>.scd,
			// units/chain/<name>.scd, units/track/<name>.scd
			this.prMissingFolders(dir +/+ "units").do{|kindDir|
				var kind = kindDir.basename;
				var each = {|path, words|
					var data = read.(path, shownDir ++ "/units/" ++ path.drop(kindDir.size - kind.size));
					var who = whoFor.(words);
					data !? { this.prMissingScan(data, {|kind, name, folder| note.(who, kind, name, folder) }) };
				};
				if(["chain", "track"].includesEqual(kind), {
					this.prMissingFiles(kindDir).do{|path|
						each.(path, kind ++ " preset " ++ PathName(path).fileNameWithoutExtension) };
				}, {
					this.prMissingFolders(kindDir).do{|defDir|
						var def = defDir.basename;
						this.prMissingFiles(defDir).do{|path|
							each.(path, if(kind == "filter", { "effect" }, { kind }) ++ " preset " ++ def
								++ " " ++ PathName(path).fileNameWithoutExtension) };
					};
				});
			};
		};
		// the performer's sessions, each by its name
		this.prMissingSessions(files).do{|path|
			var session = path.dirname.basename, data, who = "session " ++ session;
			presets = presets + 1;
			own = own + 1;
			sessions = sessions + 1;
			data = this.prMissingRead(path);
			if(data == \unread, { unread = unread.add("RadiclesFiles/Settings/Sessions/" ++ session ++ "/session.scd") }, {
				//(of the session's buffers list only the recordings: its sound
				//files are checked through the blocks that play them, which say
				//whether a file is in Play/<folder> or Play/scpv/<folder>)
				if(data.isKindOf(Dictionary) and: { data[\session].isKindOf(Dictionary) } and: {
					data[\session][\buffers].isArray }, {
					data[\session][\buffers] = data[\session][\buffers].select{|form|
						form.isKindOf(Dictionary) and: { form[\rec].notNil } };
				});
				this.prMissingScan(data, {|kind, name, folder| note.(who, kind, name, folder) }) });
		};
		^(
			files: needs.keys.asArray.sort.collect{|key| [key.asString, needs[key].asArray.sort] },
			loose: loose.keys.asArray.sort.collect{|key| [key.asString, loose[key].asArray.sort] },
			unread: unread.sort,
			presets: presets,
			own: own,
			sessions: sessions,
			shown: sources[0][1]
		)
	}

	// the shown path of one file that is not on this Mac, or nil when it is
	// there (or there is no RadiclesFiles to look in): a sound file (kind
	// \play, or \scpv for a block that plays with PV_PlayBuf) in its Play
	// folder (folder nil: in any), or an impulse response (\ir). files: the
	// RadiclesFiles folder, the one in use when nil
	*missingFile {arg kind, name, folder, files;
		var play, has;
		files = files ? filesPath;
		if(files.isNil, { ^nil });
		files = files.asString.withoutTrailingSlash;
		play = files +/+ "SoundFiles" +/+ "Play";
		name = name.asString;
		has = {|dir| File.exists(dir) and: {
			PathName(dir).files.any{|file| file.fileNameWithoutExtension == name } } };
		case
		{ kind == \ir } {
			if(File.exists(files +/+ "SoundFiles" +/+ "IR" +/+ name ++ ".wav").not, {
				^"SoundFiles/IR/" ++ name ++ ".wav" }) }
		{ folder.notNil } {
			if(kind == \scpv, { folder = "scpv/" ++ folder.asString });
			if(has.(play +/+ folder.asString).not, { ^"SoundFiles/Play/" ++ folder.asString ++ "/" ++ name }) }
		{ if(this.prMissingPlayDirs(play).any{|dir| has.(dir) }.not, { ^"SoundFiles/Play/*/" ++ name }) };
		^nil
	}

	// every Play folder in play (and scpv's own), without a trailing slash
	*prMissingPlayDirs {arg play;
		var dirs = if(File.exists(play), { PathName(play).folders }, { [] });
		dirs = dirs.collect(_.fullPath) ++ dirs.select{|dir| dir.folderName == "scpv" }
		.collect{|dir| dir.folders.collect(_.fullPath) }.flatten(1);
		^dirs.collect(_.withoutTrailingSlash)
	}

	// the performer's session files (Settings/Sessions/<name>/session.scd),
	// sorted by name; the autosave is not a session of the performer's
	*prMissingSessions {arg files;
		var root = files +/+ "Settings" +/+ "Sessions";
		^this.prMissingFolders(root).reject{|dir| dir.basename == "autosave" }
		.collect{|dir| dir +/+ "session.scd" }.select{|path| File.exists(path) }
	}

	// what missing says when the performer's presets folder holds no preset:
	// shown is that folder as shown; libraries: whether a library's presets
	// were checked (wording agreed by Federico, 14 Dec 2026)
	*prMissingNoPresets {arg shown, libraries = false;
		^"missing: no presets found in " ++ shown ++ ". "
		++ if(libraries, { "Only the libraries' presets were checked." }, { "Nothing was checked." })
	}

	// the lines for what missingFind found
	*prMissingWords {arg found;
		var lines = [], rows, width, many = {|n, one, more| n.asString ++ " " ++ if(n == 1, { one }, { more }) };
		// what was read: presets, sessions, or both
		var sessions = found[\sessions] ? 0, what = case
		{ sessions == 0 } { "presets" }
		{ sessions == found[\presets] } { "sessions" }
		{ "presets and sessions" };
		if(found[\presets] == 0, { ^[this.prMissingNoPresets(found[\shown])] });
		if(found[\own] == 0, { lines = lines.add(this.prMissingNoPresets(found[\shown], true)) });
		rows = found[\files].collect{|item| [item[0], item[1]] }
		++ found[\loose].collect{|item| ["SoundFiles/Play/*/" ++ item[0], item[1]] };
		width = rows.collect{|row| row[0].size }.maxItem ? 0;
		rows = rows.collect{|row| "  " ++ row[0] ++ String.fill(width - row[0].size + 3, $ ) ++ row[1].join(", ") };
		if(found[\files].notEmpty, {
			lines = lines.add("missing: " ++ many.(found[\files].size, "file that " ++ what ++ " need is", "files that " ++ what ++ " need are")
				++ " not on this Mac");
			lines = lines ++ rows.keep(found[\files].size);
		});
		if(found[\loose].notEmpty, {
			lines = lines.add("missing: " ++ many.(found[\loose].size, "file is", "files are")
				++ " in no Play folder on this Mac (older presets keep a sound file's name, not its folder)");
			lines = lines ++ rows.drop(found[\files].size);
		});
		if(found[\files].isEmpty and: { found[\loose].isEmpty }, {
			lines = lines.add(if(found[\unread].isEmpty, {
				"missing: nothing. Every file the " ++ what ++ " need is on this Mac."
			}, {
				"missing: nothing, in the " ++ what ++ " that could be read."
			}));
		});
		if(found[\unread].notEmpty, {
			lines = lines.add("missing: " ++ many.(found[\unread].size, "preset file", "preset files")
				++ " could not be read, so the files " ++ if(found[\unread].size == 1, { "it names are" }, { "they name are" })
				++ " not checked");
			lines = lines ++ found[\unread].collect{|shown| "  " ++ shown };
		});
		^lines
	}

	// the library folders in libs (none when it is nil or not there)
	*prMissingLibraries {arg libs;
		if(libs.isNil or: { File.exists(libs.asString).not }, { ^[] });
		^PathName(libs.asString).folders.collect(_.folderName)
		.reject{|name| name.beginsWith(".") }.sort
	}

	// the .scd files directly in a folder, sorted
	*prMissingFiles {arg dir;
		if(File.exists(dir).not, { ^[] });
		^(dir +/+ "*.scd").pathMatch.sort
	}

	// the folders directly in a folder, sorted (without a trailing slash)
	*prMissingFolders {arg dir;
		if(File.exists(dir).not, { ^[] });
		^PathName(dir).folders.collect{|folder| folder.fullPath.withoutTrailingSlash }
		.reject{|path| path.basename.beginsWith(".") }.sort
	}

	// a file's data, read with RadLiteral (never run), or \unread. In a
	// routine of its own: a failure answers \unread and leaves the caller as
	// it was (the try gotcha in CLAUDE.md)
	*prMissingRead {arg path;
		var data, failed = true;
		Routine {
			try {
				data = RadLiteral.read(File.readAllString(path));
				failed = false;
			} { failed = true };
			nil
		}.next;
		^if(failed, { \unread }, { data })
	}

	*prMissingIsName {arg value; ^value.isKindOf(Symbol) or: { value.isString } }

	// whether the block def plays its sound file with PV_PlayBuf, so reads it
	// from Play/scpv/<folder>: as Block.play reads the def and
	// BStore.setBufferID decides (PlayBuf.ar first). A def not on this Mac:
	// false, said nothing
	*prMissingIsScpv {arg def;
		var func = SynthFile.new(\synth, \block, (excludeLibs ? []).reject{|lib| lib == "Main" })
		.read(def.asSymbol, false), string;
		if(func.isNil, { ^false });
		string = func.cs;
		^string.find("PlayBuf.ar(").isNil and: { string.find("PV_PlayBuf").notNil }
	}

	// the files a preset's data names, each given to func: func.(\play, name,
	// folder) (folder nil when the preset keeps none; \scpv for the sound file
	// of a block whose def plays with PV_PlayBuf) or func.(\ir, name). scpv:
	// inside such a block
	//   (play: name, folder: f), (cue: name, folder: f)   a unit's sound file
	//   (ir: name)                                         a unit's impulse response
	//   (rec: N, file: name)                               a recording a session names
	//   [\convrev, name, size]                             an older preset's
	//   [\play, \audio, name], [\cue, \cue1, name]         an older preset's sound file
	*prMissingScan {arg data, func, scpv = false;
		case
		{ data.isKindOf(Dictionary) } {
			if(scpv.not and: { data[\kind] == \block } and: { this.prMissingIsName(data[\def]) }, {
				scpv = this.prMissingIsScpv(data[\def]) });
			[\play, \cue].do{|key|
				var name = data[key];
				if(this.prMissingIsName(name), {
					func.(if(scpv and: { key == \play } and: { data[\folder].notNil }, { \scpv }, { \play }),
						name, data[\folder]) });
			};
			if(this.prMissingIsName(data[\ir]), { func.(\ir, data[\ir]) });
			//a recording a session names (piece 7a), kept in Play/recordings
			if(data[\rec].notNil and: { this.prMissingIsName(data[\file]) }, {
				func.(\play, data[\file], "recordings") });
			data.do{|value| this.prMissingScan(value, func, scpv) };
		}
		{ data.isArray and: { data.isString.not } } {
			case
			{ data.size >= 2 and: { data[0] == \convrev } and: { this.prMissingIsName(data[1]) } } {
				func.(\ir, data[1]) }
			{ data.size == 3 and: { [\play, \cue].includes(data[0]) } and: { this.prMissingIsName(data[2]) } } {
				func.(\play, data[2], nil) };
			data.do{|value| this.prMissingScan(value, func, scpv) };
		};
	}
}
