// Radicles: call window commands for blocks: blk, pl/lp, in, st, pn, metro, record buffers, clock/bpm.
// Part of the Radicles class: the class and its variables are in Radicles.sc.

+ Radicles {
	*loadBlkCmds {
		this.prBlockCmds;
		this.prBlockPresetCmds;
		this.prPlayCmds;
		this.prBlockInCmds;
		this.prStopCmds;
		this.prRecBufCmds;
		this.prClockCmds;
	}

	// blksave, blkload: block presets (Document Model step 2; see RadUnitBlockPresets.sc)
	*prBlockPresetCmds {
		cW.add(\blksave, [\str, \num, \str], {|str1, num1, str2|
			RadUnit.saveBlockPreset(num1.asInteger, str2);
		}, "blksave: block, preset");

		//blksave 1 name keep [file]: keep the recording block 1 plays as a
		//file in SoundFiles/Play/recordings, then save the preset with it
		cW.add(\blksave, [\str, \num, \str, \str], {|str1, num1, str2, str3|
			if(str3 == 'keep', {
				RadUnit.saveBlockPreset(num1.asInteger, str2, keep: true);
			}, {
				("blksave " ++ num1 ++ " " ++ str2 ++ ": unknown option " ++ str3 ++ " (keep keeps the recording as a file)").radwarn;
			});
		}, "blksave: block, preset, keep (keeps the recording the block plays as a file)");

		cW.add(\blksave, [\str, \num, \str, \str, \str], {|str1, num1, str2, str3, str4|
			if(str3 == 'keep', {
				RadUnit.saveBlockPreset(num1.asInteger, str2, keep: true, fileName: str4.asString);
			}, {
				("blksave " ++ num1 ++ " " ++ str2 ++ ": unknown option " ++ str3 ++ " (keep keeps the recording as a file)").radwarn;
			});
		}, "blksave: block, preset, keep, file name (keeps the recording as recordings/<file>.wav)");

		//blksave <block definition> <preset> <library>: copy one of your
		//presets into the definition's library, to share it with the library
		cW.add(\blksave, [\str, \str, \str, \str], {|str1, str2, str3, str4|
			RadUnit.publishPreset(\block, str2, str3, str4);
		}, "blksave: block definition, preset, library (copies your preset into the library)");

		//blkload 1 warmLoop [time] [xfade|glide|none] [nobuf]: block 1
		//crossfades to the preset over its own fade time, or the time typed;
		//glide: the values glide; none, or a time of 0: at once; nobuf keeps
		//the block's sound file or table (see RadUnitBlockMorph.sc)
		Radicles.prLoadExtras(2).do{|extra|
			cW.add(\blkload, [\str, \num, \str] ++ extra, {|str1, num1, str2 ... rest|
				var words = Radicles.prLoadWords("blkload", rest, [\nobuf]);
				if(words.notNil, {
					RadUnit.loadBlockPreset(num1.asInteger, str2, words[\opts].includes(\nobuf),
						time: words[\time], shape: words[\shape]);
				});
			}, "blkload: block, preset [time] [xfade|glide|none] [nobuf] (nobuf keeps the block's sound file or table)");
		};

		cW.add(\blkload, [\str], {|str1|
			RadUnit.allPresets(\block).dopostln;
		}, "blkload: prints all block presets");

		cW.add(\blkload, [\str, \str], {|str1, str2|
			RadUnit.presetNames(\block, str2).dopostln;
		}, "blkload: block definition, its presets");
	}

	// blk, blkset, blklag, blkxset, blkget, modblkset, unmodblk
	*prBlockCmds {
		//blocks
		cW.add(\blk, [\str, \str], {|str1, str2|
			case
			{str2 == 'add'} {Block.add(1);}
			{str2 == 'clock'} {Block.clock;}
			{str2 == 'play'} {Block.playNdefs;}
			{str2 == 'ply'} {Block.playNdefs;}
			{str2 == 'bpm'} {Block.bpm;}
			{str2 == 'sstart'} {Block.syncStart;}
			{str2 == 'ndef'} {Block.ndef;}
			{str2 == 'blocks'} {Block.blocks;}
			{str2 == 'clear'} {Block.clear;}
			;
		}, "block: ['add', 'clock']");

		cW.add(\blk, [\str, \str, \num], {|str1, str2, num|
			case
			{str2 == 'add'} {Block.add(num);}
			{str2 == 'addn'} {Block.addNum(num);}
			{str2 == 'rm'} {Block.remove(num);}
			{str2 == 'stop'} {Block.stop(num);}
			{str2 == 'bpm'} {Block.tempo(num);}
			{str2 == 'tempo'} {Block.tempo(num);}
			{str2 == 'sdiv'} {Block.schedDiv = num;}
			;
		}, "block: ['add', 'addn', 'rm', 'stop'], [channels, number, block, block]");

		cW.add(\blk, [\str, \str, \num, \num], {|str1, str2, num1, num2|
			case
			{str2 == 'addn'} {Block.addNum(num1, num2);}
			{str2 == 'stop'} {Block.stop(num1, num2);}
			;
		}, "block: ['addn', 'stop'], [numer, block], [channels, fadeOut]");

		cW.add(\blk, [\str, \num, \str], {|str1, num, str2|
			Block.play(num, str2);
		}, "block: blockNum, blockName");

		cW.add(\blk, [\str, \num, \str, \str], {|str1, num, str2, str3|
			var buffer;
			//a sound file, @N, a wavetable or a loaded buffer's tag (Block.bufferArg)
			buffer = Block.bufferArg(str2, str3);
			Block.play(num, str2, buffer[0], data: buffer[1]);
		}, "block: blockNum, blockName, buffer");

		cW.add(\blk, [\str, \num, \str, \arr], {|str1, num, str2, arr|
			Block.play(num, str2, extraArgs: arr);
		}, "block: blockNum, blockName, extraArgs");

		cW.add(\blk, [\str, \num, \str, \str, \arr], {|str1, num, str2, str3, arr|
			Block.play(num, str2, str3, arr);
		}, "block: blockNum, blockName, buffer, extraArgs");

		cW.add(\blk, [\str, \num, \str, \str, \str], {|str1, num, str2, str3, str4|
			Block.play(num, str2, str3, str4);
		}, "block: blockNum, blockName, extraArgs");
		//blk ply 1 pattern nobuf [ [\note, \seq, [10,6,2,2]], [\dur, 0.5], [\instrument, \perkysine] ]
		//rounting blocks to assemblage
		cW.add(\blk, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			if(str2 == '<>', {
				if(aZ.notNil, {
					aZ.input(Block.ndefOf(num1), \track, num2);
					aZ.mixWinBool({aZ.refreshMixGUI;});
				}, {
					"could not find assemblage".radwarn;
				});
			});
		});
		cW.add(\blk, [\str, \dash, \str, \num], {|str1, arr, str2, num2|
			var ndefArr;
			if(str2 == '<>', {
				if(aZ.notNil, {
					ndefArr = arr.collect{|item| Block.ndefOf(item) };
					aZ.input(ndefArr, \track, num2);
					aZ.mixWinBool({aZ.refreshMixGUI;});
				}, {
					"could not find assemblage".radwarn;
				});
			});
		});
		cW.add(\blk, [\str, \dash, \str, \dash], {|str1, arr1, str2, arr2|
			var ndefArr;
			if(str2 == '<>', {
				if(aZ.notNil, {
					arr1.do{|item, index|
						aZ.input(Block.ndefOf(item), \track, arr2[index]);
					};
					aZ.mixWinBool({aZ.refreshMixGUI;});
				}, {
					"could not find assemblage".radwarn;
				});
			});
		});

		cW.add(\blkset, [\str, \num], {|str1, num1|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Block.ndefs[thisIndex].getKeysValues.select{|pair|
				Assemblage.paramKeys(Block.ndefs[thisIndex]).includes(pair[0]) }.radpostwarn;
		}, "blocksetn: blk, arg");

		cW.add(\blkset, [\str, \num, \num], {|str1, num1, num2|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Block.ndefs[thisIndex].getKeysValues.select{|pair|
				Assemblage.paramKeys(Block.ndefs[thisIndex]).includes(pair[0]) }[num2-1][1].radpostwarn;
		}, "blocksetn: blk, arg");

		cW.add(\blkset, [\str, \num, \num, \num], {|str1, num1, num2, num3|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Assemblage.paramKeys(Block.ndefs[thisIndex])[num2-1];
			Block.set(num1, [thisKey, num3]);
		}, "blocksetn: blk, arg");

		cW.add(\blkset, [\str, \num, \str, \num], {|str1, num1, str2, num3|
			Block.set(num1, [str2, num3]);
		}, "blocksetn: blk, arg");

		cW.add(\blkset, [\str, \num, \num, \str], {|str1, num1, num2, str2|
			var thisIndex, thisKey, modArgs, modifier;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Assemblage.paramKeys(Block.ndefs[thisIndex])[num2-1];
			modArgs = str2.asString.radStringMod;
			if(HIDMap.getHIDType(modArgs[0]).notNil, {modifier = \hid}, {modifier = \mod});
			Block.modBlk(num1, thisKey, modArgs[0], modArgs[1], modifier: modifier);
		}, "blocksetn: blk, arg");

		cW.add(\blkset, [\str, \num, \str, \str], {|str1, num1, str2, str3|
			var modArgs, modifier;
			modArgs = str3.asString.radStringMod;
			if(HIDMap.getHIDType(modArgs[0]).notNil, {modifier = \hid}, {modifier = \mod});
			Block.modBlk(num1, str2, modArgs[0], modArgs[1], modifier: modifier);
		}, "blocksetn: blk, arg");

		// The times a block's parameters travel over, as fxlag for effects
		// (docs/design/lags-blocks-effects.md):
		//   blklag            posts the blocks' lag time
		//   blklag 4          the blocks' lag time: every parameter that is on
		//   blklag 1 on       block 1's parameters that can travel, on; off
		//   blklag 1 4        its parameters that are on: 4 s
		//   blklag 1 freq 4   one parameter (by name or number)
		//   blklag 1 exc [freq,mul]   those off; inc: only those on
		//   blklags 1 [4,1,0]         times by position
		//   blkset 1 freq 800 4       a value, and the time of that one move
		//   blkgetlag 1               each parameter that can travel, with its time
		cW.add(\blklag, [\str], {|str1|
			Radicles.blkLag.radpostwarn;
		}, "blklag: (posts the blocks' lag time)");
		cW.add(\blklag, [\str, \num], {|str1, num1|
			Block.setLag(num1);
		}, "blklag: time (every block parameter that is on, and what is switched on later)");
		cW.add(\blklag, [\str, \num, \str], {|str1, num1, str2|
			Block.lagMode(num1, str2.asSymbol);
		}, "blklag: blk, on|off");
		cW.add(\blklag, [\str, \num, \num], {|str1, num1, num2|
			Block.lagMode(num1, num2.max(0));
		}, "blklag: blk, time (its parameters that are on)");
		cW.add(\blklag, [\str, \num, \str, \arr], {|str1, num1, str2, arr1|
			Block.lagMode(num1, str2.asSymbol, arr1);
		}, "blklag: blk, exc|inc, [parameters]");
		cW.add(\blklags, [\str, \num, \arr], {|str1, num1, arr1|
			Block.lags(num1, arr1);
		}, "blklags: blk, [times by position]");
		cW.add(\blkgetlag, [\str, \num], {|str1, num1|
			var thisIndex = Block.indexOfBlock(num1);
			if(thisIndex.notNil, {
				Assemblage.lagParams(Block.ndefs[thisIndex]).collect{|key|
					[key, Assemblage.unitLag(Block.ndefs[thisIndex], key)] }.flat.radpostwarn;
			}, { "Block not found".radwarn });
		}, "blkgetlag: blk (each parameter that can travel, with its time)");
		cW.add(\blkset, [\str, \num, \num, \num, \num], {|str1, num1, num2, num3, num4|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			if(thisIndex.isNil, { "Block not found".radwarn }, {
				thisKey = Assemblage.paramKeys(Block.ndefs[thisIndex])[num2-1];
				Block.set(num1, [thisKey, num3], time: num4.max(0));
			});
		}, "blkset: blk, arg, val, time");
		cW.add(\blkset, [\str, \num, \str, \num, \num], {|str1, num1, str2, num3, num4|
			Block.set(num1, [str2, num3], time: num4.max(0));
		}, "blkset: blk, arg, val, time");

		cW.add(\blklag, [\str, \num, \num, \num], {|str1, num1, num2, num3|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Assemblage.paramKeys(Block.ndefs[thisIndex])[num2-1];
			Block.lag(num1, [thisKey, num3]);
		}, "blocksetn: blk, arg");

		cW.add(\blklag, [\str, \num, \str, \num], {|str1, num1, str2, num3|
			Block.lag(num1, [str2, num3]);
		}, "blocklag: blk, arg");

		cW.add(\blkxset, [\str, \num, \num, \num], {|str1, num1, num2, num3|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Assemblage.paramKeys(Block.ndefs[thisIndex])[num2-1];
			Block.xset(num1, [thisKey, num3]);
		}, "blocksetn: blk, arg");

		cW.add(\blkxset, [\str, \num, \str, \num], {|str1, num1, str2, num3|
			var thisIndex;
			thisIndex = Block.indexOfBlock(num1);
			Block.xset(num1, [str2, num3]);
		}, "blocksetn: blk, arg");

		cW.add(\blksetn, [\str, \num, \arr], {|str1, num1, arr1|
			Block.set(num1, arr1);
		}, "blocksetn: blk, arg");

		cW.add(\blkxsetn, [\str, \num, \arr], {|str1, num1, arr1|
			Block.xset(num1, arr1);
		}, "blockxsetn: blk, arg");

		cW.add(\blklagn, [\str, \num, \arr], {|str1, num1, arr1|
			Block.lag(num1, arr1);
		}, "blocksetn: blk, val");

		//blkget 1 position: where block 1 plays, in seconds of its file
		//(sound-file blocks that report it; see RadPosition)
		cW.add(\blkget, [\str, \num, \str], {|str1, num1, str2|
			if(str2 == 'position', {
				Block.position(num1.asInteger, {|seconds|
					var dur = Block.bufferOf(num1.asInteger) !? {|b| b.duration };
					if(seconds.isNil, {
						("block" ++ num1 ++ " reports no position (sound-file blocks such as play and loop do)").radwarn;
					}, {
						("// block" ++ num1 ++ " position: " ++ seconds.round(0.001) ++ " s"
							++ (dur !? {|d| " of " ++ d.round(0.001) ++ " s" } ? "")).radpost;
					});
				});
			}, {
				("blkget " ++ num1 ++ " " ++ str2 ++ ": unknown (position)").radwarn;
			});
		}, "blkget: block, position");

		cW.add(\blkget, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			Block.set(num1, [str2, num2]);
		}, "blocksetn: blk, arg");

		cW.add(\modblkset, [\str, \num, \num], {|str1, num1, num2|
			Block.getBlkMod(num1, num2);
		}, "modblockget: blk, arg");

		cW.add(\modblkset, [\str, \num, \str], {|str1, num1, str2|
			Block.getBlkMod(num1, str2);
		}, "modblockget: blk, arg");

		cW.add(\modblkset, [\str, \num, \num, \arr], {|str1, num1, num2, arr1|
			Block.setBlkMod(num1, num2, arr1);
		}, "modblockset: blk, arg");

		cW.add(\modblkset, [\str, \num, \str, \arr], {|str1, num1, str2, arr1|
			Block.setBlkMod(num1, str2, arr1);
		}, "mod block set: blk, arg");

		cW.add(\blkgetspec, [\str, \num, \num], {|str1, num1, num2|
			var thisIndex, thisKey;
			thisIndex = Block.indexOfBlock(num1);
			thisKey = Assemblage.paramKeys(Block.ndefs[thisIndex])[num2-1];
			Block.getSpec(num1, thisKey).radpostwarn;
		}, "blocksetn: blk, arg");

		cW.add(\blkgetspec, [\str, \num, \str], {|str1, num1, str2|
			Block.getSpec(num1, str2).radpostwarn;
		}, "blocksetn: blk, arg");

		cW.add(\blkgui, [\str, \num], {|str1, num1|
			if(aZ.notNil, {
				aZ.sourceGUI(Ndef(("block" ++ num1).asSymbol));
			}, {
				"could not find assemblage".radwarn;
			});
		}, "blkgui: blockNum (opens the block's argument window)");

		cW.add(\unmodblk, [\str, \num, \num], {|str1, num1, num2|
			Block.unmodBlk(num1, num2);
		}, "unmodblk: blkNum, arg");

		cW.add(\unmodblk, [\str, \num, \str], {|str1, num1, str2|
			Block.unmodBlk(num1, str2);
		}, "unmodblk: blkNum, arg");

		cW.add(\unmodblk, [\str, \num, \num, \num], {|str1, num1, num2, num3|
			Block.unmodBlk(num1, num2, num3);
		}, "unmodblk: blkNum, arg");

		cW.add(\unmodblk, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			Block.unmodBlk(num1, str2, num2);
		}, "unmodblk: blkNum, arg");
	}

	// pl, lp and their 2/pv forms
	*prPlayCmds {
		//blk shortcuts
		cW.add(\pl, [\str, \num, \str], {|str1, num1, str2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \play, str2);
			}, {
				Block.play(num1, \play, Block.recBuf(string.divNumStr[1]););
			});
		}, "pl: block, buffer");
		cW.add(\pl2, [\str, \num, \str], {|str1, num1, str2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \play2, str2);
			}, {
				Block.play(num1, \play2, Block.recBuf(string.divNumStr[1]););
			});
		}, "pl2: block, buffer");
		cW.add(\lp, [\str, \num, \str], {|str1, num1, str2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \loop, str2);
			}, {
				Block.play(num1, \loop, Block.recBuf(string.divNumStr[1]););
			});
		}, "lp: block, buffer");
		cW.add(\lp2, [\str, \num, \str], {|str1, num1, str2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \loop2, str2);
			}, {
				Block.play(num1, \loop2, Block.recBuf(string.divNumStr[1]););
			});
		}, "lp2: block, buffer");
		cW.add(\plpv, [\str, \num, \str], {|str1, num1, str2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \playpv, str2);
			}, {
				Block.play(num1, \playpv, Block.recBuf(string.divNumStr[1]););
			});
		}, "plpv: block, buffer");
		cW.add(\lppv, [\str, \num, \str], {|str1, num1, str2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \looppv, str2);
			}, {
				Block.play(num1, \looppv, Block.recBuf(string.divNumStr[1]););
			});
		}, "lppv: block, buffer");

		cW.add(\pl, [\str,  \num, \str, \arr], {|str1, num1, str2, arr1|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \play, str2, arr1);
			}, {
				Block.play(num1, \play, Block.recBuf(string.divNumStr[1]), arr1);
			});
		}, "pl: block, buffer, extraArgs]");
		cW.add(\lp, [\str,  \num, \str, \arr], {|str1, num1, str2, arr1|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \loop, str2, arr1);
			}, {
				Block.play(num1, \loop, Block.recBuf(string.divNumStr[1]), arr1);
			});
		}, "lp: block, buffer, extraArgs]");

		cW.add(\plpv, [\str,  \num, \str, \arr], {|str1, num1, str2, arr1|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \playpv, str2, arr1);
			}, {
				Block.play(num1, \playpv, Block.recBuf(string.divNumStr[1]), arr1);
			});
		}, "plpv: block, buffer, extraArgs]");
		cW.add(\lppv, [\str,  \num, \str, \arr], {|str1, num1, str2, arr1|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \looppv, str2, arr1);
			}, {
				Block.play(num1, \looppv, Block.recBuf(string.divNumStr[1]), arr1);
			});
		}, "lppv: block, buffer, extraArgs]");

		cW.add(\pl, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \play, str2, [\rate, num2]);
			}, {
				Block.play(num1, \play, Block.recBuf(string.divNumStr[1]), [\rate, num2]);
			});
		}, "pl: block, buffer, rate");
		cW.add(\lp, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \loop, str2, [\rate, num2]);
			}, {
				Block.play(num1, \loop, Block.recBuf(string.divNumStr[1]), [\rate, num2]);
			});
		}, "lp: block, buffer, rate");

		cW.add(\plpv, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \playpv, str2, [\rate, num2]);
			}, {
				Block.play(num1, \playpv, Block.recBuf(string.divNumStr[1]), [\rate, num2]);
			});
		}, "plpv: block, buffer, rate");
		cW.add(\lppv, [\str, \num, \str, \num], {|str1, num1, str2, num2|
			var string;
			string = str2.asString;
			if(string[0].ascii != 64, {
				Block.play(num1, \looppv, str2, [\rate, num2]);
			}, {
				Block.play(num1, \looppv, Block.recBuf(string.divNumStr[1]), [\rate, num2]);
			});
		}, "lppv: block, buffer, rate");
	}

	// in, in2, blkn
	*prBlockInCmds {
		cW.add(\in, [\str, \num, \str, \str, \num], {|str1, num1, str2, str3, num2|
			if((str2 == '<>').and(str3 == 'blk'), {
				Block.play(num2, \audioin, \nobuf, [\bus, num1]);
			});
		}, "audioin: bus, block");
		cW.add(\in, [\str, \num, \num], {|str1, num1, num2|
			Block.play(num2, \audioin, \nobuf, [\bus, num1]);
		}, "audioin: bus, block");
		cW.add(\in2, [\str, \num, \num], {|str1, num1, num2|
			Block.play(num2, \audioin2, \nobuf, [\bus, num1]);
		}, "audioin: bus, block");
		cW.add(\in2, [\str, \num, \num, \num], {|str1, num1, num2, num3|
			Block.play(num2, \audioin2, \nobuf, [\bus, num1, \pan, num3]);
		}, "audioin: bus, block");
		cW.add(\blkn, [\str, \num], {|str1, num1|
			Block.addNum(num1);
		}, "blkn: blockNum");
		cW.add(\blkn, [\str, \num, \num], {|str1, num1, num2|
			Block.addNum(num1, num2);
		}, "blkn: blockNum, chans");
	}

	// st, pn, metro
	*prStopCmds {
		cW.add(\st, [\str, \num], {|str1, num1|
			Block.stop(num1);
		}, "stop: blockNum");
		cW.add(\st, [\str, \dash], {|str1, dash|
			dash.do{|item|
				Block.stop(item);
			};
		}, "stop: blockNum");
		cW.add(\st, [\str, \arr], {|str1, arr1|
			arr1.do{|item|
				Block.stop(item);
			};
		}, "stop: blockNum");
		cW.add(\st, [\str, \num, \num], {|str1, num1, num2|
			Block.stop(num1, num2);
		}, "stop: blockNum");
		cW.add(\st, [\str, \dash, \num], {|str1, dash, num1|
			dash.do{|item|
				Block.stop(item, num1);
			};
		}, "stop: blockNum");
		cW.add(\st, [\str, \arr, \num], {|str1, arr1, num1|
			arr1.do{|item|
				Block.stop(item, num1);
			};
		}, "stop: blockNum");

		cW.add(\pn, [\str, \num, \str], {|str1, num, str2|
			Block.play(num, \pattern, \nobuf, str2);
		}, "pn: blockNum, patternPreset");

		cW.add(\pn, [\str, \num, \arr], {|str1, num, arr|
			Block.play(num, \pattern, \nobuf, arr);
		}, "pn: blockNum, patternArr");

		cW.add(\metro, [\str, \num], {|str, num|
			Block.play(num, \pattern, \nobuf, [[\instrument, \metro]]);
		});
	}

	// record buffers: @, sr, lr, or/ol, timed tsr/tlr/tor/tol, lt, wr, fr
	*prRecBufCmds {
		cW.add('@', [\str], {|str1|
			Block.recBufInfo.dopostln;
		}, "print all recbufs");

		cW.add('@', [\str, \num], {|str1, num1|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRec(num1/bpm);
		}, "record buffer: seconds");

		cW.add('@', [\str, \num, \num], {|str1, num1, num2|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRec(num1/bpm, num2);
		}, "record buffer: seconds, channels");

		cW.add('@', [\str, \num, \num, \str2], {|str1, num1, num2, str2|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRec(num1/bpm, num2, str2);
		}, "record buffer: seconds, channels, format");

		cW.add('@pv', [\str, \num], {|str1, num1|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRec(num1/bpm, format: 'pv');
		}, "record buffer: seconds");

		cW.add('@pv', [\str, \num, \num], {|str1, num1, num2|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRec(num1/bpm, num2, 'pv');
		}, "record buffer: seconds, channels");

		cW.add('@n', [\str, \num, \num], {|str1, num1, num2|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRecNum(num1, num2/bpm);
		}, "record buffers: number, seconds");

		cW.add('@n', [\str, \num, \num, \num], {|str1, num1, num2, num3|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRecNum(num1, num2/bpm, num3);
		}, "record buffers: number, seconds");

		cW.add('@npv', [\str, \num, \num], {|str1, num1, num2|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRecNum(num1, num2/bpm, format: 'pv');
		}, "record buffers: number, seconds");

		cW.add('@npv', [\str, \num, \num, \num], {|str1, num1, num2, num3|
			var bpm;
			if(Ndef('metronome').clock.notNil, {
				bpm = Ndef('metronome').clock.tempo;
			}, {bpm = 1});
			Block.addRecNum(num1, num2/bpm, num3, 'pv');
		}, "record buffers: number, seconds");

		cW.add('sr', [\str, \str], {|str1, str2|
			Block.rec(str2.asString.divNumStr[1]);
		}, "start recording: rec buffer");

		cW.add('sr', [\str, \str, \num], {|str1, str2, num1|
			Block.rec(str2.asString.divNumStr[1], num1);
		}, "start recording: rec buffer, input");

		cW.add('sr', [\str, \str, \num, \num, \num], {|str1, str2, num1, num2, num3|
			Block.rec(str2.asString.divNumStr[1], num1, 0, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('sr', [\str, \str, \str], {|str1, str2, str3|
			Block.rec(str2.asString.divNumStr[1], Ndef(str3));
		}, "start recording: rec buffer, input");

		cW.add('sr', [\str, \str, \str, \num, \num], {|str1, str2, str3, num1, num2|
			Block.rec(str2.asString.divNumStr[1], Ndef(str3), 0, num1, num2);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('sr', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.rec(str2.asString.divNumStr[1], Ndef(ndef));
		}, "start recording: rec buffer, input");

		cW.add('sr', [\str, \str, \str, \num, \num, \num], {|str1, str2, str3, num1, num2, num3|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol};
			Block.rec(str2.asString.divNumStr[1], Ndef(ndef), 0, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('lr', [\str, \str], {|str1, str2|
			Block.rec(str2.asString.divNumStr[1], 1, 1);
		}, "loop recording: rec buffer, input");

		cW.add('lr', [\str, \str, \num], {|str1, str2, num1|
			Block.rec(str2.asString.divNumStr[1], num1, 1);
		}, "loop recording: rec buffer, input");

		cW.add('lr', [\str, \str, \num, \num, \num], {|str1, str2, num1, num2, num3|
			Block.rec(str2.asString.divNumStr[1], num1, 1, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('lr', [\str, \str, \str], {|str1, str2, str3|
			Block.rec(str2.asString.divNumStr[1], Ndef(str3), 1);
		}, "loop recording: rec buffer, input");

		cW.add('lr', [\str, \str, \str, \num, \num], {|str1, str2, str3, num1, num2|
			Block.rec(str2.asString.divNumStr[1], Ndef(str3), 1, num1, num2);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('lr', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.rec(str2.asString.divNumStr[1], Ndef(ndef), 1);
		}, "start recording: rec buffer, input");

		cW.add('lr', [\str, \str, \str, \num, \num, \num], {|str1, str2, str3, num1, num2, num3|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol};
			Block.rec(str2.asString.divNumStr[1], Ndef(ndef), 1, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('or', [\str, \str], {|str1, str2|
			Block.rec(str2.asString.divNumStr[1], 1, 0, 0.5, 0.5);
		}, "overdub recording: rec buffer, input");

		cW.add('ol', [\str, \str], {|str1, str2|
			Block.rec(str2.asString.divNumStr[1], 1, 1, 0.5, 0.5);
		}, "overdub loop recording: rec buffer, input");

		cW.add('or', [\str, \str, \num], {|str1, str2, num1|
			Block.rec(str2.asString.divNumStr[1], num1, 0, 0.5, 0.5);
		}, "overdub recording: rec buffer, input");

		cW.add('ol', [\str, \str, \num], {|str1, str2, num1|
			Block.rec(str2.asString.divNumStr[1], num1, 1, 0.5, 0.5);
		}, "overdub loop recording: rec buffer, input");

		cW.add('or', [\str, \str, \str], {|str1, str2, str3|
			Block.rec(str2.asString.divNumStr[1], Ndef(str3), 0, 0.5, 0.5);
		}, "overdub recording: rec buffer, input");

		cW.add('ol', [\str, \str, \str], {|str1, str2, str3|
			Block.rec(str2.asString.divNumStr[1], Ndef(str3), 1, 0.5, 0.5);
		}, "overdub loop recording: rec buffer, input");

		cW.add('or', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.rec(str2.asString.divNumStr[1], Ndef(ndef), 0, 0.5, 0.5);
		}, "start recording: rec buffer, input");

		cW.add('ol', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.rec(str2.asString.divNumStr[1], Ndef(ndef), 1, 0.5, 0.5);
		}, "start recording: rec buffer, input");
		//timed
		cW.add('tsr', [\str, \str], {|str1, str2|
			Block.recTimer(str2.asString.divNumStr[1]);
		}, "start recording: rec buffer");

		cW.add('tsr', [\str, \str, \num], {|str1, str2, num1|
			Block.recTimer(str2.asString.divNumStr[1], num1);
		}, "start recording: rec buffer, input");

		cW.add('tsr', [\str, \str, \num, \num, \num], {|str1, str2, num1, num2, num3|
			Block.recTimer(str2.asString.divNumStr[1], num1, 0, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('tsr', [\str, \str, \str], {|str1, str2, str3|
			Block.recTimer(str2.asString.divNumStr[1], Ndef(str3));
		}, "start recording: rec buffer, input");

		cW.add('tsr', [\str, \str, \str, \num, \num], {|str1, str2, str3, num1, num2|
			Block.recTimer(str2.asString.divNumStr[1], Ndef(str3), 0, num1, num2);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('tsr', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.recTimer(str2.asString.divNumStr[1], Ndef(ndef));
		}, "start recording: rec buffer, input");

		cW.add('tsr', [\str, \str, \str, \num, \num, \num], {|str1, str2, str3, num1, num2, num3|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol};
			Block.recTimer(str2.asString.divNumStr[1], Ndef(ndef), 0, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('tlr', [\str, \str], {|str1, str2|
			Block.recTimer(str2.asString.divNumStr[1], 1, 1);
		}, "loop recording: rec buffer, input");

		cW.add('tlr', [\str, \str, \num], {|str1, str2, num1|
			Block.recTimer(str2.asString.divNumStr[1], num1, 1);
		}, "loop recording: rec buffer, input");

		cW.add('tlr', [\str, \str, \num, \num, \num], {|str1, str2, num1, num2, num3|
			Block.recTimer(str2.asString.divNumStr[1], num1, 1, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('tlr', [\str, \str, \str], {|str1, str2, str3|
			Block.recTimer(str2.asString.divNumStr[1], Ndef(str3), 1);
		}, "loop recording: rec buffer, input");

		cW.add('tlr', [\str, \str, \str, \num, \num], {|str1, str2, str3, num1, num2|
			Block.recTimer(str2.asString.divNumStr[1], Ndef(str3), 1, num1, num2);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('tlr', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.recTimer(str2.asString.divNumStr[1], Ndef(ndef), 1);
		}, "start recording: rec buffer, input");

		cW.add('tlr', [\str, \str, \str, \num, \num, \num], {|str1, str2, str3, num1, num2, num3|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol};
			Block.recTimer(str2.asString.divNumStr[1], Ndef(ndef), 1, num2, num3);
		}, "start recording: rec buffer, input, recLevel, pre");

		cW.add('tor', [\str, \str], {|str1, str2|
			Block.recTimer(str2.asString.divNumStr[1], 1, 0, 0.5, 0.5);
		}, "overdub recording: rec buffer, input");

		cW.add('tol', [\str, \str], {|str1, str2|
			Block.recTimer(str2.asString.divNumStr[1], 1, 1, 0.5, 0.5);
		}, "overdub loop recording: rec buffer, input");

		cW.add('tor', [\str, \str, \num], {|str1, str2, num1|
			Block.recTimer(str2.asString.divNumStr[1], num1, 0, 0.5, 0.5);
		}, "overdub recording: rec buffer, input");

		cW.add('tol', [\str, \str, \num], {|str1, str2, num1|
			Block.recTimer(str2.asString.divNumStr[1], num1, 1, 0.5, 0.5);
		}, "overdub loop recording: rec buffer, input");

		cW.add('tor', [\str, \str, \str], {|str1, str2, str3|
			Block.recTimer(str2.asString.divNumStr[1], Ndef(str3), 0, 0.5, 0.5);
		}, "overdub recording: rec buffer, input");

		cW.add('tol', [\str, \str, \str], {|str1, str2, str3|
			Block.recTimer(str2.asString.divNumStr[1], Ndef(str3), 1, 0.5, 0.5);
		}, "overdub loop recording: rec buffer, input");

		cW.add('tor', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.recTimer(str2.asString.divNumStr[1], Ndef(ndef), 0, 0.5, 0.5);
		}, "start recording: rec buffer, input");

		cW.add('tol', [\str, \str, \str, \num], {|str1, str2, str3, num1|
			var ndef;
			case
			{str3 == 't'} {ndef = ("track" ++ num1).asSymbol}
			{str3 == 'b'} {ndef = ("bus" ++ num1).asSymbol}
			{str3 == 'm'} {ndef = ("master" ++ num1).asSymbol}
			;
			Block.recTimer(str2.asString.divNumStr[1], Ndef(ndef), 1, 0.5, 0.5);
		}, "start recording: rec buffer, input");

		cW.add('lt', [\str, \num], {|str1, num1|
			Block.loopTimer(num1);
		}, "loop timer: block num");

		//

		cW.add('wr', [\str, \str], {|str1, str2|
			var dash, timestamp, recPath;
			dash = "/";
			timestamp = Date.localtime.format("%d_%m_%Y_%H_%M_%S");
			Platform.case(
				\windows,   {dash = "\\"; }
			);
			recPath = Radicles.soundFilePath ++ dash ++  "Record" ++ dash;
			(BStore.buffStrByID(Block.recBuf(str2.asString.divNumStr[1])) ++ ".write(\"" ++ recPath ++ timestamp ++ ".wav\", \"wav\", \"int16\")").radcode;
		}, "write rec buffer to file: rec buffer, input");

		cW.add('@wr', [\str], {|str1|
			var dash, timestamp, recPath;
			dash = "/";
			timestamp = Date.localtime.format("%d_%m_%Y_%H_%M_%S");
			Platform.case(
				\windows,   {dash = "\\"; }
			);
			recPath = Radicles.soundFilePath ++ dash ++  "Record" ++ dash;
			Block.recbuffers.do{|item, index|
				(BStore.buffStrByID(item) ++ ".write(\"" ++ recPath ++ timestamp ++ index.cs ++
					".wav\", \"wav\", \"int16\")").radcode;
			};
		}, "write rec buffer to file: rec buffer, input");

		cW.add('fr', [\str, \str], {|str1, str2|
			var num, recBuf;
			num = str2.asString.divNumStr[1];
			recBuf = Block.recBuf(num);
			//(its recording's file goes too: step 6 piece 7a)
			RadRecordings.freed(recBuf);
			BStore.removeID(recBuf);
			Block.recbuffers.remove(recBuf);
			if(recBuf.notNil, {
				Block.recBufInfo.removeAt((num-1));
			}, {
				"Buffer doesn\'t exist".radwarn;
			});
		}, "free rec buffer to file: rec buffer, input");
	}

	// clock, bpm, beats
	*prClockCmds {
		cW.add('clock', [\str], {|str1|
			Block.clock;
		}, "starts a clock");

		cW.add('bpm', [\str], {|str1|
			("bpm: " ++ Block.bpm).radpostwarn;
		}, "starts a clock");

		cW.add('bpm', [\str, \num], {|str1, num1|
			Block.tempo(num1);
		}, "set bpm");

		cW.add('beats', [\str], {|str1|
			Radicles.schedCount({|a| "stop".postln; Radicles.beatsFuncArr = [] }, 1, 1, false);
		}, "stop counting beats");

		cW.add('beats', [\str, \num], {|str1, num1|
			Radicles.schedCount({|a|
				a.postln;
				if(Radicles.beatsFuncArr.notNil, {
					Radicles.beatsFuncArr.do{|item| item.(a) };
				});
			}, 1, num1, true);
		}, "start counding beats: count");
	}
}
