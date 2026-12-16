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
			// files (Files/<Type>/), or has no old files of units at all and
			// the type is one there is (a mistyped type is said, as before)
			if(ModFile.unitKind(file) and: {
				File.exists(thisPath +/+ "Files" +/+ classString)
				or: { File.exists(thisPath +/+ "Files" +/+ "SynthDefFiles").not
					and: { ModFile.unitTypes.includes(class.asString.toLower.asSymbol) } } }, {
				^nil
			});
			// (answered nil: falling off the end answered the ModFile itself,
			// taken for a path, an error after the warning)
			"Class not found".radwarn;
			^nil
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
		if(ModFile.prIsUnit(result), {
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

	// is what a unit file gave a unit: a def that is a function, desc a
	// String or left out, specs an Array or left out
	*prIsUnit {arg result;
		^result.isKindOf(Dictionary) and: { result[\def].isKindOf(Function) }
		and: { result[\desc].isNil or: { result[\desc].isString } }
		and: { result[\specs].isNil or: { result[\specs].isKindOf(Array) } }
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
	// no copies; SynthDefFile.remove deletes it. The old library files are
	// never changed (decided 10 Dec 2026: they stay until the library is
	// converted, piece 4): a unit file beside an old entry of its name wins
	// in the readers. Main is not written to (it is converted in piece 6).

	// the types a unit can be (Files/<Type>/)
	*unitTypes { ^[\block, \filter, \space] }

	// what is wrong with writing or removing this unit, or nil: the type,
	// the name (it is a file name: no folders, hidden files or wildcards)
	*prUnitProblem {arg class, key;
		var name = key.asString;
		case
		{ ModFile.unitTypes.includes(class.asString.toLower.asSymbol).not } {
			^("There is no unit type " ++ class.asString ++ ": it is one of "
				++ ModFile.unitTypes.join(", ")) }
		{ name.isEmpty or: { name.includes($/) } or: { name.first == $. }
			or: { name.any{|char| "*?[]{}".includes(char) } } } {
			^("The name " ++ name.cs ++ " cannot be a unit's file name: no /, no . at the"
				++ " start, none of * ? [ ] { }") };
		^nil
	}

	// the library to write to: [name, folder], or nil (said). nil is
	// UserLib; a number counts Main as 0, then RadiclesLibs' folders (as
	// before); a name is a folder of RadiclesLibs. Main is refused.
	*prLibrary {arg lib;
		var names = Radicles.libraries, name;
		lib = lib ? "UserLib";
		name = if(lib.isNumber, { names[lib] }, { names.detect{|item| item == lib.asString } });
		if(name.isNil, { ("There is no library " ++ lib.asString).radwarn; ^nil });
		if(name == "Main", {
			"Main's units are not written or removed here: write them to another library".radwarn;
			^nil
		});
		^[name, libPath +/+ name]
	}

	*prUnitPath {arg root, class, key;
		^root +/+ "Files" +/+ class.asString.firstToUpper +/+ (key.asString ++ ".scd")
	}

	// the names of a library's unit files of one type, as the files are named
	*prUnitNames {arg root, class;
		^(root +/+ "Files" +/+ class.asString.firstToUpper +/+ "*.scd").pathMatch.collect{|path|
			path.basename.splitext[0] }
	}

	// the names of one library's units of a type (root: the library's
	// folder), as Symbols: those of its old SynthFiles/<Type>.scd, then its
	// unit files (Files/<Type>/) not already named. For finding which
	// library holds a unit (RadUnit.libraryOf, RadUnit.prLibraryNames,
	// piece 5): the old file is read as those methods read it, silently;
	// no unit file is loaded, so a name is there even if its file has a
	// mistake (fx then says so).
	*libUnitNames {arg root, class;
		var type = class.asString.firstToUpper, path, names = [];
		if(root.isNil, { ^names });
		path = root +/+ "Files" +/+ "SynthFiles" +/+ (type ++ ".scd");
		if(File.exists(path), {
			(try { path.load } { nil }) !? {|arr|
				if(arr.isArray, { arr.do{|pair|
					if(pair.isArray and: { pair.notEmpty }, { names = names.add(pair[0].asSymbol) }) } }) };
		});
		ModFile.prUnitNames(root, class).do{|name|
			if(names.includes(name.asSymbol).not, { names = names.add(name.asSymbol) }) };
		^names
	}

	// the entries of a library's old definitions file of one type, or nil
	*prOldEntries {arg root, class;
		var path = root +/+ "Files" +/+ "SynthDefFiles" +/+ (class.asString.firstToUpper ++ ".scd");
		^if(File.exists(path), { ModFile.loadFile(path) }, { nil })
	}

	*prHasOld {arg root, class, key;
		^(ModFile.prOldEntries(root, class) ? []).any{|item| item[0] == key }
	}

	// another unit of the type whose name differs from key only by capitals
	// (macOS keeps one file for both), or nil
	*prCapitalsClash {arg root, class, key;
		var name = key.asString;
		^(ModFile.prUnitNames(root, class)
			++ (ModFile.prOldEntries(root, class) ? []).collect{|item| item[0].asString })
		.detect{|other| other != name and: { other.toLower == name.toLower } }
	}

	// the text of a unit file; desc and specs left out when there are none
	*unitText {arg def, desc, specs;
		^"(\n" ++ (desc !? { "desc: " ++ desc.cs ++ ",\n" } ? "")
		++ "def: " ++ def.cs
		++ (if(specs.notNil and: { specs.notEmpty }, { ",\nspecs: " ++ specs.cs }, { "" }))
		++ "\n)\n"
	}

	// a unit file's text as loadUnit gives it, or nil (nothing said):
	// compiled, then run in a routine of its own (as loadUnit), so an error
	// in it is caught, and checked as loadUnit checks it
	*prUnitFromText {arg text;
		var func = text.compile, result;
		if(func.isNil, { ^nil });
		Routine { result = try { func.value } { nil }; nil }.next;
		^if(ModFile.prIsUnit(result), { result }, { nil })
	}

	// does a loaded unit give this definition, these specs and this
	// description
	*prUnitGives {arg unit, def, specs, desc;
		^unit.notNil
		and: { ModFile.unitValue(unit, \synthdef).cs == def.cs }
		and: { ModFile.unitValue(unit, \spec).cs == specs.cs }
		and: { ModFile.unitValue(unit, \description).cs == desc.cs }
	}

	// write a unit file safely: first to <name>.scd.tmp beside it, read
	// back from the disk and checked; only then moved over the unit's file.
	// true, or false when it did not read back as written (said; the unit's
	// file is not touched). The .tmp file is removed on every path.
	*prWriteUnit {arg path, text, def, specs, desc;
		var tmp = path ++ ".tmp", ok = false;
		File.mkdir(path.dirname);
		{
			File.use(tmp, "w", {|file| file.write(text) });
			if(ModFile.prUnitGives(ModFile.prUnitFromText(File.readAllString(tmp)), def, specs, desc), {
				ok = ("mv -f " ++ tmp.shellQuote ++ " " ++ path.shellQuote).systemCmd == 0;
			});
		}.protect({ if(File.exists(tmp), { File.delete(tmp) }) });
		failedFiles !? { failedFiles.remove(path.asSymbol) };
		if(ok.not, {
			("The unit file " ++ path.basename ++ " did not read back as written: nothing was changed").radwarn;
		});
		^ok
	}

	// ---- the converter (piece 4) ----
	// SynthDefFile.convert writes a unit file for each unit of a library's
	// old files, beside them, and removes nothing (decided 10 Dec 2026: the
	// old files stay until a release carries the reader). Every unit's text
	// is made and checked first; only units that read back as the old files
	// give them are written.

	// one old file of a library (folder: SynthDefFiles, SynthFiles,
	// SpecFiles or DescriptionFiles) as [table, names, failed]: name -> value
	// (the first entry of a name, as the readers take it), the names in
	// order, and true when the file is there and did not load as a list (said
	// by loadFile): then it gave nothing, which is not the same as empty
	*prOldTable {arg root, folder, class;
		var path = root +/+ "Files" +/+ folder +/+ (class.asString.firstToUpper ++ ".scd");
		var table = IdentityDictionary.new, names = [], entries, failed = false;
		if(File.exists(path), {
			entries = ModFile.loadFile(path);
			failed = entries.isKindOf(Array).not;
		});
		entries.do{|item|
			var name;
			if(item.isKindOf(Array) and: { item.size >= 2 }, {
				name = item[0].asSymbol;
				if(names.includes(name).not, { names = names.add(name); table[name] = item[1] });
			});
		};
		^[table, names, failed]
	}

	// one unit to convert: [path, text, def, specs, desc] when its unit
	// file gives what the old files give (the definition, the plain function,
	// the specs, the description), else why not, as words. Specs of controls
	// that are not arguments go into specs:. It runs in a routine of its own
	// (a definition that cannot be read throws), as loadUnit does. hasSynth:
	// SynthFiles has an entry of this name.
	*prConvertUnit {arg root, class, key, def, synth, specs, desc, hasSynth = true;
		var result;
		Routine {
			result = try {
				var argNames, extras, own, text, unit;
				if(def.isKindOf(Function).not, { "its definition is not a function" }, {
					argNames = def.argNames ? [];
					extras = (specs ? []).reject{|item|
						item.isKindOf(Array) and: { item.notEmpty } and: { argNames.includes(item[0].asSymbol) } };
					// the specs the unit file gives, as unitValue works them out
					own = if(def.specArr.isNil and: { extras.isEmpty }, { nil }, { (def.specArr ? []) ++ extras });
					case
					// an open function (it uses a variable from outside it)
					// has no text of its own to write
					{ def.def.sourceCode.isNil or: { def.cs.contains("open Function") } }
					{ "its definition cannot be written as text" }
					{ hasSynth.not } { "its plain function is missing from SynthFiles" }
					{ def.specFunc.cs != synth.cs } { "its plain function in SynthFiles differs from its definition" }
					{ own.cs != specs.cs } { "its specs in SpecFiles differ from its definition's" }
					{
						text = ModFile.unitText(def, desc, if(extras.isEmpty, { nil }, { extras }));
						unit = ModFile.prUnitFromText(text);
						ModFile.prUnitGives(unit, def, specs, desc).not
						or: { ModFile.unitValue(unit, \synth).cs != synth.cs }
					} { "its unit file would not read back the same" }
					{ [ModFile.prUnitPath(root, class, key), text, def, specs, desc] };
				});
			} { "its definition could not be read" };
			nil
		}.next;
		^result
	}

	// what converting a library (its folder) would do: [write, left]; write
	// [[class, key, path, text, def, specs, desc], ...], left [[class, key,
	// why], ...]. Every name in any of the four old files of a unit type is
	// looked at, by type, in the order of the files. When one of a type's
	// four old files is there and does not load, every unit of the type is
	// left (what it would have given is not known); with no name to list,
	// the type is listed with the name *.
	*prConvertPlan {arg root;
		var write = [], left = [];
		ModFile.unitTypes.do{|class|
			var defs, synths, specs, descs, names, units, broken;
			defs = ModFile.prOldTable(root, "SynthDefFiles", class);
			synths = ModFile.prOldTable(root, "SynthFiles", class);
			specs = ModFile.prOldTable(root, "SpecFiles", class);
			descs = ModFile.prOldTable(root, "DescriptionFiles", class);
			// a copy: add may change the array it is given (defs[1] is used below)
			names = defs[1].copy;
			[synths, specs, descs].do{|table|
				table[1].do{|name| if(names.includes(name).not, { names = names.add(name) }) } };
			broken = [["SynthDefFiles", defs], ["SynthFiles", synths], ["SpecFiles", specs],
				["DescriptionFiles", descs]].detect{|item| item[1][2] } !? {|item|
					"its " ++ item[0] ++ " file did not load" };
			if(broken.notNil and: { names.isEmpty }, { names = ['*'] });
			units = ModFile.prUnitNames(root, class);
			names.do{|key|
				var clash, got;
				clash = if(broken.isNil, { ModFile.prCapitalsClash(root, class, key) });
				got = case
				{ broken.notNil } { broken }
				{ units.includesEqual(key.asString) } { "it already has a unit file" }
				{ defs[1].includes(key).not } { "it has no definition in SynthDefFiles" }
				{ ModFile.prUnitProblem(class, key).notNil } { "its name cannot be a unit's file name" }
				{ clash.notNil } { "its name differs from " ++ clash ++ " only in capitals" }
				{ ModFile.prConvertUnit(root, class, key, defs[0][key], synths[0][key],
					specs[0][key], descs[0][key], synths[1].includes(key)) };
				if(got.isString, { left = left.add([class, key, got]) }, {
					write = write.add([class, key] ++ got) });
			};
		};
		^[write, left]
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

	// func: called when the entry was written (a new key, or a replace the
	// question window agreed to)
	* write {arg class=\bstore, key, dataArr, win=true, path, post=true, func;
		var presetFile;
		path ?? {path = 0};
		presetFile = this.new(\preset, class);
		^presetFile.write(key, dataArr, win, func, path: path, post: post);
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
	// "RAVE", or a number as before; UserLib when not given; not Main). The
	// library's old files are not changed: the unit file wins over an old
	// entry of the same name. extraArgs: specs of controls that are not
	// arguments (specs: in the file). A unit already in the library is
	// replaced after a question in a window; window: false replaces it
	// without asking. A name that is in another library only is not
	// written. The file is checked before it is written and read back
	// after. Answers the file's path when it was written now, else nil.
	* write {arg class=\filter, key, dataArr, desc, path, post=true, extraArgs, window=true;
		var lib, root, unitPath, clash, done, act, problem, specs, text;
		if(dataArr.isKindOf(Function).not, {
			("The definition of " ++ key.asString ++ " is not a function").radwarn;
			^nil
		});
		if(dataArr.specArr.isNil or: { dataArr.specArr.isEmpty }, {
			"You need to provide at least one argument and spec".radwarn;
			^nil
		});
		problem = ModFile.prUnitProblem(class, key);
		if(problem.notNil, { problem.radwarn; ^nil });
		class = class.asString.toLower.asSymbol;
		lib = ModFile.prLibrary(path) ?? { ^nil };
		root = lib[1];
		key = key.asSymbol;
		desc = desc !? { desc.asString };
		clash = ModFile.prCapitalsClash(root, class, key);
		if(clash.notNil, {
			("The name " ++ key ++ " differs from " ++ clash
				++ " only in capitals: give it another name").radwarn;
			^nil
		});
		// the file's text, and what it must give when it is read
		specs = dataArr.specArr ++ (extraArgs ? []);
		text = ModFile.unitText(dataArr, desc, extraArgs);
		if(ModFile.prUnitGives(ModFile.prUnitFromText(text), dataArr, specs, desc).not, {
			("The unit " ++ key ++ " would not read back as written: nothing was written").radwarn;
			^nil
		});
		unitPath = ModFile.prUnitPath(root, class, key);
		act = {
			if(ModFile.prWriteUnit(unitPath, text, dataArr, specs, desc), {
				if(post, { "Updated file".postln });
				done = unitPath;
			});
		};
		if(ModFile.prUnitNames(root, class).includesEqual(key.asString)
			or: { ModFile.prHasOld(root, class, key) }, {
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

	// deletes the unit's file from the library given (as write; not Main),
	// after a question in a window unless window: false. A unit that also
	// has an entry in the library's old files is not removed (it would come
	// back from them): the old files stay until the library is converted.
	// exclude is not used (kept for the order of the arguments).
	* remove {arg class=\filter, key, exclude, path, window=true;
		var lib, root, act, problem, unitPath, hasFile;
		problem = ModFile.prUnitProblem(class, key);
		if(problem.notNil, { problem.radwarn; ^nil });
		class = class.asString.toLower.asSymbol;
		lib = ModFile.prLibrary(path) ?? { ^nil };
		root = lib[1];
		key = key.asSymbol;
		hasFile = ModFile.prUnitNames(root, class).includesEqual(key.asString);
		if(ModFile.prHasOld(root, class, key), {
			("The unit " ++ key ++ " is also in " ++ lib[0] ++ "'s old library files, which"
				++ " stay until the library is converted: nothing was removed").radwarn;
			^nil
		});
		if(hasFile.not, { "Key not found".radwarn; ^nil });
		unitPath = ModFile.prUnitPath(root, class, key);
		act = {
			File.delete(unitPath);
			ModFile.failedFiles !? {|failed| failed.remove(unitPath.asSymbol) };
			"Updated file".postln;
		};
		if(window, {
			Window.warnQuestion(("Are you sure you want to remove this key?"), act);
		}, act);
	}

	// writes a unit file, Files/<Type>/<name>.scd, for every unit of the
	// library's old files (a name, "MarkLib", or a number, as write; it must
	// be given; not Main), beside them: the old files are kept as they are.
	// Each unit's file is made from its definition, its description and its
	// specs (those of controls that are not arguments go into specs:) and
	// checked before anything is written: it must give the same definition,
	// plain function, specs and description as the old files. A unit that
	// already has a unit file, has no definition, whose copies differ from
	// or miss its definition, whose definition has no text of its own (an
	// open function), whose name differs from another's only in capitals, or
	// whose type has an old file that does not load, is listed and left
	// alone. Each file is read back after writing (prWriteUnit); one that
	// cannot be written is said and the others go on. Asks first in a window,
	// unless window: false. Answers what was left, [[type, name, why], ...]
	// (a unit whose file fails when it is written is said then, not in the
	// answer), or nil when the library is refused.
	* convert {arg library, window=true;
		var names = Radicles.libraries, name, lib, plan, write, left, act, listed;
		if(library.isNil, {
			"Say which library: SynthDefFile.convert(\"MarkLib\")".radwarn;
			^nil
		});
		name = if(library.isNumber, { names[library] }, { names.detect{|item| item == library.asString } });
		if(name == "Main", {
			"Main's units are not converted here: Main is converted on its own".radwarn;
			^nil
		});
		lib = ModFile.prLibrary(library) ?? { ^nil };
		plan = ModFile.prConvertPlan(lib[1]);
		write = plan[0];
		left = plan[1];
		if(write.isEmpty and: { left.isEmpty }, {
			Radicles.say(lib[0] ++ ": nothing to convert");
			^left
		});
		listed = {|item, why|
			Radicles.say(lib[0] ++ ": " ++ item[0] ++ " " ++ item[1] ++ " left as it was: " ++ why) };
		left.do{|item| listed.(item, item[2]) };
		act = {
			var done = 0, notDone = left.size;
			write.do{|item|
				var ok = false, error;
				if(File.exists(item[2]), {
					// written since the plan was made: left as it is
					listed.(item, "it already has a unit file");
				}, {
					// in a routine of its own, so a failure (a folder that
					// cannot be written to) is caught and the others go on
					Routine {
						ok = try { ModFile.prWriteUnit(item[2], item[3], item[4], item[5], item[6]) }
						{|err| error = err; false };
						nil
					}.next;
					error !? { ("The unit file " ++ item[2].basename ++ " could not be written: "
						++ Radicles.errorWords(error)).radwarn };
				});
				if(ok == true, { done = done + 1 }, { notDone = notDone + 1 });
			};
			Radicles.say(lib[0] ++ ": " ++ done ++ " units written as unit files, " ++ notDone
				++ " left as they were" ++ (if(notDone > 0, { " (listed above)" }, { "" }))
				++ "; the old files are kept");
		};
		if(window and: { write.notEmpty }, {
			Window.warnQuestion(("Write " ++ write.size ++ " units of " ++ lib[0]
				++ " as unit files? Its old files are kept"), act,
				{ Radicles.say(lib[0] ++ ": nothing written") });
		}, act);
		^left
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