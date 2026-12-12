(
desc: "comb filter controlled with noise",
def: {arg decayTime=0.5 -> [0.0,10], freq=10 -> [1.0,1000, \exp], lag=5.0 -> [0.01,15];
	CombL.ar(\in * (LFNoise0.ar(freq.lag(lag)) > 0), 0.2, 0.2, decayTime);}
)
