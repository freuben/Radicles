BStore : Store {classvar <playPath, <samplerPath, <>playFolder=0, <>playFormat=\audio;
	// the Play folder each sound file was read from: [type, format, name] -> folder (step 6 piece 2)
	classvar <readFolders;
	classvar <>samplerFormat=\audio, <>diskStart=0, <>diskBufSize=1, <>cueCount=1, <>allocCount=1;
	classvar userCounts;

	// Users of a buffer (step 6, piece 3; C8): each block start that takes a
	// buffer holds it, and lets it go when it is cancelled, stopped or
	// replaced. The last to let go frees it, at once and in the same moment
	// it is taken off the lists, so no start can be handed a buffer that is
	// being freed. Counted by the Buffer itself: after a server restart a
	// buffer of the same file is another one, and letting go of the old one
	// does nothing. Buffers no block holds (record buffers, effects' buffers)
	// are freed as before, by what owns them.
	*users {arg buf;
		^if(buf.isNil or: { userCounts.isNil }, { 0 }, { userCounts[buf] ? 0 })
	}

	*hold {arg buf;
		if(buf.notNil, {
			userCounts = userCounts ?? { IdentityDictionary.new };
			userCounts[buf] = (userCounts[buf] ? 0) + 1;
		});
	}

	// free: false when a block is removed or cleared: it stops counting, but
	// the buffer stays until another user lets it go (as before)
	*letGo {arg buf, free = true;
		var count;
		if(buf.notNil and: { userCounts.notNil } and: { userCounts[buf].notNil }, {
			count = userCounts[buf] - 1;
			if(count > 0, { userCounts[buf] = count }, {
				userCounts.removeAt(buf);
				if(free, { this.prFree(buf) });
			});
		});
	}

	// off the lists and freed (the posted code as before: ~buffer0.free;
	// ~buffer0 = nil;), if Radicles still holds it
	*prFree {arg buf;
		var storeIndex, bufIndex;
		storeIndex = (stores ? []).indexOf(buf);
		if(storeIndex.notNil and: { storeIDs[storeIndex][0] == \bstore }, { this.removeAt(storeIndex) });
		bufIndex = (BufferSystem.bufferArray ? []).indexOf(buf);
		if(bufIndex.notNil, { BufferSystem.freeAt(bufIndex) });
	}

	// the server started again: its buffers are gone (BufferSystem)
	*prForget {
		var keep = (storeIDs ? []).collect{|id| id[0] != \bstore };
		stores = (stores ? []).select{|item, i| keep[i] };
		storeIDs = (storeIDs ? []).select{|item, i| keep[i] };
		if(stores.isEmpty, { stores = nil; storeIDs = nil });
		userCounts = nil;
		readFolders = nil;
	}

	// folder: the Play folder to read a sound file from, when it is not the
	// one in use (a load carries its own: 5a, part 4)
	*addRaw {arg type, format, settings, function, folder;
		var path, boolean, typeStore, existFormat, bstoreIDs, filesInFolder;
		this.updateFree;
		bstoreIDs = this.bstoreIDs;
		case
		{type == \play} {
			path = this.getPlayPath(format, folder: folder);
		}
		{type == \sampler} {
			path = this.getSamplerPath(format, settings);
		}
		{type == \alloc} {
			path = settings;
		}
		{type == \cue} {
			path = this.getPlayPath(\audio, folder: folder);
		}
		{type == \ir} {
			path = this.getIRPath;
		};
		case
		{type == \play} {
			filesInFolder = PathName(path).files.collect{|item| item.fileNameWithoutExtension.asSymbol;};
			if(filesInFolder.includes(settings), {
				typeStore = this.addPlay(settings, path, {|buf|
					if(typeStore.notNil and: { buf.notNil }, {
						boolean = this.store(\bstore, type, format, settings);
						if(boolean, {
							stores = stores.add(buf);
							readFolders = (readFolders ?? { Dictionary.new }).put([type, format, settings], folder ? playFolder);
						});
					});
					function.(buf);
				});

			}, {
				"Buffer: file not found".radwarn;
				function.(nil);
			});
		}
		{type == \sampler} {
			typeStore = this.addSampler(settings, path, {|buf|
				if(typeStore.notNil and: { buf.notNil }, {
					boolean = this.store(\bstore, type, format, settings);
					if(boolean, {
						stores = stores.add(buf);
					});
				});
				function.(buf);
			});
		}
		{type == \alloc} {
			if(bstoreIDs.notNil, {
				existFormat = bstoreIDs.flop[1].indexOf(format);
			});
			if(existFormat.notNil, {
				typeStore = this.buffByID(bstoreIDs[existFormat]);
				("//Buffer already been used as: ~buffer" ++
					typeStore.bufnum).radshow;
			}, {
				typeStore = this.addAlloc(path, function: {|buf|
					if(typeStore.notNil and: { buf.notNil }, {
						boolean = this.store(\bstore, type, format, path);
						if(boolean, {
							stores = stores.add(buf);
						});
					});
					function.(buf);
				});
			});
		}
		{type == \cue} {
			filesInFolder = PathName(path).files.collect{|item| item.fileNameWithoutExtension.asSymbol};
			if(filesInFolder.includes(settings), {
				if(bstoreIDs.notNil, {
					existFormat = bstoreIDs.flop[1].indexOf(format);
				});
				if(existFormat.notNil, {
					typeStore = this.buffByID(bstoreIDs[existFormat]);
					("//Buffer already been used as: ~buffer" ++
						typeStore.bufnum).radshow;
				}, {
					typeStore = this.addCue(settings, path, function: {|buf|
						if(typeStore.notNil and: { buf.notNil }, {
							boolean = this.store(\bstore, type, format, settings);
							if(boolean, {
								stores = stores.add(buf);
								readFolders = (readFolders ?? { Dictionary.new }).put([type, format, settings], folder ? playFolder);
							});
						});
						function.(buf);
					});
				});
				}, {
				"Buffer: file not found".radwarn;
				function.(nil);
			});
		}
		{type == \ir} {
			/*filesInFolder = PathName(path).files.collect{|item| item.fileNameWithoutExtension.asSymbol};
			if(filesInFolder.includes(settings), {*/
				typeStore = this.addIR(settings, path, {|buf|
					if(typeStore.notNil and: { buf.notNil }, {
						boolean = this.store(\bstore, type, format, settings);
						if(boolean, {
							stores = stores.add(buf);
						});
					});
					function.(buf);
				});
				/*}, {
				"Buffer: file not found".radwarn;
				function.(nil);
			});*/
		}
		;
	}

	*add {arg type, settings, function, folder;
		var format, newSettings;

		case
		{(type == \play)} {
			format = playFormat;
			newSettings = settings;
		}
		{type == \sampler} {
			format = samplerFormat;
			newSettings = settings;
		}
		{type == \alloc} {
			format = settings[0];
			newSettings = settings.copyRange(1,3);
		}
		{type == \cue} {
			format = settings[0];
			newSettings = settings[1];
		}
		{type == \ir} {
			format = \audio;
			newSettings = settings;
		};
		this.addRaw(type, format, newSettings, function, folder);
	}

	*addAll {arg array, function, folder;
		var arr, cond;
		cond = Condition(false);
		{
			array.do{|item|
				cond.test = false;
				BStore.addRaw(item[0], item[1], item[2], {|buf|
					arr = arr.add(buf);
					cond.test = true;
					cond.signal;
				}, folder);
				Radicles.await(cond, "loading a buffer");
			};
			function.(arr);
		}.radfork;
	}

	*remove {arg type, format, settings, action;
		var bstoreIDs, bstoreIndex, bstores, thisBStore, freeBufArr, cond, bufIndex;
		{
			cond = Condition(false);
			//(every path calls action: a buffer that is not there, forgotten
			//when the server started again, is done at once: step 6, piece 3)
			bstoreIDs = this.bstoreIDs ? [];
			bstores = this.bstores ? [];
			if(type == \alloc, {
				bstoreIndex = if(bstoreIDs.isEmpty, { nil }, { bstoreIDs.flop[1].indexOfEqual(format) });
			}, {
				bstoreIndex = bstoreIDs.indexOfEqual([type, format, settings]);
			});
			if(bstoreIndex.isNil, { action.() }, {
				thisBStore = bstores[bstoreIndex];
				case
				{ [\play, \alloc, \cue, \ir].includes(type)} {
					bufIndex = (BufferSystem.bufferArray ? []).indexOf(thisBStore);
					if(bufIndex.notNil, {
						BufferSystem.freeAt(bufIndex, { cond.test = true; cond.signal });
					}, {
						cond.test = true;
					});
					this.removeAt(bstoreIndex);
					Radicles.await(cond, "freeing a buffer");
					action.();
				}
				{type == \sampler} {
					thisBStore.do{|item|
						if((bstores.flat.indicesOfEqual( item).size > 1).not, {
							freeBufArr = freeBufArr.add(BufferSystem.bufferArray.indexOf(item));
						});
					};
					BufferSystem.freeAtAll(freeBufArr.sort, {
						cond.test = true; cond.signal;
					});
					this.removeAt(bstoreIndex);
					Radicles.await(cond, "freeing buffers");
					action.();
				}
				{ action.() };
			});
		}.radfork;
	}

	*removeID {arg ids;
		var currentIDs;
		currentIDs = this.bstoreIDs;
		if(currentIDs.notNil, {
			if(currentIDs.indexOfEqual(ids).notNil, {
				this.remove(ids[0], ids[1], ids[2]);
			});
		});
	}

	*removeAll {
		this.removeBStores;
	}

	*removeByIndex {arg index;
		var ids;
		ids = this.bstoreIDs[index];
		if(ids.notNil, {
			this.remove(ids[0], ids[1], ids[2]);
		});
	}

	*removeIndices {arg indices;
		var count=0;
		{
			indices.do{|item|
				this.removeByIndex((item-count));
				count = count+1;
				Radicles.sync(server);
			}
		}.radfork;
	}

	*removeByArg {arg argument, index;
		var indices, count=0;
		indices = this.bstoreIDs.flop[index].indicesOfEqual(argument);
		if(indices.notNil, {
			this.removeIndices(indices);
		});
	}

	*removeByType {arg type;
		this.removeByArg(type, 0);
	}

	*removeByFormat {arg format;
		this.removeByArg(format, 1);
	}

	*removeBySetting {arg setting;
		this.removeByArg(setting, 2);
	}

	*updateFree {
		this.bstores.do{|buf, ind| if(buf.bufnum.isNil, {this.removeByIndex(ind); });};
	}

	*getDirPath {arg format=\audio, directory, subDir;
		var folderPath, fileIndex, selectedPath, dash;
		dash = "/";
		Platform.case(\windows, {dash = "\\"; });
		this.new;
		playPath = this.soundFilePath ++ dash ++ directory;
		if([\audio, \scpv].includes(format), {
			if(format == \audio, {
				folderPath = (playPath ++ subDir.asString);
			}, {
				folderPath = (playPath ++ "scpv" ++ dash ++ subDir.asString);
			});
		}, {
			"not a recognized audio format".radwarn;
		});
		^folderPath.asString;
	}

	*getPlayPath {arg format=\audio, fileName=\test, folder;
		var dash;
		dash = "/";
		Platform.case(\windows, {dash = "\\"; });
		^this.getDirPath(format, ("Play" ++ dash), folder ? playFolder);
	}

	*getSamplerPath {arg format=\audio, samplerName=\str;
		var dash;
		dash = "/";
		Platform.case(\windows, {dash = "\\"; });
		^this.getDirPath(format, ("Sampler" ++ dash), "");
	}

	*getIRPath {arg format=\audio, samplerName=\str;
		var dash, irpath;
		dash = "/";
		Platform.case(\windows, {dash = "\\"; });
		this.new;
		irpath = (this.soundFilePath ++ dash ++ "IR" ++ dash);
		^irpath;
	}

	*addPlay {arg settings, path, function;
		^BufferSystem.add(settings, path, function);
	}

	*addSampler {arg settings, path, function;
		var samplerArr;
		if(DataFile.read(\sampler).includes(settings), {
			samplerArr = DataFile.read(\sampler, settings);
			^BufferSystem.addAll(samplerArr, path, function);
		}, {
			"Sampler not found".radwarn;
		});
	}

	*addAlloc {arg settings, function;
		^BufferSystem.add(settings[0], settings[1], function, settings[2]);
	}

	*addCue {arg settings, path, function;
		^BufferSystem.add([settings, 'cue', [diskStart,diskBufSize]], path, function);
	}

	*addIR {arg settings, path, function;
		^BufferSystem.add(settings, path, function);
	}

	*buffByArg {arg argument, index;
		var indices, buffs, result, count=0;
		indices = this.bstoreIDs.flop[index].indicesOfEqual(argument);
		if(indices.notNil, {
			buffs = this.bstores.atAll(indices);
			if(buffs.size == 1, {
				result = buffs[0];
			}, {
				result = buffs;
			});
			^result;
		});
	}

	*buffByType {arg type;
		^this.buffByArg(type, 0);
	}

	*buffByFormat {arg format;
		^this.buffByArg(format, 1);
	}

	*buffBySetting {arg setting;
		^this.buffByArg(setting, 2);
	}

	*buffByID {arg bstoreID;
		^this.bstores[this.bstoreIDs.indexOfEqual(bstoreID)];
	}

	*bstoreTags {
		var newArr;
		this.bstoreIDs.do{|item| newArr = newArr.add(item.flat)};
		^newArr;
	}

	*buffByTag {arg bstoreID;
		^this.bstores[this.bstoreTags.indexOfEqual(bstoreID)];
	}

	*setBufferID {arg buffer, blockFuncString;
		var storeType, bufferID;
		case
		{buffer.isNumber} {
			storeType = \alloc;
			buffer = [(\alloc++allocCount).asSymbol, buffer];
			bufferID = [storeType, buffer[0], [buffer[1]] ];
			allocCount = allocCount + 1;
		}
		{buffer.isSymbol} {
			case
			{(blockFuncString.find("PlayBuf.ar(")).notNil} {
				storeType = \play;
				BStore.playFormat = \audio;
				bufferID = [storeType, \audio, buffer].flat;
			}
			{blockFuncString.find("PV_PlayBuf").notNil} {
				storeType = \play;
				BStore.playFormat = \scpv;
				bufferID = [storeType, \scpv, buffer];
			}
			{blockFuncString.find("DiskIn.ar(").notNil} {
				storeType = \cue;
				buffer = [(\cue++cueCount).asSymbol, buffer].flat;
				bufferID = [storeType, buffer].flat;
				cueCount = cueCount + 1;
			};
		};
		^[storeType, buffer, bufferID];
	}

	*buffStrByID {arg bstoreID;
		var buffer, bufIndex, bufString;
		buffer = this.buffByID(bstoreID);
		^BufferSystem.getGlobVar(buffer);
	}

	*buffIDstoStrArr {arg bstoreIDArr;
		^bstoreIDArr.collect({|item| this.buffStrByID(item) });
	}

}