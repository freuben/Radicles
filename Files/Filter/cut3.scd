(
desc: "cut 3",
def: {arg freq=3 -> [0.01, 100, \exp], decayTime=0.025 -> [0.0001,0.1, \exp],
	minFreq=0.1 -> [0.01, 10, \exp], maxFreq=10 -> [10.01, 50, \exp];
	var trig;
	trig = Decay.kr(Impulse.kr(LFNoise1.kr(freq).linlin(-1,1,minFreq,maxFreq)), decayTime);
	Gate.ar(\in, trig)}
)
