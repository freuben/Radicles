(
desc: "sound in from selected audio device and pan2",
def: {arg bus=1 -> [1,8], mul= 1 -> [0,4], pan=0 -> [-1,1], lagTime=0.1 -> [0,1];
	Pan2.ar(SoundIn.ar((bus.round(1)-1).max(0)), pan.lag(lagTime))*mul;
}
)
