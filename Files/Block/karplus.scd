(
desc: "karplus strong algorithm: physical model of a string",
def: {arg trig = 1 -> [0,1,{|val| val.round(1)}], freq=440 -> [20, 20000, \exp], decayTime = 2.0 -> [0.2,4], att = 0 -> [0,0.01], dec = 0.001 -> [0,0.1];
    var burstEnv, signalOut, delayTime;
    delayTime = freq.min(2000).reciprocal;
	delayTime = Latch.ar(delayTime, trig);
    burstEnv = EnvGen.kr(Env.perc(att, dec), trig);
	signalOut = CombL.ar(PinkNoise.ar(burstEnv), 0.1, delayTime, decayTime)}
)
