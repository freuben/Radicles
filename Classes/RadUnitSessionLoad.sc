// Radicles: loading a session (step 6, piece 5; docs/design/step6-sessions.md,
// "The design", 3: the order of loading). `load name` reads
//   <RadiclesFiles>/Settings/Sessions/<name>/session.scd
// and builds the session on a fresh start, in one order, stage by stage.
// The file is read as data (RadLiteral: reading it runs nothing). Two kinds
// of value in it are code, kept as text because they cannot be kept as
// data, and are compiled and run by the load: what a controller was given
// (a function, a spec: posted, in the line that maps it again) and what a
// pattern was given (a function or a pattern in its data: made again by
// prValue and handed to Block.play, which posts the pattern's own code).
// The stages:
//   1. the file is read
//   2. libraries, tempo, times
//   3. strips and blocks, made by name (gaps included), the master not played
//   4. buffers (`@` buffers by their size, a kept recording read back:
//      piece 7a), then the sources: each waits until it plays; a pattern
//      starts from its beginning; a block that was stopped comes back
//      stopped, with its values
//   5. effect chains
//   6. strip values and their modulators
//   7. sends; then solo, record arm, outputs and the limiter
//   8. controllers; then the master is played, fading in
// Stages 4 to 7 are the four parts of tload (applyBlock, applyChain,
// prApplyStripValues, prApplySends), run stage by stage across all strips
// instead of strip by strip. The code each stage runs is posted as it is
// for the commands (commands generate code); SuperCollider's post window
// says where the load is:
//   load gig1: 3 of 8, strips and blocks
//   load gig1: loaded (7.4 s)
// Every stage, and inside a stage every strip and block, runs in a routine
// of its own with the time limit of every wait (5a): one that fails or
// where nothing happens is said, and the load carries on; the master is
// played whatever happened. One step is not carried on from: the mixer.
// When it is not made (the server boots in that step on a fresh start; a
// boot still going on is waited for, one that fails is not) the load stops
// at once, says so, and leaves no mixer behind: the next load starts anew.
//   load gig1          everything, sources playing (load gig1 run: the same)
//   load gig1 nosrc    without starting the sources; run starts them
// A session with no folder (saved before step 6) loads as it did
// (Radicles.loadPreset). Loading over a running session is piece 7: until
// then `load` only acts on a fresh start, and says so otherwise.
// What this Mac lacks is named, and the rest loads (piece 6): a sound file a
// block plays (the block is made, playing nothing) or an impulse response an
// effect reads (the effect is left out), in stage 1; a library (stage 2); a
// recording (stage 4); a controller for a kind of device that is not
// connected (stage 8: it is mapped all the same, and answers once one is).
// The check after the load (piece 6; the note's "The design", 5): the
// running system is read into a session, as save reads it, and compared
// with the file, value by value (RadDoc.diff; numbers within 1e-4 of the
// larger; a controller's mul, add, min, val and warp are not compared):
//   load gig1: loaded, all settings identical (7.4 s)
// or each setting that differs, one line each, then how many:
//   load gig1: track2.fx.1.args.pitchRatio: saved 0.5, now 1
//   load gig1: loaded (7.4 s); 1 setting differs from the file
// Not compared: what was left out and said (it is not counted again), made
// (another sample rate or number of outputs is said), the call window, a
// value kept as its code (a random value), and with nosrc the sources that
// wait for run. The tests do not rely on the check: their fingerprint is
// read from the Ndefs and lists.

+ RadUnit {

	*sessionExists {|name|
		^this.validPresetName(name) and: { File.exists(this.sessionPath(name)) }
	}

	// load name [nosrc]: false when there is no such session, it does not
	// read, or a session is already running (piece 7)
	*loadSession {|name, sources = true|
		var session;
		name = name.asString;
		if(Radicles.aZ.notNil, { this.prSayRunning(name); ^false });
		session = this.readSession(name);
		if(session.isNil, { ^false });
		sessionPending = nil;
		{ this.prBuildSession(name, session, sources) }.radfork(AppClock);
		^true
	}

	// load over a running session: nothing is done until piece 7, and it is
	// said (it was silence)
	*prSayRunning {|name|
		Radicles.problem("load " ++ name ++ ": a session is running. Loading over a running session"
			++ " comes later (step 6, piece 7): until then, load on a fresh start");
	}

	// run, after load name nosrc: starts the session's sources. False when
	// no session waits for it
	*runSessionSources {
		var pending = sessionPending;
		if(pending.isNil, { ^false });
		sessionPending = nil;
		{ this.prLoadSources(pending[\name], pending[\blocks]) }.radfork(AppClock);
		^true
	}

	// ---- the build ----

	// where the load is: a line in SuperCollider's post window (not
	// generated code)
	*prStageLine {|name, number, what|
		Radicles.say("load " ++ name ++ ": " ++ number ++ " of 8, " ++ what);
	}

	// one step of the load, in a routine of its own: a failure is said and
	// ends only this step; a step where nothing happens for the time a wait
	// is given is said and the load carries on. Call inside a Routine.
	// patience: seconds more than a wait is given, for a step whose own
	// waits must run out first (the mixer)
	*prStep {|what, func, patience = 0|
		var cond = Condition(false), ended = false;
		{
			Radicles.guard(what, { ended = true; cond.test = true; cond.signal }, {
				func.value;
				ended = true;
				cond.test = true;
				cond.signal;
			});
		}.radfork(AppClock);
		^this.prAwait(cond, { ended }, what, ": carrying on without it", patience)
	}

	// Radicles.await, for a wait in which the server may boot (the mixer is
	// made on a fresh start: the step, and the wait in it): while the server
	// is still booting the time allowed begins again, as for a turn
	// (RadTurn.prWatch); a boot that fails ends it. done: a function, true
	// when the wait was answered. False when the time ran out (said, with
	// tail)
	*prAwait {|cond, done, what, tail = "", patience = 0|
		var allowance, late;
		while({ done.value.not }, {
			allowance = Radicles.waitAllowance + patience;
			late = Radicles.prAwait(cond, allowance);
			if(done.value.not, {
				if(late and: { (Radicles.server ? Server.default).serverBooting }, { cond.test = false }, {
					Radicles.problem(what ++ " did not finish (nothing happened for " ++ allowance.round(0.1)
						++ " seconds)" ++ tail);
					^false
				});
			});
		});
		Radicles.progress;
		^true
	}

	*prStage {|name, number, what, func, patience = 0|
		this.prStageLine(name, number, what);
		this.prStep("load " ++ name ++ ": " ++ what, func, patience);
	}

	// the strips' names in the mixer's order, the master last
	*prSessionOrder {|session|
		var strips = session[\strips] ? (), order;
		order = (session[\order] ?? { RadLiteral.sortedKeys(strips) }).asArray.collect(_.asSymbol);
		order = order.select{|stripName| RadDoc.isStripName(stripName) and: {
			strips[stripName].isKindOf(Dictionary) } };
		//(strips the order does not name, after those it names)
		RadLiteral.sortedKeys(strips).do{|stripName|
			if(RadDoc.isStripName(stripName) and: { strips[stripName].isKindOf(Dictionary) } and: {
				order.includes(stripName).not }, { order = order.add(stripName) });
		};
		^order.reject{|stripName| stripName == \master } ++ if(order.includes(\master), { [\master] }, { [] })
	}

	// the session's blocks as [number, unit], in number order: those the
	// file has, and those a track's input names (a file written before the
	// blocks that play nothing were kept: they are made, playing nothing)
	*prSessionBlocks {|session, order|
		var units = session[\blocks] ? (), strips = session[\strips] ? (), found = IdentityDictionary.new;
		units.keysValuesDo{|tag, unit|
			if(this.isBlockTag(tag) and: { unit.isKindOf(Dictionary) }, { found[tag] = unit });
		};
		order.do{|stripName|
			var strip = strips[stripName];
			(strip[\input] ? []).asArray.do{|tag|
				if(this.isBlockTag(tag) and: { found[tag].isNil }, {
					found[tag.asSymbol] = (kind: \block, stopped: true, channels: strip[\channels] ? 1);
				});
			};
		};
		^found.keys.asArray.collect{|tag| [tag.asString.divNumStr[1].asInteger, found[tag]] }
		.sort{|a, b| a[0] < b[0] }
	}

	// [type, number] of a strip's name, as the mixer's methods take them
	*prStripParts {|stripName|
		var parts;
		if(stripName.asSymbol == \master, { ^[\master, 1] });
		parts = stripName.asString.divNumStr;
		^[parts[0].asSymbol, parts[1].asInteger]
	}

	// does a block's unit play (a block or a pattern), or nothing?
	*prPlays {|unit|
		^unit[\stopped] != true and: { unit[\kind] == \pattern or: { unit[\def].notNil } }
	}

	*prBuildSession {|name, session, sources = true|
		var start = Main.elapsedTime, strips, order, blocks, az, playing, effects, controllers, window, head;
		var made = false, lacks, sourced, checked;
		head = "load " ++ name ++ ": ";
		strips = session[\strips] ? ();
		order = this.prSessionOrder(session);
		blocks = this.prSessionBlocks(session, order);
		effects = order.collect{|stripName| (strips[stripName][\fx] ? ()).size }.sum;
		controllers = (session[\controllers] ? []).asArray.select(_.isKindOf(Dictionary));
		// 1. the file (read before this routine began); what this Mac lacks
		this.prStageLine(name, 1, "the file is read");
		lacks = this.prSessionLacks(name, strips, order, blocks);
		//(a block whose sound file is not here is made, and plays nothing)
		sourced = blocks.reject{|pair| lacks[\blocks].includes(pair[0]) };
		playing = sourced.select{|pair| this.prPlays(pair[1]) };
		// 2. libraries, tempo, times
		this.prStage(name, 2, "libraries, tempo, times", { this.prLoadGlobals(name, session) });
		// 3. strips and blocks, by name; the master is not played yet
		this.prStage(name, 3, "strips and blocks", { made = this.prLoadStrips(name, strips, order, blocks) }, 3);
		az = Radicles.aZ;
		if(made != true or: { az.isNil } or: { az.mixTrackNames.isNil }, {
			//nothing is built on a mixer that is not there or half made, and
			//none is left behind (with one, the next load would be refused)
			Radicles.sessionMixerGone;
			Radicles.problem(head ++ "the mixer was not made: the load stops here, nothing more is loaded."
				++ " When the server runs, load again");
			^this
		});
		// 4. buffers, then the sources
		this.prStage(name, 4, "buffers and sources (" ++ playing.size ++ ")", {
			this.prLoadRecBuffers(name, session[\buffers] ? []);
			if(sources, { this.prLoadSources(name, sourced) }, {
				//(what plays nothing keeps its values now; run starts the rest)
				this.prLoadSources(name, sourced.reject{|pair| this.prPlays(pair[1]) });
			});
		});
		// 5. effect chains
		this.prStage(name, 5, "effects (" ++ effects ++ ")", { this.prLoadChains(name, strips, order, az, lacks) });
		// 6. strip values and their modulators
		this.prStage(name, 6, "strip values and modulators", { this.prLoadValues(name, strips, order, az) });
		// 7. sends; solo, record arm, outputs, the limiter
		this.prStage(name, 7, "sends, solo, record arm, outputs", {
			this.prLoadRouting(name, session, strips, order, az) });
		// 8. controllers
		this.prStage(name, 8, "controllers (" ++ controllers.size ++ ")", {
			this.prLoadControllers(name, controllers, lacks) });
		// the call window's text and the mixer window (a fresh start only)
		window = session[\callWindow] ? ();
		if(window[\text].isString and: { Radicles.cW.notNil }, { Radicles.setCallWindowText(window[\text]) });
		if(window[\mixer] == true, { { az.mixer }.defer });
		// the check: the running system read and compared with the file
		this.prStep(head ++ "the check after the load", {
			checked = this.prCheckSession(name, session, lacks,
				if(sources, { [] }, { playing.collect(_[0]) }), az) });
		// the master is played, fading in, whatever happened before
		this.prStep(head ++ "playing the master", { this.prPlayMaster });
		if(sources.not and: { playing.notEmpty }, { sessionPending = (name: name, blocks: playing) });
		Radicles.say(head ++ this.prLoadedWords(checked, (Main.elapsedTime - start).round(0.1),
			sources.not and: { playing.notEmpty }));
	}

	// the load's last line: loaded, and what the check found. checked:
	// (differ: number of settings, left: whether something was left out),
	// or nil when the check could not be made (said); waiting: sources wait
	// for run
	*prLoadedWords {|checked, seconds, waiting|
		var words = if(waiting, { "loaded without its sources" }, { "loaded" }), time = " (" ++ seconds ++ " s)";
		var differ = checked !? { checked[\differ] };
		words = case
		//(that the check was not made is said once, where it failed)
		{ differ.isNil } { words ++ time }
		{ differ > 0 } { words ++ time ++ "; " ++ differ ++ if(differ == 1, { " setting differs" }, { " settings differ" })
			++ " from the file" ++ if(checked[\left] == true, { ", besides what was left out above" }, { "" }) }
		{ checked[\left] == true } { words ++ ", all settings identical except what was left out above" ++ time }
		{ words ++ ", all settings identical" ++ time };
		^words ++ if(waiting, { "; run starts them" }, { "" })
	}

	// ---- 2. libraries, tempo, times ----

	*prLoadGlobals {|name, session|
		var libs = session[\libraries], tempo = session[\tempo] ? (), times = session[\times] ? ();
		var have, missing, head = "load " ++ name ++ ": ";
		if(libs.isArray, {
			libs = libs.collect(_.asString);
			have = Radicles.allLibs;
			missing = libs.reject{|lib| have.includesEqual(lib) };
			if(missing.notEmpty, {
				Radicles.problem(head ++ "no " ++ if(missing.size == 1, { "library " }, { "libraries " })
					++ missing.join(", ") ++ " here: left out") });
			libs = libs.select{|lib| have.includesEqual(lib) };
			if(libs.notEmpty and: { libs.copy.sort != this.selectedLibraries.collect(_.asString).sort }, {
				("Radicles.selLibs(" ++ libs.cs ++ ");").radcode;
			});
		});
		//the times before the strips are made: a strip starts with them
		[\ctlLag, \mixLag, \fxLag, \blkLag].do{|key|
			if(times[key].isNumber, { ("Radicles." ++ key ++ " = " ++ times[key] ++ ";").radcode });
		};
		if(tempo[\clock] == true, {
			Radicles.clock;
			if(tempo[\bpm].isNumber, { Radicles.tempo(tempo[\bpm]) });
		});
	}

	// ---- 3. strips and blocks ----

	// false when the mixer was not made: nothing more is done
	*prLoadStrips {|name, strips, order, blocks|
		var master = strips[\master] ? (), list, cond = Condition(false), az, head = "load " ++ name ++ ": ";
		var mixerMade = false, answer = { mixerMade = true; cond.test = true; cond.signal };
		list = order.reject{|stripName| stripName == \master }.collect{|stripName|
			var unit = strips[stripName], parts = this.prStripParts(stripName);
			[parts[0], parts[1], unit[\channels] ? 1, unit[\space]] };
		//(sessionMixerMaker: a test's stand-in for the mixer's maker)
		if(sessionMixerMaker.notNil, {
			sessionMixerMaker.value(master[\channels] ? 2, master[\space], list, answer);
		}, {
			Radicles.sessionMixer(master[\channels] ? 2, master[\space], list, answer);
		});
		//(the server boots here on a fresh start)
		if(this.prAwait(cond, { mixerMade }, head ++ "making the mixer").not, { ^false });
		az = Radicles.aZ;
		if(az.isNil, { ^false });
		Radicles.sync(Server.default);
		//the blocks, with their numbers and channels
		blocks.do{|pair|
			if(Block.ndefOf(pair[0]).isNil, { Block.make(pair[0], pair[1][\channels] ? 1, false) });
		};
		//what feeds each track, by name
		order.do{|stripName|
			var unit = strips[stripName], keys, ndefs, others;
			if(this.stripKind(stripName) == \track, {
				keys = (unit[\input] ? []).asArray;
				others = keys.reject{|key| this.isBlockTag(key) };
				if(others.notEmpty, {
					Radicles.problem(head ++ stripName ++ " was fed by " ++
						others.collect{|key| "Ndef(" ++ key.cs ++ ")" }.join(", ") ++
						", which the session does not hold: left out") });
				ndefs = keys.select{|key| this.isBlockTag(key) and: {
					Block.ndefOf(key.asString.divNumStr[1].asInteger).notNil } }.collect{|key| Ndef(key.asSymbol) };
				if(ndefs.notEmpty, {
					az.input(if(ndefs.size == 1, { ndefs[0] }, { ndefs }), \track, this.prStripParts(stripName)[1]);
					Radicles.sync(Server.default);
				});
			});
		};
		{ az.refreshFunc }.defer;
		^true
	}

	// ---- 4. buffers and sources ----

	// the `@` buffers, in their order, by their size; one whose recording the
	// session kept (file: its name in SoundFiles/Play/recordings) with its
	// sound read back (piece 7a), the others empty
	*prLoadRecBuffers {|name, buffers|
		var recs, cond = Condition(false), before;
		recs = buffers.asArray.select{|form| form.isKindOf(Dictionary) and: { form[\rec].isInteger } }
		.sort{|a, b| a[\rec] < b[\rec] };
		if(recs.isEmpty, { ^this });
		before = (Block.recbuffers ? []).size;
		Block.addRecArr(recs.collect{|form|
			[form[\seconds] ? 1, form[\channels] ? 1, form[\format] ? \audio, form[\frameSize], form[\hopSize]] },
			{ cond.test = true; cond.signal });
		Radicles.await(cond, "load " ++ name ++ ": making the @ buffers");
		Radicles.sync(Server.default);
		recs.do{|form, index|
			var id = (Block.recbuffers ? [])[before + index], path;
			if(form[\file].notNil and: { id.notNil }, {
				path = this.recordingsPath +/+ form[\file].asString ++ ".wav";
				if(File.exists(path), { RadRecordings.read(id, path) }, {
					Radicles.problem("load " ++ name ++ ": recordings/" ++ form[\file] ++ ".wav is not on this Mac: @"
						++ form[\rec] ++ " comes back empty") });
			});
		};
	}

	// each block in number order; each waits until it plays
	*prLoadSources {|name, blocks|
		blocks.do{|pair|
			this.prStep("load " ++ name ++ ": block " ++ pair[0], { this.prLoadSource(name, pair[0], pair[1]) });
		};
	}

	*prLoadSource {|name, number, unit|
		var tag = this.blockTag(number), cond, pairs, head = "load " ++ name ++ ": ";
		case
		{ Block.ndefOf(number).isNil } { Radicles.problem(head ++ "no block " ++ number ++ ": left out") }
		//a block that plays nothing: the values it keeps
		{ this.prPlays(unit).not } {
			pairs = [];
			(unit[\args] ? ()).keys.asArray.sort.do{|key|
				var value = unit[\args][key];
				if(value.isNumber, { pairs = pairs ++ [key, value] });
			};
			if(pairs.notEmpty, {
				("Ndef(" ++ tag.cs ++ ").set(" ++ pairs.collect(_.cs).join(", ") ++ ");").radcode;
			});
			//(and the definition it played last, which a later save keeps)
			if(unit[\def].isKindOf(Symbol), {
				Block.rememberDef(tag, unit[\def]) });
		}
		//a pattern, from its beginning
		{ unit[\kind] == \pattern } {
			cond = Condition(false);
			Block.play(number, \pattern, \nobuf, this.prValue(unit[\pattern]), this.prValue(unit[\data]),
				action: { cond.test = true; cond.signal });
			Radicles.await(cond, head ++ "starting the pattern of block " ++ number);
		}
		//(applyBlock says what it could not start: no line of the load's own)
		{ this.applyBlock(number, unit, anyDef: true) };
		Radicles.sync(Server.default);
		Radicles.aZ !? {|az| { az.updateSourceWin(tag) }.defer };
	}

	// ---- 5. effect chains ----

	// lacks: what stage 1 found missing ([strip name, slot] of an effect whose
	// impulse response is not here); an effect this Radicles does not have
	// is added to it
	*prLoadChains {|name, strips, order, az, lacks|
		order.do{|stripName|
			var fx = strips[stripName][\fx], parts = this.prStripParts(stripName), chain;
			if(fx.isKindOf(Dictionary) and: { fx.notEmpty }, {
				this.prStep("load " ++ name ++ ": the effects of " ++ stripName, {
					fx = fx.copy;
					(lacks !? { lacks[\fx] } ? []).do{|pair| if(pair[0] == stripName, { fx.removeAt(pair[1]) }) };
					chain = this.prValidChain((fx: fx.copy), "load " ++ name ++ ": " ++ stripName);
					fx.keys.do{|slot| if(chain[\fx].includesKey(slot).not, {
						lacks !? { lacks[\fx] = lacks[\fx].add([stripName, slot]) } }) };
					this.applyChain(parts[0], parts[1], chain, az);
					Radicles.sync(Server.default);
				});
			});
		};
	}

	// ---- 6. strip values and their modulators ----

	*prLoadValues {|name, strips, order, az|
		//the master's hardware outputs first: mapping them makes the master's
		//panner again (mapOutFunc clears spaceMaster), which would take a
		//modulator on the master's pan with it if it were set before
		this.prStep("load " ++ name ++ ": the master's outputs", {
			this.prLoadMasterOut(name, strips[\master] ? (), az) });
		order.do{|stripName|
			var unit = strips[stripName], parts = this.prStripParts(stripName);
			this.prStep("load " ++ name ++ ": the values of " ++ stripName, {
				//(over the short time, whatever the strips' own times are: a
				//load does not glide, and the master is not heard yet)
				var left = this.prApplyStripValues(parts[0], parts[1], unit, az, Assemblage.shortLag);
				if(unit[\mute] == 1, { az.setMute(parts[0], parts[1], 1) });
				Radicles.sync(Server.default);
				if(left.notEmpty, {
					Radicles.problem("load " ++ name ++ ": " ++ stripName ++ ": left out " ++ left.join("; ")) });
			});
		};
	}

	// ---- 7. sends; solo, record arm, outputs, the limiter ----

	*prLoadRouting {|name, session, strips, order, az|
		var head = "load " ++ name ++ ": ";
		//a strip that does not go to the master is taken off it first
		this.prStep(head ++ "the strips' outputs", {
			order.do{|stripName|
				var parts = this.prStripParts(stripName);
				if(stripName != \master and: { strips[stripName][\output] == \none }, {
					az.setTrackOut(parts[0], parts[1], 0);
					Radicles.sync(Server.default);
				});
			};
		});
		order.do{|stripName|
			var sends = strips[stripName][\sends], parts = this.prStripParts(stripName);
			if(stripName != \master and: { sends.isKindOf(Dictionary) } and: { sends.notEmpty }, {
				this.prStep(head ++ "the sends of " ++ stripName, {
					var left = this.prApplySends(parts[0], parts[1], sends, az, true);
					if(left.notEmpty, {
						Radicles.problem(head ++ stripName ++ ": left out " ++ left.join("; ")) });
				});
			});
		};
		this.prStep(head ++ "solo and record arm", {
			var states, inputs;
			order.do{|stripName|
				var rec = strips[stripName][\rec], parts = this.prStripParts(stripName);
				if(rec.isNumber and: { rec != (az.stripAt(stripName, \rec) ? 0) }, {
					az.setRec(parts[0], parts[1], rec) });
			};
			states = az.mixTrackNames.collect{|stripName| (strips[stripName] ? ())[\solo] ? 0 };
			if(states.includes(1), {
				az.restoreSoloStates(states);
				Radicles.sync(Server.default);
			});
			//the record inputs (dirinrec). A session never starts a recording
			inputs = (session[\record] ? ())[\inputs];
			if(inputs.isArray, { az.recInputArr = inputs });
		});
		//(the master's hardware outputs were mapped before its values: stage 6)
		this.prStep(head ++ "the master's limiter", {
			this.prLoadLimiter(strips[\master] ? ()) });
	}

	// the master's hardware outputs (mapouts: [2, 1]; a channel sent to
	// several has a list of them), when they are not one to one, made
	// without being played
	*prLoadMasterOut {|name, master, az|
		var outputs = master[\outputs], ins = az.oiIns, outs = az.oiOuts, matrix, plain, cond, beyond = [];
		if(outputs.isArray and: { ins.isInteger } and: { outs.isInteger }, {
			matrix = Array.fill(ins, { Array.fill(outs, 0) });
			plain = Array.fill(ins, {|index| Array.fill(outs, {|out| if(out == index, { 1 }, { 0 }) }) });
			outputs.keep(ins).do{|list, index|
				list.asArray.do{|out|
					if(out.isInteger and: { out >= 1 } and: { out <= outs }, { matrix[index][out - 1] = 1 }, {
						beyond = beyond.add(out) });
				};
			};
			if(beyond.notEmpty, {
				Radicles.problem("load " ++ name ++ ": no hardware output " ++ beyond.join(", ")
					++ " here (" ++ outs ++ " outputs): left out") });
			if(matrix != plain, {
				cond = Condition(false);
				az.mastOutArr = matrix;
				az.mapOutFunc({ cond.test = true; cond.signal }, false);
				Radicles.await(cond, "load " ++ name ++ ": the master's outputs");
			});
		});
		Radicles.sync(Server.default);
	}

	// a limiter that was off
	*prLoadLimiter {|master|
		if(master[\limiter] == 0 and: { this.readLimiter == 1 }, {
			"Ndef('spaceMaster')[1] = nil;".radcode;
			Radicles.sync(Server.default);
		});
	}

	// ---- 8. controllers ----

	// lacks: the controllers left out are added to it (their place in
	// controllers). A mapping for a kind of device that is not connected
	// (MIDI, HID) is made all the same, and said in one line for each kind:
	// it answers once one is connected
	*prLoadControllers {|name, controllers, lacks|
		var devices = this.controllerDevices, waiting = ();
		controllers.do{|entry, index|
			this.prStep("load " ++ name ++ ": a controller", {
				var code = this.prControllerCode(entry), kind = this.controllerKind(entry[\type]);
				if(code.isNil, {
					Radicles.problem("load " ++ name ++ ": a controller drives " ++ entry[\drives] ++ " "
						++ entry[\control] ++ ", which is not here: left out");
					lacks !? { lacks[\controllers] = lacks[\controllers].add(index) };
				}, {
					code.radcode;
					if(kind.notNil and: { devices[kind] != true }, {
						waiting[kind] = (waiting[kind] ? []).add(this.prControllerWords(entry)) });
				});
			});
		};
		[\midi, \hid].do{|kind|
			waiting[kind] !? {|list|
				Radicles.say("load " ++ name ++ ": no " ++ kind.asString.toUpper ++ " controller is connected: "
					++ list.join(", ") ++ if(list.size == 1, { " waits" }, { " wait" }) ++ " for one");
			};
		};
	}

	// the kind of device a controller's type needs: \midi, \hid, or nil (OSC)
	*controllerKind {|type|
		type = type.asString;
		^case
		{ type.beginsWith("midi") } { \midi }
		{ type.beginsWith("hid") } { \hid }
		{ nil }
	}

	// which kinds of controller are connected: (midi: true or false, hid:
	// ...). MIDI: a MIDI source the language knows (MIDIIn.connectAll, at
	// start and with midi); HID: a device HID has found
	*controllerDevices {
		var hid;
		if(sessionDevices.notNil, { ^sessionDevices.value });
		hid = \HID.asClass !? {|class| class.available };
		^(midi: MIDIClient.initialized == true and: { MIDIClient.sources.size > 0 },
			hid: hid.notNil and: { hid.size > 0 })
	}

	// a controller as a performer reads it: what it drives (track2 volume),
	// or a line that triggers commands; with its type and number
	*prControllerWords {|entry|
		var what = if(entry[\command].notNil, { "a line" }, { entry[\drives].asString ++ " " ++ entry[\control] });
		^what ++ " (" ++ entry[\type] ++ (entry[\extra] !? {|extra| " " ++ extra.asArray.join(" ") } ? "") ++ ")"
	}

	// the code that makes a controller mapping again, or nil when what it
	// drives is not there. A line that triggers commands is the function
	// made from the line; a mapping is by what it drives. Its range is kept
	// with mul, add, min, val and warp already applied (HIDMap.map), so
	// they are not applied again.
	*prControllerCode {|entry|
		var args, space = Ndef.all.at(Server.default.name);
		if(entry[\command].notNil, {
			args = [entry[\command], entry[\type], entry[\spec], entry[\extra]];
			while({ args.size > 1 and: { args.last.isNil } }, { args = args.drop(-1) });
			^"HIDMap.mapFunc(" ++ args.collect{|value| this.prCode(value) }.join(", ") ++ ");"
		});
		if(entry[\drives].isNil or: { entry[\control].isNil } or: { space.isNil } or: {
			space.envir[entry[\drives].asSymbol].isNil }, { ^nil });
		args = [entry[\control], entry[\type], entry[\spec], entry[\extra], entry[\func], 1, 0, nil, nil, nil,
			entry[\lag], entry[\action], entry[\default]];
		while({ args.size > 1 and: { args.last.isNil } }, { args = args.drop(-1) });
		^"HIDMap.map(Ndef(" ++ entry[\drives].asSymbol.cs ++ "), "
		++ args.collect{|value| this.prCode(value) }.join(", ") ++ ");"
	}

	// a value of the file as code: what was kept as its code (a function,
	// a spec) is that code; lists and plain values as they are written
	*prCode {|value|
		^case
		{ value.isKindOf(Dictionary) and: { value[\code].isString } } { value[\code] }
		{ value.isString or: { value.isKindOf(Symbol) } } { value.cs }
		{ value.isKindOf(SequenceableCollection) } {
			"[" ++ value.asArray.collect{|item| this.prCode(item) }.join(", ") ++ "]" }
		{ value.cs }
	}

	// a value of the file as the value it was: what was kept as its code
	// is made again from it (a session in your own Sessions folder is yours)
	*prValue {|value|
		^case
		{ value.isKindOf(Dictionary) and: { value[\code].isString } } { value[\code].interpret }
		{ value.isString or: { value.isKindOf(Symbol) } } { value }
		{ value.isKindOf(SequenceableCollection) } { value.asArray.collect{|item| this.prValue(item) } }
		{ value }
	}

	// ---- what this Mac lacks (piece 6) ----

	// stage 1: the sound files the playing blocks need and the impulse
	// responses the effects read, which are not on this Mac (Radicles.
	// missingFile, as missing finds them). Each is said; such a block is made
	// and plays nothing, such an effect is left out. Answers what was left
	// out: (blocks: [number, ...], fx: [[strip name, slot], ...],
	// files: [[name, folder], ...] the sound files found missing (folder as
	// a String, or nil), controllers: [], filled in by stage 8)
	*prSessionLacks {|name, strips, order, blocks|
		var lacks = (blocks: [], fx: [], files: [], controllers: []), head = "load " ++ name ++ ": ", missingIn, are;
		missingIn = {|unit|
			var found = [];
			Radicles.prMissingScan(unit, {|kind, file, folder|
				Radicles.missingFile(kind, file, folder) !? {|shown|
					if(kind != \ir, { lacks[\files] = lacks[\files].add([file.asString, folder !? { folder.asString }]) });
					if(found.includesEqual(shown).not, { found = found.add(shown) }) } });
			found.sort
		};
		are = {|found| found.join(", ") ++ if(found.size == 1, { " is" }, { " are" }) ++ " not on this Mac: " };
		blocks.do{|pair|
			var found;
			if(this.prPlays(pair[1]) and: { pair[1][\kind] != \pattern }, {
				found = missingIn.(pair[1]);
				if(found.notEmpty, {
					lacks[\blocks] = lacks[\blocks].add(pair[0]);
					Radicles.problem(head ++ are.(found) ++ this.blockTag(pair[0]) ++ " is left out (it plays nothing)");
				});
			});
		};
		order.do{|stripName|
			var fx = strips[stripName][\fx];
			if(fx.isKindOf(Dictionary), {
				RadLiteral.sortedKeys(fx).do{|slot|
					var found = if(fx[slot].isKindOf(Dictionary), { missingIn.(fx[slot]) }, { [] });
					if(found.notEmpty, {
						lacks[\fx] = lacks[\fx].add([stripName, slot]);
						Radicles.problem(head ++ are.(found) ++ stripName ++ "'s effect " ++ slot ++ " ("
							++ fx[slot][\def] ++ ") is left out");
					});
				};
			});
		};
		^lacks
	}

	// ---- the check after the load (piece 6) ----

	// the running system read into a session, as save reads it, and compared
	// with the file (session); each setting that differs is said, one line
	// each (the first 20, then how many more). lacks: what the load left out
	// (said already, not counted again); pending: the numbers of the blocks
	// that wait for run (nosrc). Answers (differ: how many settings differ,
	// left: whether something was left out), or nil when the system could
	// not be read (said)
	*prCheckSession {|name, session, lacks, pending, az|
		var head = "load " ++ name ++ ": ", answer, now, saved, diffs, left, shown = 20;
		answer = this.prOwnStack({ this.sessionData(az) });
		if(answer[1].notNil or: { answer[0].isNil }, {
			Radicles.problem(head ++ "the check after the load was not made: " ++
				(answer[1] !? {|error| this.prErrorWords(error) } ? "the session could not be read"));
			^nil
		});
		now = (answer[0][\session] ? ()).deepCopy;
		saved = session.deepCopy;
		this.prCheckMade(name, saved[\made] ? (), now[\made] ? ());
		[\made, \callWindow].do{|key| saved.removeAt(key); now.removeAt(key) };
		// a controller's mul, add, min, val and warp: the file keeps its range
		// with them applied, and the load maps that range with none
		[saved, now].do{|side|
			if(side[\controllers].isArray, {
				side[\controllers] = side[\controllers].collect{|entry|
					if(entry.isKindOf(Dictionary), {
						entry = entry.copy;
						[\mul, \add, \min, \val, \warp].do{|key| entry.removeAt(key) };
					});
					entry
				};
			});
		};
		left = this.prLeaveOut(saved, now, lacks ? (), pending ? []);
		diffs = RadDoc.diff(saved, now).reject{|entry|
			this.prClose(entry[\old], entry[\new]) or: { this.prIsCode(saved, entry[\path]) } };
		diffs.keep(shown).do{|entry| Radicles.problem(head ++ this.prDiffWords(entry)) };
		if(diffs.size > shown, { Radicles.problem(head ++ "and " ++ (diffs.size - shown) ++ " more settings differ") });
		^(differ: diffs.size, left: left)
	}

	// another sample rate or number of outputs than the session was saved
	// with: said, not compared (made is for the check, not applied)
	*prCheckMade {|name, saved, now|
		var head = "load " ++ name ++ ": ";
		if(saved[\sampleRate].isNumber and: { now[\sampleRate].isNumber } and: {
			absdif(saved[\sampleRate], now[\sampleRate]) > 0.5 }, {
			Radicles.problem(head ++ "the session was saved at " ++ saved[\sampleRate] ++ " Hz; this server runs at "
				++ now[\sampleRate] ++ " Hz") });
		if(saved[\outputs].isNumber and: { now[\outputs].isNumber } and: { saved[\outputs] != now[\outputs] }, {
			Radicles.problem(head ++ "the session was saved with " ++ saved[\outputs] ++ " outputs; this server has "
				++ now[\outputs]) });
	}

	// take out of both sides of the check what the load left out and said
	// (and, with nosrc, the sources that wait for run); answers whether
	// anything was left out. saved and now are changed
	*prLeaveOut {|saved, now, lacks, pending|
		var left = false, have, strips = saved[\strips] ? (), tags, recs, sounds;
		// libraries not on this Mac
		if(saved[\libraries].isArray, {
			have = Radicles.allLibs;
			if(saved[\libraries].any{|lib| have.includesEqual(lib.asString).not }, {
				left = true;
				saved[\libraries] = saved[\libraries].select{|lib| have.includesEqual(lib.asString) };
			});
		});
		// blocks whose sound file is not here, and those that wait for run
		if((lacks[\blocks] ? []).notEmpty, { left = true });
		tags = ((lacks[\blocks] ? []) ++ pending).collect{|number| this.blockTag(number) };
		[saved, now].do{|side|
			if(side[\blocks].isKindOf(Dictionary), {
				tags.do{|tag| side[\blocks].removeAt(tag) };
				if(side[\blocks].isEmpty, { side.removeAt(\blocks) });
			});
		};
		// buffers: a sound file that is not here; a recording whose kept file
		// is not here comes back empty. With sources waiting, none is compared.
		// Their order is the order they were made in, which a load need not
		// keep: compared as sets
		if(saved[\buffers].isArray, {
			//(only the files stage 1 found missing: a block's own kind of file,
			//in Play/<folder> or Play/scpv/<folder>, is known only from its block)
			sounds = saved[\buffers].select{|form|
				form.isKindOf(Dictionary) and: { [\play, \cue].any{|key| this.prFoundMissing(form, key, lacks[\files] ? []) } } };
			if(sounds.notEmpty, {
				left = true;
				saved[\buffers] = saved[\buffers].reject{|form| sounds.includes(form) };
			});
			recs = saved[\buffers].select{|form| form.isKindOf(Dictionary) and: { form[\rec].notNil } and: {
				form[\file].notNil } and: { File.exists(this.recordingsPath +/+ form[\file].asString ++ ".wav").not } };
			recs.do{|form| form.removeAt(\file); left = true };
		});
		if(pending.notEmpty, { saved.removeAt(\buffers); now.removeAt(\buffers) }, {
			[saved, now].do{|side|
				if(side[\buffers].isArray, { side[\buffers] = side[\buffers].copy.sort{|a, b| RadLiteral.write(a) <= RadLiteral.write(b) } }) };
		});
		// effects left out
		(lacks[\fx] ? []).do{|pair|
			var fx = strips[pair[0]] !? {|strip| strip[\fx] };
			left = true;
			if(fx.isKindOf(Dictionary), {
				fx.removeAt(pair[1]);
				if(fx.isEmpty, { strips[pair[0]].removeAt(\fx) });
			});
		};
		// controllers left out (by their place among the file's controllers)
		if((lacks[\controllers] ? []).notEmpty and: { saved[\controllers].isArray }, {
			left = true;
			saved[\controllers] = saved[\controllers].select(_.isKindOf(Dictionary))
			.reject{|entry, index| lacks[\controllers].includes(index) };
		});
		// what feeds a track that the session does not hold (an Ndef of its own)
		strips.keysValuesDo{|stripName, strip|
			var input;
			if(strip.isKindOf(Dictionary) and: { strip[\input].notNil }, {
				input = strip[\input].asArray.select{|key| this.isBlockTag(key) };
				if(input.size != strip[\input].asArray.size, {
					left = true;
					if(input.isEmpty, { strip.removeAt(\input) }, { strip[\input] = input });
				});
			});
		};
		^left
	}

	// a buffer form's sound file (key \play or \cue) is one stage 1 found
	// missing (files: [[name, folder or nil], ...])
	*prFoundMissing {|form, key, files|
		var name = form[key], folder = form[\folder] !? { form[\folder].asString };
		if(name.isNil, { ^false });
		^files.any{|file| file[0] == name.asString and: { file[1].isNil or: { folder.isNil } or: { file[1] == folder } } }
	}

	// two numbers the check counts as the same: within 1e-4 of the larger
	// (relative, so small values are compared as closely as large ones),
	// and anything within 1e-9
	*prClose {|a, b|
		^a.isNumber and: { b.isNumber } and: {
			absdif(a, b) <= max(1e-9, 1e-4 * max(a.abs, b.abs)) }
	}

	// a difference inside a value the file keeps as its code (a random value,
	// a function): not compared
	*prIsCode {|saved, path|
		if(path.isEmpty, { ^false });
		^(1..path.size).any{|n|
			var value = RadDoc.walk(saved, path.keep(n));
			value.isKindOf(Dictionary) and: { value[\code].isString }
		}
	}

	// a difference as a performer reads it:
	//   track2.fx.1.args.pitchRatio: saved 0.5, now 1
	//   track1.nosuch: saved 3, not there now
	//   block2.args.freq: not in the file, now 440
	*prDiffWords {|entry|
		var path = entry[\path], show = {|value|
			var text = value.cs;
			if(text.size > 80, { text.keep(77) ++ "..." }, { text })
		};
		if(path.size > 1 and: { [\strips, \blocks].includes(path[0]) }, { path = path.drop(1) });
		^path.collect(_.asString).join(".") ++ ": " ++ switch(entry[\change],
			\removed, { "saved " ++ show.(entry[\old]) ++ ", not there now" },
			\added, { "not in the file, now " ++ show.(entry[\new]) },
			{ "saved " ++ show.(entry[\old]) ++ ", now " ++ show.(entry[\new]) })
	}

	// ---- the master ----

	// the master is played (its hardware outputs when they were mapped),
	// fading in over sessionFade seconds. Monitor keeps the fade time it is
	// played with for its later stops and plays (Monitor:playNToBundle), so
	// it is given back what it had (none: Monitor's own 0.02 s). Not through
	// Monitor's setter and not as posted code: the setter also sends the time
	// to the monitor's synths, which are not there yet when the master is
	// played on the clock's beat ("/n_set Node not found"). Only what
	// Monitor remembers is put back; the fade in keeps its time
	*prPlayMaster {
		var space = Ndef.all.at(Server.default.name), out, fade = sessionFade ? 0, before;
		out = space !? { space.envir[\masterOut] };
		out = if(out.notNil and: { out.source.notNil }, { "masterOut" }, { "spaceMaster" });
		before = Ndef(out.asSymbol).monitor !? {|monitor| monitor.fadeTimes };
		("Ndef('" ++ out ++ "').play(fadeTime: " ++ fade ++ ");").radcode;
		Radicles.sync(Server.default);
		Ndef(out.asSymbol).monitor !? {|monitor| monitor.instVarPut(\fadeTimes, before) };
	}
}

+ Radicles {

	// the mixer of a session: its strips by name ([type, number, channels,
	// spaceType], in the mixer's order), the master with its channels and
	// panner; not played yet (Assemblage.new, stripList). action: called
	// when it is made
	*sessionMixer {arg masterChannels = 2, masterSpace, stripList, action;
		aZ = Assemblage(0, 0, [1, 1, masterChannels], [nil, nil, masterSpace],
			action: {|number, channels| action.value }, stripList: stripList);
		^aZ
	}

	// a load that stopped because its mixer was not made leaves none
	*sessionMixerGone { aZ = nil }
}
