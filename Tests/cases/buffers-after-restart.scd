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

// 7. The record buffers (@) after a restart: made again by their size,
// and the server holds them (step 6 piece 7a; until 7a they were emptied
// and @ made them again)
~radTest.("restart-record-buffers",
	setup: ["start 2", ["@ 1", 2]],
	code: {
		~radRestartProblem = ~radKillAndBoot.();
		2.wait;
	},
	check: {
		var recs = Block.recbuffers ? [], buf;
		buf = recs.first !? {|id| (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|i| BStore.bstores[i] } };
		case
		{ ~radRestartProblem.notNil } { ~radRestartProblem }
		{ recs.size != 1 } { "after the restart: " ++ recs.size ++ " record buffers, not 1" }
		{ buf.isNil } { "@1 names no buffer Radicles holds: " ++ recs.cs }
		{ ~radBufFrames.(buf.bufnum) <= 0 } { "the server has no buffer " ++ buf.bufnum ++ " for @1" }
		{ true }
	},
	serverMayExit: true,
	snapshot: false,
	timeout: 120);

// 7b. An @ buffer that had a recording comes back with its sound after a
// restart (step 6 piece 7a): its file, written when the recording ended,
// is read back; a loop typed again plays it
~radTest.("restart-recording-comes-back",
	setup: ["start 2", "blk 2 sine", "@ 1", ["sr @1 t 2", 3]],
	code: {
		var vals, t0;
		~radRestartProblem = ~radKillAndBoot.();
		4.wait;
		~radRecBuf = (Block.recbuffers ? []).first !? {|id| (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|i| BStore.bstores[i] } };
		~radRecPeak = 0;
		if(~radRecBuf.notNil and: { ~radRecBuf.numFrames.notNil }, {
			t0 = Main.elapsedTime;
			~radRecBuf.getn((~radRecBuf.numFrames / 2).asInteger, 400, {|v| vals = v });
			while({ vals.isNil and: { (Main.elapsedTime - t0) < 2 } }, { 0.02.wait });
			~radRecPeak = (vals ? [0]).abs.maxItem;
		});
	},
	check: {
		case
		{ ~radRestartProblem.notNil } { ~radRestartProblem }
		{ ~radRecBuf.isNil } { "no @1 after the restart" }
		{ ~radRecPeak < 0.01 } { "@1 is silent after the restart (" ++ ~radRecPeak ++ ")" }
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

// starts a load (load: a function given the load's callback) and "starts
// the server again" while the load waits for the server: the language's
// side of a restart (BufferSystem.doOnServerBoot), given once the load's
// first buffer is in the lists. It is scheduled at the same time as the
// load's routine, after it, so it runs while that routine waits for its
// first answer from the server (if the lists are still empty, it looks
// again every 1 ms). Inside a Routine. Returns [what the callback got
// (\none if it was not called within 10 s), the buffers in the lists
// afterwards]. ~radMade keeps every buffer made, for the teardown.
~radBootDuringLoad = {|load|
	var got = \none, t0;
	load.({|result| got = result });
	TempoClock.default.sched(0, {
		if((BufferSystem.bufferArray ? []).isEmpty, { 0.001 }, {
			~radMade = (~radMade ? []) ++ BufferSystem.bufferArray;
			BufferSystem.doOnServerBoot(Server.default);
			nil
		})
	});
	t0 = Main.elapsedTime;
	while({ (got === \none) and: { (Main.elapsedTime - t0) < 10 } }, { 0.05.wait });
	[got, (BufferSystem.bufferArray ? []).copy]
};
~radFreeMade = {
	((~radMade ? []) ++ (BufferSystem.bufferArray ? [])).do{|buf| if(buf.bufnum.notNil, { buf.free }) };
	~radMade = nil;
};

// 9. A sound file still loading when the server starts again: what it was
// loading is dropped (the callback gets nil, it is not put in the lists),
// and the file plays afterwards with nothing said about a store that
// "already exists". The restart is given while the load waits for the
// server (not a real kill, which could miss the load).
~radTest.("restart-while-loading",
	setup: ["start 2"],
	code: {
		~radLoad = ~radBootDuringLoad.({|cb| BStore.add(\play, \drums1, cb) });
		~radStale = (BStore.bstores ? []).reject{|buf| (BufferSystem.bufferArray ? []).includes(buf) };
		~radSaidBefore = ~radSaid.size;
		Radicles.cW.callFunc("lp 1 drums1");
		4.wait;
	},
	check: {
		var ok, said = ~radSaid.copyToEnd(~radSaidBefore ? 0);
		case
		{ ~radLoad[0] === \none } { "the load across the restart never called back" }
		{ ~radLoad[0].notNil } { "the load across the restart gave back " ++ ~radLoad[0].cs ++ ", not nil" }
		{ ~radLoad[1].notEmpty } { "the lists hold " ++ ~radLoad[1].cs ++ " after the restart" }
		{ ~radStale.notEmpty } { "BStore names buffers that are not in BufferSystem after the restart: " ++ ~radStale.cs }
		{ said.any{|line| line.contains("already exists") } } { "said: " ++ said.cs }
		{ (ok = ~radBlockBufOK.(1, "lp 1 drums1 after the restart")) != true } { ok }
		{ true }
	},
	teardown: { ~radFreeMade.() },
	snapshot: false,
	timeout: 60);

// 10. An effect with buffers (a convolution reverb) removed after a restart
// returns at once: its buffers were forgotten at boot, and a buffer that is
// not there is done at once (before, each one waited the whole time limit).
// The impulse response is a short one the test writes and removes.
~radIRTestPath = { Radicles.filesPath +/+ "SoundFiles/IR/radtest_ir.wav" };
~radTest.("restart-remove-convrev",
	setup: ["start 2"],
	code: {
		var file, t0, cond = Condition(false);
		//(the folders it makes are noted, and removed afterwards if empty)
		~radIRMade = [Radicles.filesPath, Radicles.filesPath +/+ "SoundFiles",
			Radicles.filesPath +/+ "SoundFiles/IR"].reject{|dir| File.exists(dir) };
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
	teardown: {
		if(File.exists(~radIRTestPath.()), { File.delete(~radIRTestPath.()) });
		//(only the folders this test made; rmdir leaves one that is not empty)
		(~radIRMade ? []).reverse.do{|dir| ("rmdir " ++ dir.shellQuote ++ " 2>/dev/null").systemCmd };
		~radIRMade = nil;
	},
	serverMayExit: true,
	snapshot: false,
	timeout: 150);

// 11. A load of several buffers (readAll, allocAll, cueAll) when the server
// starts again while it loads: it stops there. Before, the rest was loaded
// on the new server and put in the emptied lists, then dropped with the
// result: buffers no one knew of, and allocAll's numbers (held only in the
// old server's allocator) could be given again.
~radTmpWavs = {
	var dir = Platform.defaultTempDir +/+ "radtest_restart_loads";
	File.mkdir(dir);
	4.collect{|i|
		var path = dir +/+ ("radtest_load" ++ i ++ ".wav"), file;
		file = SoundFile.new.headerFormat_("WAV").sampleFormat_("int16").numChannels_(1).sampleRate_(48000);
		file.openWrite(path);
		file.writeData(FloatArray.fill(4800, { 0.1.rand2 }));
		file.close;
		path
	}
};
~radTest.("restart-stops-a-load-of-several",
	setup: ["start 2"],
	code: {
		var paths = ~radTmpWavs.();
		~radLoads = [
			["readAll", ~radBootDuringLoad.({|cb| BufferSystem.readAll(paths, cb) })],
			["allocAll", ~radBootDuringLoad.({|cb| BufferSystem.allocAll({ [1024, 1] } ! 4, cb) })],
			["cueAll", ~radBootDuringLoad.({|cb| BufferSystem.cueAll(paths.collect{|p| [p, [0, 1]] }, cb) })]
		];
	},
	check: {
		var problems = ~radLoads.collect{|load|
			var name = load[0], got = load[1][0], left = load[1][1];
			case
			{ got === \none } { name ++ " never called back" }
			{ got.notNil } { name ++ " gave back " ++ got.cs ++ ", not nil" }
			{ left.notEmpty } { name ++ " went on after the restart: the lists hold buffers "
				++ left.collect(_.bufnum).cs }
			{ nil }
		}.reject(_.isNil);
		if(problems.isEmpty, { true }, { problems.join("; ") })
	},
	teardown: {
		var dir = Platform.defaultTempDir +/+ "radtest_restart_loads";
		~radFreeMade.();
		4.do{|i| var path = dir +/+ ("radtest_load" ++ i ++ ".wav"); if(File.exists(path), { File.delete(path) }) };
		("rmdir " ++ dir.shellQuote ++ " 2>/dev/null").systemCmd;
	},
	snapshot: false,
	timeout: 60);

// 12. Numbers in a row (a wavetable set) are found wherever they are free:
// every start is tried, also those just below the count (before, n - 1 of
// them were never tried, and "no free buffer number" was said with a run
// free). All numbers are held but 100 and 101, and the count is at 101.
~radTest.("run-found-below-the-count",
	setup: ["start 2"],
	code: {
		var alloc = Server.default.bufferAllocator;
		~radHeldNums = [];
		(alloc.pos .. (alloc.addrOffset + alloc.size - 1)).do{|num|
			if([100, 101].includes(num).not and: { alloc.reserve(num, 1, false).notNil }, {
				~radHeldNums = ~radHeldNums.add(num) });
		};
		BufferSystem.bufcount = 101;
		~radRun = BufferSystem.reserveRun(2);
		BufferSystem.releaseRun(~radRun, 2);
		~radOne = BufferSystem.bufferCount;
		~radOne !? {|num| alloc.free(num) };
	},
	check: {
		case
		{ ~radRun != 100 } { "two in a row with only 100 and 101 free (count at 101): got " ++ ~radRun.cs }
		{ ~radOne != 100 } { "one number after the run went back: got " ++ ~radOne.cs ++ ", not 100" }
		{ true }
	},
	teardown: {
		(~radHeldNums ? []).do{|num| Server.default.bufferAllocator.free(num) };
		~radHeldNums = nil;
	},
	snapshot: false);

// 13. Removing the buffers of an effect that has none in the effects' list
// calls back (reverb A made, the server started again, reverb B made, A
// removed: A is not in the list, B is). Before, it never did. The list is
// set by hand: B's entry, with no buffers.
~radTest.("remove-buffers-of-an-effect-not-in-the-list",
	setup: ["start 2"],
	code: {
		var t0 = Main.elapsedTime;
		Radicles.aZ.instVarPut(\filterBuff, [[\filterTrack_1_2, []]]);
		~radRemoved = nil;
		Radicles.aZ.removeBufFromFilter(\filterTrack_1_1, { ~radRemoved = Main.elapsedTime - t0 }, 0);
		while({ ~radRemoved.isNil and: { (Main.elapsedTime - t0) < 5 } }, { 0.05.wait });
		~radListAfter = Radicles.aZ.filterBuff.copy;
		Radicles.aZ.instVarPut(\filterBuff, nil);
	},
	check: {
		case
		{ ~radRemoved.isNil } { "removing the buffers of an effect not in the list never called back" }
		{ ~radListAfter != [[\filterTrack_1_2, []]] } { "the other effect's entry was changed: " ++ ~radListAfter.cs }
		{ true }
	},
	snapshot: false);

// 14. At boot the mixer's lists of buffers are emptied too: the effects'
// (filterBuff) and the recorder's (recBStoreArr). Set by hand, then the
// language's side of a restart.
~radTest.("boot-empties-the-mixers-buffer-lists",
	setup: ["start 2"],
	code: {
		Radicles.aZ.instVarPut(\filterBuff, [[\filterTrack_1_1, [[\alloc, \radtestGone, [1024, 1]]]]]);
		Radicles.aZ.instVarPut(\recBStoreArr, [[\alloc, \radtestGone, [1024, 1]]]);
		BufferSystem.doOnServerBoot(Server.default);
		~radAfterBoot = [Radicles.aZ.filterBuff, Radicles.aZ.instVarAt(\recBStoreArr)];
	},
	check: {
		case
		{ ~radAfterBoot[0].notNil } { "the effects' buffer list after the boot: " ++ ~radAfterBoot[0].cs }
		{ ~radAfterBoot[1].notNil } { "the recorder's buffer list after the boot: " ++ ~radAfterBoot[1].cs }
		{ true }
	},
	snapshot: false);
