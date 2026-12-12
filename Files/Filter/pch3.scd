(
desc: "pitch shifter following the pitch of a sound input, scaled by its amplitude",
def: {arg centerpitch=440 -> [50, 2000, \exp], bus=1 -> [1, 8, {|val| val.round(1)}], adjvol=4 -> [0, 10],
	pitchDispertion=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	timeDispersion=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], lag=0.1 -> [0, 10], winSize=0.02 -> [0.01, 3];
	var freq, hasFreq, input, amp;
	input = SoundIn.ar((bus.round(1) - 1).max(0));
	amp = Amplitude.kr(input, 0.05, 0.05);
	# freq, hasFreq = Pitch.kr(input, ampThreshold: 0.0, median: 7);
	PitchShift.ar(\in, winSize, (freq/centerpitch).lag(lag), pitchDispertion, timeDispersion)*(amp*adjvol) }
)
