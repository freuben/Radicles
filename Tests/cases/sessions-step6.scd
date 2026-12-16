// Step 6 (sessions), piece 1: the tests the later pieces must make pass
// (docs/design/step6-sessions.md, "The pieces, in order"). Those that fail
// today are marked known with the piece that makes them pass; a piece that
// makes one pass removes its marker.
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
// Today `save` keeps only the count, so `load` gives track1 and track2.
// Made to pass by piece 5 (the ordered build, strips by name).
~radAuditPair.("gap", ["start 3", ["t rm 2", 3], "vol t 3 -7", "pan t 1 0.25"],
	known: "step 6 piece 5: strip names with a gap (track1, track3) come back as track1, track2");

// 2. A pattern playing (it starts again from its beginning).
// Made to pass by piece 5 (patterns in the session, by name and data).
// The note says patterns come back today: in the cloud (14 Dec) the load
// posts "Message 'at' not understood" and block1 does not play.
~radAuditPair.("patterns", ["start 2", ["pn 1 test1", 2]],
	known: "step 6 piece 5: a pattern does not come back (load posts an error)",
	cleanup: ~radS6StopBlock1);

// 3. A stopped block: it comes back, stopped, with its values.
// Made to pass by piece 5 (stopped blocks in the session). The note says
// they come back today: in the cloud (14 Dec) the load posts "Message
// 'setnnil' not understood" and the stopped block's values are lost.
~radAuditPair.("stopped", ["start 2", "blk 1 sine", "blkset 1 freq 330", "blk 2 sinekey", ["st 1", 2]],
	known: "step 6 piece 5: a stopped block loses its values (load posts an error)");

// 4. An `@` buffer (a recording buffer, kept by its size) played by a block.
// Made to pass by piece 5 (buffers: `@` buffers by size).
~radAuditPair.("recbuf", ["start 2", "@ 2", ["blk 1 loop @1", 2], "blkset 1 rate 0.5"],
	known: "step 6 piece 5: an @ buffer and the block playing it do not come back");

// 5. Controllers: a line that triggers a command, and a fader mapped to a
// MIDI controller. After the load the line must still run its command.
// Passes today (save keeps the mappings); piece 5 must keep it passing
// (controllers by what they drive, the line as typed).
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
// Passes today (save keeps them with the mixer); piece 5 must keep it
// passing (record arm and record settings in the session).
~radAuditPair.("recarm", ["start 2 1", "recen t 2", "recen b 1", "dirinrec [1]"]);

// 7. Outputs: a strip taken off the master, and the master's hardware
// outputs swapped (mapouts).
// Passes today (save keeps them with the mixer); piece 5 must keep it
// passing (outputs, mapouts with the master).
~radAuditPair.("outputs", ["start 3", "outmenu t 2 0", ["mapouts [2,1]", 2]]);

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
