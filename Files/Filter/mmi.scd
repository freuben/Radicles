(
desc: "MagMul with bus (multiplies the magnitudes from two spectra)",
def: {arg mix=0->[0,1], soundin=1->[1,8, {|val| val.round(1)}], adjVol=1->[1,4];
var input, inA, chainA, chainB, chain, frameSize=2048;
	input = \in;
	inA = SoundIn.ar((soundin-1).round(1));
chainA = FFT(LocalBuf(frameSize), input);
chainB = FFT(LocalBuf(frameSize), inA);
chain = PV_MagMul(chainA, chainB);
Mix.new(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}
)
