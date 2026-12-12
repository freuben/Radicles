(
desc: "a band limited impulse oscillator with adsr envelope",
def: {arg trig = 1 -> [0,1,{|val| val.round(1)}], freq=440 -> [20, 20000, \exp], numharm=0 -> [0, 200], mul=0.4 -> [0,1], attack=0.01 -> [0.0001,0.5], decay = 0.3 -> [0.001,0.4], sustain= 0.5 -> [0.1,1], release = 1 -> [0.01,3];
	Blip.ar(freq,numharm,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}
)
