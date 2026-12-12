// Planes (prototype, branch explore/planes, 11 Dec 2026; brief in
// explore/planes/BRIEF.md). A plane says *what*: a set of values that change
// over time and hold what is true now, with no events of its own. Each plane
// is one control-rate Ndef (dpl1, apl1, gpl1) with one channel per value; a
// plane from a file or a generator sets its values from the language (its
// Ndef's controls, set by a Tdef on the Radicles clock), a plane from
// analysis writes them on the server.
//
// A block follows a plane through a mapping: one small control-rate Ndef per
// block argument (dpl1_block1_freq) that reads the plane's channels, converts
// them, and is mapped to the argument.
//
// Everything a command does is posted and run through .radcode; what a
// plane does while it runs (the Tdef setting its values) is not posted, like
// the events of a pattern.

Plane : Radicles {
	classvar <all, <maps, window, windowTask;

	// the plane's names and kinds
	*kinds {
		^(
			dpl: (values: [\pitch, \vel, \dur], specs: [[0, 127], [0, 127], [0, 4]], name: "DPlane"),
			apl: (values: [\freq, \amp, \found], specs: [[50, 2000, \exp], [0, 1], [0, 1]], name: "APlane"),
			gpl: (values: [\val], specs: [[0, 1]], name: "GPlane")
		)
	}

	*initClass {
		all = IdentityDictionary.new;
		maps = List.new;
	}

	// the prototype's own folder: mappings, plane data and MIDI files
	*folder {
		^Plane.filenameSymbol.asString.dirname.dirname +/+ "explore/planes";
	}

	// a name (looked up in the folder, with the extension added) or a full path
	*filePath {arg name, ext = "scd";
		var path = name.asString;
		if(path.contains("/").not, { path = this.folder +/+ path ++ "." ++ ext });
		^path.standardizePath;
	}

	// the Radicles clock: the metronome's clock when there is one, otherwise
	// the default TempoClock
	*clock {
		var metro = Ndef.dictFor(Server.default).envir.at('metronome');
		^(metro !? { metro.clock }) ? TempoClock.default;
	}

	*keyOf {arg kind, num; ^(kind.asString ++ num).asSymbol }

	*at {arg key; ^all[key.asSymbol] }

	*register {arg kind, num, type, source;
		var key = this.keyOf(kind, num), info = this.kinds[kind];
		all[key] = (key: key, kind: kind, num: num, type: type, source: source,
			values: info[\values], specs: info[\specs], playing: true);
		^all[key];
	}

	// a plane's value names, or nil with a warning when the plane is not there
	*valuesOf {arg key;
		var plane = this.at(key);
		if(plane.isNil, { ("no plane called " ++ key).radwarn; ^nil });
		^plane[\values];
	}

	// ---- files ----

	// a file in the (desc:, ...) shape, or nil with a warning
	*readFile {arg name, what = "file";
		var path = this.filePath(name), result;
		if(File.exists(path).not, { (what ++ " not found: " ++ path).radwarn; ^nil });
		result = path.load;
		if(result.isKindOf(Event).not, { (what ++ " is not a (desc: ...) event: " ++ path).radwarn; ^nil });
		^result;
	}

	// ---- mappings ----

	// a block number from block1 or 1
	*blockNum {arg block;
		^if(block.isNumber, { block.asInteger }, {
			block.asString.select(_.isDecDigit).asInteger });
	}

	// the code of one mapping Ndef: the plane's channels in p, the value
	// converted, and glided when the mapping has a glide
	*mapNdefCode {arg mapKey, planeKey, index, convert, glide;
		var size = this.at(planeKey)[\values].size, value;
		value = if(convert.isNil, { "p[" ++ index ++ "]" }, { convert.cs ++ ".(p[" ++ index ++ "])" });
		if(glide.notNil, { value = value ++ ".lag(" ++ glide ++ ")" });
		//(one channel is one OutputProxy, not a list: asArray)
		^"Ndef(" ++ mapKey.cs ++ ", { var p = Ndef(" ++ planeKey.cs ++ ").kr(" ++ size ++ ")"
		++ if(size == 1, { ".asArray" }, { "" }) ++ "; "
		++ value ++ " });";
	}

	// block follows plane: pairs is a list of [value, argument, conversion or
	// nil]; a pair whose argument is \glide gives the glide of the others
	// (the value in seconds); lag is a fixed glide otherwise
	*map {arg planeKey, block, pairs, lag;
		var values, num, ndef, ndefKey, params, glide, sets = [], plane;
		planeKey = planeKey.asSymbol;
		values = this.valuesOf(planeKey) ?? { ^nil };
		num = this.blockNum(block);
		ndef = Block.ndefOf(num);
		if(ndef.isNil, { ("block" ++ num ++ " not found").radwarn; ^nil });
		ndefKey = ndef.key;
		params = Assemblage.paramKeys(ndef);
		//(names the plane does not have are left out, with a warning)
		pairs = pairs.select{|pair|
			if(values.includes(pair[0]).not, {
				(planeKey ++ " has no value called " ++ pair[0] ++ " (it has " ++ values.join(", ") ++ ")").radwarn; false }, { true }) };
		pairs.detect{|pair| pair[1] == \glide } !? {|pair|
			var index = values.indexOf(pair[0]);
			glide = if(pair[2].isNil, { "p[" ++ index ++ "]" }, { pair[2].cs ++ ".(p[" ++ index ++ "])" });
		};
		glide = glide ?? { lag !? { lag.asString } };
		pairs.reject{|pair| pair[1] == \glide }.do{|pair|
			var param = pair[1], mapKey = (planeKey ++ "_" ++ ndefKey ++ "_" ++ param).asSymbol;
			if(params.includes(param).not, {
				(ndefKey ++ " has no argument called " ++ param ++ " (it has " ++ params.join(", ") ++ ")").radwarn;
			}, {
				//(an argument that followed another plane stops following it)
				this.prForget(ndefKey, param, true);
				this.mapNdefCode(mapKey, planeKey, values.indexOf(pair[0]), pair[2], glide).radcode;
				//(a block's parameter that travels would add its own glide)
				Assemblage.rampKey(ndef, param) !? {|rampKey|
					if((ndef.nodeMap.at(rampKey) ? 0) != 0, { sets = sets ++ [rampKey, 0] }) };
				sets = sets ++ [param, mapKey];
				maps.add((plane: planeKey, block: ndefKey, param: param, ndef: mapKey));
			});
		};
		if(sets.notEmpty, {
			("Ndef(" ++ ndefKey.cs ++ ").set(" ++ sets.clump(2).collect{|pair|
				pair[0].cs ++ ", " ++ if(pair[1].isNumber, { pair[1].cs }, { "Ndef(" ++ pair[1].cs ++ ")" })
			}.join(", ") ++ ");").radcode;
			RadUnit.sync(ndefKey);
		});
	}

	// a mapping file (map: [value: [argument, conversion], ...], mode:, glide:)
	*mapFile {arg planeKey, block, name;
		var file = this.readFile(name, "mapping file"), pairs;
		if(file.isNil, { ^nil });
		if(file[\mode].notNil and: { file[\mode] != \follow }, {
			("mode " ++ file[\mode] ++ ": the prototype only follows (there are no points to sample at)").radwarn });
		pairs = (file[\map] ? []).clump(2).collect{|pair| [pair[0], pair[1][0], pair[1][1]] };
		^this.map(planeKey, block, pairs, file[\glide]);
	}

	// the current values of mapping Ndefs (their buses), given to action:
	// at once when the server shares its memory with the language (a local
	// server), otherwise when the server answers
	*prBusValues {arg mapKeys, action;
		var buses = mapKeys.collect{|key| Ndef(key).bus };
		if(buses.every{|bus| bus.notNil and: { bus.server.hasShmInterface } }, {
			action.value(buses.collect{|bus| bus.getSynchronous });
		}, {
			fork {
				var values = Array.newClear(buses.size), cond = Condition.new;
				buses.do{|bus, index|
					if(bus.isNil, { values[index] = 0 }, {
						bus.get({|val| values[index] = val; cond.test = values.every(_.notNil); cond.signal }) });
				};
				cond.test = values.every(_.notNil);
				Radicles.await(cond, "reading the values the block followed");
				action.value(values.collect{|val| val ? 0 });
			};
		});
	}

	// forget the mapping of a block's argument; clear its Ndef when asked
	*prForget {arg ndefKey, param, clear = false;
		maps.copy.do{|entry|
			if(entry[\block] == ndefKey and: { entry[\param] == param }, {
				if(clear, { ("Ndef(" ++ entry[\ndef].cs ++ ").clear;").radcode });
				maps.remove(entry);
			});
		};
	}

	// the block stops following the plane and keeps its last values
	*unmap {arg planeKey, block;
		var num, ndefKey, found;
		planeKey = planeKey.asSymbol;
		num = this.blockNum(block);
		ndefKey = ("block" ++ num).asSymbol;
		found = maps.select{|entry| entry[\plane] == planeKey and: { entry[\block] == ndefKey } };
		if(found.isEmpty, { (ndefKey ++ " does not follow " ++ planeKey).radwarn; ^nil });
		this.prBusValues(found.collect{|entry| entry[\ndef] }, {|values|
			("Ndef(" ++ ndefKey.cs ++ ").set(" ++ found.collect{|entry, index|
				entry[\param].cs ++ ", " ++ values[index].round(0.0001).cs }.join(", ") ++ ");").radcode;
			found.do{|entry|
				("Ndef(" ++ entry[\ndef].cs ++ ").clear;").radcode;
				maps.remove(entry);
			};
			RadUnit.sync(ndefKey);
		});
	}

	// ---- stopping ----

	*stop {arg kind, num;
		var key = this.keyOf(kind, num), plane = this.at(key);
		if(plane.isNil, { ("no plane called " ++ key).radwarn; ^nil });
		if(kind == \apl, {
			("Ndef(" ++ key.cs ++ ").pause;").radcode;
		}, {
			("Tdef(" ++ key.cs ++ ").stop;").radcode;
		});
		plane[\playing] = false;
	}

	// ---- the planes window ----

	// (windows are made on AppClock)
	*window { { this.prWindow }.defer }

	*prWindow {
		var content, build, keys = [], sliders = (), numbers = ();
		if(window.notNil and: { window.isClosed.not }, { window.front; ^window });
		window = Window("Planes", Rect(100, 100, 560, 60));
		window.layout = VLayout();
		build = {
			keys = all.keys.asArray.sort;
			sliders = (); numbers = ();
			content !? { content.remove };
			content = View();
			content.layout = VLayout(*(keys.collect{|key|
				var plane = all[key], row;
				row = [StaticText().string_(key.asString ++ " " ++ plane[\type].asString ++ " " ++ plane[\source].asString).fixedWidth_(150)];
				plane[\values].do{|value, index|
					var slider = Slider().orientation_(\horizontal).acceptsMouse_(false).fixedWidth_(90);
					var number = StaticText().fixedWidth_(60);
					sliders[(key ++ index).asSymbol] = slider;
					numbers[(key ++ index).asSymbol] = number;
					row = row ++ [StaticText().string_(value.asString).fixedWidth_(40), slider, number];
				};
				HLayout(*(row ++ [nil]))
			} ++ [if(keys.isEmpty, { StaticText().string_("no planes") }), nil].reject(_.isNil)));
			window.layout.add(content);
		};
		build.value;
		window.front;
		windowTask = Routine {
			loop {
				if(all.keys.asArray.sort != keys, { build.value });
				keys.do{|key|
					var plane = all[key], bus = Ndef(key).bus;
					if(bus.notNil, {
						bus.getn(plane[\values].size, {|vals|
							{
								if(window.notNil and: { window.isClosed.not }, {
									vals.asArray.do{|val, index|
										var spec = plane[\specs][index].asSpec;
										sliders[(key ++ index).asSymbol] !? {|s| s.value = spec.unmap(val) };
										numbers[(key ++ index).asSymbol] !? {|n| n.string = val.round(0.01).asString };
									};
								});
							}.defer;
						});
					});
				};
				(1/15).wait;
			}
		}.play(AppClock);
		window.onClose = { windowTask.stop; windowTask = nil; window = nil };
		^window;
	}
}
