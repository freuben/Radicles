(
desc: "Simple Convolution with SoundIn as input",
def: {arg mix=0->[0,1], soundin=1->[1,8,{|val| val.round(1)}], frameSize=1024 -> [512,8192,\exp,{|val| 2 ** val.log2.round }], adjVol=1->[1,30,{|val| val.round(0.01)-0.01}];
	var signal, input;
	signal = SoundIn.ar((soundin+1).round(1));
	input = \in;
	(Convolution.ar(signal, input, (2 ** frameSize.clip(512, 8192).log2.round),adjVol*0.15)*mix)
	+(input*mix.linlin(0,1,1,0))}
)
