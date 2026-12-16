Radicles {classvar <>ctlLag = 0.05, <>mixLag = 0.05, <>fxLag = 0.5, <>blkLag = 0.5, <>mainPath, <>libPath, <>nodeTime=0.08, <>server, <>postWin=nil,
	<>postWhere=\ide, <>fadeTime=0.5, <>schedFunc, <>schedFuncAction, <>schedDiv=1,
	<bpm, <postDoc, <>lineSize=68, <>oscCode, <>myImprov, <>reducePostControl=false,
	<>ignorePost=false, <>ignorePostcont=false, <>postCapture, <>colorCritical, <>colorMeter, <>colorWarning,
	<>colorTrack, <>colorBus, <>colorMaster, <>colorTextField, <>cW, <aZ, <excludeLibs,
	<>filesPath, <>soundFilePath, <>postWindow, <>postWindowCont, <>oscCodeCont=true, <>beatsFuncArr, traceFunc, <>liveBlockArr, <>modelNum=0, <>codeTime=0, <>codeDev=0, heldFades,
	<>waitLimit = 10, <>problemCapture, lastProgress,
	<serverAway = false, serverBack = false, syncWaits, syncResp, gitAnswer;
	/*	<>numOutputs = 16, <>numInputs = 16, <>numBuffers = 512, <>numBuses = 1024,
	<>numControlBuses=16384, <>memorySize=409600, <>sampleRate=41000, */

	*new {
		this.setColors;
		^super.new.initRadicles;
	}

	initRadicles {var dash, folders;
		dash = "/";
		Platform.case(
			\windows,   {dash = "\\"; }
		);
		// the folder this class was compiled from (Classes/Radicles/Radicles.sc
		// is two levels down), not Quark("Radicles"), which always answers
		// downloaded-quarks/Radicles: a checkout elsewhere uses its own files
		mainPath = Radicles.filenameSymbol.asString.dirname.dirname.dirname;
		// worked out once: every subclass comes through here, and the answer
		// must not change while Radicles runs if a folder appears beside it
		if(libPath.isNil or: { filesPath.isNil }, {
			folders = Radicles.foldersFor(mainPath);
			libPath = folders[\libPath];
			filesPath = folders[\filesPath];
		});
		soundFilePath = (filesPath ++ dash ++ "SoundFiles");
		server = Server.default;
	}

	// the libraries and the performer's files for the Radicles in folder
	// (design note "One Mac, two versions"): the RadiclesLibs and
	// RadiclesFiles folders beside it, when they are there; otherwise the
	// RadiclesLibs Quark and Extensions/RadiclesFiles. Answers
	// (libPath: ..., filesPath: ...).
	*foldersFor {arg folder;
		var beside = {|name|
			var path = folder.asString.withoutTrailingSlash.dirname +/+ name;
			// a folder, or a link to one
			(File.exists(path) and: { File.type(File.realpath(path)) == \directory }).if({ path })
		};
		^(
			libPath: beside.("RadiclesLibs") ?? { Quark("RadiclesLibs").localPath },
			filesPath: beside.("RadiclesFiles") ?? { Platform.userExtensionDir +/+ "RadiclesFiles" }
		)
	}

	*start {
		//the live recordings a SuperCollider that no longer runs left (step 6 piece 7a)
		try { RadRecordings.cleanAtStart };
		this.callWindow;
		this.synthDefsPn;
		this.raveFunc;
		MIDIIn.connectAll;
		this.postVersion;
	}

	// ---- the startup line (design note "One Mac, two versions") ----
	// Which version runs, from which folder:
	//   Radicles v0.6.0 (stable) · <folder>                       at a release tag
	//   Radicles dev (v0.6.0 + 12 changes, a1b2c3d) · <folder>    otherwise
	// with " · edited" when tracked code in the folder is changed and not
	// committed. Git is asked once (when the call window opens, or at the
	// first call) and the answer kept: a commit made while Radicles runs
	// shows at the next start.

	// the first line, for the folder Radicles was compiled from
	*version {
		^this.versionLine(this.versionInfo, this.compiledFolder)
	}

	*compiledFolder {
		^mainPath ?? { Radicles.filenameSymbol.asString.dirname.dirname.dirname }
	}

	// git's answers for the compiled folder (see askGit); asked again only
	// with refresh. Asked in a routine of its own, as radrun does, so a
	// failure answers (failed: true) and never stops the caller (start).
	*versionInfo {arg refresh = false;
		var answer;
		if(refresh or: { gitAnswer.isNil }, {
			Routine { answer = try { this.askGit(this.compiledFolder) } { nil }; nil }.next;
			gitAnswer = answer ?? { (failed: true) };
		});
		^gitAnswer
	}

	// posts the startup lines in the post window. It fails quietly, in a
	// routine of its own: whatever goes wrong posts at most "Radicles
	// (version unknown) · <folder>", and start carries on.
	*postVersion {
		var folder = this.compiledFolder, posted = false;
		Routine {
			try {
				var info = this.versionInfo, files = filesPath, libs = libPath, folders, warning;
				this.versionLine(info, folder).postln;
				posted = true;
				warning = this.versionWarning(info, folder);
				warning !? { warning.postln };
				// worked out again only when Radicles.new has not set them
				if(files.isNil or: { libs.isNil }, {
					folders = this.foldersFor(folder);
					files = files ? folders[\filesPath];
					libs = libs ? folders[\libPath];
				});
				this.foldersLine(files, libs).postln;
			} { nil };
			nil
		}.next;
		if(posted.not, { ("Radicles (version unknown) · " ++ folder.asString).postln });
	}

	// asks git, in one shell call, about the repository in folder (only
	// when folder holds it, not a folder above it). Answers (failed: true),
	// or (failed: false, commit:, branch: (nil when detached), exact: (the
	// release tag on this commit, or nil), tag: (the release tag counted
	// from, or nil when there is none), count: (commits since it), edited:).
	// Release tags are v<number>... The tag counted from is the one on the
	// commit, or else the newest release tag that does not already hold the
	// commit. That is never older than the newest tag behind the commit (a
	// tag behind it does not hold it), and it is found also when no tag is
	// behind it (dev never merges master, where the tags are) or when an
	// old one is (a merge of master into dev, then a later release).
	*askGit {arg folder;
		var out, got = (), cmd, some = {|str| (str ? "").size > 0 };
		folder = folder.asString.withoutTrailingSlash;
		if(File.exists(folder +/+ ".git").not, { ^(failed: true) });
		cmd = "cd " ++ folder.shellQuote ++ " 2>/dev/null && { "
		++ "echo \"commit=$(git rev-parse --short HEAD 2>/dev/null)\"; "
		++ "echo \"branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)\"; "
		++ "t=$(git tag -l 'v[0-9]*' --points-at HEAD --sort=-v:refname 2>/dev/null | head -n 1); "
		++ "echo \"exact=$t\"; "
		++ "[ -z \"$t\" ] && t=$(git tag -l 'v[0-9]*' --no-contains HEAD --sort=-v:refname 2>/dev/null | head -n 1); "
		++ "echo \"tag=$t\"; "
		++ "[ -n \"$t\" ] && echo \"count=$(git rev-list --count \"$t\"..HEAD 2>/dev/null)\"; "
		++ "echo \"edited=$(git --no-optional-locks status --porcelain --untracked-files=no 2>/dev/null | head -n 1)\"; }";
		out = cmd.unixCmdGetStdOut;
		(out ? "").split($\n).do{|line|
			var i = line.indexOf($=);
			if(i.notNil, { got[line.keep(i).asSymbol] = line.drop(i + 1) });
		};
		if(some.(got[\commit]).not, { ^(failed: true) });
		^(
			failed: false,
			commit: got[\commit],
			branch: if(some.(got[\branch]) and: { got[\branch] != "HEAD" }, { got[\branch] }),
			exact: if(some.(got[\exact]), { got[\exact] }),
			tag: if(some.(got[\tag]), { got[\tag] }),
			count: got[\count] !? {|c| c.asInteger },
			edited: some.(got[\edited])
		)
	}

	// the first line, from git's answers (askGit) for folder; home is
	// shortened to ~ (the user's home when not given)
	*versionLine {arg info, folder, home;
		var line, where = this.shortFolder(folder, home), changes;
		info = info ? (failed: true);
		if(info[\failed] != false, { ^"Radicles (version unknown) · " ++ where });
		line = if(info[\exact].notNil, {
			"Radicles " ++ info[\exact] ++ " (stable)"
		}, {
			changes = info[\tag] !? {|tag|
				tag ++ " + " ++ info[\count] ++ (info[\count] == 1).if(" change", " changes") ++ ", "
			};
			"Radicles " ++ (info[\branch] ? "dev") ++ " (" ++ (changes ? "") ++ info[\commit] ++ ")"
		});
		line = line ++ " · " ++ where;
		if(info[\edited] == true, { line = line ++ " · edited" });
		^line
	}

	// the warning line for a folder under RadiclesStable: not exactly at a
	// release tag, or at one with edits to tracked code (one warning: the
	// tag's when both); nil otherwise
	*versionWarning {arg info, folder;
		var stable = folder.asString.split($/).includesEqual("RadiclesStable");
		if(stable.not or: { info.isNil } or: { info[\failed] != false }, { ^nil });
		^case
		{ info[\exact].isNil } { "// !! the stable folder is not at a release tag" }
		{ info[\edited] == true } { "// !! the stable folder has edits" }
		{ nil }
	}

	// the call window's title: "Radicles v0.6.0" at a release tag, "Radicles
	// dev" otherwise, "Radicles" when git could not be asked
	*versionTitle {arg info;
		info = info ? (failed: true);
		^case
		{ info[\failed] != false } { "Radicles" }
		{ info[\exact].notNil } { "Radicles " ++ info[\exact] }
		{ "Radicles dev" }
	}

	// the second line: "files: …/X/RadiclesFiles · libraries: …/Y/RadiclesLibs"
	*foldersLine {arg files, libs;
		^"files: " ++ this.shortTail(files) ++ " · libraries: " ++ this.shortTail(libs)
	}

	// a folder with the home folder shortened to ~
	*shortFolder {arg path, home;
		path = path.asString.withoutTrailingSlash;
		home = (home ?? { Platform.userHomeDir }).asString.withoutTrailingSlash;
		^if(home.size > 0 and: { path == home or: { path.beginsWith(home ++ "/") } }, {
			"~" ++ path.drop(home.size)
		}, { path })
	}

	// a folder as its last two names: "…/RadiclesStable/RadiclesFiles"
	*shortTail {arg path;
		var names;
		path = path.asString.withoutTrailingSlash;
		names = path.split($/).reject{|n| n.isEmpty };
		^if(names.size > 2, { "…/" ++ names.keep(-2).join("/") }, { path })
	}

	// ---- fade (design note "Time in Radicles", 19 Nov 2026) ----
	// fade N: the fade time of everything running and everything made later
	// (JITLib's own ProxySpace.fadeTime). It overwrites the fade times single
	// things were given.
	*setFade {arg secs;
		secs = secs.max(0);
		fadeTime = secs;
		Block.forgetStopFade;
		this.forgetHeldFades;
		("Ndef.dictFor(s).fadeTime = " ++ secs ++ ";").radcode;
	}

	// mixlag N: the time typed values move over, for every mixer control
	// running and made later (volume, trim, pan, sends). It overwrites the
	// times single controls were given (vollag, trimlag, panlag, sndlag), as
	// fade N does for fade times.
	*setMixLag {arg secs;
		secs = secs.max(0);
		("Radicles.mixLag = " ++ secs ++ ";").radcode;
		aZ !? { aZ.setMixLag(secs) };
	}

	// lag N: one time for the whole session. Every mixer control (as
	// mixlag), and every effect and block parameter that is on (as fxlag and
	// blklag); it becomes the three times, for what is made or switched on
	// later.
	*setAllLag {arg secs;
		secs = secs.max(0);
		this.setMixLag(secs);
		if(aZ.notNil, { aZ.setFxLag(secs) }, { ("Radicles.fxLag = " ++ secs ++ ";").radcode });
		Block.setLag(secs);
	}

	// the Ndefs of one thing, for its own fade time: kind is \t, \b, \m,
	// \blk or \fx (then type is \t, \b or \m). nil, with a warning, when it
	// is not there.
	*fadeKeys {arg kind, num, type, slot;
		var name, strip, keys, tag;
		case
		{ kind == \blk } {
			keys = Block.ndefOf(num) !? {|ndef| [ndef.key] };
			if(keys.isNil, { "Block not found".radwarn });
		}
		{ aZ.isNil } { "could not find assemblage".radwarn }
		{ kind == \fx } {
			tag = case
			{ type == \t } { aZ.findFilterTag(\track, num, slot) }
			{ type == \b } { aZ.findFilterTag(\bus, num, slot) }
			{ type == \m } { aZ.findFilterTag(\master, 1, slot) };
			if(tag.isNil, { "No effect in this slot".radwarn }, { keys = [tag] });
		}
		{ [\t, \b, \m].includes(kind) } {
			name = case { kind == \t } { "Track" ++ num } { kind == \b } { "Bus" ++ num } { "Master" };
			strip = case { kind == \t } { "track" ++ num } { kind == \b } { "bus" ++ num } { "master" };
			if((aZ.mixTrackNames ? []).includes(strip.asSymbol), {
				keys = [("in" ++ name).asSymbol, strip.asSymbol, ("space" ++ name).asSymbol];
				//a bus also has the Ndef its sends arrive at
				if(kind == \b and: { (aZ.busArr ? []).any{|item| item[0] == ("busIn" ++ num).asSymbol } }, {
					keys = keys.add(("busIn" ++ num).asSymbol) });
			}, {
				(name ++ " not found").radwarn;
			});
		}
		{ "Command not Found".radwarn };
		^keys
	}

	// one thing's own fade time: set (it stays until the next fade N), or
	// posted when secs is nil
	*fadeOf {arg secs, kind, num, type, slot;
		var keys = this.fadeKeys(kind, num, type, slot);
		if(keys.isNil, { ^nil });
		if(secs.isNil, {
			Ndef(keys[if(keys.size > 1, { 1 }, { 0 })]).fadeTime.radpostwarn;
		}, {
			if(kind == \blk, { Block.forgetStopFade(keys[0]) });
			this.forgetHeldFades(keys);
			keys.do{|key| ("Ndef(" ++ key.cs ++ ").fadeTime = " ++ secs.max(0) ++ ";").radcode };
		});
	}

	// ---- a fade time held for one command ----
	// A load with a typed time (fxload t 1 1 warm 8) sets the fade time of
	// what it loads onto for as long as it runs, and puts the own one back.
	// The own time is kept here meanwhile, so that:
	// - a second load typed while the first runs still finds the thing's own
	//   fade time, not the first load's typed one (ownFade);
	// - fade N and fade t 1 4 typed while a load runs stay: they forget what
	//   was held, and the load then has nothing to put back.

	// the thing's own fade time, also while a load holds another
	*ownFade {arg key;
		^(heldFades !? {|held| held[key] }) ?? { Ndef(key).fadeTime } ? 0
	}

	// set key's fade time to time for a while (posted only when it differs)
	*holdFade {arg key, time;
		var now = Ndef(key).fadeTime;
		if(now != time, {
			heldFades = heldFades ?? { IdentityDictionary.new };
			if(heldFades[key].isNil, { heldFades[key] = now });
			("Ndef(" ++ key.cs ++ ").fadeTime = " ++ time.cs ++ ";").radcode;
		});
	}

	// put key's own fade time back, if one is held
	*releaseFade {arg key;
		var own = heldFades !? {|held| held.removeAt(key) };
		if(own.notNil and: { Ndef(key).fadeTime != own }, {
			("Ndef(" ++ key.cs ++ ").fadeTime = " ++ own.cs ++ ";").radcode;
		});
	}

	// the fade times were given on purpose: nothing is put back (all keys
	// when none are given)
	*forgetHeldFades {arg keys;
		if(keys.isNil, { heldFades = nil }, {
			keys.do{|key| heldFades !? {|held| held.removeAt(key) } } });
	}

	// ---- nothing waits for ever, and what goes wrong is said (5a) ----
	// docs/design/step5a-one-at-a-time.md
	//
	// A command that builds or removes something waits for the server and
	// for other methods to call back. Each of those waits has a time limit
	// (waitLimit, 10 seconds; a slower computer can be given more:
	// Radicles.waitLimit = 20). When it runs out the performer is told what
	// did not finish, and the command carries on from there: it does not
	// stop half way, holding everything that waits for it.

	// a warning or a failure, told to the performer: one WARNING line in
	// SuperCollider's post window. It is not part of the generated code
	// (the code is what is projected; decided 9 Dec 2026) and nothing is
	// kept. problemCapture: optional listener (tests) that is given each one
	// (the words, then \problem or \note).
	*problem {arg string;
		string = string.asString.replace(10.asAscii, " ");
		problemCapture !? { problemCapture.value(string, \problem) };
		this.progress; //(as a line of code does: other waits count from here)
		string.warn;
	}

	// an error in a few words: its first line, without "ERROR: " (the hint
	// SuperCollider adds on a second line is left to its own messages)
	*errorWords {arg error;
		^error.errorString.split(10.asAscii).first.replace("ERROR: ", "")
	}

	// something was done (code was posted, a wait was answered): waits
	// measure their time limit from here
	*progress { lastProgress = Main.elapsedTime }

	// how long nothing has been done, counted from start at the earliest
	*idleSince {arg start;
		^Main.elapsedTime - ((lastProgress ? start).max(start))
	}

	// a word to the performer that is not a problem (a command waits its
	// turn, what was dropped): a plain line in SuperCollider's post window,
	// not part of the generated code either. Tests hear it through
	// problemCapture, as a \note.
	*say {arg string;
		string = string.asString.replace(10.asAscii, " ");
		problemCapture !? { problemCapture.value(string, \note) };
		this.progress;
		string.postln;
	}

	// the time a wait is given: the limit, and the longest fade time in use
	// on top (what is waited for may fade something out first)
	*waitAllowance {
		var fades = [fadeTime ? 0] ++ (heldFades !? {|held| held.values.asArray } ? []);
		try { Ndef.dictFor(Server.default).envir.do{|proxy|
			if(proxy.fadeTime.isNumber, { fades = fades.add(proxy.fadeTime) }) } };
		^(waitLimit ? 10) + fades.select(_.isNumber).maxItem
	}

	// Run func; if it fails the error is posted as SuperCollider posts it,
	// the performer is told what failed, and onFail is called (the action
	// someone is waiting for), so that a failure is never a silence.
	//
	// ONLY as the whole body of a forked routine: { Radicles.guard(...) }.fork.
	// In SuperCollider 3.14.1 an error caught by try in the middle of an
	// expression (left = left ++ this.method, and the method fails) leaves
	// that expression's values on the stack, and the code that called the
	// try then goes wrong in ways that have nothing to do with the error
	// (checked 8 Dec 2026). Nothing returns from a routine's whole body, so
	// there it does no harm. Code that must carry on after a failure runs
	// on a stack of its own instead (String:radrun).
	*guard {arg what, onFail, func;
		^try { func.value } {|error|
			error.reportError;
			this.problem(what ++ " failed: " ++ this.errorWords(error));
			onFail.value;
			nil
		}
	}

	// cond.wait with the time limit. what: the thing waited for, in words
	// the performer can read ("adding a block"). Returns false when the
	// limit ran out. Call inside a Routine, as cond.wait.
	// The limit is on nothing happening, not on the whole wait: a wait for
	// something made of many steps (every effect of a session) goes on for
	// as long as code is posted or other waits are answered, and runs out
	// only when nothing has happened for the time allowed.
	*await {arg cond, what = "a step";
		var late, allowance;
		if(cond.test.value == true, { ^true });
		allowance = this.waitAllowance;
		late = this.prAwait(cond, allowance);
		if(late, {
			this.problem(what ++ " did not finish (nothing happened for " ++ allowance.round(0.1)
				++ " seconds): carrying on without it") }, { this.progress });
		^late.not
	}

	// the wait itself: true when the time ran out. byIdle: the time allowed
	// is on nothing happening (code posted, a wait answered), not on the
	// whole wait
	*prAwait {arg cond, allowance, byIdle = true;
		var late = false, done = false, start = Main.elapsedTime;
		//(SystemClock: seconds whatever the routine's clock and tempo; the
		//waiting routine is resumed on its own clock)
		SystemClock.sched(allowance, {
			var idle = if(byIdle, { Main.elapsedTime - ((lastProgress ? start).max(start)) }, { allowance });
			case
			//answered (also when the routine has not been resumed yet)
			{ done or: { cond.test.value == true } } { nil }
			{ idle < allowance } { (allowance - idle).max(0.05) }
			{ late = true; cond.test = true; cond.signal; nil } });
		cond.wait;
		done = true;
		^late
	}

	// a wait for the server to have done what it was sent (Radicles.sync(server)), with
	// the time limit of every wait: a server that has stopped or does not
	// answer used to leave the command waiting for ever. It is said once;
	// while the server is away the waits are short ones (so a command ends
	// instead of taking the limit at each of its steps), and when the server
	// answers anything again the waits are whole again and that is said.
	// Only inside a Routine, as Radicles.sync(server).
	*sync {arg srv;
		var cond = Condition(false), id = UniqueID.next, late, allowance;
		srv = srv ? server ? Server.default;
		syncWaits = syncWaits ?? { IdentityDictionary.new };
		//(one responder for every wait, kept over cmd-period: an answer to a
		//wait that had run out is how the server is known to be back)
		syncResp = syncResp ?? { OSCFunc({|msg|
			var waiting = syncWaits.removeAt(msg[1]);
			if(serverAway, { serverAway = false; serverBack = true });
			waiting !? { waiting.test = true; waiting.signal };
		}, '/synced').fix };
		if(serverBack, { serverBack = false; this.say("the server answers again") });
		syncWaits.put(id, cond);
		srv.sendMsg("/sync", id);
		allowance = this.waitAllowance;
		late = if(serverAway, { this.prAwait(cond, 0.05, false) }, { this.prAwait(cond, allowance) });
		case
		{ late.not } { this.progress }
		{ serverAway.not } {
			serverAway = true;
			this.problem("the server does not answer (nothing happened for " ++ allowance.round(0.1)
				++ " seconds): carrying on without waiting for it until it answers") };
		//(a wait that ran out stays listed for its late answer; the list is
		//kept short while the server is away)
		if(syncWaits.size > 32, { syncWaits.clear });
		^late.not
	}

	*document {
		postDoc = Document.new("Radicles: " ++ Date.getDate.asString);
	}

	*libraries {var libsFolder;
		this.new;
		libsFolder = PathName(libPath).folders;
		libsFolder = libsFolder.reject({|item| item.folderName == ".git" });
		^(["Main"] ++ libsFolder.collect({|item| item.folderName }));
	}

	*getLib {arg library;
		var result;
		result = this.libraries.indexOfEqual(library);
		^result;
	}

	/*	*options {arg outputs, inputs, buffers, buses, controlBuses,
	memory, samplingRate;
	outputs ?? {outputs = numOutputs};
	numOutputs = outputs;
	inputs ?? {inputs = numInputs};
	numInputs = inputs;
	buffers ?? {buffers = numBuffers};
	numBuffers = buffers;
	buses ?? {buses = numBuses};
	numBuses = buses;
	controlBuses ?? {controlBuses = numControlBuses};
	numControlBuses = controlBuses;
	memory ?? {memory = memorySize};
	memorySize = memory;
	samplingRate ?? {samplingRate = sampleRate};
	sampleRate = samplingRate;

	}*/

	*serveroptions {
		/*this.new;*/
		/*server.options.numOutputBusChannels = numOutputs;
		server.options.numInputBusChannels = numInputs;
		server.options.numWireBufs = numBuffers;
		server.options.numAudioBusChannels = numBuses;
		server.options.numControlBusChannels = numControlBuses;
		server.options.memSize = memorySize;
		server.options.sampleRate = sampleRate;*/
	}

	*clock {var clock, tclock;
		clock = "Ndef('metronome').proxyspace.makeTempoClock(1.0)";
		clock.radcode;
		tclock = Ndef('metronome').proxyspace.clock;
		tclock.schedAbs(tclock.beats.ceil, { arg beat, sec;
			schedFunc.(beat, sec);
			schedFuncAction.(beat, sec);
			schedDiv });
	}

	*tempo {arg newBPM;
		var metroCS;
		bpm = newBPM;
		if(bpm.notNil, {
			metroCS = "Ndef('metronome').clock.tempo = " ++ (bpm/60).cs;
			metroCS.radcode;
		}, {
			("BPM = " ++ ((Ndef('metronome').clock.tempo*60).round(0.01)).cs).postln;
		});
	}

	*schedAction {arg func;
		schedFuncAction = { func.(); func=nil};
	}

	// Source tracking (Step 3). The source says what triggered the code that is
	// running: \typed (call window), \menu (a GUI PopUpMenu or list), \button
	// (a GUI button), \gui (sliders, knobs, text fields), \hid (MIDI and HID
	// controllers), \osc (incoming OSC), \hidcmd (a controller mapped to a
	// command with no value in it, a trigger or on/off: posts like the command
	// typed). nil means no source: code called directly from SuperCollider.
	// Routines started inside withSource keep the source; defer and sched do not.

	*source {
		^currentEnvironment[\radSource];
	}

	// Research code log (off by default): Radicles.codeLog = true / false.
	// See RadCodeLog for what it records and where.
	*codeLog_ {arg bool;
		if(bool, { RadCodeLog.on }, { RadCodeLog.off });
	}

	*codeLog {
		^RadCodeLog.isOn
	}

	*withSource {arg source, func;
		^RadSourceEnvir.run(source, func);
	}

	// Like {...}.defer, but the deferred code keeps the current source (defer
	// alone loses it: AppClock runs it outside the environment). `source`
	// replaces it when given.
	*defer {arg func, delta, source;
		var turn = currentEnvironment[\radTurn];
		source = source ?? { this.source };
		//(and the turn of the command that is running, see RadTurn)
		^{ RadSourceEnvir.run(source, func, turn) }.defer(delta);
	}

	// A function that runs `func` with the given source: for GUI actions and
	// controller responders. A source already set wins, so a typed command that
	// moves a GUI widget (`mute t 1` presses the M button) stays typed.
	*srcFunc {arg source, func;
		^{|...args| RadSourceEnvir.run(this.source ? source, { func.valueArray(args) }) };
	}

	// Which posting channel the code goes to (Design Principle 1): typed
	// commands, menus and buttons post on radpost, continuous controls on
	// radpostcont.
	// With no source the method keeps its own channel (`default`).
	*channelFor {arg source, default=\radpost;
		^case
		{[\typed, \menu, \button, \hidcmd].includes(source)} {\radpost}
		{[\gui, \hid, \osc].includes(source)} {\radpostcont}
		{default};
	}

	*schedCount {arg func, min=1, max=100, loop=false;
		var count;
		count = min;
		schedFunc = { |a,b| if(a.isNumber, {
			if(loop, { func.(count.wrap(min,max)); count = count + 1}, {
				if(count <= max, {
					func.(count); count = count + 1
				});
			});
		}); };
	}

	*specUnmap {arg unmapVal, thisSpec, thisFunc;
		var specOptions, thisResult;
		if(thisFunc.notNil, {
			specOptions= (0..127).linlin(0,127,0,1.0).collect({|item|
				thisFunc.(thisSpec.map(item.round(0.01))) });
			thisResult = specOptions.indexIn(unmapVal).linlin(0,127,0,1);
		}, {
			thisResult = thisSpec.unmap(unmapVal);
		});
		^thisResult;
	}

	*allLibs {var libsFolder;
		this.new;
		libsFolder = PathName(libPath).folders;
		libsFolder = libsFolder.reject({|item| item.folderName == ".git" });
		^(libsFolder.collect({|item| item.folderName }) ++ ["Main"]);
	}

	*selLibs {arg selLibs;
		var allLibs;
		allLibs = this.allLibs;
		if(selLibs.collect({|item| allLibs.indexOfEqual(item) }).includes(nil).not, {
			excludeLibs = allLibs.reject({|item| selLibs.indexOfEqual(item).notNil });
		}, {
			"Libary not found".radwarn;
		});
	}

	*setColors {
		colorCritical = Color.new255(211, 14, 14);
		colorMeter = Color.new255(78, 109, 38);
		colorWarning = Color.new255(232, 90, 13);
		colorTrack = Color.new255(58, 162, 175);
		colorBus = Color.new255(132, 124, 10);
		colorMaster = Color.new255(102, 57, 130);
		colorTextField = Color.new255(246, 246, 246);
	}

	// save name: the session as the old entry in Settings/Presets/Radicles.scd
	// (which load reads), and, when that is written, the session folder
	// Settings/Sessions/<name> (step 6, piece 4: RadUnitSessions.sc). A name
	// that exists asks before replacing, once for both
	* savePreset {arg presetName, saveCmds=true;
		var resultArr, trk, bs, ms, mastArr, arr1, arr2, arr3,
		blkArr, blkArrSettings, hids, cmds, session, writeSession, writeOld;
		if(RadUnit.isReservedSessionName(presetName), {
			"autosave is kept for the autosave: save under another name".radwarn;
			^nil
		});
		if(aZ.notNil, {
			trk = aZ.mixTrackNdefs.select{|item|
				item.key.asString.contains("track") };
			bs = aZ.mixTrackNdefs.select{|item|
				item.key.asString.contains("bus") };
			ms = aZ.mixTrackNdefs.select{|item|
				item.key.asString.contains("master") };
			mastArr = [trk, bs, ms];
			arr1 = mastArr.copyFromStart(1).collect{|item| item.size};
			arr2 = mastArr.collect{|item| item.collect{|it| it.numChannels } };
			arr2 = arr2.collect{|item| if(item.size == 1, {item[0]}, {item});};
			arr3 = [arr1, arr2];
			blkArr = Block.liveBlocks;
			if(blkArr.notNil, {
				blkArrSettings = blkArr.flop[0].select{|item| item.notNil}.collect{|item|
					Ndef(item).controlKeysValues };
			});
			hids = [HIDMap.hidInfoArr, HIDMap.hidCmds];
			//mixerWin is nil until the mixer has been opened
			cmds = [Radicles.cW.text.string,
				Radicles.aZ.mixerWin.notNil and: { Radicles.aZ.mixerWin.visible == true }];
			//the session's times (ctllag, mixlag, fxlag, blklag); the times single controls
			//were given are among the mixer's values
			resultArr = [arr3] ++ [aZ.prepWritePreset] ++
			[[blkArr, blkArrSettings]] ++ [hids] ++ [cmds] ++
			[[[\ctlLag, ctlLag], [\mixLag, mixLag], [\fxLag, fxLag], [\blkLag, blkLag]]];
			/*resultArr.postln;*/
			//the session folder: the document as it is now (read before any question)
			//(read on a stack of its own: if it fails, it is said and the old
			//entry is still written, as before piece 4)
			session = RadUnit.sessionDataOrSay(presetName, aZ);
			//(the live recordings in `@` buffers are first kept beside the
			//sound files, recordings/<name>_at1.wav, and named: step 6 piece
			//7a; the session file is written once the copies are there)
			writeSession = {
				var write = {
					session !? { RadUnit.writeSession(presetName, session) } !? {
						("Saved session " ++ presetName ++ " in Settings/Sessions/" ++ presetName).postln };
				};
				if(session.notNil and: { RadUnit.isReservedSessionName(presetName).not } and: {
					RadUnit.validPresetName(presetName) } and: { (session[\session] ? ())[\buffers].notNil }, {
					RadRecordings.keepForSession(presetName, session[\session][\buffers], write);
				}, write);
			};
			writeOld = { PresetFile.write(\radicles, presetName, resultArr, path: 0, func: writeSession) };
			//(the old entry asks itself when it exists; a session folder whose
			//old entry is gone asks here)
			if((PresetFile.read(\radicles) ? []).includes(presetName.asSymbol).not and: {
				File.exists(RadUnit.sessionPath(presetName)) }, {
				if(GUI.current.notNil, {
					{ Window.warnQuestion("Session " ++ presetName ++ " exists. Replace it?", writeOld) }.defer;
				}, {
					("Session " ++ presetName ++ " exists; not replaced (no window to ask in)").radwarn;
				});
			}, writeOld);
		});
	}

	// load with no name: the session folders and the old sessions, one line each
	* sessionListLines {
		var list = {|names| if(names.isEmpty, { "none" }, { names.join(", ") }) };
		^[
			"Sessions: " ++ list.(RadUnit.sessionNames),
			"Old sessions: " ++ list.(this.oldSessionNames)
		]
	}

	// the sessions in Settings/Presets/Radicles.scd (saved before step 6, and
	// still written by save until load reads the session folders)
	* oldSessionNames {
		^(PresetFile.read(\radicles) ? []).collect(_.asString).sort.collect(_.asSymbol)
	}

	// a controller mapping ([ndef, key, ...], as HIDMap keeps it) saved
	// before 5b piece 7, on a send's level named by place (vol2 on
	// busIn1), given the sender's name (volTrack2). busArr: the bus inputs
	// and their senders as saved ([[busIn1, [Ndef(track3), Ndef(track2)]]]);
	// the running mixer's when there is none. Any other mapping as it is.
	* prSendMapFromPlace {arg item, busArr;
		var ndef = item[0], senders, key;
		if(ndef.isKindOf(NodeProxy).not or: { ndef.key.asString.beginsWith("busIn").not }, { ^item });
		busArr = busArr ?? { aZ !? { aZ.busArr } } ? [];
		senders = busArr.detect{|entry| entry.notNil and: { entry[0] == ndef.key } } !? {|entry| entry[1] };
		key = Assemblage.sendControlFromPlace(item[1], senders ? []);
		^if(key == item[1], { item }, { item.copy.put(1, key) })
	}

	// load name: a session folder (Settings/Sessions/<name>, step 6 piece
	// 5: RadUnitSessionLoad.sc) is built in the order of the design note,
	// sources playing unless nosrc (11 Dec 2026). A session with no folder
	// (saved before step 6: an entry in Settings/Presets/Radicles.scd) loads
	// as it did, below: playblks (load name run) starts its blocks.
	// Either only on a fresh start (loading over a running session is
	// piece 7).
	* loadPreset {arg presetName, playblks=false, nosrc=false;
		var firstArr, dataArr, cond, modSettings, mixSettings, fxSettings,
		arrSettings, prepSettings, trackInfoArr, extraArgs, modMixSettings,
		busSettings, outSettings, ioSettings, assemblageArr, hidArr,
		cmdArr, string, mixView;
		if(RadUnit.sessionExists(presetName), {
			RadUnit.loadSession(presetName, nosrc.not);
			^this
		});
		if((PresetFile.read(\radicles) ? []).includes(presetName.asSymbol).not, {
			("No session " ++ presetName).radwarn;
			^this
		});
		//(over a running session nothing is done until piece 7: said)
		if(aZ.notNil, { RadUnit.prSayRunning(presetName); ^this });
		{
			firstArr = PresetFile.read(\radicles, presetName);
			assemblageArr = firstArr[0];
			dataArr = firstArr[1];
			liveBlockArr = firstArr[2];
			hidArr = firstArr[3];
			cmdArr = firstArr[4];
			string = cmdArr[0];
			mixView = cmdArr[1];
			cond = Condition(false);
			if(aZ.isNil, {
				//the session's times, before the strips are made (sessions
				//saved before Nov 2026 have none: they are left as they are)
				(firstArr[5] ? []).asArray.do{|pair|
					if(pair.isArray and: { [\ctlLag, \mixLag, \fxLag, \blkLag].includes(pair[0]) } and: { pair[1].isNumber }, {
						("Radicles." ++ pair[0] ++ " = " ++ pair[1] ++ ";").radcode;
					});
				};
				aZ = Assemblage(assemblageArr[0][0], assemblageArr[1][1],
					assemblageArr[1], action: {|number, channels|
						/*[number, channels].postln;*/
						Block.addNum(number, channels[0], {|arr|
							arr.do{|item, index|
								aZ.input(item, \track, (index+1));
							};
						});
						cond.test = true; cond.signal;
				});
				Radicles.await(cond, "a step of loading the session");
				mixSettings = dataArr[0];
				prepSettings = dataArr[1];
				busSettings = dataArr[2];
				outSettings = dataArr[3];
				ioSettings = dataArr[4];
				prepSettings.do{|item|
					var infoArr;
					infoArr = item.flop[0][0].asString.divNumStr;
					if(infoArr[1].isNil, {infoArr[1] = 1});
					arrSettings = aZ.prepLoadTrackPreset(infoArr[0].asSymbol,
						infoArr[1], item.flop[1]);
					fxSettings = fxSettings ++ arrSettings[0];
					if(arrSettings[1].notNil, {
						modSettings = modSettings ++ arrSettings[1];
					});
				};
				extraArgs = aZ.prepMixSettings(mixSettings);
				extraArgs.do({|item, index| ("Ndef(" ++ item[0].cs ++ ").set" ++
					item[1].cs.replace("[", "(").replace("]", ");") ).radcode;
				Radicles.sync(server);
				//solo is not an Ndef value (it stays 1); it is restored from soloStates below.
				//mute is: the Ndef owns it and muteStates is read from it (5b)
				});
				modMixSettings =mixSettings[1];
				if(modMixSettings.notNil, {
					modMixSettings.flop[1].do{|item|
						cond.test = false;
						aZ.modRawPreset(item[0][0], item, {
							cond.test = true; cond.signal;});
						Radicles.await(cond, "a step of loading the session");
					};
				});
				if(outSettings.notNil, {
					aZ.setOutputSettings(outSettings);
					nodeTime.yield;
				});
				if(busSettings.notNil, {
					cond.test = false;
					aZ.setBusForPreset(busSettings, false, {
						cond.test = true; cond.signal;});
					Radicles.await(cond, "a step of loading the session");
				});
				if(ioSettings.notNil, {
					aZ.recStates = ioSettings[0];
					aZ.recInputArr = ioSettings[1];
					aZ.mastOutArr = ioSettings[2];
					aZ.restoreSoloStates(ioSettings[3]);
					aZ.mapOutFunc;
					nodeTime.yield;
				});
				if(fxSettings.notNil, {
					cond.test = false;
					aZ.setFxs(fxSettings, {
						cond.test = false;
						modSettings.do{|item|
							Radicles.sync(server);
							aZ.modRawPreset(item[0], item[1], {
								Radicles.sync(server);
								cond.test = true; cond.signal;});
							Radicles.await(cond, "a step of loading the session");
						};
						Radicles.sync(server);
						nodeTime.yield;
						cond.test = true; cond.signal;
					});
				}, {
					cond.test = true; cond.signal;
				});
				Radicles.await(cond, "a step of loading the session");
				if(hidArr[0].notNil, {
					hidArr[0].do{|item|
						//a controller on a send's level saved before 5b piece 7
						//(vol2 on busIn1): the sender's name, from the senders
						//as saved
						item = Radicles.prSendMapFromPlace(item, busSettings !? { busSettings[0] });
						("HIDMap.map" ++ item.cs.replaceAt("(", 0).replaceAt(")", item.cs.size-1)
							++ ";" ).interpret;
						Radicles.sync(server);
					};
				});
				if(hidArr[1].notNil, {
					hidArr[1].do{|item|
						("HIDMap.mapFunc" ++ item.cs.replaceAt("(", 0).replaceAt(")", item.cs.size-1)
							++ ";" ).interpret;
					};
				});
				Radicles.sync(server);
				Radicles.setCallWindowText(string);

				if(Ndef(\masterOut).source.isNil, {
					Ndef('master').play;
				}, {
					Ndef(\masterOut).play;
				});
				nodeTime.yield;
				if(playblks, {
					this.runLiveBlocks;
				});
				Radicles.sync(server);
				if(mixView == true, {
					{Radicles.aZ.mixer;}.defer;
				});
			});
		}.radfork(AppClock);
	}

	// Sets the call window's text and puts the cursor at the end. The text is a
	// TextView; the headless test harness uses a stand-in without select.
	* setCallWindowText {arg string;
		cW.text.string = string;
		if(cW.text.isKindOf(View), { cW.text.select(string.size, string.size) });
	}

	// run: the sources of a session loaded with nosrc (RadUnitSessionLoad.sc);
	// else the blocks of an old session loaded without them
	* runLiveBlocks {
		if(RadUnit.runSessionSources, { ^this });
		if(liveBlockArr.notNil, {
			liveBlockArr[0].flop[0].do{|item, index|
				//(a block that plays nothing has no values kept: it posted
				//"Message 'setnnil' not understood")
				if(item.notNil and: { liveBlockArr[1][index].notNil }, {
					("Ndef(" ++ item.cs ++ ").setn" ++
						liveBlockArr[1][index].cs.replace("[", "(").replace("]", ")"))
					.radcode;
				});
			};
			liveBlockArr[0].do{|item|
				//(an old session does not say which pattern a block played: it
				//posted "Message 'at' not understood". It is said and left out)
				if(item.notNil and: { item[1] == \pattern }, {
					("an old session does not keep which pattern " ++ item[0] ++ " played: left out").radwarn;
					item = nil;
				});
				if(item.notNil, {
					item[0] = item[0].asString.divNumStr[1];
					if(item[2].notNil, {
						item[2] = item[2][2];
					});
					("Block.play" ++ item.cs.replaceAt("(", 0).replaceAt(")",
						item.cs.size-1) ).radcode;
				});
			};
		});
	}

	*callWindow {arg name;
		// the title names the version (asked from git here, once per start)
		name ?? {name = this.versionTitle(this.versionInfo(true))};
		cW = CallWindow.window(name, Window.win4TopRight, postBool: true);
		this.selLibs(["Main"]);

		//server boot
		cW.add(\boot, [\str], {
			server.boot;
		});

		this.loadAssemblageCmds;
		this.loadMixCmds;
		this.loadFxCmds;
		this.loadBlkCmds;
		this.loadBaseCmds;
	}

	*synthDefsPn {
		SynthDef(\metro, 	{arg out=0, amp=0.2; var sig;
			sig = WhiteNoise.ar(amp)*Env.perc(0.001,0.04).kr(doneAction: 2);
			Out.ar(out, sig);
		}).add;
	}

	*hidconnect {arg string;
		var str, str2, arr, ind, arr1, arr2, arr3, spec, cmdSource;
		// a command that takes the controller's value ($) is continuous control
		// (post window); a trigger or on/off command posts like the command typed
		cmdSource = if(string.contains("$"), {"'hid'"}, {"'hidcmd'"});
		str = string.copyRange(1, string.size-2);
		str = str.replace(" ,", ",").replace(", ", ",").replace("[ ", "[").replace(" ]", "]");
		arr = str.split($ );
		ind = arr.indexOfEqual("<>");
		arr1 = arr.copyFromStart(ind-1);
		arr2 = arr.copyToEnd(ind+1);
		arr2 = arr2.collect({|item, index| if((item == "$").and(index == (arr2.size-1)), {"#"}, {item});});
		// join the command words (printing the array and cutting "[ " and " ]"
		// broke in SC 3.14, which prints arrays without inner spaces)
		str = arr2.collect{|item| item.asString.replace(",") }.join(" ");
		str = str.cs;
		str = str.replace("$", "\" ++ val ++ \"");
		str = str.replace("#\"", "\" ++ val");
		arr3 = arr1.copyToEnd(1);
		arr3 = arr3.collect({|item| if(item.isStringNumber, {item.interpret}, {item}); });
		str2 = [];
		arr3 = arr3.collect{|item| if(item.isString, {
			if((item.contains("[")).and(item.contains("]")), {
				item.interpret
			}, {
				item.asSymbol
			});
		}, {item}); };
		arr3.do{|item| if(item.isArray, {spec = item }, {str2 = (str2 ++ item)}); };
		if(spec.isNil, {spec = [0,1]});
		if(str.contains("%").not, {
			("HIDMap.mapFunc({|val| Radicles.defer({~callWindowGlobVar.callFunc(" ++ str ++ ")}, source: " ++ cmdSource ++ ") }, " ++
				arr1[0].asSymbol.cs ++ ", " ++ spec ++ ", " ++ str2.cs ++ ");").interpret;
		}, {
			str = str.split($%);
			("HIDMap.mapFunc({|val| Radicles.defer({if(val != 0, {~callWindowGlobVar.callFunc("
				++ str[0].nospaceFunc ++ "\") }, {~callWindowGlobVar.callFunc(\""
				++ str[1].nospaceFunc ++ ") }); }, source: " ++ cmdSource ++ ") }, " ++ arr1[0].asSymbol.cs
				++ ", " ++ spec ++ ", " ++ str2.cs ++ ");").interpret;
		});
	}

	*oscForCode {arg ip="127.0.0.1", port=57120;
		oscCode = NetAddr(ip, port);
	}
}
