(
desc: "ring modulation 3",
def: {arg mix=0 -> [0,1], sinamp=0.5 -> [0,1], lagTime=0.1 -> [0,10], adjVol=0-> [-20,20];
var signal, freq, hasFreq, amp;
# freq, hasFreq = Pitch.kr(\in, ampThreshold: 0.0, median: 7);
amp = Amplitude.kr(\in, 0.05, 0.05);
signal = \in*SinOsc.ar(freq.lag(lagTime),0,sinamp*amp);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)));}
)
