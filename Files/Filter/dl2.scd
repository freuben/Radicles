(
desc: "delay with decay (linear) with noisy delaytime",
def: {arg mul=1->[0,12], freq=0.25->[0.25,20.0, \exp], lag=0.1->[0.01,15], decayTime=0->[0,24], lag2=1->[0.01,15]; CombL.ar(\in,12,LFNoise1.kr(freq.lag(lag), 1*(mul.lag(lag2)/2), 0+(mul.lag(lag2)/2)).lag(lag),decayTime)}
)
