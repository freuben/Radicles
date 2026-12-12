(
desc: "counterpoint pitch shifter",
def: {arg rate=1 -> [(1/12),10], pitchDispersion=0.0 -> [0.01,2.01, \exp, {|val| (val-0.01)}], timeDispersion=0.0001 -> [0.01,2.01, \exp, {|val| (val-0.01)}], lag=0.01 -> [0.01,15],
	windowSize=0.02 -> [0.01,3];
	var freq, hasFreq, latch1, latch2, latch3, input, maxDelay=12;
	input = \in;
	#freq, hasFreq = Pitch.kr(input);
	latch1 = Latch.ar(freq, Impulse.kr(rate));
	latch2 = DelayL.kr(Latch.ar(freq, Impulse.kr(rate)), maxDelay, 1/rate);
	latch3 = (latch1.cpsmidi - (latch1.cpsmidi - latch2.cpsmidi)).midicps.min(20000).max(20);
	PitchShift.ar(input, windowSize, (latch1/latch3).asArray[0].lag(lag), pitchDispersion,
 timeDispersion);
}
)
