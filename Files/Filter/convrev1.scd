(
desc: "very simple convolution reverb",
def: {arg mix=1.0 -> [ 0, 1];
	var input, output;
	input = \in * Line.kr(0,1,0.1);
	output = \convrev;
	(output*mix.max(0).min(1)) + (input*mix.linlin(0,1,1,0));
}
)
