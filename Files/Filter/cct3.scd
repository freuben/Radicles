(
desc: "concat3 with regular rhythm",
def: {arg match=0.5-> [0,0.1], zcr=0.5 -> [0,1], lffreq=0.1 -> [0.01,1.0], sinadd=50 -> [12, 100];
var concat, control;
control= Saw.ar(SinOsc.kr(LFNoise0.kr(lffreq,3,4.5),0,10,sinadd));
concat= Concat2.ar(control,\in,2.0,2.0,2.0,match,0,zcr,1.0,0.5);
concat;
}
)
