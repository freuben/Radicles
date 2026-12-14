(
desc: "fft magnitude above threshold",
def: {arg thresh=0->[0.01,50.01,\exp, {|val| val-0.01}], adjVol=1->[0,4];
var chain, frameSize=2048, input;
	input = \in;
chain = FFT(LocalBuf(frameSize, input.numChannels), input);
chain = PV_MagAbove(chain, thresh);
(adjVol * IFFT(chain));}
)
