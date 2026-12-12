(
desc: "concat2 with gendy control",
def: {arg match=0.05 -> [0,0.1], gendur=0.01 -> [0.001, 0.016], freeze=0 -> [0,1, {|val| val.round(1)}], zcr=1 -> [0,1], genfreq=400 -> [100,3780, \exp], genamp= 0.02 -> [0.01,0.05];
var concat, control, amp;
control= Mix(Gendy3.ar(3,5,1.0,1.0,(Array.fill(5,{LFNoise0.kr(1.3.rand,1,2)})*genfreq), genamp, gendur, 5, mul:0.1));
amp=Amplitude.ar(control);
concat= Concat2.ar(control,\in,1.0,1.0,1.0,match,freeze,zcr,0.0,1.0,1.0);
10*concat*amp}
)
