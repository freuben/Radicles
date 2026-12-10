// The library count (design note docs/design/library-files.md, piece 1).
// For every unit of Main (Files/) and of every library in RadiclesLibs, lists
// where the derived copies (SynthFiles, SpecFiles, DescriptionFiles) differ
// from what the definition in SynthDefFiles gives through Function:spec, and
// where today's reading of `->` gave something else than the bracket count.
// Reads files only: no server, nothing written to the libraries.
//
//   sclang [-l conf.yaml] Tests/ci/library-count.scd [output file]
//
// The list is posted; with an output file it is also written there. sclang
// quits at the end, also after an error.
protect {
var types = ["Block", "Filter", "Space"], libs, load, read, oldSpec, safe;
var howDiffer, kinds, order, add, lines, outPath, units = 0, perLib = (), shadow = ();

outPath = thisProcess.argv[0];

// today's reader, before piece 1 (Function:spec until Dec 2026), kept here to
// show which units read differently now
oldSpec = {|f|
	var string, stringFunc, indecesFind, indecesBrack, argNames, arrArgs;
	var indecesClose, cuts, stringSpecs, specArr, newString;
	argNames = f.argNames;
	string = f.cs;
	if(string.includesString("->"), {
		stringFunc = string.replace("-> [", "->[");
		indecesFind = stringFunc.findAll("->[");
		arrArgs = argNames;
		if(indecesFind.notNil, {
			indecesBrack = stringFunc.findAll("]");
			indecesClose = indecesFind.collect{|it| indecesBrack.select{|item| item > it }.first };
			cuts = ([indecesFind] ++ [indecesClose]).flop;
			stringSpecs = cuts.collect{|item| stringFunc.copyRange(item[0], item[1]) };
			specArr = stringSpecs.collect{ |item| item.replace("->", "").interpret };
			specArr = ([arrArgs] ++ [specArr]).flop.collect{|item|
				var func, specs;
				func = item[1].select{|it| it.isFunction };
				specs = item[1].reject{|it| it.isFunction };
				if(func[0].isNil, { [item[0], specs] }, { [item[0], specs, func[0]] });
			};
			newString = stringFunc;
			stringSpecs.do{|item| newString = newString.replace(item) };
		}, {
			newString = stringFunc;
			specArr = [];
		});
		[newString.interpret, specArr];
	}, {
		[f, nil];
	});
};

// how two texts differ: \lineEnds (only spaces or tabs at the ends of
// lines), \spacing (only spaces, tabs and line breaks), or \code. A
// non-breaking space (one is in Main's chr1 and chr2 copies) counts as a space.
howDiffer = {|a, b|
	var nbsp = String.newFrom([194.asAscii, 160.asAscii]), ends;
	ends = {|t| t.split($\n).collect{|l|
		var n = l.size; while { n > 0 and: { l[n - 1].isSpace } } { n = n - 1 }; l.keep(n) }.join("\n") };
	a = a.replace(nbsp, " "); b = b.replace(nbsp, " ");
	case
	{ ends.(a) == ends.(b) } { \lineEnds }
	{ a.reject(_.isSpace) == b.reject(_.isSpace) } { \spacing }
	{ \code }
};

// a reading that may fail: its result, or \failed
safe = {|func| var r; try { r = func.value } { r = \failed }; r };

// a library file as a list of [key, value] (first of a name wins, the others
// are reported), or nil when it is not there or does not load
load = {|path, lib, label|
	var arr, dict, keys = List[];
	if(File.exists(path).not, { nil }, {
		arr = safe.({ path.loadPath });
		if(arr.isKindOf(Array).not, {
			add.(\noLoad, lib, label, "", "the file did not load");
			nil
		}, {
			dict = ();
			arr.do{|item|
				if(dict[item[0]].notNil, {
					add.(\duplicate, lib, label, item[0], "twice in the file (the first is used)");
				}, {
					dict[item[0]] = item[1]; keys.add(item[0]);
				});
			};
			[dict, keys]
		});
	});
};

kinds = (
	specOnlyInCopyNotArg: "Specs only in the SpecFiles copy, for controls that are not arguments (extraArgs)",
	specOnlyInCopyArg: "Specs only in the SpecFiles copy, for arguments that have no `->` spec in the definition",
	specMissingInCopy: "Specs in the definition that the SpecFiles copy does not have",
	specSpacing: "Specs that differ between the definition and the SpecFiles copy only in spacing",
	specDiffers: "Specs that differ between the definition and the SpecFiles copy",
	specOrder: "Specs in another order in the SpecFiles copy",
	funcLineEnds: "Plain function in SynthFiles differs from the definition's only by spaces at the ends of lines",
	funcSpacing: "Plain function in SynthFiles differs from the definition's only in spacing (line breaks, spaces)",
	funcDiffers: "Plain function in SynthFiles differs from the definition's in its code",
	arrowEq: "`=>` in the definition where `->` was probably meant",
	noSpecs: "Definitions with no `->` spec at all",
	noSynth: "Units with no SynthFiles copy",
	noSpecCopy: "Units with no SpecFiles copy",
	noDesc: "Units with no description",
	extraSynth: "SynthFiles entries with no definition",
	extraSpec: "SpecFiles entries with no definition",
	extraDesc: "DescriptionFiles entries with no definition",
	readerChanged: "Units that today's `->` reading got wrong (the bracket count reads them differently)",
	shadowed: "Unit names defined in more than one library (the first loaded wins: Main, then RadiclesLibs in order)",
	duplicate: "Names twice in one file",
	noLoad: "Files that did not load"
);
order = [\specOnlyInCopyNotArg, \specOnlyInCopyArg, \specMissingInCopy, \specDiffers, \specSpacing, \specOrder,
	\funcDiffers, \funcSpacing, \funcLineEnds, \arrowEq, \noSpecs, \noSynth, \noSpecCopy, \noDesc, \extraSynth, \extraSpec,
	\extraDesc, \readerChanged, \shadowed, \duplicate, \noLoad];
lines = ();
order.do{|k| lines[k] = List[] };
add = {|kind, lib, type, key, detail|
	lines[kind].add("  " ++ lib ++ " " ++ type ++ if(key.asString.isEmpty, { "" }, { " " ++ key })
		++ if(detail.notNil and: { detail.size > 0 }, {
			": " ++ detail.replace("\r\n", "\\n").replace("\r", "\\n").replace("\n", "\\n") }, { "" }));
};

// the folders Radicles itself uses (Radicles:initRadicles), without starting it
libs = [["Main", Radicles.filenameSymbol.asString.dirname.dirname.dirname +/+ "Files"]] ++
	PathName(Quark("RadiclesLibs").localPath).folders.collect{|pn| [pn.folderName, pn.fullPath +/+ "Files"] };

libs.do{|lib|
	var name = lib[0], dir = lib[1];
	perLib[name] = 0;
	types.do{|type|
		var defs, synths, specs, descs, label = type;
		defs = load.(dir +/+ "SynthDefFiles" +/+ type ++ ".scd", name, "SynthDefFiles/" ++ type);
		synths = load.(dir +/+ "SynthFiles" +/+ type ++ ".scd", name, "SynthFiles/" ++ type);
		specs = load.(dir +/+ "SpecFiles" +/+ type ++ ".scd", name, "SpecFiles/" ++ type);
		descs = load.(dir +/+ "DescriptionFiles" +/+ type ++ ".scd", name, "DescriptionFiles/" ++ type);
		defs = defs ?? { [(), List[]] };
		[[synths, \extraSynth], [specs, \extraSpec], [descs, \extraDesc]].do{|pair|
			var extra;
			if(pair[0].notNil, {
				extra = pair[0][1].reject{|k| defs[0][k].notNil };
				if(extra.notEmpty, {
					add.(pair[1], name, label, "", extra.size.asString ++ " entries: "
						++ extra.collect(_.asString).join(", "));
				});
			});
		};
		defs[1].do{|key|
			var f = defs[0][key], got, old, copySpecs, gotNames, copyNames, argNames;
			units = units + 1;
			perLib[name] = perLib[name] + 1;
			shadow[type.asSymbol] = shadow[type.asSymbol] ?? { () };
			shadow[type.asSymbol][key] = shadow[type.asSymbol][key].add(name);
			if(f.isFunction.not, {
				add.(\noLoad, name, label, key, "the definition is not a function");
			}, {
				got = safe.({ f.spec });
				old = safe.({ oldSpec.(f) });
				argNames = f.argNames.asArray;
				if(got == \failed, {
					add.(\noLoad, name, label, key, "the definition's specs do not read");
				}, {
					if(old == \failed or: { old[0].cs != got[0].cs } or: { old[1].cs != got[1].cs }, {
						add.(\readerChanged, name, label, key, case
							{ old == \failed } { "today's reading fails with an error" }
							{ old[0].cs != got[0].cs } { "the plain function's text differs" }
							{ "today: " ++ old[1].collect{|s| s[0] ++ " " ++ s[1].cs }.join(", ")
								++ "; now: " ++ got[1].collect{|s| s[0] ++ " " ++ s[1].cs }.join(", ") });
					});
					if(f.cs.includesString("=>"), {
						add.(\arrowEq, name, label, key, {
							var t = f.cs, at = t.find("=>"), from, to;
							from = (t.findBackwards(",", false, at) ?? { t.find("arg") + 2 }) + 1;
							to = t.find("]", offset: at) ?? { at + 1 };
							t.copyRange(from, to).stripWhiteSpace
						}.value);
					});
					if(got[1].isNil or: { got[1].isEmpty }, { add.(\noSpecs, name, label, key) });
					// the plain function
					if(synths.isNil or: { synths[0][key].isNil }, {
						add.(\noSynth, name, label, key);
					}, {
						if(synths[0][key].cs != got[0].cs, {
							add.(howDiffer.(synths[0][key].cs, got[0].cs).switch(
								\lineEnds, { \funcLineEnds }, \spacing, { \funcSpacing }, { \funcDiffers }),
								name, label, key);
						});
					});
					// the specs
					if(specs.isNil or: { specs[0][key].isNil }, {
						add.(\noSpecCopy, name, label, key);
					}, {
						copySpecs = specs[0][key];
						gotNames = (got[1] ? []).collect(_[0]);
						copyNames = copySpecs.collect(_[0]);
						copyNames.reject{|n| gotNames.includes(n) }.do{|n|
							var s = copySpecs.detect{|it| it[0] == n };
							if(argNames.includes(n), {
								add.(\specOnlyInCopyArg, name, label, key, n ++ " " ++ s[1..].cs);
							}, {
								add.(\specOnlyInCopyNotArg, name, label, key, n ++ " " ++ s[1..].cs);
							});
						};
						gotNames.reject{|n| copyNames.includes(n) }.do{|n|
							add.(\specMissingInCopy, name, label, key, n.asString);
						};
						gotNames.select{|n| copyNames.includes(n) }.do{|n|
							var a = got[1].detect{|it| it[0] == n }, b = copySpecs.detect{|it| it[0] == n };
							if(a.cs != b.cs, {
								add.(if(howDiffer.(a.cs, b.cs) == \code, { \specDiffers }, { \specSpacing }), name, label, key, n ++ ": definition " ++ a[1..].cs
									++ ", copy " ++ b[1..].cs);
							});
						};
						if(gotNames != copyNames.select{|n| gotNames.includes(n) }, {
							add.(\specOrder, name, label, key, "definition " ++ gotNames.join(" ")
								++ "; copy " ++ copyNames.join(" "));
						});
					});
					// the description
					if(descs.isNil or: { descs[0][key].isNil }, { add.(\noDesc, name, label, key) });
				});
			});
		};
	};
};

shadow.keysValuesDo{|type, dict|
	dict.keysValuesDo{|key, names|
		if(names.size > 1, { add.(\shadowed, names[0], type, key, "also in " ++ names[1..].join(", ")) });
	};
};

{
	var text = List[], count;
	count = {|k| lines[k].size };
	text.add("Library count, " ++ Date.getDate.format("%e %b %Y %H:%M").stripWhiteSpace);
	text.add("Units with a definition (SynthDefFiles): " ++ units ++ " ("
		++ libs.collect{|l| l[0] ++ " " ++ perLib[l[0]] }.join(", ") ++ ")");
	text.add("Read: SynthDefFiles, SynthFiles, SpecFiles and DescriptionFiles of Block, Filter and Space"
		++ " in each library. Not read: ControlFiles, DataFiles, SpecFiles/Common, SynthFiles/Point.");
	text.add("");
	text.add("TOTALS (lines in each list below)");
	order.do{|k|
		var n = lines[k].collect{|l| l.split($:)[0] }.asSet.size;
		text.add("  " ++ count.(k).asString.padLeft(4) ++ "  " ++ kinds[k]
			++ if(n != count.(k), { " (in " ++ n ++ if(n == 1, { " unit)" }, { " units)" }) }, { "" }));
	};
	order.do{|k|
		if(lines[k].notEmpty, {
			text.add("");
			text.add(kinds[k] ++ " (" ++ count.(k) ++ ")");
			lines[k].sort.do{|l| text.add(l) };
		});
	};
	text = text.join("\n") ++ "\n";
	"RADCOUNT BEGIN".postln;
	text.postln;
	"RADCOUNT END".postln;
	if(outPath.notNil, {
		File.use(outPath, "w", {|file| file.write(text) });
		("written to " ++ outPath).postln;
	});
}.value;
} { 0.exit };
