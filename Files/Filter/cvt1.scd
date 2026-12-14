(
desc: "Simple Convolution with track (of 8) in kernel",
def: {arg mix=0->[0,1], track=1->[1,8,{|val| val.round(1)}], frameSize=1024 -> [512,8192,\exp,{|val| 2 ** val.log2.round }], adjVol=1->[0,5,{|val| val.round(0.01)-0.01}];
	var signal, input;
	signal = Select.ar(track-1, [Ndef(\track1).ar, Ndef(\track2).ar, Ndef(\track3).ar, Ndef(\track4).ar, Ndef(\track5).ar, Ndef(\track6).ar, Ndef(\track7).ar, Ndef(\track8).ar]);
	input = \in;
	(Convolution.ar(input,signal, (2 ** frameSize.clip(512, 8192).log2.round),adjVol*0.15)*mix)
		+(input*mix.linlin(0,1,1,0))}
)
