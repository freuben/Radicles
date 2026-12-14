ModMap : Radicles {
	classvar <modNodes, <modInfoArr, modIndex=0, <lagArr;

	*map {arg ndef, key=\freq, type=\sin, spec=[-1,1], extraArgs, func, mul=1, add=0, min, val, warp, lag;
		var modMap, keyVals, defaultVal, defIndex;
		if(spec.isSymbol, {spec = SpecFile.read(\common, spec); });
		if((spec.isArray).and(spec[0].isSymbol), {spec = SpecFile.read(spec[0], spec[1]); });
		if(modNodes.isNil, {
			modIndex=0;
		}, {
			if(modNodes.isEmpty, {
				modIndex=0;
			});
		});
		keyVals = ndef.getKeysValues;
		defIndex = keyVals.flop[0].indexOf(key);
		if(defIndex.notNil, {
		defaultVal = keyVals.flop[1][defIndex];
		}, {
			defaultVal = 1;
		});
		spec = spec.specFactor(mul, add, min, val, warp);
		modMap = this.getFile(type, spec, extraArgs, func);
		//a strip's volume moves by a ramp, which would dull a modulator: its
		//time is 0 while one is mapped (the next move sets it again)
		//In the node map only, so the copy made by the xset below starts with
		//it and the one fading out finishes its move (a time changed on a
		//running ramp makes it overshoot).
		//(the same for a strip's trim and a send's level)
		Assemblage.rampKey(ndef, key) !? {|rampKey|
			//(an effect's or a block's parameter starts at 0: nothing to do)
			if((ndef.nodeMap.at(rampKey) ? if(Assemblage.lagParams(ndef).includes(key), { 0 }, { nil })) != 0, {
				(ndef.cs ++ ".nodeMap.set(" ++ rampKey.cs ++ ", 0);").radcode;
			});
		};
		(ndef.cs ++ ".xset(" ++ key.cs ++ ", " ++ modMap.cs ++ ");").radcode;
		modNodes.do{|item, index| if( [item[1], item[2]] == [ndef, key], {
			(item[0].cs ++ ".clear(" ++ fadeTime.cs ++ ");").radcode;
			modNodes.remove(item);
			modInfoArr.removeAt(index);
		}); };
		modNodes = modNodes.add([modMap, ndef, key, defaultVal]);
		modInfoArr = modInfoArr.add([modMap.key, type, spec, extraArgs, func, mul, add, min, val, warp, lag]);
		if(lag.notNil, {
			this.lag(ndef.key.asString.divNumStr[1], key, lag);
		});
		RadUnit.syncModTarget(ndef); //document (step 1)
		^modMap;
	}

	*unmap {arg ndef, key, value;
		var indexNodes, thisArr, num;

		if(key.isInteger, {
			key = Assemblage.paramKeys(ndef)[key];
		});
		modNodes.do{|item, index| if( item.includes(ndef) and: {item.includes(key)}, //entry holds this Ndef and argument
			{
				value ?? {value = modNodes[index][3]};
					(ndef.cs ++ ".xset(" ++ key.cs ++ ", " ++ value.cs ++ ");").radcode;
				(modNodes[index][0].cs ++ ".clear(" ++ fadeTime.cs ++ ");").radcode;
				//the mixer's strip records forget it (a send's modulator): with
				//none left, the next one made takes the same name (5b)
				Radicles.aZ !? {|az| az.prModGone(modNodes[index][0]) };
				modNodes.removeAt(index);
				modInfoArr.removeAt(index);
		});
		};
		RadUnit.syncModTarget(ndef); //document (step 1)
	}

	*unmapAt {arg index;
		if((modNodes.isNil).or(modNodes.isEmpty).not, {
			this.unmap(modNodes[index][1], modNodes[index][2]);
		}, {
			"no maps left".radwarn;
		});
	}

	*getFile {arg type=\sin, spec=[-1,1], extraArgs, func;
		var ndefString, compile, ndef, fileData, fileFuncDef, getArgString, getFuncArgs;
		fileData = ControlFile.read(\modulation, type);
		if(fileData.notNil, {
			modIndex = modIndex + 1;
			ndefString = fileData.cs.replace(".map", spec.mapSpec);
			if(func.notNil, {
				fileFuncDef = fileData.def;
				getArgString = "arg " ++ fileFuncDef.argumentString ++ "; ";
				getFuncArgs = fileFuncDef.makeEnvirFromArgs;
				ndefString = "{" ++ getArgString ++ func.cs ++".(" ++ ndefString
				++ "." ++ getFuncArgs.keys.asArray.asString.squareToRound ++ ")}";
			});
			if(extraArgs.isNil, {
				compile = "Ndef('mod" ++ modIndex.cs ++ "', " ++ ndefString ++ ");";
			}, {
				compile = "Ndef('mod" ++ modIndex.cs ++ "', " ++ ndefString ++ ");" ++
				10.asAscii ++"Ndef('mod" ++ modIndex.cs ++ "').set" ++
				extraArgs.cs.squareToRound ++ ";";
			});
			ndef = compile.radcode;
			ndef.fadeTime = fadeTime;
		}, {
			"Control File not Found".radwarn;
		});
		^ndef;
	}

	*lag {arg modNum=1, key, value;
		var modNumIndex, string, ndef;
		modNumIndex = modNum-1;
		ndef = modNodes[modNumIndex][0];
		string = ndef.cs ++ ".lag(" ++ key.cs
		++ ", " ++ value.cs ++ ");";
		string.radcode;
		lagArr.do{|item| if( [item[0], item[1]] == [ndef, key], {
			lagArr.remove(item);
		}); };
		lagArr = lagArr.add([ndef, key, value]);
	}

	*set {arg modNum=1, key, value;
		var modNumIndex, string;
		modNumIndex = modNum-1;
		string = modNodes[modNumIndex][0].cs ++ ".set(" ++ key.cs
		++ ", " ++ value.cs ++ ");";
		string.radcode;
	}

	*xset {arg modNum=1, key, value;
		var modNumIndex, string;
		modNumIndex = modNum-1;
		string = modNodes[modNumIndex][0].cs ++ ".xset(" ++ key.cs
		++ ", " ++ value.cs ++ ");";
		string.radcode;
	}

	*ndefs {
		^modNodes.flop[0];
	}

	*list {
		ControlFile.read(\modulation).postln;
	}

	*read {arg type;
		ControlFile.read(\modulation, type).cs.postln;
	}

	*getPresets {var result;
		if(ModMap.lagArr.notNil, {
			result = modNodes.collect{|item, index| [item[0].key.cs, item[0].source.cs,
				item[0].controlKeysValues.cs] ++ [item[1].cs, item[2].cs]
			++ [ModMap.lagArr[index].collect({|it| it.cs }) ] };
		}, {
			result = modNodes.collect{|item, index| [item[0].key.cs, item[0].source.cs,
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
	}

	*clearLooseMods {arg action;
		var unmap, resultArr;
		{
			unmap = [true];
			while ({unmap.includes(true);}, {
				unmap = [];
				this.modNodes.do{|item|
					if(item[1].source.isNil, {
						this.unmap(item[0], item[2], nil);
						resultArr = resultArr.add(item[0]);
						unmap = unmap.add(true);
					}, {
						unmap = unmap.add(false);
					});
					Radicles.sync(server);
				};
			});
			action.(resultArr);
		}.radfork;
	}

}