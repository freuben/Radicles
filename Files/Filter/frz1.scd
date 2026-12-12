(
desc: "fft spectrum freeze",
def: {arg freeze=0->[0,1,{|val| val.round(1)}], adjVol=1->[1,4];
var chain, input, frameSize=2048;
	input = \in;
chain = FFT(LocalBuf(frameSize, input.numChannels), input);
chain = PV_MagFreeze(chain, freeze);
	(adjVol * IFFT(chain));}
)
