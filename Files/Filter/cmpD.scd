(
desc: "compressor with companderD",
def: {arg mix = 1 -> [0,1], thresh= -12 -> [0,-53], ratio= 2 -> [1, 30, \exp, {|val| val.round(0.1)}], attack=0.001 -> [0,0.2], release=0.048-> [0.005, 5], preLevel=0 -> [-10,40], gain=4 -> [-20,50];
var sig;
sig = CompanderD.ar(\in*preLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))
}
)
