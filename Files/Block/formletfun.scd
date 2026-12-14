(
desc: "fun formlet synth from SC examples",
def: {arg my= 1000 -> [400,3200];
	var amp;
    amp = LFPulse.kr(0.5,0,0.5);
        Formlet.ar(Dust.ar(12,[0.05,0.05]) * amp, my * exprand(0.5,2.0), 0.005, 0.1);
}
)
