// One structural command at a time (5a, part 3, Dec 2026:
// docs/design/step5a-one-at-a-time.md).
//
// A command that adds or removes something (an effect, a block, a track, a
// bus, a send being made, a modulator), a load, `imp`, takes a turn: it
// starts when the one before it has finished building. Commands that only
// move a value never wait.
//
// How a turn knows it has finished: the command's function runs inside a
// RadSourceEnvir that carries the turn (~radTurn), and every routine made
// inside it inherits that environment. The engine starts its routines with
// .radfork, which counts them into the turn; the turn ends when the
// command's function has returned and every counted routine has ended.
// A routine that outlives its command on purpose (a glide, a fade) says so:
// RadTurn.built ends the turn there. If nothing happens in a turn for the
// time a wait is given (Radicles.waitAllowance), it is said and the next
// command starts.

RadTurn {
	classvar <current, <queue, starting = false, <>showAfter = 1, names, starts, <>typed;
	var <what, <members, <>opening = true, <>holds = 0, <started, <>block, <>folder;

	*initClass { queue = List.new }

	// ---- which commands take turns ----

	*names {
		^names ?? { names = IdentitySet.newFrom(#[
			\asm, \start, \t, \b, \in, \in2,
			\fx, \fxload, \loadfx, \csload, \csfree, \tload, \load, \imp,
			\blk, \blkn, \pl, \pl2, \plpv, \lp, \lp2, \lppv, \st, \pn, \blkload, \metro, \run,
			\mod, \unmod, \unmodblk, \unmodfx, \fxunmod, \unmodpan, \unmodpanx, \unmodsnd, \unmodtrim, \unmodvol
		]) }
	}

	// (A modulator put on with vol, pan, trim, fxset, blkset or sndset takes
	// its turn in the engine, where it is made: Function:radturn. modvol and
	// the like only move a modulator's values.)

	// the commands that start a block: the block's number follows the name
	*starts {
		^starts ?? { starts = IdentitySet.newFrom(#[\blk, \blkn, \pl, \pl2, \plpv, \lp, \lp2, \lppv, \pn]) }
	}

	// the block a typed start or stop is for
	*prBlockOf {arg name, args;
		^if((this.starts.includes(name) or: { name == \st }) and: { (args ? [])[1].isNumber }, { args[1] }, { nil })
	}

	// args: what was typed, as the call window read it (the name first)
	*takes {arg name, args;
		var size = (args ? []).size, forBlock;
		name = name.asSymbol;
		//the forms that only list: load, tload, tload t, fxload pch ...
		if(#[\load, \tload, \csload, \fxload, \blkload, \imp].includes(name) and: { size < 2 }, { ^false });
		if(#[\tload, \csload, \fxload, \blkload].includes(name) and: { size == 2 }, { ^false });
		//another start, or a stop, for the block that is being started
		//now: as it always was, it does not wait (the start still loading
		//is replaced, or cancelled: Block.play, Block.stop)
		forBlock = this.prBlockOf(name, args);
		if(forBlock.notNil, {
			if(current.notNil and: { current.block == forBlock }, { ^false });
			//a stop also takes away the starts of its block that wait
			if(name == \st, { queue = List.newFrom(queue.reject{|entry| entry[3].not and: { entry[5] == forBlock } }) });
		});
		if(name == \snd or: { name == \sndry }, { ^this.prSendIsThere(args).not });
		//pl alone lists the sound files and pl N changes their folder
		if(name == \pl and: { (args ? []).size < 3 }, { ^false });
		^this.names.includes(name)
	}

	// the same for a command as it is typed (a part of a line of several)
	*takesTyped {arg string;
		var words = string.asString.split($ ).reject(_.isEmpty);
		if(words.isEmpty, { ^false });
		^this.takes(words[0], words.collect{|word, i|
			if(i > 0 and: { word.isStringNumber }, { word.interpret }, { word.asSymbol }) })
	}

	// snd for a send that is already there only moves its level
	*prSendIsThere {arg args;
		var az = Radicles.aZ, rest, type, strip, track, slot, bus;
		if(az.isNil or: { args.isNil } or: { args.size < 3 }, { ^false });
		rest = args.drop(1);
		if(rest[0].isKindOf(Symbol), {
			type = (t: \track, b: \bus)[rest[0]];
			rest = rest.drop(1);
		}, {
			//by the strip's place in the mixer
			if(rest[0].isNumber.not, { ^false });
			strip = (az.mixTrackNames ? [])[rest[0].asInteger - 1];
			if(strip.isNil, { ^false });
			strip = strip.asString.divNumStr;
			type = strip[0].asSymbol;
			rest = [strip[1]] ++ rest.drop(1);
		});
		if(type.isNil or: { rest.size < 2 } or: { rest.any{|item| item.isNumber.not and: { item.isString.not } } }, { ^false });
		track = rest[0].asString.asInteger;
		if(rest.size == 2, { slot = 1; bus = rest[1] }, { slot = rest[1]; bus = rest[2] });
		if(bus == 0, { ^false });
		^(az.sendSlotBus(type, track, slot) == bus)
	}

	// ---- taking a turn ----

	// the turn the running code belongs to, while it is still going
	*mine {
		var turn = currentEnvironment[\radTurn];
		^if(turn.notNil and: { turn === current }, { turn }, { nil })
	}

	// Run func as a turn: now if nothing is at work, else when its turn
	// comes. Inside a turn (a command typed by a command) it runs at once,
	// as part of that turn.
	*take {arg what, func, block;
		var entry;
		if(this.mine.notNil, { ^func.value });
		if(this.prFree, { ^this.prRun(what, func, Radicles.source, block, BStore.playFolder) });
		//(the Play folder as it is when the command is typed: pl N typed
		//while this one waits does not change where it looks)
		entry = [what.asString, func, Radicles.source, false, nil, block, BStore.playFolder];
		queue.add(entry);
		//said once, if it is still waiting after a second
		AppClock.sched(showAfter, {
			if(queue.includes(entry) and: { current.notNil }, {
				Radicles.say(entry[0] ++ " waits for " ++ current.what);
			});
			nil
		});
		^nil
	}

	*prFree { ^(current.isNil and: { queue.isEmpty } and: { starting.not }) }

	*prRun {arg what, func, source, block, folder;
		var turn = super.new.prInit(what);
		turn.block = block;
		turn.folder = folder;
		current = turn;
		turn.prWatch;
		^this.prAlways({ RadSourceEnvir.run(source, func, turn) }, {
			turn.opening = false;
			turn.prCheck;
		})
	}

	// func, and after it `after`, also when func fails: the error then goes
	// on to be posted as it would have been. Not protect: that unwinds to
	// here before the error is passed on, and the error of a routine that
	// had been through it was seen to stop sclang (twice, 9 Dec 2026). Here
	// `after` runs where the error is thrown and nothing is unwound.
	*prAlways {arg func, after;
		var thread = thisThread, next = thread.exceptionHandler, result;
		thread.exceptionHandler = {|error|
			thread.exceptionHandler = next;
			after.value;
			thread.handleError(error);
		};
		result = func.value;
		thread.exceptionHandler = next;
		after.value;
		^result
	}

	*prNext {
		if(queue.notEmpty and: { starting.not }, {
			starting = true;
			AppClock.sched(0, {
				var entry;
				starting = false;
				if(current.isNil and: { queue.notEmpty }, {
					entry = queue.removeAt(0);
					this.prRun(entry[0], entry[1], entry[2], entry[5], entry[6]);
				});
				nil
			});
		});
	}

	// the commands still waiting (not the one at work)
	*waiting { ^queue.select{|entry| entry[3].not }.collect{|entry| entry[0] } }

	// drop everything that is waiting; the command at work is not
	// interrupted (nor a load that waits to carry on after its fade)
	*drop {
		var dropped = this.waiting;
		queue = List.newFrom(queue.select{|entry| entry[3] });
		if(dropped.isEmpty, {
			Radicles.say("nothing is waiting");
		}, {
			Radicles.say("dropped: " ++ dropped.join(", "));
		});
		^dropped
	}

	// ---- for the engine ----

	// A function that runs func later as part of this turn, for work that
	// carries on from a call back outside the command's own routines (the
	// server's boot). The turn waits for it.
	*keep {arg func;
		var envir = currentEnvironment, turn = this.mine, token;
		if(turn.isNil, { ^func });
		token = Object.new;
		turn.members.add(token);
		^{|...args|
			this.prAlways({ envir.use({ func.valueArray(args) }) }, { turn.prLeave(token) })
		}
	}

	// A load that goes on to glide or fade says when it has finished
	// building: the turn ends there. A load made of other loads takes a hold
	// first (held = RadTurn.hold), so that theirs do not end the turn
	// early, and gives it back here.
	*hold {
		var turn = this.mine;
		turn !? { turn.holds = turn.holds + 1 };
		^turn
	}

	// give a hold back without ending the turn (a load with no glide)
	*release {arg held;
		var turn = this.mine;
		if(turn.notNil and: { held === turn }, { turn.holds = (turn.holds - 1).max(0) });
	}

	*built {arg held;
		var turn = this.mine;
		if(turn.notNil, {
			if(held === turn, { turn.holds = (turn.holds - 1).max(0) });
			if(turn.holds == 0, { turn.prEnd });
		});
	}

	// A load that fades out before it builds gives its turn up for the
	// fade (pause) and waits for a turn again before building (resume, in
	// the same routine). Ahead of commands typed meanwhile.
	// (Not inside a line of several commands, which holds its turn: there
	// the turn stays through the fade.)
	*pause {
		this.mine !? {|turn| if(turn.holds == 0, { turn.prEnd }) };
	}

	*resume {arg what;
		var envir = currentEnvironment, routine = thisThread, cond, adopt, index;
		//(still in a turn: its own, kept through the fade, or the one another
		//part of the same line has taken already)
		this.mine !? {|turn| turn.members.add(routine); ^this };
		if(envir.isKindOf(RadSourceEnvir).not or: { envir[\radTurn].isNil }, { ^this });
		adopt = {
			envir.put(\radTurn, current);
			current.members.add(routine);
		};
		if(this.prFree, {
			current = super.new.prInit(what);
			current.opening = false;
			current.prWatch;
			adopt.value;
			^this
		});
		cond = Condition(false);
		index = queue.detectIndex{|entry| entry[3].not } ? queue.size;
		queue.insert(index, [what.asString, { adopt.value; cond.test = true; cond.signal }, envir[\radSource], true, routine]);
		this.prNext;
		cond.wait;
	}

	// a routine that was stopped from outside never reaches its end (nor
	// takes the turn it was waiting for after its fade)
	*stopped {arg routine;
		if(routine.isNil, { ^this });
		//(select and reject on a List give an Array, and add on an Array does
		//not always change it: commands typed after this were lost)
		queue = List.newFrom(queue.reject{|entry| entry[4] === routine });
		current !? { current.prLeave(routine) };
	}

	*left {arg routine;
		current !? { current.prLeave(routine) };
	}

	// ---- one turn ----

	prInit {arg argWhat;
		what = argWhat.asString;
		members = IdentitySet.new;
		started = Main.elapsedTime;
	}

	prLeave {arg member;
		if(members.includes(member), {
			members.remove(member);
			this.prCheck;
		});
	}

	prCheck {
		if(this === current and: { opening.not } and: { members.isEmpty }, { this.prEnd });
	}

	prEnd {
		if(this === current, {
			current = nil;
			RadTurn.prNext;
		});
	}

	// nothing has happened for the time a wait is given: say so, and let
	// the next command start (what the turn was doing is not undone)
	prWatch {
		SystemClock.sched(Radicles.waitAllowance, {
			var allowance, idle;
			if(this === RadTurn.current, {
				allowance = Radicles.waitAllowance;
				idle = Radicles.idleSince(started);
				//(a server that is still booting is not a turn that has stalled)
				if(idle >= allowance and: { (Radicles.server ? Server.default).serverBooting.not }, {
					{
						if(this === RadTurn.current, {
							Radicles.problem(what ++ " did not finish (nothing happened for "
								++ allowance.round(0.1) ++ " seconds): the next command can start");
							this.prEnd;
						});
					}.defer;
					nil
				}, {
					(allowance - idle).max(0.05)
				})
			}, { nil })
		});
	}
}

+ Function {
	// fork, counted into the turn of the command that is running (if any):
	// the turn waits for the routine to end
	radfork {arg clock, quant, stackSize;
		var turn = RadTurn.mine, func = this, routine, body;
		if(turn.isNil, { ^this.fork(clock, quant, stackSize) });
		body = { RadTurn.prAlways(func, { turn.prLeave(routine); RadTurn.left(routine) }) };
		routine = if(stackSize.isNil, { Routine(body) }, { Routine(body, stackSize) });
		turn.members.add(routine);
		^routine.play(clock, quant)
	}

	// The same for work that is typed with a command that does not take
	// turns but builds something (a modulator put on with vol t 1 sin):
	// inside a turn it joins it; outside it takes a turn of its own, and
	// waits for the one at work.
	radturn {arg clock;
		var func = this;
		if(RadTurn.mine.notNil, { ^func.radfork(clock) });
		RadTurn.take(RadTurn.typed ? "a modulator", { func.radfork(clock) });
	}
}
