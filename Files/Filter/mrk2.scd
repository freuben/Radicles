(
desc: "markov synth 2",
def: {arg mix=0 -> [0,1], rec=1 -> [0,1,{|val| val.round(1)}], time=2 -> [0.1, 4];
	var sig, table;
	table=10;
	sig = MarkovSynth.ar(\in, rec, time, table);
	((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))}
)
