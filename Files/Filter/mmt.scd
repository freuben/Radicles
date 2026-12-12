(
desc: "MagMul with bus (multiplies the magnitudes from two spectra)",
def: {arg mix=0->[0,1], track=1->[1,8, {|val| val.round(1)}], adjVol=1->[0,5,{|val| val.round(0.01)-0.01}];
var input, inA, chainA, chainB, chain, frameSize=2048;
	input = \in;
	inA = Select.ar(track-1, [Ndef(\track1).ar, Ndef(\track2).ar, Ndef(\track3).ar, Ndef(\track4).ar, Ndef(\track5).ar, Ndef(\track6).ar, Ndef(\track7).ar, Ndef(\track8).ar]);
chainA = FFT(LocalBuf(frameSize, input.numChannels), input);
chainB = FFT(LocalBuf(frameSize, inA.numChannels), inA);
chain = PV_MagMul(chainA, chainB);
(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}
)
