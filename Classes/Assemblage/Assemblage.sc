Assemblage : Radicles {var <tracks, <specs, <inputs,
	<trackCount=1, <busCount=1, <space, <masterNdefs, <>masterSynth,
	<trackNames, <>masterInput, <filters, <filterBuff , <>mixerWin,
	<setVolSlider, <mixTrackNames, <>systemChanNum, <mixTrackNdefs, <basicFont,
	<sysChans, <sysPan, <setKnobIns, <setPanKnob, <strips,
	<filtersWindow, <scrollPoint, <winRefresh=false, <fxsNum,
	recBStoreArr, <>mastOutArr, <screenBounds, <mastOutWin, <oiIns, <oiOuts,
	<>recInputArr, <winDirRec, <muteButArr, <recButArr, <soloButArr, <spaceButArr,
	<recordingButton, <recordingValBut, <setOutputMenu, <setInputMenu,
	<trackDataArr, <trackBufferArr, <setInKnob, <>updateFreq=10,
	<sourceWindows, srcWinTracks, srcButtonArr, srcMenuWindow, <bypassed, morphs,
	stripViews, stripListener, sendPlaces=0, sendCount=0;
	classvar specPaths, <>specPathSteps = 30, unitTimesFound, <unitTouched;

	// stripList (a session's load, step 6 piece 5): the strips by name, in
	// the mixer's order, each [type, number, channels, spaceType]
	// ([\track, 3, 1, \pan2]), instead of trackNum tracks and busNum buses
	// numbered from 1: a session keeps its strips' names, gaps included
	// (track1, track3). The mixer is then made without playing its master:
	// the load plays it when everything is built.
	*new {arg trackNum=1, busNum=0, chanNum=1, spaceType, memSize, action, stripList;
		^super.new.initAssemblage(trackNum, busNum, chanNum, spaceType, memSize, action, stripList);
	}

	initAssemblage {arg trackNum=1, busNum=0, chanNum=2, spaceType, memSize, action, stripList;
		var chanMaster, chanTrack, chanBus, spaceMaster, spaceTrack, spaceBus, inArr;
		RadUnit.syncAll(this); //document (step 1): a new mixer starts with no effects
		//(the boot calls back outside the command: the command's turn waits
		//for it, RadTurn.keep)
		server.waitForBoot(RadTurn.keep({
			{
				//the volume moves as a steady fader move (see addTrack)
				masterSynth = {arg volume=0, lagTime=0.05, mute=0, off=0, ramp=0.05;
					(\in * (VarLag.kr((volume.dbamp / 6.dbamp).sqrt, ramp.max(ControlDur.ir), warp: \lin).squared * 6.dbamp)
						*mute.linlin(0,1,1,0).lag(0.1)
						*off.linlin(0,1,1,0)
				)};
				if(chanNum.isArray.not, {
					chanMaster = chanNum;
					chanTrack = chanNum;
					chanBus = chanNum;
					systemChanNum = chanNum;
				}, {
					chanTrack = chanNum[0];
					chanBus = chanNum[1];
					if(chanNum[2].isNil, {
						chanMaster = 2;
					}, {
						chanMaster = chanNum[2];
					});
					systemChanNum = chanNum[2];
				});
				if(spaceType.isArray.not, {
					spaceMaster = spaceType;
					spaceTrack = spaceType;
					spaceBus = spaceType;
				}, {
					spaceTrack = spaceType[0];
					spaceBus = spaceType[1];
					spaceMaster = spaceType[2];
				});
				this.addTrack(\master, chanMaster.max(2), spaceMaster, masterSynth);
				if(stripList.notNil, {
					stripList.do{|strip|
						this.addTrack(strip[0], strip[2] ? 1, strip[3], nil, nil, strip[1]);
					};
					//(the next track or bus added takes the number after the highest)
					trackCount = this.updateTrackCount(\track);
					busCount = this.updateTrackCount(\bus);
				}, {
				if(trackNum != 0, {
					this.addTracks(trackNum, \track, chanTrack, spaceTrack);
				});
				if(busNum != 0, {
					this.addTracks(busNum, \bus, chanBus, spaceBus);
				});
				});
				tracks.do{|item|
					this.autoRoute(item);
				};
				Radicles.sync(server);
				this.inputMaster;
				Radicles.sync(server);
				this.play(stripList.isNil);
				this.updateMixInfo;
				RadUnit.syncStrips(this); //document (step 3): the strips
				oiIns = Ndef(\spaceMaster).numChannels;
				/*oiOuts = Ndef(\spaceMaster).numChannels;*/
				oiOuts = server.options.numOutputBusChannels;
				basicFont = Font("Monaco", 8);
				Radicles.sync(server);
				action.(trackNum, chanNum);
			}.radfork
		}));
		screenBounds = Window.screenBounds.bounds;
	}

	get {arg trackType = \track;
		^tracks.select{|item|
			item[item.size-2][0].asString.find(trackType.asString).notNil; };
	}

	getMaster {
		^this.get(\master)[0];
	}

	getBuses {
		^this.get(\bus);
	}

	getTracks {
		^this.get(\track);
	}

	// monitor false: the limiter only; the master is played later (a
	// session's load plays it when everything is built)
	play {arg monitor = true;
		{
			"Ndef('spaceMaster')[1] = \\filter -> {arg in; (in).clip2};".radcode;
			Radicles.sync(server);
			if(monitor, { "Ndef('spaceMaster').play;".radcode });
		}.radfork;
	}

	inputMaster {var masterInput;
		masterInput = this.sortTrackNames(trackNames)
		.select({|item| item != \master }).collect({|item|
			Ndef(("space" ++ item.asString.capitalise).asSymbol) });
		this.input(masterInput, \master);
	}

	findSpaceType {arg chanNum=1;
		var spaceType;
		spaceType = chanNum.spaceType;
		^spaceType;
	}

	spaceTypeToChanOut {arg spaceType=1;
		var chanNum;
		if(spaceType == \dir, {
			chanNum = systemChanNum;
		}, {
			chanNum = spaceType.spaceToChans;
		});
		^chanNum;
	}

	// number (a session's load): the strip's number, instead of the next one
	addTrack {arg type=\track, chanNum=1, spaceType, trackSynth, unused, number;
		var trackInTag, trackTag, spaceTag, ndefCS, ndefCS1, ndefCS2, trackInSynth,
		spaceSynth, trackInSpecs, spaceSpecs, trackSpecs, thisTrackInfo;
		if([\track, \bus, \master].includes(type), {
			spaceType ?? {spaceType = this.findSpaceType(chanNum);};
			if(chanNum > 2, {
			if(type == \master, {spaceType = \dir;});
			});
			//the trim moves evenly in dB over 'ramp' seconds; 'lagTime' is the
			//strip's own time for typed values (trimlag). See the volume below.
			trackInSynth = {arg trim=0, lagTime=0.05, ramp=0.05;
				(\in * VarLag.kr(trim, ramp.max(ControlDur.ir), warp: \lin).dbamp )};
			trackInSpecs = [ ['trim', [-23, 23] ], ['lagTime', [0, 10] ] ];
			//the volume moves as a steady fader move (mixer ramps, Nov 2026): the
			//dB value becomes a fader position (the volume spec's scale: amplitude
			//is the position squared, the bottom is silence), the position moves
			//evenly over 'ramp' seconds, and is squared again. 'ramp' is the time
			//of the move under way, sent with the value when it differs
			//(Assemblage:volumeArgs); 'lagTime' is the strip's own time for typed
			//values (vollag). The linear VarLag, not its default form or an
			//EnvGen: those miss a value that arrives one control block after
			//another and flatten a modulator. The time is never below one
			//control block (VarLag divides by it), and it must not change on a
			//running synth without a new value: VarLag then overshoots.
			trackSynth ?? {trackSynth = {arg volume=0, lagTime=0.05, mute=0, solo=1, ramp=0.05;
				(\in * (VarLag.kr((volume.dbamp / 6.dbamp).sqrt, ramp.max(ControlDur.ir), warp: \lin).squared * 6.dbamp)
					*mute.linlin(0,1,1,0).lag(0.1)*solo.lag(0.1) )} };
			trackSpecs = [ ['volume', [-inf, 6, \db, 0, -inf, " dB" ] ], ['lagTime', [0, 10] ],
				['mute', [0, 1] ], ['solo', [0,1] ] ];
			spaceSpecs = SpecFile.read(\space, spaceType);
			spaceSynth = Assemblage.rampSpace(SynthFile.read(\space, spaceType), spaceSpecs);

			case
			{type == \track} {
				if(number.notNil, { trackCount = number.asInteger });
				trackTag = (type.asString ++ trackCount).asSymbol;
				trackCount = trackCount + 1;
			}
			{type == \bus} {
				if(number.notNil, { busCount = number.asInteger });
				trackTag = (type.asString ++ busCount).asSymbol;
				busCount = busCount + 1;
				//busArr, worked out from the records, has a place more
				//(a place for every bus number up to this one)
				sendPlaces = if(number.notNil, { max(sendPlaces, number.asInteger) }, { sendPlaces + 1 });
			}
			{type == \master} {
				trackTag = (type.asString).asSymbol;
			};

			trackInTag = ("in" ++ trackTag.asString.capitalise).asSymbol;
			ndefCS = "Ndef.ar(" ++ trackInTag.cs ++ ", ";
			ndefCS = (ndefCS ++ chanNum.cs ++ ");");
			ndefCS.radcode;
			ndefCS = ("Ndef(" ++ trackInTag.cs ++ ").fadeTime = " ++ fadeTime.cs ++ ";");
			ndefCS.radcode;
			ndefCS = ("Ndef(" ++ trackInTag.cs ++ ").set('trim', 0);");
			ndefCS.radcode;
			Radicles.sync(server);
			ndefCS1 = "Ndef.ar(" ++ trackTag.cs ++ ", ";
			ndefCS1 = (ndefCS1 ++ chanNum.cs ++ ");");
			ndefCS1.radcode;
			ndefCS2 = ("Ndef(" ++ trackTag.cs ++ ").fadeTime = " ++ fadeTime.cs ++ ";");
			ndefCS2.radcode;
			Radicles.sync(server);
			spaceTag = ("space" ++ trackTag.asString.capitalise).asSymbol;
			ndefCS1 = "Ndef.ar(" ++ spaceTag.cs ++ ", ";
			ndefCS1 = (ndefCS1 ++ this.spaceTypeToChanOut(spaceType).cs ++ ");");
			ndefCS1.radcode;
			ndefCS2 = ("Ndef(" ++ spaceTag.cs ++ ").fadeTime = " ++ fadeTime.cs ++ ";");
			ndefCS2.radcode;
			Radicles.sync(server);
			//made after mixlag N: the strip's times for typed values start at N
			if(Radicles.mixLag != Assemblage.shortLag, {
				("Ndef(" ++ trackInTag.cs ++ ").set('lagTime', " ++ Radicles.mixLag ++ ");").radcode;
				("Ndef(" ++ trackTag.cs ++ ").set('lagTime', " ++ Radicles.mixLag ++ ");").radcode;
				if(spaceSynth.isKindOf(Function), {
					var names = spaceSynth.def.argNames ? [], lagKeys;
					lagKeys = names.select{|name| name.asString.endsWith("Lag") and: {
						Assemblage.timeControl(names, name) } };
					if(lagKeys.notEmpty, {
						("Ndef(" ++ spaceTag.cs ++ ").set(" ++ lagKeys.collect{|key|
							key.cs ++ ", " ++ Radicles.mixLag }.join(", ") ++ ");").radcode;
					});
				});
			});
			thisTrackInfo = [[trackInTag, trackInSynth], [trackTag, trackSynth],
				[spaceTag, spaceSynth] ];
			tracks = tracks.add([[trackInTag, trackInSynth], [trackTag, trackSynth],
				[spaceTag, spaceSynth] ]);
			specs = specs.add([ [trackInTag, trackInSpecs], [trackTag, trackSpecs],
				[spaceTag, spaceSpecs] ]);
			masterNdefs = masterNdefs.add([Ndef(trackInTag), Ndef(trackTag),
				Ndef(spaceTag)]);
			trackNames = trackNames.add(trackTag);
			//the strip's record, made with its name (5b): what no Ndef holds
			strips = strips ?? { IdentityDictionary.new };
			strips[trackTag] = this.prNewStripRecord(trackTag);
			space = space.add([spaceTag, spaceType]);
			^thisTrackInfo;
		}, {
			"Track type not found".radwarn;
		});
	}

	addTracks {arg number, type=\track, chanNum, spaceType, trackSynth;
		var thisChan, thisDest;
		if(chanNum.isArray, {
			number.do{|index|
				this.addTrack(type, chanNum[index], spaceType, trackSynth);
			};
		}, {
			number.do{
				this.addTrack(type, chanNum, spaceType, trackSynth);
			};
		});
	}

	addAlltracks {arg arr;
		arr.do{|item|
			this.addTrack(item);
		}
	}

	autoRoute {arg trackInfo, action;
		var newArr, ndefArr, ndefCS, synthArr, intArr, thisSynthFunc;
		{
			//a bypassed effect is left out of the chain (AssemblageBypass)
			newArr = this.activeStages(trackInfo).reverse;
			ndefArr = newArr.flop[0];
			synthArr = newArr.flop[1];
			(newArr.size-1).do{|index|
				var synthFunc, dest;
				dest = Ndef(ndefArr[index+1]);
				if(synthArr[index].isFunction, {
					if(synthArr[index].isArray, {
						thisSynthFunc = synthArr[index];
						synthFunc = thisSynthFunc[0].filterFunc([dest] ++
							thisSynthFunc.copyRange(1, thisSynthFunc.size-1); );
					}, {
						synthFunc = synthArr[index].filterFunc(dest);
					});
					//the stage's code is made when it is run, not here: it
					//carries the stage's values, and one typed while the
					//stages before it were being rebuilt was put back to
					//what it had been (a vol typed while an effect was made)
					ndefCS = { this.ndefPrepare(Ndef(ndefArr[index]), synthFunc) };
				}, {
					synthArr[index].radpost;
				});
				intArr = intArr.add(ndefCS);
			};
			intArr.reverse.do{|item| item.value.radcode; Radicles.sync(server) };
			action.();
		}.radfork;
	}

	autoAddTrack {arg type=\track, chanNum, spaceType, trackSynth, trackSpecs, action;
		var trackInfo;
		{
			//the new strip's record (solo, rec, output) is made with its name
			//in addTrack: nothing kept by place has to move
			chanNum ?? {chanNum = systemChanNum};
			trackInfo = this.addTrack(type, chanNum, spaceType, trackSynth, trackSpecs);
			//mixTrackNames as the window would make it (the window and the
			//lists worked out from the records read strips in this order)
			this.updateMixInfo;
			Radicles.sync(server);
			this.autoRoute(trackInfo);
			Radicles.sync(server);
			//to the master by each strip's output (inputMaster would connect every
			//strip, also one set to no output, and solo then failed on the extra input)
			this.outputMasterFunc;
			Radicles.sync(server);
			RadUnit.syncStrips(this); //document (step 3): the new strip
			{this.refreshFunc}.defer;
			Radicles.sync(server);
			action.(trackInfo);
		}.radfork;
	}

	updateTrackCount {arg trackType=\track; var countArr, result;
		if(trackNames.notNil, {
			countArr = trackNames.select({|item|
				item.asString.find(trackType.asString).notNil }).collect{|it|
				it.asString.divNumStr[1] };
			if(countArr.maxItem.notNil, {
				result = (countArr.maxItem) + 1;
			}, {
				result = 1;
			});
		}, {
			result = 1;
		});
		^result;
	}

	removeTrack {arg trackType=\track, trackNum=1, action={};
		var trackString, inTrack, realTrack, spaceTrack, record, cond;

		//a track or bus that isn't there: say so and do nothing (it posted
		//three clear lines for Ndefs that didn't exist, then failed)
		if(trackType != \master and: {
			(mixTrackNames ? []).includes((trackType ++ trackNum).asSymbol).not }, {
			(trackType.asString.capitalise ++ " " ++ trackNum ++ " not found").radwarn;
			action.();
			^this
		});

		if(trackType != \master, {
			{
				trackString = (trackType ++ trackNum).asString;
				inTrack = ("in" ++ trackString.capitalise).asSymbol;
				realTrack = trackString.asSymbol;
				spaceTrack = ("space" ++ trackString.capitalise).asSymbol;

				//morphs running on the strip stop first
				RadUnit.prStopStripMorphs(trackType, trackNum, this);
				//wait until its effects are really gone (it only synced before)
				cond = Condition(false);
				this.removeTrackFilters(trackType, trackNum, false, true,
					{ cond.test = true; cond.signal }, false);
				Radicles.await(cond, "removing the strip's effects");
				Radicles.sync(server);
				//a track's source goes with it (18 Nov 2026)
				if(trackType == \track, { this.prRemoveTrackSource(trackNum) });

				("Ndef(" ++ inTrack.cs ++ ").clear(" ++ Ndef(inTrack).fadeTime ++ ");").radcode;
				("Ndef(" ++ realTrack.cs ++ ").clear(" ++ Ndef(realTrack).fadeTime ++ ");").radcode;
				("Ndef(" ++ spaceTrack.cs ++ ").clear(" ++ Ndef(spaceTrack).fadeTime ++ ");").radcode;

				this.clearModTrackNdefs(trackType, trackNum);

				tracks.remove(tracks.detect{|item| item.flat.includes(realTrack); });
				specs.remove(specs.detect{|item| item.flat.includes(inTrack); });
				masterNdefs.remove(masterNdefs.detect{|item|
					item.flat.collect({|item| item.key}).includes(realTrack) };);
				space.remove(space.detect{|item| item.flat.includes(spaceTrack);});
				trackNames.remove(realTrack);
				mixTrackNames.remove(realTrack);
				mixTrackNdefs.remove(mixTrackNdefs.detect{|item| item == Ndef(realTrack)};);
				//the record goes with the name (5b). Its sends are taken off
				//below, from the record as it was
				record = strips.removeAt(realTrack);
				this.outputMasterFunc;

				//a bus: the strips that send to it, in their order
				if(trackType == \bus, {
					this.prSenders(realTrack).collect{|name| name.asString.divNumStr }.do{|it|
						this.removeBus(it[1], trackNum, it[0].asSymbol, true);
						Radicles.sync(server);
					};
				});

				//the buses the strip itself sends to, in bus order
				this.prSendBuses(realTrack, record).do{|item|
					this.removeBus(trackNum, item, trackType, false, record);
					Radicles.sync(server);
				};
				//(no record keeps a send to a bus that is gone)
				if(trackType == \bus, { this.prSendsForget(realTrack) });

				if(trackType == \track, {
					trackCount = this.updateTrackCount(trackType);
				}, {
					busCount = this.updateTrackCount(trackType);
				});
				RadUnit.syncStrips(this); //document (step 3): the strip is gone
				//refresh win if open
				this.mixWinBool({
					nodeTime.yield;
					{this.refreshMixGUI;}.defer;
				});
				action.();
			}.radfork;

		}, {
			"You can\'t remove the master track".radwarn;
		});
	}

	// A panner from the library with a ramp on each of its controls (mixer
	// ramps, Nov 2026): every control moves evenly over its own xRamp seconds,
	// and xLag is its time for typed values (panlag), as 'ramp' and 'lagTime'
	// are for a strip's volume. The panner's own function is kept whole and
	// called with the ramped values; its controls keep their places, the
	// times come after them. Not a control whose spec rounds its value (the
	// 'split' panner's output number).
	*rampSpace {arg func, specs;
		var names, defaults, keys, args, values;
		if(func.isKindOf(Function).not, { ^func });
		names = func.def.argNames ? [];
		defaults = func.def.prototypeFrame ? [];
		//already wrapped
		if(names.any{|name| this.timeControl(names, name) }, { ^func });
		keys = names.select{|name|
			(specs ? []).detect{|spec| spec[0] == name }.notNil and: {
				(specs ? []).detect{|spec| spec[0] == name }.any(_.isKindOf(Function)).not } };
		if(keys.isEmpty, { ^func });
		args = names.collect{|name, index| name ++ " = " ++ defaults[index].cs }
		++ keys.collect{|key| key ++ "Lag = " ++ this.shortLag ++ ", " ++ key ++ "Ramp = " ++ this.shortLag };
		values = names.collect{|name| if(keys.includes(name), {
			"VarLag.kr(" ++ name ++ ", " ++ name ++ "Ramp.max(ControlDur.ir), warp: \\lin)" }, { name.asString }) };
		^("{arg " ++ args.join(", ") ++ ";\n\t" ++ func.cs ++ ".value(" ++ values.join(", ") ++ ") }").interpret
	}

	// An effect's or a block's function with a ramp on each parameter that can
	// travel: one whose spec is a range (with or without a scale, or with a
	// function that gives a path: specPath). Not a parameter with no spec, a
	// spec with real steps, or a default that is not a number. The ramps are built in and off: each
	// parameter x gets xLag (its time for typed values; 0 is off) and xRamp
	// (the time of the move under way), both 0, and at 0 the value passes
	// through as it is. The library function is kept whole and called with the
	// ramped values; its controls keep their places, the times come after
	// them. A move follows the spec's scale: even in value for a linear one,
	// even in pitch for an exponential one, the fader's law for a dB one.
	// (docs/design/lags-blocks-effects.md)
	*rampUnit {arg func, specs;
		var names, defaults, keys, args, values, byName;
		if(func.isKindOf(Function).not, { ^func });
		names = func.def.argNames ? [];
		defaults = func.def.prototypeFrame ? [];
		//already wrapped
		if(names.any{|name| this.timeControl(names, name) }, { ^func });
		if((func.def.sourceCode ? "").contains("Assemblage.unitTimes("), { ^func });
		keys = names.select{|name, index|
			this.rampableSpec((specs ? []).detect{|spec| spec.isArray and: { spec[0] == name } })
			and: { defaults[index].isNumber }
			and: { names.includes((name ++ "Lag").asSymbol).not }
			and: { names.includes((name ++ "Ramp").asSymbol).not } };
		if(keys.isEmpty, { ^func });
		//a function takes 255 arguments at most: a unit whose parameters and
		//time controls together would be more has its time controls made by
		//name inside the function (unitTimes), not as arguments
		byName = (names.size + (keys.size * 2)) > 255;
		args = names.collect{|name, index| name ++ " = " ++ defaults[index].cs }
		++ if(byName, { [] }, { keys.collect{|key| key ++ "Lag = 0, " ++ key ++ "Ramp = 0" } });
		values = names.collect{|name| if(keys.includes(name), {
			var spec = specs.detect{|spec| spec.isArray and: { spec[0] == name } };
			this.rampCode(name, spec[1], spec.detect(_.isKindOf(Function)), byName) }, { name.asString }) };
		^("{arg " ++ args.join(", ") ++ ";\n\t"
			++ if(byName, { "Assemblage.unitTimes(" ++ keys.cs ++ ");\n\t" }, { "" })
			++ func.cs ++ ".value(" ++ values.join(",\n\t\t") ++ ") }").interpret
		?? { "the ramps could not be added to this function; it is used as it is".radwarn; func }
	}

	// true for a library spec ([name, [min, max, scale, step ...], function])
	// whose parameter can travel
	*rampableSpec {arg spec;
		var range;
		if(spec.isNil, { ^false });
		range = spec[1];
		if(range.isArray.not or: { range.size < 2 }, { ^false });
		if(range[0].isNumber.not or: { range[1].isNumber.not }, { ^false });
		if(range[3].isNumber and: { range[3] != 0 }, { ^false });
		//a function: when it gives a path along the range (specPath)
		spec.detect(_.isKindOf(Function)) !? {|func| ^this.specPath(range, func).notNil };
		^true
	}

	// The path a parameter whose spec has a function travels: places along
	// the spec's range (0 to 1, on the spec's own scale) and the function's
	// value at each, or nil when the parameter cannot travel. Worked out from
	// the function itself, so the library files say nothing more:
	// - rounding makes the function a staircase. Fewer than 30 steps across
	//   the range are real steps (a switch, a bus number): nil, the value
	//   jumps. 30 or more are rounding for the display (pch's 0.4 of a
	//   semitone): the path goes through the middle of each step, so a move
	//   is smooth;
	// - the function must go steadily up or steadily down, so that a value
	//   has one place on the range.
	// - when every step is a whole number (bits, a ratio rounded to 1) the
	//   steps are the values themselves, not rounding for the display: the
	//   path also gives the size of a step (its third item, nil otherwise),
	//   and a move goes through the whole numbers one after the other, as the
	//   slider would (8 Dec 2026).
	// (docs/design/lags-blocks-effects.md, decision 2)
	*specPath {arg range, func;
		var key, spec, places, values, steps, nodes, pick, signs, whole;
		if(func.def.sourceCode.isNil, { ^nil });
		key = (range.cs ++ func.def.sourceCode ++ this.specPathSteps).asSymbol;
		specPaths = specPaths ?? { IdentityDictionary.new };
		//(false: worked out before, and it cannot travel)
		if(specPaths.includesKey(key), { ^if(specPaths[key] == false, { nil }, { specPaths[key] }) });
		spec = try { range.asSpec };
		if(spec.isKindOf(ControlSpec).not, { specPaths[key] = false; ^nil });
		places = (0..2048) / 2048;
		values = try { places.collect{|place| func.value(spec.map(place)) } };
		//(a function that failed is not remembered: it may work the next time)
		if(values.isNil, { ^nil });
		specPaths[key] = false;
		if(values.any{|value| value.isNumber.not or: { value.isNaN } or: { value.abs == inf } }, { ^nil });
		//the steps: runs of one value, each with the place of its middle
		//(the ends of the range for the first and the last)
		steps = [];
		values.do{|value, index|
			if(steps.notEmpty and: { steps.last[1] == value }, { steps.last[2] = index }, {
				steps = steps.add([index, value, index]) }) };
		if(steps.size < this.specPathSteps, { ^nil });
		//steadily up or steadily down, at every step
		signs = steps.collect(_[1]).differentiate.drop(1).sign;
		if(signs.every(_ == 1).not and: { signs.every(_ == -1).not }, { ^nil });
		//whole numbers all the way: the size of a step (worked out from every
		//step, before the path is thinned to 65 points)
		if(steps.every{|step| step[1].frac == 0 }, {
			whole = steps.collect(_[1]).differentiate.drop(1).abs.asInteger.reduce(\gcd) });
		nodes = steps.collect{|step, index|
			[case { index == 0 } { 0.0 } { index == (steps.size - 1) } { 1.0 } { (step[0] + step[2]) / 2 / 2048 }, step[1]] };
		//at most 65 points
		if(nodes.size > 65, {
			pick = (0..64).collect{|index| (index * (nodes.size - 1) / 64).round.asInteger };
			nodes = pick.collect{|index| nodes[index] } });
		specPaths[key] = nodes.flop ++ [whole];
		^specPaths[key]
	}

	// A parameter whose spec has a function, ramped along the spec's range
	// (called from the code rampUnit makes, as the effect or block is built).
	// The value's place on the range is found on the path, the ramp runs
	// between places, and the path gives the value back. While nothing moves
	// the value is passed as it is. A path of whole numbers gives whole
	// numbers on the way too.
	*specRamp {arg value, ramp, range, func;
		var path = this.specPath(range, func), places, values, sign, place, moved, out;
		if(path.isNil, { ^value });
		places = path[0]; values = path[1];
		sign = (values.last - values.first).sign;
		place = IEnvGen.kr(Env(places, (values * sign).differentiate.drop(1)), (value * sign) - (values.first * sign));
		moved = VarLag.kr(place, ramp.max(ControlDur.ir), warp: \lin);
		out = IEnvGen.kr(Env(values, places.differentiate.drop(1)), moved);
		path[2] !? {|step| out = (out - values.first).round(step) + values.first };
		^Select.kr((ramp > 0) * ((moved absdif: place) > 0), [value, out])
	}

	// the time controls of a unit with too many parameters for them to be
	// arguments (called from the code rampUnit makes, as the unit is built):
	// xLag and xRamp for each parameter, at 0
	*unitTimes {arg keys;
		keys.do{|key|
			NamedControl.kr((key ++ "Lag").asSymbol, 0);
			NamedControl.kr((key ++ "Ramp").asSymbol, 0) };
	}

	// the code of one ramped parameter, on its spec's scale
	*rampCode {arg name, range, func, byName = false;
		var ramp = if(byName, { "\\" ++ name ++ "Ramp.kr(0)" }, { name ++ "Ramp" });
		var time = ramp ++ ".max(ControlDur.ir)", warp = range[2], lo, hi;
		warp = if(warp.isKindOf(Symbol) or: { warp.isString }, { warp.asSymbol }, { \lin });
		^case
		//a function in the spec: along the spec's range, the function applied on the way
		{ func.notNil } {
			"Assemblage.specRamp(" ++ name ++ ", " ++ ramp ++ ", " ++ range.cs ++ ", " ++ func.def.sourceCode ++ ")" }
		//even in pitch: the ramp runs on the logarithm
		{ warp == \exp and: { range[0] > 0 } and: { range[1] > 0 } } {
			"Select.kr(" ++ ramp ++ " > 0, [" ++ name ++ ", VarLag.kr(" ++ name
			++ ".max(1e-9).log, " ++ time ++ ", warp: \\lin).exp])" }
		//the fader's law, as the mixer's volume
		{ warp == \db and: { range[1] != inf } and: { range[0] < range[1] } } {
			lo = range[0].dbamp; hi = range[1].dbamp;
			"Select.kr(" ++ ramp ++ " > 0, [" ++ name ++ ", (VarLag.kr(((" ++ name ++ ".dbamp - " ++ lo ++ ") / "
			++ (hi - lo) ++ ").max(0).sqrt, " ++ time ++ ", warp: \\lin).squared * " ++ (hi - lo) ++ " + " ++ lo ++ ").ampdb])" }
		//(the same way out as the others: with no time the value is passed
		//as it is, in the same control period; a ramp arrives one late, which
		//a trigger set with it would miss)
		{ "Select.kr(" ++ ramp ++ " > 0, [" ++ name ++ ", VarLag.kr(" ++ name ++ ", " ++ time ++ ", warp: \\lin)])" }
	}

	// a unit's own parameters, in their places (not its time controls)
	*paramKeys {arg ndef;
		var keys = ndef.controlKeys;
		^keys.reject{|key| this.timeControl(keys, key) }
	}

	// the parameters of a unit that can travel (they have a time control)
	*lagParams {arg ndef;
		var keys;
		//(a panner's time controls are the mixer's: panlag)
		if(ndef.key.asString.beginsWith("space"), { ^[] });
		keys = ndef.controlKeys;
		//(only what the unit's function has: the node map can still hold the
		//controls of an earlier unit in this place)
		if(ndef.source.isKindOf(Function), {
			//(a unit whose time controls are made by name: unitTimes)
			this.unitTimesKeys(ndef) !? {|named| ^named };
			keys = keys.select{|key| (ndef.source.def.argNames ? []).includes(key) } });
		^keys.select{|key| keys.includes((key ++ "Lag").asSymbol) and: { keys.includes((key ++ "Ramp").asSymbol) } }
	}

	// the parameters that can travel of a unit whose time controls are made
	// by name (rampUnit, a unit with too many parameters): read from the
	// unit's own code, and remembered for as long as the unit has that function
	*unitTimesKeys {arg ndef;
		var func = ndef.source, code, from, to, keys;
		unitTimesFound = unitTimesFound ?? { IdentityDictionary.new };
		if(unitTimesFound[ndef.key].notNil and: { unitTimesFound[ndef.key][0] === func }, {
			^unitTimesFound[ndef.key][1] });
		code = func.def.sourceCode ? "";
		from = code.find("Assemblage.unitTimes(");
		if(from.notNil, {
			to = code.find(");", offset: from);
			keys = try { code.copyRange(from + "Assemblage.unitTimes(".size, to - 1).interpret } });
		unitTimesFound[ndef.key] = [func, keys];
		^keys
	}

	// a unit parameter's time for typed values (0: off), nil when it cannot travel
	*unitLag {arg ndef, key;
		if(this.lagParams(ndef).includes(key).not, { ^nil });
		^ndef.nodeMap.at((key ++ "Lag").asSymbol) ? 0
	}

	// the arguments that move a unit's parameter to value over time seconds;
	// the time is sent only when the last move had another and the value is
	// new (a new time on a running ramp makes it overshoot)
	*unitRampArgs {arg ndef, key, value, time;
		var rampKey = (key ++ "Ramp").asSymbol;
		if(this.lagParams(ndef).includes(key).not, { ^key.cs ++ ", " ++ value.cs });
		time = time ? this.unitLag(ndef, key);
		^key.cs ++ ", " ++ value.cs ++ if((ndef.nodeMap.at(rampKey) ? 0) != time and: { ndef.nodeMap.at(key) != value },
			{ ", " ++ rampKey.cs ++ ", " ++ time }, { "" })
	}

	// the time the window's sliders and mapped controls move a unit's
	// parameter over: the native time when the parameter is on, none when off
	*unitNativeTime {arg ndef, key;
		^if((this.unitLag(ndef, key) ? 0) > 0, { Radicles.ctlLag }, { 0 })
	}

	// true for a panner's time controls (xLag, xRamp, where x is another of
	// its controls): they are not values of the panner
	*timeControl {arg keys, key;
		var name = key.asString;
		^["Lag", "Ramp"].any{|end| name.endsWith(end) and: {
			keys.includes(name.drop(end.size.neg).asSymbol) } }
	}

	ndefPrepare {arg ndef, func;
		var extraArgs, key, result;
		extraArgs = ndef.controlKeysValues;
		//(not a unit's time controls that are off: nothing to put back)
		extraArgs = extraArgs.clump(2).reject{|pair| pair[1] == 0 and: {
			Assemblage.timeControl(ndef.controlKeys, pair[0]) } }.flatten(1);
		key = ndef.key;
		if(extraArgs.isEmpty, {
			result = [key, func].presetToNdefCS;
		}, {
			result = [key, func, extraArgs].presetToNdefCS;
		});
		^result;
	}

	routePairs {var newArr, newMasNdefs;
		inputs.do{|item, index|
			var ndefOut;
			ndefOut = Ndef(item[0]);
			if(item[1].isArray, {item[1].do{|it| newArr = newArr.add([it, ndefOut])   };
			}, {
				newArr = newArr.add([item[1], ndefOut]);
			});
		};
		newMasNdefs = masterNdefs.collect{|it| it.collectAdjacentPairs };
		newMasNdefs = newMasNdefs.reshape((newMasNdefs.flat.size/2).asInteger, 2);
		^(newMasNdefs ++ newArr);
	}

	routePairsSort {
		var keyArr, newKeyArr = [[],[],[],[]];
		keyArr = this.routePairs.collect({|ndef| [ndef[0].key, ndef[1].key] });
		keyArr.do{|item, index|
			var bol;
			bol = true;
			case
			{
				(item[0].asString.find("track").notNil).or(item[0].asString.find("Track").notNil)
			} {newKeyArr[1] = newKeyArr[1].add(keyArr[index]); bol = false}
			{
				(item[0].asString.find("bus").notNil).or(item[0].asString.find("Bus").notNil)
			} {newKeyArr[2] = newKeyArr[2].add(keyArr[index]); bol = false}
			{
				(item[0].asString.find("Master").notNil)
			} {newKeyArr[3] = newKeyArr[3].add(keyArr[index]); bol = false};
			if(bol, {
				newKeyArr[0] = newKeyArr[0].add(keyArr[index]);
			});
		};
		newKeyArr = newKeyArr.collect{|item| item.sort({ arg a, b; a[0] <= b[0] }; ) };
		newKeyArr = newKeyArr.reshapeLike(keyArr);
		^newKeyArr;
	}

	routingMap {var arr, labelArr, labelArr2, globArr, globArr2, globArr3, indices,
		thisArr, stringArr, selectString, thisIndex, thisString, indArr;
		arr = this.routePairsSort;
		labelArr = Array.fill(
			arr.collect{|item| arr.flop[0].indicesOfEqual(item[1]).size;}.maxIndex, nil);
		arr.do{|item|
			labelArr = Array.fill(
				arr.collect{|item| arr.flop[0].indicesOfEqual(item[1]).size;}.maxIndex, nil);
			item.do{|lab|
				labelArr[0] = lab;
				globArr = globArr.add(labelArr);
				labelArr = Array.fill(
					arr.collect{|item| arr.flop[0].indicesOfEqual(item[1]).size;}.maxIndex, nil);
			};
			indices = arr.flop[0].indicesOfEqual(item[1]);
			thisArr = indices.collect{|it| arr.flop[1][it] };
			if(thisArr.notNil, {
				labelArr.do{|item, index|
					labelArr[index] = thisArr[index];
				};
				while ({ labelArr.collect({|item| item == nil }).includes(false) }, {
					globArr = globArr.add(labelArr);
					labelArr2 = labelArr.collect{|lab|
						arr.flop[0].indicesOfEqual(lab);
					};
					labelArr = labelArr2.collect{|lab|
						if(lab.notNil, {
							lab.collect{|lab2|
								arr[lab2][1];
							};
						});
					}.flat;
				});
			});
			globArr2 = globArr2.add(globArr);
			globArr = [];
		};
		globArr2.do{|globArr|
			var newArr, newArr2, newArr3, newArrMod, switch, newArr4;
			newArr = globArr.flop.select{|item| item.includes(\master)};
			newArr2 = newArr.flop;
			newArr2.do{|item, index|
				var thisNils, replace;
				if(item.includes(nil), {
					thisNils = item.indicesOfEqual(nil);
					replace = item.select({|it| it.notNil });
					thisNils.do{|ind| newArr2[index][ind] = replace[0] };
				});
			};
			newArr3 = newArr2.flop;
			newArrMod = [];
			newArr3.do{|item, index|
				switch = true;
				item.do{|it| if(it == \master, {switch = false});
					if(switch, {newArrMod = newArrMod.add(it);
					}, {
						newArrMod = newArrMod.add(\master);
					});
				};
			};
			newArr4 = newArrMod.reshapeLike(newArr3);
			newArr4.do{|item| item.rejectSame };
			newArr4.do{|item|
				globArr3 = globArr3.add(item);
			};
		};
		stringArr = globArr3.collect{|item|
			item.asString.replace("[", "").replace("]", "").replace(", ","->").replace(" ", "");
		};
		selectString = [];
		(stringArr.size-1).do{|num|
			thisIndex = num;
			thisString = stringArr[thisIndex];
			indArr =	stringArr.collect{|item, index| if(item.find(thisString).notNil, {index}); };
			indArr =	indArr.select({|item| item.notNil }).size;
			if(indArr == 1, { selectString = selectString.add(stringArr[thisIndex]) });
		};
		^selectString;
	}

	routingSelMap {arg filter1="", filter2="", filter3="", filter4="";
		var selectString2, selectString3;
		this.routingMap.do{|item| selectString2 = selectString2.add(
			item.replace(">", "").split($-).select({|it|
				(it.find(filter1).isNil).and(it.find(filter2).isNil)
				.and(it.find(filter3).isNil).and(it.find(filter4).isNil) })
		) };
		selectString3 = selectString2.collect{|item|
			item.asString.replace("[", "").replace("]", "").replace(", ","->").replace(" ", "");
		};
		^selectString3.rejectSame;
	}

	findTrackArr {arg key=\master;
		var arr;
		tracks.do{|it, in|
			it.do{|item, index| if(item[0] == key, {arr = [in, index]}) }
		};
		^arr;
	}

	collectTrackArr {arg find=\track;
		var arr;
		tracks.do{|it, in|
			it.do{|item, index| if(item[0].asString.find(find.asString).notNil, {arr = arr.add(item)}); }
		};
		^arr;
	}

	collectSpecArr {arg find=\track;
		var arr;
		specs.do{|it, in|
			it.do{|item, index| if(item[0].asString.find(find.asString).notNil, {arr = arr.add(item)}); }
		};
		^arr;
	}

	getSpec {arg trackName = \master, argument = \volume;
		specs.do{|item|
			item.do{|it| if(it[0] == trackName, {
				it[1].do{|thisIt|
					if(thisIt[0] == argument, { ^thisIt[1]; }); };
			}); };
		};
		^nil; //not found (previously returned the Assemblage itself)
	}

	replaceFunc {arg name, function;
		var array;
		array = this.findTrackArr(name);
		tracks[array[0]][array[1]][1] = function;
	}

	respace {arg trackName=\spaceMaster, trackInput, spaceType;
		var trackTag,spaceTag, ndefCS1, ndefCS2, spaceSynth;
		var array, func, chanNum;
		array = this.findTrackArr(trackName);
		if(array.notNil, {
			if(trackInput.isArray, {
				chanNum = trackInput.collect{|item| item.numChannels}.maxItem;
			}, {
				chanNum = trackInput.numChannels;
			});
			spaceType ?? {spaceType = this.findSpaceType(chanNum);};
			spaceSynth = Assemblage.rampSpace(SynthFile.read(\space, spaceType), SpecFile.read(\space, spaceType));
			func = spaceSynth.filterFunc(trackInput);
			this.replaceFunc(trackName, func);
			//test this
			space[space.flop[0].indexOf(trackName)] = [trackName, spaceType];
			/*space.do{|item| if(item[0] == trackName, {item[1] = chanNum; item[2] = spaceType }) };*/
		}, {
			"Track name not found".radwarn;
		});
	}

	getThisTrack {arg type, num;
		var inTag, trackArr;
		if(type == \master, {inTag = type}, {inTag = (type ++ num).asSymbol});
		trackArr = this.get(type).detect({|item| item.flat.includes(inTag) });
		^trackArr;
	}

	input {arg ndefsIn, type=\track, num=1, respace=true, spaceType;
		var trackArr, ndefCS, connect, inTag, newInIndex;
		if([\track, \bus, \master].includes(type), {
			if(type == \master, {inTag = type}, {inTag = (type ++ num).asSymbol});

			trackArr = this.getThisTrack(type, num);

			if(inputs.notNil, {
				if(inputs.flop[0].includes(inTag), {
					inputs.removeAt(inputs.flop[0].indexOf(inTag));
				});
			});
			inTag = ("in" ++ inTag.asString.capitalise).asSymbol;
			if(inputs.notNil, {
				if(inputs.flop[0].includes(inTag), {
					newInIndex = inputs.flop[0].indexOf(inTag);
					inputs[newInIndex.asInteger] = [inTag, ndefsIn];
				}, {
					inputs = inputs.add([inTag, ndefsIn]);
				});
			}, {
				inputs = inputs.add([inTag, ndefsIn]);
			});
			inputs = ([ inputs[0] ] ++
				inputs.copyRange(1, inputs.size-1).sort { arg a, b; a[0] <= b[0] };);
			if(ndefsIn.numChannels.isNil, {ndefsIn.mold(1) });
			if(ndefsIn.isArray, {
				connect =
				ndefsIn.collect({|item|
					item.numChannels != Ndef(trackArr[0][0]).numChannels;
				}).includes(true).not;
			}, {
				if(ndefsIn.numChannels != Ndef(trackArr[0][0]).numChannels, {
					connect = false;
				}, {
					connect = true;
				});
			});
			if(connect, {
				if(type == \master, {
					ndefCS = this.ndefPrepare(Ndef(trackArr[0][0]), trackArr[0][1].filterFunc(ndefsIn));
					if(this.soloStates.notNil, {
						// replaced at once by the solo-adjusted version, which is posted
						ndefCS.radlog;
						this.masterSoloFunc2;
					}, {
						ndefCS.radcode;
					});
				}, {
					ndefCS = this.ndefPrepare(Ndef(trackArr[0][0]), trackArr[0][1].filterFunc(ndefsIn));
					ndefCS.radcode;
				});
			}, {
				if(respace, {
					//this needs more work
					/*if(spaceType.isNil, {spaceType = this.findSpaceType(sysChans.last)});*/
					/*					this.respace(trackArr[0][0], ndefsIn, spaceType);*/

					trackArr =this.getThisTrack(type, num);

					ndefCS = this.ndefPrepare(Ndef(trackArr[0][0]), trackArr[0][1].filterFunc(ndefsIn));
					ndefCS.radcode;
				}, {
					"Channel number input doesn't match track".radwarn;
				});
			});
			if(type == \track, { this.prSourceChanged(num, ndefsIn) });
		}, {
			"Wrong track type".radwarn;
		});
	}

	// A track that is removed takes its source with it: its input is
	// forgotten, and a block that fed it is removed too, unless that block
	// also feeds another track (Federico, 18 Nov 2026). An input that is not a
	// block (an Ndef of your own) is only unplugged.
	prRemoveTrackSource {arg trackNum;
		var tag = ("inTrack" ++ trackNum).asSymbol, entry, sources;
		entry = (inputs ? []).detect{|item| item[0] == tag };
		if(entry.notNil, {
			sources = entry[1].asArray;
			inputs.remove(entry);
			sources.do{|ndef|
				var number;
				if(ndef.isKindOf(NodeProxy) and: { RadUnit.isBlockTag(ndef.key) }, {
					number = ndef.key.asString.divNumStr[1].asInteger;
					if(RadUnit.prBlockShared(number, trackNum, this).not, { Block.remove(number) });
				});
			};
		});
	}

	// Unplug an Ndef (a block that is being removed) from every track it
	// feeds: a track fed only by it is left with no input, and its input menu
	// and source slot show empty; a track fed by several keeps the others.
	removeInput {arg ndef;
		(inputs ? []).copy.do{|item|
			var tag = item[0], fed = item[1], num, rest;
			if(tag.asString.beginsWith("inTrack") and: { fed.asArray.includes(ndef) }, {
				num = tag.asString.divNumStr[1].asInteger;
				rest = fed.asArray.reject{|other| other == ndef };
				if(rest.isEmpty, {
					inputs.remove(item);
					("Ndef(" ++ tag.cs ++ ").source = nil;").radcode;
					this.prSourceChanged(num, nil);
				}, {
					this.input(if(rest.size == 1, { rest[0] }, { rest }), \track, num);
				});
			});
		};
	}

	getTrackInput {arg type=\master, num=1;
		var inTag, index, trackTag;
		//inputs are stored under 'in' keys, e.g. inTrack1, inMaster
		if(type == \master, {inTag = ("in" ++ type.asString.capitalise).asSymbol;
			trackTag = type;
		}, {inTag = (("in" ++ type.asString.capitalise) ++ num).asSymbol;
			trackTag = (type ++ num).asSymbol;
		});
		if(trackNames.includes(trackTag), {
			index = inputs.flop[0].indexOfEqual(inTag);
			if(index.notNil, {
				^inputs.flop[1][index];
			}, {
				"No input assigned to this track".radwarn;
			});
		}, {
			"Track doesn't exist".radwarn;
		});
		^nil;
	}

	getInputs {arg type=\master;
		var arr;
		arr = [];
		inputs.flop[0].do{|item, index|
			if( (item.asString.find(type.asString.capitalise)).notNil , {
				arr = arr.add(inputs.flop[1][index]);
			});
		};
		^arr;
	}

	getAllInputs {arg master=true;
		var arr, types;
		arr=[];
		types = [\bus, \track];
		if(master, {types = [\master] ++ types });
		types.do{|item|
			arr = this.getInputs(item) ++arr;
		};
		^arr;
	}

	setInputs {arg ndefIns, type, num;
		var typeArr, numArr;
		{
			if(type.isArray, {
				typeArr = type;
			}, {
				typeArr = type!ndefIns.size;
			});
			if(num.isArray, {
				numArr = num;
			}, {
				numArr = (num..(num + ndefIns.size - 1)); //one track number per input, starting at num
			});
			ndefIns.do{|item, index|
				this.input(item, typeArr[index], numArr[index]);
				Radicles.sync(server);
			}
		}.radfork;
	}

	getTrackOutput {arg type=\master, num=1;
		var inTag;
		if(type == \master, {inTag = type}, {inTag = (type ++ num).asSymbol});
		^Ndef(inTag);
	}

	getTrackDestination {arg type=\master, num=1;
		var key, ind;
		ind = [];
		key = (type ++ num).asSymbol;
		inputs.flop[1].do{|item, index|
			if(item.isArray, {
				if(item.includes(Ndef(key) ), {
					ind = ind.add(index)});
			}, {
				if(item == Ndef(key), { ind = ind.add(index) });
		});  };
		if(ind.notEmpty, {
			if(ind.size == 1, {
				^Ndef(inputs.flop[0][ind[0]]);
			}, {
				^inputs.flop[0].atAll(ind);
			});
		}, {
			"Destination not found".radwarn;
			^nil;
		});
	}

	// tell: false when the caller tells once itself (a preset load, after it
	// has set the levels)
	// mayRise false (a session's load, step 6 piece 5): a new send starts at
	// its level, with the short time; its saved time follows
	bus {arg trackNum=1, busNum=1, mix=1, trackType=\track, action, setVal=true, tell=true, mayRise=true;
		var numChan, busTag, ndefCS1, ndefCS2, levelCS, funcBus, senders,
		argIndex, thisBusLabel, added = false, rise = false, busName, trackKey;
		//5b: the send is kept in the sender's record, by the bus's name
		//(sends: (bus1: (mod:, since:))); the bus's record says that its
		//send input (busIn1) has been made
		busName = ("bus" ++ busNum).asSymbol;
		trackKey = (trackType.asString ++ trackNum).asSymbol;
		//a strip or a bus that is not there (the commands check before they
		//call): say so and do nothing
		if((strips ? ()).at(busName).isNil, {
			("Bus " ++ busNum ++ " not found").radwarn;
			action.();
			^this
		});
		if((strips ? ()).at(trackKey).isNil, {
			"Track not found".radwarn;
			action.();
			^this
		});
		{
			thisBusLabel = ("inBus" ++ busNum).asSymbol;
			/*"thisBusLabel ".post; thisBusLabel.postln;*/
			numChan = Ndef(thisBusLabel).numChannels;
			busTag = ("busIn" ++ busNum).asSymbol;
			if(this.stripAt(busName, \sendIn).isNil, {
				this.prStripPut(busName, \sendIn, busTag);
				ndefCS1 =	("Ndef.ar(" ++ busTag.cs ++ ", " ++ numChan ++ ");" );
				ndefCS1.radcode;
				ndefCS1 = ("Ndef(" ++ busTag.cs ++ ").fadeTime = " ++ fadeTime.cs ++ ";");
				ndefCS1.radcode;
				Radicles.sync(server);
				this.input(Ndef(busTag), \bus, busNum);
			});
			//the sender joins the bus's senders, after those already there
			//(not if the bus was removed during the wait above: no send is
			//kept to a bus that is gone)
			if((strips ? ()).at(busName).notNil, {
				added = this.prSendAdd(trackKey, busName);
				senders = this.prSenders(busName).collect{|name| Ndef(name) };
			}, {
				senders = [];
			});
			//(the strip or the bus was removed during the waits above: nothing to send)
			if(senders.includes(Ndef(trackKey)).not, {
				if(senders.isEmpty, { this.prStripPut(busName, \sendIn, nil) });
			}, {
				if(inputs.notNil, {
					if(inputs.flop[0].includes(busTag), {
						inputs.removeAt(inputs.flop[0].indexOf(busTag));
					});
				});
				if(senders.size == 1, {
					inputs = inputs.add( [busTag, senders[0]]);
				}, {
					inputs = inputs.add( [busTag, senders]);
				});
				funcBus = senders.busFunc;
				Radicles.sync(server);
				//the send's time and level go into the Ndef before its function does,
				//so the synth is made with them. Set afterwards, the level could
				//reach the server before the synth existed and be lost: the send
				//stayed silent while Radicles showed its level (seen in the cloud,
				//27 Nov and 7 Dec 2026).
				argIndex = senders.indexOf(Ndef(trackKey));
				//a send made after mixlag N: its time for typed values starts at N
				//(not when a preset or session makes it: its saved time follows),
				//and it rises to its level over that time
				rise = mayRise and: { added } and: { setVal } and: { argIndex.notNil }
				and: { Radicles.mixLag != Assemblage.shortLag };
				//a typed move: over the send's own time (sndlag), not the last move's
				//(the send's controls are named by its sender: volTrack2, piece 7)
				levelCS = { "Ndef(" ++ busTag.cs ++ ").set(" ++ this.rampArgs(Ndef(busTag),
					Assemblage.sendControl(\vol, trackKey), mix,
					this.stripControl(Ndef(busTag), Assemblage.sendControl(\lag, trackKey)),
					Assemblage.sendControl(\ramp, trackKey)) ++ ");" };
				if(rise, {
					("Ndef(" ++ busTag.cs ++ ").set(" ++ Assemblage.sendControl(\lag, trackKey).cs ++ ", "
						++ Radicles.mixLag ++ ", " ++ Assemblage.sendControl(\vol, trackKey).cs
						++ ", -inf);").radcode;
				}, {
					if(setVal, { levelCS.value.radcode });
				});
				//snd typed again for a sender that is already there: the function is
				//the same, so only the level moves, over the send's time. Making the
				//function again would start a new synth at the new level and
				//crossfade to it: no glide.
				if(added or: { Ndef(busTag).source.isNil }, {
					//the function only: the senders' levels and times are in the
					//Ndef's node map already, under their own names, and the new
					//synth starts with them. (Named by place, every sender's
					//values were set again after each change, piece 7.)
					ndefCS2 = "Ndef(" ++ busTag.cs ++ ", " ++ funcBus.cs ++ ");";
					ndefCS2.radcode;
				});
				Radicles.sync(server);
				if(rise, {
					//the rise is a move of a synth that must be there already.
					//JITLib sends the synth from a routine of its own, after its own
					//sync: wait for that routine to have gone before ours, then sync
					//after it, so the move cannot arrive before the synth
					(server.latency + 0.1).wait;
					Radicles.sync(server);
					levelCS.value.radcode;
				});
				//5b piece 5: the send is made or its level moved: tell (the
				//mixer window shows the strip's sends again)
				if(tell, { this.changed(\strip, trackKey, \sends) });
			});
			action.();
		}.radfork;
	}

	// 5b: the send leaves the sender's record. `leaving` is the record of a
	// strip that is being removed (removeTrack has taken it out of `strips`
	// already): its send is read from there.
	removeBus {arg trackNum= 1, busNum=1, trackType=\track, clearTrack=false, leaving, tell=true;
		var oldLabel, newLabelArr, spaceBusNum, spaceBusLabel,
		spaceInNdef, spaceInSel, spaceInInd, thisBusIndLabel, trackKey, oldLabelArr, busName;
		oldLabel = ("busIn" ++ busNum).asSymbol;
		spaceBusLabel = ("inBus" ++ busNum).asSymbol;
		spaceInInd = inputs.flop[0].indexOf(spaceBusLabel);
		trackKey = (trackType.asString ++ trackNum).asSymbol;
		busName = ("bus" ++ busNum).asSymbol;

		if(spaceInInd.notNil, {
			//the bus's senders in their order, with and without the one leaving
			oldLabelArr = this.prSenders(busName, leaving !? { [trackKey, leaving] }).collect{|name| Ndef(name) };
			//nothing sends to this bus: nothing to take off
			if(oldLabelArr.isEmpty, { ^this });
			newLabelArr = oldLabelArr.select({|item|
				item.key != trackKey;
			});
			this.prSendRemove(trackKey, busName, leaving);
			thisBusIndLabel = inputs.flop[0].indexOf(oldLabel);
			if(newLabelArr.isEmpty, {
				if(clearTrack, {
					("Ndef(" ++ oldLabel.cs ++ ").clear(" ++ Ndef(oldLabel).fadeTime ++ ");").radcode;
				}, {
					("Ndef(" ++ oldLabel.cs ++ ").source = nil;").radcode;
					//the last sender's level and times go with it: the next
					//sender to this bus starts from the defaults
					this.prClearSender(Ndef(oldLabel), trackKey);
				});
				this.prStripPut(busName, \sendIn, nil);
				inputs.removeAt(thisBusIndLabel);
				spaceInInd = inputs.flop[0].indexOf(spaceBusLabel);
				if(inputs.flop[1][spaceInInd].isArray.not, {
					if(clearTrack.not, {
						("Ndef(" ++ spaceBusLabel.cs ++ ").source = nil;").radcode;
						inputs.removeAt(spaceInInd);
					});
				});
			}, {
				if(newLabelArr.size == 1, {
					inputs[thisBusIndLabel][1] = newLabelArr[0];
				}, {
					inputs[thisBusIndLabel][1] = newLabelArr;
				});
				//the one leaving takes its values with it; the others keep their
				//names and levels (named by sender, piece 7: nothing moves)
				//(not when the bus itself is going: its input is cleared with
				//its last sender, and rebuilding it just before that asked the
				//server for a synth whose SynthDef the clear had already freed)
				if(clearTrack.not, {
					this.prClearSender(Ndef(oldLabel), trackKey);
					("Ndef(" ++ oldLabel.cs ++ ", " ++ newLabelArr.busFunc.cs ++ ");").radcode;
				});
			});
			//look the bus input up again: entries may have been removed above
			spaceInInd = inputs.flop[0].indexOf(spaceBusLabel);
			if(spaceInInd.notNil, {spaceInNdef = inputs.flop[1][spaceInInd]});
			if(spaceInNdef.isArray, {
				spaceInSel = spaceInNdef.select{|item| item.key !=  oldLabel};
				if(spaceInSel.size == 1, {
					this.input(spaceInSel[0], \bus, busNum);
				}, {
					this.input(spaceInSel, \bus, busNum);
				});
			});
			//5b piece 5: the send is gone: tell (unless the caller tells once)
			if(tell, { this.changed(\strip, trackKey, \sends) });
		}, {
			"Bus not found".radwarn;
		});
	}

	// A bus input's controls are named by the sender (5b piece 7, decided
	// 10 Dec 2026): track 2's send to bus 1 is volTrack2, lagTrack2 and
	// rampTrack2 on Ndef('busIn1'); a bus sending to a bus, volBus1. (They
	// were named by the sender's place among the bus's senders, vol1, vol2,
	// and moved when an earlier sender left.) kind: \vol, \lag or \ramp;
	// sender: a strip's Ndef or name.
	*sendControl {arg kind, sender;
		if(sender.isKindOf(NodeProxy), { sender = sender.key });
		^(kind.asString ++ sender.asString.capitalise).asSymbol
	}

	// a send's control named by place, as presets and sessions saved before
	// piece 7 have it, by the sender: vol2 with senders [track3, track2] is
	// volTrack2. Any other key is given back as it is.
	*sendControlFromPlace {arg key, senders;
		var name = key.asString, kind;
		kind = ["vol", "lag", "ramp"].detect{|prefix| name.size > prefix.size and: {
			name.beginsWith(prefix) } and: { name.drop(prefix.size).every(_.isDecDigit) } };
		if(kind.isNil, { ^key });
		if(senders.isArray.not, { senders = [senders] });
		^(senders[name.drop(kind.size).asInteger - 1] !? {|sender| this.sendControl(kind.asSymbol, sender) }) ? key
	}

	// the same for a list of keys and values (a bus input's saved values)
	*sendPairsFromPlace {arg pairs, senders;
		^(pairs ? []).clump(2).collect{|pair|
			[this.sendControlFromPlace(pair[0], senders)] ++ pair.drop(1) }.flatten(1)
	}

	// a sender leaves a bus: its own values go from the bus's node map (not
	// sent to the synth that is fading out), so if it sends to the bus again
	// it starts from the defaults. The other senders keep theirs.
	prClearSender {arg ndef, sender;
		var keys = [\vol, \lag, \ramp].collect{|kind| Assemblage.sendControl(kind, sender) }
		.select{|key| ndef.nodeMap[key].notNil };
		if(keys.notEmpty, {
			(ndef.cs ++ ".nodeMap.set(" ++ keys.collect{|key| key.cs ++ ", nil" }.join(", ") ++ ");").radcode;
		});
	}

	sortTrackNames {arg trackNameArr;
		var newSortArr = [[],[],[],[]];
		trackNameArr.do{|item, index|
			var bol;
			bol = true;
			case
			{
				(item.asString.find("track").notNil).or(item.asString.find("Track").notNil)
			} {newSortArr[1] = newSortArr[1].add(trackNameArr[index]); bol = false}
			{
				(item.asString.find("bus").notNil).or(item.asString.find("Bus").notNil)
			} {newSortArr[2] = newSortArr[2].add(trackNameArr[index]); bol = false}
			{
				(item.asString.find("master").notNil).or(item.asString.find("Master").notNil)
			} {newSortArr[3] = newSortArr[3].add(trackNameArr[index]); bol = false};
			if(bol, {
				newSortArr[0] = newSortArr[0].add(trackNameArr[index]);
			});
		};
		^newSortArr.flat;
	}

	getBusInArr {arg thisArr;
		var busLabelArr, sameTracks, result;
		thisArr.do{|item|
			if(item[1].notNil, {
				if(item[1].isArray, {
					item[1].do{|it|
						busLabelArr = busLabelArr.add([it.key, item[0]]);
					};
				}, {
					busLabelArr = busLabelArr.add([item[1].key, item[0]]);
				});
			});
		};
		if(busLabelArr.notNil, {
			sameTracks = busLabelArr.flop[0].rejectSame;
			result = sameTracks.collect{|item| [item, busLabelArr.flop[1].atAll(
				busLabelArr.flop[0].indicesOfEqual(item)) ] };
		}, {result = nil});
		^result;
	}

	getBusInLabels {var busLabelArr, sameTracks, result;
		^this.getBusInArr(this.busArr);
	}

	busMix {arg bus=1, slot=1, mix=0, lag;
		var tag, volTag, ndefCS;
		tag = ("busIn" ++ bus).asSymbol;
		//slot: the sender's place among the bus's senders; its control is
		//named by the sender (piece 7)
		volTag = this.prSenders(("bus" ++ bus).asSymbol)[slot - 1] !? {|sender|
			Assemblage.sendControl(\vol, sender) };
		if(volTag.isNil, { "No sender in this place".radwarn; ^this });
		if(lag.notNil, {
			ndefCS = "Ndef(" ++ tag.cs ++ ").lag(" ++volTag.cs ++ ", " ++ lag ++ ");";
			ndefCS.radcode;
		});
		ndefCS = "Ndef(" ++ tag.cs ++ ").set(" ++volTag.cs ++ ", " ++ mix ++ ");";
		ndefCS.radcode;
	}

	globFadeTime {
		masterNdefs.flat.do{|item| item.fadeTime = fadeTime};
	}

	fadeTime {arg secs;
		{
			Radicles.fadeTime = secs;
			Radicles.sync(server);
			this.globFadeTime;
		}.radfork;
	}

	garbage {arg wait, extraArr;
		var keys, envir;
		keys = masterNdefs.flat.collect({|item| item.key });
		keys = keys ++ ['masterOut', 'AssemblageGUI'] ++ extraArr;
		envir = Ndef.all[server.asSymbol];
		{
			wait.yield;
			keys.do{|item|
				if(envir[item].source.isNil, {
					envir.removeAt(item);
				});
			}; //garbage collection
		}.fork;
	}

	saveVars {
		^[inputs, space, masterNdefs, masterSynth, trackNames, masterInput, this.busArr,
			filters, filterBuff, mixerWin, setVolSlider, mixTrackNames, systemChanNum, mixTrackNdefs,
			basicFont, sysChans, sysPan, setKnobIns, setPanKnob, 	this.outputSettings, filtersWindow,
			scrollPoint, fxsNum, this.soloStates, this.muteStates, this.recStates, recBStoreArr, mastOutArr, screenBounds,
			mastOutWin, oiIns, oiOuts, recInputArr, winDirRec, muteButArr, recButArr, soloButArr, spaceButArr,
			recordingButton, recordingValBut, setOutputMenu, setInputMenu, trackDataArr,
			trackBufferArr, trackCount, busCount, winRefresh];
	}

	resetVars {
		tracks=nil; specs=nil; inputs=nil; space=nil; masterNdefs=nil; masterSynth=nil;
		trackNames=nil; masterInput=nil; filters=nil; filterBuff=nil; mixerWin=nil;
		setVolSlider=nil; mixTrackNames=nil; systemChanNum=nil; mixTrackNdefs=nil;
		basicFont=nil; sysChans=nil; sysPan=nil; setKnobIns=nil; setPanKnob=nil;
		strips=nil; filtersWindow=nil; scrollPoint=nil; fxsNum=nil;
		recBStoreArr=nil; mastOutArr=nil; screenBounds=nil;
		mastOutWin=nil; oiIns=nil; oiOuts=nil; recInputArr=nil; winDirRec=nil; muteButArr=nil;
		recButArr=nil; soloButArr=nil; spaceButArr=nil; recordingButton=nil; recordingValBut=nil;
		setOutputMenu=nil; setInputMenu=nil; trackDataArr=nil; trackBufferArr=nil;
		trackCount=1; busCount=1; winRefresh=false; bypassed=nil; morphs=nil;
		stripListener !? { this.removeDependant(stripListener) }; stripListener=nil; stripViews=nil;
		sendPlaces=0; sendCount=0;
	}

	clearNdefs {arg action;
		var modArr, keys, modNdefs, cond, busNdefs;
		{
			if(mixerWin.notNil, {
				{mixerWin.close}.defer;
			});
			cond = Condition(false);
			if(ModMap.modNodes.notNil, {
				modArr = masterNdefs.flat.collect{|item|
					ModMap.modNodes.flop[1].indicesOfEqual(item);
				};
				ModMap.modNodes.atAll(modArr.select({|item| item.notNil }).flat;).do{|item|
					ModMap.unmap(item[0], item[2], nil);
					modNdefs = modNdefs.add(item[0]);
					Radicles.sync(server);
				};
				ModMap.clearLooseMods({|item| cond.test = true; cond.signal;
					(modNdefs = modNdefs ++ item) });
				Radicles.await(cond, "clearing the modulators");
			});
			//what about unmodding HIDs?
			keys = masterNdefs.flat.collect({|item| item.key });
			keys = keys ++ ['masterOut', 'AssemblageGUI'];
			if(this.busArr.notNil, {
				this.busArr.flop[0].do{|item|
					if(item.notNil, {
						busNdefs = busNdefs.add(item);
					});
				};
				keys = keys ++ busNdefs;
			});
			modNdefs = modNdefs.collect({|item| item.key });
			keys.do({|item| ("Ndef(" ++ item.cs ++ ").clear(" ++ fadeTime ++ ");").radcode;
				Radicles.sync(server);
			});
			Radicles.sync(server);
			nodeTime.yield;
			this.garbage(fadeTime, (modNdefs ++ busNdefs).postln);
			action.();
		}.radfork;
	}

	kill {arg action;
		//loads still running on the mixer stop first: they went on setting
		//strips and effects that were gone
		RadUnit.prStopMixerLoads(this);
		{
			{this.nomixer}.defer;
			nodeTime.yield;
			this.clearNdefs({
				this.resetVars;
				RadUnit.syncAll(this); //document (step 1): no effects left
				nodeTime.yield;
				action.();
			});
		}.radfork;
	}
}
