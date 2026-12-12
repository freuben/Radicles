(
desc: "concat2 with regular rhythm",
def: {arg mix=0 -> [0,1], match=0.3 -> [0,0.5], lffreq=0.1 -> [0.01,1.0], sinadd = 300 -> [50, 2000, \exp];
var concat, control;
control= SinOsc.ar(0.5)*Saw.ar(SinOsc.kr(LFNoise0.kr(lffreq,3,4.5),0,50,sinadd));
concat= Concat2.ar(control,\in,4.0,4.0,4.0,match,0,0.5,1.0,0.5,0.0);
((concat*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))
}
)
