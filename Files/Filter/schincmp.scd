(
desc: "compressor with bus sidechain compander",
def: {arg mix = 1 -> [0,1], thresh= -12 -> [0,-53], ratio= 2 -> [1, 30, \exp, {|val| val.round(0.1)}], attack=0.001 -> [0,0.2], release=0.048-> [0.005, 5], preLevel=0 -> [-10,40], gain=0 -> [-20,50], input=1 -> [1,16,\lin, {|val| val.round(1)}], inLevel=0 -> [-10,40];
var sig;
	sig = Compander.ar(\in*preLevel.dbamp, SoundIn.ar(input-1).poll*inLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))
}
)
