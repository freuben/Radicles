CallWindow : Radicles {var <text, <>storeArr, <>storeIndex=0, <>lang, <>post=true, <>rootDir;
	var <>recordHistory, startTime, historyPath, <keyFunc, <callwin, <backgroundColor,
	<>varString, <>replace=false;

	*new {arg window, bounds, font, qpalette, settings,
		postWhere, postType, postWin, postBool, storeSize=10;
		^super.new.initCallWindow(window, bounds, font, qpalette,
			settings, postWhere, postType, postWin, postBool, storeSize);
	}

	initCallWindow {arg window, bounds, font, qpalette, settings,
		postWhere=\ide, postType=\ln, postWin, postBool, storeSize=10, startup=true;

		storeArr=[]!storeSize;
		lang=\cmd;
		recordHistory = false;

		bounds ?? {bounds = Window.win2Right};
		font ?? {font=Font("Monaco", 12)};
		qpalette ?? {qpalette = QPalette.dark; backgroundColor = Color.black};

		if(window.isNil, {
			("You must provide a window as first argument, " ++
				"otherwise use the .window class method").warn; //(for whoever writes code with CallWindow, not for the performer)
		}, {
			callwin = window;
			text = TextView(window.asView, bounds).focus(true);
			text.font_(font).palette_(qpalette).background_(backgroundColor);
			keyFunc = {arg keycode, input=\keyboard;
				var string;
				case
				{keycode == 13} { //if return, then evaluate line in textView as string
					if(input == \keyboard, {
						string = text.currentLine;
					}, {
						text.backspace;
						string = text.currentLine;
						text.addString($\r);
					});
					/*string.postln;*/
					if(string != "", {
						string.do({arg char, i;
							if(char.ascii == 10, {
								string = string.copyRange(0, string.size-2);
							}); //if you get return in string, get rid of it
						});
						this.callFunc(string, postWin, postWhere, postType, postBool);
					});
				}
				{keycode == 67} {
					{1.do({
						this.clearWindow;
						0.01.yield;
					})}.fork(AppClock);
				}
			};

			text.keyDownAction_({arg text, key, modifiers, keycode;
				if(lang == \cmd, {
					if(modifiers == 524288, {
						keyFunc.(13);
					}, {
						keyFunc.(keycode);
					});
				});

				if(recordHistory, {
					SystemClock.sched(0.0, {arg time;
						this.writeHistory(\keyDownAction, time, key);
						nil;
					});
				});

			});

			//add from file
			rootDir = (filesPath +/+ "Settings/CallWindow/"); //filesPath has no trailing slash

			if(settings.notNil, {
				this.addSettings(settings.asString);
			});
			if(startup, {
				this.loadStartUp;
			});
		});
	}

	*window {arg name="Call Window", bounds, font, qpalette, settings,
		postWhere, postType, postWin, postBool=true, storeSize=10;
		var window;

		bounds ?? {bounds = Window.win2Right};

		window = Window.new(name, bounds.asRect).front;
		^this.new(window, Rect(0,0,bounds.width, bounds.height), font, qpalette,
			settings, postWhere, postType, postWin, postBool, storeSize);
	}

	background {arg color;
		text.background_(color);
	}

	fontColor {arg color;
		text.stringColor_(color);
	}

	callFunc {arg string, postWin, postWhere=\both, postType=\ln, postBool=true, callIndex;
		var inputArr, typeArr, index, selectArr, selectItem, funcArr;
		var arrString, arrInterpret, finalArr, callInd, thisStringArr, thisReplaceString;
		var arr1, arr2, arr3, arr4, arr5, arrArr, arrArr2, thisInd;

		// a command with no source yet was typed (or scheduled from a typed
		// command); one triggered by a controller keeps the controller's source
		if(Radicles.source.isNil, {
			^Radicles.withSource(\typed, {
				this.callFunc(string, postWin, postWhere, postType, postBool, callIndex) });
		});

		if(Radicles.myImprov.notNil, {
			("[ " ++ string ++ " ]").radpost;
		});

		if(lang != \sc, {

			if(string.contains("{").and(string.contains("}")), {
				arr1 = string.findAll("{");
				arr2 = string.findAll("}");
				arr3 = ([arr1] ++ [arr2]).flop;
				arr4 = arr3.collect{|item| string.copyRange(item[0], item[1]) };
				arr5 = arr4.collect{|item| item.interpret.() };
				arr4.do{|item, index| string = string.replace(item, arr5[index].asString) };
			});

			if((string.contains("(").and(string.contains(")")))
				.or((string.contains("[")).and(string.contains("]"))), {
					case
					{string.contains("(").and(string.contains(")"))} {
						if(string.contains("_"), {
							inputArr = string.split2($ , ", ");
						}, {
							inputArr = string;
						});
					}
					{string.contains("[").and(string.contains("]"))} {
						inputArr = string.split2($ , ", ");
					}
					;
				}, {
					inputArr = string.split($ ); //split string by the space and convert as array
			});

			if(postBool, {
				if(postWin.notNil, {
					inputArr.postin(postWhere, postType, postWin);
				}, {
					inputArr.postln;
				}); //post in any 'post' window
			});
			if(inputArr.isString.not, {
				inputArr.do({|item|
					// a dash makes a range only between two whole numbers (1-4);
					// at the start it is a negative number (-10, -inf). Any other
					// word with a dash is a name (a preset or file such as
					// warm-shift, kick-01); it used to be taken for a range, and the
					// command failed (18 Nov 2026)
					var isRange = "^[0-9]+-[0-9]+$".matchRegexp(item);
					if((item.isStringNumber).or(isRange).or(item.beginsWith("-")).or(
						item.contains("[").and(item.contains("]"))), {
						case
						{item.isStringNumber} {
							typeArr = typeArr.add(\num);
							funcArr = funcArr.add(item.interpret);
						}
						{item.contains("[").and(item.contains("]"))} {
							typeArr = typeArr.add(\arr);
							arrInterpret = item.interpretRad;
							funcArr = funcArr.add(arrInterpret);
						}
						{item.contains("-")} {
							if(item[0] == $-, {
								typeArr = typeArr.add(\num);
								funcArr = funcArr.add(item.interpret);
							}, {
								typeArr = typeArr.add(\dash);
								arrString = nil;
								arrString = item.replace("-", ",");
								arrString = arrString.insert(0, "[");
								arrString = arrString.insert(arrString.size, "]");
								arrInterpret = nil;
								arrInterpret = arrString.interpret;
								finalArr = nil;
								finalArr = Array.series(arrInterpret[1]-arrInterpret[0]+1, arrInterpret[0], 1);
								funcArr = funcArr.add(finalArr);
							});
						}
					}, {
						typeArr = typeArr.add(\str);
						funcArr = funcArr.add(item.asSymbol);
					});
				});
			});
			if(funcArr.notNil, {
				//look for commands
				callIndex ?? {callIndex = storeIndex};
				selectArr = storeArr[callIndex].select({|item| item[0] == inputArr[0].asSymbol});
				if(selectArr.isEmpty, {
					if((funcArr[0].isArray).or(funcArr[0].isNumber), {
						case
						{funcArr[0].isArray
						} {
							this.callFunc(("arrayID " ++ string), postWin, postWhere, postType, postBool);
						}
						{funcArr[0].isNumber
						} {
							this.callFunc(("numberID " ++ string), postWin, postWhere, postType, postBool);
						};
					}, {
						if(["numberID", "arrayID"].includesEqual(inputArr[0].asString), {
							Radicles.problem("no command starts with a number or a list (typed: "
								++ string.asString.copyToEnd(inputArr[0].size + 1) ++ ")");
						}, {
							Radicles.problem("no command called " ++ inputArr[0] ++ " (typed: " ++ string ++ ")");
						});
					});
				}, {
					selectItem = selectArr.select({|item| item[1] == typeArr}).unbubble;
					if(selectItem.isNil, {
						//the forms the command does take, by what follows its name
						Radicles.problem(inputArr[0].asString ++ " does not take what was typed (" ++ string ++ "). It takes: "
							++ selectArr.collect{|item| if(item[1].size < 2, { "nothing" }, { item[1].drop(1).join(" ") }) }.asSet.asArray.sort.join(" | "));
					}, {
						//a command that adds or removes something takes its
						//turn (RadTurn); one that moves a value runs now
						RadTurn.typed = string;
						if(RadTurn.takes(inputArr[0], funcArr), {
							RadTurn.take(string, { selectItem[2].valueArray(funcArr) },
								if(RadTurn.starts.includes(inputArr[0].asSymbol), { RadTurn.prBlockOf(inputArr[0].asSymbol, funcArr) }));
						}, {
							selectItem[2].valueArray(funcArr);
						});
					});
				});
			}, {
				case
				{string.contains("(").and(string.contains(")"))} {
					if(string.last == $), {
						callInd = 0;
					}, {
						callInd = string.last.asString.interpret;
						inputArr = inputArr.copyRange(0, inputArr.size-3);
					});
					if(inputArr.contains("_"), {
						/*inputArr = inputArr.split2($ , ", ");*/
						/*inputArr.cs.postln;*/
					}, {
						if(inputArr.contains("->"), {
							this.association(inputArr, callInd);
						}, {
							case
							{inputArr.contains("=")} {
								arr1 = inputArr.copyRange(1, inputArr.size-2);
								thisInd = arr1.find(" = ");
								arr2 = arr1.copyFromStart(thisInd-1);
								arr3 = arr1.copyRange(thisInd+3, arr1.size+1);
								("~callWindowGlobVar.add(" ++ arr2.asSymbol.cs ++
									", ['str'], {~callWindowGlobVar.callFunc(" ++ arr3.cs ++ ") });").radcode;
							}
							{inputArr.contains("<>")} {
								Radicles.hidconnect(inputArr);
							}
							{inputArr.contains("&")} {
								inputArr = inputArr.replace(" &", "&").replace("& ", "&");
								arr1 = inputArr.copyRange(1, inputArr.size-2).split($&);
								//the parts start together, as they always have: the
								//line takes one turn as a whole (RadTurn), and its
								//parts run at the same time inside it
								//(a line of commands that only move values does not
								//wait; the line holds its turn until every part has
								//ended, so one part that glides does not end it
								//while another still builds)
								if(arr1.any{|item| RadTurn.takesTyped(item) }, {
									RadTurn.take(string, {
										RadTurn.hold;
										arr1.do{|item|
											RadTurn.keep({ this.callFunc(item) }).defer;
										};
									});
								}, {
									arr1.do{|item| { this.callFunc(item) }.defer };
								});
							}
							{inputArr.contains("^")} {
								inputArr = inputArr.replace(" ^", "^").replace("^ ", "^");
								arr1 = inputArr.copyRange(1, inputArr.size-2).split($^);
								if((arr1[0] == ""), {
									Radicles.schedAction({ this.callFunc(arr1[1]); });
								}, {
									arr2 = arr1[0].split($ );
									if(arr2.size == 1, {
										if(Radicles.beatsFuncArr.isNil, {arr3 = 0}, {
											arr3 = Radicles.beatsFuncArr.size;
										});
										Radicles.beatsFuncArr = Radicles.beatsFuncArr.add(
											{|a| if((a == arr2[0].interpret), {
												this.callFunc(arr1[1]);
												Radicles.beatsFuncArr[arr3] = nil; }); }; );
									}, {
										if(arr2[1] == "l", {
											Radicles.beatsFuncArr = Radicles.beatsFuncArr.add( {|a|
												if(a == arr2[0].interpret, { this.callFunc(arr1[1]); }); }; );
											arr2.cs.postln; "array".postln;
										});
									});
								});
								/*{
								arr1.do{|item|
								this.callFunc(item);
								nodeTime.yield;
								};
								}.fork(AppClock);*/
							}
							;
						});
					});
				}
				/*{string.contains("[").and(string.contains("]"))} {
				"square".postln;
				inputArr = string.cs.postln;
				(string.copyRange(string.find("["), string.findBackwards("]");)).interpret;
				}*/
				/*{string.contains("{").and(string.contains("}"))} {
				"func".postln;
				string.cs.postln;
				}*/
			});
		}, {
			string.interpret;
		});
	}

	add {arg cmdID=\test, cmdTypes=[\str], function={"test".postln},
		description="test command", replace=false;
		var conflict;
		if([\array, \number].includes(cmdID), {
			this.add((cmdID ++ \ID).asSymbol, ([\str] ++ cmdTypes),
				function, description, replace);
		},{
			if((cmdTypes.isArray).and(cmdID.asCompileString.contains("'"))
				.and(function.isFunction).and(description.isString), {
					if(replace, {
						if(storeArr[storeIndex].select({|item| item.atAll([0,1]) == [cmdID, cmdTypes]}).isEmpty, {
							"Command doesn't exist - try without replacing".radwarn;
						}, {
							storeArr[storeIndex].do({|item, index|
								if(item.atAll([0,1]) == [cmdID, cmdTypes], {
									storeArr[storeIndex][index] = [cmdID, cmdTypes, function, description];
								});
							});
						});
					}, {
						if(storeArr[storeIndex].select({|item| item.atAll([0,1]) == [cmdID, cmdTypes]}).isEmpty, {
							storeArr[storeIndex] = storeArr[storeIndex].add([cmdID, cmdTypes, function, description]);
						}, {
							([cmdID, cmdTypes].asString ++
								" - command already exists - remove old command to add new one").radwarn;
						});
					});
				}, {
					"Wrong syntax - should be symbol, array, function, string".radwarn;
			});
		});
	}

	removeAt {arg index=0;
		storeArr[storeIndex].removeAt(index);
	}

	clearWindow {
		text.string_(""); //clear call window
	}

	cmd {
		lang = \cmd;
	}

	addAll {arg arr;
		arr.do({|item| this.add(item[0], item[1], item[2], item[3]); });
	}

	addArr {arg idArr=[\test1,\test2], cmdTypes=[\str], function={|a| a.postln},
		description="test command", replace=false;
		idArr.do({|item| this.add(item, cmdTypes, function, description, replace) });
	}

	addFromFile {arg filePath;
		var arr1;
		arr1 = filePath.loadPath;
		this.addAll(arr1);
	}

	addSettings {arg file;
		var settingsDir;
		settingsDir = rootDir ++ "Settings/";
		this.addFromFile(settingsDir ++ file.asString ++ ".scd");
	}

	writeSettings {arg fileName, replace=false;
		var file, path, writeFunc, settingsDir, warnWin;
		settingsDir = rootDir ++ "Settings/";
		writeFunc = {
			file = File(path, "w");
			file.write(storeArr.asCompileString);
			file.close;
		};
		path = (settingsDir ++ fileName ++ ".scd");
		if(File.existsCaseSensitive(path), {
			if(replace.not, {
				Window.warnQuestion(("These settings already exist: " ++
					"Are you sure you want to replace them?"), {writeFunc.();});
			});
		}, {
			writeFunc.();
		});
	}

	stringArr {
		var newArr;
		newArr=[];
		storeArr[storeIndex].do{|item|
			newArr = newArr.add([item[0], item[1], item[2].postString, item[3]])
		};
		^newArr;
	}

	listSettings {arg postWhere=\ide, postType=\doln, extraPost;
		this.stringArr.postin(postWhere, postType, extraPost: extraPost);
	}

	startHistory {arg fileName, replace=false;
		var file, date, writeHistoryFunc;
		fileName ?? {fileName = Date.getDate.asString};
		historyPath = (rootDir ++ "History/" ++ fileName ++ ".scd");
		File.mkdir(rootDir ++ "History"); //create the History folder if missing

		writeHistoryFunc = {arg overwrite=false;
			//"w" empties an existing file, "a+" creates it if missing
			file = File(historyPath, if(overwrite, {"w"}, {"a+"}));
			file.close;
			recordHistory = true;
			text.front;
			SystemClock.sched(0.0, {arg time;
				startTime = time;
				nil;
			});
		};
		if(File.existsCaseSensitive(historyPath), {
			if(replace, {
				writeHistoryFunc.(true);
			}, {
				Window.warnQuestion(("This history already exist: " ++
					"Are you sure you want to replace it?"), {writeHistoryFunc.(true);});
			});
		}, {
			writeHistoryFunc.();
		});
	}

	stopHistory {
		recordHistory = false;
	}

	writeHistory {arg id, time, key, keycode;
		var file, now;
		now = time - startTime;
		file = File(historyPath, "a+");
		file.write([now, key].asCompileString);
		file.write(", ");
		file.close;
	}

	readHistory {arg fileName;
		var file, path, array, newArray;
		path = (rootDir ++ "History/" ++ fileName ++ ".scd");
		file = File(path, "r");
		array = ("[ " ++ file.readAllString ++ " ]").interpret;
		file.close;
		newArray = [array.flop[0].differentiate, array.flop[1]].flop;
		^newArray;
	}

	viewHistory {arg fileName;
		var array;
		text.front;
		array = this.readHistory(fileName);
		text.string = "";
		{
			array.do{|item|
				item[0].yield;
				if(item[1].ascii == 127, {
					text.backspace;
				}, {
					text.addString(item[1]);
				});
			};
		}.fork(AppClock);
	}

	playHistory {arg fileName;
		var array;
		text.front;
		array = this.readHistory(fileName);
		text.string = "";
		{
			array.do{|item|
				item[0].yield;
				if(item[1].ascii == 127, {
					text.backspace;
				}, {
					text.addString(item[1]);
					keyFunc.(item[1].ascii, \file);
				});
			};
		}.fork(AppClock);
	}

	arrHistoryFiles {
		var arr;
		arr = (rootDir ++ "History/").fileNameWithoutExtension;
		^arr;
	}

	listHistoryFiles {
		this.arrHistoryFiles.do{|item| item.postln};
	}

	associationFunc {arg cmdString;
		var cmd2, cmd3A, cmd3B, varArr, secondInd, argSel, cmd4B, cmd5B, varSel;
		var ncount=1, scount=1, acount=1, fcount=1;
		cmd2 = cmdString.replace("(", "").replace(")","").replace("->", "|").split($|);
		cmd3A = cmd2[1].split($ );
		cmd3B = cmd2[0].split($ );
		cmd3A = cmd3A.reject({|item| item == "" });
		cmd3B = cmd3B.reject({|item| item == "" });
		"cmd3A".post; cmd3A.postln;
		cmd3A.do({|item|
			case
			{(item.find("$n").notNil).or(item.isNumber)}
			{varArr = 	varArr.add([\num, "num" ++ ncount]);
				ncount = ncount + 1}
			{(item.find("$s").notNil).or(item.isString).or((item.isSymbol))}
			{varArr = 	varArr.add([\str, "str" ++ scount]);
				scount = scount + 1}
			{(item.find("$a").notNil).or(item.isArray)}
			{varArr = 	varArr.add([\arr, "arr" ++ acount]);
				acount = acount + 1}
			{(item.find("$f").notNil).or(item.isFunction)}
			{varArr = 	varArr.add([\func, "func" ++ fcount]);
				fcount = fcount + 1};
		});
		/*		"varArr".postln;
		varArr.flop[1].postln;*/
		secondInd = [];
		cmd3B.do{|item|
			if(item.asString.find("$").notNil, {
				secondInd = secondInd.add(cmd3A.indexOfEqual(item.asString););
			});
		};
		varSel = cmd3A.atAll(secondInd);
		argSel = varArr.flop[1].atAll(secondInd);
		cmd4B = cmd3B;
		varSel.do{|item, index|
			var concStr;
			concStr =  (argSel[index] ++ " ++ " ++ "\"" ++ " "++ "\"" );
			cmd4B[cmd4B.indexOfEqual(item)] = concStr;
		};
		cmd5B	= cmd4B.collect({|item| if(item.find("++").isNil, {
			("\"" ++ item ++ " \"");
		}, {
			item;
		});
		});
		cmd5B	= cmd5B.collect({|item, index|
			if(cmd5B.size-1 == index, {
				item.replace(" ++ " ++ "\"" ++ " " ++ "\"" , "").replace(" ", "");
			}, {
				(item ++ " ++ ");
			});
		});
		^[cmd3A, varArr, cmd5B];
	}

	association {arg cmd, callIndex;
		var assoArr, firstFunc;
		callIndex ?? {callIndex = 0};
		/*if((cmd.contains("[")).and(cmd.contains("]")), {"has array".postln});*/
		assoArr = this.associationFunc(cmd);
		firstFunc =	varString ++ ".add(" ++ assoArr[0][0].asSymbol.cs ++ ", " ++ assoArr[1].flop[0].cs
		//build the lists directly: printed arrays differ between SC versions ("[ a ]" vs "[a]")
		++ ", {arg " ++ assoArr[1].flop[1].join(", ") ++ ";" ++ ($\n
			++ varString ++ ".callFunc(" ++ ("(" ++ assoArr[2].join(" ") ++ ")").replace(",", "")
			++ ", callIndex: " ++ callIndex ++ ");" ++ $\n) ++ "}, \"" ++ assoArr[0][0].asSymbol ++ " : "
		++ assoArr[1].flop[0] ++ "\", replace: " ++ replace.cs ++ ");";
		firstFunc.radcode;
	}

	loadStartUp {
		~callWindowGlobVar = this;
		varString = "~callWindowGlobVar";
		(0..9).do{|dim|
			storeIndex = dim;
			this.add(\sc, [\str], {arg str; lang = \sc;}, "switch to sclang");
			this.add(\list, [\str], {arg str; this.listSettings.radpost}, "post list settings");
			this.add(\ls, [\str], {|str1|
				var arr;
				arr = 	cW.stringArr;
				[arr.flop[0], arr.flop[1], arr.flop[3]].flop.sort({ arg a, b; a[0] <= b[0] };).dopostln;
			}, "lists all commands without func");
			this.add(\replace, [\str, \str], {arg str1, str2; replace = str2.asString.interpret}, "replace cmds");
			(0..9).do{|index|
				this.add(index.asSymbol, [\num], {|num|
					storeIndex = num.asInt;
				}, ("dimension: " ++ index));
			};
		};
		storeIndex = 0;
	}

	colorArr {
		^[ 'alice blue', 'AliceBlue', 'antique white', 'AntiqueWhite', 'aquamarine', 'azure', 'beige', 'bisque', 'black', 'blanched almond', 'BlanchedAlmond', 'blue', 'blue violet', 'BlueViolet', 'brown', 'burlywood', 'cadet blue', 'CadetBlue', 'chartreuse', 'chocolate', 'coral', 'cornflower blue', 'CornflowerBlue', 'cornsilk', 'cyan', 'dark goldenrod', 'dark green', 'dark khaki', 'dark olive green', 'dark orange', 'dark orchid', 'dark salmon', 'dark sea green', 'dark slate blue', 'dark slate gray', 'dark slate grey', 'dark turquoise', 'dark violet', 'DarkGoldenrod', 'DarkGreen', 'DarkKhaki', 'DarkOliveGreen', 'DarkOrange', 'DarkOrchid', 'DarkSalmon', 'DarkSeaGreen', 'DarkSlateBlue', 'DarkSlateGray', 'DarkSlateGrey', 'DarkTurquoise', 'DarkViolet', 'deep pink', 'deep sky blue', 'DeepPink', 'DeepSkyBlue', 'dim gray', 'dim grey', 'DimGray', 'DimGrey', 'dodger blue', 'DodgerBlue', 'firebrick', 'floral white', 'FloralWhite', 'forest green', 'ForestGreen', 'gainsboro', 'ghost white', 'GhostWhite', 'gold', 'goldenrod', 'gray' ];
	}

	colorList {
		Post << this.colorArr;
	}

	randColorList {
		^this.colorArr.choose.radpostwarn;
	}

}