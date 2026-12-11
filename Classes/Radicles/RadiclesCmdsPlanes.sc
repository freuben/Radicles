// Radicles: call window commands for planes (prototype, branch explore/planes,
// brief in explore/planes/BRIEF.md): dpl, apl, gpl, plmap, plunmap, plwin.
// Part of the Radicles class: the class and its variables are in Radicles.sc.

+ Radicles {
	*loadPlaneCmds {
		// DPlane: dpl 1 midi tune, dpl 1 stop
		cW.add(\dpl, [\str, \num, \str, \str], {|str1, num, kind, file|
			if(kind == \midi, { DPlane.play(num, file) }, { ("DPlane kinds: midi (not " ++ kind ++ ")").radwarn });
		}, "dpl: DPlane N plays a MIDI file (dpl 1 midi tune)");
		cW.add(\dpl, [\str, \num, \str], {|str1, num, word|
			if(word == \stop, { Plane.stop(\dpl, num) }, { "dpl N stop, or dpl N midi file".radwarn });
		}, "dpl: DPlane N stops, keeping its values");

		// APlane: apl 1 pch track2, apl 1 pch in1, apl 1 stop
		cW.add(\apl, [\str, \num, \str, \str], {|str1, num, kind, input|
			APlane.start(num, kind, input);
		}, "apl: APlane N tracks pitch and amplitude of a track or input (apl 1 pch track2)");
		cW.add(\apl, [\str, \num, \str], {|str1, num, word|
			if(word == \stop, { Plane.stop(\apl, num) }, { "apl N stop, or apl N pch input".radwarn });
		}, "apl: APlane N stops, keeping its values");

		// GPlane: gpl 1 rand, gpl 1 rand weights1, gpl 1 rand 4, gpl 1 rand weights1 4, gpl 1 stop
		cW.add(\gpl, [\str, \num, \str], {|str1, num, word|
			case
			{ word == \stop } { Plane.stop(\gpl, num) }
			{ word == \rand } { GPlane.rand(num) }
			{ "gpl N rand, or gpl N stop".radwarn };
		}, "gpl: GPlane N makes random values (gpl 1 rand), or stops");
		cW.add(\gpl, [\str, \num, \str, \num], {|str1, num, word, rate|
			if(word == \rand, { GPlane.rand(num, nil, rate) }, { "gpl N rand rate".radwarn });
		}, "gpl: GPlane N, random values at rate a beat (gpl 1 rand 4)");
		cW.add(\gpl, [\str, \num, \str, \str], {|str1, num, word, data|
			if(word == \rand, { GPlane.rand(num, data) }, { "gpl N rand data".radwarn });
		}, "gpl: GPlane N, values chosen by weight from a data file (gpl 1 rand weights1)");
		cW.add(\gpl, [\str, \num, \str, \str, \num], {|str1, num, word, data, rate|
			if(word == \rand, { GPlane.rand(num, data, rate) }, { "gpl N rand data rate".radwarn });
		}, "gpl: GPlane N, from a data file at rate a beat (gpl 1 rand weights1 4)");

		// mappings: plmap dpl1 block1 miditofreq, plmap dpl1 block1 pitch freq, plunmap dpl1 block1
		cW.add(\plmap, [\str, \str, \str, \str], {|str1, plane, block, file|
			Plane.mapFile(plane, block, file);
		}, "plmap: a block follows a plane through a mapping file (plmap dpl1 block1 miditofreq)");
		cW.add(\plmap, [\str, \str, \str, \str, \str], {|str1, plane, block, value, param|
			Plane.map(plane, block, [[value, param, nil]]);
		}, "plmap: a block's argument follows a plane's value as it is (plmap dpl1 block1 pitch freq)");
		cW.add(\plunmap, [\str, \str, \str], {|str1, plane, block|
			Plane.unmap(plane, block);
		}, "plunmap: a block stops following a plane, keeping its last values");

		// the planes window
		cW.add(\plwin, [\str], {
			"Plane.window;".radcode;
		}, "plwin: opens the planes window");
	}
}
