(
desc: "harmoniser: four pitch shifters, each with its own settings",
def: {arg pitchRatio1=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }], pitchRatio2=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }],
	pitchRatio3=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }], pitchRatio4=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }],
	vol1=1.0 -> [0, 2], vol2=1.0 -> [0, 2], vol3=1.0 -> [0, 2], vol4=1.0 -> [0, 2],
	pitchDispertion1=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], pitchDispertion2=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	pitchDispertion3=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], pitchDispertion4=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	timeDispersion1=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], timeDispersion2=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	timeDispersion3=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], timeDispersion4=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	lag1=0.1 -> [0, 10], lag2=0.1 -> [0, 10], lag3=0.1 -> [0, 10], lag4=0.1 -> [0, 10],
	winSize1=0.02 -> [0.01, 3], winSize2=0.02 -> [0.01, 3], winSize3=0.02 -> [0.01, 3], winSize4=0.02 -> [0.01, 3];
	var signal, pitch1, pitch2, pitch3, pitch4, input;
	input = \in;
	pitch1 = PitchShift.ar(input, winSize1, (pitchRatio1).lag(lag1), pitchDispertion1, timeDispersion1) * vol1.lag(lag1);
	pitch2 = PitchShift.ar(input, winSize2, (pitchRatio2).lag(lag2), pitchDispertion2, timeDispersion2) * vol2.lag(lag2);
	pitch3 = PitchShift.ar(input, winSize3, (pitchRatio3).lag(lag3), pitchDispertion3, timeDispersion3) * vol3.lag(lag3);
	pitch4 = PitchShift.ar(input, winSize4, (pitchRatio4).lag(lag4), pitchDispertion4, timeDispersion4) * vol4.lag(lag4);
	signal = pitch1 + pitch2 + pitch3 + pitch4;
	signal = signal/4;
	signal;
}
)
