(
desc: "pitchshifter with transposition",
def: {arg pitchRatio=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }], amp=1 -> [0, 2],
	pitchDispertion=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	timeDispersion=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], winSize=0.02 -> [0.01, 3], transp=1 -> [0.25, 4, \exp];
	PitchShift.ar(\in, winSize, (pitchRatio*transp), pitchDispertion, timeDispersion)*amp }
)
