(
desc: "ring modulation 2",
def: {arg mix=0 -> [0,1], sinamp=0.5 -> [0,1], lagTime=0.1 -> [0,10], adjVol=0-> [-20,20];
	var signal, freq, hasFreq;
# freq, hasFreq = Pitch.kr(\in, ampThreshold: 0.0, median: 7);
signal = \in*SinOsc.ar(freq.lag(lagTime),0,sinamp);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)));}
)
