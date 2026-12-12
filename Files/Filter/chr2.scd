(
desc: "chorus 2",
def: {arg mix=0 -> [0,1], depth=0.1 -> [0,2], predelay=0.08 -> [0,2], speed=0.05 -> [0.01, 10], ph_diff=0.5 -> [0, 6.2831], lagTime=0.1 -> [0,10];
var input, sig, modulators, numDelays;
numDelays = 24;
input = \in * numDelays.reciprocal;
modulators = Array.fill(numDelays, {arg i;
LFPar.kr(speed * rrand(0.94, 1.06), ph_diff * i, depth.lag(lagTime), predelay.lag(lagTime));});
sig = DelayC.ar(input, 7.0, modulators);
sig = sig.sum;
sig = sig * 3;
((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)))
}
)
