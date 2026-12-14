(
desc: "Impulse",
def: {arg freq = 0.125 -> [0.1,10, \exp, {|val|
 val.round}], amp = 1 -> [0,1], mul = 1 -> [0,1];
Pan2.ar(Decay.ar(Impulse.ar(freq), 0.2, WhiteNoise.ar(amp), 0), 0)*mul;
}
)
