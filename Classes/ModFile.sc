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
			keyIndex = arrayFromFile.flop[0].indexOf(key);
			if(this.array.flop[0].includes(key), {
				if(window, {
					Window.warnQuestion(("This key already exists: " ++
						"Are you sure you want to replace it?"), {
						if(keyIndex.notNil, {
							arrayFromFile[keyIndex] = [key, dataArr];
							this.writeFunc(arrayFromFile, path, post);
							func.();
						}, {
							"This fx name already exists in another library".radwarn;
						});
					});
				}, {
					arrayFromFile[keyIndex] = [key, dataArr];
					this.writeFunc(arrayFromFile, path, post);
				});
			}, {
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
			keyIndex = arrayFromFile.flop[0].indexOf(key);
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

	* write {arg class=\filter, key, dataArr, desc, path, post=true, extraArgs;
		var synthFile, arguments;
		synthFile = ModFile.new(\synthdef, class);
		if(dataArr.specArr.notNil, {
			if(extraArgs.notNil, {arguments =  dataArr.specArr ++ extraArgs},
				arguments =  dataArr.specArr;
			);
			^synthFile.write(key, dataArr, true, {
				SynthFile.write(class, key, dataArr.specFunc, false, path, false);
				SpecFile.write(class, key, arguments, false, path, false);
				if(desc.notNil, {
					DescriptionFile.write(class, key, desc, false, path, false);
				});
			}, path: path, post: post);
		}, {
			"You need to provide at least one argument and spec".radwarn;
		});
	}

	* remove {arg class=\filter, key, exclude, path;
		var synthFile;
		Window.warnQuestion(("Are you sure you want to remove this key?"), {
		SynthFile.remove(class, key, false, exclude, path, false);
		SpecFile.remove(class, key, false, exclude, path, false);
		DescriptionFile.remove(class, key, false, exclude, path, false);
			synthFile = ModFile.new(\synthdef, class, exclude);
		 /*path ?? {path = synthFile.filePath};*/
			path ?? {path = Radicles.getLib("UserLib")};
		 if(path.isNumber, {
		 	path = ([synthFile.filePath] ++ synthFile.libArr)[path];
		 });
			 synthFile.remove(key, false, exclude, path);
		});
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