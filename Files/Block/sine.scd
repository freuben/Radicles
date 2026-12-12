(
desc: "a simple sine oscillator",
def: {arg freq=440 -> [20, 20000, \exp], phase=0 -> [-2pi, 2pi], mul=0.4 -> [0,1]; SinOsc.ar(freq,phase,mul)}
)
