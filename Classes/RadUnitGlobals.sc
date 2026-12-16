// Radicles: the global parts of a session in the document (step 6, piece 2;
// docs/design/step6-sessions.md, "The design", 1). Beside the strips and
// the blocks, the document holds:
//   made: (radicles: "v0.7.0", sampleRate: 48000, outputs: 2)
//   order: [\track1, \track3, \bus1, \master]
//   libraries: ["Main", "MarkLib"]
//   tempo: (bpm: 80, clock: true)
//   times: (ctlLag: 0.05, mixLag: 0.05, fxLag: 0.5, blkLag: 0.5)
//   buffers: [(play: \drums1, folder: 0), (rec: 1), ...]
//   controllers: [(drives: \track2, control: \volume, type: \midicc, ...),
//     (command: (code: "{|val| ...}"), type: \osc, ...)]
//   record: (inputs: ["Inputs 1-2"])
//   callWindow: (text: "...", mixer: false)
// and the master strip its hardware outputs and limiter (RadUnitStrips.sc).
// Like strip values they are read from the running system when the document
// is read (RadUnit.refresh, RadUnit.fromSystem): no hook keeps them, and
// reading never changes the system. Never a buffer number or a path.
// made is for the check after a load, not applied. Patterns and stopped
// blocks are left to the blocks part (piece 5).

+ RadUnit {

	// the keys of the global parts, in the order a person reads them
	*globalKeys { ^[\made, \order, \libraries, \tempo, \times, \buffers, \controllers, \record, \callWindow] }

	// the global parts read from the running system: an Event by key (a part
	// that has nothing to say, such as order without a mixer, is left out)
	*readGlobals {|az|
		var parts = ();
		az = az ? Radicles.aZ;
		parts[\made] = this.readMade;
		//(the mixer's order: tracks, buses, then the master)
		az !? { az.mixTrackNames } !? {|names| parts[\order] = names.copy };
		parts[\libraries] = this.readLibraries;
		parts[\tempo] = this.readTempo;
		parts[\times] = (ctlLag: Radicles.ctlLag, mixLag: Radicles.mixLag,
			fxLag: Radicles.fxLag, blkLag: Radicles.blkLag);
		parts[\buffers] = this.readBuffers;
		parts[\controllers] = this.readControllers;
		parts[\record] = this.readRecord(az);
		parts[\callWindow] = this.readCallWindow(az);
		^parts
	}

	// put the global parts into a document's data, as values (no notification,
	// as for strip values); parts that have nothing to say now are removed
	*prRefreshGlobals {|doc, az|
		var parts = this.readGlobals(az);
		this.globalKeys.do{|key|
			if(parts[key].notNil, { doc.data[key] = parts[key] }, { doc.data.removeAt(key) });
		};
		^doc
	}

	// Radicles' version (as the startup line says it, without the folder),
	// the sample rate and the number of hardware outputs
	*readMade {
		var made = (radicles: this.versionName), server = Server.default;
		//(a whole number of Hz as an Integer: 48000, as the file's first line says it)
		server.sampleRate !? {|rate| made[\sampleRate] = if(rate == rate.round, { rate.round.asInteger }, { rate }) };
		made[\outputs] = server.options.numOutputBusChannels;
		^made
	}

	// the version as the startup line says it ("v0.7.0 (stable)", "dev (v0.7.0
	// + 3 changes, 1a2b3c4)"), without the folder (the repository is public)
	*versionName {
		var line = Radicles.versionLine(Radicles.versionInfo, ""), cut = line.find(" · ");
		if(cut.notNil, { line = line.keep(cut) });
		^line.replace("Radicles ", "")
	}

	// the libraries selected (imp), Main first, the others by name
	// (without Radicles.new, which sets the colours again, and without reading
	// the libraries folder at every read: the folder's libraries are listed
	// once for each libPath and kept)
	*readLibraries {
		var excluded = Radicles.excludeLibs ? [], path = Radicles.libPath, others;
		if(libraryList.isNil or: { libraryList[0] != path }, {
			others = (path !? { PathName(path).folders } ? [])
			.collect(_.folderName).reject{|name| name.beginsWith(".") or: { name == "Main" } }.sort;
			libraryList = [path, others];
		});
		^(["Main"] ++ libraryList[1]).reject{|lib| excluded.includesEqual(lib) }
	}

	// bpm and whether the clock was made (clock). Read from the clock when
	// there is one; the bpm typed when it is the clock's tempo
	*readTempo {
		var space = Ndef.all.at(Server.default.name), clock, bpm = Radicles.bpm;
		clock = space !? { space.clock };
		if(clock.isKindOf(TempoClock).not, {
			^if(bpm.notNil, { (bpm: bpm, clock: false) }, { (clock: false) }) });
		//(bpm sets the tempo as posted code, bpm / 60 to 13 digits)
		if(bpm.isNil or: { absdif(bpm / 60, clock.tempo) > 1e-9 }, { bpm = clock.tempo * 60 });
		^(bpm: bpm, clock: true)
	}

	// the buffers Radicles holds (BStore), by what they are: a sound file by
	// name and Play folder, an @ buffer by its number and its size (seconds,
	// channels, format: what `@` was given, so a session can make it again;
	// step 6, piece 5) and the kept file its sound came from (file: its name
	// in SoundFiles/Play/recordings; piece 7a); others by type, format and
	// settings
	*readBuffers {
		^(BStore.bstoreIDs ? []).collect{|id|
			//(a sound file's folder: the one it was read from, not the one in use)
			var form = if(id.isArray and: { [\play, \cue, \alloc].includes(id[0]) }, {
				Block.bufferForm(id, BStore.readFolders !? {|folders| folders[id] }) });
			if(form.isKindOf(Dictionary) and: { form[\rec].notNil }, {
				(Block.recBufInfo ? [])[form[\rec] - 1] !? {|info|
					[\seconds, \channels, \format, \frameSize, \hopSize].do{|key, index|
						info[index] !? {|value| form[key] = this.plain(value) } } };
				//its sound, when it came from a kept file (a session's: piece 7a)
				RadRecordings.keptName(id) !? {|name| form[\file] = name };
			});
			if(form.isKindOf(Dictionary), { form }, {
				(type: id[0], format: this.plain(id[1]), settings: this.plain(id[2])) })
		}
	}

	// the controller mappings (HIDMap), by what they drive (the Ndef's name
	// and its control); a line that triggers commands by its function's code
	*readControllers {
		var maps, cmds, names = [\drives, \control, \type, \spec, \extra, \func, \mul, \add,
			\min, \val, \warp, \lag, \action, \default];
		maps = (HIDMap.hidInfoArr ? []).collect{|item|
			var entry = ();
			names.do{|name, i|
				var value = item[i];
				if(value.notNil, {
					entry[name] = if(value.isKindOf(NodeProxy), { value.key }, { this.plain(value) }) });
			};
			entry
		};
		cmds = (HIDMap.hidCmds ? []).collect{|item|
			var entry = (command: this.plain(item[0]));
			item[1] !? {|type| entry[\type] = this.plain(type) };
			item[2] !? {|spec| entry[\spec] = this.plain(spec) };
			item[3] !? {|extra| entry[\extra] = this.plain(extra) };
			entry
		};
		^maps ++ cmds
	}

	// the record settings: the record inputs (dirinrec)
	*readRecord {|az|
		var record = ();
		az = az ? Radicles.aZ;
		az !? { az.recInputArr } !? {|inputs| record[\inputs] = this.plain(inputs) };
		^record
	}

	// the call window's text, and whether the mixer window is open. Asking
	// the windows is only allowed in the GUI's thread (AppClock, or code run
	// from the IDE); anywhere else the answer is the last one read there, or
	// nothing yet (callWindow: ())
	*readCallWindow {|az|
		var part = (), text, win;
		if(this.canAskWindows.not, { ^(lastCallWindow ? ()).copy });
		az = az ? Radicles.aZ;
		text = Radicles.cW !? { Radicles.cW.text };
		//(as save reads it: in the cloud's build without Qt the text view is
		//not a TextView, and answers string all the same)
		text !? { text.string } !? {|string| part[\text] = string.asString };
		win = az !? { az.mixerWin };
		part[\mixer] = win.notNil and: { win.respondsTo(\isClosed).not or: { win.isClosed.not } }
			and: { win.visible == true };
		lastCallWindow = part.copy;
		^part
	}

	// true in the GUI's thread: code run from the IDE (not in a routine), or
	// a routine on AppClock
	*canAskWindows {
		^thisThread.isKindOf(Routine).not or: { thisThread.clock === AppClock }
	}

	// the master's hardware outputs (mapouts), numbered from 1: [1, 2] is
	// one to one; a master channel sent to several outputs has a list of them
	*readMasterOutputs {|az|
		var matrix, outs;
		az = az ? Radicles.aZ;
		if(az.isNil, { ^nil });
		matrix = az.mastOutArr;
		if(matrix.isNil, {
			^az.oiIns !? {|n| if(n.isNumber, { (1..n.asInteger) }) } });
		outs = matrix.collect{|row|
			var list = [];
			row.do{|v, i| if(v.isNumber and: { v != 0 }, { list = list.add(i + 1) }) };
			list
		};
		^if(outs.every{|list| list.size == 1 }, { outs.collect(_[0]) }, { outs })
	}

	// the master's limiter (slot 1 of spaceMaster): 1 or 0
	*readLimiter {
		var space = Ndef.all.at(Server.default.name), proxy;
		proxy = space !? { space.envir[\spaceMaster] };
		^if(proxy.notNil and: { proxy.objects[1].notNil }, { 1 }, { 0 })
	}
}
