(
desc: "cut 2",
def: {arg freq=3 -> [0.01, 100, \exp], decayTime=0.025 -> [0.0001,0.1, \exp];
	var trig;
	trig = Decay.kr(Dust.kr(freq), decayTime);
	Gate.ar(\in, trig)}
)
