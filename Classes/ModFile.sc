ModFile : Radicles {var <filePath, <libArr, <libRoots, fileKind, unitType;
	classvar <>failedFiles;

	* new {arg file=\synth, class=\filter, exclude;
		^super.new.initFile(file, class, exclude);
	}

	// libRoots: the folder of each library read, Main first (nil when Main is
	// excluded), in step with [filePath] ++ libArr
	initFile {arg file, class, exclude;
		fileKind = file;
		unitType = class.asString.firstToUpper;
		if(exclude.isNil or: { exclude.indexOfEqual("Main").isNil }, {
			filePath =  this.whichFile(file, class);
			libRoots = [mainPath];
		}, {
			libRoots = [nil];
		});
		libArr = this.loadLibs(file, class, exclude);
	}

	whichFile {arg file, class, thisPath;
		var dir, existFiles, fileName, classString, modPath, dash;
		dash = "/";
		Platform.case(\windows,   {dash = "\\"; });
		case
		{file == \synth} { modPath = dash ++ "Files" ++ dash ++ "SynthFiles" ++ dash}
		{file == \spec} { modPath = dash ++ "Files" ++ dash ++ "SpecFiles" ++ dash}
		{file == \control} { modPath = dash ++ "Files" ++ dash ++ "ControlFiles" ++ dash}
		{file == \data} { modPath = dash ++ "Files" ++ dash ++ "DataFiles" ++ dash}
		{file == \description} { modPath = dash ++ "Files" ++ dash ++ "DescriptionFiles" ++ dash}
		{file == \synthdef} { modPath = dash ++ "Files" ++ dash ++ "SynthDefFiles" ++ dash}
		{file == \preset} { modPath = dash ++ "Settings" ++ dash ++ "Presets" ++ dash}
		;
		thisPath ?? {if(file == \preset, {thisPath = filesPath}, {thisPath = mainPath});};
		dir = (thisPath ++ modPath);
		PathName(dir).files.do{|item|
			existFiles = existFiles.add(item.fileNameWithoutDoubleExtension.asSymbol);
		};
		classString = class.asString.firstToUpper;
		if(existFiles.notNil and: { existFiles.includes(classString.asSymbol) }, {
			fileName = (class.asString.firstToUpper ++ ".scd");
			^(dir ++ fileName);
		}, {
			// a library in the new layout keeps this type's units as unit
			// files (Files/<Type>/), or has no old files of units at all
			if(ModFile.unitKind(file) and: {
				File.exists(thisPath +/+ "Files" +/+ classString)
				or: { File.exists(thisPath +/+ "Files" +/+ "SynthDefFiles").not } }, {
				^nil
			});
			"Class not found".radwarn;
		});
	}

	// ---- unit files (design note docs/design/library-files.md) ----
	// A unit can be one file, Files/<Type>/<name>.scd, holding
	// (desc: "...", def: {... -> specs ...}, specs: [...]): desc and specs may
	// be left out. The four readers answer from it as from the old files: the
	// definition (SynthDefFile), the plain function and the specs worked out
	// from it (SynthFile, SpecFile; specs: added after those of the
	// arguments), the description (DescriptionFile). Worked out when the unit
	// is read; nothing is kept. In one library a unit file wins over an old
	// entry of the same name; Main first, then the libraries, as before.

	// the kinds of file a unit file stands for
	*unitKind {arg file;
		^[\synth, \spec, \description, \synthdef].includes(file)
	}

	// a unit file as an Event, or nil when it does not load or is not a unit
	// file: then said, once for each file until it loads again (as loadFile).
	// A file that parses but fails when it runs did not load either: its
	// error is posted and caught, or it would stop every list of names, and
	// so every fx. It runs in a routine of its own, as radrun does: a try
	// around loadPath, which throws the error again, left the stack wrong
	// for the caller (the try gotcha in CLAUDE.md, seen 10 Dec 2026).
	*loadUnit {arg path;
		var result, shown, func, routine;
		if(File.exists(path), {
			func = File.readAllString(path).compile;
			if(func.notNil, {
				routine = Routine {
					result = try { func.value } {|error|
						("In file: " ++ path).postln;
						error.reportError;
						nil
					};
					nil
				};
				routine.next;
			});
		});
		failedFiles = failedFiles ?? { Set.new };
		if(result.isKindOf(Dictionary) and: { result[\def].isKindOf(Function) }
			and: { result[\desc].isNil or: { result[\desc].isString } }
			and: { result[\specs].isNil or: { result[\specs].isKindOf(Array) } }, {
				failedFiles.remove(path.asSymbol);
				^result
		});
		if(File.exists(path) and: { failedFiles.includes(path.asSymbol).not }, {
			failedFiles.add(path.asSymbol);
			shown = path.asString.split(Platform.pathSeparator).reject(_.isEmpty).keep(-4).join("/");
			Radicles.problem("the library file " ++ shown
				++ " did not load: what it holds is missing until it is put right");
		});
		^nil
	}

	// what a loaded unit file gives for one kind of file, or nil (no specs,
	// no description)
	*unitValue {arg unit, file;
		var def = unit[\def], specs;
		^case
		{ file == \synthdef } { def }
		{ file == \synth } { def.specFunc }
		{ file == \spec } {
			specs = def.specArr;
			if(specs.isNil and: { unit[\specs].isNil }, { nil }, { (specs ? []) ++ (unit[\specs] ? []) })
		}
		{ file == \description } { unit[\desc] }
		{ nil };
	}

	// the unit files of one library for this type: [[name, path], ...] by
	// name (the file name kept as it is: a key is the file's name exactly)
	prUnitFiles {arg root;
		var dir;
		if(root.isNil or: { ModFile.unitKind(fileKind).not }, { ^[] });
		dir = root +/+ "Files" +/+ unitType;
		if(File.exists(dir).not, { ^[] });
		^(dir +/+ "*.scd").pathMatch.sort.collect{|path|
			[path.basename.splitext[0].asSymbol, path] };
	}

	// one library's entries, [[name, value], ...]: the old file's, a unit
	// file's in place of an old entry of its name, then the other unit files.
	// A unit file that does not load is left out (the old entry, if any,
	// stays); one that loads but has nothing for this kind of file (no
	// description) takes the old entry's place with nothing.
	prLibEntries {arg path, root;
		var old, units, loaded, result;
		old = ModFile.loadFile(path);
		units = this.prUnitFiles(root);
		if(units.isEmpty, { ^old });
		loaded = IdentityDictionary.new;
		units.do{|item| ModFile.loadUnit(item[1]) !? {|unit| loaded[item[0]] = unit } };
		result = [];
		old.do{|entry|
			if(loaded[entry[0]].isNil, { result = result.add(entry) }, {
				ModFile.unitValue(loaded[entry[0]], fileKind) !? {|value|
					result = result.add([entry[0], value]) };
				loaded.removeAt(entry[0]);
			});
		};
		units.do{|item|
			loaded[item[0]] !? {|unit|
				ModFile.unitValue(unit, fileKind) !? {|value| result = result.add([item[0], value]) };
			};
		};
		if(old.isNil and: { result.isEmpty }, { ^nil });
		^result
	}

	writeArray {arg path;
		^path.loadPath;
	}

	// a library file as its list. A file that is there and does not load (an
	// error in it, or more in one unit than SuperCollider compiles) used to
	// leave its units out without a word: it is now said, once for each file
	// until it loads again (decided 8 Dec 2026).
	*loadFile {arg path;
		var result, shown;
		if(path.isNil, { ^nil });
		result = path.loadPath;
		failedFiles = failedFiles ?? { Set.new };
		if(result.isKindOf(Array), { failedFiles.remove(path.asSymbol); ^result });
		if(File.exists(path) and: { failedFiles.includes(path.asSymbol).not }, {
			failedFiles.add(path.asSymbol);
			shown = path.asString.split(Platform.pathSeparator).reject(_.isEmpty).keep(-4).join("/");
			Radicles.problem("the library file " ++ shown
				++ " did not load: what it holds is missing until it is put right");
		});
		^nil
	}

	array {var resultArr, mainLib;
		mainLib = this.prLibEntries(filePath, libRoots[0]);
		resultArr = mainLib;
		if(libArr.notNil, {
			if(libArr.notEmpty, {
				libArr.do{|item, index|
					resultArr = resultArr ++ this.prLibEntries(item, libRoots[index + 1]);
				};
				resultArr = resultArr.atAll(resultArr.flop[0].rejectSame.collect{|item|
					resultArr.flop[0].indicesOfEqual(item)[0]}
				);
			});
		});
		^resultArr;
	}

	keys {var arr;
		arr = this.array;
		if(arr.notNil, {
			^arr.flop[0];
		}, {^arr});
	}

	read {arg key, warn=true;
		var arr, index, sys, result;
		if(key.isNil, {
			result = this.keys;
		}, {
			// a unit asked by name: only its own unit file is read
			if(ModFile.unitKind(fileKind), { ^this.prReadUnit(key, warn) });
			arr = this.array;
			if(arr.notNil, {
				index = arr.flop[0].indexOf(key);
				if(index.notNil, {
					result = arr[index][1];
				}, {
					if(warn, {
						"Key not found".radwarn;
					});
				});
			}, {result = nil});
		});
		^result;
	}

	post {arg key;
		this.read(key).cs.postln;
	}

	// read for one unit, as read gives it from array, reading no unit file
	// but the one asked for: the old files are all loaded, as before (and
	// said if they do not load); then, library by library, the unit file of
	// that name, else the old entry.
	prReadUnit {arg key, warn=true;
		var files, olds, found = false, result, any = false;
		files = [filePath] ++ (libArr ? []);
		olds = files.collect{|path| ModFile.loadFile(path) };
		files.do{|path, index|
			var unitPath, unit, entry;
			if(found.not, {
				unitPath = this.prUnitFiles(libRoots[index]).detect{|item| item[0] === key } !? (_[1]);
				if(unitPath.notNil or: { olds[index].notNil }, { any = true });
				unit = unitPath !? { ModFile.loadUnit(unitPath) };
				if(unit.notNil, {
					//(a unit file with nothing for this kind, no description:
					//the next library, as array has it)
					result = ModFile.unitValue(unit, fileKind);
					found = result.notNil;
				}, {
					entry = olds[index] !? {|old| old.detect{|item| item[0] === key } };
					if(entry.notNil, { result = entry[1]; found = true });
				});
			});
		};
		if(found.not and: { any } and: { warn }, { "Key not found".radwarn });
		^result
	}

	// ---- writing and removing unit files (piece 3) ----
	// SynthDefFile.write writes one unit file, Files/<Type>/<name>.scd, and
	// no copies; SynthDefFile.remove deletes it. A library that still has
	// old files of units is converted first, all of it: each unit's file is
	// made from its four old entries and read back, and only when every unit
	// gives what its old entries gave are the files written and the old ones
	// removed (git keeps them). Otherwise nothing changes and the
	// differences are said. (The converter of piece 4 lists more and can
	// keep the old files; this is the part writing needs.)

	// the library to write to: [name, folder], or nil (said). nil is
	// UserLib; a number counts Main as 0, then RadiclesLibs' folders (as
	// before); a name is "Main" or a folder of RadiclesLibs
	*prLibrary {arg lib;
		var names = Radicles.libraries, name;
		lib = lib ? "UserLib";
		name = if(lib.isNumber, { names[lib] }, { names.detect{|item| item == lib.asString } });
		if(name.isNil, { ("There is no library " ++ lib.asString).radwarn; ^nil });
		^[name, if(name == "Main", { mainPath }, { libPath +/+ name })]
	}

	*prUnitPath {arg root, class, key;
		^root +/+ "Files" +/+ class.asString.firstToUpper +/+ (key.asString ++ ".scd")
	}

	// the names of a library's unit files of one type, as the files are named
	*prUnitNames {arg root, class;
		^(root +/+ "Files" +/+ class.asString.firstToUpper +/+ "*.scd").pathMatch.collect{|path|
			path.basename.splitext[0] }
	}

	// the old folders of units, with the kind of file each holds
	*prOldFolders {
		^[[\synthdef, "SynthDefFiles"], [\synth, "SynthFiles"], [\spec, "SpecFiles"],
			[\description, "DescriptionFiles"]]
	}

	// a library's old files of units (SynthFiles/Point.scd and
	// SpecFiles/Common.scd are not units: they stay)
	*prOldUnitFiles {arg root;
		^ModFile.prOldFolders.collect{|item|
			(root +/+ "Files" +/+ item[1] +/+ "*.scd").pathMatch.reject{|path|
				var type = path.basename.splitext[0];
				(item[1] == "SynthFiles" and: { type == "Point" })
				or: { item[1] == "SpecFiles" and: { type == "Common" } }
			}
		}.flatten(1)
	}

	// the old entry of a name in one of a library's old files, or nil
	*prOldEntries {arg root, folder, class;
		var path = root +/+ "Files" +/+ folder +/+ (class.asString.firstToUpper ++ ".scd");
		^if(File.exists(path), { ModFile.loadFile(path) }, { nil })
	}

	// is the unit in this library: a unit file of that name, or an old
	// definition of it
	*prInLibrary {arg root, class, key;
		^ModFile.prUnitNames(root, class).includesEqual(key.asString)
		or: { (ModFile.prOldEntries(root, "SynthDefFiles", class) ? []).any{|item| item[0] == key } }
	}

	// another unit of the type whose name differs from key only by capitals
	// (macOS keeps one file for both), or nil
	*prCapitalsClash {arg root, class, key;
		var name = key.asString;
		^(ModFile.prUnitNames(root, class)
			++ (ModFile.prOldEntries(root, "SynthDefFiles", class) ? []).collect{|item| item[0].asString })
		.detect{|other| other != name and: { other.toLower == name.toLower } }
	}

	// the text of a unit file; desc and specs left out when there are none
	*unitText {arg def, desc, specs;
		^"(\n" ++ (desc !? { "desc: " ++ desc.asString.cs ++ ",\n" } ? "")
		++ "def: " ++ def.cs
		++ (if(specs.notNil and: { specs.notEmpty }, { ",\nspecs: " ++ specs.cs }, { "" }))
		++ "\n)\n"
	}

	*prWriteUnit {arg path, text;
		File.mkdir(path.dirname);
		File.use(path, "w", {|file| file.write(text) });
		failedFiles !? { failedFiles.remove(path.asSymbol) };
	}

	// convert a library in the old layout to unit files (above): true when
	// it has no old files of units left, false when it could not (said)
	*prConvert {arg name, root;
		var oldFiles, types = [], units = [], problems = [];
		oldFiles = ModFile.prOldUnitFiles(root);
		if(oldFiles.isEmpty, { ^true });
		oldFiles.do{|path| var type = path.basename.splitext[0];
			if(types.includesEqual(type).not, { types = types.add(type) }) };
		types.sort.do{|type|
			var old = IdentityDictionary.new, defs, have, lookup;
			ModFile.prOldFolders.do{|item|
				var path = root +/+ "Files" +/+ item[1] +/+ (type ++ ".scd"), entries;
				if(oldFiles.includesEqual(path), {
					entries = ModFile.loadFile(path);
					if(entries.isNil, { problems = problems.add(item[1] ++ "/" ++ type ++ ".scd does not load") },
						{ old[item[0]] = entries });
				});
			};
			defs = old[\synthdef] ? [];
			// a unit file already there wins over the old entries of its name
			have = ModFile.prUnitNames(root, type);
			[\synth, \spec, \description].do{|kind|
				(old[kind] ? []).do{|entry|
					if(defs.any{|item| item[0] == entry[0] }.not
						and: { have.includesEqual(entry[0].asString).not }, {
							problems = problems.add(type ++ "/" ++ entry[0].asString ++ " has no definition")
					});
				};
			};
			lookup = {|kind, key| (old[kind] ? []).detect{|item| item[0] == key } !? {|item| item[1] } };
			defs.do{|entry|
				var key = entry[0], def = entry[1], derived, extras, text, unit, differ, clash;
				if(have.includesEqual(key.asString).not, {
					clash = (have ++ defs.collect{|item| item[0].asString }).detect{|other|
						other != key.asString and: { other.toLower == key.asString.toLower } };
					case
					{ def.isKindOf(Function).not } {
						problems = problems.add(type ++ "/" ++ key.asString ++ " is not a function") }
					{ clash.notNil } {
						problems = problems.add(type ++ "/" ++ key.asString ++ " and " ++ clash
							++ " differ only in capitals") }
					{
						derived = def.specArr ? [];
						extras = (lookup.(\spec, key) ? []).reject{|spec|
							spec.isArray.not or: { derived.any{|item| item[0] == spec[0] } } };
						text = ModFile.unitText(def, lookup.(\description, key), extras);
						unit = text.interpret;
						differ = if(unit.isKindOf(Dictionary).not, { ["file"] }, {
							[\synthdef, \synth, \spec, \description].reject{|kind|
								ModFile.unitValue(unit, kind).cs
								== (if(kind == \synthdef, { def }, { lookup.(kind, key) })).cs
							}
						});
						if(differ.isEmpty, {
							units = units.add([ModFile.prUnitPath(root, type, key), text]);
						}, {
							problems = problems.add(type ++ "/" ++ key.asString ++ ": "
								++ differ.collect{|kind| ModFile.prOldFolders.detect{|item| item[0] == kind } !? (_[1]) ? kind }.join(", ")
								++ " differ from the definition");
						});
					};
				});
			};
		};
		if(problems.notEmpty, {
			Radicles.problem("the library " ++ name ++ " has old library files that could not be"
				++ " made into one file per unit, so nothing was changed: " ++ problems.join("; "));
			^false
		});
		units.do{|item| ModFile.prWriteUnit(item[0], item[1]) };
		oldFiles.do{|path| File.delete(path); failedFiles !? { failedFiles.remove(path.asSymbol) } };
		// an old folder left with nothing in it goes too
		ModFile.prOldFolders.do{|item|
			var dir = root +/+ "Files" +/+ item[1];
			if(File.exists(dir) and: { (dir +/+ "*").pathMatch.isEmpty }, { File.deleteAll(dir) });
		};
		Radicles.say("the library " ++ name ++ " now has one file per unit (Files/<Type>/<name>.scd): "
			++ units.size ++ " converted, its old library files removed");
		^true
	}

	// the text of a library file: one unit per line, each as its own piece of
	// code ({ ... }.value). SuperCollider allows about 256 functions in one
	// piece of code, and written as one array a library's specs reached that
	// (RAVE, 7 Dec 2026): the file then did not load, and none of its units had
	// specs. The limit now applies to each unit. A file written the old way
	// still loads; a line is also what git shows when one unit changes.
	*fileText {arg arr;
		if(arr.isKindOf(Array).not, { ^arr.cs });
		if(arr.isEmpty, { ^"[]" });
		^"[\n" ++ arr.collect{|item| "{ " ++ item.cs ++ " }.value" }.join(",\n") ++ "\n]\n"
	}

	writeFunc  {arg arr, path, post=true;
		var file;
		file = File(path, "w+");
		file.write(ModFile.fileText(arr));
		file.close;
		if(post, {
			"Updated file".postln;
		});
	}

	write {arg key, dataArr, window=true, func, path, post=true;
		var arrayFromFile, writeFunc, keyIndex;
		/*path ?? {path = filePath};*/
		path ?? {path = Radicles.getLib("UserLib"); };
		if(path.isNumber, {
			path = ([filePath] ++ libArr)[path];
		});
		arrayFromFile = this.writeArray(path);
		if(arrayFromFile.notNil, {
			// the entry in this file; a name that is only elsewhere (another
			// library, or a unit file) is not replaced, and is said, with the
			// window or without (it used to stop with an error without)
			keyIndex = arrayFromFile.detectIndex{|item| item[0] == key };
			if(keyIndex.notNil, {
				if(window, {
					Window.warnQuestion(("This key already exists: " ++
						"Are you sure you want to replace it?"), {
						arrayFromFile[keyIndex] = [key, dataArr];
						this.writeFunc(arrayFromFile, path, post);
						func.();
					});
				}, {
					arrayFromFile[keyIndex] = [key, dataArr];
					this.writeFunc(arrayFromFile, path, post);
				});
			}, {
				if((this.keys ? []).includes(key), {
					"This fx name already exists in another library".radwarn;
					^nil
				});
				arrayFromFile = arrayFromFile.add([key, dataArr]);
				this.writeFunc(arrayFromFile, path, post);
				func.();
			});
		}, {^arrayFromFile});
	}

	remove {arg key, window=true, func, path, post=true;
		var arrayFromFile, writeFunc, keyIndex, file;
		/*arrayFromFile = this.array;*/
		/*path ?? {path = filePath};*/
		path ?? {path = Radicles.getLib("UserLib")};
		if(path.isNumber, {
			path = ([filePath] ++ libArr)[path];
		});
		arrayFromFile = this.writeArray(path);

		if(arrayFromFile.notNil, {
			keyIndex = arrayFromFile.detectIndex{|item| item[0] == key };
			if(keyIndex.notNil, {
				if(window, {
					Window.warnQuestion(("Are you sure you want to remove this key?"), {
						arrayFromFile.removeAt(keyIndex);
						this.writeFunc(arrayFromFile, path, post);
						func.();
					});
				}, {
					arrayFromFile.removeAt(keyIndex);
					this.writeFunc(arrayFromFile, path, post);
					func.();
				});
			}, {
				"Key not found".radwarn;
			});
		}, {^arrayFromFile});
	}

	*all {var file, arr;
		file = this.path;
		PathName.new(file.dirname).files.do{|item|
			arr = arr.add(item.fileNameWithoutExtension.toLower.asSymbol)};
		^arr
	}

	loadLibs {arg file, class, exclude;
		var libsFolder, libsFiles, libFolderPath;
		libsFolder = PathName(libPath).folders;
		libsFolder = libsFolder.reject({|item| item.folderName == ".git" });
		if(libsFolder.notEmpty, {
			if(exclude.isNil, {
				libsFiles = libsFolder.collect{|item|
					libFolderPath  = item.pathOnly;
					libFolderPath = libFolderPath.copyFromStart(libFolderPath.size-2);
					libRoots = libRoots.add(libFolderPath);
					this.whichFile(file, class, libFolderPath;);
				};
			}, {
				libsFolder.do{|item|
					if(exclude.indexOfEqual(item.folderName).notNil.not, {
						libFolderPath  = item.pathOnly;
						libFolderPath = libFolderPath.copyFromStart(libFolderPath.size-2);
						libRoots = libRoots.add(libFolderPath);
						libsFiles = libsFiles.add(this.whichFile(file, class, libFolderPath;););
					});
				}
			});
			^libsFiles;
		}, {
			^libsFolder;
		});
	}

}

SynthFile : ModFile {

	*path {arg class=\filter, exclude;
		var synthFile;
		synthFile = this.new(\synth, class, exclude);
		^synthFile.filePath;
	}

	* read {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\synth, class, exclude);
		^synthFile.read(key);
	}

	* postAll {arg class=\filter, exclude;
		this.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			this.post(class, item, exclude) }
	}

	* post {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\synth, class, exclude);
		^synthFile.post(key);
	}

	* write {arg class=\filter, key, dataArr, win=true, path, post=true;
		var synthFile;
		synthFile = this.new(\synth, class);
		^synthFile.write(key, dataArr, win, path: path, post: post);
	}

	* remove {arg class=\filter, key, win=true, exclude, path, post;
		var synthFile;
		synthFile = this.new(\synth, class, exclude);
		^synthFile.remove(key, win, path: path, post: post);
	}

	* string {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\synth, class, exclude);
		^synthFile.read(key).cs;
	}

}

SpecFile : ModFile {classvar specArr;

	*path {arg class=\filter, exclude;
		var synthFile;
		synthFile = this.new(\spec, class, exclude);
		^synthFile.filePath;
	}

	* read {arg class=\filter, key, warn=true, exclude;
		var synthFile;
		synthFile = this.new(\spec, class, exclude);
		^synthFile.read(key, warn);
	}

	* post {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\spec, class, exclude);
		^synthFile.post(key);
	}

	* postAll {arg class=\filter, exclude;
		this.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			this.post(class, item, exclude) }
	}

	* write {arg class=\filter, key, dataArr, win=true, path, post=true;
		var synthFile;
		synthFile = this.new(\spec, class);
		^synthFile.write(key, dataArr, win, path: path, post: post);
	}

	* remove {arg class=\filter, key, win=true, exclude, path, post;
		var synthFile;
		synthFile = this.new(\spec, class, exclude);
		^synthFile.remove(key, win, path: path, post: post);
	}

	*specs {arg class=\filter, key, exclude;
		specArr = this.read(class, key, exclude).collect{ |item| item.funcSpec };
		^super.new(\spec, class, exclude);
	}

	map {arg index, value;
		^specArr[index].(value);
	}

	* string {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\spec, class, exclude);
		^synthFile.read(key).cs;
	}

}

ControlFile : ModFile {

	*path {arg class=\map, exclude;
		var synthFile;
		synthFile = this.new(\control, class, exclude);
		^synthFile.filePath;
	}

	* read {arg class=\map, key, exclude;
		var synthFile;
		synthFile = this.new(\control, class, exclude);
		^synthFile.read(key);
	}

	* post {arg class=\map, key, exclude;
		var synthFile;
		synthFile = this.new(\control, class, exclude);
		^synthFile.post(key);
	}

	* postAll {arg class=\map, exclude;
		this.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			this.post(class, item, exclude) }
	}

	* write {arg class=\map, key, dataArr, win=true, path, post=true;
		var synthFile;
		synthFile = this.new(\control, class);
		^synthFile.write(key, dataArr, win, path: path, post: post);
	}

	* remove {arg class=\map, key, win=true, exclude, path, post;
		var synthFile;
		synthFile = this.new(\control, class, exclude);
		^synthFile.remove(key, win, path: path, post: post);
	}

	* string {arg class=\map, key, exclude;
		var synthFile;
		synthFile = this.new(\control, class, exclude);
		^synthFile.read(key).cs;
	}

}

DataFile : ModFile {

	*path {arg class=\sampler, exclude;
		var synthFile;
		synthFile = this.new(\data, class, exclude);
		^synthFile.filePath;
	}

	* read {arg class=\sampler, key, exclude;
		var synthFile;
		synthFile = this.new(\data, class, exclude);
		^synthFile.read(key);
	}

	* post {arg class=\sampler, key, exclude;
		var synthFile;
		synthFile = this.new(\data, class);
		^synthFile.post(key);
	}

	* postAll {arg class=\sampler, exclude;
		this.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			this.post(class, item, exclude) }
	}

	* write {arg class=\sampler, key, dataArr, win=true, path, post=true;
		var synthFile;
		synthFile = this.new(\data, class);
		^synthFile.write(key, dataArr, win, path: path, post: post);
	}

	* remove {arg class=\sampler, key, win=true, exclude, path, post;
		var synthFile;
		synthFile = this.new(\data, class, exclude);
		^synthFile.remove(key, win, path: path, post: post);
	}

	* string {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\data, class, exclude);
		^synthFile.read(key).cs;
	}

}

DescriptionFile : ModFile {

	*path {arg class=\filter, exclude;
		var synthFile;
		synthFile = this.new(\description, class, exclude);
		^synthFile.filePath;
	}

	* read {arg class=\filter, key, warn=true, exclude;
		var synthFile;
		synthFile = this.new(\description, class, exclude);
		^synthFile.read(key, warn);
	}

	* post {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\description, class, exclude);
		^synthFile.post(key);
	}

	* postAll {arg class=\filter, exclude;
		this.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			this.post(class, item, exclude) }
	}

	* write {arg class=\filter, key, dataArr, win=true, path, post=true;
		var synthFile;
		synthFile = this.new(\description, class);
		^synthFile.write(key, dataArr, win, path: path, post: post);
	}

	* remove {arg class=\filter, key, win=true, exclude, path, post;
		var synthFile;
		synthFile = this.new(\description, class, exclude);
		^synthFile.remove(key, win, path: path, post: post);
	}

	* string {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = this.new(\description, class, exclude);
		^synthFile.read(key).cs;
	}

}

PresetFile : ModFile {

	*path {arg class=\bstore, exclude;
		var presetFile;
		presetFile = this.new(\preset, class, exclude);
		^presetFile.filePath;
	}

	* read {arg class=\bstore, key, exclude;
		var presetFile;
		presetFile = this.new(\preset, class, exclude);
		^presetFile.read(key);
	}

	* post {arg class=\bstore, key, exclude;
		var presetFile;
		presetFile = this.new(\preset, class, exclude);
		^presetFile.post(key);
	}

	* postAll {arg class=\bstore, exclude;
		this.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			this.post(class, item, exclude) }
	}

	* readAll {arg class=\bstore, exclude;
		^this.read(class, exclude: exclude).collect{|item|
			[item, this.read(class, item, exclude)] }
	}

	* write {arg class=\bstore, key, dataArr, win=true, path, post=true;
		var presetFile;
		path ?? {path = 0};
		presetFile = this.new(\preset, class);
		^presetFile.write(key, dataArr, win, path: path, post: post);
	}

	* remove {arg class=\bstore, key, win=true, exclude, path, post=true;
		var presetFile;
		presetFile = this.new(\preset, class, exclude);
		^presetFile.remove(key, win, path: path, post: post);
	}

	* string {arg class=\filter, key, exclude;
		var presetFile;
		presetFile = this.new(\preset, class, exclude);
		^presetFile.read(key).cs;
	}

}

SynthDefFile {

	*path {arg class=\filter, exclude;
		var synthFile;
		synthFile = ModFile.new(\synthdef, class, exclude);
		^synthFile.filePath;
	}

	* read {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = ModFile.new(\synthdef, class, exclude);
		^synthFile.read(key);
	}

	* postAll {arg class=\filter, exclude;
		ModFile.read(class, exclude: exclude).do{|item| (item.cs ++ " -> ").post;
			ModFile.post(class, item, exclude) }
	}

	* post {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = ModFile.new(\synthdef, class, exclude);
		^synthFile.post(key);
	}

	* info {arg class=\filter, key, exclude;
		var string;
		string = [class, key, this.read(class, key, exclude),
			DescriptionFile.read(class, key, exclude: exclude)].cs;
		string = string.replaceAt("(", 0).replaceAt(")", string.size-1);
		^string;
	}

	// one unit file, Files/<Type>/<key>.scd, in the library given (a name,
	// "RAVE", or a number as before; UserLib when not given), converting
	// that library first if it is in the old layout (ModFile.prConvert).
	// extraArgs: specs of controls that are not arguments (specs: in the
	// file). A unit already in the library is replaced after a question in
	// a window; window: false replaces it without asking. A name that is in
	// another library only is not written. Answers the file's path when it
	// was written now, else nil.
	* write {arg class=\filter, key, dataArr, desc, path, post=true, extraArgs, window=true;
		var lib, root, unitPath, clash, done, act;
		if(dataArr.specArr.isNil, {
			"You need to provide at least one argument and spec".radwarn;
			^nil
		});
		lib = ModFile.prLibrary(path) ?? { ^nil };
		root = lib[1];
		key = key.asSymbol;
		clash = ModFile.prCapitalsClash(root, class, key);
		if(clash.notNil, {
			("The name " ++ key ++ " differs from " ++ clash
				++ " only in capitals: give it another name").radwarn;
			^nil
		});
		unitPath = ModFile.prUnitPath(root, class, key);
		act = {
			if(ModFile.prConvert(lib[0], root), {
				ModFile.prWriteUnit(unitPath, ModFile.unitText(dataArr, desc, extraArgs));
				if(post, { "Updated file".postln });
				done = unitPath;
			});
		};
		if(ModFile.prInLibrary(root, class, key), {
			if(window, {
				Window.warnQuestion(("This key already exists: " ++
					"Are you sure you want to replace it?"), act);
			}, act);
		}, {
			if((ModFile.new(\synthdef, class).keys ? []).includes(key), {
				"This fx name already exists in another library".radwarn;
			}, act);
		});
		^done
	}

	// deletes the unit's file from the library given (as write), converting
	// that library first if it is in the old layout; asks in a window first
	// unless window: false. exclude is not used (kept for the order of the
	// arguments).
	* remove {arg class=\filter, key, exclude, path, window=true;
		var lib, root, act;
		lib = ModFile.prLibrary(path) ?? { ^nil };
		root = lib[1];
		key = key.asSymbol;
		if(ModFile.prInLibrary(root, class, key).not, {
			"Key not found".radwarn;
			^nil
		});
		act = {
			var unitPath = ModFile.prUnitPath(root, class, key);
			if(ModFile.prConvert(lib[0], root), {
				File.delete(unitPath);
				ModFile.failedFiles !? {|failed| failed.remove(unitPath.asSymbol) };
				"Updated file".postln;
			});
		};
		if(window, {
			Window.warnQuestion(("Are you sure you want to remove this key?"), act);
		}, act);
	}

	* string {arg class=\filter, key, exclude;
		var synthFile;
		synthFile = ModFile.new(\synthdef, class, exclude);
		^synthFile.read(key).cs;
	}

	* list {arg class=\filter, key, exclude;
		var synthFile, list;
		synthFile = ModFile.new(\synthdef, class, exclude);
		list = synthFile.read(key).sort;
		list.dopostln;
		^list;
	}

}