(
desc: "play buffer from sound file and pan2",
def: {arg rate=1 -> [0.1,10], trigger=1 -> [0,1, {|val| val.round(1)}], startPos=0 -> [0,1], mul=1 -> [0,2], pan=0 -> [-1,1], lagTime=0.1 -> [0,1];
	RadPosition.kr(\position, \buffer, rate * BufRateScale.kr(\buffer), trigger, startPos, 0);
	Pan2.ar(PlayBuf.ar(\buffer.numChannels, \buffer, rate * BufRateScale.kr(\buffer), trigger, startPos.linlin(0,1,0, \buffer.numFrames), 0)*mul, pan.lag(lagTime));}
)
