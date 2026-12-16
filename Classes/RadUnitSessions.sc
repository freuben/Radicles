// Radicles: the session folder (step 6, piece 4; docs/design/step6-sessions.md,
// "The design", 2). `save name` writes, beside the old entry that `load`
// still reads (until piece 5):
//   <RadiclesFiles>/Settings/Sessions/<name>/session.scd
// the whole document, read from the running system, in the readable form
// of presets:
//   // Radicles session · format 1 · saved 2026-12-10 21:14:03 · Radicles v0.7.0 · 48000 Hz
//   (format: 1, type: \session, session: (made: ..., libraries: ..., tempo: ...,
//     times: ..., order: ..., strips: ..., blocks: ..., buffers: ..., ...))
// It is read back with RadLiteral (data only: the file is never run). It is
// written to session.scd.tmp, read back from the disk and compared, and
// only then moved over session.scd, so a failed or interrupted save never
// leaves half a file: the old one stays whole. A folder, so that later parts
// (scenes, times: step 7) are files beside session.scd.

+ RadUnit {

	*sessionRoot { ^Radicles.filesPath +/+ "Settings" +/+ "Sessions" }

	*sessionDir {|name| ^this.sessionRoot +/+ name.asString }

	*sessionPath {|name| ^this.sessionDir(name) +/+ "session.scd" }

	// the session folders that hold a session.scd, by name, in order
	// (autosave, step 6 piece 8, is not a named session)
	*sessionNames {
		var root = this.sessionRoot;
		if(File.exists(root).not, { ^[] });
		^PathName(root).folders.collect(_.folderName)
		.reject{|name| name.beginsWith(".") or: { name == "autosave" } }
		.select{|name| File.exists(this.sessionPath(name)) }
		.sort.collect(_.asSymbol)
	}

	// the order of the session's parts in the file, as a person reads them
	*sessionKeys {
		^[\made, \libraries, \tempo, \times, \order, \strips, \blocks,
			\buffers, \controllers, \record, \callWindow]
	}

	// the session as it is written: the document, values read from the
	// running system now (RadDoc.current is not changed)
	*sessionData {|az|
		var data = this.refresh(RadDoc.current.copy, az).data.copy;
		data.removeAt(\format);
		^(format: RadDoc.formatVersion, type: \session, session: data)
	}

	// the file's text: the header line, then the data
	*sessionText {|data|
		var literal, session = data[\session] ? (), made = session[\made] ? (), head;
		literal = RadLiteral.write(data, (session: this.sessionKeys));
		head = "// Radicles session · format " ++ (data[\format] ? RadDoc.formatVersion) ++
		" · saved " ++ Date.getDate.format("%Y-%m-%d %H:%M:%S");
		made[\radicles] !? {|version| head = head ++ " · Radicles " ++ version };
		made[\sampleRate] !? {|rate| head = head ++ " · " ++ rate.round.asInteger ++ " Hz" };
		^head ++ "\n" ++ literal ++ "\n"
	}

	// write a session (sessionData) to its folder, safely. Returns the path,
	// or nil when it was not written (said; the file that was there, if any,
	// is not changed)
	*writeSession {|name, data|
		var path, text, error;
		if(this.validPresetName(name).not, {
			("Session " ++ name ++ ": a session folder's name uses letters, digits, - and _ only; not written").radwarn;
			^nil
		});
		path = this.sessionPath(name);
		try { text = this.sessionText(data) } {|err| error = err.errorString };
		if(error.notNil, {
			("Session " ++ name ++ " not written: " ++ error.replace("ERROR: ", "")).radwarn;
			^nil
		});
		if(this.prSafeWrite(path, text, {|back|
			var read = RadDoc.readData(back, name.asString);
			read.notNil and: { RadDoc.diff(read, data, 1e-9).isEmpty }
		}).not, {
			("Session " ++ name ++ " not written: it could not be written and read back whole"
				++ if(File.exists(path), { "; the one saved before is kept" }, { "" })).radwarn;
			^nil
		});
		^path
	}

	// write text to path through path.tmp: written, read back from the disk
	// and checked (check: a function of the text read, true when it is
	// right), and only then moved over path. True when path now holds the
	// text; false otherwise, and path is as it was. The .tmp file is removed
	// on every path (a folder in its place is left alone)
	*prSafeWrite {|path, text, check|
		var tmp = path ++ ".tmp", file, ok = false;
		File.mkdir(path.dirname);
		{
			if(File.exists(tmp).not or: { File.type(tmp) != \directory }, {
				file = File(tmp, "w");
				if(file.isOpen, {
					file.write(text);
					file.close;
					if(check.isNil or: { check.value(File.readAllString(tmp)) == true }, {
						ok = ("mv -f " ++ tmp.shellQuote ++ " " ++ path.shellQuote).systemCmd == 0;
					});
				});
			});
		}.protect({
			if(File.exists(tmp) and: { File.type(tmp) != \directory }, { File.delete(tmp) });
		});
		^ok
	}

	// the session in a session folder (the Event under session:), or nil
	// with the reason said. Read as data only: the file is never run
	*readSession {|name|
		var path, data;
		if(this.validPresetName(name).not, { ("No session " ++ name).radwarn; ^nil });
		path = this.sessionPath(name);
		if(File.exists(path).not, { ("No session " ++ name).radwarn; ^nil });
		data = RadDoc.readData(File.readAllString(path), "Session " ++ name);
		if(data.isNil, { ^nil });
		if(data[\type] != \session or: { data[\session].isKindOf(Dictionary).not }, {
			("Session " ++ name ++ " is not a session file").radwarn; ^nil });
		^data[\session]
	}
}
