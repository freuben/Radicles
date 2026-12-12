(
desc: "sidechain sound in multiband compressor 20-bands",
def: { arg
		// wet/dry + IO
		mix       = 1 -> [0, 1],
		busNumber = 1 -> [1, 16, \lin, { |v| v.round(1) }],
		preLevel  = 0 -> [-10, 40],
		busLevel  = 0 -> [-10, 40],
		gain      = 0 -> [-20, 50],

		// band limits
		fMin      = 30    -> [20, 200, \exp, { |v| v.round(1) }],
		fMax      = 18000 -> [2000, 20000, \exp, { |v| v.round(10) }],

		// shared compressor settings (applies to ALL bands)
		thresh    = -12 -> [0, -53],
		ratio     = 2   -> [1, 30, \exp, { |v| v.round(0.1) }],
		attack    = 0.003 -> [0, 0.2],
		release   = 0.08  -> [0.005, 5];

		var main, sc, buses;
		var edges, nBands = 20;

		// enforced monotonic edges
		var e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10,e11,e12,e13,e14,e15,e16,e17,e18,e19,e20, eps;

		var bands, scBands, compBands;
		var wet, dry;
		
		// 19 crossovers (20 bands). Defaults are log-spaced for 30..18000.
		var x1 = 41, x2 = 57, x3 = 78, x4 = 108, x5 = 148;
		var x6 = 204, x7 = 281, x8 = 388, x9 = 534, x10 = 735;
		var x11 = 1012, x12 = 1393, x13 = 1918, x14 = 2641, x15 = 3637;
		var x16 = 5008, x17 = 6895, x18 = 9494, x19 = 13073;

		main = (\in * preLevel.dbamp);

		buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
		sc = Select.ar(busNumber-1, buses) * busLevel.dbamp;

		// --- build band edges from args, forcing strictly increasing order ---
		eps = 1.001; // tiny spacing to prevent equal/descending edges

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

		edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10,e11,e12,e13,e14,e15,e16,e17,e18,e19,e20];

		// --- split MAIN into 20 bands using the 21 edges ---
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

		// --- split SIDECHAIN into 20 matching bands ---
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
