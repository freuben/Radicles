// APlane (prototype): a plane from analysis, written on the server.
// apl 1 pch track2 (a track's output) or apl 1 pch in1 (a hardware input):
// freq (Hz, the last pitch found), amp (0-1) and found (1 when a pitch was
// found, 0 in silence or noise).

APlane : Plane {

	// the input's code, or nil with a warning: trackN, busN, master or inN
	*inputCode {arg input;
		var name = input.asString, num = name.select(_.isDecDigit).asInteger;
		case
		{ "^in[0-9]+$".matchRegexp(name) } { ^"SoundIn.ar(" ++ (num - 1) ++ ")" }
		{ "^(track|bus)[0-9]+$".matchRegexp(name) or: { name == "master" } } {
			if(Radicles.aZ.isNil or: { (Radicles.aZ.mixTrackNames ? []).includes(name.asSymbol).not }, {
				(name ++ " not found").radwarn; ^nil });
			^"Mix(Ndef(" ++ name.asSymbol.cs ++ ").ar)"
		};
		("an APlane listens to a track, a bus, the master or an input (track1, in1), not " ++ name).radwarn;
		^nil;
	}

	// apl N pch input
	*start {arg num, kind, input;
		var key = this.keyOf(\apl, num), code, wasPaused;
		if(kind != \pch, { ("APlane kinds: pch (not " ++ kind ++ ")").radwarn; ^nil });
		code = this.inputCode(input) ?? { ^nil };
		wasPaused = this.at(key) !? { Ndef(key).paused } ? false;
		this.register(\apl, num, kind, input.asString);
		("Ndef(" ++ key.cs ++ ", { var in = " ++ code ++ ", freq, found, amp; "
			++ "# freq, found = Pitch.kr(in, minFreq: 60, maxFreq: 2000, median: 7); "
			++ "amp = Amplitude.kr(in, 0.01, 0.1).min(1); "
			++ "[Gate.kr(freq, found), amp, found] }).wakeUp;").radcode;
		if(wasPaused, { ("Ndef(" ++ key.cs ++ ").resume;").radcode });
	}
}
