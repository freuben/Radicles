Block : Radicles {classvar stopFades, <lastDefs, blockRecords, <blockCount=1,
	<>recbuffers, <recNdefs, <recBlocks, <recBlockCount=1, <recBufInfo, timeInfo,
	<pattCount=1, startTickets, <>wavetableSize=2048, liveBuffers,positionBuses, making, heldBufs, leaving,
	pattSpecs;

	// One record per block, kept by its tag (5b, piece 6,
	// docs/design/step5b-structure-by-name.md): block3: (ndef:, channels:,
	// live:, cond:). live is what the block plays ([tag, name, buffer, data],
	// nil when stopped); cond is what a start in sync waits for. A start takes
	// the record once and keeps it across its waits, so a block removed
	// meanwhile moves nothing under it. ndefs, blocks, liveBlocks and timecond
	// are answers worked out from the records in number order, for what still
	// reads them by place; nil before the first block is made.
	*record {arg block;
		if(block.isNumber.not or: { blockRecords.isNil }, { ^nil });
		^blockRecords[("block" ++ block.asInteger).asSymbol]
	}

	*prRecordsInOrder {
		^blockRecords !? {|recs|
			recs.keys.asArray.sort{|a, b| a.asString.divNumStr[1].asInteger < b.asString.divNumStr[1].asInteger }
			.collect{|tag| recs[tag] }
		}
	}

	// a block made while another command was making the same number (blk
	// add, and blk N on that number, given at once) keeps the record made
	// first: what it plays is not lost
	*prNewRecord {arg ndef, channels;
		blockRecords = blockRecords ?? { IdentityDictionary.new };
		if(blockRecords[ndef.key].isNil, {
			blockRecords[ndef.key] = (ndef: ndef, channels: channels, cond: Condition(false));
		});
	}

	*ndefs { ^this.prRecordsInOrder !? {|recs| recs.collect{|rec| rec[\ndef] } } }
	*blocks { ^this.prRecordsInOrder !? {|recs| recs.collect{|rec| [rec[\ndef].key, rec[\channels]] } } }
	*liveBlocks { ^this.prRecordsInOrder !? {|recs| recs.collect{|rec| rec[\live] } } }
	*timecond { ^this.prRecordsInOrder !? {|recs| recs.collect{|rec| rec[\cond] } } }

	*add {arg channels=1, action;
		var ndefTag, ndefCS1, ndefCS2;
		{
		ndefTag = ("block" ++ blockCount).asSymbol;
		blockCount = blockCount + 1;
		ndefCS1 = "Ndef.ar(";
		ndefCS1 = (ndefCS1 ++ ndefTag.cs ++ ", " ++ channels.cs ++ ");");
		ndefCS1.radcode;
		Radicles.sync(server);
		ndefCS2 = ("Ndef(" ++ ndefTag.cs ++ ").fadeTime = " ++ fadeTime.cs ++ ";");
		ndefCS2.radcode;
			Radicles.sync(server);
		this.prNewRecord(Ndef(ndefTag), channels);
			action.(Ndef(ndefTag));
		}.radfork;
	}

	*addNum {arg number, channels=1, action;
		var thisChan, cond, arr;
		{
		cond = Condition(false);
		number.do{|index|
				cond.test = false;
			if(channels.isArray, {thisChan = channels[index]}, {thisChan = channels});
				this.add(thisChan, {|val| cond.test = true; cond.signal; arr = arr.add(val) });
			Radicles.await(cond, "adding a block");
		};
			action.(arr);
		}.radfork;
	}

	*addAll {arg arr, action;
		var cond, ndefArr;
		{
		cond = Condition(false);
		arr.do{|item|
				cond.test = false;
			this.add(item, {|val| cond.test = true; cond.signal; ndefArr = ndefArr.add(val) });
			Radicles.await(cond, "adding a block");
		};
			action.(ndefArr);
	}.radfork;
	}

	// A block keeps its number for the whole session: the block typed as N is
	// the one named blockN, wherever it sits in the lists once another block
	// has been removed (decided 18 Nov 2026; play, stop and remove counted
	// positions before, while blkset, the presets and the posted code went by
	// name). These answer nil when there is no such block.
	*indexOfBlock {arg block;
		var tag, list = this.ndefs;
		if(block.isNumber.not or: { list.isNil }, { ^nil });
		tag = ("block" ++ block.asInteger).asSymbol;
		^list.detectIndex{|ndef| ndef.key == tag };
	}

	*ndefOf {arg block;
		^this.record(block) !? {|rec| rec[\ndef] };
	}

	// the number of the block at a place in the lists (block3 -> 3)
	*numberAt {arg index;
		^(this.ndefs ? [])[index] !? {|ndef| ndef.key.asString.divNumStr[1].asInteger };
	}

	// Make the block with this number (blockN) when it isn't there: after it
	// was removed, or a number that never existed. It goes into the lists in
	// number order. It is connected to the track with its number when that
	// track exists and nothing feeds it (as start sets blocks up); otherwise
	// it is left unconnected, and a note says so. Call inside a Routine.
	// A session's load (step 6, piece 5) gives the block's channels as they
	// were saved (chans) and connects the blocks itself, by the strips'
	// inputs (connect false: not connected here, and no note).
	*make {arg block, chans, connect = true;
		var tag, ndef, channels = 1, trackKey, connected = false;
		block = block.asInteger;
		tag = ("block" ++ block).asSymbol;
		trackKey = ("track" ++ block).asSymbol;
		if(chans.notNil, { channels = chans }, {
		if(aZ.notNil and: { (aZ.trackNames ? []).includes(trackKey) }, {
			channels = Ndef(("inTrack" ++ block).asSymbol).numChannels ? 1;
		});
		});
		("Ndef.ar(" ++ tag.cs ++ ", " ++ channels.cs ++ ");").radcode;
		Radicles.sync(server);
		("Ndef(" ++ tag.cs ++ ").fadeTime = " ++ fadeTime.cs ++ ";").radcode;
		Radicles.sync(server);
		ndef = Ndef(tag);
		this.prNewRecord(ndef, channels);
		blockCount = max(blockCount, block + 1);
		if(connect and: { aZ.notNil } and: { (aZ.trackNames ? []).includes(trackKey) }
			and: { RadUnit.readInput(trackKey, aZ).isNil }, {
			aZ.input(ndef, \track, block);
			Radicles.sync(server);
			connected = true;
			{ aZ.refreshFunc }.defer;
		});
		if(connect and: { connected.not }, {
			("// " ++ tag ++ " is not connected to a track (blk " ++ block ++ " <> 1 connects it to track 1)").radcode;
		});
		^ndef
	}

	// The block of a track: block N feeds track N. Makes it when it isn't
	// there (a new track's block takes the track's number, also after other
	// tracks and blocks were removed), and connects it when nothing feeds the
	// track.
	*forTrack {arg num, action;
		{
			var ndef = this.ndefOf(num);
			if(ndef.isNil, { ndef = this.make(num) }, {
				if(aZ.notNil and: { RadUnit.readInput(("track" ++ num).asSymbol, aZ).isNil }, {
					aZ.input(ndef, \track, num);
					Radicles.sync(server);
				});
			});
			action.(ndef);
		}.radfork(AppClock);
	}

	*remove {arg block=1;
		var rec, ndef, string;
		rec = this.record(block);
		if(rec.notNil, {
			ndef = rec[\ndef];
			//unplug it from the tracks it feeds first, so no track is left
			//pointing at a block that is gone
			if(aZ.notNil, {
				aZ.removeInput(ndef);
				aZ.closeSourceWin(ndef.key);
			});
			this.newStartTicket(ndef.key); //cancel a start still loading
			RadUnit.prStopBlockMorph(ndef.key, false); //and a preset load still running
			//it fades out over its own fade time (a plain clear cut it: a
			//click), also when a load had set another for a while
			string = (ndef.cs ++ ".clear(" ++ Radicles.ownFade(ndef.key) ++ ");");
			string.radcode;
			Radicles.forgetHeldFades([ndef.key]); //nothing to put back on a block that is gone
			this.prDropHeld([rec[\live]]); //no longer a user of its buffer (step 6, piece 3)
			blockRecords.removeAt(ndef.key);
			RadUnit.syncBlocks; //document (step 2)
			if(aZ.notNil, { aZ.refreshSourceSlots; { aZ.refreshFunc }.defer });
		}, {
			"Block Number not Found".radwarn;
		});
	}

	*removeArr {arg blockArr;
		var newArr, string;
		blockArr.do{|item|
			var rec = this.record(item);
			if(rec.notNil, {
				newArr = newArr.add(rec[\ndef].key);
				string = (rec[\ndef].cs ++ ".clear;");
				string.radcode;
			}, {
				"Block Number not Found".radwarn;
			});
		};
		newArr.do{|tag| this.prDropHeld([blockRecords[tag] !? {|rec| rec[\live] }]); blockRecords.removeAt(tag) };
		RadUnit.syncBlocks; //document (step 2)
	}

	*removeAll {var string;
		this.ndefs.do{|item|
			string = (item.cs ++ ".clear;");
			string.radcode;
		};
		this.prDropHeld((blockRecords ? ()).values.collect{|rec| rec[\live] });
		blockRecords = IdentityDictionary.new;
		blockCount = 1;
		liveBuffers = nil;
		this.prFreePositionBuses;
		RadUnit.syncBlocks; //document (step 2)
	}

	*clear {
		"Ndef.clear;".radcode;
		this.prDropHeld((blockRecords ? ()).values.collect{|rec| rec[\live] });
		blockRecords = IdentityDictionary.new;
		blockCount = 1;
		liveBuffers = nil;
		this.prFreePositionBuses;
		RadUnit.syncBlocks; //document (step 2)
	}

	*initCond {arg block=1;
		this.record(block) !? {|rec| rec[\cond] = Condition(false) };
	}

	*syncStart {arg block=1;
		this.record(block) !? {|rec|
			rec[\cond].test = true;
			rec[\cond].signal;
		};
	}

	*allSync {
		/*{*/
		this.blocks.flop[0].do{|item|
			var blockNum;
			blockNum = item.asString.replace("block").asInteger;
			this.syncStart(blockNum);
			/*Radicles.sync(server);*/
		};
		/*}.fork;*/
	}

	// Issue #51: a block start waits for its buffer and the server before its
	// function goes into the Ndef (the loading window). Each start takes a
	// ticket; st, or a newer start on the same block, takes the next one, so an
	// older start still loading knows it has been cancelled.
	*newStartTicket {arg key;
		startTickets = startTickets ?? { IdentityDictionary.new };
		startTickets[key] = (startTickets[key] ? 0) + 1;
		^startTickets[key];
	}

	*isCurrentStart {arg key, ticket;
		^startTickets.notNil and: { startTickets[key] == ticket };
	}

	// folder: the Play folder its sound file is in; the one in use when the
	// command is given if none is named, whatever is typed while it loads
	*play {arg block=1, blockName, buffer, extraArgs, data, sync=false, xfade=true, action, folder;
		var blockFunc, rec, ndefCS, blockFuncString,
		storeType, dataString, cond, bufferArr, bufferID, bufInfo, bstoreSize, bufStrings, bufLoaded, bufWait,
		pattArr, extraPattCount, bufIndex, bufString, bufIDs, extraArgsBool, thisExcludeLibs,
		startKey, ticket, cancelStart, held, finished = false, takeBuf, prevEntry, letGoAll, run, runSize, runGen;
		// names as symbols, as the call window passes them: a String block
		// name found no definition (nothing played), and a String buffer was
		// taken for an array of buffers (one per letter)
		if(blockName.isString, { blockName = blockName.asSymbol });
		if(buffer.isString, { buffer = buffer.asSymbol });
		//(a start that waited its turn: the folder of when it was typed)
		folder = folder ?? { RadTurn.mine !? {|turn| turn.folder } } ? BStore.playFolder;
		if(block >= 1, {
			//the block's record, taken once: it is this block's across every
			//wait below, whatever is removed or made meanwhile (5b, piece 6)
			rec = this.record(block);
			if(rec.notNil, {
				startKey = rec[\ndef].key;
				ticket = this.newStartTicket(startKey);
				// the buffers this start takes are held (BStore.hold) until it
				// is cancelled, stopped or replaced (step 6, piece 3). One that
				// arrives after the start ended is let go at once.
				held = List.new;
				takeBuf = {|buf|
					BStore.hold(buf);
					if(finished, { BStore.letGo(buf) }, { held.add(buf) });
				};
				// a start cancelled while loading lets go of what it loaded (it
				// is freed unless another block holds it), leaves the Ndef alone
				// and says so
				letGoAll = {
					finished = true;
					held.do{|buf| BStore.letGo(buf) };
					held.clear;
					//(numbers held for a wavetable set and not used go back, also
					//when the start failed between holding and using them)
					BufferSystem.releaseRun(run, runSize, runGen);
					run = nil;
				};
				cancelStart = {
					("// " ++ startKey ++ ": " ++ blockName ++ " " ++ (buffer ? "")
						++ " cancelled while loading").radcode;
					letGoAll.value;
					action.();
				};
				//(a start that fails lets go of what it took, too)
				{ Radicles.guard("starting block " ++ block, { letGoAll.value; action.() }, {
					rec[\cond] = Condition(false);
					if((blockName == 'pattern').not, {
						thisExcludeLibs = excludeLibs;
						thisExcludeLibs = thisExcludeLibs.select({|item| item != "Main"});
						blockFunc = SynthFile.read(\block, blockName, thisExcludeLibs);
						blockFuncString = this.prPositionString(startKey, blockFunc.cs);
						if(blockFuncString.includesString("\\buffer")
							.or(blockFuncString.includesString("'buffer'")), {
								if(buffer.isArray.not, {
									bufferArr = BStore.setBufferID(buffer, blockFuncString);
									storeType = bufferArr[0];
									bufInfo = bufferArr[1];
									bufferID = bufferArr[2];
									if(bufInfo.notNil.or(bufInfo == \nobuf), {
										Radicles.sync(server);
										/*buffer*/
										bufLoaded = false;
										BStore.add(storeType, bufInfo, {arg buf;
											bufLoaded = true;
											if(buf.notNil, {
											takeBuf.(buf);
											bufString = BufferSystem.getGlobVar(buf);
											/*bufIndex = BufferSystem.bufferArray.indexOf(buf);
											bufString = BufferSystem.globVarArray[bufIndex];*/
											/*blockFunc.postln;*/
											blockFunc = this.prFileRateString(blockFuncString, buf).replace("\\buffer",
												bufString).replace("'buffer'", bufString).interpret;
											}, {
												blockFunc = nil;
											});
											if(data.notNil, {
												this.readWavetable(data, buf);
											});
										}, folder);
										Radicles.sync(server);
										//wait for the buffer (at most 5 s), so the block's code is
										//posted with the buffer's name instead of \buffer
										bufWait = Main.elapsedTime;
										while({ bufLoaded.not and: { (Main.elapsedTime - bufWait) < 5 } }, {
											0.01.wait;
										});
									}, {
										"Buffer not provided".radwarn;
									});
								}, {
									if([\alloc, \play, \cue].includes(buffer[0]), {
										/*bufIDs = BStore.buffByID(buffer);
										bufIndex = BufferSystem.bufferArray.indexOf(bufIDs);
										bufString = BufferSystem.globVarArray[bufIndex];*/
										bufString = BStore.buffStrByID(buffer);
										blockFunc = this.prFileRateString(blockFuncString, BStore.buffByID(buffer))
										.replace("\\buffer", bufString).replace("'buffer'", bufString).interpret;
										/*"this buffer is an existing buffer with ID".postln;*/
									}, {
										buffer.do{|item|
											bufferArr = bufferArr.add(
												BStore.setBufferID(item, blockFuncString)
											);
										};
										storeType = bufferArr.flop[0];
										bufInfo = bufferArr.flop[1];
										bufferID = bufferArr.flop[2];
										/*"includes buffer array".postln;*/
										cond = Condition(false);
										cond.test = false;
										//for multiple wavetables with consecutive buffer allocation:
										if(data.notNil, {
											/*"if this is a wavetable then alloc consecutive buffers".postln;*/
											//numbers in a row, held for this set (step 6, piece 3)
											runGen = BufferSystem.generation;
											runSize = bufferID.size;
											run = BufferSystem.reserveRun(runSize);
											if(run.notNil, { bstoreSize = run }, {
											if(BStore.bstores.notNil, {
												bstoreSize = BStore.bstores.collect({|item| item.bufnum}).maxItem+1;
											}, {
												bstoreSize = 0;
											});
											});
											bufferID = bufferID.collect({|item, index| item = [item[0], item[1], item[2]
												++ [1, bstoreSize+index] ] });
										});
										Radicles.sync(server);
										BStore.addAll(bufferID, {arg buf;
										buf.do{|item| if(item.notNil, { takeBuf.(item) }) };
											//all the buffers, as an array (vosc reads buffer[0]
											//and buffer.size); before Oct 2026 only the last one
											bufStrings = bufferID.collect({|item| BStore.buffStrByID(item) });
											bufString = "[" ++ bufStrings.join(", ") ++ "]";
											blockFunc = blockFunc.cs.replace(("\\buffer"),
												bufString).replace(("'buffer'"), bufString).interpret;
											cond.test = true;
											cond.signal;
											//fill buffer with wavetable function
											if(data.notNil, {
												if(data.isArray, {
													/*	"this data is an array".postln;*/
													data.do{|item, index|
														(DataFile.read(\wavetables, item, excludeLibs).cs ++ ".(" ++
															bufStrings[index] ++	");").radshow;
														DataFile.read(\wavetables, item, excludeLibs).(buf[index]);
													};
												}, {
													/*"this data is a symbol".postln;*/
													buf.do{|item, index|
														(DataFile.read(\wavetables, data, excludeLibs).cs ++ ".(" ++
															bufStrings[index] ++ "," ++ (buf.size+1) ++ ", " ++
															index ++ ");").radshow;
														DataFile.read(\wavetables, data, excludeLibs).(item, buf.size+1, index);
													};
												});
											});
										}, folder);
										Radicles.await(cond, "loading the block's buffers");
										//(numbers of the run not used go back)
										BufferSystem.releaseRun(run, runSize, runGen);
										run = nil;
										Radicles.sync(server);
										/*nodeTime.wait;*/
										/*"this buffer array that need to be allocated".postln;*/
									});
								});
							}, {
								/*"no buffer".postln;*/
						});
					}, {
						/*"this is a pattern hurray".postln;*/
						/*blockFunc = this.blockPattern(block, extraArgs, data);*/
						if(extraArgs.isArray.not, {
							blockFunc = this.pattData(DataFile.read(\pattern, extraArgs, excludeLibs), data)
							.toPattern(pattCount);
						}, {
							if(extraArgs.collect({|item| item.isArray}).includes(true), {
								blockFunc = this.pattData(extraArgs, data)
								.toPattern(pattCount);
								/*	"this is a pattern defined".postln;*/
							}, {
								extraPattCount = 1;
								blockFunc = extraArgs.do{|item|
									pattArr = pattArr.add(
										this.pattData(DataFile.read(\pattern, item, excludeLibs), data)
										.toPattern(pattCount.cs ++ "_" ++ extraPattCount));
									extraPattCount = extraPattCount + 1;
								};
								blockFunc = Pdef(("'patt" ++ block ++ "'").interpret, Ppar(pattArr, 1));
								/*	"this is a ppar".postln;*/
							});
						});
						pattCount = pattCount + 1;
						/*blockFuncCS = blockFunc;*/
					});
					if(sync, {
						//(no time limit: a block started in sync waits for
						//its start to be given, however long that is)
						rec[\cond].wait;
					});
					if(this.isCurrentStart(startKey, ticket).not, { cancelStart.value }, {
						//each parameter that can travel gets its ramp, built in and off
						//(docs/design/lags-blocks-effects.md); another block in this
						//number does not inherit which parameters were on
						if(blockFunc.isKindOf(Function), {
							blockFunc = Assemblage.rampUnit(blockFunc, SpecFile.read(\block, blockName, false));
						});
						if(blockFunc.notNil, {
						ndefCS = (rec[\ndef].cs.replace(")")	++ ", "
							++ blockFunc.cs ++ ");");
						ndefCS.radshow;
						});
						if((blockName == 'pattern').not, {
							if(extraArgs.notNil, {
								if(extraArgs.collect{|item| item.isSymbol}.includes(true), {
								}, {
									extraArgsBool = extraArgs.select({|item, index|
										index.even.and(item == 0) }).isEmpty;
									if(extraArgsBool, {
										extraArgs = extraArgs.collect({|item, index| if(index.even, {
											item = blockFunc.argNames[item-1];
										}, {
											item = item;
										});
										});
									}, {
										"wrong arg number, should be numbers starting with 1".radwarn;
									});
								});
								if(xfade, {
									this.xset(block, extraArgs);
								}, {
									this.set(block, extraArgs);
								});
							});
						}, {
							/*"no pattern before".postln;*/
							if(rec[\live].notNil, {
								if((rec[\live][1] != \pattern), {
									//replace out with cs string using presetToNdef
									rec[\ndef].put(0, nil);
									fadeTime.wait;
									rec[\ndef].resetNodeMap;
								});
							});
						});
						Radicles.sync(server);
						if(this.isCurrentStart(startKey, ticket), {
							//replace out with cs string using presetToNdef
							if(blockFunc.notNil, {
								//(the block last played on this number is remembered: after
								//a stop nothing else says what the node map's times were for)
								if(blockFunc.isKindOf(Function), {
									var names = blockFunc.def.argNames ? [], last = (lastDefs ? ())[startKey];
									if(last.notNil, {
										Assemblage.unitTimesReset(startKey, last[0] != blockName, last[1]) });
									lastDefs = (lastDefs ?? { IdentityDictionary.new }).put(startKey, [blockName,
										names.select{|name| names.includes((name ++ "Lag").asSymbol)
											and: { names.includes((name ++ "Ramp").asSymbol) } }]);
								});
								rec[\ndef].put(0, blockFunc, extraArgs: extraArgs);
								//what played before lets go of its buffers when it has
								//faded out (the same file played again is held by this
								//start too, so it stays: step 6, piece 3)
								prevEntry = rec[\live];
								rec[\live] = [startKey, blockName, bufferID, data];
								//a pattern is kept by what was typed for it (its name,
								//names or own list), so a session can start it again
								//(step 6, piece 5: nothing else says which pattern plays)
								pattSpecs = pattSpecs ?? { IdentityDictionary.new };
								if(blockName == \pattern, { pattSpecs[startKey] = extraArgs }, {
									pattSpecs.removeAt(startKey) });
								finished = true;
								heldBufs = heldBufs ?? { IdentityDictionary.new };
								if(held.notEmpty, { heldBufs[rec[\live]] = held.asArray; held = List.new });
								if(prevEntry.notNil, { this.prLetGoAfter(prevEntry, rec[\ndef].fadeTime*2) });
								//document (step 2): the buffer by what it is, then the unit
								this.prSetBufferForm(startKey, blockName, bufferID ?? {
									if(buffer.isArray and: { [\alloc, \play, \cue].includes(buffer[0]) }, { buffer }) }, folder);
								RadUnit.sync(startKey);
								if(aZ.notNil, { aZ.updateSourceWin(startKey); aZ.refreshSourceSlots });
							});
							//(a start that put nothing in lets go of what it took)
							letGoAll.value;
							action.();
						}, { cancelStart.value });
					});
				}) }.radfork;
			}, {
				//a block that isn't there (removed, or never made) is made, then
				//played; a newer start for the same number while it is being
				//made replaces this one
				making = making ?? { IdentityDictionary.new };
				if(making[block].isNil, {
					making[block] = [blockName, buffer, extraArgs, data, sync, xfade, action, folder];
					{
						var args;
						this.make(block);
						args = making.removeAt(block);
						this.play(block, *args);
					}.radfork(AppClock);
				}, {
					//(the start this one replaces is not made: who waits for
					//it carries on)
					making[block][6].value;
					making[block] = [blockName, buffer, extraArgs, data, sync, xfade, action, folder];
				});
			});
		}, {
			Radicles.problem("no block " ++ block);
			action.();
		});
	}

	*stop {arg block=1, fadeOut;
		var rec, slotIndex, ndefCS, ownFade, ndef, token;
		rec = this.record(block);
		if(rec.notNil, {
			ndef = rec[\ndef];
			//a preset load still running on the block ends here, putting
			//the block's own fade time and lags back
			RadUnit.prStopBlockMorph(ndef.key);
			//a time typed is for this stop only: the block's own fade time
			//comes back when the fade is over (it used to keep the typed one).
			//A stop typed during another keeps the first one's own time.
			stopFades = stopFades ?? { IdentityDictionary.new };
			ownFade = stopFades[ndef.key] !? {|pending| pending[\own] } ?? { ndef.fadeTime };
			if(fadeOut.notNil, {
				ndefCS = (ndef.cs ++ ".fadeTime = " ++
					fadeOut ++ ";");
				ndefCS.radcode;
			});
			fadeOut ?? {fadeOut = ndef.fadeTime};
			// cancel a start still loading on this block (issue #51)
			this.newStartTicket(ndef.key);
			ndefCS = (ndef.cs	 ++ ".source = "
				++ "nil;" );
			ndefCS.radcode;
			RadUnit.sync(ndef.key); //document (step 2)
			if(aZ.notNil, { aZ.closeSourceWin(ndef.key); aZ.refreshSourceSlots });
			if(rec[\live].notNil, {
				this.buffree(rec, fadeOut, {|entry|
					//only if it still is what was stopped: the block may have
					//been removed, made again or started again
					if(this.record(block) === rec and: { rec[\live] === entry }, { rec[\live] = nil });
				});
			});
			if(fadeOut != ownFade, {
				token = Object.new;
				stopFades[ndef.key] = (own: ownFade, token: token);
				{
					(fadeOut + (server.latency ? 0.2) + 0.1).wait;
					//the newest stop puts the own time back, unless the block
					//was given a fade time (fade N, fade blk N) or removed meanwhile
					if(stopFades !? {|fades| fades[ndef.key] } !? {|pending| pending[\token] === token } ? false, {
						stopFades.removeAt(ndef.key);
						if((this.ndefs ? []).includes(ndef), { ndef.fadeTime = ownFade });
					});
				}.fork;
			});
		}, {
			"Block not found".radwarn;
		});

	}

	*playAll {arg blockArr, blockName, buffer, extraArgs, data, sync=false, xfade=false, action;
		var blockNameArr, bufferArr, extraArgsArr, dataArr, syncArr, xfadeArr, cond;
		cond = Condition(false);
		if(blockName.isString, { blockName = blockName.asSymbol });
		if(buffer.isString, { buffer = buffer.asSymbol });
		if(blockName.isArray, {blockNameArr = blockName}, {blockNameArr =
			blockName!blockArr.size});
		if(buffer.isArray, {bufferArr = buffer}, {bufferArr = buffer!blockArr.size});
		if(extraArgs.rank != 1, {extraArgsArr = extraArgs}, {extraArgsArr =
			extraArgs!blockArr.size});
		if(data.isArray, {
			if(data.rank != 1, {dataArr = data}, {dataArr = data!blockArr.size});
		}, {dataArr = data!blockArr.size});
		if(sync.isArray, {syncArr = sync}, {syncArr = sync!blockArr.size});
		if(xfade.isArray, {xfadeArr = xfade}, {xfadeArr = xfade!blockArr.size});
		{
			blockArr.do{|item, index|
				cond.test = false;
				this.play(item, blockNameArr[index], bufferArr[index], extraArgsArr[index],
					dataArr[index], syncArr[index], xfadeArr[index], {
						cond.test = true;
						cond.signal;
				});
				if(syncArr[index].not, {
					Radicles.await(cond, "starting a block");
				});
			};
			action.();
		}.radfork;
	}

	*stopAll {arg fadeOut;
		fadeOut ?? {fadeOut = this.fadeTime};
		if(this.liveBlocks.notNil, {
			this.liveBlocks.do{|item|
				var index;
				if(item.notNil, {
					index = item[0].cs.replace("block", "").interpret.asInteger;
					this.stop(index, fadeOut);
				});
			};
		});
	}

	// a fade time given on purpose (fade N, fade blk N T) stays: a running
	// blk stop N T no longer puts the old one back
	*forgetStopFade {arg key;
		if(key.isNil, { stopFades = nil }, { stopFades !? {|fades| fades.removeAt(key) } });
	}

	// block: the block's record (or its place in the lists, as before)
	*buffree {arg block=0, fadeOut, func;
		var entry;
		//what the block was playing when it was stopped: if it has been
		//started again by the time the fade is over, that is another entry
		entry = if(block.isKindOf(Event), { block[\live] }, { this.liveBlocks[block] });
		this.prLetGoAfter(entry, fadeOut, func);
	}

	// what a block played lets go of its buffers when its fade is over: each
	// is freed when nothing else holds it, another block or a start still
	// loading (step 6, piece 3; before, it was freed unless a live block
	// played it at that moment)
	*prLetGoAfter {arg entry, fadeOut, func;
		leaving = (leaving ?? { IdentitySet.new }).add(entry);
		{
			var bufs;
			//the fade starts one server latency after it is asked for, so it
			//ends that much later: freeing the buffer at fadeOut cut its tail
			((fadeOut ? 0) + (server.latency ? 0.2) + 0.1).wait;
			bufs = heldBufs !? {|dict| dict[entry] };
			if(bufs.notNil, {
				Radicles.sync(server);
				//(taken off at once: letting go twice is letting go once)
				heldBufs.removeAt(entry);
				bufs.do{|buf| BStore.letGo(buf) };
			});
			leaving !? {|set| set.remove(entry) };
			func.(entry);
		}.fork;
	}

	// a block removed or cleared stops counting as a user of its buffers;
	// they stay until another user lets them go (as before). One that was
	// stopped and is fading out still lets go when its fade is over.
	*prDropHeld {arg entries;
		entries.do{|entry|
			if(entry.notNil and: { (leaving ? []).includes(entry).not }, {
				(heldBufs !? {|dict| dict.removeAt(entry) }).do{|buf| BStore.letGo(buf, false) };
			});
		};
	}

	// the server started again (BufferSystem): the buffers are gone, and so
	// are the record buffers (@). Returns how many there were.
	*prForgetBuffers {
		var count = (recbuffers ? []).size;
		heldBufs = nil;
		leaving = nil;
		recbuffers = nil;
		recBufInfo = nil;
		recNdefs = nil;
		recBlocks = nil;
		recBlockCount = 1;
		^count
	}

	// time: for this move only (a parameter that is on travels over its own)
	*set {arg block, argArr, post=true, time;
		var blockIndex;
		blockIndex = this.indexOfBlock(block);
		if(blockIndex.notNil, {
			if(post == true, {
				Assemblage.unitSetCode(this.ndefs[blockIndex].key, argArr, time, true).radcode;
			});
		}, {
			"Block not found".radwarn;
		});
	}

	*xset {arg block, argArr, post=true;
		var blockIndex;
		blockIndex = this.indexOfBlock(block);
		if(blockIndex.notNil, {
			if(post == true, {
				(this.ndefs[blockIndex].cs	++ ".xset(" ++
					argArr.cs.replace("[", "").replace("]", "") ++  ");").radcode;
			});
		}, {
			"Block not found".radwarn;
		});
	}

	// the time for typed values of a block's parameters (names and times):
	// nothing is rebuilt, the times are controls
	*lag {arg block, argArr;
		var blockIndex;
		blockIndex = this.indexOfBlock(block);
		if(blockIndex.notNil, {
			//(a parameter by name or by number)
			argArr = argArr.asArray.clump(2).collect{|pair|
				[Assemblage.unitParamNames(this.ndefs[blockIndex].key, [pair[0]])[0], pair[1]] }
			.reject{|pair| pair[0].isNil }.flatten(1);
			Assemblage.unitLagSet(this.ndefs[blockIndex].key, argArr);
		}, {
			"Block not found".radwarn;
		});
	}

	// on, off, a time for the parameters that are on, exc, inc
	// (Assemblage.unitLagMode), with the blocks' lag time
	*lagMode {arg block, mode, list;
		var blockIndex = this.indexOfBlock(block);
		if(blockIndex.notNil, {
			Assemblage.unitLagMode(this.ndefs[blockIndex].key, mode, list, Radicles.blkLag);
		}, {
			"Block not found".radwarn;
		});
	}

	// times by position (the block's parameters in their order)
	*lags {arg block, times;
		var blockIndex = this.indexOfBlock(block), keys, pairs;
		if(blockIndex.notNil, {
			keys = Assemblage.paramKeys(this.ndefs[blockIndex]);
			pairs = times.asArray.collect{|time, index| if(time.isNumber and: { keys[index].notNil }, { [keys[index], time] }) }
			.reject(_.isNil);
			Assemblage.unitLagSet(this.ndefs[blockIndex].key, pairs.flat);
		}, {
			"Block not found".radwarn;
		});
	}

	// blklag N: the blocks' lag time, for every block parameter that is on,
	// and for what is switched on later
	*setLag {arg time;
		time = time.max(0);
		("Radicles.blkLag = " ++ time ++ ";").radcode;
		RadUnit.blockTags.do{|tag| Assemblage.unitLagOn(tag, time) };
	}

	*playNdefs {
		Server.default.waitForBoot{
			this.ndefs.do{|item| (item.cs ++ ".play;").radcode };
		};
	}

	//record
	*addRecNdefs {arg channels=1;
		var ndefTag, ndefCS1;
		ndefTag = ("recblock" ++ recBlockCount).asSymbol;
		recBlockCount = recBlockCount + 1;
		ndefCS1 = ("Ndef.ar(" ++ ndefTag.cs ++ ", " ++ channels.cs ++ ");");
		ndefCS1.radcode;
		recNdefs = recNdefs.add(Ndef(ndefTag));
		recBlocks = recBlocks.add( [ndefTag, channels] );
	}

	*getRecBStoreIDs {arg number=1, seconds=1, channels=1, format=\audio,
		frameSize=2048, hopSize=0.5;
		var buffer, numFrames, resultArr;
		number.do{
			if(format==\audio, {numFrames=seconds*Server.default.sampleRate;
				recBufInfo = recBufInfo.add([seconds, channels, format]);
			}, {
				numFrames=seconds.calcPVRecSize(frameSize, hopSize);
				recBufInfo = recBufInfo.add([seconds, channels, format, frameSize, hopSize]);
			});
			buffer = [(\alloc++BStore.allocCount).asSymbol, [numFrames, channels]];
			recbuffers = recbuffers.add([\alloc, buffer[0], buffer[1]]);
			resultArr = resultArr.add([\alloc, buffer[0], buffer[1]]);
			BStore.allocCount = BStore.allocCount + 1;
		};
		^resultArr;
	}

	*addRecNum {arg number=1, seconds=1, channels=1, format=\audio,
		frameSize=2048, hopSize=0.5, func;
		var bufferArr;
		number.do{
			this.addRecNdefs(channels);
		};
		bufferArr = this.getRecBStoreIDs(number, seconds, channels, format, frameSize, hopSize);
		BStore.addAll(bufferArr, {|bufArr|
			/*"//Record Buffers Allocated".radpost;*/
			func.(bufArr);
		});
	}

	*addRec {arg seconds=1, channels=1, format=\audio, frameSize=2048, hopSize=0.5, func;
		this.addRecNum(1, seconds, channels, format, frameSize, hopSize, func);
	}

	*addRecArr {arg argArr, func;
		var bufferArr, seconds, channels, format, frameSize, hopSize;
		argArr.do{|item|
			if(item[0].notNil, {seconds =  item[0]}, {seconds= 1});
			if(item[1].notNil, {channels =  item[1]}, {channels= 1});
			if(item[2].notNil, {format =  item[2]}, {format= \audio});
			if(item[3].notNil, {frameSize =  item[3]}, {frameSize = 2048});
			if(item[4].notNil, {hopSize =  item[4]}, {hopSize = 0.5});
			this.addRecNdefs(channels);
			bufferArr = bufferArr.add(this.getRecBStoreIDs(1, seconds, channels, format,
				frameSize,hopSize).unbubble);
		};
		BStore.addAll(bufferArr, {|bufArr|
			/*"//Record Buffers Allocated".postln;*/
			func.(bufArr);
		});
	}

	*removeRec {arg recbuf=1;
		var recindex, fadeTime;
		recindex = recbuf - 1;
		if((recbuf >= 1).and(recbuf <= recBlocks.size), {
			{
				fadeTime = recNdefs[recindex].fadeTime;
				recNdefs[recindex].clear;
				recNdefs.removeAt(recindex);
				recBlocks.removeAt(recindex);
				fadeTime.yield;
				RadRecordings.freed(recbuffers[recindex]);
				BStore.removeID(recbuffers[recindex]);
				recbuffers.removeAt(recindex);
				recBufInfo.removeAt(recindex);
			}.radfork;
		}, {
			"Record Buffer not Found".radwarn;
		});
	}

	*removeAllRec {
		var bstoreIndeces, fadeTime;
		{
			fadeTime = recNdefs[0].fadeTime;
			recNdefs.do{|item| item.clear };
			recNdefs = [];
			recBlocks = [];
			fadeTime.yield;
			recbuffers.do{|item|
				RadRecordings.freed(item);
				bstoreIndeces = bstoreIndeces.add(BStore.bstoreIDs.indexOfEqual(item));
			};
			bstoreIndeces.postln;
			BStore.removeIndices(bstoreIndeces);
			recbuffers = [];
			recBufInfo = [];
			recBlockCount = 1;
		}.radfork;
	}

	*recBuf {arg bufnum=1;
		if(recbuffers.notNil, {
			^recbuffers[bufnum-1];
		}, {
			"No record buffers".postln;
		});
	}

	*rec {arg recblock=1, input=1, loop=0, recLevel, preLevel, xfade=false;
		var blockIndex, blockFunc, blockFuncCS, blockFuncString, bufString;
		var setRec, recBufData, inString, recType, bufIndex, bufIDs, setArg;
		if(recblock >= 1, {
			blockIndex = recblock-1;
			if((input.isNumber).or(input.isArray), {
				inString = "SoundIn.ar(" ++ (input-1).cs ++ ")";
			}, {
				inString = input.cs; //for ndefs
			});
			if(recNdefs.notNil, {
				if(recNdefs[blockIndex].notNil, {
					recBufData = recBufInfo[blockIndex];
					if(recBufData[2] == \audio, {
						if(loop == 0, {
							recType = \rec;
						}, {
							recType = \recloop;
						});
					}, {
						recType = \recpv;
					});
					blockFunc = SynthFile.read(\block, recType);
					blockFuncString = blockFunc.cs;
					bufString = BStore.buffStrByID(recbuffers[blockIndex]);
					blockFuncString = blockFuncString.replace("\\buffer",
						bufString).replace("'buffer'", bufString);
					blockFuncString = blockFuncString.replace("\\in", inString);
					blockFuncString = blockFuncString.replace("\\duration", recBufInfo[blockIndex][0]);
					blockFunc = blockFuncString.interpret;
					(recNdefs[blockIndex].cs.replace(")")	 ++ ", " ++
						blockFuncString ++ ");").radshow;
					//replace out with cs string using presetToNdef
					recNdefs[blockIndex].put(0, blockFunc);
					//(written to disk when it ends: step 6 piece 7a, RadRecordings)
					RadRecordings.started(recbuffers[blockIndex], recBufData[0], recType == \recloop);
					if(xfade, {
						setArg = ".xset";
					}, {
						setArg = ".set";
					});
					if(recLevel.notNil, {
						(recNdefs[blockIndex].cs ++ setArg ++ "(\\recLevel, " ++
							recLevel ++ ");").radcode;
					});
					if(preLevel.notNil, {
						(recNdefs[blockIndex].cs ++ setArg ++ "(\\preLevel, " ++
							preLevel ++ ");").radcode;
					});
				}, {
					"This recblock does not exist".radwarn;
				});
			}, {
				"No Recblocks active".radwarn;
			});
		}, {
			"Recblock not found".radwarn;
		});
	}

	*getRecBuf {arg recblock=1;
		^BStore.buffByID(Block.recBuf(recblock));
	}

	*recTimer {arg recblock=1, input=1, loop=0, recLevel, preLevel;
		timeInfo = [recblock, Main.elapsedTime];
		this.rec(recblock, input, loop, recLevel, preLevel, xfade: true);
	}

	*loopTimer {arg block=1;
		var elapsedTime, blockindex;
		(recNdefs[timeInfo[0]-1].cs.replace(")", "") ++ ", 0)").radcode;
		//the recording is stopped: written to disk (step 6 piece 7a)
		RadRecordings.ended(recbuffers[timeInfo[0]-1]);
		if(recBufInfo[timeInfo[0]-1][2] == \audio, {
			elapsedTime = (Main.elapsedTime - timeInfo[1]);
			blockindex = block-1;
			this.play(block, \looptr, Block.recBuf(timeInfo[0]),
				extraArgs: [\triggerRate, 1/elapsedTime]);
		}, {
			"loopTime only works with audio format".radwarn;
		});
	}

	*recNow {arg seconds=1, channels=1, format=\audio, input=1, loop=0,
		recLevel=1, preLevel=0, frameSize=2048, hopSize=0.5, timer=false;
		var recblock;
		this.addRec(seconds, channels, format, frameSize, hopSize, {|item|
			recblock = item[1].asString.last.asString.asInteger;
			if(timer, {
				this.recTimer(recblock, input, loop, recLevel, preLevel);
			}, {
				this.rec(recblock, input, loop, recLevel, preLevel);
			});
			("recording into recBlock: " ++ recblock).postln;
		});
	}

	*setFadeTime {arg newFadeTime;
		var string;
		newFadeTime ?? {newFadeTime = fadeTime};
		fadeTime = newFadeTime;
		this.ndefs.do{|item| string = (item.cs ++ ".fadeTime = " ++ fadeTime.cs ++ ";");
			string.radcode;
		};
	}

	*readWavetable {arg data, buf;
		var bufIndex, bufString;
		bufString = BufferSystem.getGlobVar(buf);
		/*bufIndex = BufferSystem.bufferArray.indexOf(buf);
		bufString = BufferSystem.globVarArray[bufIndex];*/
		(DataFile.read(\wavetables, data, excludeLibs).cs ++ ".(" ++
			bufString ++	");").radcode;
	}

	*blockPattern {arg block, extraArgs, data;
		var extraPattCount, blockFunc, pattArr;
		if(extraArgs.isArray.not, {
			blockFunc = this.pattData(DataFile.read(\pattern, extraArgs, excludeLibs), data)
			.toPattern(pattCount);
		}, {
			if(extraArgs.collect({|item| item.isArray}).includes(true), {
				blockFunc = this.pattData(extraArgs, data)
				.toPattern(pattCount);
				/*"this is a pattern defined".postln;*/
			}, {
				extraPattCount = 1;
				blockFunc = extraArgs.do{|item|
					pattArr = pattArr.add(
						this.pattData(DataFile.read(\pattern, item, excludeLibs), data)
						.toPattern(pattCount.cs ++ "_" ++ extraPattCount));
					extraPattCount = extraPattCount + 1;
				};
				blockFunc = Pdef(("'patt" ++ block ++ "'").interpret, Ppar(pattArr, 1));
				/*"this is a ppar".postln;*/
			});
		});
		pattCount = pattCount + 1;
		^blockFunc;
	}

	*pattData {arg pattern, data;
		var result, indexArr, inst, newData, patt;
		patt = pattern;
		if(data.notNil, {
			data.do({|item, index| if(item.isArray, {newData = newData.add(item);
			}, {
				if(index.even, {
					newData = newData.add([item, data[index+1]]);
				});
			});
			});
			newData.do{|item, index|
				if(item[0] == \instrument, {
					patt = patt.reject({|item| item[0] == \instrument});
				});
			};
			if(indexArr.notNil, {
				newData.removeAtAll(indexArr.flat);
			});
		});
		result = patt ++ newData;
		^result;
	}

	//what a block does with its buffer, read from its code: nil (no buffer),
	//\play (PlayBuf), \scpv (PV_PlayBuf), \cue (DiskIn), \vosc (VOsc),
	//\wavetable (Osc, COsc, Shaper) or \other
	*bufferKind {arg blockName;
		var func, string;
		func = SynthFile.read(\block, blockName.asSymbol, excludeLibs);
		if(func.isNil, {^nil});
		string = func.cs;
		if(string.includesString("\\buffer").not and: { string.includesString("'buffer'").not }, {^nil});
		^case
		{string.includesString("PV_PlayBuf")} {\scpv}
		{string.includesString("PlayBuf.ar(")} {\play}
		{string.includesString("DiskIn.ar(")} {\cue}
		{string.includesString("VOsc")} {\vosc}
		{["Osc.ar(\\buffer", "Osc.ar('buffer'", "Shaper.ar(\\buffer", "Shaper.ar('buffer'"]
			.any{|code| string.replace(" ", "").includesString(code) }} {\wavetable}
		{\other};
	}

	//the buffer (and wavetable data) for a block from what was typed after its
	//name: @N (a recording buffer), a wavetable name (a new wavetableSize
	//buffer filled with it), a loaded buffer's tag (alloc3, cue1), or a sound file
	*bufferArg {arg blockName, tag;
		var string, kind, id, tables;
		string = tag.asString;
		if(string[0] == $@, { ^[this.recBuf(string.divNumStr[1]), nil] });
		kind = this.bufferKind(blockName);
		if([\wavetable, \vosc].includes(kind), {
			tables = DataFile.read(\wavetables, exclude: excludeLibs) ? [];
			if(tables.includes(tag.asSymbol), { ^[wavetableSize, tag.asSymbol] });
		});
		id = (BStore.bstoreIDs ? []).detect{|item|
			[\alloc, \cue].includes(item[0]) and: { item[1] == tag.asSymbol } };
		if(id.notNil, { ^[id, nil] });
		^[tag, nil];
	}

	// a definition that streams a file from disk (cue) writes \fileRate where
	// it needs the file's sample rate, which only the file's header knows
	// (a cue buffer holds a few frames at the server's rate, so BufRateScale
	// is 1): it becomes the number, so the file plays at its own speed (6 Nov
	// 2026). Without a file it is the server's rate (speed 1).
	*prFileRateString {arg string, buf;
		var path, file, rate;
		if(string.includesString("\\fileRate").not and: { string.includesString("'fileRate'").not }, { ^string });
		path = buf !? {|b| b.path };
		if(path.notNil and: { File.exists(path.standardizePath) }, {
			file = SoundFile.openRead(path.standardizePath);
			file !? { rate = file.sampleRate; file.close };
		});
		rate = rate !? {|r| r.asInteger.asString } ?? { "SampleRate.ir" };
		^string.replace("\\fileRate", rate).replace("'fileRate'", rate);
	}

	// ---- the document (Document Model, step 2) ----

	// a block's buffer by what it is, never by its number (numbers change from
	// one run to the next): what Block.play needs to load it again.
	//   [\play, \audio, \drums1]   -> (play: 'drums1', folder: 0)
	//   [\cue, \cue1, \marilyn1]   -> (cue: 'marilyn1', folder: 0)
	//   [\alloc, \alloc2, [2048]]  -> (alloc: 2048)  (with channels: n if more than 1)
	//   a recording buffer         -> (rec: 1)       (@1)
	// folder: the Play folder (BStore.playFolder) the file was read from.
	// Several buffers (vosc) give an Array of these.
	*bufferForm {arg id, folder;
		var index, size;
		folder = folder ? BStore.playFolder;
		if(id.isArray.not or: { id.isEmpty }, { ^nil });
		if(id[0].isArray, { ^id.collect{|item| this.bufferForm(item, folder) } });
		^case
		{ id[0] == \play } { (play: id[2], folder: folder) }
		{ id[0] == \cue } { (cue: id[2], folder: folder) }
		{ id[0] == \alloc } {
			index = (recbuffers ? []).indexOfEqual(id);
			if(index.notNil, { (rec: index + 1) }, {
				size = id[2].asArray;
				if(size.size > 1 and: { size[1] != 1 }, {
					(alloc: size[0], channels: size[1]) }, { (alloc: size[0]) })
			})
		}
		{ nil };
	}

	// ---- position (step 2, PR 3; see RadPosition) ----

	// a block definition's code with \position replaced by the block's
	// control bus (made, and posted, the first time the block needs one)
	*prPositionString {arg key, string;
		var name;
		if(string.includesString("\\position").not and: { string.includesString("'position'").not }, { ^string });
		positionBuses = positionBuses ?? { IdentityDictionary.new };
		name = "~position" ++ key.asString.divNumStr[1];
		if(positionBuses[key].isNil or: { positionBuses[key].index.isNil }, {
			(name ++ " = Bus.control(s, 1);").radcode;
			positionBuses[key] = name.interpret;
		});
		^string.replace("\\position", name).replace("'position'", name);
	}

	//a server that quits or boots starts its bus numbers again: forget the
	//position buses, so a block never writes to a bus an Ndef owns now
	*initClass {
		Class.initClassTree(ServerQuit);
		Class.initClassTree(ServerBoot);
		ServerQuit.add(this);
		ServerBoot.add(this);
	}

	*doOnServerQuit {arg server; if(server === Server.default, { positionBuses = nil }) }

	*doOnServerBoot {arg server; if(server === Server.default, { positionBuses = nil }) }

	*prFreePositionBuses {
		positionBuses !? {|buses| buses.do{|bus| try { bus.free } } };
		positionBuses = nil;
	}

	// the control bus a block writes its position to, or nil
	*positionBus {arg block=1;
		^positionBuses !? {|buses| buses[("block" ++ block).asSymbol] }
	}

	// does block N play a definition that reports its position?
	*reportsPosition {arg block=1;
		var source = this.ndefOf(block) !? {|ndef| ndef.source };
		^source.isKindOf(Function) and: { source.def.sourceCode.asString.contains("RadPosition") }
		and: { this.positionBus(block).notNil }
	}

	// the buffer block N plays (the first, for several), or nil
	*bufferOf {arg block=1;
		var id = this.record(block) !? {|rec| rec[\live] } !? {|entry| entry[2] };
		if(id.isNil, { ^nil });
		if(id[0].isArray, { id = id[0] });
		^BStore.buffByID(id)
	}

	// where block N plays, in seconds of its file: action is called with the
	// position, or nil when the block reports none (asks the server)
	*position {arg block=1, action;
		if(this.reportsPosition(block).not, { action.(nil); ^nil });
		this.positionBus(block).get({|value| action.(value) });
	}

	// the startPos (0-1) that starts block N's file at seconds, or nil
	*startPosOf {arg block=1, seconds;
		var buf = this.bufferOf(block);
		if(buf.isNil or: { buf.duration.isNil } or: { buf.duration <= 0 }, { ^nil });
		^(seconds / buf.duration).clip(0, 1)
	}

	// remember the buffer of a block that just started, by what it is (the
	// Play folder can change later); blocks without a buffer have none
	*prSetBufferForm {arg key, blockName, id, folder;
		liveBuffers = liveBuffers ?? { IdentityDictionary.new };
		liveBuffers[key] = if(blockName == \pattern, { nil }, { this.bufferForm(id, folder) });
	}

	// what Block.play takes to load a buffer form again: a file's name, a
	// size to allocate, or a recording buffer (several for an Array)
	*bufferArgOf {arg form;
		if(form.isNil, { ^nil });
		if(form.isKindOf(Dictionary).not, { ^form.asArray.collect{|item| this.bufferArgOf(item) } });
		^case
		{ form[\play].notNil } { form[\play] }
		{ form[\cue].notNil } { form[\cue] }
		{ form[\rec].notNil } { this.recBuf(form[\rec]) }
		{ form[\alloc].notNil } { form[\alloc] }
		{ nil };
	}

	// what was typed for the pattern a block plays (pn 1 test1: \test1; a
	// list of names; a list of pairs), or nil when it plays no pattern
	*patternOf {arg key;
		var rec = blockRecords !? {|recs| recs[key.asSymbol] };
		if(rec.isNil or: { rec[\live].isNil } or: { rec[\live][1] != \pattern }, { ^nil });
		^pattSpecs !? {|specs| specs[key.asSymbol] }
	}

	// the buffer form of a playing block (the unit's buffer), or nil
	*bufferFormOf {arg key;
		^liveBuffers !? {|b| b[key.asSymbol] } !? {|form| form.deepCopy }
	}

	//a block that comes back stopped (a session's load: step 6 piece 6)
	//remembers the definition it played last, as a start does (lastDefs:
	//its name, and the parameters that have their own times). Nothing is
	//played and nothing posted; a definition not on this Mac is not kept
	*rememberDef {arg key, blockName;
		var func = SynthFile.read(\block, blockName.asSymbol, excludeLibs), names;
		if(func.isKindOf(Function).not, {^nil});
		names = func.def.argNames ? [];
		lastDefs = (lastDefs ?? { IdentityDictionary.new }).put(key.asSymbol, [blockName.asSymbol,
			names.select{|name| names.includes((name ++ "Lag").asSymbol)
				and: { names.includes((name ++ "Ramp").asSymbol) } }]);
	}

	//modulation
	*getSpec {arg blkNum, argIn;
		var ndefKey, spec, index, liveBlks;
		ndefKey = ("block" ++ blkNum).asSymbol;
		if(argIn.isNumber, {
			index = argIn-1;
		}, {
			index = Assemblage.paramKeys(Ndef(ndefKey)).indexOf(argIn)
		});
		if(index.notNil, {
			liveBlks = Block.liveBlocks;
			spec = SpecFile.read(\block,
				liveBlks.flop[1][liveBlks.flop[0].indexOf(ndefKey);]
			)[index][1];
			if(spec.isNil, {spec = [-1,1] });
			^spec;
		}, {
			"Argument doesn't match synth".radwarn;
		});
	}

	*modFunc {arg ndefKey, argIn, type, extraArgs, func,
		mul=1, add=0, min, val, warp, lag, thisSpec, modifier=\mod;
		var filterType, index, keyValues, spec, liveBlks;
		if(argIn.isNumber, {
			index = argIn-1;
		}, {
			index = Assemblage.paramKeys(Ndef(ndefKey)).indexOf(argIn)
		});
		if(index.notNil, {
			keyValues = Ndef(ndefKey).getKeysValues.select{|pair|
				Assemblage.paramKeys(Ndef(ndefKey)).includes(pair[0]) }[index];
			liveBlks = Block.liveBlocks;
			spec = SpecFile.read(\block,
				liveBlks.flop[1][liveBlks.flop[0].indexOf(ndefKey);]
			)[index][1];
			if(spec.isNil, {spec = [-1,1] });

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

	*modBlk {arg blkNum, modArg, modType, extraArgs,
		func, mul=1, add=0, min, val, warp, lag, thisSpec, modifier=\mod;
		var typeKey, ndefKey;
		ndefKey = ("block" ++ blkNum).asSymbol;
		if(modArg.notNil, {
			//(a modulator is something made: it takes a turn)
			{
				this.modFunc(ndefKey, modArg, modType, extraArgs, func,
					mul, add, min, val, warp, lag, thisSpec, modifier);
				if(aZ.notNil, { Radicles.sync(server); aZ.updateSourceWin(ndefKey) });
			}.radturn(AppClock);
		}, {
			Assemblage.paramKeys(Ndef(ndefKey)).postln;
		});
	}

	*	unmodBlk {arg blkNum, modArg, value;
		var ndefKey, modifier;
		ndefKey = ("block" ++ blkNum).asSymbol;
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
						if(aZ.notNil, { aZ.updateSourceWin(ndefKey) });
					}, {
						"no mod in this argument".radwarn;
					});
				}.radfork(AppClock);
			});
	}

	//argument number (from 1) for a number or a name such as \freq
	*modArgNum {arg ndefKey, modArg;
		var index;
		if(modArg.isNil or: {modArg.isInteger}, {^modArg});
		index = Assemblage.paramKeys(Ndef(ndefKey)).indexOf(modArg.asSymbol);
		if(index.isNil, {
			("argument not found: " ++ modArg).radwarn;
			^nil;
		});
		^(index + 1);
	}

	*unmodFunc {arg ndefKey, modArg;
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

	*findBlkModNdef {arg blkNum, trackArg;
		var blkTag, findMods, findModArr, modIndex, modKey, modInfo, result;
		blkTag = ("block" ++ blkNum).asSymbol;
		if(blkTag.notNil, {
			modInfo = ModMap.modNodes;
			if(modInfo.notNil, {
				findMods = ModMap.modNodes.flop[1].indicesOfEqual(Ndef(blkTag));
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
					"no modulation in this block".radwarn;
				});
			}, {
				"no modulation in this block".radwarn;
			});
		}, {
			"block doesn't exist".radwarn;
		});
		^result;
	}

	*setBlkMod {arg blkNum, trackArg, extraArgs;
		var ndefString;
		ndefString = this.findBlkModNdef(blkNum, trackArg);
		if(ndefString.notNil, {
			(ndefString.cs ++ ".setn" ++ extraArgs.cs.replaceAt("(",0)
				.replaceAt(")", extraArgs.cs.size-1)).radcode;
		});
	}

	*getBlkMod {arg blkNum, trackArg;
		var ndefString;
		ndefString = this.findBlkModNdef(blkNum, trackArg);
		if(ndefString.notNil, {
			ndefString.controlKeysValues.radpost;
		});
	}

}