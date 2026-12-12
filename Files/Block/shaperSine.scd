(
desc: "wave shaper on sine oscillator",
def: {arg freq=440 -> [20,20000, \exp], phase=0 -> [-2pi, 2pi], mul=0.5 -> [0,2];
	Shaper.ar(\buffer, SinOsc.ar(freq, phase, mul), 0.5)}
)
