(
desc: "Volume gate",
def: {arg thresh = 0.006->[0,1.0], 
	time = 1.152->[0.01,2], amp = 1->[0.1,2];
	var input, trig;
	input = \in;
	trig = (input.abs > thresh);
	SelectX.ar(trig.lag(time), [DC.ar(0), input]) * amp;
}
)
