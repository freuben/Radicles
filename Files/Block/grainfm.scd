(
desc: "FM granulator with impulse as trigger",
def: {arg freq= 1 -> [0.5,50], dur = 0.1 -> [0.0001, 0.1, {|val| val.round(0.0001)}], carfreq= 440 -> [20,20000, \exp], modFreq=200 -> [1,1000, \exp], index= 1 -> [0.1,10], pan = 0 -> [-1,1];
	GrainFM.ar(1, Impulse.kr(freq), dur, carfreq, modFreq, index, pan);
}
)
