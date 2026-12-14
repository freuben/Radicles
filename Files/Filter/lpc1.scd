(
desc: "lpc error",
def: {arg mix=0 -> [0,1], num=64 -> [64,1], adjVol=0 -> [-20,20];
var signal;
signal = LPCError.ar(\in, num);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)));}
)
