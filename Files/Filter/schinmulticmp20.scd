(
desc: "sidechain sound in multiband  compressor 20-bands",
def: {arg mix = 1 -> [0, 1], 
	input = 1 -> [1, 16, \lin, { |val| val.round(1) }],
	preLevel = 0 -> [-30, 30], inLevel = -inf -> [ -inf, 9, \db],
	gain = 0 -> [-20, 50], 
	fMin = 30 -> [20, 200, \exp, { |val| val.round(1) }],
	fMax = 18000 -> [2000, 20000, \exp, { |val| val.round(10) }],
	thresh = -20 -> [0, -53],
	ratio = 1 -> [1, 30, \exp, { |val| val.round(0.1) }],
	attack = 0.003 -> [0, 0.2],
	release = 0.08 -> [0.005, 5];
	var main, sc, buses, edges, nBands, e0,e1,e2,e3,e4,e5,
	e6,e7,e8,e9,e10,e11,e12,e13,e14,e15, e16,e17,e18,e19,e20, 
	eps, bands, scBands, compBands,
	wet, dry, x1, x2, x3, x4, x5, x6, x7, x8, x9, 
	x10, x11, x12, x13, x14, x15, x16, x17, x18, x19;
	
	x1 = 41; x2 = 57; x3 = 78; x4 = 108; x5 = 148;
	x6 = 204; x7 = 281; x8 = 388; x9 = 534; x10 = 735;
	x11 = 1012; x12 = 1393; x13 = 1918; x14 = 2641; x15 = 3637;
	x16 = 5008; x17 = 6895; x18 = 9494; x19 = 13073;
	
	nBands=20;
	
	main = (\in * preLevel.dbamp);
	sc   = SoundIn.ar(input - 1) * inLevel.dbamp;
	
	eps = 1.001; 
	e0  = fMin;
	e20 = fMax.max(e0 * eps);
	
	e1  = x1.max(e0 * eps);
	e2  = x2.max(e1 * eps);
	e3  = x3.max(e2 * eps);
	e4  = x4.max(e3 * eps);
	e5  = x5.max(e4 * eps);
	e6  = x6.max(e5 * eps);
	e7  = x7.max(e6 * eps);
	e8  = x8.max(e7 * eps);
	e9  = x9.max(e8 * eps);
	e10 = x10.max(e9 * eps);
	e11 = x11.max(e10 * eps);
	e12 = x12.max(e11 * eps);
	e13 = x13.max(e12 * eps);
	e14 = x14.max(e13 * eps);
	e15 = x15.max(e14 * eps);
	e16 = x16.max(e15 * eps);
	e17 = x17.max(e16 * eps);
	e18 = x18.max(e17 * eps);
	e19 = x19.max(e18 * eps);
	
	edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10,
		e11,e12,e13,e14,e15,e16,e17,e18,e19,e20];
	
	bands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(main, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(main, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(main, lo), hi)
			}
		}
	});
	
	scBands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(sc, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(sc, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(sc, lo), hi)
			}
		}
	});
	
	compBands = Array.fill(nBands, { |i|
		Compander.ar(
			in: bands[i],
			control: scBands[i],
			thresh: thresh.dbamp,
			slopeBelow: 1,
			slopeAbove: 1 / ratio,
			clampTime: attack,
			relaxTime: release
		)
	});
	
	wet = Mix(compBands) * gain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}
)
