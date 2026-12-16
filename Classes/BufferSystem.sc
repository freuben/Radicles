BufferSystem : Radicles {classvar <bufferArray, <globVarArray,
	<tags, countTag=0, <bufAlloc, <>defaultPath,
	<>postWin, countCue=0,  <>bufcount=0, <generation=0, runNums;

	// the server started again (after a crash, or a reboot): the buffers it
	// held are gone, so the lists forget them (a sound file is read again
	// when it is played, instead of "File already allocated" handing back a
	// buffer that is not there), and it is said (step 6, piece 3; C8)
	*initClass {
		Class.initClassTree(ServerBoot);
		ServerBoot.add(this);
	}

	*doOnServerBoot {arg srv;
		var names, recs, again;
		if(srv === (server ? Server.default), {
			//the @ buffers are made again, each with its recording (step 6
			//piece 7a): what they were is taken before the lists forget them
			again = RadRecordings.prBeforeBoot;
			names = (tags ? []).collect(_.asString);
			bufferArray = nil;
			globVarArray = nil;
			tags = nil;
			bufcount = 0;
			generation = generation + 1;
			runNums = nil;
			BStore.prForget;
			//(the effects' and the recorder's lists name buffers too)
			aZ !? {|mixer| mixer.prForgetBuffers };
			recs = Block.prForgetBuffers;
			if(names.notEmpty or: { recs > 0 }, {
				Radicles.say("the server started again: the buffers it held are gone"
					++ if(names.notEmpty, { " (" ++ names.join(", ") ++ ")" }, { "" })
					++ "; a sound file is read again when it is played"
					++ if(again.notEmpty, { "; " ++ RadRecordings.bootWords(again) }, { "" }));
			});
			RadRecordings.prAfterBoot(again);
		});
	}

	// the next buffer number: counting up from the last one taken, the first
	// that is free in the server's allocator, which then holds it (a buffer
	// of one's own, Buffer.alloc, can never be given it); past the last
	// number it goes on from the first. nil (and said) when none is free.
	// The posted code keeps its form: ~buffer3 = Buffer.read(s, ..., bufnum: 3)
	*bufferCount {
		^this.prRun(1)
	}

	// n numbers in a row, all free, held in the allocator one by one (each is
	// freed by its own Buffer.free): wavetable sets (VOsc) read consecutive
	// numbers. The first of them, or nil (and said).
	*prRun {arg n = 1;
		var alloc = server.bufferAllocator, first, last, starts, start, taken;
		first = alloc.pos;
		last = alloc.addrOffset + alloc.size - 1;
		//(every number of the range is tried as a start, from the count on,
		//wrapping: a start past last - n + 1 is skipped)
		starts = last - first + 1;
		if(bufcount < first or: { bufcount > last }, { bufcount = first });
		starts.do{|i|
			var candidate;
			if(start.isNil, {
				candidate = first + ((bufcount - first + i) % (last - first + 1));
				if(candidate + n - 1 <= last, {
					taken = [];
					n.do{|k|
						if(taken.size == k and: { alloc.reserve(candidate + k, 1, false).notNil }, {
							taken = taken.add(candidate + k) });
					};
					if(taken.size == n, { start = candidate }, { taken.do{|num| alloc.free(num) } });
				});
			});
		};
		if(start.isNil, {
			Radicles.problem("no free buffer number on the server" ++ if(n > 1, { " (" ++ n ++ " in a row)" }, { "" }));
		}, {
			bufcount = if(start + n - 1 >= last, { first }, { start + n });
		});
		^start
	}

	// a run of n numbers held for buffers about to be allocated with them
	// (alloc's bufnum): a wavetable set. The first, or nil.
	*reserveRun {arg n;
		var start = this.prRun(n);
		if(start.notNil, {
			runNums = runNums ?? { IdentitySet.new };
			n.do{|k| runNums.add(start + k) };
		});
		^start
	}

	// numbers of a run that were not used (a start cancelled) go back. gen:
	// the generation it was reserved in; after a restart the numbers are not
	// this server's to free (they may be another buffer's now)
	*releaseRun {arg start, n, gen;
		if(start.notNil and: { runNums.notNil } and: { gen.isNil or: { gen == generation } }, {
			n.do{|k|
				if(runNums.includes(start + k), {
					runNums.remove(start + k);
					server.bufferAllocator.free(start + k);
				});
			};
		});
	}

	// bufnum, if it was held for this buffer by reserveRun; else the next
	*prTake {arg bufnum;
		^if(bufnum.notNil and: { runNums.notNil } and: { runNums.includes(bufnum) }, {
			runNums.remove(bufnum);
			bufnum
		}, { this.bufferCount })
	}

	// what a load gives back: nothing if the server started again while it
	// loaded (the buffer was asked of the server that is gone; the lists were
	// emptied, so it is not in them). No free is sent: on the new server its
	// number may be another buffer's.
	*prCurrent {arg result, gen;
		^if(gen == generation, { result }, {
			Radicles.say("a buffer loading when the server started again was dropped");
			nil
		})
	}

	*read {arg pathName, function, channels;
		var buffer, globVar, num, gen;
		this.new;
		if(server.serverRunning, {
			server.makeBundle(nil, {
				{
					bufAlloc = true;
					gen = generation;
					num = this.bufferCount;
					globVar = "~buffer" ++ num;
					globVarArray = globVarArray.add(globVar);
					if(channels.isNil, {
						(globVar ++ " = " ++ "Buffer.read(s, " ++ pathName.cs ++
							", bufnum: " ++ num ++ ");").radcode;
					}, {
						(globVar ++ " = " ++ "Buffer.readChannel(s, " ++ pathName.cs ++
							", bufnum: " ++ num ++ ", channels: " ++ channels ++ ");")
						.radcode;
					});
					buffer = globVar.interpret;
					bufferArray = bufferArray.add(buffer);
					if(channels.isNil, {
						tags = tags.add(this.pathToTag(pathName));
					}, {
						tags = tags.add((this.pathToTag(pathName) ++
							channels).asSymbol);
					});
					Radicles.sync(server);
					bufAlloc = false;
					function.(this.prCurrent(buffer, gen));
				}.radfork;
			});
		}, {"Server not running".radwarn});
	}

	*readAll {arg pathArr, function, channelsArr;
		var buffer, returnArray, globVar, num, gen;
		this.new;
		if(server.serverRunning, {
			server.makeBundle(nil, {
				{
					bufAlloc = true;
					gen = generation;
					//(stopped if the server started again during a load: the rest
					//would go to the new server and lists, and be dropped; step 6, piece 3)
					pathArr.do{|item, index|
						if(gen == generation, {
							num = this.bufferCount;
							globVar = "~buffer" ++ num;
							globVarArray = globVarArray.add(globVar);
							if(channelsArr.isNil, {
								(globVar ++ " = " ++ "Buffer.read(s, " ++ item.cs ++
									", bufnum: " ++ num ++ ");").radcode;
							}, {
								if(channelsArr[index].isNil, {
									(globVar ++ " = " ++ "Buffer.read(s, " ++ item.cs ++
										", bufnum: " ++ num ++ ");").radcode;
								}, {
									(globVar ++ " = " ++ "Buffer.readChannel(s, " ++ item.cs ++
										", bufnum: " ++ num ++ ", channels: " ++
										channelsArr[index] ++ ");").radcode;
								});
							});
							buffer = globVar.interpret;
							bufferArray = bufferArray.add(buffer);
							if(channelsArr.isNil, {
								tags = tags.add(this.pathToTag(item));
							}, {
								if(channelsArr[index].isNil, {
									tags = tags.add(this.pathToTag(item));
								}, {
									tags = tags.add((this.pathToTag(item) ++  channelsArr[index])
										.asSymbol);
								});
							});
							returnArray = returnArray.add(buffer);
							Radicles.sync(server);
						});
					};
					function.(this.prCurrent(returnArray, gen));
					bufAlloc = false;
				}.radfork;
			});
		}, {"Server not running".radwarn});
	}

	*readDir {arg path, function, channelsArr;
		var myPath, newArr;
		if(path.notNil, {
			myPath = PathName.new(path);
			myPath.files.do{|item| newArr = newArr.add(item.fullPath)};
			this.readAll(newArr, function, channelsArr);
		}, {
			"Not path specified".radwarn;
		});
	}

	*bufferInfo {var array, tag, count=0;
		bufferArray.do{|item|
			if(item.path.notNil, {
				tag = this.pathToTag(item.path);
			}, {
				tag = ("alloc" ++ count).asSymbol;
				count = count + 1;
			});
			array = array.add([tag, item.numChannels, item.bufnum,
				item.numFrames, item.sampleRate, item.path]);
		};
		^array;
	}

	*bufferPaths {var arr;
		bufferArray.do{|item|
			if(item.path.notNil, {
				arr = arr.add([item.path, item]);
			});
		};
		^arr;
	}

	*getPath {arg fileName=\test, pathDir;
		var folderPath, fileIndex, selectedPath;
		var myPath, newArray, newerArr;
		myPath = PathName.new(pathDir);
		myPath.files.do{|item| newArray =
			newArray.add(item.fileNameWithoutExtension)};
		newArray.do{|item, index|
			if(item.asSymbol == fileName, {
				fileIndex = index;
			});
		};

		if(fileIndex.notNil, {
			myPath = PathName.new(pathDir);
			myPath.files.do{|item| newerArr = newerArr.add(item.fullPath)};
			selectedPath = newerArr[fileIndex]
		}, {
			"Incorrect fileName, soundfile does not exist".radwarn;
		});

		^selectedPath;
	}

	*alloc {arg numFrames, numChannels, function, bufnum;
		var buffer, globVar, num, gen;
		this.new;
		numFrames ?? {numFrames = 44100};
		numChannels ?? {numChannels = 1};
		if(server.serverRunning, {
			server.makeBundle(nil, {
				{
					bufAlloc = true;
					gen = generation;
					num = this.prTake(bufnum);
					globVar = "~buffer" ++ num;
					globVarArray = globVarArray.add(globVar);
					(globVar ++ " = " ++ "Buffer.alloc(s, " ++ numFrames ++ ", " ++
						numChannels ++ ", bufnum: " ++ num ++ ");").radcode;
					buffer = globVar.interpret;
					bufferArray = bufferArray.add(buffer);
					tags = tags.add( ("alloc" ++ countTag).asSymbol );
					countTag = countTag + 1;
					Radicles.sync(server);
					bufAlloc = false;
					function.(this.prCurrent(buffer, gen));
				}.radfork;
			});
		}, {
			"Server is not running".radwarn;
		});
	}

	*allocAll {arg argArr, function;
		var buffer, returnArr, globVar, num, gen, run;
		this.new;
		if(server.serverRunning, {
			server.makeBundle(nil, {
				{
					bufAlloc = true;
					gen = generation;
					//(in a row, for wavetable sets: each one still held by its own number)
					run = this.prRun(argArr.size);
					//(stopped if the server started again during a load: the rest
					//would go to the new server and lists, and be dropped; step 6, piece 3)
					argArr.do{|item, index|
						if(gen == generation, {
							item[0] ?? {item[0] = 44100};
							item[1] ?? {item[1] = 1};
							num = if(run.notNil, { run + index }, { this.bufferCount });
							globVar = "~buffer" ++ num;
							globVarArray = globVarArray.add(globVar);
							(globVar ++ " = " ++ "Buffer.alloc(s, " ++ item[0] ++ ", " ++
								item[1] ++ ", bufnum: " ++ num ++ ");").radcode;
							buffer = globVar.interpret;
							bufferArray = bufferArray.add(buffer);
							tags = tags.add( ("alloc" ++ countTag).asSymbol );
							countTag = countTag + 1;
							returnArr = returnArr.add(buffer);
							Radicles.sync(server);
						});
					};
					bufAlloc = false;
					function.(this.prCurrent(returnArr, gen));
				}.radfork;
			});
		}, {
			"Server is not running".radwarn;
		});
	}

	*cue {arg pathName, startFrame=0, bufSize=1, function;
		var buffer, chanNum, cueSize, globVar, num, gen;
		this.new;
		if(server.serverRunning, {
			server.makeBundle(nil, {
				{
					bufAlloc = true;
					gen = generation;
					chanNum = this.fileNumChannels(pathName);
					cueSize = 32768*bufSize;
					num = this.bufferCount;
					globVar = "~buffer" ++ num;
					globVarArray = globVarArray.add(globVar);
					(globVar ++ " = " ++ "Buffer.cueSoundFileBuf(s, " ++ pathName.cs ++
						", " ++ startFrame ++ ", " ++ chanNum ++  ", " ++ cueSize ++
						", bufnum: " ++ num ++ ");").radcode;
					buffer = globVar.interpret;
					bufferArray = bufferArray.add(buffer);
					tags = tags.add(("disk" ++ countCue ++ "_" ++
						this.pathToTag(pathName)).asSymbol);
					countCue = countCue + 1;
					Radicles.sync(server);
					bufAlloc = false;
					function.(this.prCurrent(buffer, gen));
				}.radfork;
			});
		}, {"Server not running".radwarn});
	}

	*cueAll {arg arr, function;
		//arr: [ [path1, [startFrame1, bufSize1], [path2, [startFrame2, bufSize2]...]
		var buffer, returnArray, file, chanNum, newArr, globVar, cueSize, num, gen;
		this.new;
		if(server.serverRunning, {
			server.makeBundle(nil, {
				{
					bufAlloc = true;
					gen = generation;
					//(stopped if the server started again during a load: the rest
					//would go to the new server and lists, and be dropped; step 6, piece 3)
					arr.do{|item|
						if(gen == generation, {
							chanNum = this.fileNumChannels(item[0]);
							if(item[1].notNil, {
								newArr = item[1];
							}, {
								newArr = [0,1];
							});
							cueSize = 32768*newArr[1];
							num = this.bufferCount;
							globVar = "~buffer" ++ num;
							globVarArray = globVarArray.add(globVar);
							(globVar ++ " = " ++ "Buffer.cueSoundFileBuf(s, " ++ item[0].cs ++
								", " ++ newArr[0] ++ ", " ++ chanNum ++  ", " ++ cueSize ++
								", bufnum: " ++ num ++ ");").radcode;
							buffer = globVar.interpret;
							bufferArray = bufferArray.add(buffer);
							tags = tags.add(("disk" ++ countCue ++ "_" ++
								this.pathToTag(item[0])).asSymbol);
							countCue = countCue + 1;
							returnArray = returnArray.add(buffer);
							Radicles.sync(server);
						});
					};
					function.(this.prCurrent(returnArray, gen));
					bufAlloc = false;
				}.radfork;
			});
		}, {"Server not running".radwarn});
	}

	// bufnum: for an allocation, a number held for it by reserveRun
	*add {arg arg1, arg2, function, bufnum;
		var getPath, getIndex, getBufferPaths, cueBool, buffunction, readChanBuf;
		if(arg1.isNumber, {
			//allocate buffer: arg1: frames, arg2: channels, arg3: bufnum
			this.alloc(arg1, arg2, function, bufnum)
		}, {
			//read buffer: arg1: fileName, arg2: pathDir
			arg2 ?? {arg2 = defaultPath};
			if(arg2.notNil, {
				cueBool = arg1.isArray.not;
				if(cueBool, {
					getPath = this.getPath(arg1, arg2);
				}, {
					getPath = this.getPath(arg1[0], arg2);
				});
				buffunction = {
					if(cueBool, {
						this.read(getPath, function);
					}, {
						if(arg1[1].isSymbol, {
							this.cue(getPath, arg1[2][0], arg1[2][1], function);
						}, {
							this.read(getPath, function, arg1[1]);
						});
					});
				};
				if(getPath.notNil, {
					getBufferPaths = this.bufferPaths;
					if(getBufferPaths.notNil, {
						getIndex = getBufferPaths.flop[0].indexOfEqual(getPath);
						if(getIndex.isNil, {
							buffunction.();
						}, {
							if(cueBool, {
								if(tags.includes(arg1), {
									("//File already allocated as: ~buffer" ++
										this.get(arg1).bufnum ).radshow;
									function.(this.get(arg1));
								}, {
									buffunction.();
								});
							}, {
								readChanBuf = ((arg1[0] ++ arg1[1]).asSymbol);
								if(tags.includes(readChanBuf), {
									("//File already allocated as: ~buffer" ++
										this.get(readChanBuf).bufnum ).radshow;
									function.(this.get(readChanBuf));
								}, {
									buffunction.();
								});
							});
						});
					}, {
						buffunction.();
					});
				});
			}, {
				"No path selected".radwarn;
			});
		});
	}

	*addAllPaths {arg arr, path, function;
		var allBuffers;
		{
			path ?? {path = defaultPath!arr.size};
			arr.do{|item, index|
				if(item.isArray.not, {
					this.add(item, path[index], {|buf| allBuffers = allBuffers.add(buf)} );
				}, {
					if(item[0].isNumber, {
						this.add(item[0], item[1], {|buf| allBuffers = allBuffers.add(buf)});
					}, {
						this.add(item, path[index], {|buf| allBuffers = allBuffers.add(buf)});
					});
				});
				Radicles.sync(server);
			};
			Radicles.sync(server);
			if(allBuffers.notNil, {
			function.(allBuffers.rejectSame);
			}, {
				function.();
			});
		}.radfork;
	}

	*addAll {arg arr, path, function;
		var allBuffers;
		{
			path ?? {path = defaultPath};
			arr.do{|item|
				if(item.isArray.not, {
					this.add(item, path, {|buf| allBuffers = allBuffers.add(buf)} );
				}, {
					if(item[0].isNumber, {
						this.add(item[0], item[1], {|buf| allBuffers = allBuffers.add(buf)});
					}, {
						this.add(item, path, {|buf| allBuffers = allBuffers.add(buf)});
					});
				});
				Radicles.sync(server);
			};
			Radicles.sync(server);
			if(allBuffers.notNil, {
			function.(allBuffers.rejectSame);
			}, {
				function.();
			});
		}.radfork;
	}

	*addPairs {arg arr, function, readChansArr;
		var newArr;
		if(arr.indexOf(nil).notNil.not, {
			if(arr.flat[0].isNumber, {
				//allocate arr: [frames, channels]
				this.addAllPaths(arr.clump(2), function: function)
			}, {
				newArr = arr.clump(2).flop;
				this.addAllPaths(newArr[0], newArr[1], function, readChansArr);
			});
		}, {
			"Not all infomation is specified".radwarn;
		});
	}

	*addDir {arg path, function;
		var myPath, newArr;
		path ?? {path = defaultPath};
		if(path.notNil, {
			myPath = PathName.new(path);
			myPath.files.do{|item|
				newArr = newArr.add(item.fileNameWithoutExtension.asSymbol;
			)};
			this.addAll(newArr, path, function);
		}, {
			"Not path specified".radwarn;
		});
	}

	*cueDir {arg path, startFrame=0, bufSize=1, function;
		var myPath, newArr;
		path ?? {path = defaultPath};
		if(path.notNil, {
			myPath = PathName.new(path);
			myPath.files.do{|item|
				newArr = newArr.add(
					[item.fileNameWithoutExtension.asSymbol, 'cue', [startFrame, bufSize]]
			)};
			newArr.postln;
			this.addAll(newArr, path, function);
		}, {
			"Not path specified".radwarn;
		});
	}

	*fileNames {var tagArr;
		if(bufferArray.notNil, {
			bufferArray.do{ |item|
				var filePath, allocTag;
				filePath = item.path;
				if(filePath.notNil, {
					tagArr = tagArr.add(PathName(filePath).fileName.asSymbol);
					/*function.(filePath).asSymbol;*/
				});
			};
			if(tagArr.notNil, {
				^tagArr;
			}, {
				"No files allocated".radwarn;
			});
		}, {
			"No buffers allocated".radwarn;
		});
	}

	*get {arg tag;
		var resultBuf, bufIndex, symbols;
		if(bufferArray.notNil, {
			symbols = this.tags;
			bufIndex = symbols.indexOfEqual(tag);
			if(bufIndex.notNil, {
				resultBuf = bufferArray[bufIndex];
			}, {
				"Tag not found".radwarn;
			});
		}, {
			"No buffers allocated".radwarn;
		});
		^resultBuf;
	}

	*getGlobVar {arg buf;
		var bufIndex, bufString;
		bufIndex = BufferSystem.bufferArray.indexOf(buf);
		bufString = BufferSystem.globVarArray[bufIndex];
		^bufString;
	}

	*getGlobVarArr {arg bufArr;
		^bufArr.collect{|item| this.getGlobVar(item) };
	}

	*getFile {arg string;
		var resultBuf;
		if(bufferArray.notNil, {
			bufferArray.do{|item|
				if(item.path.notNil, {
					if(string == item.path.basename, {resultBuf = item});
				});
			};
		}, {
			"No buffers allocated".radwarn;
		});
		^resultBuf;
	}

	*getFromPath {arg string;
		var resultBuf;
		if(bufferArray.notNil, {
			bufferArray.do{|item|
				if(item.path.notNil, {
					if(string == item.path, {resultBuf = item});
				});
			};
		}, {
			"No buffers allocated".radwarn;
		});
		^resultBuf;
	}

	*fileNumChannels {arg path;
		var file, chanNum;
		file = SoundFile.new;
		file.openRead(path);
		chanNum = file.numChannels;
		file.close;
		^chanNum;
	}

	*arrDir {
		^bufferArray.collect{|item| item.path.dirname }.rejectSame;
	}

	*bufferByDir {var indexArr, indexShape;
		this.arrDir.do{|subdir, index|
			bufferArray.do{|buf|
				if(buf.path.dirname == subdir, {indexArr = indexArr.add(index)});
			}
		};
		(indexArr.last+1).do{|item|	indexShape =
			indexShape.add(indexArr.indicesOfEqual(item) ); };
		^bufferArray.reshapeLike(indexShape);
	}

	*readSubDirs {arg path, function, readChansArr;
		var fullPaths;
		path ?? {path = defaultPath};
		PathName(path).entries.do{|subfolder|
			subfolder.entries.do{|file| fullPaths = fullPaths.add(file.fullPath) };
		};
		if(fullPaths.notNil, {
			this.readAll(fullPaths, { function.(this.bufferByDir); }, readChansArr);
		}, {
			"No subdirectories in this directory".radwarn;
		});
	}

	*addSubDirs {arg path, function;
		var arr;
		path ?? {path = defaultPath};
		PathName(path).entries.do{|subfolder|
			subfolder.entries.do{|file|
				arr = arr.add([file.fileNameWithoutExtension.asSymbol, file.fullPath.dirname]) };
		};
		if(arr.notNil, {
			this.addAllPaths(arr.flop[0], arr.flop[1], { function.(this.bufferByDir); });
		}, {
			"No subdirectories in this directory".radwarn;
		});
	}

	*freeAt {arg index, action;
		var freeFunc;
		if(bufferArray.notNil, {
			if(bufferArray.isEmpty.not, {
				if(bufferArray[index].notNil, {
					freeFunc = 		{
						(globVarArray[index] ++ ".free;").radcode;
					(globVarArray[index] ++ " = nil;").radcode;
					bufferArray.removeAt(index);
					globVarArray.removeAt(index);
					tags.removeAt(index);
					};
					if(action.isNil, {
						freeFunc.();
					}, {
					{
						freeFunc.();
						Radicles.sync(server);
						action.();
					}.radfork;
					});
				}, {
					"Index not found".radwarn; action.();
				});
			}, {
				"Buffers system is empty".radwarn; action.();
			});
		}, {
			"No buffers found".radwarn; action.();
		});
	}

	*freeAtAll {arg indexArr, action;
		var count=0;
		{
		indexArr.do{|index| this.freeAt(index - count); Radicles.sync(server); count = count + 1};
			action.();
		}.radfork;
	}

	*free {arg tag;
		var resultBuf, bufIndex, symbols;
		if(bufferArray.notNil, {
			symbols = this.tags;
			bufIndex = symbols.indexOfEqual(tag);
			if(bufIndex.notNil, {
				(globVarArray[bufIndex] ++ ".free;").radcode;
				(globVarArray[bufIndex] ++ " = nil;").radcode;
				bufferArray.removeAt(bufIndex);
				globVarArray.removeAt(bufIndex);
				tags.removeAt(bufIndex);
			}, {
				"Tag not found".radwarn;
			});
		}, {
			"No buffers allocated".radwarn;
		});
	}

	*freeAll {arg tagArr;
		if(tagArr.notNil, {
			tagArr.do{|tag| this.free(tag);};
		}, {
			globVarArray.do{|item|
				(item ++ ".free;").radcode;
				(item ++ " = nil;").radcode;
			};
			bufferArray = nil;
			globVarArray = nil;
			tags = nil;
			bufcount = 0;
		});
	}

	*pathToTag {arg path;
		var myPath;
		myPath = PathName.new(path);
		^myPath.fileNameWithoutExtension.asSymbol;
	}

	*dirTags {arg path;
		var myPath, finalArr;
		path ?? {path = defaultPath};
		myPath = PathName.new(path);
		myPath.files.do{|item|
			finalArr = finalArr.add(item.fileNameWithoutExtension.asSymbol);
		};
		^finalArr;
	}

	*dirDialog {
		FileDialog({ |path|
			this.dirTags(path[0]).radpost(\doln);
			path[0].radpost(\post);
		}, {
			"cancelled".radwarn;
		}, 2);
	}

	*setDefaultPath {
		FileDialog({ |path|
			defaultPath = path[0];
			defaultPath.radpost(\post)
		}, {
			"cancelled".radwarn;
		}, 2);
	}

}