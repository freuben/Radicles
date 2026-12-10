// Runs ONE test in a fresh sclang process. Started by run.scd, not by hand:
//   sclang child.scd <case> <test> <check|update> <resultFile> [port]
// Boots its own muted server on the run's port (default 57150) so it never
// touches a server you have running in the IDE, or another run's server.
(
var args, caseName, testName, mode, resultFile, port, test, blocks, current, lastPost;
var quietWait, runCmd, finish, headless, docCheck, docProblem, serverWasUp, said;

args = thisProcess.argv;
#caseName, testName, mode, resultFile, port = args;
port = (port ? 57150).asInteger;
mode = (mode ? "check").asSymbol;
headless = GUI.current.isNil;

finish = {|status, message|
	var res = (name: testName, caseFile: caseName, status: status, message: message ? "");
	var f = File(resultFile, "w");
	f.write(res.asCompileString); f.close;
	("RADTEST:RESULT " ++ status ++ " " ++ (message ? "")).postln;
	fork { Server.default.quit; 1.wait; 0.exit };
};

Server.default = Server(\radtest, NetAddr("127.0.0.1", port));
s = Server.default;
s.options.numWireBufs = 512;
s.volume = -90; // muted from the first boot (applied by Volume when the server starts)

Radicles.new;
(Radicles.mainPath +/+ "Tests/RadTest.scd").load;
~radTestLoadCases.(caseName);
test = ~radTests.detect{|t| t[\name] == testName };
if(test.isNil, { finish.(\error, "test not found: " ++ caseName ++ "/" ++ testName) });

if(test.notNil and: { test[\gui] and: headless }, {
	finish.(\skipped, test[\note] ? "needs a GUI");
	test = nil;
});

if(test.notNil, {
	// Same command set as Radicles.start, without opening the call window.
	Radicles.cW = CallWindow.new(nil, Rect(0, 0, 10, 10), 1, 1);
	Radicles.cW.rootDir = (Radicles.filesPath +/+ "Settings/CallWindow/");
	Radicles.cW.loadStartUp;
	// No call window here: its text is a hidden TextView when Qt is available
	// (sload and sconcat select text in it), else a stand-in for the string,
	// which `save` stores in projects.
	Radicles.cW.instVarPut(\text, try { TextView() } { (string: "") });
	Radicles.selLibs(["Main"]);
	Radicles.loadAssemblageCmds; Radicles.loadMixCmds; Radicles.loadFxCmds;
	Radicles.loadBlkCmds; Radicles.loadBaseCmds;
	Radicles.synthDefsPn;

	lastPost = Main.elapsedTime;
	Radicles.postCapture = {|str, channel|
		lastPost = Main.elapsedTime;
		if(current.notNil, { current[channel] = current[channel].add(str) });
	};

	// What is said to the performer is not generated code: tests hear it
	// here. ~radSaid holds every warning and failure, for checks; in a
	// snapshot each is a "// !!" comment in the block of the command that
	// was running (folded as the lines of code are). ~radNotes holds the
	// notes that are not problems ("blk 2 waits for blk 1"); they are in
	// no snapshot (when they come depends on timing).
	said = currentEnvironment;
	said[\radSaid] = [];
	said[\radNotes] = [];
	Radicles.problemCapture = {|str, kind|
		var line = "// !!", limit = (Radicles.lineSize ? 68) - 2;
		lastPost = Main.elapsedTime;
		if(kind == \note, { said[\radNotes] = said[\radNotes].add(str) },
			{ said[\radSaid] = said[\radSaid].add(str) });
		if(current.notNil and: { kind != \note }, {
			str.split($ ).do{|word|
				if((line.size + 1 + word.size) > limit and: { line.size > 5 }, {
					current[\radpost] = current[\radpost].add(line); line = "//   " });
				line = line ++ " " ++ word };
			current[\radpost] = current[\radpost].add(line);
		});
	};

	// Wait until nothing has been posted for `quiet` seconds and the server
	// is not mid-boot; give up after `timeout`.
	quietWait = {|quiet = 1.0, timeout = 40|
		var t0 = Main.elapsedTime;
		lastPost = t0;
		while({
			//(nor is a command still at work or waiting its turn: 5a, part 3)
			((Main.elapsedTime - lastPost) < quiet or: { s.serverBooting }
				or: { RadTurn.current.notNil } or: { RadTurn.queue.notEmpty })
			and: { (Main.elapsedTime - t0) < timeout }
		}, { 0.1.wait });
		if(s.serverRunning, { s.sync });
	};

	// Document Model, step 1: after each command the session's document
	// (values refreshed) must equal one rebuilt from the running system.
	// Keeps the first difference: the command and the addresses.
	docCheck = {|cmd|
		var diff;
		if(test[\docCheck] != false and: { docProblem.isNil }, {
			diff = try { RadUnit.check } {|e| [(address: "check raised: " ++ e.errorString, change: \error)] };
			if(diff.notEmpty, {
				docProblem = "document out of step after '" ++ cmd ++ "': " ++
				diff.keep(4).collect{|d| d[\change] ++ " " ++ d[\address] }.join(", ");
			});
		});
	};

	runCmd = {|entry, quiet = 1.0|
		var cmd, wait;
		if(entry.isString, { cmd = entry }, { #cmd, wait = entry });
		// report errors (the driver fails the test) but keep going
		try { Radicles.cW.callFunc(cmd) } {|e| e.reportError };
		if(wait.notNil, { wait.wait; lastPost = Main.elapsedTime }, { quietWait.(quiet) });
		docCheck.(cmd);
	};

	// Run on AppClock, like the call window: building the mixer asks Qt for
	// the screen size, which Qt only allows from the GUI thread (macOS).
	fork({
		var result, snapPath, expected, actual, userLib;
		// Keep RadiclesLibs' UserLib exactly as it was: tests that add their own
		// block or effect remove it again, but Radicles rewrites the library
		// file in this SuperCollider version's formatting, so it would show as
		// changed in git. Save every UserLib file now, put back any that change.
		// a copy of UserLib kept by a test that stopped half way: put back
		~radUserLibPutBack.();
		userLib = Radicles.libPath !? {
			(Radicles.libPath +/+ "UserLib/Files/*/*.scd").pathMatch.collect{|path|
				path -> ~radTestReadFile.(path) }
		};
		try { test[\teardown].value } {};
		// same random choices every run ({[0, 5, 7].choose} in a command)
		thisThread.randSeed = 1234;
		"RADTEST:SETUP".postln;
		// setup waits longer: building the mixer pauses for the server, and a
		// command typed before it is ready fails (seen with start 2, Oct 2026)
		test[\setup].do{|entry| runCmd.(entry, 3.0) };
		if(s.serverRunning, { s.volume = -90 });
		serverWasUp = s.serverRunning;
		"RADTEST:BEGIN".postln;
		blocks = [];
		test[\cmds].do{|entry|
			current = (cmd: entry.isString.if({entry}, {entry[0]}), radpost: [], radpostcont: []);
			runCmd.(entry);
			blocks = blocks.add(current);
		};
		if(test[\code].notNil, {
			current = (cmd: "<code>", radpost: [], radpostcont: []);
			try { test[\code].value } {|e| e.reportError };
			quietWait.();
			docCheck.("<code>");
			blocks = blocks.add(current);
		});
		current = nil;
		"RADTEST:END".postln;
		// commands that run at the same time post in any order: sort
		if(test[\anyOrder] == true, {
			blocks.do{|b| [\radpost, \radpostcont].do{|ch| b[ch] = b[ch].copy.sort } };
		});

		result = try { test[\check].value ? true } {|e| "check raised: " ++ e.errorString };
		if(result == true and: { docProblem.notNil }, { result = docProblem });
		// a server that stops during the test: say so first. Everything that
		// waits for the server then waits for ever, and what the check or the
		// document report is only what follows from that (seen in the cloud,
		// Nov 2026). serverMayExit: true for a test that stops it on purpose.
		if(serverWasUp and: { s.serverRunning.not } and: { test[\serverMayExit] != true }, {
			result = "the server exited during the test" ++
			if(result == true, { "" }, { " (then: " ++ result ++ ")" });
		});
		"RADTEST:CHECKED".postln;
		try { test[\teardown].value } {};
		userLib.do{|saved|
			if(~radTestReadFile.(saved.key) != saved.value, {
				~radTestWriteFile.(saved.key, saved.value);
			});
		};
		actual = ~radTestFormat.(blocks);
		snapPath = ~radTestSnapshotPath.(test);
		expected = ~radTestReadFile.(snapPath);

		case
		{ test[\snapshot] == false } {
			if(result == true, { finish.(\pass) }, {
				~radTestWriteFile.(~radTestResultsDir.() +/+ caseName +/+ (testName ++ ".actual.txt"), actual);
				finish.(\fail, "check failed: " ++ result) });
		}
		{ mode == \update } {
			~radTestWriteFile.(snapPath, actual);
			if(result == true, { finish.(\updated) }, { finish.(\fail, "snapshot written, but check failed: " ++ result) });
		}
		{ result != true } {
			~radTestWriteFile.(~radTestResultsDir.() +/+ caseName +/+ (testName ++ ".actual.txt"), actual);
			finish.(\fail, "check failed: " ++ result);
		}
		{ expected.isNil } {
			~radTestWriteFile.(~radTestResultsDir.() +/+ caseName +/+ (testName ++ ".actual.txt"), actual);
			finish.(\fail, "no approved snapshot yet (run in update mode)");
		}
		{ expected != actual } {
			~radTestWriteFile.(~radTestResultsDir.() +/+ caseName +/+ (testName ++ ".actual.txt"), actual);
			finish.(\fail, "generated code differs from snapshot");
		}
		{ finish.(\pass) };
	}, AppClock);
});
)
