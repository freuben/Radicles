// Step 6 (sessions), piece 7a: live recordings written to disk when they
// end (docs/design/step6-sessions.md, design 6a and question 6; decided 11
// and 16 Dec 2026). A recording into an `@` buffer (sr, lr, ...) is written
// by the server to SoundFiles/Record when it ends, never while it records;
// the file goes when the buffer is freed, at a clean end and at a start
// (those of a SuperCollider no longer running); files kept with keep (and by
// save) in SoundFiles/Play/recordings stay. A session names the recording
// and a load reads it back; after a server restart, see
// buffers-after-restart.scd.
// Every test removes only the files it wrote (named radtest or radaudit, or
// this SuperCollider's own live_<pid>_ files).

(~radTestDir +/+ "fixtures/sessions-fingerprint.scd").load;

// the Record folder, the live recordings' own folder in it (Record/live,
// review of #201), and this SuperCollider's live recordings there
~radRecFolder = { Radicles.soundFilePath +/+ "Record" };
~radLiveFolder = { ~radRecFolder.() +/+ "live" };
~radLiveFiles = { (~radLiveFolder.() +/+ "live_" ++ thisProcess.pid ++ "_*.wav").pathMatch };

// the Buffer of @N (nil when there is none)
~radAtBuf = {|n|
	var id = (Block.recbuffers ? [])[n - 1];
	id !? { (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|i| BStore.bstores[i] } }
};

// the loudest of 400 frames from the middle of a buffer, read from the
// server (0 when it does not answer within 2 s). Inside a Routine.
~radBufPeak = {|buf|
	var vals, t0 = Main.elapsedTime;
	if(buf.isNil or: { buf.numFrames.isNil }, { 0 }, {
		buf.getn((buf.numFrames * buf.numChannels / 2).asInteger, 400, {|v| vals = v });
		while({ vals.isNil and: { (Main.elapsedTime - t0) < 2 } }, { 0.02.wait });
		(vals ? [0]).abs.maxItem
	})
};

// remove the recordings files a test kept in recordings/ (radtest_* and
// radaudit_*), and the block preset it saved
~radRecKeptClean = {
	(RadUnit.recordingsPath +/+ "radtest_*.wav").pathMatch.do{|path| File.delete(path) };
	(RadUnit.recordingsPath +/+ "radaudit_*.wav").pathMatch.do{|path| File.delete(path) };
	File.delete(RadUnit.presetPath(\block, \loop, \radtest_k7a));
};

// 1. sr: the recording is written when the buffer is full, not before. The
// file holds the sound recorded (a sine on track 1).
~radTest.("written-when-it-ends",
	setup: ["start 2", "blk 1 sine", "@ 1"],
	cmds: [["sr @1 t 1", 0.3]],
	code: {
		~radRecWhile = ~radLiveFiles.();
		3.wait;
		~radRecAfter = ~radLiveFiles.();
	},
	check: {
		var buf;
		case
		{ ~radRecWhile.notEmpty } { "a file was written while it recorded: " ++ ~radRecWhile.collect(_.basename).cs }
		{ ~radRecAfter.size != 1 } { "after the recording: " ++ ~radRecAfter.size ++ " files, not 1" }
		{ (buf = Buffer.read(Server.default, ~radRecAfter[0]); Server.default.sync; 0.3.wait; ~radBufPeak.(buf)) < 0.01 } {
			buf.free; "the file holds silence" }
		{ buf.free; true }
	}
);

// 2. lr: a loop recording is written when it is stopped (lt), not when the
// buffer is full
~radTest.("loop-written-when-stopped",
	setup: ["start 2", "blk 1 sine", "@ 1"],
	cmds: [["tlr @1 t 1", 2.5]],
	code: {
		~radRecWhile = ~radLiveFiles.();
		Radicles.cW.callFunc("lt 2");
		2.wait;
		~radRecAfter = ~radLiveFiles.();
	},
	check: {
		case
		{ ~radRecWhile.notEmpty } { "the loop recording was written while it recorded" }
		{ ~radRecAfter.size != 1 } { "after lt: " ++ ~radRecAfter.size ++ " files, not 1" }
		{ true }
	}
);

// 3. a recording started again before the end is not written; the new
// one is, and the buffer has one file (the one before goes)
~radTest.("a-new-take-replaces-the-file",
	setup: ["start 2", "blk 1 sine", "@ 1"],
	code: {
		Radicles.cW.callFunc("sr @1 t 1"); 0.5.wait;
		Radicles.cW.callFunc("sr @1 t 1"); 1.2.wait;
		~radRecMid = ~radLiveFiles.();
		2.wait;
		~radRecOne = ~radLiveFiles.();
		Radicles.cW.callFunc("sr @1 t 1"); 3.wait;
		~radRecTwo = ~radLiveFiles.();
	},
	check: {
		case
		{ ~radRecMid.notEmpty } { "the first take was written although a second one started" }
		{ ~radRecOne.size != 1 } { "after the second take: " ++ ~radRecOne.size ++ " files, not 1" }
		{ ~radRecTwo.size != 1 } { "after a third take: " ++ ~radRecTwo.size ++ " files, not 1" }
		{ ~radRecTwo[0] == ~radRecOne[0] } { "the third take was not written to a new file" }
		{ true }
	},
	snapshot: false
);

// 4. the file goes when the buffer is freed (fr)
~radTest.("file-goes-when-freed",
	setup: ["start 2", "blk 1 sine", "@ 1", ["sr @1 t 1", 3]],
	cmds: [["fr @1", 1]],
	check: {
		var left = ~radLiveFiles.();
		left.isEmpty or: { "after fr @1: " ++ left.collect(_.basename).cs }
	}
);

// 5. keep files stay: a recording kept with blksave ... keep is in
// recordings/ after the buffer is freed and after a clean end; the live
// file goes
~radTest.("keep-files-stay",
	setup: ["start 2", "blk 1 sine", "@ 1", ["sr @1 t 1", 3], ["blk 2 loop @1", 2],
		["blksave 2 radtest_k7a keep radtest_take7a", 4]],
	code: {
		Radicles.cW.callFunc("fr @1"); 1.wait;
		RadRecordings.cleanEnd;
	},
	check: {
		var kept = RadUnit.recordingsPath +/+ "radtest_take7a.wav";
		case
		{ File.exists(kept).not } { "the kept file is gone" }
		{ ~radLiveFiles.().notEmpty } { "a live file is left after a clean end" }
		{ true }
	},
	teardown: ~radRecKeptClean,
	snapshot: false
);

// 6. a clean end deletes this SuperCollider's live files, and no other
~radTest.("clean-end",
	setup: ["start 2", "blk 1 sine", "@ 1", ["sr @1 t 1", 3]],
	code: {
		var other = ~radRecFolder.() +/+ "radtest_other.wav";
		~radRecBefore = ~radLiveFiles.().size;
		File.use(other, "w", {|f| f.write("x") });
		RadRecordings.cleanEnd;
		~radRecOther = File.exists(other);
		File.delete(other);
	},
	check: {
		case
		{ ~radRecBefore != 1 } { "before the clean end: " ++ ~radRecBefore ++ " files, not 1" }
		{ ~radLiveFiles.().notEmpty } { "a live file is left after a clean end" }
		{ ~radRecOther.not } { "a file that is not a live recording was deleted" }
		{ true }
	},
	snapshot: false
);

// 7. at start: the live files of a SuperCollider that no longer runs go
// (said in one line); those of one that runs (pid 1 always does) stay. Only
// Record/live is looked at, and only names a live recording has: the
// performer's own live_2026_gig.wav in Record, and a file in Record/live
// named otherwise, stay (review of #201: they were deleted)
~radTest.("start-deletes-what-a-crash-left",
	code: {
		var stamp = "_01_01_2026_00_00_00_1.wav", dead, running, odd, gig, other;
		dead = ~radLiveFolder.() +/+ "live_999999999" ++ stamp;
		running = ~radLiveFolder.() +/+ "live_1" ++ stamp;
		odd = ~radLiveFolder.() +/+ "live_999999999_radtest.wav";
		gig = ~radRecFolder.() +/+ "live_2026_radtestgig.wav";
		other = ~radRecFolder.() +/+ "radtest_other.wav";
		File.mkdir(~radLiveFolder.());
		[dead, running, odd, gig, other].do{|path| File.use(path, "w", {|f| f.write("x") }) };
		RadRecordings.cleanAtStart;
		~radRecLeft = [dead, running, odd, gig, other].collect{|path| File.exists(path) };
		[dead, running, odd, gig, other].do{|path| File.delete(path) };
	},
	check: {
		case
		{ ~radRecLeft[0] } { "the file of a SuperCollider that no longer runs is left" }
		{ ~radRecLeft[1].not } { "the file of a SuperCollider that runs was deleted" }
		{ ~radRecLeft[2].not } { "a file in Record/live not named as a live recording was deleted" }
		{ ~radRecLeft[3].not } { "the performer's live_2026_radtestgig.wav in Record was deleted" }
		{ ~radRecLeft[4].not } { "a file that is not a live recording was deleted" }
		{ ~radNotes.any{|line| line.contains("1 recording left by a crash deleted") }.not } {
			"the start did not say what it deleted: " ++ ~radNotes.cs }
		{ true }
	},
	snapshot: false
);

// 7b. a file that is not a sound file is not read into a buffer: said once
~radTest.("read-of-a-broken-file-is-said",
	setup: ["start 2", "@ 1"],
	code: {
		var path = ~radLiveFolder.() +/+ "radtest_broken.wav";
		File.mkdir(~radLiveFolder.());
		File.use(path, "w", {|f| f.write("not a sound file") });
		~radRecRead = RadRecordings.read(Block.recbuffers[0], path);
		File.delete(path);
	},
	check: {
		case
		{ ~radRecRead != false } { "read answered " ++ ~radRecRead.cs }
		{ ~radSaid.select{|line| line.contains("radtest_broken.wav") }.size != 1 } {
			"not said once: " ++ ~radSaid.cs }
		{ true }
	},
	snapshot: false
);

// 8. a recorded loop is named in the session and plays after load. The
// pair: -save records a sine into @1, a block loops it and save keeps it
// (recordings/radaudit_reclp_at1.wav); -load starts a fresh SuperCollider
// (the live file is gone with the old one), loads, and @1 holds the sound,
// which block 1 plays. (Recording blocks come back without their
// recording: a session never starts one.)
~radTest.("reclp-save",
	setup: ["start 2", "blk 2 sine", "@ 1", ["sr @1 t 2", 3], ["blk 1 loop @1", 2],
		["save radaudit_reclp", 3]],
	check: {
		var text = File.exists(RadUnit.sessionPath(\radaudit_reclp)).if({
			File.readAllString(RadUnit.sessionPath(\radaudit_reclp)) }, { "" });
		~radRecSaved = true;
		case
		{ File.exists(RadUnit.recordingsPath +/+ "radaudit_reclp_at1.wav").not } { "save did not keep @1's recording" }
		{ text.contains("radaudit_reclp_at1").not } { "the session does not name the recording" }
		{ ~radFpSave.("reclp") }
	},
	teardown: {
		if(~radRecSaved != true, {
			~radSessionClean.("radaudit_reclp");
			File.delete(RadUnit.recordingsPath +/+ "radaudit_reclp_at1.wav");
		});
	},
	snapshot: false
);
~radTest.("reclp-load",
	setup: [["load radaudit_reclp", 15]],
	check: {
		var same = ~radFpCompare.("reclp"), peak;
		~radRecLoaded = true;
		case
		{ same != true } { same }
		{ (peak = ~radBufPeak.(~radAtBuf.(1))) < 0.01 } { "@1 is silent after the load (" ++ peak ++ ")" }
		{ ~radSound.(\block1) }
	},
	teardown: {
		if(~radRecLoaded == true, {
			~radSessionClean.("radaudit_reclp");
			File.delete(RadUnit.recordingsPath +/+ "radaudit_reclp_at1.wav");
		});
	},
	snapshot: false
);
