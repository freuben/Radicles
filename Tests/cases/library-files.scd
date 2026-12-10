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
