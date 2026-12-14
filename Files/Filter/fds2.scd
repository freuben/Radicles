(
desc: "federico's conv weakly lpc error",
def: {arg mix=0 -> [0,1], num=64 -> [64,1], adjVol=0-> [-20,20];
var kernel, signal, signal2, signal3, in;
in = \in;
kernel = LPCError.ar(in, in.linlin(-1,1,num,1));
signal = Convolution.ar(in,kernel, 2048);
signal2 = LPCError.ar(signal, in.linlin(-1,1,1,num));
signal3 = ((signal2+(in.clip2(0.05)*0.05))).clip2(1.0);
adjVol.dbamp * ((signal3*mix.linlin(0,1,0,1))+(in*mix.linlin(0,1,1,0)));}
)
