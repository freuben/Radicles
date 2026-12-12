(
desc: "pitch shifter with pitch follower",
def: {arg centerpitch=440 -> [50, 2000, \exp], pitchDispertion=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	timeDispersion=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], lag=0.1 -> [0, 10], winSize=0.1 -> [0.01, 3];
	var freq, hasFreq;
	# freq, hasFreq = Pitch.kr(Ndef.ar(\bus1), ampThreshold: 0.0, median: 7);
	PitchShift.ar(\in, winSize, (freq[0]/centerpitch).lag(lag), pitchDispertion, timeDispersion) }
)
