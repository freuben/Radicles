// Assemblage: modulation of mixer, effect and send arguments, and removing it.
// Part of the Assemblage class: the class and its variables are in Assemblage.sc.

+ Assemblage {
	modFilterTag {arg filterTag, argument, modType=\sin, spec=[-1,1], extraArgs,
		func, mul=1, add=0, min, val, warp, lag;
		var key, argArr, modMap;
		if(argument.isNumber, {
			key = this.getFilterKeys(filterTag, \args)[argument];
		}, {
			key = argument;
		});
		modMap = ModMap.map(Ndef(filterTag), key, modType, spec, extraArgs,
			func, mul, add, min, val, warp, lag);
	}

	modFilterIndex {arg filterIndex, argument, modType=\sin, spec=[-1,1], extraArgs,
		func, mul=1, add=0, min, val, warp, lag;
		var filterTag;
		filterTag = this.getFilterTag(filterIndex);
		this.modFilterTag(filterTag, argument, modType, spec, extraArgs, func,
			mul, add, min, val, warp, lag);
	}

	modFilterIndexCode {arg type, num, slot, argument, modType=\sin, spec=[-1,1],
		extraArgs, func, mul=1, add=0, min, val, warp, lag;
		var filterTag;
		filterTag = this.findFilterTag(type, num, slot);
		this.modFilterTag(filterTag, argument, modType, spec, extraArgs, func,
			mul, add, min, val, warp, lag);
	}

	modFilter {arg filterInfo, argument, modType=\sin, extraArgs,
		mul=1, add=0, min, val, warp, lag;
		var filterTag, specArr, thisSpec, argIndex;
		if(filterInfo.isNumber, {
			filterTag = this.getFilterTag(filterInfo);
		}, {
			filterTag = filterInfo;
		});
		specArr = this.specsOf(filterTag);
		if(argument.isNumber, {
			argIndex = this.getFilterKeys(filterTag, \args)[argument];
		}, {
			argIndex = argument;
		});
		thisSpec = 	specArr[specArr.flop[0].indexOf(argIndex)];
		this.modFilterTag(filterTag, thisSpec[0], modType, thisSpec[1], extraArgs,
			thisSpec[2], mul, add, min, val, warp, lag);
	}

	modFilterCode {arg type, num, slot, argument, modType=\sin, extraArgs,
		mul=1, add=0, min, val, warp, lag;
		var filterTag;
		filterTag = this.findFilterTag(type, num, slot);
		this.modFilter(filterTag, argument, modType, extraArgs,
			mul, add, min, val, warp, lag);
	}

	modFunc {arg ndefKey, argIn, type, extraArgs, func,
		mul=1, add=0, min, val, warp, lag, thisSpec, modifier=\mod;
		var index, keyValues, spec, newArr, specInd;
		if(argIn.isNumber, {
			index = argIn-1;
		}, {
			index = Assemblage.paramKeys(Ndef(ndefKey)).indexOf(argIn)
		});
		if(index.notNil, {
			keyValues = Ndef(ndefKey).getKeysValues.select{|pair|
				Assemblage.paramKeys(Ndef(ndefKey)).includes(pair[0]) }[index];
			if(ndefKey.cs.find("busIn").isNil, {
				spec = [];
				specs.do{|item| spec = (item ++ spec) };
				specInd =	spec.flop[1][spec.flop[0].indexOf(ndefKey);];
				if(specInd.isNil, {
					spec = [-1,1];
				}, {
					if(specInd.notEmpty, {
						spec =specInd.detect({|item| item[0] == keyValues[0] });
						func ?? {if(spec[2].notNil, {func = spec[2] }) };
						spec = spec[1];
						/*spec.postln;*/
						if(spec.includes(\db), {
							spec = spec.copyFromStart(1);
							spec = spec.collect({|item| if(item == -inf, {item = -90}, {item = item});});
							if(modifier == \hid, {
								spec = spec ++ [\db];
							});
						});
					}, {
						spec = [-1,1];
					});
				});
			}, {
				spec = [-90,6];
				if(modifier == \hid, {
					spec = spec ++ [\db];
				});
			});
			if(thisSpec.notNil, {spec = thisSpec});
			if(spec.isNil, {spec = [-1,1] });
			{nodeTime.yield;
				this.refreshFunc;
			}.radfork(AppClock);
			if(modifier == \mod, {
				^ModMap.map(Ndef(ndefKey), keyValues[0], type, spec, extraArgs,
					func, mul, add, min, val, warp, lag);
			}, {
				^HIDMap.map(Ndef(ndefKey), keyValues[0], type, spec, extraArgs,
					func, mul, add, min, val, warp, lag);
			});

		}, {
			"Argument doesn't match synth".radwarn;
		});
	}

	modMix {arg trackType, trackNum, modArg, modType, extraArgs,
		mul=1, add=0, min, val, warp, lag, thisSpec, func, modifier=\mod;
		var typeKey, ndefKey;
		if(trackType == \master, {
			trackNum = "";
		});
		typeKey = trackType.asString;
		case
		{(modArg == \vol).or(modArg == \volume)} {
			ndefKey = (typeKey ++ trackNum); modArg = \volume;
			if(modifier == \hid, {
				//no lag on the control: the strip's ramp smooths it (ctllag)
				func = {|val| val.round(0.1)};
			});
		}
		{modArg == \trim} {ndefKey = (\in ++ typeKey.capitalise ++ trackNum);};

		if(ndefKey.isNil, {ndefKey = (\space ++ typeKey.capitalise ++ trackNum);});

		ndefKey = ndefKey.asSymbol;
		{
			this.modFunc(ndefKey, modArg, modType, extraArgs, func,
				mul, add, min, val, warp, lag, thisSpec, modifier);
			Radicles.sync(server);
			this.refreshFunc;
		}.radturn(AppClock);
	}

	modFx {arg filterNum, modArg, modType, extraArgs,
		mul=1, add=0, min, val, warp, lag, thisSpec, func, modifier=\mod;
		var typeKey, ndefKey;
		this.fxWarn(filterNum, {|ndefKey|
			if(modArg.notNil, {
				{
					this.modFunc(ndefKey, modArg, modType, extraArgs, func,
						mul, add, min, val, warp, lag, thisSpec, modifier);
					Radicles.sync(server);
					this.updateFxWin(ndefKey);
				}.radturn(AppClock);
			}, {
				Assemblage.paramKeys(Ndef(ndefKey)).postln;
			});
		});
	}

	modFxTrack {arg trackType, trackNum, trackSlot, modArg, modType, extraArgs,
		mul=1, add=0, min, val, warp, lag, thisSpec, func, modifier=\mod;
		this.fxTrackWarn(trackType, trackNum, trackSlot, {|ndefKey|
			if(modArg.notNil, {
				{
					this.modFunc(ndefKey, modArg, modType, extraArgs, func,
						mul, add, min, val, warp, lag, thisSpec, modifier);
					Radicles.sync(server);
					this.updateFxWin(ndefKey);
				}.radturn(AppClock);
			}, {
				Assemblage.paramKeys(Ndef(ndefKey)).postln;
			});
		});
	}

	sendSlotBus {arg trackType, trackNum, sendSlot;
		//the bus number used by a track's send slot (slots follow bus order, as in the mixer)
		var busIn;
		busIn = this.prepareModSend(trackType, trackNum, sendSlot)[0];
		^if(busIn.notNil, {busIn.asString.divNumStr[1]}, {nil});
	}

	// [the bus's send input, the sender's level control on it] for a strip's
	// send slot, [nil, nil] when the slot is empty. Read from the strip's
	// record (5b): the slot is the strip's Nth bus in bus order, the
	// control's number the strip's place among that bus's senders.
	prepareModSend {arg trackType, trackNum, sendSlot;
		var trackKey, bus, place, volArg, thisBusIn;
		trackKey = (trackType ++ trackNum).asSymbol;
		bus = this.prSlotBus(trackKey, sendSlot);
		if(bus.notNil, {
			place = this.prSenders(bus).indexOf(trackKey);
			if(place.notNil, {
				thisBusIn = ("busIn" ++ bus.asString.divNumStr[1]).asSymbol;
				volArg = (\vol ++ (place + 1)).asSymbol;
			});
		});
		^[thisBusIn, volArg];
	}

	modSend {arg trackType, trackNum, sendSlot, modType, extraArgs,
		mul=1, add=0, min, val, warp, lag, thisSpec, func, modifier=\mod;
		var trackKey, indArr, busInArr, slotArr, volArg, thisBusIn, modNdef;
		busInArr = this.prepareModSend(trackType, trackNum, sendSlot);
		if(busInArr.includes(nil).not, {
			{
				thisBusIn = busInArr[0];
				volArg = busInArr[1];
				modNdef = this.modFunc(thisBusIn, volArg, modType, extraArgs, func,
					mul, add, min, val, warp, lag, thisSpec, modifier);
				//kept with the send, by its bus (5b): the slot can change
				this.prSendMod((trackType ++ trackNum).asSymbol, this.prBusOfIn(thisBusIn), modNdef, true);
				Radicles.sync(server);
				this.refreshFunc;
			}.radturn(AppClock);
		}, {
			"Track and slot numers don't match active send".radwarn;
		});
	}

	//argument number (from 1) for a number or a name such as \pitchRatio
	modArgNum {arg ndefKey, modArg;
		var index;
		if(modArg.isNil or: {modArg.isInteger}, {^modArg});
		index = Assemblage.paramKeys(Ndef(ndefKey)).indexOf(modArg.asSymbol);
		if(index.isNil, {
			("argument not found: " ++ modArg).radwarn;
			^nil;
		});
		^(index + 1);
	}

	unmodFunc {arg ndefKey, modArg;
		var modifier;
		if(modArg.isInteger, {
			modArg = Assemblage.paramKeys(Ndef(ndefKey))[modArg-1];
		});
		//a match needs the same entry to hold both this Ndef and this argument
		if(ModMap.modNodes.notNil and: {
			ModMap.modNodes.any({|item| (item[1] == Ndef(ndefKey)) and: {item[2] == modArg} })
		}, {
			modifier = \mod;
		});
		if(HIDMap.hidNodes.notNil and: {
			HIDMap.hidNodes.any({|item| (item[1] == Ndef(ndefKey)) and: {item[2] == modArg} })
		}, {
			modifier = \hid;
		});
		^modifier;
	}

	unmodMix {arg trackType, trackNum, modArg, value;
		var typeKey, ndefKey, modifier;
		if(modArg.notNil, {
			{
				{
					if((ModMap.modNodes.notNil).or(HIDMap.hidNodes.notNil), {
						typeKey = trackType.asString;
						case
						{(modArg == \vol).or(modArg == \volume)} {
							ndefKey = (typeKey ++ trackNum); modArg = \volume }
						/*{modArg == \pan} {ndefKey = (\space ++ typeKey.capitalise ++ trackNum);}*/
						{modArg == \trim} {ndefKey = (\in ++ typeKey.capitalise ++ trackNum);};

						if(ndefKey.isNil, {ndefKey = (\space ++ typeKey.capitalise ++ trackNum);});

						ndefKey = ndefKey.asSymbol;
						modifier = this.unmodFunc(ndefKey, modArg);
						case
						{modifier == \mod} {
							value ?? {
								value = ModMap.modNodes.select({|item|
									(item[1] == Ndef(ndefKey) ).and(item[2] == modArg);
								})[0].last;
							};
							ModMap.unmap(Ndef(ndefKey), modArg, value);
						}
						{modifier == \hid} {
							value ?? {
								value = HIDMap.hidNodes.select({|item|
									(item[1] == Ndef(ndefKey) ).and(item[2] == modArg);
								})[0].last;
							};
							HIDMap.unmap(Ndef(ndefKey), modArg, value);
						};
						Radicles.sync(server);
						this.refreshFunc;
					}, {
						"no mod in this argument".radwarn;
					});
				}.radfork(AppClock);
				Radicles.sync(server);
				this.refreshFunc;
			}.radfork(AppClock);
		}, {
			"no mod in this argument".radwarn;
		});
	}

	unmodFx {arg filterNum, modArg, value;
		var modifier;
		this.fxWarn(filterNum, {|ndefKey|
			modArg = this.modArgNum(ndefKey, modArg);
			if(modArg.notNil, {
				{
					if((ModMap.modNodes.notNil).or(HIDMap.hidNodes.notNil), {
						modifier = this.unmodFunc(ndefKey, modArg);
						case
						{modifier == \mod} {
							value ?? {
								value = ModMap.modNodes.select({|item|
									(item[1] == Ndef(ndefKey) ).and(item[2] == Assemblage.paramKeys(Ndef(ndefKey))[modArg-1]);
								})[0].last;
							};
							ModMap.unmap(Ndef(ndefKey), modArg-1, value);
						}
						{modifier == \hid} {
							value ?? {
								value = HIDMap.hidNodes.select({|item|
									(item[1] == Ndef(ndefKey) ).and(item[2] == Assemblage.paramKeys(Ndef(ndefKey))[modArg-1]);
								})[0].last;
							};
							HIDMap.unmap(Ndef(ndefKey), modArg-1, value);
						};
						Radicles.sync(server);
						this.updateFxWin(ndefKey);
					}, {
						"no mod in this argument".radwarn;
					});
				}.radfork(AppClock);
			});
		});
	}

	unmodFxTrack {arg trackType, trackNum, trackSlot, modArg, value, post=true;
		var modifier;
		this.fxTrackWarn(trackType, trackNum, trackSlot, {|ndefKey|
			modArg = this.modArgNum(ndefKey, modArg);
			if(modArg.notNil, {
				{
					if((ModMap.modNodes.notNil).or(HIDMap.hidNodes.notNil), {
						modifier = this.unmodFunc(ndefKey, modArg);
						case
						{modifier == \mod} {
							value ?? {
								value = ModMap.modNodes.select({|item|
									(item[1] == Ndef(ndefKey) ).and(item[2] ==
										Assemblage.paramKeys(Ndef(ndefKey))[modArg-1]);
								})[0].last;
							};
							ModMap.unmap(Ndef(ndefKey), modArg-1, value);
						}
						{modifier == \hid} {
							value ?? {
								value = HIDMap.hidNodes.select({|item|
									(item[1] == Ndef(ndefKey) ).and(item[2] ==
										Assemblage.paramKeys(Ndef(ndefKey))[modArg-1]);
								})[0].last;
							};
							HIDMap.unmap(Ndef(ndefKey), modArg-1, value);
						};
						Radicles.sync(server);
						this.updateFxWin(ndefKey);
					}, {
						"no mod in this argument".radwarn;
					});
				}.radfork(AppClock);
			});
		}, post: post);
	}

	findFxModNdef {arg trackType, trackNum, trackSlot, trackArg;
		var fxTag, findMods, findModArr, modIndex, modKey, modInfo, result;
		fxTag = this.findFilterTag(trackType, trackNum, trackSlot);
		if(fxTag.notNil, {
			modInfo = ModMap.modNodes;
			if(modInfo.notNil, {
				findMods = ModMap.modNodes.flop[1].indicesOfEqual(Ndef(fxTag));
				if(findMods.notNil, {
					findModArr = ModMap.modNodes.atAll(findMods);
					if(trackArg.isSymbol, {
						modIndex = findModArr.flop[2].indexOf(trackArg);
					}, {
						modKey = 	findModArr.flop[1][0].controlKeys[trackArg-1];
						modIndex = findModArr.flop[2].indexOf(modKey);
					});
					if(modIndex.notNil, {
						result = findModArr.flop[0][modIndex];
					}, {
						"key not found".radwarn;
					});
				}, {
					"no modulation in this filter".radwarn;
				});
			}, {
				"no modulation in this filter".radwarn;
			});
		}, {
			"filter doesn't exist".radwarn;
		});
		^result;
	}

	setFxMod {arg trackType, trackNum, trackSlot, trackArg, extraArgs;
		var ndefString;
		ndefString = this.findFxModNdef(trackType, trackNum, trackSlot, trackArg);
		if(ndefString.notNil, {
			(ndefString.cs ++ ".setn" ++ extraArgs.cs.replaceAt("(",0)
				.replaceAt(")", extraArgs.cs.size-1)).radcode;
		});
	}

	getFxMod {arg trackType, trackNum, trackSlot, trackArg;
		var ndefString;
		ndefString = this.findFxModNdef(trackType, trackNum, trackSlot, trackArg);
		if(ndefString.notNil, {
			^ndefString.controlKeysValues;
		});
	}

	findMixModNdef {arg trackType, trackNum, modArg;
		var mixTag, findMods, findModArr, modIndex, modKey, modInfo, result, typeKey, ndefKey;
		typeKey = trackType.asString;
		case
		{(modArg == \vol).or(modArg == \volume)} {
			ndefKey = (typeKey ++ trackNum); modArg = \volume }
		/*{modArg == \pan} {ndefKey = (\space ++ typeKey.capitalise ++ trackNum);}*/
		{modArg == \trim} {ndefKey = (\in ++ typeKey.capitalise ++ trackNum);};

		if(ndefKey.isNil, {ndefKey = (\space ++ typeKey.capitalise ++ trackNum);});

		if(ndefKey.notNil, {
			ndefKey = ndefKey.asSymbol;
			modInfo = ModMap.modNodes;
			if(modInfo.notNil, {
				findMods = ModMap.modNodes.flop[1].indicesOfEqual(Ndef(ndefKey));
				if(findMods.notNil, {
					findModArr = ModMap.modNodes.atAll(findMods);
					if(modArg.isSymbol, {
						modIndex = findModArr.flop[2].indexOf(modArg);
					}, {
						modKey = 	findModArr.flop[1][0].controlKeys[modArg-1];
						modIndex = findModArr.flop[2].indexOf(modKey);
					});
					if(modIndex.notNil, {
						result = findModArr.flop[0][modIndex];
					}, {
						"key not found".radwarn;
					});
				}, {
					"no modulation in this track".radwarn;
				});
			}, {
				"no modulation in this track".radwarn;
			});
		}, {
			"track doesn't exist".radwarn;
		});
		^result;
	}

	setMixMod {arg trackType, trackNum, trackArg, extraArgs;
		var ndefString;
		ndefString = this.findMixModNdef(trackType, trackNum, trackArg);
		if(ndefString.notNil, {
			(ndefString.cs ++ ".setn" ++ extraArgs.cs.replaceAt("(",0)
				.replaceAt(")", extraArgs.cs.size-1)).radcode;
		});
	}

	getMixMod {arg trackType, trackNum, trackArg;
		var ndefString;
		ndefString = this.findMixModNdef(trackType, trackNum, trackArg);
		if(ndefString.notNil, {
			^ndefString.controlKeysValues;
		});
	}

	// the name of the bus of a send input: \busIn2 -> \bus2
	prBusOfIn {arg busIn;
		^("bus" ++ busIn.asString.divNumStr[1]).asSymbol
	}

	// the modulator of the send in a strip's slot, nil if the slot is empty
	// or the send has none. The send is found by the bus the slot means now,
	// and its modulator is kept with it (5b): it was kept by the slot number
	// it was made on, and lost when an earlier send was cleared.
	findSndModNdef {arg trackType, trackNum, trackSlot;
		var name = (trackType ++ trackNum).asSymbol, bus = this.prSlotBus(name, trackSlot);
		^bus !? { this.prSendAt(name, bus) } !? {|send| send[\mod] }
	}

	setSndMod {arg trackType, trackNum, trackSlot, extraArgs;
		var ndefString;
		ndefString = this.findSndModNdef(trackType, trackNum, trackSlot);
		if(ndefString.notNil, {
			(ndefString.cs ++ ".setn" ++ extraArgs.cs.replaceAt("(",0)
				.replaceAt(")", extraArgs.cs.size-1)).radcode;
		}, {
			this.prNoSndMod(trackType, trackNum, trackSlot);
		});
	}

	getSndMod {arg trackType, trackNum, trackSlot;
		var ndefString;
		ndefString = this.findSndModNdef(trackType, trackNum, trackSlot);
		if(ndefString.notNil, {
			^ndefString.controlKeysValues;
		}, {
			//(the command posts nothing more)
			this.prNoSndMod(trackType, trackNum, trackSlot);
			^nil
		});
	}

	// modsndset where there is no modulator says why (it was an error;
	// Federico, 11 Dec 2026): the slot has no send, or its send has no modulator
	prNoSndMod {arg trackType, trackNum, trackSlot;
		if(this.prSlotBus((trackType ++ trackNum).asSymbol, trackSlot).isNil, {
			"No send in this slot".radwarn;
		}, {
			"No modulator on this send".radwarn;
		});
	}

	//a send's modulator made or taken off elsewhere (track presets, step 4):
	//keep the send's record, which clearing a send reads, up to date
	prAddModSend {arg trackType, trackNum, sendSlot, modNdef;
		var name = (trackType ++ trackNum).asSymbol;
		this.prSlotBus(name, sendSlot) !? {|bus| this.prSendMod(name, bus, modNdef) };
	}

	prForgetModSend {arg trackType, trackNum, sendSlot;
		this.prAddModSend(trackType, trackNum, sendSlot, nil);
	}

	// action: called when the modulation is off (on every path), so a caller
	// can go on after it (setSend clears the send only then)
	unmodSend {arg trackType, trackNum, sendSlot, value, action;
		var trackKey, indArr, busInArr, slotArr, volArg, thisBusIn, modifier, modNdef;
		busInArr = this.prepareModSend(trackType, trackNum, sendSlot);
		//(the send's modulator now: the send may be gone when the routine runs)
		modNdef = this.findSndModNdef(trackType, trackNum, sendSlot);
		if(busInArr.includes(nil).not, {
			{
				thisBusIn = busInArr[0];
				volArg = busInArr[1];
				if((ModMap.modNodes.notNil).or(HIDMap.hidNodes.notNil), {
					modifier = this.unmodFunc(thisBusIn, volArg);
					case
					{modifier == \mod} {
						value ?? {
							value = ModMap.modNodes.select({|item|
								(item[1] == Ndef(thisBusIn) ).and(item[2] == volArg);
							})[0].last;
						};
						ModMap.unmap(Ndef(thisBusIn), volArg, value);
					}
					{modifier == \hid} {
						value ?? {
							value = HIDMap.hidNodes.select({|item|
								(item[1] == Ndef(thisBusIn) ).and(item[2] == volArg);
							})[0].last;
						};
						HIDMap.unmap(Ndef(thisBusIn), volArg, value);
					};
					//(by the send's bus, 5b: the slot may mean another send by now)
					this.prSendMod((trackType ++ trackNum).asSymbol, this.prBusOfIn(thisBusIn), nil);
					this.prLeftModForget((trackType ++ trackNum).asSymbol, modNdef);
					Radicles.sync(server);
					this.refreshFunc;
				});
				action.();
			}.radfork(AppClock);
		}, {
			"Track and slot numers don't match active send".radwarn;
			action.();
		});
	}

	prepModTrackNdefs {arg trackType=\track, trackNum=1;
		var thisInfoArr, thisIndexArr, thisModNodes, result;
		thisModNodes = ModMap.modNodes;
		if(thisModNodes.notNil, {
			thisInfoArr = thisModNodes.flop[1].collect{|item|
				var thisString;
				thisString = item.key.asString;
				if(thisString.find("filter").isNil, {
					thisString.divNumStr;
				}, {
					thisString.split($_);
				});
			};
			thisInfoArr.do{|item, index|
				if((item[0].toLower.find(trackType.asString).notNil).and(
					item[1].interpret == trackNum), {
					thisIndexArr = thisIndexArr.add(index);
				});
			};
			result = thisModNodes.flop[0].atAll(thisIndexArr);
		});
		^result;
	}

	// the modulators of a strip's sends (their Ndefs) in the order they were
	// made, those of sends taken off without their modulator among them
	prepModSendNdefs {arg trackType=\track, trackNum=1;
		var name = (trackType ++ trackNum).asSymbol, found;
		found = (this.stripAt(name, \leftMods) ? []).copy;
		this.prSendBuses(name).do{|num|
			var send = this.prSendAt(name, ("bus" ++ num).asSymbol);
			if(send[\mod].notNil, { found = found.add([send[\modSince], send[\mod]]) });
		};
		^found.sort{|a, b| (a[0] ? 0) < (b[0] ? 0) }.collect{|item| item[1] }
	}

	clearModTrackNdefs {arg trackType=\track, trackNum=1;
		var ndefArr, sendNdefs, name = (trackType ++ trackNum).asSymbol;
		sendNdefs = this.prepModSendNdefs(trackType, trackNum);
		ndefArr = (this.prepModTrackNdefs(trackType, trackNum) ++
			sendNdefs);
		ndefArr.do{|item|
			(item.cs ++ ".clear(" ++ fadeTime.cs ++ ");").radcode;
		};
		this.prSendBuses(name).do{|num| this.prSendMod(name, ("bus" ++ num).asSymbol, nil) };
		this.prStripPut(name, \leftMods, nil);
	}

	ndefModClear {arg ndefKey;
		var modArr, keyArr, activeMods;
		{
			modArr = ModMap.modNodes;
			if(modArr.notNil, {
				if(modArr.notEmpty, {
					keyArr = this.convFilterTag(ndefKey);
					activeMods = ModMap.modNodes.select({|item| item[1].key == ndefKey });
					if(activeMods.notNil, {
						activeMods.flop[2].do{|item|
							this.unmodFxTrack(keyArr[0], keyArr[1], keyArr[2], item, nil, false);
						};
						Radicles.sync(server);
						ModMap.clearLooseMods;
					});
				});
			});
		}.radfork;
	}
}
