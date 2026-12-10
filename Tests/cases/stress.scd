// 5a (Dec 2026, docs/design/step5a-one-at-a-time.md): commands typed while
// another is still at work. Every other test waits for quiet between
// commands, so none of them can see two commands getting in each other's way
// (the Nov 2026 review, C2 and T2). Here they overlap on purpose. What is
// posted then depends on timing, so no snapshot is kept: what decides is
// whether the mixer is whole afterwards (~radStressProblem), the document
// check, and that no error was posted.

// A strip's solo, record arm, output and sends, read by its name: solo and
// record arm as the mixer keeps them (its lists by place, today; worked out
// from the strip's record after 5b piece 2), output and sends as the
// document reads them (by name, sends by bus). (sends: the buses, sorted)
~radStressStrip = {|name|
	var az = Radicles.aZ, names = (az.mixTrackNames ? []).collect(_.asSymbol), i = names.indexOf(name.asSymbol), doc;
	i !? {
		doc = RadUnit.refresh(RadDoc.current.copy).at(name.asSymbol) ? ();
		(solo: (az.soloStates ? [])[i], rec: (az.recStates ? [])[i], output: doc[\output],
			sends: (doc[\sends] ? ()).keys.asArray.sort)
	}
};

// Is the mixer whole? true, or what is wrong.
// want: (tracks: n, buses: n, fx: [tags], playing: [block numbers],
// strips: (track1: (solo: 0, rec: 0, output: \master, sends: [\bus1]), ...)),
// each optional; a strip's entry names only what is compared.
~radStressProblem = {|want|
	var az = Radicles.aZ, names, fx, inTracks, sizes, blockSizes, bad, got;
	want = want ? ();
	names = (az.mixTrackNames ? []).collect(_.asSymbol);
	fx = (az.filters ? []).collect{|item| item[0] };
	inTracks = (az.tracks ? []).flat.select{|item| item.isKindOf(Symbol) and: { item.asString.beginsWith("filter") } };
	// one entry for each strip in each of these lists (a list that is not
	// made yet is left out; outputSettings has none for the master)
	sizes = [\mixTrackNdefs, \outputSettings, \soloStates, \muteStates, \recStates, \tracks, \space]
		.select{|key| az.perform(key).notNil }
		.collect{|key| key -> (az.perform(key).size + if(key == \outputSettings, { 1 }, { 0 })) };
	blockSizes = [Block.ndefs, Block.blocks, Block.liveBlocks].collect{|list| (list ? []).size };
	case
	{ names.asSet.size != names.size } { "a strip is listed twice: " ++ names.cs }
	{ (bad = sizes.detect{|pair| pair.value != names.size }).notNil } {
		"there are " ++ names.size ++ " strips (" ++ names.cs ++ ") but the mixer's list " ++ bad.key ++ " is " ++ (names.size - bad.value).abs ++ if(bad.value > names.size, { " too long" }, { " too short" }) }
	{ (bad = names.detect{|name| Ndef(name).source.isNil }).notNil } { "the strip " ++ bad ++ " has nothing in it" }
	{ fx.asSet.size != fx.size } { "an effect is listed twice: " ++ fx.cs }
	{ (bad = fx.detect{|tag| inTracks.includes(tag).not }).notNil } { "the effect " ++ bad ++ " is listed but not in its strip" }
	{ (bad = inTracks.detect{|tag| fx.includes(tag).not }).notNil } { "the effect " ++ bad ++ " is in its strip but not listed" }
	{ (bad = fx.detect{|tag| Ndef(tag).source.isNil }).notNil } { "the effect " ++ bad ++ " has nothing in it" }
	{ blockSizes.asSet.size != 1 } { "the blocks' lists have different lengths: " ++ blockSizes.cs }
	{ want[\tracks].notNil and: { names.count{|name| name.asString.beginsWith("track") } != want[\tracks] } } {
		"tracks: " ++ names.cs ++ ", not " ++ want[\tracks] ++ " of them" }
	{ want[\buses].notNil and: { names.count{|name| name.asString.beginsWith("bus") } != want[\buses] } } {
		"buses: " ++ names.cs ++ ", not " ++ want[\buses] ++ " of them" }
	{ want[\fx].notNil and: { fx.asSet != want[\fx].asSet } } {
		"effects: " ++ fx.cs ++ ", not " ++ want[\fx].cs }
	{ want[\playing].notNil and: { (bad = (1..3).detect{|n|
		(Block.liveBlocks ? [])[n - 1].notNil != want[\playing].includes(n) }).notNil } } {
		"block " ++ bad ++ " is " ++ if(want[\playing].includes(bad), { "not playing" }, { "still playing" }) }
	// solo, record arm, output and sends, by strip name (5b)
	{ want[\strips].notNil and: { (bad = want[\strips].keys.asArray.sort.detect{|name|
		got = ~radStressStrip.(name);
		got.isNil or: { want[\strips][name].keys.any{|key| got[key] != want[\strips][name][key] } } }).notNil } } {
		if(got.isNil, { "the strip " ++ bad ++ " is not there" }, {
			bad ++ ": " ++ got.select{|v, k| want[\strips][bad].includesKey(k) }.cs ++ ", not " ++ want[\strips][bad].cs
			++ " (strips " ++ names.cs ++ ", soloStates " ++ az.soloStates.cs ++ ", recStates " ++ az.recStates.cs ++ ")" }) }
	// a command that was not known or did not finish is said (5a, part 1)
	// (want[\said]: words that what is said may hold, for a test where
	// something is rightly said)
	{ (bad = ~radSaid.detect{|said| (want[\said] ? []).any{|words| said.contains(words) }.not }).notNil } { "said: " ++ bad }
	{ true }
};

// Type commands with no wait between them (or a gap), each as the call
// window would, then wait until nothing has been posted for `quiet` seconds.
~radStressType = {|cmds, gap = 0, quiet = 5, limit = 240|
	var last = Main.elapsedTime, t0, before = Radicles.postCapture;
	Radicles.postCapture = {|str, channel, source| last = Main.elapsedTime; before.value(str, channel, source) };
	cmds.do{|cmd|
		// in a routine of its own: an error in one command does not end the typing
		{ Radicles.cW.callFunc(cmd) }.fork(AppClock);
		gap.value.wait;
	};
	t0 = Main.elapsedTime;
	last = t0;
	while({ (Main.elapsedTime - last) < quiet and: { (Main.elapsedTime - t0) < limit } }, { 0.2.wait });
	Radicles.postCapture = before;
	if(Server.default.serverRunning, { Server.default.sync });
};

// Seen to fail on 8 Dec 2026, before commands took turns (part 3), which
// until then was only read from the code (the review's C2):
// - two effects for one strip: the first was listed but not in its strip;
// - an effect and its removal: the effect stayed;
// - an effect for a track being removed: the effect was listed for a track
//   that was gone, and an error was posted.

// two effects for one strip, typed together: both are there
~radTest.("two-effects-at-once",
	setup: ["start 2"],
	code: { ~radStressType.(["fx t 1 1 pch", "fx t 1 2 dl1"]) },
	check: { ~radStressProblem.((tracks: 2, fx: [\filterTrack_1_1, \filterTrack_1_2])) },
	snapshot: false
);

// effects for two strips, typed together
~radTest.("effects-on-two-strips-at-once",
	setup: ["start 2"],
	code: { ~radStressType.(["fx t 1 1 pch", "fx t 2 1 dl1", "fx m 1 pch"]) },
	check: { ~radStressProblem.((tracks: 2, fx: [\filterTrack_1_1, \filterTrack_2_1, \filterMaster_1_1])) },
	snapshot: false
);

// an effect and then its removal, typed together: it is gone
~radTest.("effect-and-its-removal-at-once",
	setup: ["start 2"],
	code: { ~radStressType.(["fx t 1 1 pch", "fx rm t 1 1"]) },
	check: { ~radStressProblem.((tracks: 2, fx: [])) },
	snapshot: false
);

// a track removed while it is given an effect: the track and the effect are
// gone, and it is said that the track was not there for the effect
~radTest.("effect-on-a-track-being-removed",
	setup: ["start 3"],
	code: { ~radStressType.(["t rm 2", "fx t 2 1 pch"]) },
	check: { ~radStressProblem.((tracks: 2, fx: [], said: ["Track not found: track2"])) },
	snapshot: false
);

// two tracks removed together
~radTest.("two-tracks-removed-at-once",
	setup: ["start 4", "fx t 2 1 pch", "fx t 4 1 dl1"],
	code: { ~radStressType.(["t rm 2", "t rm 3"]) },
	check: {
		var names = Radicles.aZ.mixTrackNames.collect(_.asSymbol);
		if(names.includes(\track2) or: { names.includes(\track3) }, { "strips: " ++ names.cs }, {
			~radStressProblem.((tracks: 2, fx: [\filterTrack_4_1])) })
	},
	snapshot: false
);

// tracks and buses added together, each with an effect straight away
~radTest.("tracks-and-buses-added-at-once",
	setup: ["start 2"],
	code: { ~radStressType.(["t add", "b add", "t add", "fx t 1 1 pch"]) },
	check: { ~radStressProblem.((tracks: 4, buses: 2, fx: [\filterTrack_1_1])) },
	snapshot: false
);

// blocks started and stopped together with effects being made
~radTest.("blocks-and-effects-at-once",
	setup: ["start 3"],
	code: { ~radStressType.(["blk 1 sine", "fx t 1 1 pch", "blk 2 sine", "fx t 2 1 dl1", "blk 3 sine", "st 2"]) },
	check: { ~radStressProblem.((tracks: 3, fx: [\filterTrack_1_1, \filterTrack_2_1], playing: [1, 3])) },
	snapshot: false
);

// A longer run: 40 commands on three tracks, chosen at random (the same ones
// every run): effects made and removed in slots 1 and 2, blocks started and
// stopped, a fourth and fifth track and a second bus added and removed,
// sends made, volumes, pans and mutes in between. The list keeps count of
// what should be there at the end.
// (made in a routine of its own, so that the seed is not left on the
// thread that loads this file: the IDE's, when the tests are run from it)
~radStressScript = Routine({
	var cmds = [], tracks = 3, buses = 1, fx = Set[], playing = Set[], slow = [], sending = Set[], strips;
	var add = {|cmd, wait| cmds = cmds.add(cmd); slow = slow.add(if(wait.notNil, { [cmd, wait] }, { cmd })) };
	thisThread.randSeed = 2026;
	40.do{
		var n = rrand(1, 3), slot = rrand(1, 2), tag = ("filterTrack_" ++ n ++ "_" ++ slot).asSymbol;
		[
			{ add.("fx t " ++ n ++ " " ++ slot ++ " " ++ ["pch", "dl1"].choose); fx.add(tag) },
			{ add.("fx t " ++ n ++ " " ++ slot ++ " " ++ ["pch", "dl1"].choose); fx.add(tag) },
			{ if(fx.includes(tag), { add.("fx rm t " ++ n ++ " " ++ slot, 4); fx.remove(tag) }, {
				add.("vol t " ++ n ++ " " ++ rrand(-20, 0)) }) },
			{ add.("blk " ++ n ++ " sine"); playing.add(n) },
			{ if(playing.includes(n), { add.("st " ++ n, 3); playing.remove(n) }, {
				add.("pan t " ++ n ++ " " ++ [-0.5, 0, 0.5].choose) }) },
			{ if(tracks < 5, { add.("t add", 3); tracks = tracks + 1 }, { add.("t rm", 6); tracks = tracks - 1 }) },
			{ if(tracks > 3, { add.("t rm", 6); tracks = tracks - 1 }, { add.("t add", 3); tracks = tracks + 1 }) },
			{ if(buses < 2, { add.("b add", 3); buses = buses + 1 }, { add.("b rm", 6); buses = buses - 1 }) },
			{ add.("snd t " ++ n ++ " 1 1 -6"); sending.add(n) },
			{ add.("vol t " ++ n ++ " " ++ rrand(-20, 0)) },
			{ add.("mute t " ++ n) }
		].choose.value;
	};
	// solo, record arm, output and sends by strip name: tracks 1 to 3 and
	// bus 1 are never removed (t rm and b rm take the last)
	strips = (bus1: (solo: 0, rec: 0, output: \master, sends: []));
	(1..3).do{|n| strips.put(("track" ++ n).asSymbol, (solo: 0, rec: 0, output: \master,
		sends: if(sending.includes(n), { [\bus1] }, { [] }))) };
	(cmds: cmds, slow: slow,
		want: (tracks: tracks, buses: buses, fx: fx.asArray, playing: playing.asArray, strips: strips)).yield
}).next;

// typed one at a time, each waiting for the one before: this is what the
// run above must also come to
~radTest.("forty-commands-one-at-a-time",
	setup: ["start 3"],
	cmds: ~radStressScript[\slow],
	check: { ~radStressProblem.(~radStressScript[\want]) },
	snapshot: false, timeout: 500
);

// typed with a fifth of a second or less between them (commands do overlap
// here; it passed in the cloud on 8 Dec, but until part 3 that is a matter
// of timing: if it fails on another machine, mark it known like the others)
~radTest.("forty-commands-typed-fast",
	setup: ["start 3"],
	code: { ~radStressType.(~radStressScript[\cmds], { rrand(0.0, 0.2) }, 6) },
	check: { ~radStressProblem.(~radStressScript[\want]) },
	snapshot: false, timeout: 500
);

// typed with no time between them at all
~radTest.("forty-commands-typed-at-once",
	setup: ["start 3"],
	code: { ~radStressType.(~radStressScript[\cmds], 0, 6) },
	check: { ~radStressProblem.(~radStressScript[\want]) },
	snapshot: false, timeout: 500
);

// 5b: a solo, a record arm and a send made first stay on their strips,
// by name, through the forty commands typed at once (tracks added and
// removed around them)
~radTest.("forty-commands-keep-solo-rec-and-sends",
	setup: ["start 3", "solo t 2", "recen t 3", "snd t 3 1 1 -3"],
	code: { ~radStressType.(~radStressScript[\cmds], 0, 6) },
	check: {
		var want = ~radStressScript[\want].copy, strips = ();
		~radStressScript[\want][\strips].keysValuesDo{|name, strip| strips.put(name, strip.copy) };
		strips[\track2][\solo] = 1;
		strips[\track3][\rec] = 1;
		strips[\track3][\sends] = [\bus1];
		~radStressProblem.(want.put(\strips, strips))
	},
	snapshot: false, timeout: 500
);

// 5b: solo, record arm and a send typed at once with tracks being added
// and removed: each lands on the strip it names (fault 1 of the 5b note)
~radTest.("solo-rec-and-send-typed-while-tracks-change",
	setup: ["start 2"],
	code: { ~radStressType.(["t add", "solo t 2", "t add", "recen b 1", "t rm", "snd t 1 1 1 -6"]) },
	check: {
		~radStressProblem.((tracks: 3, buses: 1, strips: (
			track1: (solo: 0, rec: 0, output: \master, sends: [\bus1]),
			track2: (solo: 1, rec: 0, output: \master, sends: []),
			track3: (solo: 0, rec: 0, output: \master, sends: []),
			bus1: (solo: 0, rec: 1, output: \master, sends: []))))
	},
	snapshot: false,
	known: "5b piece 2: the record arm for bus 1 lands on track 3's place (seen 10 Dec 2026)"
);
