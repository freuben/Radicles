(
desc: "play or loop buffer from sound file",
def: {arg rate=1 -> [0.1,10], trigger=1 -> [0,1, {|val| val.round(1)}], startPos=0 -> [0,1], mul=1 -> [0,2], loop=1 -> [0,1, {|val| val.round(1)}];
	RadPosition.kr(\position, \buffer, rate * BufRateScale.kr(\buffer), trigger, startPos, loop);
	PlayBuf.ar(\buffer.numChannels, \buffer, rate * BufRateScale.kr(\buffer), trigger, startPos.linlin(0,1,0, \buffer.numFrames), loop)*mul;}
)
