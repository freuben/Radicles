HIDMap : Radicles {
	classvar <hidNodes, <hidIDs, <hidCmds, <hidInfoArr, hidIndex=0, <lagArr;

	*map {arg ndef, key=\freq, type=\midicc, spec=[-1,1], extraArgs, func, mul=1, add=0,
		min, val, warp, lag, action, defaultVal;
		var hidMap, keyVals, inFunc;
		if(spec.isSymbol, {spec = SpecFile.read(\common, spec); });
		if((spec.isArray).and(spec[0].isSymbol), {spec = SpecFile.read(spec[0], spec[1]); });
		keyVals = ndef.getKeysValues;
		defaultVal ?? {defaultVal = keyVals.flop[1][keyVals.flop[0].indexOf(key)];};
		spec = spec.specFactor(mul, add, min, val, warp);
		if(action.isNil, {
			//a control on a strip's volume, moved during the strip's whole-track
			//fade-out, stops that load as a typed vol does. In the function's
			//own text: getFunc compiles the responder from it.
			//It moves over the short native time (ctllag), not the strip's own.
			if(key == \volume and: { RadUnit.stripNames.includes(ndef.key) }, {
				inFunc = ("{|val| RadUnit.volumeSetOnStrip(" ++ ndef.key.cs ++ "); (\"" ++ ndef.cs
					++ ".set(\" ++ Radicles.aZ.volumeArgs(" ++ ndef.cs ++ ", val, Radicles.ctlLag) ++ \")\").radpostcont.interpret; }").interpret;
			}, {
				//an effect's or a block's parameter that can travel moves over
				//the native time when it is on, at once when it is off
				if(Assemblage.lagParams(ndef).includes(key), {
					inFunc = ("{|val| Assemblage.unitSetCode(" ++ ndef.key.cs ++ ", [" ++ key.cs
						++ ", val], Assemblage.unitNativeTime(" ++ ndef.cs ++ ", " ++ key.cs
						++ ")).drop(-1).radpostcont.interpret; }").interpret;
				}, {
				//a strip's trim and a send's level move by a ramp too
				if(Assemblage.rampKey(ndef, key).notNil, {
					inFunc = ("{|val| (\"" ++ ndef.cs ++ ".set(\" ++ Radicles.aZ.rampArgs(" ++ ndef.cs ++ ", " ++ key.cs
						++ ", val, Radicles.ctlLag, " ++ Assemblage.rampKey(ndef, key).cs ++ ") ++ \")\").radpostcont.interpret; }").interpret;
				}, {
					inFunc = ("{|val| (\"" ++ ndef.cs ++ ".set(" ++ key.cs ++
						", \" ++ val ++ \")\").radpostcont.interpret; }").interpret;
				});
				});
			});
		}, {
			inFunc = action;
		});
		hidMap = this.getFunc(inFunc, type, spec, extraArgs, func);
		hidNodes = hidNodes.add([hidMap[0], ndef, key, defaultVal]);
		hidInfoArr = hidInfoArr.add([ndef, key, type, spec, extraArgs, func, mul, add, min, val,
			warp, lag, action, defaultVal]);
		if(lag.notNil, {
			this.lag(ndef, key, lag);
		});
		^hidMap;
	}

	*unmap {arg ndef, key, value;
		var indexNodes, thisArr, num;
		if(key.isInteger, {
			key = Assemblage.paramKeys(ndef)[key];
		});
		hidNodes.do{|item, index| if( item.includes(ndef) and: {item.includes(key)}, //entry holds this Ndef and argument
			{
				value ?? {value = hidNodes[index][3]};
				//a strip's volume goes back as a short smooth move
				if(key == \volume and: { Radicles.aZ.notNil } and: { RadUnit.stripNames.includes(ndef.key) }, {
					(ndef.cs ++ ".set(" ++ Radicles.aZ.volumeArgs(ndef, value, Assemblage.shortLag) ++ ");").radcode;
				}, {
					if(Assemblage.lagParams(ndef).includes(key), {
						Assemblage.unitSetCode(ndef.key, [key, value], 0).radcode;
					}, {
					if(Radicles.aZ.notNil and: { Assemblage.rampKey(ndef, key).notNil }, {
						(ndef.cs ++ ".set(" ++ Radicles.aZ.rampArgs(ndef, key, value, Assemblage.shortLag,
							Assemblage.rampKey(ndef, key)) ++ ");").radcode;
					}, {
						(ndef.cs ++ ".set(" ++ key.cs ++ ", " ++ value.cs ++ ");").radcode;
					});
					});
				});
				(this.getHIDType(hidInfoArr[index][2]).split($.)[0] ++ "(" ++ hidNodes[index][0] ++
					").free;").radcode;
				hidNodes.removeAt(index);
				hidInfoArr.removeAt(index);
		});
		};
	}

	*unmapAt {arg index;
		if(hidNodes.notNil, {
			if(hidNodes.notEmpty, {
				this.unmap(hidNodes[index][1], hidNodes[index][2]);
			}, {
				"no maps left".radwarn;
			});
		}, {
			"no hid mapplings found".radwarn;
		});
	}

	*unmapAll {arg action={};
		if(hidNodes.notNil, {
			if(hidNodes.notEmpty, {
				{
					hidNodes.size.do{HIDMap.unmapAt(0);
						Radicles.sync(server);
					};
					action.();
				}.fork;
			});
		});
	}

	*mapFunc {arg inFunc, type, spec, extraArgs;
		var hidMap;
		hidMap = this.getFunc(inFunc, type, spec, extraArgs);
		hidCmds = hidCmds.add([inFunc, type, spec, extraArgs]);
		^hidMap;
	}

	*unmapFunc {

	}

	*unmapFuncAt {

	}

	*unmapFuncAll {

	}

	*getHIDType {arg type;
		var funcData;
		case
		{type == \midicc} {funcData = "MIDIdef.cc"}
		{type == \midion} {funcData = "MIDIdef.noteOn"}
		{type == \midioff} {funcData = "MIDIdef.noteOff"}
		{type == \midiptouch} {funcData = "MIDIdef.polytouch"}
		{type == \miditouch} {funcData = "MIDIdef.touch"}
		{type == \midibend} {funcData = "MIDIdef.bend"}
		{type == \midiprogram} {funcData = "MIDIdef.program"}
		{type == \osc} {funcData = "OSCdef"}
		{type == \hidusage} {funcData = "HIDdef.usage"}
		{type == \hidusageID} {funcData = "HIDdef.usageID"}
		{type == \hiddevice} {funcData = "HIDdef.device"}
		{type == \hidelement} {funcData = "HIDdef.element"};
		^funcData;
	}

	*getFunc {arg inFunc={}, type=\midicc, spec=[-1,1], extraArgs, func, inMin, inMax, replaceIndex;
		var hidFuncString, compile, hidString, funcData, hidKey,
		arrIDs, thisItem, indexID, indexNdef, thisHidNode;
		if(spec.isSymbol, {spec = SpecFile.read(\common, spec); });
		funcData = this.getHIDType(type);
		if([\midicc, \midion, \midioff, \midiptouch, \miditouch, \midibend, \midiprogram].includes(type), {
			inMin ?? {inMin=0};
			inMax ?? {inMax=127};
		}, {
			inMin ?? {inMin=0};
			inMax ?? {inMax=1};
		});
		if(funcData.notNil, {
			if(hidIDs.notNil, {
			arrIDs = hidIDs.collect{|item| (item[1] ++ " " ++ item[2]).asSymbol };
			thisItem = (type ++ " " ++ extraArgs).asSymbol;
			indexID = arrIDs.indexOfEqual(thisItem);
			if(indexID.notNil, {
				replaceIndex = hidIDs.flop[0][indexID].asString.divNumStr[1];
					if(hidNodes.notNil, {
				indexNdef = hidNodes.flop[0].collect{|item| item.interpret}
					.indexOfEqual(hidIDs.flop[0][indexID]);
					});
				if(indexNdef.notNil, {
					thisHidNode = hidNodes[indexNdef].postln;
					this.unmap(thisHidNode[1], thisHidNode[2], thisHidNode[3]);
			});
			});
			});
			if(replaceIndex.isNil, {
				hidIndex = hidIndex + 1;
				hidKey = ("'hid" ++ hidIndex ++ "'");
			}, {
				hidKey = ("'hid" ++ replaceIndex ++ "'");
			});
			hidIDs = hidIDs.add([hidKey.interpret, type, extraArgs]);
			hidString = "(" ++ hidKey;
			if(func.notNil, {
				if(type == \osc, {
					hidFuncString = "{arg ...args; " ++ inFunc.cs ++ ".(" ++ func.cs ++ ".(" ++ spec.cs
					++ ".asSpec.map(args[0][1].linlin(" ++ inMin ++ ", " ++ inMax ++ ", 0, 1.0))) )}";
				}, {
					hidFuncString = "{arg ...args; " ++ inFunc.cs ++ ".(" ++ func.cs ++ ".(" ++ spec.cs
					++ ".asSpec.map(args[0].linlin(" ++ inMin ++ ", " ++ inMax ++ ", 0, 1.0))) )}";
				});
			}, {
				if(type == \osc, {
					hidFuncString = "{arg ...args; " ++ inFunc.cs ++ ".(" ++ spec.cs ++
					".asSpec.map(args[0][1].linlin(" ++ inMin ++ ", " ++ inMax ++ ", 0, 1.0)) )}";
				}, {
					hidFuncString = "{arg ...args; " ++ inFunc.cs ++ ".(" ++ spec.cs ++
					".asSpec.map(args[0].linlin(" ++ inMin ++ ", " ++ inMax ++ ", 0, 1.0)) )}";
				});
			});
			if(extraArgs.isNil, {
				compile = funcData ++ hidString ++ ", " ++ hidFuncString ++ ");";
			}, {
				if(type == \osc, {
					if(extraArgs.size > 1, {
						hidFuncString = hidFuncString.replace("args[0][1].linlin",
							"args[0][" ++ extraArgs[1] ++ "].linlin");
					});
					compile = funcData ++ hidString ++ ", " ++ hidFuncString ++
					"," ++ extraArgs.reject({|item, index| index == 1}).cs
					.replace("[", "").replace("]", "") ++ ");";
				}, {
					compile = funcData ++ hidString ++ ", " ++ hidFuncString ++
					"," ++ extraArgs.cs.replace("[", "").replace("]", "") ++ ");";
				});
			});
			this.tagSource(compile.radcode, type);
			^[hidString.replace("(", ""), compile];
		}, {
			"HID type not Found".radwarn;
		});
	}

	// Step 3: run the responder's function with its source (\osc for OSC,
	// \hid for MIDI and HID), so the code it triggers knows it came from a
	// controller. The posted MIDIdef/OSCdef/HIDdef code is unchanged.
	*tagSource {arg responder, type;
		var source;
		if(responder.isKindOf(AbstractResponderFunc), {
			source = if(type == \osc, {\osc}, {\hid});
			responder.prFunc_(Radicles.srcFunc(source, responder.func));
		});
		^responder;
	}

	*lag {arg ndef, key, value;
		var string;
		string = ndef.cs ++ ".lag(" ++ key.cs
		++ ", " ++ value.cs ++ ");";
		string.radcode;
		lagArr.do{|item| if( [item[0], item[1]] == [ndef, key], {
			lagArr.remove(item);
		}); };
		lagArr = lagArr.add([ndef, key, value]);
	}

	*ndefs {
		^hidNodes.flop[0];
	}

	*writePreset {arg key;
		if((hidInfoArr.notNil).or(hidCmds.notNil), {
			//change to new preset file for hid, instead of dstore - this is only temporary
			PresetFile.write(\dstore, key, [hidInfoArr, hidCmds]);
		}, {
			"not hid mappings found".radwarn;
		});
	}

	*loadPreset {arg key, replace=false, action={};
		var dataArr, cond;
		{
			if(replace, {
				cond = Condition(false);
				if(hidNodes.notNil, {
					if(hidNodes.notEmpty, {
						this.unmapAll({cond.test=true; cond.signal});
						Radicles.await(cond, "unmapping the controllers");
					});
				});
			});
			dataArr = PresetFile.read(\dstore, key);
			if(dataArr.notNil, {
				if(dataArr[0].notNil, {
					dataArr[0].do{|item|
						//a send's level saved by place (vol2, before 5b piece 7):
						//named by the sender at that place now
						item = Radicles.prSendMapFromPlace(item);
						("HIDMap.map" ++ item.cs.replaceAt("(", 0).replaceAt(")", item.cs.size-1)
							++ ";" ).interpret;
						Radicles.sync(server);
					};
				});
				if(dataArr[1].notNil, {
					dataArr[1].do{|item|
						("HIDMap.mapFunc" ++ item.cs.replaceAt("(", 0).replaceAt(")", item.cs.size-1)
							++ ";" ).interpret;
					};
				});
			});
			action.();
		}.fork;
	}

	/*	*getPresets {var result;
	if(HIDMap.lagArr.notNil, {
	result = hidNodes.collect{|item, index| [item[0].key.cs, item[0].source.cs,
	item[0].controlKeysValues.cs] ++ [item[1].cs, item[2].cs]
	++ [HIDMap.lagArr[index].collect({|it| it.cs }) ] };
	}, {
	result = hidNodes.collect{|item, index| [item[0].key.cs, item[0].source.cs,
	item[0].controlKeysValues.cs] ++ [item[1].cs, item[2].cs] };
	});
	^result;
	}

	* presetToCode {arg arr, newNdef;
	newNdef ?? {newNdef = arr[3]};
	if(newNdef.isString.not, {newNdef = newNdef.cs});
	^[
	("Ndef(" ++ arr[0] ++ ", " ++ arr[1] ++ ");"),
	("Ndef(" ++ arr[0] ++ ").set(" ++ arr[2].replace("[", "").replace("]", ");");),
	if(arr[5].notNil, {
	(arr[5][0] ++ ".lag(" ++ arr[5][1] ++  ", " ++ arr[5][2] ++ ");");
	}),
	(newNdef ++ ".set(" ++ arr[4] ++ ", " ++ "Ndef(" ++ arr[0] ++ "));";)
	]
	}*/

}