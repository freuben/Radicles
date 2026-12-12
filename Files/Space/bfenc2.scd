(
desc: "Ambisonic 3D B format encoder xy points - x channels",
def: {arg pan1=0 -> [-1, 1], pan2=0 -> [-1,1], elev = 0 -> [-90,90];
	var  w, x, y, z, sig, spksDeg, spkElevation;
	sig = \in;
	#w, x, y, z = BFEncode2.ar(sig, pan1, pan2, elev.degrad);
	spksDeg = ~speakDeg;
	spkElevation = ~elev;
	sig = BFDecode1.ar(w, x, y, z, spksDeg.degrad, spkElevation.degrad);
}
)
