(
desc: "convolution reverb with 10 inputs to bformat for x speakers",
def: {arg mix=1.0 -> [ 0, 1],
	pan1_1=0 -> [-1,1], pan2_1=0 -> [-1,1], elev1=0 -> [-90,90],
	pan1_2=0 -> [-1,1], pan2_2=0 -> [-1,1], elev2=0 -> [-90,90],
	pan1_3=0 -> [-1,1], pan2_3=0 -> [-1,1], elev3=0 -> [-90,90],
	pan1_4=0 -> [-1,1], pan2_4=0 -> [-1,1], elev4=0 -> [-90,90],
	pan1_5=0 -> [-1,1], pan2_5=0 -> [-1,1], elev5=0 -> [-90,90],
	pan1_6=0 -> [-1,1], pan2_6=0 -> [-1,1], elev6=0 -> [-90,90],
	pan1_7=0 -> [-1,1], pan2_7=0 -> [-1,1], elev7=0 -> [-90,90],
	pan1_8=0 -> [-1,1], pan2_8=0 -> [-1,1], elev8=0 -> [-90,90],
	pan1_9=0 -> [-1,1], pan2_9=0 -> [-1,1], elev9=0 -> [-90,90],
	pan1_10=0 -> [-1,1], pan2_10=0 -> [-1,1], elev10=0 -> [-90,90],
	wComp=0 -> [0, 1];
	var input, output, dryoutput, elevation, spksDeg, sig;
	var w1,x1,y1,z1,w2,x2,y2,z2,w3,x3,y3,z3,w4,x4,y4,z4,w5,x5,y5,z5;
	var w6,x6,y6,z6,w7,x7,y7,z7,w8,x8,y8,z8,w9,x9,y9,z9,w10,x10,y10,z10;
	var lag=0.1;
	sig = \in * Line.kr(0,1,0.1);
	#w1,x1,y1,z1 = BFEncode2.ar(sig[0], pan1_1.lag(lag),
		pan2_1.lag(lag), elev1.degrad.lag(lag));
	#w2,x2,y2,z2 = BFEncode2.ar(sig[1], pan1_2.lag(lag), pan2_2.lag(lag),
		elev2.degrad.lag(lag));
	#w3,x3,y3,z3 = BFEncode2.ar(sig[2], pan1_3.lag(lag), pan2_3.lag(lag),
		elev3.degrad.lag(lag));
	#w4,x4,y4,z4 = BFEncode2.ar(sig[3], pan1_4.lag(lag), pan2_4.lag(lag),
		elev4.degrad.lag(lag));
	#w5,x5,y5,z5 = BFEncode2.ar(sig[4], pan1_5.lag(lag), pan2_5.lag(lag),
		elev5.degrad.lag(lag));
	#w6,x6,y6,z6 = BFEncode2.ar(sig[5], pan1_6.lag(lag), pan2_6.lag(lag),
		elev6.degrad.lag(lag));
	#w7,x7,y7,z7 = BFEncode2.ar(sig[6], pan1_7.lag(lag), pan2_7.lag(lag),
		elev7.degrad.lag(lag));
	#w8,x8,y8,z8 = BFEncode2.ar(sig[7], pan1_8.lag(lag), pan2_8.lag(lag),
		elev8.degrad.lag(lag));
	#w9,x9,y9,z9 = BFEncode2.ar(sig[8], pan1_8.lag(lag), pan2_8.lag(lag),
		elev8.degrad.lag(lag));
	#w10,x10,y10,z10 = BFEncode2.ar(sig[9], pan1_8.lag(lag), pan2_8.lag(lag),
		elev8.degrad.lag(lag));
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
