// Radicles: live recordings written to disk (step 6, piece 7a;
// docs/design/step6-sessions.md, "The design", 6a, and question 6).
// When a recording into an `@` buffer ends (sr, lr, or, ol and the timed
// ones), the server writes the buffer to
//   <RadiclesFiles>/SoundFiles/Record/live/live_<process>_<date_time>_<n>.wav
// in its own disk thread (Buffer.write, posted as code; the language never
// waits for it). Nothing is written while it records:
// - a recording of the buffer's length (sr, or, tsr, tor) ends when the
//   buffer is full: written then (its length, and half a second for the
//   server's own delay);
// - a loop recording (lr, ol, tlr, tol) ends when it is stopped (lt):
//   written then;
// - a new recording into the same buffer before the end: the old one is
//   not written; the new one is, when it ends.
// The newest file of a buffer is its sound: a server that starts again
// makes the `@` buffers again and reads each one's file back (BufferSystem),
// and `save` keeps it in the session (RadUnitSessions.sc). The files do not
// pile up: the one before is deleted when a new one is written; a buffer's
// file is deleted when the buffer is freed (fr); a clean end (kill,
// recompiling, quitting) deletes this SuperCollider's files; a start
// deletes those left by a SuperCollider that is no longer running (after a
// crash: no autosave names them yet, piece 8). Files kept with
// `blksave ... keep` or by `save` (SoundFiles/Play/recordings) are never
// deleted. Files are named by the process (its pid), so two
// SuperColliders on one Mac (a test run beside another) never delete each
// other's. They are in a folder of their own (Record/live), and only a file
// named as this piece names them is ever deleted: the performer's own files
// in Record (wr, @wr, or a file called live_2026_gig.wav) are never touched.
// Every delete and copy is posted as code (commands generate code).

RadRecordings {
	// files: the newest file of each buffer, by the buffer's tag (alloc3)
	// takes: the take that is recording into a buffer (a number), by tag
	classvar files, takes, recording, <count = 0, takeCount = 0;

	*initClass {
		Class.initClassTree(ShutDown);
		ShutDown.add({ this.cleanEnd });
	}

	*folder { ^(Radicles.soundFilePath ?? { Radicles.new; Radicles.soundFilePath }) +/+ "Record" +/+ "live" }

	*prefix { ^"live_" ++ thisProcess.pid ++ "_" }

	// a name this piece writes: live_<pid>_<dd_mm_yyyy_hh_mm_ss>_<n>.wav
	*isLiveName {|name|
		^"^live_[0-9]+_[0-9]{2}_[0-9]{2}_[0-9]{4}_[0-9]{2}_[0-9]{2}_[0-9]{2}_[0-9]+\\.wav$".matchRegexp(name.asString)
	}

	// a file this piece writes, in its own folder (Record/live)
	*isLive {|path|
		^path.notNil and: { path.asString.dirname == this.folder.withoutTrailingSlash }
		and: { this.isLiveName(path.asString.basename) }
	}

	// a file deleted, as posted code
	*prDelete {|path|
		("File.delete(" ++ path.asString.cs ++ ");").radcode;
	}

	*prTag {|id| ^if(id.isArray and: { id.size > 1 }, { id[1] }) }

	// the newest file of the buffer with this id (an `@` buffer's
	// [\alloc, \alloc3, [frames, channels]]), or nil
	*pathOf {|id| ^this.prTag(id) !? {|tag| files !? { files[tag] } } }

	*setPath {|id, path|
		var tag = this.prTag(id), old;
		if(tag.isNil, { ^this });
		files = files ?? { IdentityDictionary.new };
		old = files[tag];
		files[tag] = path;
		if(old.notNil and: { old != path } and: { this.isLive(old) }, { this.prDelete(old) });
	}

	// a buffer is recording into
	*isRecording {|id| ^this.prTag(id) !? {|tag| recording !? { recording.includes(tag) } } ? false }

	// a recording starts into the buffer with this id (Block.rec). seconds:
	// the buffer's length; loop: true for a loop recording, which ends only
	// when it is stopped
	*started {|id, seconds, loop = false|
		var tag = this.prTag(id), take;
		if(tag.isNil, { ^this });
		takes = takes ?? { IdentityDictionary.new };
		recording = recording ?? { IdentitySet.new };
		takeCount = takeCount + 1;
		take = takeCount;
		takes[tag] = take;
		recording.add(tag);
		if(loop.not and: { seconds.isNumber }, {
			SystemClock.sched(seconds + 0.5, {
				if((takes !? { takes[tag] }) == take and: { recording.notNil } and: { recording.includes(tag) }, { this.ended(id) });
				nil
			});
		});
	}

	// the recording into this buffer ends (it is full, or it was stopped):
	// the server writes it. Nothing when it is not recording
	*ended {|id|
		var tag = this.prTag(id);
		if(tag.isNil or: { recording.isNil } or: { recording.includes(tag).not }, { ^this });
		recording.remove(tag);
		takes.removeAt(tag);
		this.write(id);
	}

	// the server writes the buffer to a new file (posted at once); once the
	// server says it is written and the file is whole, it is the buffer's
	// file and the one before is deleted. The command that ended the
	// recording (lt) does not wait for the disk: the check is a routine of
	// its own, outside the command's turn. A file the server did not finish
	// (it did not answer) or that is shorter than the buffer is deleted, and
	// that is said once; the buffer keeps the file it had.
	*write {|id|
		var buf, name, path, frames;
		buf = (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|index| BStore.bstores[index] };
		name = buf !? { BufferSystem.getGlobVar(buf) };
		if(name.isNil, { ^this });
		frames = buf.numFrames;
		File.mkdir(this.folder);
		count = count + 1;
		path = this.folder +/+ this.prefix ++ Date.localtime.format("%d_%m_%Y_%H_%M_%S") ++ "_" ++ count ++ ".wav";
		(name ++ ".write(" ++ path.cs ++ ", \"wav\", \"float\");").radcode;
		{
			var synced = Radicles.sync(Server.default), whole;
			whole = synced and: { File.exists(path) } and: { this.prFrames(path).notNil } and: {
				frames.isNil or: { this.prFrames(path) >= frames } };
			case
			{ whole.not } {
				if(File.exists(path), { this.prDelete(path) });
				Radicles.problem("the recording in " ++ name ++ " was not written whole to SoundFiles/Record/live: "
					++ "it was not kept (the file it had before is kept)");
			}
			//(a buffer freed meanwhile: its file goes too)
			{ (BStore.bstoreIDs ? []).indexOfEqual(id).isNil } { this.prDelete(path) }
			{ this.setPath(id, path) };
		}.fork;
	}

	// the frames of a sound file, or nil when it is not one
	*prFrames {|path|
		var file = SoundFile.openRead(path), frames;
		if(file.isNil, { ^nil });
		frames = file.numFrames;
		file.close;
		^frames
	}

	// the server reads path into the buffer with this id (a load, a
	// restart). Inside a Routine. True when it was read
	*read {|id, path|
		var buf, name;
		buf = (BStore.bstoreIDs ? []).indexOfEqual(id) !? {|index| BStore.bstores[index] };
		name = buf !? { BufferSystem.getGlobVar(buf) };
		if(name.isNil or: { File.exists(path).not }, { ^false });
		if(this.prFrames(path).isNil, {
			Radicles.problem(path.basename ++ " is not a sound file Radicles can read: " ++ name ++ " comes back empty");
			^false });
		(name ++ ".read(" ++ path.cs ++ ");").radcode;
		if(Radicles.sync(Server.default).not, {
			Radicles.problem("the server did not read " ++ path.basename ++ " into " ++ name ++ ": it may come back empty");
			^false });
		this.setPath(id, path);
		^true
	}

	// the buffer is freed (fr): its file goes, unless it is a kept one
	*freed {|id|
		var tag = this.prTag(id), path;
		if(tag.isNil, { ^this });
		path = files !? { files.removeAt(tag) };
		takes !? { takes.removeAt(tag) };
		recording !? { recording.remove(tag) };
		if(this.isLive(path) and: { File.exists(path) }, { this.prDelete(path) });
	}

	// a clean end: this SuperCollider's files are deleted
	*cleanEnd {
		//(not Radicles.new at quitting: a SuperCollider that never started
		//Radicles has no files)
		var folder = Radicles.soundFilePath !? {|path| path +/+ "Record" +/+ "live" };
		files = nil; takes = nil; recording = nil;
		if(folder.notNil, {
			(folder +/+ this.prefix ++ "*.wav").pathMatch.do{|path|
				if(this.isLiveName(path.basename), { this.prDelete(path) }) } });
	}

	// at start: the files of a SuperCollider that is no longer running are
	// deleted (a crash left them; no autosave names them yet), and it is
	// said in one line. Only Record/live is looked at, and only names this
	// piece writes. Answers how many
	*cleanAtStart {
		var gone = 0, alive = IdentityDictionary.new;
		(this.folder +/+ "live_*.wav").pathMatch.do{|path|
			var pid;
			if(this.isLiveName(path.basename), {
				pid = path.basename.split($_)[1].asInteger;
				if(pid != thisProcess.pid, {
					if(alive[pid].isNil, {
						alive[pid] = ("ps -p " ++ pid ++ " > /dev/null 2>&1").systemCmd == 0 });
					if(alive[pid].not, { this.prDelete(path); gone = gone + 1 });
				});
			});
		};
		if(gone > 0, { Radicles.say(gone.asString ++ if(gone == 1, { " recording" }, { " recordings" })
			++ " left by a crash deleted (SoundFiles/Record/live)") });
		^gone
	}

	// the server started again: what each `@` buffer was (its size, and its
	// file). The recordings that were going on are lost
	*prBeforeBoot {
		var infos = Block.recBufInfo ? [], ids = Block.recbuffers ? [];
		var list = ids.collect{|id, index| [infos[index], this.pathOf(id)] }.select{|pair| pair[0].notNil };
		files = nil; takes = nil; recording = nil;
		^list
	}

	// ...and after it: the `@` buffers are made again, in their order, each
	// with its file read back
	*prAfterBoot {|list|
		if(list.isEmpty, { ^this });
		{
			var t0 = Main.elapsedTime;
			//(the boot actions run before the server counts as running: a
			//buffer asked for then is not made)
			while({ Server.default.serverRunning.not and: { (Main.elapsedTime - t0) < 20 } }, { 0.1.wait });
			if(Server.default.serverRunning.not, {
				Radicles.problem("the record buffers (@) were not made again: the server is not running");
			}, {
				this.prMakeAgain(list);
			});
		}.fork;
	}

	*prMakeAgain {|list|
		var cond = Condition(false), before;
		before = (Block.recbuffers ? []).size;
		Block.addRecArr(list.collect(_[0]), { cond.test = true; cond.signal });
		Radicles.await(cond, "making the record buffers (@) again");
		Radicles.sync(Server.default);
		list.do{|pair, index|
			var id = (Block.recbuffers ? [])[before + index];
			if(pair[1].notNil and: { id.notNil }, {
				if(File.exists(pair[1]), { this.read(id, pair[1]) }, {
					Radicles.problem("@" ++ (before + index + 1) ++ "'s recording is not in its file: it comes back empty") });
			});
		};
	}

	// the words for the restart: "(@1, @2) are made again, @1 with its recording"
	*bootWords {|list|
		var all = list.collect{|pair, i| "@" ++ (i + 1) }, with;
		with = list.collect{|pair, i| if(pair[1].notNil, { "@" ++ (i + 1) }) }.reject(_.isNil);
		^"the record buffers (" ++ all.join(", ") ++ ") are made again" ++
		if(with.notEmpty, { ", " ++ with.join(", ") ++ " with " ++ if(with.size == 1, { "its recording" }, { "their recordings" }) }, { "" })
	}

	// ---- sessions ----

	// the kept file's name (in SoundFiles/Play/recordings) an `@` buffer's
	// sound came from, or nil
	*keptName {|id|
		var path = this.pathOf(id);
		^if(path.notNil and: { path.dirname == RadUnit.recordingsPath.withoutTrailingSlash }, {
			path.basename.splitext[0].asSymbol })
	}

	// save name: each `@` buffer whose sound is a live recording is kept in
	// SoundFiles/Play/recordings as <name>_at<N>.wav (a number after it when
	// that file exists: a kept file is never replaced), once; the session
	// names it (file:). buffers: the session's buffers part (changed). The
	// copies are made one after another by the shell (posted; the language
	// does not wait), and action is called when they are all done, so the
	// session file is written only once the files it names are there.
	*keepForSession {|name, buffers, action|
		var forms = buffers.asArray.select{|form|
			form.isKindOf(Dictionary) and: { form[\rec].isInteger } and: { form[\file].isNil } and: {
				this.isLive(this.pathOf((Block.recbuffers ? [])[form[\rec] - 1])) } }, next;
		next = {
			var form, id, path, kept, file, n = 1, cmd;
			if(forms.isEmpty, { action.value(buffers) }, {
				form = forms.removeAt(0);
				id = (Block.recbuffers ? [])[form[\rec] - 1];
				path = this.pathOf(id);
				file = name.asString ++ "_at" ++ form[\rec];
				while({ File.exists(RadUnit.recordingsPath +/+ file ++ ".wav") }, {
					n = n + 1; file = name.asString ++ "_at" ++ form[\rec] ++ "_" ++ n });
				kept = RadUnit.recordingsPath +/+ file ++ ".wav";
				File.mkdir(RadUnit.recordingsPath);
				cmd = "cp " ++ path.shellQuote ++ " " ++ kept.shellQuote;
				(cmd.cs ++ ".unixCmd;").radshow;
				cmd.unixCmd({|code|
					{
						if(code == 0 and: { File.exists(kept) }, {
							form[\file] = file.asSymbol;
							this.setPath(id, kept);
							("Session " ++ name ++ ": @" ++ form[\rec] ++ "'s recording kept as recordings/" ++ file ++ ".wav").postln;
						}, {
							Radicles.problem("Session " ++ name ++ ": @" ++ form[\rec] ++ "'s recording could not be kept; it will come back empty");
						});
						next.value;
					}.defer;
				}, false);
			});
		};
		next.value;
	}
}
