// Library files (design note docs/design/library-files.md), piece 1: the
// reading of a unit's `->` specs (Function:spec) counts brackets, and gives
// each spec to the argument it follows. The plain function keeps today's
// spacing: the spec and its `->` are taken out, nothing else.

// what Function:spec gives, compared with what it should give: true, or the
// differences as text
~radSpecIs = {|func, text, specs|
	var got = func.spec, problems = [];
	if(got[0].cs != text, { problems = problems.add("function: " ++ got[0].cs.cs) });
	if(got[1].cs != specs.cs, { problems = problems.add("specs: " ++ got[1].cs) });
	if(problems.isEmpty, { true }, { problems.join("; ") })
};

// a `[` and `]` inside a spec's function: the spec used to end at the first `]`
~radTest.("spec-bracket-in-function",
	check: {
		~radSpecIs.(
			{arg x = 1 -> [0, 10, {|val| [val, val * 2][0] }], y = 2 -> [0, 1]; x + y },
			"{arg x = 1 , y = 2 ; x + y }",
			[['x', [0, 10], {|val| [val, val * 2][0] }], ['y', [0, 1]]]
		)
	},
	snapshot: false
);

// an argument with no spec between two with: the specs used to be handed out
// in order, so `b` got `c`'s spec and `c` got `a`'s
~radTest.("spec-argument-without-spec",
	check: {
		~radSpecIs.(
			{arg a = 1 -> [0, 2], b = 5, c = 3 -> [0, 4]; a + b + c },
			"{arg a = 1 , b = 5, c = 3 ; a + b + c }",
			[['a', [0, 2]], ['c', [0, 4]]]
		)
	},
	snapshot: false
);

// comments in the argument list are kept as they are, and what is in them is
// not read: a `-> [...]` in a comment used to be taken as a spec
~radTest.("spec-comments-in-argument-list",
	check: {
		~radSpecIs.(
			{arg a = 1 -> [0, 2], // the level, ] -> [5, 6]
				b = 2 /* -> [9, 9] */ -> [0, 4]; a + b },
			"{arg a = 1 , // the level, ] -> [5, 6]\n\t\t\t\tb = 2 /* -> [9, 9] */ ; a + b }",
			[['a', [0, 2]], ['b', [0, 4]]]
		)
	},
	snapshot: false
);

// today's spacing: a definition from Main gives the plain function stored in
// SynthFiles character for character, and the specs stored in SpecFiles
// (passed before the change too: it guards what must not move). Since
// piece 6 Main is unit files, so both sides come from the definition; what
// Main gave before is guarded by main-units-read-back.
~radTest.("spec-main-unit-as-stored",
	check: {
		var def = SynthDefFile.read(\filter, \pch), got = def.spec;
		case
		{ got[0].cs != SynthFile.read(\filter, \pch).cs } { "function: " ++ got[0].cs }
		{ got[1].cs != SpecFile.read(\filter, \pch).cs } { "specs: " ++ got[1].cs }
		{ true }
	},
	snapshot: false
);

// ---- piece 2: reading unit files (Files/<Type>/<name>.scd) ----
// Each test makes a small library, RadTestLib, in RadiclesLibs and
// removes it again (teardown, which also runs before the test in case an
// earlier run stopped half way). The name is the one the library-presets and
// preset-libraries tests use: RadiclesLibs' .gitignore lists it, so a library
// left by a run that was stopped is not taken for a change there.

~radUnitLibPath = { Radicles.libPath +/+ "RadTestLib" };
~radUnitWrite = {|path, text|
	File.mkdir(path.dirname);
	File.use(path, "w", {|file| file.write(text) });
};
// the library: a copy of EmptyLib (its old files empty) plus the unit files
// given (name -> text); bare: without the four old folders, as a converted
// library will be
~radUnitLibMake = {|units, bare = false|
	var lib = ~radUnitLibPath.();
	("rm -rf " ++ lib.shellQuote ++ "; cp -R " ++
		(Radicles.libPath +/+ "EmptyLib").shellQuote ++ " " ++ lib.shellQuote).systemCmd;
	if(bare, {
		["SynthDefFiles", "SynthFiles", "SpecFiles", "DescriptionFiles"].do{|folder|
			("rm -rf " ++ (lib +/+ "Files" +/+ folder).shellQuote).systemCmd };
	});
	units.keysValuesDo{|name, text| ~radUnitWrite.(lib +/+ "Files/Filter" +/+ (name ++ ".scd"), text) };
	Radicles.selLibs(["Main", "RadTestLib"]);
};
// the same library in the old layout: EmptyLib with the four files of Filter
// given as text (file -> text)
~radUnitLibOld = {|files|
	var lib = ~radUnitLibPath.();
	("rm -rf " ++ lib.shellQuote ++ "; cp -R " ++
		(Radicles.libPath +/+ "EmptyLib").shellQuote ++ " " ++ lib.shellQuote).systemCmd;
	files.keysValuesDo{|folder, text| ~radUnitWrite.(lib +/+ "Files" +/+ folder +/+ "Filter.scd", text) };
	Radicles.selLibs(["Main", "RadTestLib"]);
};
~radUnitLibClean = {
	Radicles.selLibs(["Main"]);
	("rm -rf " ++ ~radUnitLibPath.().shellQuote).systemCmd;
	ModFile.failedFiles = nil;
};

// one effect, as a unit file and as the four old files SynthDefFile.write
// made: the same unit
~radUnitText = "(\ndesc: \"radtest unit\",\ndef: {arg gain = 1 -> [0, 2], mix = 0.5 -> [0, 1, {|val| val.round(0.1) }]; \\in * gain * mix },\nspecs: [['radtestextra', [0, 1]]]\n)\n";
~radUnitOldFiles = (
	SynthDefFiles: "[\n{ [ 'radtestunit', {arg gain = 1 -> [0, 2], mix = 0.5 -> [0, 1, {|val| val.round(0.1) }]; \\in * gain * mix } ] }.value\n]\n",
	SynthFiles: "[\n{ [ 'radtestunit', {arg gain = 1 , mix = 0.5 ; \\in * gain * mix } ] }.value\n]\n",
	SpecFiles: "[\n{ [ 'radtestunit', [ [ 'gain', [ 0, 2 ] ], [ 'mix', [ 0, 1 ], {|val| val.round(0.1) } ], [ 'radtestextra', [ 0, 1 ] ] ] ] }.value\n]\n",
	DescriptionFiles: "[\n{ [ 'radtestunit', \"radtest unit\" ] }.value\n]\n"
);
~radUnitFx = {
	Radicles.cW.callFunc("fx t 1 radtestunit");
	3.wait;
};
~radUnitFxCheck = {
	(Radicles.aZ.filters.notNil and: { Radicles.aZ.filters.flop[1].includes('radtestunit') })
	or: { "effect not inserted: " ++ Radicles.aZ.filters.cs }
};

// a unit file's effect loads with fx; its snapshot must be the same as the
// next test's (the same unit in the old layout), character for character
~radTest.("unit-file-fx",
	setup: ["start 2"],
	code: { ~radUnitLibMake.((radtestunit: ~radUnitText)); ~radUnitFx.() },
	check: ~radUnitFxCheck,
	teardown: ~radUnitLibClean
);

~radTest.("unit-file-fx-old-layout",
	setup: ["start 2"],
	code: { ~radUnitLibOld.(~radUnitOldFiles); ~radUnitFx.() },
	check: ~radUnitFxCheck,
	teardown: ~radUnitLibClean
);

// what each reader gives from a unit file: the plain function and the specs
// worked out from def (with specs: added), desc as the description, def as
// the definition; the unit is in every list of names. A unit file without
// desc has no description (fxs shows ??). The library has no old folders
// (as a converted one): nothing is said about them.
~radTest.("unit-file-read",
	code: {
		~radUnitLibMake.((radtestunit: ~radUnitText,
			radtestnodesc: "(def: {arg amp = 0.5 -> [0, 1]; \\in * amp })\n"), true);
	},
	check: {
		var specs = [['gain', [0, 2]], ['mix', [0, 1], {|val| val.round(0.1) }], ['radtestextra', [0, 1]]];
		var excl = Radicles.excludeLibs;
		case
		{ SynthFile.read(\filter, \radtestunit).cs != "{arg gain = 1 , mix = 0.5 ; \\in * gain * mix }" }
		{ "SynthFile: " ++ SynthFile.read(\filter, \radtestunit).cs }
		{ SpecFile.read(\filter, \radtestunit).cs != specs.cs } { "SpecFile: " ++ SpecFile.read(\filter, \radtestunit).cs }
		{ DescriptionFile.read(\filter, \radtestunit) != "radtest unit" } { "DescriptionFile: " ++ DescriptionFile.read(\filter, \radtestunit).cs }
		{ SynthDefFile.read(\filter, \radtestunit).cs != "{arg gain = 1 -> [0, 2], mix = 0.5 -> [0, 1, {|val| val.round(0.1) }]; \\in * gain * mix }" }
		{ "SynthDefFile: " ++ SynthDefFile.read(\filter, \radtestunit).cs }
		{ DescriptionFile.read(\filter, \radtestnodesc, false).notNil } { "no desc gave " ++ DescriptionFile.read(\filter, \radtestnodesc, false).cs }
		{ SpecFile.read(\filter, \radtestnodesc).cs != [['amp', [0, 1]]].cs } { "no desc, specs: " ++ SpecFile.read(\filter, \radtestnodesc).cs }
		{ [SynthFile, SpecFile, SynthDefFile].any{|class| class.read(\filter, exclude: excl).includes(\radtestunit).not } }
		{ "not in a list of names" }
		{ SynthDefFile.read(\filter, exclude: excl).includes(\radtestnodesc).not } { "radtestnodesc not in the list" }
		{ DescriptionFile.read(\filter, exclude: excl).includes(\radtestnodesc) } { "radtestnodesc has a description" }
		{ SynthDefFile.read(\filter, exclude: excl).includes(\pch).not } { "Main's units are missing" }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// a unit file with a mistake: named in a warning (once), left out of the
// list, and the library's other units still load
~radTest.("unit-file-broken",
	code: {
		~radUnitLibMake.((radtestunit: ~radUnitText,
			radtestbroken: "(\ndesc: \"broken\",\ndef: {arg amp = 0.5 -> [0, 1]; \\in * amp \n)\n"));
		~radUnitBrokenKeys = SynthDefFile.read(\filter, exclude: Radicles.excludeLibs);
		~radUnitBrokenRead = SynthFile.read(\filter, \radtestbroken);
		~radUnitBrokenGood = SynthFile.read(\filter, \radtestunit);
	},
	check: {
		var said = ~radSaid.select{|line| line.contains("RadTestLib/Files/Filter/radtestbroken.scd") };
		case
		{ ~radUnitBrokenKeys.includes(\radtestunit).not } { "the good unit is not listed: " ++ ~radUnitBrokenKeys.cs }
		{ ~radUnitBrokenKeys.includes(\radtestbroken) } { "the broken unit is listed" }
		{ ~radUnitBrokenKeys.includes(\pch).not } { "Main's units are missing" }
		{ ~radUnitBrokenRead.notNil } { "the broken unit gave " ++ ~radUnitBrokenRead.cs }
		{ ~radUnitBrokenGood.cs != "{arg gain = 1 , mix = 0.5 ; \\in * gain * mix }" } { "the good unit gave " ++ ~radUnitBrokenGood.cs }
		{ said.size != 1 } { "said: " ++ ~radSaid.cs }
		{ said[0].contains("the library file RadTestLib/Files/Filter/radtestbroken.scd did not load").not } { "said: " ++ said.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	errors: true,
	snapshot: false
);

// a unit file that parses but fails when it runs (an error, not a mistake
// in the writing): named once like one that does not parse, left out, and
// fx with another unit of the library still works. It used to stop every
// fx, fxs and the effect menu with an error, and the file was not named.
~radTest.("unit-file-that-fails-when-run",
	setup: ["start 2"],
	code: {
		~radUnitLibMake.((radtestunit: ~radUnitText,
			radtestthrows: "(\ndesc: \"fails\",\ndef: {arg amp = 0.5 -> [0, 1]; \\in * amp },\nspecs: [].radtestNoSuchMethod\n)\n"));
		~radUnitFx.();
		~radUnitThrowsKeys = SynthDefFile.read(\filter, exclude: Radicles.excludeLibs);
		~radUnitThrowsRead = SynthFile.read(\filter, \radtestthrows);
	},
	check: {
		var said = ~radSaid.select{|line| line.contains("RadTestLib/Files/Filter/radtestthrows.scd") };
		case
		{ ~radUnitFxCheck.() != true } { ~radUnitFxCheck.() }
		{ ~radUnitThrowsKeys.isNil or: { ~radUnitThrowsKeys.includes(\radtestthrows) } } { "listed: " ++ ~radUnitThrowsKeys.cs }
		{ ~radUnitThrowsRead.notNil } { "the unit gave " ++ ~radUnitThrowsRead.cs }
		{ said.size != 1 } { "said: " ++ ~radSaid.cs }
		{ said[0].contains("the library file RadTestLib/Files/Filter/radtestthrows.scd did not load").not } { "said: " ++ said.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	errors: true,
	snapshot: false
);

// a library with both kinds: in it the unit file wins over the old entry of
// the same name; an old entry with no unit file still loads; each name is
// listed once. Main still comes first: a unit file named pch in the library
// does not replace Main's pch.
~radTest.("unit-file-and-old-files",
	code: {
		~radUnitLibOld.((
			SynthDefFiles: "[\n{ [ 'radtestunit', {arg gain = 1 -> [0, 9]; \\in * gain } ] }.value,\n{ [ 'radtestold', {arg amp = 1 -> [0, 3]; \\in * amp } ] }.value\n]\n",
			SynthFiles: "[\n{ [ 'radtestunit', {arg gain = 1 ; \\in * gain } ] }.value,\n{ [ 'radtestold', {arg amp = 1 ; \\in * amp } ] }.value\n]\n",
			SpecFiles: "[\n{ [ 'radtestunit', [ [ 'gain', [ 0, 9 ] ] ] ] }.value,\n{ [ 'radtestold', [ [ 'amp', [ 0, 3 ] ] ] ] }.value\n]\n",
			DescriptionFiles: "[\n{ [ 'radtestunit', \"old entry\" ] }.value,\n{ [ 'radtestold', \"old unit\" ] }.value\n]\n"
		));
		~radUnitWrite.(~radUnitLibPath.() +/+ "Files/Filter/radtestunit.scd", ~radUnitText);
		~radUnitWrite.(~radUnitLibPath.() +/+ "Files/Filter/pch.scd", "(desc: \"not Main's\", def: {arg x = 1 -> [0, 1]; \\in * x })\n");
	},
	check: {
		var keys = SynthDefFile.read(\filter, exclude: Radicles.excludeLibs);
		case
		{ SynthFile.read(\filter, \radtestunit).cs != "{arg gain = 1 , mix = 0.5 ; \\in * gain * mix }" } { "SynthFile: " ++ SynthFile.read(\filter, \radtestunit).cs }
		{ SpecFile.read(\filter, \radtestunit)[0] != ['gain', [0, 2]] } { "SpecFile: " ++ SpecFile.read(\filter, \radtestunit).cs }
		{ DescriptionFile.read(\filter, \radtestunit) != "radtest unit" } { "DescriptionFile: " ++ DescriptionFile.read(\filter, \radtestunit).cs }
		{ SynthFile.read(\filter, \radtestold).cs != "{arg amp = 1 ; \\in * amp }" } { "the old entry: " ++ SynthFile.read(\filter, \radtestold).cs }
		{ DescriptionFile.read(\filter, \radtestold) != "old unit" } { "the old description: " ++ DescriptionFile.read(\filter, \radtestold).cs }
		{ keys.occurrencesOf(\radtestunit) != 1 or: { keys.occurrencesOf(\radtestold) != 1 } } { "listed: " ++ keys.select{|k| k.asString.beginsWith("radtest") }.cs }
		{ keys.occurrencesOf(\pch) != 1 } { "pch listed " ++ keys.occurrencesOf(\pch) ++ " times" }
		{ DescriptionFile.read(\filter, \pch) == "not Main's" } { "the library's pch came before Main's" }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// ---- piece 3: writing and removing unit files ----
// SynthDefFile.write writes one unit file and no copies; remove deletes it.
// The old library files are never changed (decided 10 Dec 2026): a unit
// file beside an old entry of its name wins. The library is given by name
// or number, never Main; window: false skips the question window.

~radLibFiles = { ~radFolderFiles.(~radUnitLibPath.() +/+ "Files") };
~radWriteFunc = {arg gain = 1 -> [0, 2]; \in * gain };

// one file, Files/Filter/<name>.scd, holding desc, def and the extra specs;
// nothing else in the library changes, and the readers give the unit
~radTest.("write-unit-file",
	code: {
		~radUnitLibMake.((), true);
		~radWriteBefore = ~radLibFiles.();
		~radWriteGot = SynthDefFile.write(\filter, \radtestwrite, ~radWriteFunc, "radtest write",
			"RadTestLib", extraArgs: [['radtestextra', [0, 1]]], window: false);
		~radWriteAfter = ~radLibFiles.();
	},
	check: {
		var text = "(\ndesc: \"radtest write\",\ndef: {arg gain = 1 -> [0, 2]; \\in * gain },\nspecs: [['radtestextra', [0, 1]]]\n)\n";
		var path = ~radUnitLibPath.() +/+ "Files/Filter/radtestwrite.scd";
		case
		{ ~radWriteAfter.cs != (~radWriteBefore ++ [["Filter/radtestwrite.scd", text]]).sort{|a, b| a[0] < b[0] }.cs }
		{ "the library's files: " ++ ~radWriteAfter.collect(_[0]).cs ++ ", the unit file: " ++ (File.exists(path).if({ File.readAllString(path).cs }, { "none" })) }
		{ ~radWriteGot != path } { "answered " ++ ~radWriteGot.cs }
		{ SynthFile.read(\filter, \radtestwrite).cs != "{arg gain = 1 ; \\in * gain }" } { "SynthFile: " ++ SynthFile.read(\filter, \radtestwrite).cs }
		{ SpecFile.read(\filter, \radtestwrite).cs != [['gain', [0, 2]], ['radtestextra', [0, 1]]].cs } { "SpecFile: " ++ SpecFile.read(\filter, \radtestwrite).cs }
		{ DescriptionFile.read(\filter, \radtestwrite) != "radtest write" } { "DescriptionFile: " ++ DescriptionFile.read(\filter, \radtestwrite).cs }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// a write into a library in the old layout adds unit files beside the old
// files, which stay byte for byte: a new name, and a name that has an old
// entry (the unit file wins, listed once)
~radTest.("write-beside-old-files",
	code: {
		~radUnitLibOld.(~radUnitOldFiles);
		~radWriteBefore = ~radLibFiles.();
		~radWriteGot = [
			SynthDefFile.write(\filter, \radtestwrite, ~radWriteFunc, "radtest write", "RadTestLib", window: false),
			SynthDefFile.write(\filter, \radtestunit, ~radWriteFunc, "the unit file wins", "RadTestLib", window: false)
		];
		~radWriteAfter = ~radLibFiles.();
	},
	check: {
		var keys = SynthDefFile.read(\filter, exclude: Radicles.excludeLibs);
		case
		{ ~radWriteAfter.reject{|item| item[0].beginsWith("Filter/") }.cs != ~radWriteBefore.cs }
		{ "the old files changed: " ++ ~radWriteAfter.collect(_[0]).cs }
		{ ~radWriteAfter.select{|item| item[0].beginsWith("Filter/") }.collect(_[0]) != ["Filter/radtestunit.scd", "Filter/radtestwrite.scd"] }
		{ "unit files: " ++ ~radWriteAfter.collect(_[0]).cs }
		{ ~radWriteGot.any(_.isNil) } { "answered " ++ ~radWriteGot.cs }
		{ DescriptionFile.read(\filter, \radtestunit) != "the unit file wins" } { "DescriptionFile: " ++ DescriptionFile.read(\filter, \radtestunit).cs }
		{ SynthFile.read(\filter, \radtestunit).cs != "{arg gain = 1 ; \\in * gain }" } { "SynthFile: " ++ SynthFile.read(\filter, \radtestunit).cs }
		{ keys.occurrencesOf(\radtestunit) != 1 } { "radtestunit listed " ++ keys.occurrencesOf(\radtestunit) ++ " times" }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// remove refuses a name that also has an old entry (it would come back from
// the old files, which stay until the library is converted): nothing
// changes. A name that is nowhere in the library: "Key not found".
~radTest.("remove-keeps-old-entry",
	code: {
		~radUnitLibOld.(~radUnitOldFiles);
		~radUnitWrite.(~radUnitLibPath.() +/+ "Files/Filter/radtestunit.scd", ~radUnitText);
		~radWriteBefore = ~radLibFiles.();
		SynthDefFile.remove(\filter, \radtestunit, path: "RadTestLib", window: false);
		SynthDefFile.remove(\filter, \radtestnothere, path: "RadTestLib", window: false);
		~radWriteAfter = ~radLibFiles.();
	},
	check: {
		case
		{ ~radWriteAfter.cs != ~radWriteBefore.cs } { "the library changed: " ++ ~radWriteAfter.collect(_[0]).cs }
		{ ~radSaid.size != 2 } { "said: " ++ ~radSaid.cs }
		{ ~radSaid[0].contains("The unit radtestunit is also in RadTestLib's old library files, which stay until the library is converted: nothing was removed").not } { "said: " ++ ~radSaid[0] }
		{ ~radSaid[1].contains("Key not found").not } { "said: " ++ ~radSaid[1] }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// a name that is only a unit file (no old entry anywhere) is replaced
// (window: false) and removed; it used to be taken for a name in another
// library, and without the window it stopped with an error
~radTest.("write-and-remove-unit-file-only",
	code: {
		~radUnitLibMake.((radtestunit: ~radUnitText, radtestnodesc: "(def: {arg amp = 0.5 -> [0, 1]; \\in * amp })\n"));
		~radWriteGot = SynthDefFile.write(\filter, \radtestunit, ~radWriteFunc, "replaced",
			"RadTestLib", window: false);
		~radWriteDesc = DescriptionFile.read(\filter, \radtestunit);
		~radWriteSpecs = SpecFile.read(\filter, \radtestunit);
		SynthDefFile.remove(\filter, \radtestunit, path: "RadTestLib", window: false);
		~radWriteKeys = SynthDefFile.read(\filter, exclude: Radicles.excludeLibs);
		~radWriteAfter = ~radLibFiles.();
	},
	check: {
		var units = ~radWriteAfter.select{|item| item[0].beginsWith("Filter/") }.collect(_[0]);
		case
		{ ~radWriteGot != (~radUnitLibPath.() +/+ "Files/Filter/radtestunit.scd") } { "write answered " ++ ~radWriteGot.cs }
		{ ~radWriteDesc != "replaced" } { "after the write, the description: " ++ ~radWriteDesc.cs }
		{ ~radWriteSpecs.cs != [['gain', [0, 2]]].cs } { "after the write, the specs: " ++ ~radWriteSpecs.cs }
		{ units != ["Filter/radtestnodesc.scd"] } { "unit files after remove: " ++ units.cs }
		{ ~radWriteKeys.includes(\radtestunit) } { "still listed after remove" }
		{ ~radWriteKeys.includes(\radtestnodesc).not } { "the other unit is not listed" }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// the names write refuses: one in another library only (Main's pch; it
// used to stop with an error without the window), one that differs from a
// unit's only in capitals (macOS keeps one file for both), a library that
// is not there. Nothing is written, each is said. A library given by
// number is written to.
~radTest.("write-refused-names-and-library-number",
	code: {
		~radUnitLibMake.((radtestunit: ~radUnitText), true);
		~radWriteBefore = ~radLibFiles.();
		~radWriteRefused = [
			SynthDefFile.write(\filter, \pch, ~radWriteFunc, "not Main's", "RadTestLib", window: false),
			SynthDefFile.write(\filter, \RadTestUnit, ~radWriteFunc, "capitals", "RadTestLib", window: false),
			SynthDefFile.write(\filter, \radtestwrite, ~radWriteFunc, "nowhere", "RadTestNoSuchLib", window: false)
		];
		~radWriteAfter = ~radLibFiles.();
		~radWriteGot = SynthDefFile.write(\filter, \radtestwrite, ~radWriteFunc, "by number",
			Radicles.getLib("RadTestLib"), window: false);
	},
	check: {
		var expect = ["This fx name already exists in another library",
			"The name RadTestUnit differs from radtestunit only in capitals: give it another name",
			"There is no library RadTestNoSuchLib"];
		case
		{ ~radWriteRefused.any(_.notNil) } { "answered " ++ ~radWriteRefused.cs }
		{ ~radWriteAfter.cs != ~radWriteBefore.cs } { "the library changed: " ++ ~radWriteAfter.collect(_[0]).cs }
		{ ~radSaid.size != 3 or: { expect.any{|words, i| ~radSaid[i].contains(words).not } } } { "said: " ++ ~radSaid.cs }
		{ ~radWriteGot != (~radUnitLibPath.() +/+ "Files/Filter/radtestwrite.scd") } { "by number: " ++ ~radWriteGot.cs }
		{ DescriptionFile.read(\filter, \radtestwrite) != "by number" } { "by number, the description: " ++ DescriptionFile.read(\filter, \radtestwrite).cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// Main is not written to or removed from, by number or by name (it is
// converted on its own, piece 6): said, and Main's files do not change
~radTest.("write-refuses-main",
	code: {
		~radWriteBefore = ~radFolderFiles.(Radicles.mainPath +/+ "Files");
		~radWriteRefused = [
			SynthDefFile.write(\filter, \radtestmain, ~radWriteFunc, "Main", 0, window: false),
			SynthDefFile.write(\filter, \radtestmain, ~radWriteFunc, "Main", "Main", window: false),
			SynthDefFile.remove(\filter, \pch, path: "Main", window: false)
		];
		~radWriteAfter = ~radFolderFiles.(Radicles.mainPath +/+ "Files");
	},
	check: {
		case
		{ ~radWriteRefused.any(_.notNil) } { "answered " ++ ~radWriteRefused.cs }
		{ ~radWriteAfter.cs != ~radWriteBefore.cs } { "Main's files changed" }
		{ ~radSaid.size != 3 or: { ~radSaid.any{|line| line.contains("Main's units are not written or removed here: write them to another library").not } } }
		{ "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: { ("rm -f " ++ (Radicles.mainPath +/+ "Files/Filter/radtestmain.scd").shellQuote).systemCmd },
	snapshot: false
);

// names that cannot be a unit's file name (a folder, a hidden file,
// wildcards), a type that is not a unit type, a definition that is not a
// function: each refused and said, nothing written
~radTest.("write-refused-keys-types-defs",
	code: {
		~radUnitLibMake.((), true);
		~radWriteBefore = ~radLibFiles.();
		~radWriteRefused = [
			SynthDefFile.write(\filter, 'radtest/sub', ~radWriteFunc, nil, "RadTestLib", window: false),
			SynthDefFile.write(\filter, '.radtesthidden', ~radWriteFunc, nil, "RadTestLib", window: false),
			SynthDefFile.write(\filter, 'radtest*', ~radWriteFunc, nil, "RadTestLib", window: false),
			SynthDefFile.write(\filter, 'radtest{a}', ~radWriteFunc, nil, "RadTestLib", window: false),
			SynthDefFile.write(\fliter, \radtestwrite, ~radWriteFunc, nil, "RadTestLib", window: false),
			SynthDefFile.write(\filter, \radtestwrite, 5, nil, "RadTestLib", window: false),
			SynthDefFile.remove(\filter, '../radtest', path: "RadTestLib", window: false)
		];
		~radWriteAfter = ~radLibFiles.();
	},
	check: {
		var expect = [
			"The name \"radtest/sub\" cannot be a unit's file name: no /, no . at the start, none of * ? [ ] { }",
			"The name \".radtesthidden\" cannot be",
			"The name \"radtest*\" cannot be",
			"The name \"radtest{a}\" cannot be",
			"There is no unit type fliter: it is one of block, filter, space",
			"The definition of radtestwrite is not a function",
			"The name \"../radtest\" cannot be"];
		case
		{ ~radWriteRefused.any(_.notNil) } { "answered " ++ ~radWriteRefused.cs }
		{ ~radWriteAfter.cs != ~radWriteBefore.cs } { "the library changed: " ++ ~radWriteAfter.collect(_[0]).cs }
		{ ~radSaid.size != expect.size or: { expect.any{|words, i| ~radSaid[i].contains(words).not } } } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// a unit file is checked before it replaces another, as loadUnit checks
// it: a definition whose specs come out differently each time it is read
// (here the time), and extra specs that are not an Array (a List), are
// refused and the file they would replace stays. A definition with no
// argument spec (a -> only in its body) is refused. When the file written
// does not read back from the disk as meant, the unit's file is not touched
// and it is said; no .tmp file is left.
~radTest.("write-checked-before-and-after",
	code: {
		var path;
		~radUnitLibMake.((radtestunit: ~radUnitText), true);
		path = ~radUnitLibPath.() +/+ "Files/Filter/radtestunit.scd";
		~radWriteRefused = [
			SynthDefFile.write(\filter, \radtestunit,
				{arg x = 1 -> [0, Main.elapsedTime]; \in * x }, "changes", "RadTestLib", window: false),
			SynthDefFile.write(\filter, \radtestunit, ~radWriteFunc, "a list",
				"RadTestLib", extraArgs: List[['radtestextra', [0, 1]]], window: false),
			SynthDefFile.write(\filter, \radtestunit, {arg x = 1; \in * (x -> 2).key }, "no spec",
				"RadTestLib", window: false)
		];
		~radWriteKept = File.readAllString(path);
		// the check after writing, given what the file does not hold
		~radWriteBack = ModFile.prWriteUnit(path, ModFile.unitText(~radWriteFunc, "other"),
			~radWriteFunc, [['gain', [0, 9]]], "other");
		~radWriteKeptAfter = File.readAllString(path);
		~radWriteAfter = ~radLibFiles.();
	},
	check: {
		var expect = [
			"The unit radtestunit would not read back as written: nothing was written",
			"The unit radtestunit would not read back as written: nothing was written",
			"You need to provide at least one argument and spec",
			"The unit file radtestunit.scd did not read back as written: nothing was changed"];
		case
		{ ~radWriteRefused.any(_.notNil) } { "answered " ++ ~radWriteRefused.cs }
		{ ~radWriteKept != ~radUnitText } { "the unit file changed: " ++ ~radWriteKept.cs }
		{ ~radWriteBack != false } { "the check after writing answered " ++ ~radWriteBack.cs }
		{ ~radWriteKeptAfter != ~radUnitText } { "the unit file changed after writing: " ++ ~radWriteKeptAfter.cs }
		{ ~radWriteAfter.collect(_[0]).any{|name| name.endsWith(".tmp") } } { "a .tmp file is left: " ++ ~radWriteAfter.collect(_[0]).cs }
		{ ~radSaid.size != expect.size or: { expect.any{|words, n| ~radSaid[n].contains(words).not } } } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// ---- piece 4: the converter, SynthDefFile.convert ----
// It writes a unit file for every unit of a library's old files, beside
// them, and removes nothing (decided 10 Dec 2026: the old files stay until a
// release carries the reader). A unit whose copies differ from its
// definition, that has no definition, that already has a unit file or whose
// name differs from another's only in capitals is listed and left alone.

// the old library: each unit as SynthDefFile.write used to write it, the
// plain function and the specs worked out from the definition ([type, name,
// def, desc, extra specs]); then the copies that differ
~radConvertUnits = [
	[\filter, 'radtestunit', {arg gain = 1 -> [0, 2], mix = 0.5 -> [0, 1, {|val| val.round(0.1) }]; \in * gain * mix }, "radtest unit", [['radtestextra', [0, 1]]]],
	[\filter, 'radtestnodesc', {arg amp = 0.5 -> [0, 1]; \in * amp }, nil, nil],
	[\filter, 'radtestdiffer', {arg amp = 0.5 -> [0, 1]; \in * amp }, "differs", nil],
	[\filter, 'radtestsynthdiffer', {arg amp = 0.5 -> [0, 1]; \in * amp }, "plain function differs", nil],
	// a spec for an argument that has none in the definition (as sinekey's
	// lag): it is not a control outside the arguments, so not for specs:
	[\filter, 'radtestlag', {arg amp = 0.5 -> [0, 1], lag = 0.01; \in * amp }, "lag", [['lag', [0, 0.1]]]],
	[\filter, 'radtestcaps', {arg amp = 1 -> [0, 1]; \in * amp }, "caps", nil],
	[\filter, 'radtestCaps', {arg amp = 1 -> [0, 1]; \in * amp }, "Caps", nil],
	[\block, 'radtestblock', {arg freq = 440 -> [20, 2000, \exp]; SinOsc.ar(freq, 0, 0.1) }, "radtest block", nil]
];
~radConvertLibMake = {
	var lib = ~radUnitLibPath.(), files = ();
	("rm -rf " ++ lib.shellQuote ++ "; cp -R " ++
		(Radicles.libPath +/+ "EmptyLib").shellQuote ++ " " ++ lib.shellQuote).systemCmd;
	[\block, \filter].do{|type|
		var units = ~radConvertUnits.select{|item| item[0] == type };
		files[type] = (
			SynthDefFiles: units.collect{|item| [item[1], item[2]] },
			SynthFiles: units.collect{|item| [item[1], item[2].specFunc] },
			SpecFiles: units.collect{|item| [item[1], item[2].specArr ++ (item[4] ? [])] },
			DescriptionFiles: units.select{|item| item[3].notNil }.collect{|item| [item[1], item[3]] }
		);
	};
	// the copies that differ, and entries with no definition
	files[\filter][\SpecFiles].detect{|item| item[0] == 'radtestdiffer' }[1] = [['amp', [0, 5]]];
	files[\filter][\SynthFiles].detect{|item| item[0] == 'radtestsynthdiffer' }[1] = {arg amp = 0.5 ; \in * amp * 2 };
	files[\filter][\SpecFiles] = files[\filter][\SpecFiles].add(['radtestnodef', [['x', [0, 1]]]]);
	files[\filter][\DescriptionFiles] = files[\filter][\DescriptionFiles].add(['radtestnodef', "no definition"]);
	files.keysValuesDo{|type, folders|
		folders.keysValuesDo{|folder, arr|
			~radUnitWrite.(lib +/+ "Files" +/+ folder.asString +/+ (type.asString.firstToUpper ++ ".scd"), ModFile.fileText(arr)) };
	};
	Radicles.selLibs(["Main", "RadTestLib"]);
};
// what the four readers give for every name of the library: [type, name,
// definition, plain function, specs, description], as text
~radConvertRead = {
	(~radConvertUnits.collect{|item| [item[0], item[1]] } ++ [[\filter, 'radtestnodef']]).collect{|item|
		item ++ [\synthdef, \synth, \spec, \description].collect{|kind|
			ModFile.new(kind, item[0]).read(item[1], false).cs }
	}
};
~radConvertOldFiles = { ~radLibFiles.().reject{|item|
	["Block/", "Filter/", "Space/"].any{|folder| item[0].beginsWith(folder) } } };
~radConvertUnitFiles = { ~radLibFiles.().select{|item|
	["Block/", "Filter/", "Space/"].any{|folder| item[0].beginsWith(folder) } } };
~radConvertLeft = [
	[\filter, 'radtestdiffer', "its specs in SpecFiles differ from its definition's"],
	[\filter, 'radtestsynthdiffer', "its plain function in SynthFiles differs from its definition"],
	[\filter, 'radtestlag', "its specs in SpecFiles differ from its definition's"],
	[\filter, 'radtestcaps', "its name differs from radtestCaps only in capitals"],
	[\filter, 'radtestCaps', "its name differs from radtestcaps only in capitals"],
	[\filter, 'radtestnodef', "it has no definition in SynthDefFiles"]
];

// every unit that can be converted gets its unit file, which gives what the
// old files gave (the readers give the same before and after, and the unit
// files themselves give it); the units that cannot are listed, said and not
// written; the old files are byte for byte as they were
~radTest.("convert-library",
	code: {
		~radConvertLibMake.();
		~radConvertBefore = ~radConvertRead.();
		~radConvertOld = ~radConvertOldFiles.();
		~radConvertGot = SynthDefFile.convert("RadTestLib", window: false);
		~radConvertAfter = ~radConvertRead.();
		~radConvertOldAfter = ~radConvertOldFiles.();
		~radConvertFiles = ~radConvertUnitFiles.();
	},
	check: {
		var root = ~radUnitLibPath.() +/+ "Files", fromFiles, notes;
		// what each unit file gives, as the readers give it
		fromFiles = [[\filter, 'radtestunit'], [\filter, 'radtestnodesc'], [\block, 'radtestblock']].collect{|item|
			var unit = ModFile.loadUnit(root +/+ item[0].asString.firstToUpper +/+ (item[1] ++ ".scd"));
			item ++ [\synthdef, \synth, \spec, \description].collect{|kind| ModFile.unitValue(unit, kind).cs } };
		notes = ~radConvertLeft.collect{|item| "RadTestLib: " ++ item[0] ++ " " ++ item[1] ++ " left as it was: " ++ item[2] }
		++ ["RadTestLib: 3 units written as unit files, 6 left as they were (listed above); the old files are kept"];
		case
		{ ~radConvertFiles.collect(_[0]) != ["Block/radtestblock.scd", "Filter/radtestnodesc.scd", "Filter/radtestunit.scd"] }
		{ "unit files: " ++ ~radConvertFiles.collect(_[0]).cs }
		{ ~radConvertFiles.detect{|item| item[0] == "Filter/radtestunit.scd" }[1] != ~radUnitText }
		{ "radtestunit.scd: " ++ ~radConvertFiles.detect{|item| item[0] == "Filter/radtestunit.scd" }[1].cs }
		{ ~radConvertOldAfter.cs != ~radConvertOld.cs } { "the old files changed" }
		{ ~radConvertAfter.cs != ~radConvertBefore.cs }
		{ "the readers changed: " ++ (~radConvertAfter.reject{|item| ~radConvertBefore.includesEqual(item) }).cs }
		{ fromFiles.any{|item| ~radConvertBefore.includesEqual(item).not } }
		{ "a unit file gives: " ++ fromFiles.reject{|item| ~radConvertBefore.includesEqual(item) }.cs }
		{ ~radConvertGot.cs != ~radConvertLeft.cs } { "answered " ++ ~radConvertGot.cs }
		{ ~radNotes.cs != notes.cs } { "notes: " ++ ~radNotes.cs }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// a unit that already has a unit file keeps it as it is (listed), and
// converting again writes nothing: every file is as after the first time
~radTest.("convert-keeps-unit-files-and-twice",
	code: {
		~radConvertLibMake.();
		~radConvertOwn = "(desc: \"already here\", def: {arg gain = 1 -> [0, 9]; \\in * gain })\n";
		~radUnitWrite.(~radUnitLibPath.() +/+ "Files/Filter/radtestunit.scd", ~radConvertOwn);
		~radConvertGot = [SynthDefFile.convert("RadTestLib", window: false)];
		~radConvertFirst = ~radLibFiles.();
		~radConvertGot = ~radConvertGot.add(SynthDefFile.convert("RadTestLib", window: false));
		~radConvertSecond = ~radLibFiles.();
	},
	check: {
		var exists = "it already has a unit file";
		var first = [[\filter, 'radtestunit', exists]] ++ ~radConvertLeft;
		var second = [[\block, 'radtestblock', exists], [\filter, 'radtestunit', exists],
			[\filter, 'radtestnodesc', exists]] ++ ~radConvertLeft;
		case
		{ File.readAllString(~radUnitLibPath.() +/+ "Files/Filter/radtestunit.scd") != ~radConvertOwn }
		{ "the unit file was replaced" }
		{ ~radConvertGot[0].cs != first.cs } { "the first time answered " ++ ~radConvertGot[0].cs }
		{ ~radConvertGot[1].cs != second.cs } { "the second time answered " ++ ~radConvertGot[1].cs }
		{ ~radConvertSecond.cs != ~radConvertFirst.cs } { "the second time changed: " ++ ~radConvertSecond.collect(_[0]).cs }
		{ ~radConvertFirst.select{|item| item[0].beginsWith("Filter/") or: { item[0].beginsWith("Block/") } }.collect(_[0])
			!= ["Block/radtestblock.scd", "Filter/radtestnodesc.scd", "Filter/radtestunit.scd"] }
		{ "unit files: " ++ ~radConvertFirst.collect(_[0]).cs }
		{ ~radNotes.includesEqual("RadTestLib: 2 units written as unit files, 7 left as they were (listed above); the old files are kept").not
			or: { ~radNotes.includesEqual("RadTestLib: 0 units written as unit files, 9 left as they were (listed above); the old files are kept").not } }
		{ "notes: " ++ ~radNotes.cs }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// Main is not converted here, by name or by number (piece 6 converts it); a
// library must be named (UserLib is not taken when none is given: it is read
// here, never written); a library that is not there is said; a library with
// no units says so. Nothing is written, Main's and UserLib's files do not
// change.
~radTest.("convert-refuses-main",
	code: {
		~radConvertBefore = ~radFolderFiles.(Radicles.mainPath +/+ "Files");
		~radConvertUserBefore = ~radFolderFiles.(Radicles.libPath +/+ "UserLib");
		~radUnitLibMake.((), true);
		~radConvertGot = [
			SynthDefFile.convert("Main", window: false),
			SynthDefFile.convert(0, window: false),
			SynthDefFile.convert("RadTestNoSuchLib", window: false),
			SynthDefFile.convert(window: false)
		];
		~radConvertEmpty = SynthDefFile.convert("RadTestLib", window: false);
		~radConvertAfter = ~radFolderFiles.(Radicles.mainPath +/+ "Files");
		~radConvertUserAfter = ~radFolderFiles.(Radicles.libPath +/+ "UserLib");
		~radConvertFiles = ~radLibFiles.();
	},
	check: {
		var expect = ["Main's units are not converted here: Main is converted on its own",
			"Main's units are not converted here: Main is converted on its own",
			"There is no library RadTestNoSuchLib",
			"Say which library: SynthDefFile.convert(\"MarkLib\")"];
		case
		{ ~radConvertGot.any(_.notNil) } { "answered " ++ ~radConvertGot.cs }
		{ ~radConvertAfter.cs != ~radConvertBefore.cs } { "Main's files changed" }
		{ ~radConvertUserAfter.cs != ~radConvertUserBefore.cs } { "UserLib's files changed" }
		{ ~radSaid.size != expect.size or: { expect.any{|words, i| ~radSaid[i].contains(words).not } } } { "said: " ++ ~radSaid.cs }
		{ ~radConvertEmpty != [] } { "an empty library answered " ++ ~radConvertEmpty.cs }
		{ ~radConvertFiles.any{|item| item[0].beginsWith("Filter/") or: { item[0].beginsWith("Block/") } } } { "written: " ++ ~radConvertFiles.collect(_[0]).cs }
		{ ~radNotes != ["RadTestLib: nothing to convert"] } { "notes: " ++ ~radNotes.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// an old file that is there and does not load (here the descriptions of
// effects) gave nothing, which is not the same as empty: every unit of that
// type is left (written without it, its unit file would hide what the file
// holds for good); the other types are converted
~radTest.("convert-old-file-does-not-load",
	code: {
		~radConvertLibMake.();
		~radUnitWrite.(~radUnitLibPath.() +/+ "Files/DescriptionFiles/Filter.scd", "[\n{ [ 'radtestunit', \"radtest unit\" ] }.value,\n");
		~radConvertGot = SynthDefFile.convert("RadTestLib", window: false);
		~radConvertFiles = ~radConvertUnitFiles.();
	},
	check: {
		var why = "its DescriptionFiles file did not load";
		var expect = ['radtestunit', 'radtestnodesc', 'radtestdiffer', 'radtestsynthdiffer', 'radtestlag',
			'radtestcaps', 'radtestCaps', 'radtestnodef'].collect{|name| [\filter, name, why] };
		var said = ~radSaid.select{|line| line.contains("RadTestLib/Files/DescriptionFiles/Filter.scd did not load") };
		case
		{ ~radConvertFiles.collect(_[0]) != ["Block/radtestblock.scd"] } { "unit files: " ++ ~radConvertFiles.collect(_[0]).cs }
		{ ~radConvertGot.cs != expect.cs } { "answered " ++ ~radConvertGot.cs }
		{ said.size != 1 } { "said: " ++ ~radSaid.cs }
		{ ~radNotes.last != "RadTestLib: 1 units written as unit files, 8 left as they were (listed above); the old files are kept" }
		{ "notes: " ++ ~radNotes.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	errors: true,
	snapshot: false
);

// a definition that is an open function (it uses a variable from outside
// it) has no text of its own to write; a unit with no plain function in
// SynthFiles is said to miss it (not to differ). Both are left alone.
~radTest.("convert-open-function-and-missing-copy",
	code: {
		~radUnitLibOld.((
			SynthDefFiles: "[\n{ var k = 2; [ 'radtestopen', {arg amp = 1 -> [0, 1]; \\in * amp * k } ] }.value,\n{ [ 'radtestnosynth', {arg amp = 1 -> [0, 1]; \\in * amp } ] }.value\n]\n",
			SynthFiles: "[\n{ var k = 2; [ 'radtestopen', {arg amp = 1 ; \\in * amp * k } ] }.value\n]\n",
			SpecFiles: "[\n{ [ 'radtestopen', [ [ 'amp', [ 0, 1 ] ] ] ] }.value,\n{ [ 'radtestnosynth', [ [ 'amp', [ 0, 1 ] ] ] ] }.value\n]\n",
			DescriptionFiles: "[\n{ [ 'radtestopen', \"open\" ] }.value\n]\n"
		));
		~radConvertGot = SynthDefFile.convert("RadTestLib", window: false);
		~radConvertFiles = ~radConvertUnitFiles.();
	},
	check: {
		var expect = [[\filter, 'radtestopen', "its definition cannot be written as text"],
			[\filter, 'radtestnosynth', "its plain function is missing from SynthFiles"]];
		case
		{ ~radConvertFiles.notEmpty } { "unit files: " ++ ~radConvertFiles.collect(_[0]).cs }
		{ ~radConvertGot.cs != expect.cs } { "answered " ++ ~radConvertGot.cs }
		{ ~radNotes.last != "RadTestLib: 0 units written as unit files, 2 left as they were (listed above); the old files are kept" }
		{ "notes: " ++ ~radNotes.cs }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	teardown: ~radUnitLibClean,
	snapshot: false
);

// ---- piece 6: Main converted ----
// Every unit of Main reads back from its own unit file (Files/<Type>/) as it
// read from Main's old files in v0.7.0 (Tests/fixtures/main-units-v0.7.0.scd):
// the same plain function, apart from spaces at the ends of lines (43 units'
// copies had them, two with a non-breaking space), the same specs and the
// same description; no other names are listed. What was decided differs:
// sinekey and sinekey2 have `->` for `=>` before lag, so lag has its own
// range and sinekey2's inv3 the range of its definition (11 Dec 2026); pch3,
// harm and harm2 have a description; the 134 old RAVE block entries with no
// definition are gone (12 Dec 2026). Main's old files of units are gone.
~radMainBefore = { (Radicles.mainPath +/+ "Tests/fixtures/main-units-v0.7.0.scd").load };
// a text without the spaces (and non-breaking spaces) at the ends of lines
~radLineEnds = {|text|
	var nbsp = String.newFrom([194.asAscii, 160.asAscii]);
	text.split($\n).collect{|line|
		var again = true;
		while { again } {
			again = false;
			if(line.notEmpty and: { line.last.isSpace }, { line = line.drop(-1); again = true });
			if(line.endsWith(nbsp), { line = line.drop(-2); again = true });
		};
		line
	}.join("\n")
};
~radMainDecided = (
	specs: (
		sinekey: "[['key', [0, 23], {|val| val.round(1)}], ['oct', [0.25, 4]], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 1]], ['lag', [0, 0.1]]]",
		sinekey2: "[['key', [0, 23], {|val| val.round(1)}], ['oct', [0.25, 4]], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 1]], ['lag', [0, 0.1]], ['inv1', [-24, 24], {|val| val.round(12)}], ['inv2', [-24, 24], {|val| val.round(12)}], ['inv3', [-24, 24], {|val| val.round(12)}]]"
	),
	// the plain function: lag's default is 0.01 (the spec is taken out)
	func: (sinekey: ["lag = 0.01 => [0,0.1]", "lag = 0.01 "], sinekey2: ["lag = 0.01 => [0,0.1]", "lag = 0.01 "]),
	desc: (
		pch3: "pitch shifter following the pitch of a sound input, scaled by its amplitude",
		harm: "harmoniser: four pitch shifters, each with its own settings",
		harm2: "harmoniser: four pitch shifters sharing one window, dispersion and lag"
	)
);
~radTest.("main-units-read-back",
	code: { Radicles.selLibs(["Main"]) },
	check: {
		var before = ~radMainBefore.(), excl = Radicles.excludeLibs, problems = [], files = Radicles.mainPath +/+ "Files";
		before.do{|entry|
			var class = entry[0], key = entry[1], func = entry[2], specs = entry[3], desc = entry[4], got;
			~radMainDecided[\func][key] !? {|fix| func = func.replace(fix[0], fix[1]) };
			specs = ~radMainDecided[\specs][key] ? specs;
			desc = desc ? ~radMainDecided[\desc][key];
			if(File.exists(files +/+ class.asString.firstToUpper +/+ (key ++ ".scd")).not, {
				problems = problems.add(class ++ " " ++ key ++ ": no unit file") });
			got = SynthFile.read(class, key, excl).cs;
			if(~radLineEnds.(got) != ~radLineEnds.(func), {
				problems = problems.add(class ++ " " ++ key ++ ": function " ++ got.cs) });
			got = SpecFile.read(class, key, false, excl).cs;
			if(got != specs, { problems = problems.add(class ++ " " ++ key ++ ": specs " ++ got) });
			got = DescriptionFile.read(class, key, false, excl);
			if(got != desc, { problems = problems.add(class ++ " " ++ key ++ ": description " ++ got.cs) });
		};
		ModFile.unitTypes.do{|class|
			var names = before.select{|entry| entry[0] == class }.collect{|entry| entry[1] }.sort;
			[SynthDefFile, SynthFile, SpecFile, DescriptionFile].do{|reader|
				var got = (reader.read(class, exclude: excl) ? []).copy.sort;
				if(got != names, { problems = problems.add(reader.name ++ " " ++ class ++ " names: "
					++ got.difference(names).cs ++ " more, " ++ names.difference(got).cs ++ " missing") });
			};
		};
		["SynthDefFiles", "DescriptionFiles"].do{|folder|
			if(File.exists(files +/+ folder), { problems = problems.add(folder ++ " is still there") }) };
		["SynthFiles", "SpecFiles"].do{|folder|
			ModFile.unitTypes.do{|class|
				if(File.exists(files +/+ folder +/+ (class.asString.firstToUpper ++ ".scd")), {
					problems = problems.add(folder +/+ class.asString.firstToUpper ++ ".scd is still there") }) } };
		case
		{ before.size != 139 } { "the record of before has " ++ before.size ++ " units" }
		{ problems.notEmpty } { problems.size.asString ++ " problems: " ++ problems.keep(12).join("; ") }
		{ ~radSaid.notEmpty } { "said: " ++ ~radSaid.cs }
		{ true }
	},
	snapshot: false
);

// a mistyped type on Main is said: since Main became unit files (piece 6) it
// has no Files/SynthDefFiles, and the readers answered nil without the
// "Class not found" warning they gave before (decided 14 Dec 2026). They
// answer nil, with no error after the warning.
~radTest.("main-mistyped-type-warns",
	code: { Radicles.selLibs(["Main"]) },
	check: {
		var excl = Radicles.excludeLibs, problems = [];
		[
			["SynthFile", { SynthFile.read(\blockk, \sine, excl) }],
			["SpecFile", { SpecFile.read(\blockk, \sine, false, excl) }],
			["DescriptionFile", { DescriptionFile.read(\blockk, \sine, false, excl) }]
		].do{|entry|
			var got;
			~radSaid = [];
			got = entry[1].value;
			if(got.notNil, { problems = problems.add(entry[0] ++ " answered " ++ got.cs) });
			if(~radSaid.any{|said| said.contains("Class not found") }.not, {
				problems = problems.add(entry[0] ++ " said " ++ ~radSaid.cs) });
		};
		if(problems.isEmpty, { true }, { problems.join("; ") })
	},
	snapshot: false
);
