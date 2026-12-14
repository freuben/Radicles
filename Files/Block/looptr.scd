(
desc: "play into a buffer with an impulse trigger",
def: {arg rate=1 -> [0.1,10], triggerRate=1 -> [0.1,10], startPos=0 -> [0,1], mul=1 -> [0,2];
	var trigger = Impulse.kr(triggerRate);
	RadPosition.kr(\position, \buffer, rate * BufRateScale.kr(\buffer), trigger, startPos, 1);
	PlayBuf.ar(\buffer.numChannels, \buffer, rate * BufRateScale.kr(\buffer), trigger,
 startPos.linlin(0,1,0, \buffer.numFrames), 1)*mul;}
)
