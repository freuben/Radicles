(
desc: "limiter with compander",
def: {arg mix = 1 -> [0,1], thresh= -1 -> [0,-53], ratio=10 -> [10, 100, \exp, {|val| val.round(1)}], attack=0.002 -> [0,0.1], release=0.002-> [0.002, 2], gain=0 -> [-10,40], outLevel=0 -> [-10, 1];
	var sig;
sig = Compander.ar(\in*gain.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*outLevel.dbamp;
	((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))
}
)
