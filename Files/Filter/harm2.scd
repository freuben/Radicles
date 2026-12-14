(
desc: "harmoniser: four pitch shifters sharing one window, dispersion and lag",
def: {arg lag=5.0 -> [0, 15], pitchDispertion=0.0 -> [0.01, 2.01, \exp, {|val| (val-0.01)}],
	timeDispersion=0.0001 -> [0.01, 2.01, \exp, {|val| (val-0.01)}], winSize=0.02 -> [0.01, 3],
	pitchRatio1=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }], pitchRatio2=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }],
	pitchRatio3=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }], pitchRatio4=1.0 -> [-12, 12, {|val| val.round(0.4).midiratio }],
	vol1=1.0 -> [0, 2], vol2=1.0 -> [0, 2], vol3=1.0 -> [0, 2], vol4=1.0 -> [0, 2];
	var signal, pitch1, pitch2, pitch3, pitch4, input;
	input = \in;
	pitch1 = PitchShift.ar(input, winSize, pitchRatio1.lag(lag), pitchDispertion, timeDispersion) * vol1.lag(lag);
	pitch2 = PitchShift.ar(input, winSize, pitchRatio2.lag(lag), pitchDispertion, timeDispersion) * vol2.lag(lag);
	pitch3 = PitchShift.ar(input, winSize, pitchRatio3.lag(lag), pitchDispertion, timeDispersion) * vol3.lag(lag);
	pitch4 = PitchShift.ar(input, winSize, pitchRatio4.lag(lag), pitchDispertion, timeDispersion) * vol4.lag(lag);
	signal = pitch1 + pitch2 + pitch3 + pitch4;
	signal = signal/4;
	signal;
}
)
