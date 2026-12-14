(
desc: "delay with decay (linear)",
def: {arg delayTime=0->[0,12], decayTime=1->[0,24]; CombL.ar(\in, 12, delayTime, decayTime)}
)
