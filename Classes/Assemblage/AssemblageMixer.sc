// Assemblage: mixer controls: volume, pan, trim, sends, mute, solo, record-arm, space, track inputs and outputs.
// Part of the Assemblage class: the class and its variables are in Assemblage.sc.

+ Assemblage {
	updateMixInfo {
		mixTrackNames = this.sortTrackNames(trackNames);
		mixTrackNdefs = mixTrackNames.collect({|item| Ndef(item.asSymbol) });
		sysChans = mixTrackNdefs.collect({|item| item.numChannels});
		/*this.getInputs(\track).collect{|item| item.numChannels}
		.do{|item, index|
		sysChans[index] = item;
		};*/
		mixTrackNames.do{|item|
			var spatialType;
			spatialType = space.flop[1][space.flop[0].indexOf(("space" ++
				item.asString.capitalise).asSymbol)];
			/*if([\pan4, \pan6].includes(spatialType).not, {
				sysPan = sysPan.add(0);
			}, {sysPan = sysPan.add(1)
			});*/
		};

		sysChans[mixTrackNdefs.size-1] = Ndef(("space" ++
			mixTrackNames.last.asString.capitalise).asSymbol).numChannels;
	}

	// 5b: each strip has a record, by its name, of what no Ndef holds: solo,
	// record arm and the output to the master (\master, or '' for none). It
	// is made with the strip's name in addTrack and removed with it in
	// removeTrack, so nothing kept by place has to move. Mute is the Ndef's.
	prNewStripRecord {arg name;
		^if(name.asSymbol == \master, { (solo: 0, rec: 1) }, { (solo: 0, rec: 0, output: \master) });
	}

	// a value of a strip's record, by the strip's name (nil if there is none)
	stripAt {arg name, key;
		^(strips ? ()).at(name.asSymbol) !? {|record| record[key] }
	}

	// set a value of a strip's record (a strip that is not there: nothing)
	prStripPut {arg name, key, value;
		(strips ? ()).at(name.asSymbol) !? {|record| record[key] = value };
	}

	// The lists the mixer kept by place before 5b, worked out from the
	// records in mixer order for what still reads them (the mixer window,
	// the old save and load): nil until the mixer has its order.
	prRecordsInOrder {arg names, key, default=0;
		^names !? { names.collect{|name| this.stripAt(name, key) ? default } }
	}

	soloStates { ^this.prRecordsInOrder(mixTrackNames, \solo) }

	recStates { ^this.prRecordsInOrder(mixTrackNames, \rec) }

	// one shorter than the strips, as before: the master has no output
	outputSettings { ^this.prRecordsInOrder(mixTrackNames !? { mixTrackNames.drop(-1) }, \output, \master) }

	// mute is read from the strip's Ndef, which owns it
	muteStates {
		^mixTrackNames !? { mixTrackNames.collect{|name| this.prMuteAt(name) } }
	}

	// a strip's mute, read from its Ndef: 0 or 1 only, whatever the control
	// holds (it could be mapped from the IDE)
	prMuteAt {arg name;
		^if(Ndef(name.asSymbol).nodeMap.at(\mute) == 1, { 1 }, { 0 })
	}

	// the old load sets the record arms as a list in mixer order (nil: the
	// defaults, as recording took them). A load tells what it changed, as
	// setRec does, so the mixer window shows it without being rebuilt.
	recStates_ {arg states;
		(mixTrackNames ? []).do{|name, index|
			this.prStripLoad(name, \rec, if(states.isNil, {
				this.prNewStripRecord(name)[\rec] }, { states[index] ? 0 }));
		};
	}

	// a load sets a value of a strip's record: its dependants are told if
	// it changed (changed(\strip, name, key), as the commands tell)
	prStripLoad {arg name, key, value;
		if(this.stripAt(name, key) != value, {
			this.prStripPut(name, key, value);
			this.changed(\strip, name.asSymbol, key);
		});
	}

	// ---- 5b piece 4: sends are in the strip's record, by bus ----
	// track1: (solo: 0, rec: 0, output: \master,
	//          sends: (bus1: (mod: nil, since: 1), bus3: (mod: aModulator, since: 4, modSince: 5)))
	// A send is found by the sender's name and the bus's name. `mod` is the
	// send's modulator (its Ndef), nil when it has none. `since` counts the
	// sends as they are made: a bus's senders, in the order they joined, are
	// the places that name their controls on the bus's input (vol1, vol2 ...)
	// until those are named by sender (piece 7). Nothing is kept by place, so
	// nothing has to move when a send or a strip goes. `sends` is not there
	// when the strip sends nowhere. A bus's own record also says that its
	// send input (busIn1) has been made: sendIn.

	// a strip's send to a bus (its Event), nil if there is none. `record`:
	// the record to read instead of the strip's (a strip being removed)
	prSendAt {arg name, bus, record;
		record = record ?? { (strips ? ()).at(name.asSymbol) };
		^record !? { record[\sends] } !? {|sends| sends[bus.asSymbol] }
	}

	// a strip starts to send to a bus: true if it did not before (a strip
	// that is not there: false, and nothing is kept)
	prSendAdd {arg name, bus;
		var record = (strips ? ()).at(name.asSymbol);
		if(record.isNil or: { this.prSendAt(name, bus).notNil }, { ^false });
		record[\sends] = record[\sends] ?? { () };
		sendCount = sendCount + 1;
		record[\sends][bus.asSymbol] = (mod: nil, since: sendCount);
		^true
	}

	// the send leaves the record. A modulator it still has (the send was
	// taken off by another way than `snd ... 0`, which takes the modulator
	// off first: the window's send menu, the old load, a bus removed) stays
	// on the strip's record in leftMods ([[since, modulator, bus], ...]), so
	// it is cleared with the strip, as before
	prSendRemove {arg name, bus, record;
		var send;
		record = record ?? { (strips ? ()).at(name.asSymbol) };
		record !? { record[\sends] } !? {|sends|
			send = sends.removeAt(bus.asSymbol);
			if(send.notNil and: { send[\mod].notNil }, {
				record[\leftMods] = (record[\leftMods] ? []) ++ [[send[\modSince], send[\mod], bus.asSymbol]] });
			if(sends.isEmpty, { record.removeAt(\sends) });
		};
	}

	// a send's modulator (nil: it has none now), with a count of its own, so
	// a strip's send modulators are known in the order they were made.
	// keep (only when a command modulates a send that is modulated already,
	// modSend): the one replaced stays in leftMods, cleared with the strip,
	// as before. Otherwise (a modulator taken off; a preset's modulator)
	// nothing is kept for this send: what leftMods has for its bus goes too.
	// A send that is not there: only that.
	prSendMod {arg name, bus, modNdef, keep=false;
		var record = (strips ? ()).at(name.asSymbol), send = this.prSendAt(name, bus);
		if(keep.not and: { record.notNil } and: { record[\leftMods].notNil }, {
			record[\leftMods] = record[\leftMods].reject{|item| item[2] == bus.asSymbol };
			if(record[\leftMods].isEmpty, { record.removeAt(\leftMods) });
		});
		if(send.notNil, {
			if(keep and: { modNdef.notNil } and: { send[\mod].notNil } and: { send[\mod] !== modNdef }, {
				record[\leftMods] = (record[\leftMods] ? []) ++ [[send[\modSince], send[\mod], bus.asSymbol]] });
			send[\mod] = modNdef;
			if(modNdef.isNil, { send.removeAt(\modSince) }, {
				sendCount = sendCount + 1;
				send[\modSince] = sendCount;
			});
		});
	}

	// a modulator that was taken off is in no strip's leftMods
	prLeftModForget {arg name, modNdef;
		var record = (strips ? ()).at(name.asSymbol);
		if(record.notNil and: { record[\leftMods].notNil } and: { modNdef.notNil }, {
			record[\leftMods] = record[\leftMods].reject{|item| item[1] === modNdef };
			if(record[\leftMods].isEmpty, { record.removeAt(\leftMods) });
		});
	}

	// a modulator taken off and cleared (ModMap.unmap, whatever called it:
	// `unmod mod 1`, a loose modulator cleared): no strip's record keeps it,
	// neither as a send's modulator nor in leftMods. A modulator made later
	// can take its name (mod1 when none is left), and removing the strip
	// cleared that one (review of piece 4).
	prModGone {arg modNdef;
		if(modNdef.notNil, {
			(strips ? ()).keysValuesDo{|name, record|
				(record[\sends] ? ()).do{|send|
					if(send[\mod] === modNdef, { send[\mod] = nil; send.removeAt(\modSince) });
				};
				this.prLeftModForget(name, modNdef);
			};
		});
	}

	// no strip sends to this bus any more (the bus is gone)
	prSendsForget {arg bus;
		(strips ? ()).keysValuesDo{|name| this.prSendRemove(name, bus) };
	}

	// the strips that send to a bus, by name, in the order they joined.
	// `extra`: [name, record] of a strip being removed, counted in
	prSenders {arg bus, extra;
		var found = [];
		(strips ? ()).keysValuesDo{|name|
			this.prSendAt(name, bus) !? {|send| found = found.add([send[\since], name]) } };
		extra !? { this.prSendAt(extra[0], bus, extra[1]) !? {|send|
			found = found.add([send[\since], extra[0].asSymbol]) } };
		^found.sort{|a, b| a[0] < b[0] }.collect{|item| item[1] }
	}

	// the numbers of the buses a strip sends to, in bus order: its send
	// slots (slot 2 is the second of these; the note's question 2)
	prSendBuses {arg name, record;
		record = record ?? { (strips ? ()).at(name.asSymbol) };
		^((record !? { record[\sends] }) ? ()).keys.asArray
		.collect{|bus| bus.asString.divNumStr[1] }.sort
	}

	// the bus (its name) of a strip's send slot, nil if the slot is empty
	prSlotBus {arg name, slot;
		^if(slot.isNil or: { slot < 1 }, { nil }, {
			this.prSendBuses(name)[slot - 1] !? {|num| ("bus" ++ num).asSymbol } })
	}

	// The list the mixer kept before piece 4, worked out from the records
	// for what still reads it (the mixer window, the old save and load, the
	// document's sends, Radicles.prKeysOf): one place per bus number, each
	// [the bus's send input, its senders' Ndefs in order], or [nil, nil]
	// for a bus nothing sends to; nil until a bus has been made.
	busArr {
		if(sendPlaces == 0, { ^nil });
		^Array.fill(sendPlaces, {|index|
			var bus = ("bus" ++ (index + 1)).asSymbol, tag = this.stripAt(bus, \sendIn), senders;
			if(tag.isNil, { [nil, nil] }, {
				senders = this.prSenders(bus);
				[tag, if(senders.isEmpty, { nil }, { senders.collect{|name| Ndef(name) } })] })
		})
	}

	setTrackIn {arg trackNum=1, inIndex=0;
		var label, mixTrackIndex;
		mixTrackIndex = mixTrackNames.indexOfEqual( (\track ++ trackNum).asSymbol );
		label = this.inputLablesFunc(mixTrackIndex, mixTrackNames);
		if(mixTrackIndex.notNil, {
			this.labelsToInFunc([\track, trackNum], label[0][inIndex]);
			this.mixWinBool({
				setInputMenu.(mixTrackIndex, inIndex);
			});
		}, {
			"Track not found".radwarn;
		});
	}

	getTrackInMenu {arg trackNum=1;
		var mixTrackIndex;
		mixTrackIndex = mixTrackNames.indexOfEqual( (\track ++ trackNum).asSymbol );
		if(mixTrackIndex.notNil, {
			this.inputLablesFunc(mixTrackIndex, mixTrackNames)[0].radpost;
		}, {
			"Track not found".radwarn;
		});
	}

	getTrackInIndex {arg trackNum=1;
		var mixTrackIndex;
		mixTrackIndex = mixTrackNames.indexOfEqual( (\track ++ trackNum).asSymbol );
		if(mixTrackIndex.notNil, {
			this.inputLablesFunc(mixTrackIndex, mixTrackNames)[1].radpost;
		}, {
			"Track not found".radwarn;
		});
	}

	getTrackInItem {arg trackNum=1;
		var mixTrackIndex, label;
		mixTrackIndex = mixTrackNames.indexOfEqual( (\track ++ trackNum).asSymbol );
		if(mixTrackIndex.notNil, {
			label = this.inputLablesFunc(mixTrackIndex, mixTrackNames);
			label[0][label[1]].radpost;
		}, {
			"Track not found".radwarn;
		});
	}

	outputMasterFunc {var thisOutArr;
		thisOutArr = [];
		this.outputSettings.do{|it, ind|
			if(it == 'master', {
				thisOutArr = thisOutArr.add(
					Ndef(("space" ++ mixTrackNames[ind].asString.capitalise).asSymbol);
				);
			});
		};
		if(thisOutArr.notEmpty, {
			this.input(thisOutArr, \master);
		}, {
			"Ndef('inMaster').source = nil".radcode;
		});
	}

	setTrackOut {arg trackType=\track, trackNum=1, inIndex=0, bool=true;
		var mixTrackIndex, label;
		mixTrackIndex = mixTrackNames.indexOfEqual( (trackType ++ trackNum).asSymbol );
		if(inIndex == 0, {
			label = '';
		}, {
			label = 'master';
			inIndex = 1;
		});
		if(mixTrackIndex.notNil, {
			this.prStripPut(mixTrackNames[mixTrackIndex], \output, label);
			if(bool, {
				this.outputMasterFunc;
			});
			this.mixWinBool({
				setOutputMenu.(mixTrackIndex, inIndex);
			});
		}, {
			"Track not found".radwarn;
		});
	}

	getTrackOutIndex {arg trackType=\track, trackNum=1;
		var mixTrackIndex, outIndex;
		mixTrackIndex = mixTrackNames.indexOfEqual( (trackType ++ trackNum).asSymbol );
		if(mixTrackIndex.notNil, {
			if(this.outputSettings[mixTrackIndex] == '', {
				outIndex = 0;
			}, {
				outIndex = 1;
			});
			outIndex.postln;
		}, {
			"Track not found".radwarn;
		});
	}

	getTrackOutItem {arg trackType=\track, trackNum=1;
		var mixTrackIndex, outItem;
		mixTrackIndex = mixTrackNames.indexOfEqual( (trackType ++ trackNum).asSymbol );
		if(mixTrackIndex.notNil, {
			this.outputSettings[mixTrackIndex].cs.postln;
		}, {
			"Track not found".radwarn;
		});
	}

	setVolume {arg trackType, trackNum, val, lag, db=true;
		var trackIndex, value;
		if(db.not, {
			value = val.ampdb;
		}, {
			value = val;
		});
		if(trackType == \master, {
			trackIndex = mixTrackNames.indexOf(trackType.asSymbol);
		}, {
			trackIndex = mixTrackNames.indexOf((trackType ++ trackNum).asSymbol);
		});
		if(trackIndex.notNil, {
			//vol typed during a whole-track fade-out stops that load
			RadUnit.volumeSetDuringLoad(trackType, trackNum);
			//over lag seconds when one is given (for this move only), else
			//over the strip's own time (vollag)
			(mixTrackNdefs[trackIndex].cs ++ ".set(" ++ this.volumeArgs(mixTrackNdefs[trackIndex],
				value, lag ?? { this.stripControl(mixTrackNdefs[trackIndex], \lagTime) }) ++ ");").radcode(\radpostcont);
			this.mixWinBool({
				setVolSlider.(trackIndex, value); //slider always shows dB
			});
		}, {
			"Track not found".radwarn;
		});
	}

	// the time a strip's own value moves over when none is given, and the
	// time of the short smooth move a new strip starts with
	*shortLag { ^0.05 }

	// a control of a strip's Ndef as it stands (its default when never set)
	// (the two times, lagTime and ramp, both start at the short default)
	stripControl {arg ndef, key;
		^ndef.nodeMap.at(key) ? Assemblage.shortLag
	}

	// the arguments that move a strip's volume to value over time seconds:
	// the time is sent only when the strip's last move had another, so the
	// usual line stays set('volume', x). Typed values pass the strip's own
	// time or the one typed; the window's fader and mapped controls pass
	// Radicles.ctlLag. Not with a value the strip already has: a new time
	// without a new value makes the ramp overshoot (see addTrack).
	volumeArgs {arg ndef, value, time;
		^this.rampArgs(ndef, \volume, value, time)
	}

	// the same for any control that moves by a ramp: a strip's trim (rampKey
	// 'ramp' on its input) and a send's level (volN with rampN on the bus's
	// input)
	rampArgs {arg ndef, key, value, time, rampKey=\ramp;
		^key.cs ++ ", " ++ value ++ if(this.stripControl(ndef, rampKey) != time and: { ndef.nodeMap.at(key) != value },
			{ ", " ++ rampKey.cs ++ ", " ++ time }, { "" })
	}

	// the control that holds the ramp's time for a mixer control, or nil when
	// the control does not move by a ramp: 'ramp' for a strip's volume and
	// trim, rampN for a send's volN
	*rampKey {arg ndef, key;
		var name = key.asString, rampKey;
		rampKey = case
		//an effect's or a block's parameter that can travel (whatever its name)
		{ Assemblage.lagParams(ndef).includes(key) } { (name ++ "Ramp").asSymbol }
		{ key == \volume or: { key == \trim } } { \ramp }
		{ name.size > 3 and: { name.beginsWith("vol") } and: { name.drop(3).every(_.isDecDigit) } } {
			("ramp" ++ name.drop(3)).asSymbol }
		//a panner's control x: xRamp
		{ ndef.key.asString.beginsWith("space") } { (name ++ "Ramp").asSymbol };
		^if(rampKey.notNil and: { ndef.controlKeys.includes(rampKey) }, { rampKey }, { nil })
	}

	// the control that holds the time for typed values of a mixer control
	// (vollag, trimlag, sndlag, panlag), or nil
	*lagKey {arg ndef, key;
		var name = key.asString, lagKey;
		lagKey = case
		{ key == \volume or: { key == \trim } } { \lagTime }
		{ name.size > 3 and: { name.beginsWith("vol") } and: { name.drop(3).every(_.isDecDigit) } } {
			("lag" ++ name.drop(3)).asSymbol }
		{ ndef.key.asString.beginsWith("space") } { (name ++ "Lag").asSymbol };
		^if(lagKey.notNil and: { ndef.controlKeys.includes(lagKey) }, { lagKey }, { nil })
	}

	setVolumeLag {arg trackType=\track, trackNum=1, lag=0;
		var ndefCS, symString;
		if(trackType == \master, {
			symString = trackType;
		}, {
			symString = (trackType ++ trackNum);
		});
		ndefCS = ("Ndef(" ++  symString.asSymbol.cs ++
			").set('lagTime', " ++ lag ++ ");");
		ndefCS.radcode(\radpostcont);
	}

	// mixlag: the time for typed values of every control of every strip, and
	// of every send
	setMixLag {arg lag=0;
		mixTrackNames.do{|name|
			var arr = name.asString.divNumStr, type, num;
			type = arr[0].asSymbol;
			num = arr[1] ? 1;
			this.setVolumeLag(type, num, lag);
			this.setTrimLag(type, num, lag);
			this.setPanLag(type, num, lag);
		};
		(this.busArr ? []).do{|item|
			var lags;
			if(item.notNil and: { item[0].notNil }, {
				lags = (item[1] ? []).asArray.collect{|member, index|
					("lag" ++ (index + 1)).asSymbol.cs ++ ", " ++ lag };
				if(lags.notEmpty, {
					("Ndef(" ++ item[0].cs ++ ").set(" ++ lags.join(", ") ++ ");").radcode(\radpostcont);
				});
			});
		};
	}

	sendsFunc {|trackLb, thisKey|
		var thisSpec, selArg, lagArg, thisNdefVal, thisFunc, thisSpecVal, getBusInNum, busArr;
		if(thisKey.notNil, {
			busArr = this.busArr;
			thisNdefVal = Ndef(thisKey).getKeysValues;
			getBusInNum = (busArr.flop[1][busArr.flop[0].indexOf(thisKey)].collect{|keyVal|
				keyVal.key}.indexOf(trackLb) + 1);
			selArg = ("vol" ++ getBusInNum).asSymbol;
			lagArg = ("lag" ++ getBusInNum).asSymbol;
			//over time seconds when one is given (for this move only), else
			//over the send's own time (sndlag)
			thisFunc = {|vol, time|
				("Ndef(" ++ thisKey.cs ++ ").set(" ++ this.rampArgs(Ndef(thisKey), selArg, vol,
					time ?? { this.stripControl(Ndef(thisKey), lagArg) }, ("ramp" ++ getBusInNum).asSymbol)
					++ ");").radcode(\radpostcont);
			};
		});
		^thisFunc;
	}

	// 5b piece 5: one path, window or no window. The engine makes, moves or
	// clears the send itself; `bus` and `removeBus` tell what changed
	// (changed(\strip, name, \sends)) and the mixer window shows it. The
	// window's send menu calls this method as a command does.
	// dirMaster: true (a send to a bus: the strip's output goes to the
	// master if it was off), false (sndry: the output goes off), nil (the
	// send menu: the output is left as it is, as the menu always did)
	setSend {arg trackType=\track, trackNum=1, slotNum=1, busNum=1, val= -inf,
		dirMaster=true, presetMode=false;
		var trackIndex, funcThis, slotBus;
		//a send to a bus that does not exist (e.g. snd t 1 1 -6, where -6 is read
		//as the bus number) used to throw an error and leave an Ndef 'inBus-6'
		if(busNum != 0 and: { mixTrackNames.includes(("bus" ++ busNum).asSymbol).not }, {
			("Bus " ++ busNum ++ " not found").radwarn;
			^this;
		});
		trackIndex = mixTrackNames.indexOf((trackType.asString ++ trackNum).asSymbol);
		if(trackIndex.notNil, {
			if(busNum == 0, {
				//clearing: remove the bus this send slot uses
				slotBus = this.sendSlotBus(trackType, trackNum, slotNum);
				if(slotBus.isNil, {
					"No send in this slot".radwarn;
				}, {
					funcThis = { this.removeBus(trackNum, slotBus, trackType) };
					//a modulated send: its modulation is taken off first, and the
					//send only when that is done. Taken off later, its unmap set
					//vol1 to -inf after another sender had moved up to vol1.
					if(this.findSndModNdef(trackType, trackNum, slotNum).notNil, {
						this.unmodSend(trackType, trackNum, slotNum, -inf, funcThis);
					}, funcThis);
				});
			}, {
				//(a preset sets the level itself, after, and then tells)
				this.bus(trackNum, busNum, val, trackType, setVal: presetMode.not, tell: presetMode.not);
			});
			if(presetMode.not, {
				case
				{ dirMaster == true } {
					if(this.outputSettings[trackIndex] == '', {
						this.setTrackOut(trackType, trackNum, 1);
					});
				}
				{ dirMaster == false } {
					if(this.outputSettings[trackIndex] == 'master', {
						this.setTrackOut(trackType, trackNum, 0);
					});
				};
			});
		}, {
			"Track not found".radwarn;
		});
	}

	//busNum: the bus the slot sends to, when the caller knows it; otherwise it
	//is looked up from the slot (it used to take the slot number for the bus
	//number, so snd t 3 1 3 -12 with the mixer open left the level at -inf)
	setSendKnob {arg trackType=\track, trackNum=1, slotNum=1, val=0, lagTime, db=true, busNum;
		var trackIndex, value, thisResult, thisKey, thisBusKey, busArr;
		busNum = busNum ?? { this.sendSlotBus(trackType, trackNum, slotNum) } ? slotNum;
		busArr = this.busArr ? [];
		if(db.not, {
			value = val.ampdb;
		}, {
			value = val;
		});
		thisKey = (trackType.asString ++ trackNum).asSymbol;
		trackIndex = mixTrackNames.indexOf(thisKey);
		if(trackIndex.notNil, {
			thisBusKey = (\busIn ++ busNum).asSymbol;
			if(busArr.flop[0].select({|item| item.notNil}).includes(thisBusKey), {
				if(busArr.flop[1][busArr.flop[0].indexOf(thisBusKey)].includes(
					Ndef((trackType ++ trackNum).asSymbol);
				), {
					thisResult = this.sendsFunc((trackType.asString ++ trackNum).asSymbol,
						("busIn" ++ busNum).asSymbol);
					if(thisResult.notNil, {
						thisResult.(value, lagTime);
					});
					this.mixWinBool({
						setKnobIns.(trackIndex, (slotNum-1), val);
					});
				}, {
					/*"No buses in this track".radwarn;*/
				});
			}, {
				/*"This bus doesn't exist in this track".radwarn;*/
			});
		});
	}

	// a send's own time for typed values (sndlag): lagN on the bus's input
	setSendVolLag {arg trackType=\track, trackNum=1, busNum=1, lag=0;
		var thisBusKey = ("busIn" ++ busNum).asSymbol, index;
		index = (this.busArr ? []).detect{|item| item[0] == thisBusKey } !? {|item| item[1] ? [] }
		!? {|members| members.indexOf(Ndef((trackType.asString ++ trackNum).asSymbol)) };
		if(index.notNil, {
			("Ndef(" ++ thisBusKey.cs ++ ").set(" ++ ("lag" ++ (index + 1)).asSymbol.cs ++ ", " ++ lag ++ ");")
			.radcode(\radpostcont);
		}, {
			"Wrong track or bus".radwarn;
		});
	}

	// the same by send slot, as sndset names a send
	setSendLag {arg trackType=\track, trackNum=1, slotNum=1, lag=0;
		var busNum = this.sendSlotBus(trackType, trackNum, slotNum);
		if(busNum.notNil, {
			this.setSendVolLag(trackType, trackNum, busNum, lag);
		}, {
			"No send in this slot".radwarn;
		});
	}

	spaceTag {arg trackType=\track, trackNum=1;
		^("space" ++ if(trackType.asSymbol == \master, { "Master" },
			{ trackType.asString.capitalise ++ trackNum })).asSymbol
	}

	// the panner's own controls, in their places (not its time controls)
	panKeys {arg trackType=\track, trackNum=1;
		var keys = Ndef(this.spaceTag(trackType, trackNum)).getKeysValues.collect(_[0]);
		^keys.reject{|key| Assemblage.timeControl(keys, key) }
	}

	// panlag: the time for typed values of every control of the panner, or
	// of the one numbered panNum
	setPanLag {arg trackType=\track, trackNum=1, lag=0, panNum;
		var tag = this.spaceTag(trackType, trackNum), keys, lagKeys;
		keys = this.panKeys(trackType, trackNum);
		if(panNum.notNil, { keys = [keys[panNum-1]].reject(_.isNil) });
		lagKeys = keys.collect{|key| Assemblage.lagKey(Ndef(tag), key) }.reject(_.isNil);
		if(lagKeys.isEmpty, {
			//a panner with no timed control (split) is passed over, unless
			//one control was asked for
			if(panNum.notNil, { "No pan control number % to give a time to".format(panNum).radwarn });
		}, {
			("Ndef(" ++ tag.cs ++ ").set(" ++ lagKeys.collect{|key| key.cs ++ ", " ++ lag }.join(", ") ++ ");").radcode;
		});
	}

	// a typed pan value: a steady move over lag seconds when one is given
	// (for this move only), else over the control's own time (panlag)
	setPan {arg trackType=\track, trackNum=1, val=0, panNum=1, lag;
		var tag = this.spaceTag(trackType, trackNum), ndefCS, trackKey, key, rampKey, spec;
		key = this.panKeys(trackType, trackNum)[panNum-1];
		if(key.isNil, { ^"No pan control number %".format(panNum).radwarn });
		//a value outside the control's range is not set (pan t 1 2 0.5 used
		//to mean control number 2: it now means the value 2 over 0.5 s)
		spec = this.getSpec(tag, key) !? {|it| it.asSpec };
		if(spec.notNil and: { val.isNumber } and: {
			val < min(spec.clipLo, spec.clipHi) or: { val > max(spec.clipLo, spec.clipHi) } }, {
			^"% is outside %'s range (% to %)".format(val, key, spec.clipLo, spec.clipHi).radwarn });
		rampKey = Assemblage.rampKey(Ndef(tag), key);
		ndefCS = "Ndef(" ++ tag.cs ++ ").set(" ++ if(rampKey.notNil, {
			this.rampArgs(Ndef(tag), key, val,
				lag ?? { this.stripControl(Ndef(tag), Assemblage.lagKey(Ndef(tag), key)) }, rampKey)
		}, { key.cs ++ ", " ++ val }) ++ ");";
		ndefCS.radcode;
		this.mixWinBool({
			if(trackType.asSymbol == \master, {
				trackKey = \master;
			}, {
				trackKey = (trackType ++ trackNum).asSymbol;
			});
			setPanKnob.(mixTrackNames.indexOfEqual(trackKey), val, panNum-1);
		});
	}

	// a pan control by its name (panx, width, elevation, ...)
	setPanKey {arg trackType=\track, trackNum=1, name, val=0, lag;
		var keys = this.panKeys(trackType, trackNum), index;
		index = keys.indexOf(name);
		if(index.isNil, {
			("% has no pan control called %".format(
				if(trackType.asSymbol == \master, { "master" }, { trackType.asString ++ trackNum }),
				name)).radwarn;
		}, {
			this.setPan(trackType, trackNum, val, index + 1, lag);
		});
	}

	setTrim {arg trackType=\track, trackNum=1, val=0, lag;
		var tag, ndefCS, trackKey, symString;
		if(trackType == \master, {
			symString = trackType.asString.capitalise;
		}, {
			symString = trackType.asString.capitalise ++ trackNum;
		});
		tag = ("in" ++ symString).asSymbol;
		//over lag seconds when one is given (for this move only), else over
		//the strip's own time (trimlag)
		ndefCS = "Ndef(" ++ tag.cs ++ ").set(" ++ this.rampArgs(Ndef(tag), \trim, val,
			lag ?? { this.stripControl(Ndef(tag), \lagTime) }) ++ ");";
		ndefCS.radcode;
		this.mixWinBool({
			if(trackType == \master, {
				trackKey = trackType.asSymbol;
			}, {
				trackKey = (trackType ++ trackNum).asSymbol;
			});
			setInKnob.(mixTrackNames.indexOfEqual(trackKey), val);
		});
	}

	setTrimLag {arg trackType=\track, trackNum=1, val=0;
		var tag, ndefCS, trackKey, symString;
		if(trackType == \master, {
			symString = trackType.asString.capitalise;
		}, {
			symString = trackType.asString.capitalise ++ trackNum;
		});
		tag = ("in" ++ symString).asSymbol;
		ndefCS = "Ndef(" ++ tag.cs ++ ").set('lagTime', " ++ val ++ ");";
		ndefCS.radcode;
	}

	getMixTrackIndex {arg trackType=\track, num=1;
		var trackInd;
		if(trackType == \master, {
			trackInd = mixTrackNames.indexOf((trackType).asSymbol);
		}, {
			trackInd = mixTrackNames.indexOf((trackType ++ num).asSymbol);
		});
		^trackInd;
	}

	// 5b: mute, solo and rec do the work themselves, window or no window, by
	// one path (the window's buttons call these too, with their own source),
	// then tell what changed: changed(\strip, name, key). The mixer window
	// listens and shows it (AssemblageGUI.sc). Told once per call, as the code
	// is posted once per call.
	setMute {arg trackType=\track, num=1, value=1;
		var name = this.prStripName(trackType, num);
		if(name.notNil, {
			//the Ndef keeps the mute (5b)
			("Ndef(" ++ name.cs ++ ").set('mute', " ++ value ++ ");").radcode;
			this.changed(\strip, name, \mute);
		}, {
			"Track not found".radwarn;
		});
	}

	setRec {arg trackType=\track, num=1, value=1;
		var name = this.prStripName(trackType, num);
		if(name.notNil, {
			this.prStripPut(name, \rec, value);
			this.changed(\strip, name, \rec);
		}, {
			"Track not found".radwarn;
		});
	}

	setSolo {arg trackType=\track, num=1, value=1;
		var name;
		if(trackType != 'master', {
			name = this.prStripName(trackType, num);
			if(name.notNil, {
				this.prStripPut(name, \solo, value);
				this.masterSoloFunc2;
				this.changed(\strip, name, \solo);
			}, {
				"Track not found".radwarn;
			});
		}, {
			"Master track can\'t be soloed".radwarn;
		});
	}

	// The space button has no work behind it yet: without the window this did
	// nothing, and with it, it pressed the button (whose action only posts
	// "space is the place"). Now it does nothing, window or no window.
	setSpace {arg trackType=\track, num=1, value=1;
		if(this.prStripName(trackType, num).isNil, {
			"Track not found".radwarn;
		});
	}

	// the name of a strip in the mixer (\track1, \bus2, \master), nil if there is none
	prStripName {arg trackType=\track, num=1;
		^this.getMixTrackIndex(trackType, num) !? {|index| mixTrackNames[index] }
	}

	masterSoloFunc {arg buttstates;
		var inArr, newCS, startCS, endCS, finalCS, cs;
		cs = Ndef(\inMaster).source.cs;
		startCS = cs.find("([");
		endCS = cs.find("].sum");
		inArr = inputs.flop[1][inputs.flop[0].indexOf(\inMaster);];
		newCS = inArr.collect {|item, index|  "Ndef.ar(" ++ item.key.cs ++
			", " ++ item.numChannels ++ ") * "	++ buttstates[index] };
		newCS = newCS.cs.replace("\"", "");
		finalCS = cs.replace(cs.copyRange(startCS+1,endCS), newCS);
		("Ndef('inMaster').source = " ++ finalCS).radcode;
	}

	masterSoloFunc2 {var newStates, soloStates, outputSettings;
		//(worked out from the strips' records, once)
		soloStates = this.soloStates;
		outputSettings = this.outputSettings;
		soloStates.do({|item, index|
			if(outputSettings[index] == \master, {
				newStates = newStates.add(item);
			});
		});
		if(soloStates.includes(1), {
			if(newStates.includes(1), {
				this.masterSoloFunc((newStates));
				if(Ndef('master').getKeysValues.collect{|item| item == [\off, 1] }.includes(true), {
					{
						Ndef(\master).fadeTime.yield;
						"Ndef('master').set('off', 0)".radcode;
					}.radfork;
				}, {
					Ndef('master').set('off', 0);
				});
			}, {
				"Ndef('master').set('off', 1)".radcode;
			});
		}, {
			this.masterSoloFunc((1!newStates.size););
			if(Ndef('master').getKeysValues.collect{|item| item == [\off, 1] }.includes(true), {
				"Ndef('master').set('off', 0)".radcode;
			});
		});
	}

	restoreSoloStates {arg states;
		var differ;
		//solo states saved in presets (absent in presets saved before Oct 2026)
		if(states.notNil and: { states.size == mixTrackNames.size }, {
			//a load tells what it changed, as setSolo does, once the work is
			//done: the mixer window shows it without being rebuilt
			differ = mixTrackNames.select{|name, index| this.stripAt(name, \solo) != states[index] };
			mixTrackNames.do{|name, index| this.prStripPut(name, \solo, states[index]) };
			this.masterSoloFunc2;
			differ.do{|name| this.changed(\strip, name.asSymbol, \solo) };
		});
	}

	setOutputSettings {arg arr;
		var refreshNdefs;
		arr.do{|item, index|
			var trackArr;
			if(index == (arr.size-1), {refreshNdefs = true }, {refreshNdefs = false });
			trackArr = mixTrackNames[index].asString.divNumStr;
			if(item == 'master', {
				this.setTrackOut(trackArr[0].asSymbol, trackArr[1], 1, refreshNdefs);
			}, {
				this.setTrackOut(trackArr[0].asSymbol, trackArr[1], 0, refreshNdefs);
			});
		};
	}
}
