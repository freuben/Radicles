// DPlane (prototype): a plane from fixed data. dpl 1 midi tune plays a MIDI
// file on the Radicles clock, looping; its values change at each note:
// pitch (MIDI note), vel (0-127, 0 in a rest) and dur (seconds).

DPlane : Plane {

	// the notes of a MIDI file, monophonic, as [pitch, vel, dur, delta]:
	// dur and delta (to the next note) in beats, a rest as a note with vel 0.
	// Notes that start together: the last one is kept. name: a name in the
	// prototype's folder (tune is written there when it is missing) or a
	// full path to a .mid file.
	*notes {arg name;
		var path = this.filePath(name, "mid"), file, events, notes = [], length;
		if(File.exists(path).not and: { name.asString == "tune" }, { this.writeTune(path) });
		if(File.exists(path).not, { ("MIDI file not found: " ++ path).radwarn; ^[] });
		file = SimpleMIDIFile.read(path);
		//(times in beats: ticks over the ticks of a quarter note)
		events = file.noteSustainEvents.collect{|ev|
			[ev[1] / file.division, ev[4], ev[5], ev[6] / file.division] }
		.select{|ev| ev[3].notNil and: { ev[3] != inf } }
		.sort{|a, b| a[0] <= b[0] };
		if(events.isEmpty, { ^[] });
		//(the file's length, to the end of its last note, so that it loops in time)
		length = events.collect{|ev| ev[0] + ev[3] }.maxItem;
		events.do{|ev, index|
			var next = (events[index + 1] !? {|n| n[0] }) ? length, gap;
			if(next > ev[0] or: { index == (events.size - 1) }, {
				gap = next - (ev[0] + ev[3]);
				if(gap > 0.001, {
					notes = notes.add([ev[1], ev[2], ev[3], ev[3]]);
					notes = notes.add([ev[1], 0, gap, gap]);
				}, {
					notes = notes.add([ev[1], ev[2], next - ev[0], next - ev[0]]);
				});
			});
		};
		^notes;
	}

	// the prototype's own tune: a short line of long and short notes, so the
	// glide can be heard (long notes slide slowly into the next)
	*writeTune {arg path;
		var midi = SimpleMIDIFile(path), time = 0, div;
		midi.init0(60);
		div = midi.division;
		//[note, velocity, beats]
		[
			[60, 90, 2], [67, 70, 0.5], [65, 70, 0.5], [64, 100, 3],
			[62, 60, 0.25], [64, 60, 0.25], [65, 80, 0.5], [67, 110, 2],
			[72, 120, 1], [71, 70, 0.5], [69, 70, 0.5], [67, 90, 4],
			[55, 50, 1], [57, 60, 1], [59, 70, 1], [60, 100, 3]
		].do{|note|
			midi.addNote(note[0], note[1], (time * div).round.asInteger, (note[2] * div).round.asInteger);
			time = time + note[2];
		};
		midi.adjustEndOfTrack;
		midi.write(path);
		("wrote the prototype's tune: " ++ path).postln;
	}

	// dpl N midi file
	*play {arg num, name;
		var key = this.keyOf(\dpl, num), notes = this.notes(name);
		if(notes.isEmpty, { ("no notes to play in " ++ name).radwarn; ^nil });
		if(notes.collect{|n| n[3] }.sum <= 0, { ("the notes of " ++ name ++ " take no time").radwarn; ^nil });
		this.register(\dpl, num, \midi, name.asString);
		("Ndef(" ++ key.cs ++ ", {|pitch=60, vel=0, dur=1| [pitch, vel, dur] }).wakeUp;").radcode;
		("Tdef(" ++ key.cs ++ ", { var notes = DPlane.notes(" ++ name.asString.cs ++ "); loop { notes.do{|n| Ndef("
			++ key.cs ++ ").set('pitch', n[0], 'vel', n[1], 'dur', n[2] / thisThread.clock.tempo); n[3].wait } } }).play(Plane.clock);").radcode;
	}
}
