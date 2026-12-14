(
desc: "record into a buffer",
def: {arg recLevel=1 -> [0,2], preLevel=0 -> [0,2], fade=0.01 -> [0,0.1];
	var sig;
	sig = \in;
		sig = sig * Env.linen(fade,  (\duration-(fade*2)), fade, 1, 'sin').kr;
	RecordBuf.ar(sig, \buffer.bufnum, 0, recLevel, preLevel, loop: 0); }
)
