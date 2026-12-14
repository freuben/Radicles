(
desc: "gendy3 with counterpoint",
def: {arg mix=0 -> [0,1], maxMul=1 -> [1, 8], ampdist=2 -> [0, 6, {|val| val.round(1)}], durDist=3 -> [0.0001, 8, \exp], adParam=1 -> [0.0001, 1, \exp], ddParam=1 -> [0.0001, 1, \exp], ampScale=0.5 -> [0,1], durScale=0.0 -> [0,1], kNum=40 -> [2, 50], transp=1 -> [0.1, 4], rate=1 -> [1/12, 10];
var freq, hasFreq, amp, minFreq, sig, latch1, latch2, latch3, maxDelay, in;
in = \in;
maxDelay=12;
#freq, hasFreq = Pitch.kr(in, minFreq: 20, ampThreshold: 0.0, median: 7);
latch1 = Latch.ar(freq, Impulse.kr(rate));
latch2 = DelayL.kr(Latch.ar(freq, Impulse.kr(rate)), maxDelay, 1/rate);
latch3 = (latch1.cpsmidi - (latch1.cpsmidi - latch2.cpsmidi)).midicps.min(20000).max(20);
amp = Amplitude.kr(in, 0.05, 0.05).lag(0.1);
minFreq = ((latch3 * transp).fold2(1000)).abs.max(20);
sig = Gendy1.ar(ampdist.max(0).min(6), durDist, adParam, ddParam, minFreq,(minFreq*maxMul).min(1000),ampScale,durScale,50,kNum)*amp;
((sig*mix.linlin(0,1,0,1))+(in*mix.linlin(0,1,1,0))) + (in)
}
)
