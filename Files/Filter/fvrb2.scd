(
desc: "A 2-channel Digital Reverb : FreeVerb2",
def: {arg mix=0->[0,1], room=0->[0,1], damp=0.0->[0,1], lag=0.0->[0,15], adjVol=1->[0.2,2.0,{|val| val.round(0.01)-0.01}];
	var sig;
	sig = \in;
	FreeVerb2.ar(sig[0], sig[1], mix.lag(lag), room.lag(lag), damp.lag(lag))*adjVol}
)
