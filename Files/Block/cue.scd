(
desc: "loop sound file from disk",
def: {arg loop=1 -> [0,1, {|val| val.round(1)}], mul=1 -> [0,2], rate=1 -> [0.1,10];
	VDiskIn.ar(\buffer.numChannels, \buffer, rate * \fileRate / SampleRate.ir, loop)*mul;}
)
