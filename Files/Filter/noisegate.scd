(
desc: "Noise gate",
def: {arg thresh = 0.006->[0,1.0], 
	atk = 0.01->[0,0.5], rel = 0.1 -> [0.01,2], amp = 1->[0.1,2];
	var input;
	input = \in;
	Compander.ar(input, input, thresh, 10, 1, atk, rel) * amp;
}
)
