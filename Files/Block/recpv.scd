(
desc: "record into a FFT phase vocoder buffer",
def: {arg numChannels=1 -> [1,10, {|val| val.round(1)}], numFrames=0.6 -> [0,1,\lin, 0.1], hop=0.5 -> [0,1], winType=0 -> [-1,1, {|val| val.round(1)}], offset=0 -> [0,1], run=1 -> [0,1, {|val| val.round(1)}], loop=0 -> [0,1, {|val| val.round(1)}], mul=1 -> [0,2], fade=0.01 -> [0,0.1];
	var sig, localbuf, chain;
	sig = \in;
	sig = sig * Env.linen(fade,  (\duration-(fade*2)), fade, 1, 'sin').kr;
	localbuf = LocalBuf(numFrames.linexp(0,1,32,32768), numChannels);
	chain = FFT(localbuf, sig, hop/2, winType);
	chain = PV_RecordBuf(chain, \buffer.bufnum, offset.linlin(0,1,0, \buffer.numFrames), run, loop, hop, winType)*mul}
)
