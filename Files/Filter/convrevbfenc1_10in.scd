(
desc: "convolution reverb with 10 inputs to bformat for x speakers",
def: {arg mix=1.0 -> [ 0, 1],
	azi1=0 -> [-180, 180], elev1=0 -> [-90,90], rho1=0 -> [0,4.0],
	azi2=0 -> [-180, 180], elev2=0 -> [-90,90], rho2=0 -> [0,4.0],
	azi3=0 -> [-180, 180], elev3=0 -> [-90,90], rho3=0 -> [0,4.0],
	azi4=0 -> [-180, 180], elev4=0 -> [-90,90], rho4=0 -> [0,4.0],
	azi5=0 -> [-180, 180], elev5=0 -> [-90,90], rho5=0 -> [0,4.0],
	azi6=0 -> [-180, 180], elev6=0 -> [-90,90], rho6=0 -> [0,4.0],
	azi7=0 -> [-180, 180], elev7=0 -> [-90,90], rho7=0 -> [0,4.0],
	azi8=0 -> [-180, 180], elev8=0 -> [-90,90], rho8=0 -> [0,4.0],
	azi9=0 -> [-180, 180], elev9=0 -> [-90,90], rho9=0 -> [0,4.0],
	azi10=0 -> [-180, 180], elev10=0 -> [-90,90], rho10=0 -> [0,4.0];
	var input, output, dryoutput, elevation, spksDeg, sig;
	var w1,x1,y1,z1,w2,x2,y2,z2,w3,x3,y3,z3,w4,x4,y4,z4,w5,x5,y5,z5;
	var w6,x6,y6,z6,w7,x7,y7,z7,w8,x8,y8,z8,w9,x9,y9,z9,w10,x10,y10,z10;
	var lag=0.1;
	sig = \in * Line.kr(0,1,0.1);
	#w1,x1,y1,z1 = BFEncode1.ar(sig[0], azi1.degrad.lag(lag), elev1.degrad.lag(lag),
		rho1.lag(lag));
	#w2,x2,y2,z2 = BFEncode1.ar(sig[1], azi2.degrad.lag(lag), elev2.degrad.lag(lag),
		rho2.lag(lag));
	#w3,x3,y3,z3 = BFEncode1.ar(sig[2], azi3.degrad.lag(lag), elev3.degrad.lag(lag),
		rho3.lag(lag));
	#w4,x4,y4,z4 = BFEncode1.ar(sig[3], azi4.degrad.lag(lag), elev4.degrad.lag(lag),
		rho4.lag(lag));
	#w5,x5,y5,z5 = BFEncode1.ar(sig[4], azi5.degrad.lag(lag), elev5.degrad.lag(lag),
		rho5.lag(lag));
	#w6,x6,y6,z6 = BFEncode1.ar(sig[5], azi6.degrad.lag(lag), elev6.degrad.lag(lag),
		rho6.lag(lag));
	#w7,x7,y7,z7 = BFEncode1.ar(sig[6], azi7.degrad.lag(lag), elev7.degrad.lag(lag),
		rho7.lag(lag));
	#w8,x8,y8,z8 = BFEncode1.ar(sig[7], azi8.degrad.lag(lag), elev8.degrad.lag(lag),
		rho8.lag(lag));
	#w9,x9,y9,z9 = BFEncode1.ar(sig[8], azi9.degrad.lag(lag), elev9.degrad.lag(lag),
		rho9.lag(lag));
	#w10,x10,y10,z10 = BFEncode1.ar(sig[9], azi10.degrad.lag(lag), elev10.degrad.lag(lag),
		rho10.lag(lag));
input = [(w1+w2+w3+w4+w5+w6+w7+w8+w9+w10), (x1+x2+x3+x4+x5+x6+x7+x8+x9+x10),
		(y1+y2+y3+y4+y5+y6+y7+y8+y9+y10), (z1+z2+z3+z4+z5+z6+z7+z8+z9+z10)];
output = \convrev;
spksDeg = ~speakDeg.degrad;
elevation = ~elev;
	dryoutput = BFDecode1.ar(input[0], input[1], input[2], input[3], spksDeg, elevation.degrad);
	output = BFDecode1.ar(output[0], output[1], output[2], output[3], spksDeg, elevation.degrad);
	(output*mix.max(0).min(1)) + (dryoutput*mix.linlin(0,1,1,0));
}
)
