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
// (passed before the change too: it guards what must not move)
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
		~radUnitThrowsRead = SynthFile.read(\filter, \radtestthrows, false);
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

