(
desc: "spectrum square root",
def: {arg mix=0->[0,1], adjVol=1->[0,4];
	var chain, magsphases, input;
	input = \in;
	chain = FFT(LocalBuf(1024, input.numChannels), input);
	magsphases = UnpackFFT(chain, 1024);
	magsphases = magsphases.collect(_.sqrt);
	chain = PackFFT(chain, 1024, magsphases);
	(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}
)
