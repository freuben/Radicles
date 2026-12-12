(
desc: "sidechain bus multiband  compressor 10-bands",
def: {arg
	mix = 1 -> [0, 1],
	busNumber = 1 -> [1, 16, \lin, { |v| v.round(1) }],
	preLevel = 0 -> [-30, 30], inLevel = -inf -> [ -inf, 24, \db],
	gain = 0 -> [-20, 50], 
	fMin = 30 -> [20, 200, \exp, { |val| val.round(1) }],
	fMax = 18000 -> [2000, 20000, \exp, { |val| val.round(10) }],
	thresh = -20 -> [0, -53],
	ratio = 5 -> [1, 30, \exp, { |val| val.round(0.1) }],
	attack = 0.0 -> [0, 0.2],
	release = 0.13 -> [0.005, 5];
	
	var main, sc, buses, edges, nBands, e0,e1,e2,e3,e4,e5,
	e6,e7,e8,e9,e10, eps, bands, scBands, compBands,
	wet, dry, x1, x2, x3, x4, x5, x6, x7, x8, x9;
	
	x1 = 57;
	x2 = 108;
	x3 = 204; 
	x4 = 388; 
	x5 = 735;
	x6 = 1393; 
	x7 = 2641; 
	x8 = 5008; 
	x9 = 9494;
	
	nBands=10;
	
	main = (\in * preLevel.dbamp);
	
	buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
	sc = Select.ar(busNumber-1, buses) * inLevel.dbamp;
	
	// --- build band edges from args, forcing strictly increasing order ---
	eps = 1.001; // tiny spacing to prevent equal/descending edges
	
	e0  = fMin;
	e10 = fMax.max(e0 * eps);
	
	e1 = x1.max(e0 * eps);
	e2 = x2.max(e1 * eps);
	e3 = x3.max(e2 * eps);
	e4 = x4.max(e3 * eps);
	e5 = x5.max(e4 * eps);
	e6 = x6.max(e5 * eps);
	e7 = x7.max(e6 * eps);
	e8 = x8.max(e7 * eps);
	e9 = x9.max(e8 * eps);
	
	edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10];
	
	// --- split MAIN into 10 bands using the 11 edges ---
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
	
	// --- split SIDECHAIN into 10 matching bands ---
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
	
	// --- compress each band with the matching sidechain band (shared settings) ---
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
