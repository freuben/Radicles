// Step 6 (sessions): the tests of its pieces (docs/design/step6-sessions.md,
// "The pieces, in order"). Piece 1 wrote the pairs that the later pieces
// make pass; one that does not pass yet is marked known with the piece that
// will make it pass, and that piece removes the marker. Piece 5 (`load` on
// a fresh start, the ordered build) made 1 to 4 pass.
// Pairs as in sessions.scd: <name>-save builds and saves, <name>-load starts
// a fresh SuperCollider, loads and compares the fingerprint (read from the
// Ndefs and lists, not from the document; it now also reads the outputs and
// the record inputs). The pairs depend on each other: run the whole case, in
// order.

(~radTestDir +/+ "fixtures/sessions-fingerprint.scd").load;

// stop a pattern before the server quits: a note it sends while the server
// is quitting posts a FAILURE IN SERVER (block-presets.scd)
~radS6StopBlock1 = {
	var block = Ndef.dictFor(Server.default).envir[\block1];
	if(block.notNil and: { block.source.notNil }, { Radicles.cW.callFunc("st 1"); 1.wait });
};

// 1. Strip names with a gap: after `t rm 2` the mixer has track1 and track3.
// They come back by name (piece 5; before it `save` kept only the count and
// `load` gave track1 and track2).
~radAuditPair.("gap", ["start 3", ["t rm 2", 3], "vol t 3 -7", "pan t 1 0.25"]);

// 2. A pattern playing (it starts again from its beginning).
// The session keeps what was typed for it (piece 5; before it the load
// posted "Message 'at' not understood" and block1 did not play).
~radAuditPair.("patterns", ["start 2", ["pn 1 test1", 2]],
	cleanup: ~radS6StopBlock1);

// 3. A stopped block: it comes back, stopped, with its values.
// The session keeps it as stopped, with its values (piece 5; before it the
// load posted "Message 'setnnil' not understood" and the values were lost).
~radAuditPair.("stopped", ["start 2", "blk 1 sine", "blkset 1 freq 330", "blk 2 sinekey", ["st 1", 2]]);

// 4. An `@` buffer (a recording buffer, kept by its size) played by a block.
// It comes back by its size, empty (piece 5; a recording written to disk
// comes back with piece 7a).
~radAuditPair.("recbuf", ["start 2", "@ 2", ["blk 1 loop @1", 2], "blkset 1 rate 0.5"]);

// 5. Controllers: a line that triggers a command, and a fader mapped to a
// MIDI controller. After the load the line must still run its command.
// (Controllers by what they drive, the line as typed.)
~radAuditPair.("controllers", ["start 2", "(osc /radaudit6fx <> fx t 1 pch)", "vol t 2 midicc_(19)"],
	loadCheck: {
		var before = ~radFp.()[\filters];
		NetAddr.localAddr.sendMsg('/radaudit6fx', 1);
		2.wait;
		(~radFp.()[\filters] != before)
			or: { "after the load, the controller line did not run its command (fx t 1 pch)" }
	},
	cleanup: { OSCdef.freeAll });

// 6. Record arm on a track and a bus, and the record inputs.
// (Record arm and record settings in the session.)
~radAuditPair.("recarm", ["start 2 1", "recen t 2", "recen b 1", "dirinrec [1]"]);

// 7. Outputs: a strip taken off the master, and the master's hardware
// outputs swapped (mapouts).
// (Outputs, mapouts with the master.)
~radAuditPair.("outputs", ["start 3", "outmenu t 2 0", ["mapouts [2,1]", 2]]);

// ---- piece 5: `load` on a fresh start, the ordered build ----

// 7a. `load name` alone brings everything back, sources playing (11 Dec
// 2026: `load name run` means the same), and says where it is: the eight
// stage lines in order, then that it is loaded, in SuperCollider's post
// window (heard here as notes; they are not generated code).
~radAuditPair.("plain", ["start 2 1", "blk 1 sine", "blkset 1 freq 330", ["lp 2 drums1", 3],
	"fx t 1 pch", "vol t 2 -7", "snd t 1 1 1 -6"],
	[["load radaudit_plain", 15]],
	loadCheck: {
		var head = "load radaudit_plain: ", lines, stages;
		lines = ~radNotes.select{|line| line.beginsWith(head) };
		stages = lines.select{|line| line.contains(" of 8, ") }.collect{|line| line.keep(head.size + 6) };
		case
		{ stages != (1..8).collect{|n| head ++ n ++ " of 8" } } {
			"the stage lines are not 1 to 8 in order: " ++ lines.cs }
		{ lines.isEmpty or: { lines.last.beginsWith(head ++ "loaded").not } } {
			"the last line does not say it is loaded: " ++ lines.cs }
		{ true }
	});

// 7b. `load name nosrc` builds everything but starts no source; `run`
// starts them, and then the session is as it was saved.
~radTest.("nosrc-save",
	setup: ["start 2", "blk 1 sine", "blkset 1 freq 330", ["lp 2 drums1", 3], "fx t 2 pch", ["save radaudit_nosrc", 2]],
	check: { ~radAuditSaved = true; ~radFpSave.("nosrc") },
	teardown: {
		if(~radAuditSaved != true, {
			try { PresetFile.remove(\radicles, \radaudit_nosrc, false, path: 0, post: false) };
			~radSessionFolderClean.("radaudit_nosrc") }) });
~radTest.("nosrc-load",
	setup: [["load radaudit_nosrc nosrc", 15]],
	code: {
		var envir = Ndef.dictFor(Server.default).envir;
		~radNosrcBefore = [\block1, \block2].collect{|key| envir[key] !? {|proxy| proxy.source.notNil } };
		~radNosrcFx = Radicles.aZ !? {|az| (az.filters ? []).size };
		Radicles.cW.callFunc("run");
		6.wait;
	},
	check: {
		var same;
		case
		{ ~radNosrcBefore != [false, false] } {
			"after load nosrc the blocks are there and play nothing: [false, false]; got " ++ ~radNosrcBefore.cs }
		{ ~radNosrcFx != 1 } { "after load nosrc the effect is there: 1; got " ++ ~radNosrcFx.cs }
		{ (same = ~radFpCompare.("nosrc")) != true } { same }
		{ true }
	},
	//(what run posts is the blocks' own code, snapshotted in their own tests)
	snapshot: false);

// 7c. A session saved before step 6 (an entry in Settings/Presets/Radicles.scd,
// no session folder) still loads as it did. The save test removes the
// folder `save` wrote, so only the old entry is left.
~radTest.("old-save",
	setup: ["start 2 1", "vol t 1 -8", "fx t 2 pch", "snd t 1 1 1 -6", ["save radaudit_old", 2]],
	check: {
		~radAuditSaved = true;
		~radSessionFolderClean.("radaudit_old");
		~radFpSave.("old")
	},
	teardown: {
		if(~radAuditSaved != true, {
			try { PresetFile.remove(\radicles, \radaudit_old, false, path: 0, post: false) };
			~radSessionFolderClean.("radaudit_old") }) });
~radTest.("old-load",
	setup: [["load radaudit_old run", 15]],
	check: {
		var same = ~radFpCompare.("old");
		case
		{ same != true } { same }
		{ ~radNotes.any{|line| line.contains(" of 8, ") } } {
			"an old session was loaded as a session folder (it has none)" }
		{ true }
	});

// 7d. The code a load posts, stage by stage (commands generate code): a
// small session, its load as the snapshot.
~radTest.("load-code-save",
	setup: ["start 1 1", "blk 1 sine", "blkset 1 freq 330", "fx t 1 pch", "fxset t 1 1 pitchRatio 0.5",
		"vol t 1 -6", "snd t 1 1 1 -9", ["save radaudit_code", 2]],
	check: { ~radAuditSaved = true; ~radFpSave.("code") },
	teardown: {
		if(~radAuditSaved != true, {
			try { PresetFile.remove(\radicles, \radaudit_code, false, path: 0, post: false) };
			~radSessionFolderClean.("radaudit_code") }) });
~radTest.("load-code",
	cmds: [["load radaudit_code", 15]],
	check: { ~radFpCompare.("code") });

// 7e. The master's hardware outputs swapped and a modulator on the master's
// pan: mapping the outputs makes the master's panner again, so the load maps
// them before the strips' values and modulators are set (review of piece 5).
~radAuditPair.("outmod", ["start 2", ["mapouts [2,1]", 2], ["pan m sin", 2]]);

// 7f. `load name` over a running session does nothing until piece 7: it
// says so in one line (it said nothing).
~radTest.("load-over-says",
	setup: ["start 2"],
	code: {
		~radOverTracks = Radicles.aZ.mixTrackNames.copy;
		Radicles.cW.callFunc("load radaudit_plain");
		3.wait;
	},
	check: {
		case
		{ ~radSaid.any{|line| line.contains("load radaudit_plain: a session is running") }.not } {
			"load over a running session did not say that a session is running: " ++ ~radSaid.cs }
		{ Radicles.aZ.mixTrackNames != ~radOverTracks } { "the running session was changed" }
		{ ~radNotes.any{|line| line.contains(" of 8, ") } } { "the load was started" }
		{ true }
	},
	snapshot: false);

// 7g. The mixer is never made (on a real fresh start the server boots in
// that step: a boot that fails): the load stops at once, says so, makes
// nothing more (no block before its strip), and leaves no mixer behind, so
// the next `load` works. The mixer's maker is replaced by one that never
// answers. (A server that is still booting is waited for: not tested here.)
~radTest.("load-mixer-not-made",
	code: {
		Radicles.waitLimit = 1 - Radicles.fadeTime;
		RadUnit.sessionMixerMaker = {|channels, space, list, action| nil };
		Radicles.cW.callFunc("load radaudit_plain");
		8.wait;
		~radNoMixerSaid = ~radSaid.copy;
		~radNoMixerNotes = ~radNotes.copy;
		~radNoMixerLeft = [Radicles.aZ.isNil, Block.ndefOf(1).isNil];
		RadUnit.sessionMixerMaker = nil;
		Radicles.waitLimit = 10;
		Radicles.cW.callFunc("load radaudit_plain");
		15.wait;
	},
	check: {
		var same;
		case
		{ ~radNoMixerSaid.any{|line| line.contains("load radaudit_plain: the mixer was not made") }.not } {
			"it was not said that the mixer was not made: " ++ ~radNoMixerSaid.cs }
		{ ~radNoMixerSaid.any{|line| line.contains("carrying on without it") } } {
			"the load carried on: " ++ ~radNoMixerSaid.cs }
		{ ~radNoMixerNotes.any{|line| line.contains("4 of 8, ") } } {
			"the load went on to its sources: " ++ ~radNoMixerNotes.cs }
		{ ~radNoMixerLeft != [true, true] } {
			"after the load stopped there is no mixer and no block: [true, true]; got " ++ ~radNoMixerLeft.cs }
		{ (same = ~radFpCompare.("plain")) != true } { same }
		{ true }
	},
	teardown: { RadUnit.sessionMixerMaker = nil; Radicles.waitLimit = 10 },
	snapshot: false);

// 8. The sound server is killed (not quit) while a session plays: Radicles
// must start it again and rebuild the session as it was (same fingerprint)
// with sound on its tracks. Only this test's server is killed: the one on the
// test's own port (RADTEST_PORT), never 57110. Every path ends: the rebuild
// is given a fixed 30 s, and the test as a whole 120 s (run.scd then stops
// it and its server).
// Made to pass by piece 9 (rebuild after a server crash); its sound file
// needs piece 3 (buffers after a server restart).
~radTest.("killed-server",
	setup: ["start 2", "blk 1 sine", ["lp 2 drums1", 3], "vol t 1 -6", "fx t 2 pch"],
	code: {
		var port = Server.default.addr.port;
		~radFpSave.("killed");
		("pkill -9 -f 'scsynt[h] -u " ++ port ++ "( |$)'").unixCmd(postOutput: false);
		30.wait;
	},
	check: {
		var same, sound;
		case
		{ Server.default.serverRunning.not } { "the server is not running 30 s after it was killed" }
		{ (same = ~radFpCompare.("killed")) != true } { same }
		{ (sound = ~radSound.([\track1, \track2])) != true } { sound }
		{ true }
	},
	serverMayExit: true,
	//(what is posted while the server restarts depends on timing)
	snapshot: false,
	timeout: 120,
	known: "step 6 piece 9: nothing rebuilds the session after the server is killed");
