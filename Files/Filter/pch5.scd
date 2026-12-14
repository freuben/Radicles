(
desc: "pitch shifter with ring mod",
def: {arg pitchRatio=1.0 -> [ -6, 6, {|val| val.round(0.4).midiratio }], pitchDispertion=0.0 -> [ 0.01, 2.01, \exp, {|val| (val-0.01)} ], timeDispersion=0.0001
 -> [ 0.01, 1.01, \exp, {|val| (val-0.01)} ], winSize=0.02
 -> [ 0.01, 2 ];
	PitchShift.ar(\in, winSize, pitchRatio, pitchDispertion, timeDispersion)*SinOsc.ar(440);
}
)
