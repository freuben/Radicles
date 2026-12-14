(
desc: "fft spectrum freeze with onset",
def: {arg thresh=1->[0,2], adjVol=1->[1,4], lagTime=0.1->[0,0.4];
var freeze, chain, input, frameSize=2048;
	input = \in;
	chain = FFT(LocalBuf(frameSize, input.numChannels), input);
	freeze = Onsets.kr(chain, thresh).lag(lagTime);
	chain = PV_MagFreeze(chain, freeze);
	(adjVol * IFFT(chain));}
)
