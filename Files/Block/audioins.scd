(
desc: "sound in from selected audio device plus next bus (stereo)",
def: {arg bus=1 -> [1,8], mul= 1 -> [0,4];
	[SoundIn.ar((bus.round(1)-1).max(0), mul),
	SoundIn.ar((bus.round(1)).max(0), mul)]
	;}
)
