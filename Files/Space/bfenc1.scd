(
desc: "Ambisonic 3D B format encoder azi, elev, rho - x channels",
def: {arg azi=0 -> [-180, 180], elev=0 -> [-90,90],
	rho = 0 -> [0,4.0];
	var  w, x, y, z, sig, spksDeg, spkElevation;
	sig = \in;
	#w, x, y, z = BFEncode1.ar(sig, azi.degrad, elev.degrad, rho);
	spksDeg = ~speakDeg;
	spkElevation = ~elev;
	sig = BFDecode1.ar(w, x, y, z, spksDeg.degrad, spkElevation.degrad);
}
)
