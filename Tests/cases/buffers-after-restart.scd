// Step 6 (sessions), piece 3: buffers after a server restart, user counts
// and free numbers (docs/design/step6-sessions.md, design 6, and finding C8
// of the November review).
//
// - After the sound server is killed and booted again, a sound file plays
//   again: the buffer lists are emptied at boot, so the file is read again
//   instead of "File already allocated" handing back a buffer that is gone.
// - A buffer is freed when its last user lets it go, never while a block
//   plays it or is starting with it: the three sequences of C8.
// - A new buffer takes a number that is free on the server, never one in use.
//
// Only this test's server is killed: the one on the test's own port
// (RADTEST_PORT), never 57110. Every wait has a fixed limit.

// the number of frames the server has for a buffer number (0 when it is
// free or the server does not answer within 2 s). Inside a Routine.
~radBufFrames = {|bufnum|
	var frames, resp, t0 = Main.elapsedTime;
	resp = OSCFunc({|msg| if(msg[1] == bufnum, { frames = msg[2] }) }, '/b_info', Server.default.addr);
	Server.default.sendMsg('/b_query', bufnum);
	while({ frames.isNil and: { (Main.elapsedTime - t0) < 2 } }, { 0.02.wait });
	resp.free;
	frames ? 0
};

// the Buffer a block plays, from its live entry (nil when it plays none)
~radBlockBuf = {|num|
	var entry = Block.record(num) !? {|rec| rec[\live] };
	//(looked up without BStore.buffByID, which fails on empty lists)
	entry !? {|e| e[2] } !? {|id| (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|i| BStore.bstores[i] } }
};

// true, or what is wrong with the buffer block `num` plays: it is in the
// lists, the server holds it (frames), and the block is heard
~radBlockBufOK = {|num, what|
	var buf = ~radBlockBuf.(num), frames, sound;
	case
	{ buf.isNil } { what ++ ": block" ++ num ++ " plays no buffer Radicles holds (live: "
		++ (Block.record(num) !? {|rec| rec[\live] }).cs ++ ")" }
	{ buf.bufnum.isNil } { what ++ ": block" ++ num ++ "'s buffer was freed" }
	{ (frames = ~radBufFrames.(buf.bufnum)) <= 0 } { what ++ ": the server has no buffer "
		++ buf.bufnum ++ " (block" ++ num ++ " plays a freed buffer)" }
	{ (sound = ~radSound.(("block" ++ num).asSymbol)) != true } { what ++ ": " ++ sound }
	{ true }
};

// the buffer numbers Radicles holds: true if no two are the same and each is
// held in the server's allocator (so nothing else is given it)
~radBufNumbersOK = {
	var nums = (BufferSystem.bufferArray ? []).collect(_.bufnum);
	var alloc = Server.default.bufferAllocator, notHeld;
	notHeld = nums.select{|n| n.notNil and: { alloc.blocks.any{|b| b.start <= n and: { n < (b.start + b.size) } }.not } };
	case
	{ nums.includes(nil) } { "a freed buffer is still in the lists: " ++ nums.cs }
	{ nums.asSet.size != nums.size } { "two buffers have the same number: " ++ nums.cs }
	{ notHeld.notEmpty } { "buffer numbers not held in the server's allocator (another buffer can take them): " ++ notHeld.cs }
	{ true }
};

// kill this test's server, wait until the language knows (at most 20 s),
// boot it again and wait until it runs (at most 40 s). nil, or what failed.
~radKillAndBoot = {
	var port = Server.default.addr.port, t0;
	("pkill -9 -f 'scsynt[h] -u " ++ port ++ "( |$)'").unixCmd(postOutput: false);
	t0 = Main.elapsedTime;
	while({ Server.default.serverRunning and: { (Main.elapsedTime - t0) < 20 } }, { 0.2.wait });
	if(Server.default.serverRunning, { "the server still counts as running 20 s after it was killed" }, {
		Server.default.boot;
		t0 = Main.elapsedTime;
		while({ Server.default.serverRunning.not and: { (Main.elapsedTime - t0) < 40 } }, { 0.2.wait });
		if(Server.default.serverRunning.not, { "the server did not boot again within 40 s" }, {
			Server.default.volume = -90;
			Server.default.sync;
			1.wait;
			nil
		})
	})
};

// 1. A sound file plays again after the server is killed and booted: the
// lists are emptied at boot (and it is said), so lp reads the file again.
~radTest.("restart-file-plays-again",
	setup: ["start 2", ["lp 1 drums1", 3]],
	code: {
		~radRestartProblem = ~radKillAndBoot.();
		~radListsAtBoot = (BufferSystem.bufferArray ? []).size;
		Radicles.cW.callFunc("lp 1 drums1");
		4.wait;
	},
	check: {
		var buf = ~radBlockBuf.(1), ok;
		case
		{ ~radRestartProblem.notNil } { ~radRestartProblem }
		{ ~radListsAtBoot != 0 } { "the buffer lists still held " ++ ~radListsAtBoot ++ " buffer(s) after the boot" }
		{ (ok = ~radBlockBufOK.(1, "after the restart")) != true } { ok }
		{ (ok = ~radBufNumbersOK.()) != true } { ok }
		{ BStore.users(buf) != 1 } { "drums1 has " ++ BStore.users(buf) ++ " users, not 1" }
		{ true }
	},
	serverMayExit: true,
	//(what is posted while the server restarts depends on timing)
	snapshot: false,
	timeout: 120);

// 2. The same file started twice quickly on one block (C8): the first start
// is cancelled by the second, which uses the same buffer. Cancelling must
// not free it. Tried with three gaps between the two.
~radTest.("same-file-twice-quickly",
	code: {
		~radSeqProblems = [];
		[0, 0.02, 0.1].do{|gap|
			var ok;
			Radicles.cW.callFunc("lp 1 drums1");
			if(gap > 0, { gap.wait });
			Radicles.cW.callFunc("lp 1 drums1");
			4.wait;
			ok = ~radBlockBufOK.(1, "lp 1 drums1 twice, " ++ gap ++ " s apart");
			if(ok != true, { ~radSeqProblems = ~radSeqProblems.add(ok) }, {
				if(BStore.users(~radBlockBuf.(1)) != 1, {
					~radSeqProblems = ~radSeqProblems.add("twice, " ++ gap ++ " s apart: "
						++ BStore.users(~radBlockBuf.(1)) ++ " users, not 1") });
			});
			Radicles.cW.callFunc("st 1");
			2.wait;
		};
	},
	setup: ["start 2"],
	check: {
		case
		{ ~radSeqProblems.notEmpty } { ~radSeqProblems.join("; ") }
		//stopped at the end: nothing is left held
		{ (BStore.bstoreIDs ? []).notEmpty } { "buffers left after the last stop: " ++ BStore.bstoreIDs.cs }
		{ true }
	},
	snapshot: false,
	timeout: 150);

// 3. Stop, then play the same file again before the stop has freed it (C8).
// The stop frees its buffer one fade, one server latency and 0.1 s later
// (0.3 s with st 1 0): the second start is given around that moment.
~radTest.("stop-then-replay-in-the-fade",
	setup: ["start 2", ["lp 1 drums1", 3]],
	code: {
		~radSeqProblems = [];
		[0, 0.2, 0.26, 0.29, 0.31, 0.34].do{|gap|
			var ok;
			Radicles.cW.callFunc("st 1 0");
			gap.wait;
			Radicles.cW.callFunc("lp 1 drums1");
			3.wait;
			ok = ~radBlockBufOK.(1, "st 1 0, then lp 1 drums1 " ++ gap ++ " s later");
			if(ok != true, {
				~radSeqProblems = ~radSeqProblems.add(ok);
				//(start it cleanly for the next gap)
				Radicles.cW.callFunc("st 1"); 2.wait;
				Radicles.cW.callFunc("lp 1 drums1"); 3.wait;
			});
		};
	},
	check: {
		var buf = ~radBlockBuf.(1);
		case
		{ ~radSeqProblems.notEmpty } { ~radSeqProblems.join("; ") }
		{ BStore.users(buf) != 1 } { "drums1 has " ++ BStore.users(buf) ++ " users at the end, not 1" }
		{ true }
	},
	snapshot: false,
	timeout: 150);

// 4. Two blocks sharing a file when one switches (C8): block 1 switches from
// drums1 to marilyn1 while block 2 starts drums1. Block 1's old buffer is
// let go after twice its fade time, one server latency and 0.1 s (1.3 s):
// block 2's start is given around that moment.
~radTest.("shared-file-one-switches",
	setup: ["start 2"],
	code: {
		~radSeqProblems = [];
		[0, 1.2, 1.27, 1.31, 1.35].do{|gap|
			var ok;
			Radicles.cW.callFunc("lp 1 drums1");
			3.wait;
			Radicles.cW.callFunc("lp 1 marilyn1");
			gap.wait;
			Radicles.cW.callFunc("lp 2 drums1");
			3.wait;
			ok = ~radBlockBufOK.(2, "lp 2 drums1 " ++ gap ++ " s after block 1 switched");
			if(ok != true, { ~radSeqProblems = ~radSeqProblems.add(ok) });
			ok = ~radBlockBufOK.(1, "block 1 after switching, " ++ gap);
			if(ok != true, { ~radSeqProblems = ~radSeqProblems.add(ok) });
			Radicles.cW.callFunc("st 1"); Radicles.cW.callFunc("st 2");
			3.wait;
		};
	},
	check: {
		case
		{ ~radSeqProblems.notEmpty } { ~radSeqProblems.join("; ") }
		{ (BStore.bstoreIDs ? []).notEmpty } { "buffers left after the last stops: " ++ BStore.bstoreIDs.cs }
		{ (BufferSystem.bufferArray ? []).notEmpty } { "buffers left in BufferSystem: " ++ BufferSystem.bufferArray.cs }
		{ true }
	},
	snapshot: false,
	timeout: 150);

// 5. A buffer of one's own (Buffer.alloc, numbered by the server's allocator)
// and Radicles' buffers never share a number, in either order.
~radTest.("numbers-free-own-buffer-first",
	setup: ["start 2"],
	code: {
		~radOwnBuf = Buffer.alloc(Server.default, 1024, 1);
		Server.default.sync;
		Radicles.cW.callFunc("lp 1 drums1");
		3.wait;
	},
	check: {
		var buf = ~radBlockBuf.(1), ok;
		case
		{ buf.isNil } { "block1 plays no buffer" }
		{ buf.bufnum == ~radOwnBuf.bufnum } { "drums1 took buffer number " ++ buf.bufnum ++ ", the number of a buffer already there" }
		{ (ok = ~radBufNumbersOK.()) != true } { ok }
		{ (ok = ~radBlockBufOK.(1, "lp 1 drums1")) != true } { ok }
		{ true }
	},
	snapshot: false,
	teardown: { ~radOwnBuf !? {|b| b.free }; ~radOwnBuf = nil });

~radTest.("numbers-free-own-buffer-after",
	setup: ["start 2"],
	code: {
		Radicles.cW.callFunc("lp 1 drums1");
		3.wait;
		~radOwnBuf = Buffer.alloc(Server.default, 1024, 1);
		Server.default.sync;
	},
	check: {
		var buf = ~radBlockBuf.(1), ok;
		case
		{ buf.isNil } { "block1 plays no buffer" }
		{ buf.bufnum == ~radOwnBuf.bufnum } { "a buffer of one's own was given number " ++ buf.bufnum ++ ", which drums1 has" }
		{ (ok = ~radBufNumbersOK.()) != true } { ok }
		{ true }
	},
	snapshot: false,
	teardown: { ~radOwnBuf !? {|b| b.free }; ~radOwnBuf = nil });

// 6. Numbers wrap at the top without taking one in use: with the count at
// the last number, the next buffers take it, then the free ones from 0
// (drums1 has 0, so not that one).
~radTest.("numbers-wrap-past-one-in-use",
	setup: ["start 2", ["lp 1 drums1", 3]],
	code: {
		BufferSystem.bufcount = Server.default.options.numBuffers - 1;
		Radicles.cW.callFunc("lp 2 marilyn1");
		3.wait;
		Radicles.cW.callFunc("@ 1");
		2.wait;
	},
	check: {
		var nums = (BufferSystem.bufferArray ? []).collect(_.bufnum), ok;
		case
		{ nums.size != 3 } { "expected three buffers, Radicles holds " ++ nums.cs }
		{ nums.any{|n| n.isNil or: { n >= Server.default.options.numBuffers } } } { "a buffer number past the last: " ++ nums.cs }
		{ (ok = ~radBufNumbersOK.()) != true } { ok }
		{ (ok = ~radBlockBufOK.(1, "drums1 after the wrap")) != true } { ok }
		{ true }
	},
	snapshot: false);

// 7. The record buffers (@) after a restart: emptied (and said), and @
// makes one again, which the server holds.
~radTest.("restart-record-buffers",
	setup: ["start 2", ["@ 1", 2]],
	code: {
		~radRestartProblem = ~radKillAndBoot.();
		~radRecAtBoot = (Block.recbuffers ? []).size;
		Radicles.cW.callFunc("@ 1");
		3.wait;
	},
	check: {
		var recs = Block.recbuffers ? [], buf;
		buf = recs.first !? {|id| (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|i| BStore.bstores[i] } };
		case
		{ ~radRestartProblem.notNil } { ~radRestartProblem }
		{ ~radRecAtBoot != 0 } { "the record buffers still named " ++ ~radRecAtBoot ++ " after the boot" }
		{ recs.size != 1 } { "@ 1 after the restart: " ++ recs.size ++ " record buffers, not 1" }
		{ buf.isNil } { "@1 names no buffer Radicles holds: " ++ recs.cs }
		{ ~radBufFrames.(buf.bufnum) <= 0 } { "the server has no buffer " ++ buf.bufnum ++ " for @1" }
		{ true }
	},
	serverMayExit: true,
	snapshot: false,
	timeout: 120);

// 8. A block removed while it plays: its buffer is not freed (as before;
// pinned here: removing a block stops it counting as a user, nothing more).
~radTest.("blk-rm-keeps-its-buffer",
	setup: ["start 2", ["lp 1 drums1", 3]],
	code: {
		~radRmBuf = ~radBlockBuf.(1);
		Radicles.cW.callFunc("blk rm 1");
		3.wait;
	},
	check: {
		case
		{ ~radRmBuf.isNil } { "block1 played no buffer before blk rm" }
		{ (BufferSystem.bufferArray ? []).includes(~radRmBuf).not } { "blk rm 1 freed the buffer block1 played" }
		{ ~radBufFrames.(~radRmBuf.bufnum) <= 0 } { "the server no longer has buffer " ++ ~radRmBuf.bufnum }
		{ true }
	},
	snapshot: false);

// 9. A sound file still loading when the server is killed and booted again:
// what it was loading is dropped (not put in the lists), and the file plays
// afterwards with nothing said about a store that "already exists".
~radTest.("restart-while-loading",
	setup: ["start 2"],
	code: {
		Radicles.cW.callFunc("lp 1 drums1");
		0.05.wait;
		~radRestartProblem = ~radKillAndBoot.();
		//(the load's wait for the dead server runs out: the time limit)
		20.wait;
		~radStale = (BStore.bstores ? []).reject{|buf| (BufferSystem.bufferArray ? []).includes(buf) };
		~radSaidBefore = ~radSaid.size;
		Radicles.cW.callFunc("lp 1 drums1");
		4.wait;
	},
	check: {
		var ok, said = ~radSaid.copyToEnd(~radSaidBefore ? 0);
		case
		{ ~radRestartProblem.notNil } { ~radRestartProblem }
		{ ~radStale.notEmpty } { "BStore names buffers that are not in BufferSystem after the boot: " ++ ~radStale.cs }
		{ said.any{|line| line.contains("already exists") } } { "said: " ++ said.cs }
		{ (ok = ~radBlockBufOK.(1, "lp 1 drums1 after the restart")) != true } { ok }
		{ true }
	},
	serverMayExit: true,
	snapshot: false,
	timeout: 150);

// 10. An effect with buffers (a convolution reverb) removed after a restart
// returns at once: its buffers were forgotten at boot, and a buffer that is
// not there is done at once (before, each one waited the whole time limit).
// The impulse response is a short one the test writes and removes.
~radIRTestPath = { Radicles.filesPath +/+ "SoundFiles/IR/radtest_ir.wav" };
~radTest.("restart-remove-convrev",
	setup: ["start 2"],
	code: {
		var file, t0, cond = Condition(false);
		File.mkdir(PathName(~radIRTestPath.()).pathOnly);
		file = SoundFile.new.headerFormat_("WAV").sampleFormat_("int16").numChannels_(1).sampleRate_(48000);
		file.openWrite(~radIRTestPath.());
		file.writeData(FloatArray.fill(2400, {|i| (1 - (i / 2400)).squared * 0.5.rand2 }));
		file.close;
		Radicles.aZ.filter(\track, 1, 1, \convrev1, data: [\convrev, \radtest_ir, 2048],
			action: { cond.test = true; cond.signal });
		Radicles.await(cond, "the test's reverb");
		2.wait;
		~radConvBufs = (Radicles.aZ.filterBuff ? []).size;
		~radRestartProblem = ~radKillAndBoot.();
		~radFilterBuffAtBoot = (Radicles.aZ.filterBuff ? []).size;
		t0 = Main.elapsedTime;
		~radRemoved = nil;
		Radicles.aZ.removeBufFromFilter(\filterTrack_1_1, { ~radRemoved = Main.elapsedTime - t0 }, 0);
		while({ ~radRemoved.isNil and: { (Main.elapsedTime - t0) < 25 } }, { 0.1.wait });
		~radBStoreRemoved = nil;
		t0 = Main.elapsedTime;
		BStore.remove(\alloc, \radtestNotThere, [1], { ~radBStoreRemoved = Main.elapsedTime - t0 });
		while({ ~radBStoreRemoved.isNil and: { (Main.elapsedTime - t0) < 25 } }, { 0.1.wait });
	},
	check: {
		case
		{ ~radConvBufs != 1 } { "the reverb was not made with its buffers (filterBuff: " ++ ~radConvBufs ++ ")" }
		{ ~radRestartProblem.notNil } { ~radRestartProblem }
		{ ~radFilterBuffAtBoot != 0 } { "the effects' buffer list still named " ++ ~radFilterBuffAtBoot ++ " after the boot" }
		{ ~radRemoved.isNil or: { ~radRemoved > 3 } } { "removing the reverb's buffers took " ++ (~radRemoved ? "more than 25") ++ " s" }
		{ ~radBStoreRemoved.isNil or: { ~radBStoreRemoved > 1 } } { "BStore.remove of a buffer not there took " ++ (~radBStoreRemoved ? "more than 25") ++ " s" }
		{ true }
	},
	teardown: { if(File.exists(~radIRTestPath.()), { File.delete(~radIRTestPath.()) }) },
	serverMayExit: true,
	snapshot: false,
	timeout: 150);
