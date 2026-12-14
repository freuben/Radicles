(
desc: "sidechain bus multiband compressor",
def: { arg
	mix = 1 -> [0, 1],
	busNumber = 1 -> [1, 16, \lin, { |v| v.round(1) }],
	preLevel = 0 -> [-30, 30],
	inLevel = -inf -> [ -inf, 24, \db],
	outGain = 0 -> [-20, 50],
	xover1 = 160  -> [40,  2000, \exp, { |v| v.round(1) }],
	xover2 = 1100 -> [100, 12000, \exp, { |v| v.round(1) }],
	bypassL = 0 -> [0, 1, \lin, { |v| v.round(1) }],
	bypassM = 0 -> [0, 1, \lin, { |v| v.round(1) }],
	bypassH = 0 -> [0, 1, \lin, { |v| v.round(1) }],
	muteL = 0 -> [0, 1, \lin, { |v| v.round(1) }],
	muteM = 0 -> [0, 1, \lin, { |v| v.round(1) }],
	muteH = 0 -> [0, 1, \lin, { |v| v.round(1) }],
	threshL = -18 -> [0, -53],
	ratioL = 6 -> [1, 30, \exp, { |v| v.round(0.1) }],
	attackL = 0.0 -> [0, 0.2],
	releaseL = 0.08 -> [0.005, 5],
	gainL = 0 -> [-20, 50],
	threshM = -15 -> [0, -53],
	ratioM = 5 -> [1, 30, \exp, { |v| v.round(0.1) }],
	attackM = 0.0 -> [0, 0.2],
	releaseM = 0.08 -> [0.005, 5],
	gainM = 0 -> [-20, 50],
	threshH = -12 -> [0, -53],
	ratioH = 4 -> [1, 30, \exp, { |v| v.round(0.1) }],
	attackH = 0.0 -> [0, 0.2],
	releaseH = 0.08  -> [0.005, 5],
	gainH = 0 -> [-20, 50];
	
	var main, sc, low, mid, high, scLow, scMid, scHigh, compL, compM, compH,
	bandL, bandM, bandH, wet, dry, buses;
	
	main = (\in * preLevel.dbamp);
	
	buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
	sc = Select.ar(busNumber-1, buses) * inLevel.dbamp;
	
	low  = BLowPass4.ar(main, xover1);
	high = BHiPass4.ar(main, xover2);
	mid  = BLowPass4.ar(BHiPass4.ar(main, xover1), xover2);
	
	scLow  = BLowPass4.ar(sc, xover1);
	scHigh = BHiPass4.ar(sc, xover2);
	scMid  = BLowPass4.ar(BHiPass4.ar(sc, xover1), xover2);
	
	compL = Compander.ar(low,  scLow,  threshL.dbamp, 1, 1/ratioL, attackL, releaseL) * gainL.dbamp;
	compM = Compander.ar(mid,  scMid,  threshM.dbamp, 1, 1/ratioM, attackM, releaseM) * gainM.dbamp;
	compH = Compander.ar(high, scHigh, threshH.dbamp, 1, 1/ratioH, attackH, releaseH) * gainH.dbamp;
	
	bandL = SelectX.ar(bypassL, [compL, low]);
	bandM = SelectX.ar(bypassM, [compM, mid]);
	bandH = SelectX.ar(bypassH, [compH, high]);
	
	bandL = bandL * (1 - muteL);
	bandM = bandM * (1 - muteM);
	bandH = bandH * (1 - muteH);
	
	wet = (bandL + bandM + bandH) * outGain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}
)
