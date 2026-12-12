(
desc: "compressor with bus sidechain compander",
def: {arg mix = 1 -> [0,1], thresh= -12 -> [0,-53], ratio= 2 -> [1, 30, \exp, {|val| val.round(0.1)}], attack=0.001 -> [0,0.2], release=0.048-> [0.005, 5], preLevel=0 -> [-10,40], gain=0 -> [-20,50], busNumber=1 -> [1,16,\lin, {|val| val.round(1)}], busLevel=0 -> [-10,40];
var sig, buses, selBus;
	buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
	selBus = Select.ar(busNumber-1, buses);
	sig = Compander.ar(\in*preLevel.dbamp, selBus*busLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))
}
)
