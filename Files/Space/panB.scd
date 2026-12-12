(
desc: "Ambisonic 2D B format panner",
def: {arg pan1=0 -> [-pi, pi], pan2=0 -> [-0.5pi,0.5pi];
	var  w, x, y, z, sig;
	sig = \in;
	#w, x, y, z = PanB.ar(sig, pan1, pan2);
	sig = DecodeB2.ar(\num, w, x, y);
}
)
