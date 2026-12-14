(
desc: "ring modulation 1",
def: {arg mix=0 -> [0,1], freq=493.8833 -> [20,20000, \exp], sinamp=0.5 -> [0,1], lagTime=10 -> [0,10], adjVol=0-> [-20,20];
var signal;
	signal = \in*SinOsc.ar(freq.lag(lagTime),0,sinamp);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)));}
)
