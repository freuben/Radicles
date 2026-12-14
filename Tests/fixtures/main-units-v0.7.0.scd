// What Main's old library files gave for each of its units in v0.7.0 (12 Dec
// 2026), before Main was converted to unit files (library files, piece 6):
// [type, name, the plain function from SynthFiles as text, the specs from
// SpecFiles as text, the description from DescriptionFiles or nil]. Made from
// those files by a script; read by the test main-units-read-back in
// cases/library-files.scd. Not to be edited: it is the record of before.
[
['block', 'test2', "{arg freq = 400 , amp = 0.4 , mul = 0.4 , harm = 3;
	Saw.ar(freq, amp);}", "[['freq', [200.0, 1000, 'exp'], {|val| val.round}], ['amp', [0, 1]], ['mul', [0, 0.5]], ['harm', [1, 10], {|val| val.round;}]]", "test synth"],
['block', 'test1', "{arg freq = 400 , amp = 0.4 , mul = 0.4
 , harm = 3;
SinOsc.ar(freq, 0, amp);
}", "[['freq', [200.0, 1000, 'exp'], {|val| val.round}], ['amp', [0, 1]], ['mul', [0, 0.5]], ['harm', [1, 10], {|val| val.round;}]]", "a test synth"],
['block', 'sine', "{arg freq=440 , phase=0 , mul=0.4 ; SinOsc.ar(freq,phase,mul)}", "[['freq', [20, 20000, 'exp']], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 1]]]", "a simple sine oscillator"],
['block', 'play', "{arg rate=1 , trigger=1 , startPos=0 , mul=1 ;
	RadPosition.kr(\\position, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos, 0);
	PlayBuf.ar(\\buffer.numChannels, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos.linlin(0,1,0, \\buffer.numFrames), 0)*mul;}", "[['rate', [0.1, 10]], ['trigger', [0, 1], {|val| val.round(1)}], ['startPos', [0, 1]], ['mul', [0, 2]]]", "play buffer from sound file"],
['block', 'loop', "{arg rate=1 , trigger=1 , startPos=0 , mul=1 ;
	RadPosition.kr(\\position, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos, 1);
	PlayBuf.ar(\\buffer.numChannels, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos.linlin(0,1,0, \\buffer.numFrames), 1)*mul;}", "[['rate', [0.1, 10]], ['trigger', [0, 1], {|val| val.round(1)}], ['startPos', [0, 1]], ['mul', [0, 2]]]", "loop buffer from sound file"],
['block', 'cue', "{arg loop=1 , mul=1 , rate=1 ;
	VDiskIn.ar(\\buffer.numChannels, \\buffer, rate * \\fileRate / SampleRate.ir, loop)*mul;}", "[['loop', [0, 1], {|val| val.round(1)}], ['mul', [0, 2]], ['rate', [0.1, 10]]]", "loop sound file from disk"],
['block', 'playpv', "{arg rate=1 , offset=0 , numFrames=0.6 , winType=0 , mul=1 ;
	var localbuf, chain;
	localbuf = LocalBuf.new(numFrames.linexp(0,1,32,32768), \\buffer.numChannels);
		chain = PV_PlayBuf(localbuf, \\buffer.bufnum, rate, offset.linlin(0,1,0, \\buffer.numFrames),
 0);
	IFFT(chain, winType)*mul}", "[['rate', [0.1, 10]], ['offset', [0, 1]], ['numFrames', [0, 1, 'lin', 0.1]], ['winType', [-1, 1], {|val| val.round(1)}], ['mul', [0, 2]]]", "play FFT buffer of sound file"],
['block', 'looppv', "{arg rate=1 , offset=0 , numFrames=0.6 , winType=0 , mul=1 ;
	var localbuf, chain;
	localbuf = LocalBuf.new(numFrames.linexp(0,1,32,32768), \\buffer.numChannels);
		chain = PV_PlayBuf(localbuf, \\buffer.bufnum, rate, offset.linlin(0,1,0, \\buffer.numFrames),
 1);
	IFFT(chain, winType)*mul}", "[['rate', [0.1, 10]], ['offset', [0, 1]], ['numFrames', [0, 1, 'lin', 0.1]], ['winType', [-1, 1], {|val| val.round(1)}], ['mul', [0, 2]]]", "loop FFT buffer of sound file"],
['block', 'playbuf', "{arg rate=1 , trigger=1 , startPos=0 , mul=1 , loop=1 ;
	RadPosition.kr(\\position, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos, loop);
	PlayBuf.ar(\\buffer.numChannels, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos.linlin(0,1,0, \\buffer.numFrames), loop)*mul;}", "[['rate', [0.1, 10]], ['trigger', [0, 1], {|val| val.round(1)}], ['startPos', [0, 1]], ['mul', [0, 2]], ['loop', [0, 1], {|val| val.round(1)}]]", "play or loop buffer from sound file"],
['block', 'rec', "{arg recLevel=1 , preLevel=0 , fade=0.01 ;
	var sig;
	sig = \\in;
		sig = sig * Env.linen(fade,  (\\duration-(fade*2)), fade, 1, 'sin').kr;
	RecordBuf.ar(sig, \\buffer.bufnum, 0, recLevel, preLevel, loop: 0); }", "[['recLevel', [0, 2]], ['preLevel', [0, 2]], ['fade', [0, 0.1]]]", "record into a buffer"],
['block', 'recpv', "{arg numChannels=1 , numFrames=0.6 , hop=0.5 , winType=0 , offset=0 , run=1 , loop=0 , mul=1 , fade=0.01 ;
	var sig, localbuf, chain;
	sig = \\in;
	sig = sig * Env.linen(fade,  (\\duration-(fade*2)), fade, 1, 'sin').kr;
	localbuf = LocalBuf(numFrames.linexp(0,1,32,32768), numChannels);
	chain = FFT(localbuf, sig, hop/2, winType);
	chain = PV_RecordBuf(chain, \\buffer.bufnum, offset.linlin(0,1,0, \\buffer.numFrames), run, loop, hop, winType)*mul}", "[['numChannels', [1, 10], {|val| val.round(1)}], ['numFrames', [0, 1, 'lin', 0.1]], ['hop', [0, 1]], ['winType', [-1, 1], {|val| val.round(1)}], ['offset', [0, 1]], ['run', [0, 1], {|val| val.round(1)}], ['loop', [0, 1], {|val| val.round(1)}], ['mul', [0, 2]], ['fade', [0, 0.1]]]", "record into a FFT phase vocoder buffer"],
['block', 'recloop', "{arg recLevel=1 , preLevel=0 , fade=0.01 ;
	var sig;
	sig = \\in;
	sig = sig * Env.asr(fade, 1, fade, 'sin').kr;
	RecordBuf.ar(sig, \\buffer.bufnum, 0, recLevel, preLevel, loop: 1); }", "[['recLevel', [0, 2]], ['preLevel', [0, 2]], ['fade', [0, 0.1]]]", "record in a loop into a buffer"],
['block', 'looptr', "{arg rate=1 , triggerRate=1 , startPos=0 , mul=1 ;
	var trigger = Impulse.kr(triggerRate);
	RadPosition.kr(\\position, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos, 1);
	PlayBuf.ar(\\buffer.numChannels, \\buffer, rate * BufRateScale.kr(\\buffer), trigger,
 startPos.linlin(0,1,0, \\buffer.numFrames), 1)*mul;}", "[['rate', [0.1, 10]], ['triggerRate', [0.1, 10]], ['startPos', [0, 1]], ['mul', [0, 2]]]", "play into a buffer with an impulse trigger"],
['block', 'osc1', "{arg freq=400 , phase=0 , mul=0.5 ; Osc.ar(\\buffer, freq, phase, mul)}", "[['freq', [20, 20000, 'exp']], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 2]]]", "wavetable lookup oscillator"],
['block', 'shaperSine', "{arg freq=440 , phase=0 , mul=0.5 ;
	Shaper.ar(\\buffer, SinOsc.ar(freq, phase, mul), 0.5)}", "[['freq', [20, 20000, 'exp']], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 2]]]", "wave shaper on sine oscillator"],
['block', 'vosc', "{arg bufoffset=0 , freq=440 , phase=0 , mul=0.5 ;
		var buffer, bufnum;
	buffer = \\buffer;
	bufnum = buffer[0].bufnum;
	VOsc.ar(bufoffset+MouseX.kr(bufnum, bufnum+buffer.size-1), freq, phase, mul)}", "[['bufoffset', [0, 10]], ['freq', [20, 20000, 'exp']], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 2]]]", "wavetable oscillator sweep across wavetalbes with mouse"],
['block', 'loopAll', "{arg rate=1 , trigger=1 , startPos=0 , mul=1 ;
	var buffer, play;
	buffer = \\buffer;
	play = buffer.collect{|item|
		PlayBuf.ar(item.numChannels, item, rate * BufRateScale.kr(item), trigger, startPos.linlin(0,1,0, item.numFrames), 1)*mul;};
	play.sum/play.size;
}", "[['rate', [0.1, 10]], ['trigger', [0, 1], {|val| val.round(1)}], ['startPos', [0, 1]], ['mul', [0, 2]]]", "loop all buffers from sound files"],
['block', 'audioin', "{arg bus=1 , mul= 1 ;
	SoundIn.ar((bus.round(1)-1).max(0), mul);}", "[['bus', [1, 8]], ['mul', [0, 4]]]", "sound in from selected audio device"],
['block', 'grainbuf', "{arg rate=1 , freq= 1 , dur = 0.1 , startPos=0 , interp=1 , pan= 0 ;
	var buffer;
	buffer = \\buffer;
	BufGrain.ar(Impulse.kr(freq), dur, \\buffer, rate, startPos, interp); 	
	/*GrainBuf.ar(buffer.numChannels, Impulse.kr(freq), dur, buffer[0], rate, startPos, interp, pan); 	*/
}", "[['rate', [0.1, 10]], ['freq', [0.5, 50]], ['dur', [0.0001, 0.1], {|val|val.round(0.0001)}], ['startPos', [0, 1]], ['interp', [0, 4], {|val| val.round(1)}], ['pan', [-1, 1]]]", "granulates a given buffer with impulse"],
['block', 'grainfm', "{arg freq= 1 , dur = 0.1 , carfreq= 440 , modFreq=200 , index= 1 , pan = 0 ;
	GrainFM.ar(1, Impulse.kr(freq), dur, carfreq, modFreq, index, pan); 	
}", "[['freq', [0.5, 50]], ['dur', [0.0001, 0.1], {|val| val.round(0.0001)}], ['carfreq', [20, 20000, 'exp']], ['modFreq', [1, 1000, 'exp']], ['index', [0.1, 10]], ['pan', [-1, 1]]]", "FM granulator with impulse as trigger"],
['block', 'formletfun', "{arg my= 1000 ;
	var amp;
    amp = LFPulse.kr(0.5,0,0.5);
        Formlet.ar(Dust.ar(12,[0.05,0.05]) * amp, my * exprand(0.5,2.0), 0.005, 0.1);
}", "[['my', [400, 3200]]]", "fun formlet synth from SC examples"],
['block', 'sinenv', "{arg trig = 1 , freq=440 , phase=0 , mul=0.4 , attack=0.01 , decay = 0.3 , sustain= 0.5 , release = 1 , octMul=1 ;
	var cps;
	cps = Latch.ar(freq*octMul, trig);
	SinOsc.ar(cps,phase,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 2]], ['attack', [0.0001, 0.5]], ['decay', [0.001, 0.4]], ['sustain', [0.1, 1]], ['release', [0.01, 3]], ['octMul', [0.25, 4]]]", "a simple sine oscillator with adsr envelope and s&h"],
['block', 'blipenv', "{arg trig = 1 , freq=440 , numharm=0 , mul=0.4 , attack=0.01 , decay = 0.3 , sustain= 0.5 , release = 1 ; 
	Blip.ar(freq,numharm,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['numharm', [0, 200]], ['mul', [0, 1]], ['attack', [0.0001, 0.5]], ['decay', [0.001, 0.4]], ['sustain', [0.1, 1]], ['release', [0.01, 3]]]", "a band limited impulse oscillator with adsr envelope"],
['block', 'blipdissenv', "{arg trig = 1 , freq=440 , diss=0 , mul=0.4 , attack=0.01 , decay = 0.3 , sustain= 0.5 , release = 1 ; 
	Blip.ar(freq,(diss.sqrt)*200,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['diss', [0, 1]], ['mul', [0, 1]], ['attack', [0.0001, 0.5]], ['decay', [0.001, 0.4]], ['sustain', [0.1, 1]], ['release', [0.01, 3]]]", "a band limited impulse oscillator (dissonance) with adsr envelope"],
['block', 'sinekey', "{arg key=0 , oct=1 , phase=0 , mul=0.4 , lag = 0.01 => [0,0.1]; 
	var chord;
	chord = Select.kr(key, [
		([60, 64, 67]+0).midicps*oct,
		([60, 64, 67]+1).midicps*oct,
		([60, 64, 67]+2).midicps*oct,
		([60, 64, 67]+3).midicps*oct,
		([60, 64, 67]+4).midicps*oct,
		([60, 64, 67]+5).midicps*oct,
		([60, 64, 67]+6).midicps*oct,
		([60, 64, 67]+7).midicps*oct,
		([60, 64, 67]+8).midicps*oct,
		([60, 64, 67]+9).midicps*oct,
		([60, 64, 67]+10).midicps*oct,
		([60, 64, 67]+11).midicps*oct,
		([60, 63, 67]+0).midicps*oct,
		([60, 63, 67]+1).midicps*oct,
		([60, 63, 67]+2).midicps*oct,
		([60, 63, 67]+3).midicps*oct,
		([60, 63, 67]+4).midicps*oct,
		([60, 63, 67]+5).midicps*oct,
		([60, 63, 67]+6).midicps*oct,
		([60, 63, 67]+7).midicps*oct,
		([60, 63, 67]+8).midicps*oct,
		([60, 63, 67]+9).midicps*oct,
		([60, 63, 67]+10).midicps*oct,
		([60, 63, 67]+11).midicps*oct,
	]);	
	Mix.ar(SinOsc.ar([chord[0].lag(lag), chord[1].lag(lag), chord[2].(lag)],phase,mul/3));
	}", "[['key', [0, 23], {|val| val.round(1)}], ['oct', [0.25, 4]], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 1]], ['lag', [0, 23], {|val| val.round(1)}]]", "a triad of sine oscillators for chords"],
['block', 'sinekey2', "{arg key=0 , oct=1 , phase=0 , mul=0.4 , lag = 0.01 => [0,0.1], inv1=0 , inv2=0 , inv3=0 ; 
	var chord;
	chord = Select.kr(key, [
		([60+inv1, 64+inv2, 67+inv3]+0).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+1).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+2).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+3).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+4).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+5).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+6).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+7).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+8).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+9).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+10).midicps*oct,
		([60+inv1, 64+inv2, 67+inv3]+11).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+0).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+1).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+2).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+3).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+4).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+5).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+6).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+7).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+8).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+9).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+10).midicps*oct,
		([60+inv1, 63+inv2, 67+inv3]+11).midicps*oct,
	]);	
	Mix.ar(SinOsc.ar([chord[0].lag(lag), chord[1].lag(lag), chord[2].(lag)],phase,mul/3));
	}", "[['key', [0, 23], {|val| val.round(1)}], ['oct', [0.25, 4]], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 1]], ['lag', [-24, 24], {|val| val.round(12)}], ['inv1', [-24, 24], {|val| val.round(12)}], ['inv2', [-24, 24], {|val| val.round(12)}], ['inv3', [0, 23], {|val| val.round(1)}]]", "a triad of sine oscillators for chords"],
['block', 'karplus', "{arg trig = 1 , freq=440 , decayTime = 2.0 , att = 0 , dec = 0.001 ;
    var burstEnv, signalOut, delayTime;
    delayTime = freq.min(2000).reciprocal;
	delayTime = Latch.ar(delayTime, trig);
    burstEnv = EnvGen.kr(Env.perc(att, dec), trig);
	signalOut = CombL.ar(PinkNoise.ar(burstEnv), 0.1, delayTime, decayTime)}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['decayTime', [0.2, 4]], ['att', [0, 0.01]], ['dec', [0, 0.1]]]", "karplus strong algorithm: physical model of a string"],
['block', 'sinenv2', "{arg trig = 1 , freq=440 , phase=0 , mul=0.4 , attack=0.01 , decay = 0.3 , sustain= 0.5 , release = 1 ; 
	var cps;
	cps = Latch.ar(freq, trig);
	SinOsc.ar(cps,phase,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['phase', [-6.2831853071796, 6.2831853071796]], ['mul', [0, 2]], ['attack', [0.0001, 0.5]], ['decay', [0.001, 0.4]], ['sustain', [0.1, 1]], ['release', [0.01, 3]]]", "a simple sine oscillator with adsr envelope"],
['block', 'sawenv', "{arg trig = 1 , freq=440 , mul=0.4 , attack=0.01 , decay = 0.3 , sustain= 0.5 , release = 1 , octMul=1 ; 
	var cps;
	cps = Latch.ar(freq*octMul, trig);
	Saw.ar(cps,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['mul', [0, 2]], ['attack', [0.0001, 0.5]], ['decay', [0.001, 0.4]], ['sustain', [0.1, 1]], ['release', [0.01, 3]], ['octMul', [0.25, 4]]]", "a simple saw oscillator with adsr envelope and s&h"],
['block', 'squarenv', "{arg trig = 1 , freq=440 , width=0.5 , mul=0.4 , attack=0.01 , decay = 0.3 , sustain= 0.5 , release = 1 , octMul=1 ;
	var cps;
	cps = Latch.ar(freq*octMul, trig);
	Pulse.ar(cps,width,mul) * EnvGen.kr(Env.adsr(attack, decay, sustain, release), trig);
}", "[['trig', [0, 1], {|val| val.round(1)}], ['freq', [20, 20000, 'exp']], ['width', [0, 1]], ['mul', [0, 2]], ['attack', [0.0001, 0.5]], ['decay', [0.001, 0.4]], ['sustain', [0.1, 1]], ['release', [0.01, 3]], ['octMul', [0.25, 4]]]", "a simple square wave oscillator with adsr envelope and s&h"],
['block', 'noise', "{arg mul=0.5;
	WhiteNoise.ar(mul);
}", "[['mul', [0, 1]]]", "white noise"],
['block', 'blip', "{arg freq=10 , mul=0.5, freq2 = 1200 ;
	Decay.ar(Impulse.ar(freq), 0.25, LFCub.ar(freq2, 0, 0.1)) *mul;
}", "[['freq', [0.1, 30]], ['mul', [0, 1]], ['freq2', [200, 2000, 'exp']]]", "test signal with impulse and decay"],
['block', 'audioins', "{arg bus=1 , mul= 1 ;
	[SoundIn.ar((bus.round(1)-1).max(0), mul), 
	SoundIn.ar((bus.round(1)).max(0), mul)]
	;}", "[['bus', [1, 8]], ['mul', [0, 4]]]", "sound in from selected audio device plus next bus (stereo)"],
['block', 'audioin2', "{arg bus=1 , mul= 1 , pan=0 , lagTime=0.1 ;
	Pan2.ar(SoundIn.ar((bus.round(1)-1).max(0)), pan.lag(lagTime))*mul;
}", "[['bus', [1, 8]], ['mul', [0, 4]], ['pan', [-1, 1]], ['lagTime', [0, 1]]]", "sound in from selected audio device and pan2"],
['block', 'play2', "{arg rate=1 , trigger=1 , startPos=0 , mul=1 , pan=0 , lagTime=0.1 ;
	RadPosition.kr(\\position, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos, 0);
	Pan2.ar(PlayBuf.ar(\\buffer.numChannels, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos.linlin(0,1,0, \\buffer.numFrames), 0)*mul, pan.lag(lagTime));}", "[['rate', [0.1, 10]], ['trigger', [0, 1], {|val| val.round(1)}], ['startPos', [0, 1]], ['mul', [0, 2]], ['pan', [-1, 1]], ['lagTime', [0, 1]]]", "play buffer from sound file and pan2"],
['block', 'loop2', "{arg rate=1 , trigger=1 , startPos=0 , mul=1 , pan=0 , lagTime=0.1 ;
	RadPosition.kr(\\position, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos, 1);
	Pan2.ar(PlayBuf.ar(\\buffer.numChannels, \\buffer, rate * BufRateScale.kr(\\buffer), trigger, startPos.linlin(0,1,0, \\buffer.numFrames), 1)*mul, pan.lag(lagTime));}", "[['rate', [0.1, 10]], ['trigger', [0, 1], {|val| val.round(1)}], ['startPos', [0, 1]], ['mul', [0, 2]], ['pan', [-1, 1]], ['lagTime', [0, 1]]]", "loop buffer from sound file and pan2"],
['block', 'impulse', "{arg freq = 0.125 , amp = 1 , mul = 1 ;
Pan2.ar(Decay.ar(Impulse.ar(freq), 0.2, WhiteNoise.ar(amp), 0), 0)*mul;
}", "[['freq', [0.1, 10, 'exp'], {|val|
 val.round}], ['amp', [0, 1]], ['mul', [0, 1]]]", "Impulse"],
['block', 'grainfm2', "{arg freq= 1 , dur = 0.1 , carfreq= 440 , modFreq=200 , index= 1 , pan = 0 ;
	GrainFM.ar(2, Impulse.kr(freq), dur, carfreq, modFreq, index, pan);
}", "[['freq', [0.5, 50]], ['dur', [0.0001, 0.1], {|val| val.round(0.0001)}], ['carfreq', [20, 20000, 'exp']], ['modFreq', [1, 1000, 'exp']], ['index', [0.1, 10]], ['pan', [-1, 1]]]", "FM granulator with impulse as trigger"],
['filter', 'pch', "{arg pitchRatio=1.0 , pitchDispertion=0.0 , timeDispersion=0.0001
 , winSize=0.02
 ;
		PitchShift.ar(\\in, winSize, pitchRatio, pitchDispertion, timeDispersion);
 }", "[['pitchRatio', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchDispertion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['winSize', [0.01, 3]]]", "simple pitch shift"],
['filter', 'pch2', "{arg centerpitch=440 , pitchDispertion=0.0 ,
	timeDispersion=0.0 , lag=0.1 , winSize=0.1 ;
	var freq, hasFreq;
	# freq, hasFreq = Pitch.kr(Ndef.ar(\\bus1), ampThreshold: 0.0, median: 7);
	PitchShift.ar(\\in, winSize, (freq[0]/centerpitch).lag(lag), pitchDispertion, timeDispersion) }", "[['centerpitch', [50, 2000, 'exp']], ['pitchDispertion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['lag', [0, 10]], ['winSize', [0.01, 3]]]", "pitch shifter with pitch follower"],
['filter', 'pch3', "{arg centerpitch=440 , bus=1 , adjvol=4 ,
	pitchDispertion=0.0 ,
	timeDispersion=0.0001 , lag=0.1 , winSize=0.02 ;
	var freq, hasFreq, input, amp;
	input = SoundIn.ar((bus.round(1) - 1).max(0));
	amp = Amplitude.kr(input, 0.05, 0.05);
	# freq, hasFreq = Pitch.kr(input, ampThreshold: 0.0, median: 7);
	PitchShift.ar(\\in, winSize, (freq/centerpitch).lag(lag), pitchDispertion, timeDispersion)*(amp*adjvol) }", "[['centerpitch', [50, 2000, 'exp']], ['bus', [1, 8], {|val| val.round(1)}], ['adjvol', [0, 10]], ['pitchDispertion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['lag', [0, 10]], ['winSize', [0.01, 3]]]", nil],
['filter', 'pch4', "{arg pitchRatio=1.0 , amp=1 ,
	pitchDispertion=0.0 ,
	timeDispersion=0.0001 , winSize=0.02 , transp=1 ;
	PitchShift.ar(\\in, winSize, (pitchRatio*transp), pitchDispertion, timeDispersion)*amp }", "[['pitchRatio', [-12, 12], {|val| val.round(0.4).midiratio }], ['amp', [0, 2]], ['pitchDispertion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['winSize', [0.01, 3]], ['transp', [0.25, 4, 'exp']]]", "pitchshifter with transposition"],
['filter', 'harm', "{arg pitchRatio1=1.0 , pitchRatio2=1.0 ,
	pitchRatio3=1.0 , pitchRatio4=1.0 ,
	vol1=1.0 , vol2=1.0 , vol3=1.0 , vol4=1.0 ,
	pitchDispertion1=0.0 , pitchDispertion2=0.0 ,
	pitchDispertion3=0.0 , pitchDispertion4=0.0 ,
	timeDispersion1=0.0001 , timeDispersion2=0.0001 ,
	timeDispersion3=0.0001 , timeDispersion4=0.0001 ,
	lag1=0.1 , lag2=0.1 , lag3=0.1 , lag4=0.1 ,
	winSize1=0.02 , winSize2=0.02 , winSize3=0.02 , winSize4=0.02 ;
	var signal, pitch1, pitch2, pitch3, pitch4, input;
	input = \\in;
	pitch1 = PitchShift.ar(input, winSize1, (pitchRatio1).lag(lag1), pitchDispertion1, timeDispersion1) * vol1.lag(lag1);
	pitch2 = PitchShift.ar(input, winSize2, (pitchRatio2).lag(lag2), pitchDispertion2, timeDispersion2) * vol2.lag(lag2);
	pitch3 = PitchShift.ar(input, winSize3, (pitchRatio3).lag(lag3), pitchDispertion3, timeDispersion3) * vol3.lag(lag3);
	pitch4 = PitchShift.ar(input, winSize4, (pitchRatio4).lag(lag4), pitchDispertion4, timeDispersion4) * vol4.lag(lag4);
	signal = pitch1 + pitch2 + pitch3 + pitch4;
	signal = signal/4;
	signal;
}", "[['pitchRatio1', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchRatio2', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchRatio3', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchRatio4', [-12, 12], {|val| val.round(0.4).midiratio }], ['vol1', [0, 2]], ['vol2', [0, 2]], ['vol3', [0, 2]], ['vol4', [0, 2]], ['pitchDispertion1', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['pitchDispertion2', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['pitchDispertion3', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['pitchDispertion4', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion1', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion2', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion3', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion4', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['lag1', [0, 10]], ['lag2', [0, 10]], ['lag3', [0, 10]], ['lag4', [0, 10]], ['winSize1', [0.01, 3]], ['winSize2', [0.01, 3]], ['winSize3', [0.01, 3]], ['winSize4', [0.01, 3]]]", nil],
['filter', 'harm2', "{arg lag=5.0 , pitchDispertion=0.0 ,
	timeDispersion=0.0001 , winSize=0.02 ,
	pitchRatio1=1.0 , pitchRatio2=1.0 ,
	pitchRatio3=1.0 , pitchRatio4=1.0 ,
	vol1=1.0 , vol2=1.0 , vol3=1.0 , vol4=1.0 ;
	var signal, pitch1, pitch2, pitch3, pitch4, input;
	input = \\in;
	pitch1 = PitchShift.ar(input, winSize, pitchRatio1.lag(lag), pitchDispertion, timeDispersion) * vol1.lag(lag);
	pitch2 = PitchShift.ar(input, winSize, pitchRatio2.lag(lag), pitchDispertion, timeDispersion) * vol2.lag(lag);
	pitch3 = PitchShift.ar(input, winSize, pitchRatio3.lag(lag), pitchDispertion, timeDispersion) * vol3.lag(lag);
	pitch4 = PitchShift.ar(input, winSize, pitchRatio4.lag(lag), pitchDispertion, timeDispersion) * vol4.lag(lag);
	signal = pitch1 + pitch2 + pitch3 + pitch4;
	signal = signal/4;
	signal;
}", "[['lag', [0, 15]], ['pitchDispertion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['winSize', [0.01, 3]], ['pitchRatio1', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchRatio2', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchRatio3', [-12, 12], {|val| val.round(0.4).midiratio }], ['pitchRatio4', [-12, 12], {|val| val.round(0.4).midiratio }], ['vol1', [0, 2]], ['vol2', [0, 2]], ['vol3', [0, 2]], ['vol4', [0, 2]]]", nil],
['filter', 'ctp', "{arg rate=1 , pitchDispersion=0.0 , timeDispersion=0.0001 , lag=0.01 ,
	windowSize=0.02 ;
	var freq, hasFreq, latch1, latch2, latch3, input, maxDelay=12;
	input = \\in;
	#freq, hasFreq = Pitch.kr(input);
	latch1 = Latch.ar(freq, Impulse.kr(rate));
	latch2 = DelayL.kr(Latch.ar(freq, Impulse.kr(rate)), maxDelay, 1/rate);
	latch3 = (latch1.cpsmidi - (latch1.cpsmidi - latch2.cpsmidi)).midicps.min(20000).max(20);
	PitchShift.ar(input, windowSize, (latch1/latch3).asArray[0].lag(lag), pitchDispersion,
 timeDispersion);
}", "[['rate', [0.083333333333333, 10]], ['pitchDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['lag', [0.01, 15]], ['windowSize', [0.01, 3]]]", "counterpoint pitch shifter"],
['filter', 'cbg', "{arg decayTime=0.5 , freq=10 , lag=5.0 ;
	CombL.ar(\\in * (LFNoise0.ar(freq.lag(lag)) > 0), 0.2, 0.2, decayTime);}", "[['decayTime', [0.0, 10]], ['freq', [1.0, 1000, 'exp']], ['lag', [0.01, 15]]]", "comb filter controlled with noise"],
['filter', 'lpf', "{arg freq=20000 , lag=0.1 ; LPF.ar(\\in, freq.lag(lag));}", "[['freq', [10, 20000, 'exp']], ['lag', [0, 30]]]", "low pass filter with lag"],
['filter', 'convrev1', "{arg mix=1.0 ;
	var input, output;
	input = \\in * Line.kr(0,1,0.1);
	output = \\convrev;
	(output*mix.max(0).min(1)) + (input*mix.linlin(0,1,1,0));
}", "[['mix', [0, 1]]]", "very simple convolution reverb"],
['filter', 'gdy1', "{arg mix=0 , maxMul=1 , ampdist=2 , durDist=3 , adParam=1 , ddParam=1 , ampScale=0.5 , durScale=0.0 , kNum=40 , transp=1 ; 
	var freq, hasFreq, amp, minFreq, sig, in;
	in = \\in;
#freq, hasFreq = Pitch.kr(in, minFreq: 20, ampThreshold: 0.0, median: 7);
amp = Amplitude.kr(in, 0.05, 0.05).lag(0.1);
minFreq = ((freq[0] * transp).fold2(1000)).abs.max(20);
sig = Gendy1.ar(ampdist.max(0).min(6), durDist, adParam, ddParam, minFreq,(minFreq*maxMul).min(1000),ampScale,durScale,50,kNum)*amp;
((sig*mix.linlin(0,1,0,1))+(in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['maxMul', [1, 8]], ['ampdist', [0, 6], {|val| val.round(1)}], ['durDist', [0.0001, 8, 'exp']], ['adParam', [0.0001, 1, 'exp']], ['ddParam', [0.0001, 1, 'exp']], ['ampScale', [0, 1]], ['durScale', [0, 1]], ['kNum', [2, 50]], ['transp', [0.1, 4]]]", "gendy1"],
['filter', 'cct1', "{arg mix=0 , match=0.3 , lffreq=0.1 , sinadd = 300 ;
var concat, control;
control= SinOsc.ar(0.5)*Saw.ar(SinOsc.kr(LFNoise0.kr(lffreq,3,4.5),0,50,sinadd));
concat= Concat2.ar(control,\\in,4.0,4.0,4.0,match,0,0.5,1.0,0.5,0.0);
((concat*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['match', [0, 0.5]], ['lffreq', [0.01, 1.0]], ['sinadd', [50, 2000, 'exp']]]", "concat2 with regular rhythm"],
['filter', 'fds1', "{arg mix=0 , alpha= -0.001 , adjVol=0 ; 
var kernel, kernel2, signal, signal2, signal3, freq, hasFreq;
signal = \\in;
#freq, hasFreq = Pitch.kr(signal);
kernel= WeaklyNonlinear.ar(signal,0,1,1,freq*2,0,0,alpha,3,0,0);
kernel2= WeaklyNonlinear2.ar(signal,0,1,1,freq*2,0,0,alpha,3,0,0);
signal2 = Convolution.ar(kernel+signal,kernel2, 2048, 0.0005) * EnvGen.kr(Env.asr(0.01, 1.0, 0.01), Amplitude.kr(signal));
signal3 = Limiter.ar(signal2);
	adjVol * ((signal3*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));}", "[['mix', [0, 1]], ['alpha', [-0.1, 0.1], {|val| val.round(0.001)}], ['adjVol', [-20, 20]]]", "federico's conv weakly"],
['filter', 'fds2', "{arg mix=0 , num=64 , adjVol=0;
var kernel, signal, signal2, signal3, in;
in = \\in;
kernel = LPCError.ar(in, in.linlin(-1,1,num,1));
signal = Convolution.ar(in,kernel, 2048);
signal2 = LPCError.ar(signal, in.linlin(-1,1,1,num));
signal3 = ((signal2+(in.clip2(0.05)*0.05))).clip2(1.0);
adjVol.dbamp * ((signal3*mix.linlin(0,1,0,1))+(in*mix.linlin(0,1,1,0)));}", "[['mix', [0, 1]], ['num', [64, 1]], ['adjVol', [-20, 20]]]", "federico's conv weakly lpc error"],
['filter', 'mga', "{arg thresh=0, adjVol=1;
var chain, frameSize=2048, input;
	input = \\in;
chain = FFT(LocalBuf(frameSize, input.numChannels), input);
chain = PV_MagAbove(chain, thresh); 
(adjVol * IFFT(chain));}", "[['thresh', [0.01, 50.01, 'exp'], {|val| val-0.01}], ['adjVol', [0, 4]]]", "fft magnitude above threshold"],
['filter', 'mrk1', "{arg mix=0 , rec=1 , time=2 ;
	var sig, table;
	table=2;
	sig = MarkovSynth.ar(\\in, rec, time, table);
	((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))}", "[['mix', [0, 1]], ['rec', [0, 1], {|val| val.round(1)}], ['time', [0.1, 4]]]", "markov synth 1"],
['filter', 'chr1', "{arg mix=0 , depth=0.1 , predelay=0.08 , speed=0.05 , ph_diff=0.5 , lagTime=0.1 ;
var input, sig, modulators, numDelays;
numDelays = 12;
input = \\in * numDelays.reciprocal;
modulators = Array.fill(numDelays, {arg i;
LFPar.kr(speed * rrand(0.94, 1.06), ph_diff * i, depth.lag(lagTime), predelay.lag(lagTime));}); 
sig = DelayC.ar(input, 2.0, modulators);
sig = sig.sum;
sig = sig * 3;
((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['depth', [0, 2]], ['predelay', [0, 2]], ['speed', [0.01, 10]], ['ph_diff', [0, 6.2831]], ['lagTime', [0, 10]]]", "chorus 1"],
['filter', 'dl2', "{arg mul=1, freq=0.25, lag=0.1, decayTime=0, lag2=1; CombL.ar(\\in,12,LFNoise1.kr(freq.lag(lag), 1*(mul.lag(lag2)/2), 0+(mul.lag(lag2)/2)).lag(lag),decayTime)}", "[['mul', [0, 12]], ['freq', [0.25, 20.0, 'exp']], ['lag', [0.01, 15]], ['decayTime', [0, 24]], ['lag2', [0.01, 15]]]", "delay with decay (linear) with noisy delaytime"],
['filter', 'sclip', "{arg vol=0 ;
	(\\in*vol.dbamp).softclip;
 }", "[['vol', [-inf, 6, 'db', 0, -inf, \" dB\"]]]", "simple softclip distortion"],
['filter', 'pch5', "{arg pitchRatio=1.0 , pitchDispertion=0.0 , timeDispersion=0.0001
 , winSize=0.02
 ;
	PitchShift.ar(\\in, winSize, pitchRatio, pitchDispertion, timeDispersion)*SinOsc.ar(440);
}", "[['pitchRatio', [-6, 6], {|val| val.round(0.4).midiratio }], ['pitchDispertion', [0.01, 2.01, 'exp'], {|val| (val-0.01)}], ['timeDispersion', [0.01, 1.01, 'exp'], {|val| (val-0.01)}], ['winSize', [0.01, 2]]]", "pitch shifter with ring mod"],
['filter', 'hpf', "{arg freq=20000 , lag=0.1 ; HPF.ar(\\in, freq.lag(lag));}", "[['freq', [10, 20000, 'exp']], ['lag', [0, 30]]]", "high pass filter with lag"],
['filter', 'eq8', "{arg freq1=30 , freq2=80 , freq3=200 , freq4=500 , freq5=1200 , freq6=3500 , freq7=10000 , freq8=17000 , gain1=0 , gain2=0 , gain3=0 , gain4=0 , gain5=0 , gain6=0 , gain7=0 , gain8=0 , q1=0.71 , q2=1.10 , q3=0.98 , q4=0.71 , q5=0.71 , q6=0.71 , q7=0.71 , q8=0.71 , on1=0 , on2=1 , on3=1 , on4=1 , on5=1 , on6=1 , on7=1 , on8=0 , lag=0.5, masterGain=0 , lagOn=0.1 ;
	var signal;
	signal = (on1.linlin(0,1,1,0).lag(lagOn)*\\in) + (on1.lag(lagOn)*BHiPass.ar(\\in,freq1.lag(lag),1/q1.lag(lag), gain1.dbamp.lag(lag);));
	signal = (on2.linlin(0,1,1,0).lag(lagOn)*signal) + (on2.lag(lagOn)*BLowShelf.ar(signal,freq2.lag(lag),1/(q2).lag(lag),gain2.dbamp.lag(lag)));
	signal = (on3.linlin(0,1,1,0).lag(lagOn)*signal) + (on3.lag(lagOn)*BPeakEQ.ar(signal,freq3.lag(lag),1/(q3).lag(lag),gain3.dbamp.lag(lag)));
	signal = (on4.linlin(0,1,1,0).lag(lagOn)*signal) + (on4.lag(lagOn)*BPeakEQ.ar(signal,freq4.lag(lag),1/(q4).lag(lag),gain4.dbamp.lag(lag)));
	signal = (on5.linlin(0,1,1,0).lag(lagOn)*signal) + (on5.lag(lagOn)*BPeakEQ.ar(signal,freq5.lag(lag),1/(q5).lag(lag),gain5.dbamp.lag(lag)));
	signal = (on6.linlin(0,1,1,0).lag(lagOn)*signal) + (on6.lag(lagOn)*BPeakEQ.ar(signal,freq6.lag(lag),1/(q6).lag(lag),gain6.dbamp.lag(lag)));
	signal = (on7.linlin(0,1,1,0).lag(lagOn)*signal) + (on7.lag(lagOn)*BHiShelf.ar(signal,freq7.lag(lag),1/(q7).lag(lag),gain7.dbamp.lag(lag)));
	signal = (on8.linlin(0,1,1,0).lag(lagOn)*signal) + (on8.lag(lagOn)*BLowPass.ar(signal,freq8.lag(lag),1/q8.lag(lag), gain8.dbamp.lag(lag)));
	signal * masterGain.dbamp;
}", "[['freq1', [20, 20000, 'exp']], ['freq2', [20, 20000, 'exp']], ['freq3', [20, 20000, 'exp']], ['freq4', [20, 20000, 'exp']], ['freq5', [20, 20000, 'exp']], ['freq6', [20, 20000, 'exp']], ['freq7', [20, 20000, 'exp']], ['freq8', [20, 20000, 'exp']], ['gain1', [-24, 24]], ['gain2', [-24, 24]], ['gain3', [-24, 24]], ['gain4', [-24, 24]], ['gain5', [-24, 24]], ['gain6', [-24, 24]], ['gain7', [-24, 24]], ['gain8', [-24, 24]], ['q1', [0.1, 10, 'exp']], ['q2', [0.1, 2, 'exp']], ['q3', [0.1, 100, 'exp']], ['q4', [0.1, 100, 'exp']], ['q5', [0.1, 100, 'exp']], ['q6', [0.1, 100, 'exp']], ['q7', [0.1, 2, 'exp']], ['q8', [0.1, 10, 'exp']], ['on1', [0, 1, 'lin', 1, 0]], ['on2', [0, 1, 'lin', 1, 0]], ['on3', [0, 1, 'lin', 1, 0]], ['on4', [0, 1, 'lin', 1, 0]], ['on5', [0, 1, 'lin', 1, 0]], ['on6', [0, 1, 'lin', 1, 0]], ['on7', [0, 1, 'lin', 1, 0]], ['on8', [0, 1, 'lin', 1, 0]], ['lag', [0, 10]], ['masterGain', [-inf, 6, 'db', 0, -inf, \" dB\"]], ['lagOn', [0, 10]]]", "8 channel B equalizer (SOS)"],
['filter', 'ds1', "{arg drive=1, adjVol=1, lag=0.1; var lagdr; lagdr = drive.lag(lag);((\\in*lagdr).distort * (lagdr.sqrt/lagdr))*adjVol}", "[['drive', [1, 200]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}], ['lag', [0.01, 15]]]", "distort: basic digital distrotion"],
['filter', 'ds2', "{arg drive=1, adjVol=1, lag=0.1; var lagdr; lagdr = drive.lag(lag);((\\in*lagdr).softclip * (lagdr.sqrt/lagdr))*adjVol}", "[['drive', [1, 200]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}], ['lag', [0.01, 15]]]", "softclip: basic digital distrotion"],
['filter', 'ds3', "{arg drive=1, adjVol=1, lag=0.1; var lagdr; lagdr = drive.lag(lag);((\\in*lagdr).clip2 * (lagdr.sqrt/lagdr))*adjVol}", "[['drive', [1, 200]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}], ['lag', [0.01, 15]]]", "clip2: basic digital distrotion"],
['filter', 'ds4', "{arg drive=1, adjVol=1, lag=0.1; var lagdr; lagdr = drive.lag(lag);((\\in*lagdr).fold2(1) * (lagdr.sqrt/lagdr))*adjVol}", "[['drive', [1, 200]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}], ['lag', [0.01, 15]]]", "fold2: basic digital distrotion"],
['filter', 'ds5', "{arg drive=1, adjVol=1, lag=0.1; var lagdr; lagdr = drive.lag(lag);((\\in*lagdr).wrap2(1) * (lagdr.sqrt/lagdr))*adjVol}", "[['drive', [1, 200]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}], ['lag', [0.01, 15]]]", "wrap2: basic digital distrotion"],
['filter', 'fvrb', "{arg mix=0, room=0, damp=0.0, lag=0.0, adjVol=1; 
	FreeVerb.ar(\\in, mix.lag(lag), room.lag(lag), damp.lag(lag))*adjVol}", "[['mix', [0, 1]], ['room', [0, 1]], ['damp', [0, 1]], ['lag', [0, 15]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "Digital Reverb: FreeVerb"],
['filter', 'fvrb2', "{arg mix=0, room=0, damp=0.0, lag=0.0, adjVol=1; 
	var sig;
	sig = \\in;
	FreeVerb2.ar(sig[0], sig[1], mix.lag(lag), room.lag(lag), damp.lag(lag))*adjVol}", "[['mix', [0, 1]], ['room', [0, 1]], ['damp', [0, 1]], ['lag', [0, 15]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "A 2-channel Digital Reverb : FreeVerb2"],
['filter', 'gvrb1', "{arg mix=0.5, adjVol=1; 
	var drysig, wetsig;
	drysig = \\in;
	wetsig= GVerb.ar(\\in, 5, 0.6, 0.62, 0.48, 15, -6, -11, -13,300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}", "[['mix', [0, 1]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "A 2-channel Digital Reverb : GVerb - bathroom setting"],
['filter', 'gvrb2', "{arg mix=0.5, adjVol=1; 
	var drysig, wetsig;
	drysig = \\in;
	wetsig= GVerb.ar(\\in, 16, 1.24, 0.1, 0.95, 15, -3, -15, -17, 300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}", "[['mix', [0, 1]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "A 2-channel Digital Reverb : GVerb - livingroom setting"],
['filter', 'gvrb3', "{arg mix=0.5, adjVol=1; 
	var drysig, wetsig;
	drysig = \\in;
	wetsig= GVerb.ar(\\in, 80, 4.85, 0.41, 0.19, 15, -3, -9, -11, 300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}", "[['mix', [0, 1]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "A 2-channel Digital Reverb : GVerb - church setting"],
['filter', 'gvrb4', "{arg mix=0.5, adjVol=1; 
	var drysig, wetsig;
	drysig = \\in;
	wetsig= GVerb.ar(\\in, 243, 1, 0.1, 0.19, 15, -3, -9, -11, 300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}", "[['mix', [0, 1]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "A 2-channel Digital Reverb : GVerb - cathedral setting"],
['filter', 'gvrb5', "{arg mix=0.5, adjVol=1; 
	var drysig, wetsig;
	drysig = \\in;
	wetsig= GVerb.ar(\\in, 300, 103, 0.43, 0.51, 15, -5, -26, -20, 300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}", "[['mix', [0, 1]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "A 2-channel Digital Reverb : GVerb - canyon setting"],
['filter', 'amp', "{arg bus=1, adjVol=1, lag=0.1; (\\in*Amplitude.kr(SoundIn.ar((bus-1).round(1))).lag(lag))*adjVol
}", "[['bus', [1, 8], {|val| val.round(1)}], ['adjVol', [1, 30], {|val| val.round(0.01)-0.01}], ['lag', [0, 10]]]", "Amplitude Env Follower"],
['filter', 'dl1', "{arg delayTime=0, decayTime=1; CombL.ar(\\in, 12, delayTime, decayTime)}", "[['delayTime', [0, 12]], ['decayTime', [0, 24]]]", "delay with decay (linear)"],
['filter', 'cvt1', "{arg mix=0, track=1, frameSize=1024 , adjVol=1; 
	var signal, input;
	signal = Select.ar(track-1, [Ndef(\\track1).ar, Ndef(\\track2).ar, Ndef(\\track3).ar, Ndef(\\track4).ar, Ndef(\\track5).ar, Ndef(\\track6).ar, Ndef(\\track7).ar, Ndef(\\track8).ar]);
	input = \\in;
	(Convolution.ar(input,signal, (2 ** frameSize.clip(512, 8192).log2.round),adjVol*0.15)*mix)
		+(input*mix.linlin(0,1,1,0))}", "[['mix', [0, 1]], ['track', [1, 8], {|val| val.round(1)}], ['frameSize', [512, 8192, 'exp'], {|val| 2 ** val.log2.round }], ['adjVol', [0, 5], {|val| val.round(0.01)-0.01}]]", "Simple Convolution with track (of 8) in kernel"],
['filter', 'cvt2', "{arg mix=0, track=1, frameSize=1024 , adjVol=1; 
	var signal, input;
	signal = Select.ar(track-1, [Ndef(\\track1).ar, Ndef(\\track2).ar, Ndef(\\track3).ar, Ndef(\\track4).ar, Ndef(\\track5).ar, Ndef(\\track6).ar, Ndef(\\track7).ar, Ndef(\\track8).ar]);
	input = \\in;
	(Convolution.ar(signal,input, (2 ** frameSize.clip(512, 8192).log2.round),adjVol*0.15)*mix)
		+(input*mix.linlin(0,1,1,0))}", "[['mix', [0, 1]], ['track', [1, 8], {|val| val.round(1)}], ['frameSize', [512, 8192, 'exp'], {|val| 2 ** val.log2.round }], ['adjVol', [0, 5], {|val| val.round(0.01)-0.01}]]", "Simple Convolution with track (of 8) in input"],
['filter', 'cvi1', "{arg mix=0, soundin=1, frameSize=1024 , adjVol=1; 
	var signal, input;
	signal = SoundIn.ar((soundin+1).round(1));
	input = \\in;
	(Convolution.ar(input,signal,(2 ** frameSize.clip(512, 8192).log2.round),adjVol*0.15)*mix)
	+(input*mix.linlin(0,1,1,0))}", "[['mix', [0, 1]], ['soundin', [1, 8], {|val| val.round(1)}], ['frameSize', [512, 8192, 'exp'], {|val| 2 ** val.log2.round }], ['adjVol', [1, 30], {|val| val.round(0.01)-0.01}]]", "Simple Convolution with SoundIn as kernel"],
['filter', 'cvi2', "{arg mix=0, soundin=1, frameSize=1024 , adjVol=1; 
	var signal, input;
	signal = SoundIn.ar((soundin+1).round(1));
	input = \\in;
	(Convolution.ar(signal, input, (2 ** frameSize.clip(512, 8192).log2.round),adjVol*0.15)*mix)
	+(input*mix.linlin(0,1,1,0))}", "[['mix', [0, 1]], ['soundin', [1, 8], {|val| val.round(1)}], ['frameSize', [512, 8192, 'exp'], {|val| 2 ** val.log2.round }], ['adjVol', [1, 30], {|val| val.round(0.01)-0.01}]]", "Simple Convolution with SoundIn as input"],
['filter', 'mmi', "{arg mix=0, soundin=1, adjVol=1; 
var input, inA, chainA, chainB, chain, frameSize=2048;
	input = \\in;
	inA = SoundIn.ar((soundin-1).round(1));
chainA = FFT(LocalBuf(frameSize), input);
chainB = FFT(LocalBuf(frameSize), inA);
chain = PV_MagMul(chainA, chainB);
Mix.new(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}", "[['mix', [0, 1]], ['soundin', [1, 8], {|val| val.round(1)}], ['adjVol', [1, 4]]]", "MagMul with bus (multiplies the magnitudes from two spectra)"],
['filter', 'mmt', "{arg mix=0, track=1, adjVol=1; 
var input, inA, chainA, chainB, chain, frameSize=2048;
	input = \\in;
	inA = Select.ar(track-1, [Ndef(\\track1).ar, Ndef(\\track2).ar, Ndef(\\track3).ar, Ndef(\\track4).ar, Ndef(\\track5).ar, Ndef(\\track6).ar, Ndef(\\track7).ar, Ndef(\\track8).ar]);
chainA = FFT(LocalBuf(frameSize, input.numChannels), input);
chainB = FFT(LocalBuf(frameSize, inA.numChannels), inA);
chain = PV_MagMul(chainA, chainB);
(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}", "[['mix', [0, 1]], ['track', [1, 8], {|val| val.round(1)}], ['adjVol', [0, 5], {|val| val.round(0.01)-0.01}]]", "MagMul with bus (multiplies the magnitudes from two spectra)"],
['filter', 'frz1', "{arg freeze=0, adjVol=1;
var chain, input, frameSize=2048;
	input = \\in;
chain = FFT(LocalBuf(frameSize, input.numChannels), input);
chain = PV_MagFreeze(chain, freeze); 
	(adjVol * IFFT(chain));}", "[['freeze', [0, 1], {|val| val.round(1)}], ['adjVol', [1, 4]]]", "fft spectrum freeze"],
['filter', 'frz2', "{arg thresh=1, adjVol=1, lagTime=0.1;
var freeze, chain, input, frameSize=2048;
	input = \\in;
	chain = FFT(LocalBuf(frameSize, input.numChannels), input);
	freeze = Onsets.kr(chain, thresh).lag(lagTime);
	chain = PV_MagFreeze(chain, freeze); 
	(adjVol * IFFT(chain));}", "[['thresh', [0, 2]], ['adjVol', [1, 4]], ['lagTime', [0, 0.4]]]", "fft spectrum freeze with onset"],
['filter', 'srt', "{arg mix=0, adjVol=1;
	var chain, origmagsphases, magsphases, input;
	input = \\in;
	chain = FFT(LocalBuf(1024, input.numChannels), input);
	origmagsphases = UnpackFFT(chain, 1024, 0, 250).clump(2).flop;
	magsphases = [origmagsphases[0][30..] ++ origmagsphases[0][..30], origmagsphases[1][30..] ++ origmagsphases[1][..30]];
	magsphases = magsphases.size.switch(
		1, {magsphases ++ origmagsphases[1]},
		2, {magsphases},
		{[magsphases, origmagsphases[1]]}
	);
	magsphases = magsphases.flop.flatten;
	chain = PackFFT(chain, 1024, magsphases, 0, 250, 0);
	(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}", "[['mix', [0, 1]], ['adjVol', [0, 4]]]", "spectrum rotate"],
['filter', 'sdf', "{arg mix=0, adjVol=1;
	var chain, origmagsphases, magsphases, input;
	input = \\in;
	chain = FFT(LocalBuf(1024, input.numChannels), input);
	origmagsphases = UnpackFFT(chain, 1024, 0, 250).clump(2).flop;
	magsphases = [origmagsphases[0].differentiate, origmagsphases[1].differentiate];
	magsphases = magsphases.size.switch(
		1, {magsphases ++ origmagsphases[1]},
		2, {magsphases},
		{[magsphases, origmagsphases[1]]}
	);
	magsphases = magsphases.flop.flatten;
	chain = PackFFT(chain, 1024, magsphases, 0, 250, 0);
	(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}", "[['mix', [0, 1]], ['adjVol', [0, 4]]]", "spectrum differentiate"],
['filter', 'srv', "{arg mix=0, adjVol=1;
	var chain, origmagsphases, magsphases, input;
	input = \\in;
	chain = FFT(LocalBuf(1024, input.numChannels), input);
	origmagsphases = UnpackFFT(chain, 1024, 0, 250).clump(2).flop;
	magsphases = [origmagsphases[0].reverse, origmagsphases[1].reverse];
	magsphases = magsphases.size.switch(
		1, {magsphases ++ origmagsphases[1]},
		2, {magsphases},
		{[magsphases, origmagsphases[1]]}
	);
	magsphases = magsphases.flop.flatten;
	chain = PackFFT(chain, 1024, magsphases, 0, 250, 0);
	(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}", "[['mix', [0, 1]], ['adjVol', [0, 4]]]", "spectrum reverse"],
['filter', 'ssq', "{arg mix=0, adjVol=1;
	var chain, magsphases, input;
	input = \\in;
	chain = FFT(LocalBuf(1024, input.numChannels), input);
	magsphases = UnpackFFT(chain, 1024);
	magsphases = magsphases.collect(_.sqrt);
	chain = PackFFT(chain, 1024, magsphases);
	(adjVol * ((IFFT(chain)*mix.linlin(0,1,0,1))+(input*mix.linlin(0,1,1,0))));
}", "[['mix', [0, 1]], ['adjVol', [0, 4]]]", "spectrum square root"],
['filter', 'gate', "{arg gates=1, adjVol=1; 
	Gate.ar(\\in, gates.round(1))*adjVol}", "[['gates', [0, 1], {|val| val.round}], ['adjVol', [0, 10]]]", "gate with no envelope"],
['filter', 'gain', "{arg gain=0; 
	(\\in*gain.dbamp)}", "[['gain', [-inf, 24, 'db', 0, -inf, \"dB\"]]]", "more gain"],
['filter', 'lmt', "{arg mix = 1 , thresh= -1 , ratio=10 , attack=0.002 , release=0.002, gain=0 , outLevel=0 ; 
	var sig;
sig = Compander.ar(\\in*gain.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*outLevel.dbamp;
	((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['thresh', [0, -53]], ['ratio', [10, 100, 'exp'], {|val| val.round(1)}], ['attack', [0, 0.1]], ['release', [0.002, 2]], ['gain', [-10, 40]], ['outLevel', [-10, 1]]]", "limiter with compander"],
['filter', 'cmp', "{arg mix = 1 , thresh= -12 , ratio= 2 , attack=0.001 , release=0.048, preLevel=0 , gain=4 ; 
var sig;
sig = Compander.ar(\\in*preLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], {|val| val.round(0.1)}], ['attack', [0, 0.2]], ['release', [0.005, 5]], ['preLevel', [-10, 40]], ['gain', [-20, 50]]]", "compressor with compander"],
['filter', 'lpc1', "{arg mix=0 , num=64 , adjVol=0 ;
var signal;
signal = LPCError.ar(\\in, num);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));}", "[['mix', [0, 1]], ['num', [64, 1]], ['adjVol', [-20, 20]]]", "lpc error"],
['filter', 'rm1', "{arg mix=0 , freq=493.8833 , sinamp=0.5 , lagTime=10 , adjVol=0; 
var signal;
	signal = \\in*SinOsc.ar(freq.lag(lagTime),0,sinamp);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));}", "[['mix', [0, 1]], ['freq', [20, 20000, 'exp']], ['sinamp', [0, 1]], ['lagTime', [0, 10]], ['adjVol', [-20, 20]]]", "ring modulation 1"],
['filter', 'rm2', "{arg mix=0 , sinamp=0.5 , lagTime=0.1 , adjVol=0; 
	var signal, freq, hasFreq; 
# freq, hasFreq = Pitch.kr(\\in, ampThreshold: 0.0, median: 7);
signal = \\in*SinOsc.ar(freq.lag(lagTime),0,sinamp);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));}", "[['mix', [0, 1]], ['sinamp', [0, 1]], ['lagTime', [0, 10]], ['adjVol', [-20, 20]]]", "ring modulation 2"],
['filter', 'rm3', "{arg mix=0 , sinamp=0.5 , lagTime=0.1 , adjVol=0;
var signal, freq, hasFreq, amp; 
# freq, hasFreq = Pitch.kr(\\in, ampThreshold: 0.0, median: 7);
amp = Amplitude.kr(\\in, 0.05, 0.05);
signal = \\in*SinOsc.ar(freq.lag(lagTime),0,sinamp*amp);
adjVol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));}", "[['mix', [0, 1]], ['sinamp', [0, 1]], ['lagTime', [0, 10]], ['adjVol', [-20, 20]]]", "ring modulation 3"],
['filter', 'bpf', "{arg freq=600 , q=30 , vol=0 , mix=1 , lagTime=40 ; 
var signal; 
signal = BPF.ar(\\in, freq, q.lag(lagTime))*q.lag(lagTime).linlin(0.01,30,10,1);
vol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));}", "[['freq', [20, 20000, 'exp']], ['q', [0.01, 30.0]], ['vol', [-53, 0]], ['mix', [0, 1]], ['lagTime', [0, 10]]]", "band pass filter"],
['filter', 'chr2', "{arg mix=0 , depth=0.1 , predelay=0.08 , speed=0.05 , ph_diff=0.5 , lagTime=0.1 ;
var input, sig, modulators, numDelays;
numDelays = 24;
input = \\in * numDelays.reciprocal;
modulators = Array.fill(numDelays, {arg i;
LFPar.kr(speed * rrand(0.94, 1.06), ph_diff * i, depth.lag(lagTime), predelay.lag(lagTime));}); 
sig = DelayC.ar(input, 7.0, modulators);
sig = sig.sum;
sig = sig * 3;
((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['depth', [0, 2]], ['predelay', [0, 2]], ['speed', [0.01, 10]], ['ph_diff', [0, 6.2831]], ['lagTime', [0, 10]]]", "chorus 2"],
['filter', 'cut1', "{arg freq=3 , decayTime=0.025 ; 
	var trig;
	trig = Decay.kr(Impulse.kr(freq), decayTime);
	Gate.ar(\\in, trig)}", "[['freq', [0.01, 100, 'exp']], ['decayTime', [0.0001, 0.1, 'exp']]]", "cut 1"],
['filter', 'cut2', "{arg freq=3 , decayTime=0.025 ; 
	var trig;
	trig = Decay.kr(Dust.kr(freq), decayTime);
	Gate.ar(\\in, trig)}", "[['freq', [0.01, 100, 'exp']], ['decayTime', [0.0001, 0.1, 'exp']]]", "cut 2"],
['filter', 'cut3', "{arg freq=3 , decayTime=0.025 ,
	minFreq=0.1 , maxFreq=10 ; 
	var trig;
	trig = Decay.kr(Impulse.kr(LFNoise1.kr(freq).linlin(-1,1,minFreq,maxFreq)), decayTime);
	Gate.ar(\\in, trig)}", "[['freq', [0.01, 100, 'exp']], ['decayTime', [0.0001, 0.1, 'exp']], ['minFreq', [0.01, 10, 'exp']], ['maxFreq', [10.01, 50, 'exp']]]", "cut 3"],
['filter', 'gdy2', "{arg mix=0 , maxMul=1 , ampdist=2 , durDist=3 , adParam=1 , ddParam=1 , ampScale=0.5 , durScale=0.0 , kNum=40 , transp=1 , rate=1 ; 
	var freq, hasFreq, amp, minFreq, sig, latch1, latch2, latch3, maxDelay, in;
	maxDelay=12;
	in = \\in;
#freq, hasFreq = Pitch.kr(in, minFreq: 20, ampThreshold: 0.0, median: 7);
latch1 = Latch.ar(freq, Impulse.kr(rate));
latch2 = DelayL.kr(Latch.ar(freq, Impulse.kr(rate)), maxDelay, 1/rate);
latch3 = (latch1.cpsmidi - (latch1.cpsmidi - latch2.cpsmidi)).midicps.min(20000).max(20);
amp = Amplitude.kr(in, 0.05, 0.05).lag(0.1);
minFreq = ((latch3 * transp).fold2(1000)).abs.max(20);
sig = Gendy1.ar(ampdist.max(0).min(6), durDist, adParam, ddParam, minFreq,(minFreq*maxMul).min(1000),ampScale,durScale,50,kNum)*amp;
((sig*mix.linlin(0,1,0,1))+(in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['maxMul', [1, 8]], ['ampdist', [0, 6], {|val| val.round(1)}], ['durDist', [0.0001, 8, 'exp']], ['adParam', [0.0001, 1, 'exp']], ['ddParam', [0.0001, 1, 'exp']], ['ampScale', [0, 1]], ['durScale', [0, 1]], ['kNum', [2, 50]], ['transp', [0.1, 4]], ['rate', [0.083333333333333, 10]]]", "gendy2 with counterpoint"],
['filter', 'cct2', "{arg match=0.05 , gendur=0.01 , freeze=0 , zcr=1 , genfreq=400 , genamp= 0.02 ; 
var concat, control, amp;
control= Mix(Gendy3.ar(3,5,1.0,1.0,(Array.fill(5,{LFNoise0.kr(1.3.rand,1,2)})*genfreq), genamp, gendur, 5, mul:0.1));
amp=Amplitude.ar(control);
concat= Concat2.ar(control,\\in,1.0,1.0,1.0,match,freeze,zcr,0.0,1.0,1.0);
10*concat*amp}", "[['match', [0, 0.1]], ['gendur', [0.001, 0.016]], ['freeze', [0, 1], {|val| val.round(1)}], ['zcr', [0, 1]], ['genfreq', [100, 3780, 'exp']], ['genamp', [0.01, 0.05]]]", "concat2 with gendy control"],
['filter', 'cct3', "{arg match=0.5, zcr=0.5 , lffreq=0.1 , sinadd=50 ;
var concat, control;
control= Saw.ar(SinOsc.kr(LFNoise0.kr(lffreq,3,4.5),0,10,sinadd));
concat= Concat2.ar(control,\\in,2.0,2.0,2.0,match,0,zcr,1.0,0.5);
concat;
}", "[['match', [0, 0.1]], ['zcr', [0, 1]], ['lffreq', [0.01, 1.0]], ['sinadd', [12, 100]]]", "concat3 with regular rhythm"],
['filter', 'mrk2', "{arg mix=0 , rec=1 , time=2 ;
	var sig, table;
	table=10;
	sig = MarkovSynth.ar(\\in, rec, time, table);
	((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))}", "[['mix', [0, 1]], ['rec', [0, 1], {|val| val.round(1)}], ['time', [0.1, 4]]]", "markov synth 2"],
['filter', 'mrk3', "{arg mix=0 , rec=1 , time=5 ;
	var sig, table;
	table=3;
	sig = MarkovSynth.ar(\\in, rec, time, table);
	((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))}", "[['mix', [0, 1]], ['rec', [0, 1], {|val| val.round(1)}], ['time', [4, 20]]]", "markov synth 3"],
['filter', 'gdy3', "{arg mix=0 , maxMul=1 , ampdist=2 , durDist=3 , adParam=1 , ddParam=1 , ampScale=0.5 , durScale=0.0 , kNum=40 , transp=1 , rate=1 ; 
var freq, hasFreq, amp, minFreq, sig, latch1, latch2, latch3, maxDelay, in;
in = \\in;
maxDelay=12;
#freq, hasFreq = Pitch.kr(in, minFreq: 20, ampThreshold: 0.0, median: 7);
latch1 = Latch.ar(freq, Impulse.kr(rate));
latch2 = DelayL.kr(Latch.ar(freq, Impulse.kr(rate)), maxDelay, 1/rate);
latch3 = (latch1.cpsmidi - (latch1.cpsmidi - latch2.cpsmidi)).midicps.min(20000).max(20);
amp = Amplitude.kr(in, 0.05, 0.05).lag(0.1);
minFreq = ((latch3 * transp).fold2(1000)).abs.max(20);
sig = Gendy1.ar(ampdist.max(0).min(6), durDist, adParam, ddParam, minFreq,(minFreq*maxMul).min(1000),ampScale,durScale,50,kNum)*amp;
((sig*mix.linlin(0,1,0,1))+(in*mix.linlin(0,1,1,0))) + (in)
}", "[['mix', [0, 1]], ['maxMul', [1, 8]], ['ampdist', [0, 6], {|val| val.round(1)}], ['durDist', [0.0001, 8, 'exp']], ['adParam', [0.0001, 1, 'exp']], ['ddParam', [0.0001, 1, 'exp']], ['ampScale', [0, 1]], ['durScale', [0, 1]], ['kNum', [2, 50]], ['transp', [0.1, 4]], ['rate', [0.083333333333333, 10]]]", "gendy3 with counterpoint"],
['filter', 'limiter', "{arg mix = 1 , level= 1 ;
	var sig;
	sig = Limiter.ar(\\in, level);
	((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));
}", "[['mix', [0, 1]], ['level', [0, 1]]]", "Basic limiter"],
['filter', 'limiterst', "{arg mix = 1 , level= 1 ;
	var sig;
	sig = Limiter.ar(\\in, level);
	sig = ((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)));
}", "[['mix', [0, 1]], ['level', [0, 1]]]", "Basic limiter"],
['filter', 'volgate', "{arg thresh = 0.006, 
	time = 1.152, amp = 1;
	var input, trig;
	input = \\in;
	trig = (input.abs > thresh);
	SelectX.ar(trig.lag(time), [DC.ar(0), input]) * amp;
}", "[['thresh', [0, 1.0]], ['time', [0.01, 2]], ['amp', [0.1, 2]]]", "Volume gate"],
['filter', 'noisegate', "{arg thresh = 0.006, 
	atk = 0.01, rel = 0.1 , amp = 1;
	var input;
	input = \\in;
	Compander.ar(input, input, thresh, 10, 1, atk, rel) * amp;
}", "[['thresh', [0, 1.0]], ['atk', [0, 0.5]], ['rel', [0.01, 2]], ['amp', [0.1, 2]]]", "Noise gate"],
['filter', 'echo', "{arg delayTime=0.08, mix=0.5, 
	adjVol=1; 
	var drysig, wetsig;
	drysig = \\in;
	wetsig = CombL.ar(\\in, 12, delayTime, 0);
	((drysig * mix.linlin(0,1,1,0)) + (wetsig * mix))*adjVol;
}", "[['delayTime', [0.08, 0.2]], ['mix', [0, 1]], ['adjVol', [0.2, 2.0], {|val| val.round(0.01)-0.01}]]", "slap echo"],
['filter', 'convrevbfenc2_10in', "{arg mix=1.0 ,
	pan1_1=0 , pan2_1=0 , elev1=0 ,
	pan1_2=0 , pan2_2=0 , elev2=0 ,
	pan1_3=0 , pan2_3=0 , elev3=0 ,
	pan1_4=0 , pan2_4=0 , elev4=0 ,
	pan1_5=0 , pan2_5=0 , elev5=0 ,
	pan1_6=0 , pan2_6=0 , elev6=0 ,
	pan1_7=0 , pan2_7=0 , elev7=0 ,
	pan1_8=0 , pan2_8=0 , elev8=0 ,
	pan1_9=0 , pan2_9=0 , elev9=0 ,
	pan1_10=0 , pan2_10=0 , elev10=0 ,
	wComp=0 ;
	var input, output, dryoutput, elevation, spksDeg, sig;
	var w1,x1,y1,z1,w2,x2,y2,z2,w3,x3,y3,z3,w4,x4,y4,z4,w5,x5,y5,z5;
	var w6,x6,y6,z6,w7,x7,y7,z7,w8,x8,y8,z8,w9,x9,y9,z9,w10,x10,y10,z10;
	var lag=0.1;
	sig = \\in * Line.kr(0,1,0.1);
	#w1,x1,y1,z1 = BFEncode2.ar(sig[0], pan1_1.lag(lag),
		pan2_1.lag(lag), elev1.degrad.lag(lag));
	#w2,x2,y2,z2 = BFEncode2.ar(sig[1], pan1_2.lag(lag), pan2_2.lag(lag),
		elev2.degrad.lag(lag));
	#w3,x3,y3,z3 = BFEncode2.ar(sig[2], pan1_3.lag(lag), pan2_3.lag(lag),
		elev3.degrad.lag(lag));
	#w4,x4,y4,z4 = BFEncode2.ar(sig[3], pan1_4.lag(lag), pan2_4.lag(lag),
		elev4.degrad.lag(lag));
	#w5,x5,y5,z5 = BFEncode2.ar(sig[4], pan1_5.lag(lag), pan2_5.lag(lag),
		elev5.degrad.lag(lag));
	#w6,x6,y6,z6 = BFEncode2.ar(sig[5], pan1_6.lag(lag), pan2_6.lag(lag),
		elev6.degrad.lag(lag));
	#w7,x7,y7,z7 = BFEncode2.ar(sig[6], pan1_7.lag(lag), pan2_7.lag(lag),
		elev7.degrad.lag(lag));
	#w8,x8,y8,z8 = BFEncode2.ar(sig[7], pan1_8.lag(lag), pan2_8.lag(lag),
		elev8.degrad.lag(lag));
	#w9,x9,y9,z9 = BFEncode2.ar(sig[8], pan1_8.lag(lag), pan2_8.lag(lag),
		elev8.degrad.lag(lag));
	#w10,x10,y10,z10 = BFEncode2.ar(sig[9], pan1_8.lag(lag), pan2_8.lag(lag),
		elev8.degrad.lag(lag));
input = [(w1+w2+w3+w4+w5+w6+w7+w8+w9+w10), (x1+x2+x3+x4+x5+x6+x7+x8+x9+x10),
		(y1+y2+y3+y4+y5+y6+y7+y8+y9+y10), (z1+z2+z3+z4+z5+z6+z7+z8+z9+z10)];
output = \\convrev;
spksDeg = ~speakDeg.degrad;
elevation = ~elev;
	dryoutput = BFDecode1.ar(input[0], input[1], input[2], input[3], spksDeg, elevation.degrad);
	output = BFDecode1.ar(output[0], output[1], output[2], output[3], spksDeg, elevation.degrad);
	(output*mix.max(0).min(1)) + (dryoutput*mix.linlin(0,1,1,0));
}", "[['mix', [0, 1]], ['pan1_1', [-1, 1]], ['pan2_1', [-1, 1]], ['elev1', [-90, 90]], ['pan1_2', [-1, 1]], ['pan2_2', [-1, 1]], ['elev2', [-90, 90]], ['pan1_3', [-1, 1]], ['pan2_3', [-1, 1]], ['elev3', [-90, 90]], ['pan1_4', [-1, 1]], ['pan2_4', [-1, 1]], ['elev4', [-90, 90]], ['pan1_5', [-1, 1]], ['pan2_5', [-1, 1]], ['elev5', [-90, 90]], ['pan1_6', [-1, 1]], ['pan2_6', [-1, 1]], ['elev6', [-90, 90]], ['pan1_7', [-1, 1]], ['pan2_7', [-1, 1]], ['elev7', [-90, 90]], ['pan1_8', [-1, 1]], ['pan2_8', [-1, 1]], ['elev8', [-90, 90]], ['pan1_9', [-1, 1]], ['pan2_9', [-1, 1]], ['elev9', [-90, 90]], ['pan1_10', [-1, 1]], ['pan2_10', [-1, 1]], ['elev10', [-90, 90]], ['wComp', [0, 1]]]", "convolution reverb with 10 inputs to bformat for x speakers"],
['filter', 'convrevbfenc1_10in', "{arg mix=1.0 ,
	azi1=0 , elev1=0 , rho1=0 ,
	azi2=0 , elev2=0 , rho2=0 ,
	azi3=0 , elev3=0 , rho3=0 ,
	azi4=0 , elev4=0 , rho4=0 ,
	azi5=0 , elev5=0 , rho5=0 ,
	azi6=0 , elev6=0 , rho6=0 ,
	azi7=0 , elev7=0 , rho7=0 ,
	azi8=0 , elev8=0 , rho8=0 ,
	azi9=0 , elev9=0 , rho9=0 ,
	azi10=0 , elev10=0 , rho10=0 ;
	var input, output, dryoutput, elevation, spksDeg, sig;
	var w1,x1,y1,z1,w2,x2,y2,z2,w3,x3,y3,z3,w4,x4,y4,z4,w5,x5,y5,z5;
	var w6,x6,y6,z6,w7,x7,y7,z7,w8,x8,y8,z8,w9,x9,y9,z9,w10,x10,y10,z10;
	var lag=0.1;
	sig = \\in * Line.kr(0,1,0.1);
	#w1,x1,y1,z1 = BFEncode1.ar(sig[0], azi1.degrad.lag(lag), elev1.degrad.lag(lag),
		rho1.lag(lag));
	#w2,x2,y2,z2 = BFEncode1.ar(sig[1], azi2.degrad.lag(lag), elev2.degrad.lag(lag),
		rho2.lag(lag));
	#w3,x3,y3,z3 = BFEncode1.ar(sig[2], azi3.degrad.lag(lag), elev3.degrad.lag(lag),
		rho3.lag(lag));
	#w4,x4,y4,z4 = BFEncode1.ar(sig[3], azi4.degrad.lag(lag), elev4.degrad.lag(lag),
		rho4.lag(lag));
	#w5,x5,y5,z5 = BFEncode1.ar(sig[4], azi5.degrad.lag(lag), elev5.degrad.lag(lag),
		rho5.lag(lag));
	#w6,x6,y6,z6 = BFEncode1.ar(sig[5], azi6.degrad.lag(lag), elev6.degrad.lag(lag),
		rho6.lag(lag));
	#w7,x7,y7,z7 = BFEncode1.ar(sig[6], azi7.degrad.lag(lag), elev7.degrad.lag(lag),
		rho7.lag(lag));
	#w8,x8,y8,z8 = BFEncode1.ar(sig[7], azi8.degrad.lag(lag), elev8.degrad.lag(lag),
		rho8.lag(lag));
	#w9,x9,y9,z9 = BFEncode1.ar(sig[8], azi9.degrad.lag(lag), elev9.degrad.lag(lag),
		rho9.lag(lag));
	#w10,x10,y10,z10 = BFEncode1.ar(sig[9], azi10.degrad.lag(lag), elev10.degrad.lag(lag),
		rho10.lag(lag));
input = [(w1+w2+w3+w4+w5+w6+w7+w8+w9+w10), (x1+x2+x3+x4+x5+x6+x7+x8+x9+x10),
		(y1+y2+y3+y4+y5+y6+y7+y8+y9+y10), (z1+z2+z3+z4+z5+z6+z7+z8+z9+z10)];
output = \\convrev;
spksDeg = ~speakDeg.degrad;
elevation = ~elev;
	dryoutput = BFDecode1.ar(input[0], input[1], input[2], input[3], spksDeg, elevation.degrad);
	output = BFDecode1.ar(output[0], output[1], output[2], output[3], spksDeg, elevation.degrad);
	(output*mix.max(0).min(1)) + (dryoutput*mix.linlin(0,1,1,0));
}", "[['mix', [0, 1]], ['azi1', [-180, 180]], ['elev1', [-90, 90]], ['rho1', [0, 4.0]], ['azi2', [-180, 180]], ['elev2', [-90, 90]], ['rho2', [0, 4.0]], ['azi3', [-180, 180]], ['elev3', [-90, 90]], ['rho3', [0, 4.0]], ['azi4', [-180, 180]], ['elev4', [-90, 90]], ['rho4', [0, 4.0]], ['azi5', [-180, 180]], ['elev5', [-90, 90]], ['rho5', [0, 4.0]], ['azi6', [-180, 180]], ['elev6', [-90, 90]], ['rho6', [0, 4.0]], ['azi7', [-180, 180]], ['elev7', [-90, 90]], ['rho7', [0, 4.0]], ['azi8', [-180, 180]], ['elev8', [-90, 90]], ['rho8', [0, 4.0]], ['azi9', [-180, 180]], ['elev9', [-90, 90]], ['rho9', [0, 4.0]], ['azi10', [-180, 180]], ['elev10', [-90, 90]], ['rho10', [0, 4.0]]]", "convolution reverb with 10 inputs to bformat for x speakers"],
['filter', 'cmpD', "{arg mix = 1 , thresh= -12 , ratio= 2 , attack=0.001 , release=0.048, preLevel=0 , gain=4 ;
var sig;
sig = CompanderD.ar(\\in*preLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], {|val| val.round(0.1)}], ['attack', [0, 0.2]], ['release', [0.005, 5]], ['preLevel', [-10, 40]], ['gain', [-20, 50]]]", "compressor with companderD"],
['filter', 'schbmultcmp', "{ arg
	mix = 1 ,
	busNumber = 1 ,
	preLevel = 0 ,
	inLevel = -inf ,
	outGain = 0 ,
	xover1 = 160  ,
	xover2 = 1100 ,
	bypassL = 0 ,
	bypassM = 0 ,
	bypassH = 0 ,
	muteL = 0 ,
	muteM = 0 ,
	muteH = 0 ,
	threshL = -18 ,
	ratioL = 6 ,
	attackL = 0.0 ,
	releaseL = 0.08 ,
	gainL = 0 ,
	threshM = -15 ,
	ratioM = 5 ,
	attackM = 0.0 ,
	releaseM = 0.08 ,
	gainM = 0 ,
	threshH = -12 ,
	ratioH = 4 ,
	attackH = 0.0 ,
	releaseH = 0.08  ,
	gainH = 0 ;
	
	var main, sc, low, mid, high, scLow, scMid, scHigh, compL, compM, compH,
	bandL, bandM, bandH, wet, dry, buses;
	
	main = (\\in * preLevel.dbamp);
	
	buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
	sc = Select.ar(busNumber-1, buses) * inLevel.dbamp;
	
	low  = BLowPass4.ar(main, xover1);
	high = BHiPass4.ar(main, xover2);
	mid  = BLowPass4.ar(BHiPass4.ar(main, xover1), xover2);
	
	scLow  = BLowPass4.ar(sc, xover1);
	scHigh = BHiPass4.ar(sc, xover2);
	scMid  = BLowPass4.ar(BHiPass4.ar(sc, xover1), xover2);
	
	compL = Compander.ar(low,  scLow,  threshL.dbamp, 1, 1/ratioL, attackL, releaseL) * gainL.dbamp;
	compM = Compander.ar(mid,  scMid,  threshM.dbamp, 1, 1/ratioM, attackM, releaseM) * gainM.dbamp;
	compH = Compander.ar(high, scHigh, threshH.dbamp, 1, 1/ratioH, attackH, releaseH) * gainH.dbamp;
	
	bandL = SelectX.ar(bypassL, [compL, low]);
	bandM = SelectX.ar(bypassM, [compM, mid]);
	bandH = SelectX.ar(bypassH, [compH, high]);
	
	bandL = bandL * (1 - muteL);
	bandM = bandM * (1 - muteM);
	bandH = bandH * (1 - muteH);
	
	wet = (bandL + bandM + bandH) * outGain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}", "[['mix', [0, 1]], ['busNumber', [1, 16, 'lin'], { |v| v.round(1) }], ['preLevel', [-30, 30]], ['inLevel', [-inf, 24, 'db']], ['outGain', [-20, 50]], ['xover1', [40, 2000, 'exp'], { |v| v.round(1) }], ['xover2', [100, 12000, 'exp'], { |v| v.round(1) }], ['bypassL', [0, 1, 'lin'], { |v| v.round(1) }], ['bypassM', [0, 1, 'lin'], { |v| v.round(1) }], ['bypassH', [0, 1, 'lin'], { |v| v.round(1) }], ['muteL', [0, 1, 'lin'], { |v| v.round(1) }], ['muteM', [0, 1, 'lin'], { |v| v.round(1) }], ['muteH', [0, 1, 'lin'], { |v| v.round(1) }], ['threshL', [0, -53]], ['ratioL', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attackL', [0, 0.2]], ['releaseL', [0.005, 5]], ['gainL', [-20, 50]], ['threshM', [0, -53]], ['ratioM', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attackM', [0, 0.2]], ['releaseM', [0.005, 5]], ['gainM', [-20, 50]], ['threshH', [0, -53]], ['ratioH', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attackH', [0, 0.2]], ['releaseH', [0.005, 5]], ['gainH', [-20, 50]]]", "sidechain bus multiband compressor"],
['filter', 'schincmp', "{arg mix = 1 , thresh= -12 , ratio= 2 , attack=0.001 , release=0.048, preLevel=0 , gain=0 , input=1 , inLevel=0 ;
var sig;
	sig = Compander.ar(\\in*preLevel.dbamp, SoundIn.ar(input-1).poll*inLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], {|val| val.round(0.1)}], ['attack', [0, 0.2]], ['release', [0.005, 5]], ['preLevel', [-10, 40]], ['gain', [-20, 50]], ['input', [1, 16, 'lin'], {|val| val.round(1)}], ['inLevel', [-10, 40]]]", "compressor with bus sidechain compander"],
['filter', 'schbcmp', "{arg mix = 1 , thresh= -12 , ratio= 2 , attack=0.001 , release=0.048, preLevel=0 , gain=0 , busNumber=1 , busLevel=0 ;
var sig, buses, selBus;
	buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
	selBus = Select.ar(busNumber-1, buses);
	sig = Compander.ar(\\in*preLevel.dbamp, selBus*busLevel.dbamp, thresh: thresh.dbamp, slopeBelow: 1, slopeAbove: 1/ratio, clampTime: attack, relaxTime: release)*gain.dbamp;
((sig*mix.linlin(0,1,0,1))+(\\in*mix.linlin(0,1,1,0)))
}", "[['mix', [0, 1]], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], {|val| val.round(0.1)}], ['attack', [0, 0.2]], ['release', [0.005, 5]], ['preLevel', [-10, 40]], ['gain', [-20, 50]], ['busNumber', [1, 16, 'lin'], {|val| val.round(1)}], ['busLevel', [-10, 40]]]", "compressor with bus sidechain compander"],
['filter', 'schinmultcmp', "{arg
	mix = 0 ,
	input = 10 ,
	preLevel = 0 ,
	inLevel = -inf ,
	outGain = 0 ,
	xover1 = 160  ,
	xover2 = 1100 ,
	bypassL = 0 ,
	bypassM = 0 ,
	bypassH = 0 ,
	muteL = 0 ,
	muteM = 0 ,
	muteH = 0 ,
	threshL = -18 ,
	ratioL = 6 ,
	attackL = 0.0 ,
	releaseL = 0.08 ,
	gainL = 0 ,
	threshM = -15 ,
	ratioM = 5 ,
	attackM = 0.0 ,
	releaseM = 0.08 ,
	gainM = 0 ,
	threshH = -12 ,
	ratioH = 4 ,
	attackH = 0.0 ,
	releaseH = 0.08  ,
	gainH = 0 ;
	
	var main, sc, low, mid, high, scLow, scMid, scHigh, compL, compM, compH,
	bandL, bandM, bandH, wet, dry, buses;
	
	main = (\\in * preLevel.dbamp);
	
	sc   = SoundIn.ar(input - 1) * inLevel.dbamp;
	
	low  = BLowPass4.ar(main, xover1);
	high = BHiPass4.ar(main, xover2);
	mid  = BLowPass4.ar(BHiPass4.ar(main, xover1), xover2);
	
	scLow  = BLowPass4.ar(sc, xover1);
	scHigh = BHiPass4.ar(sc, xover2);
	scMid  = BLowPass4.ar(BHiPass4.ar(sc, xover1), xover2);
	
	compL = Compander.ar(low,  scLow,  threshL.dbamp, 1, 1/ratioL, 
		attackL, releaseL) * gainL.dbamp;
	compM = Compander.ar(mid,  scMid,  threshM.dbamp, 1, 1/ratioM, 
		attackM, releaseM) * gainM.dbamp;
	compH = Compander.ar(high, scHigh, threshH.dbamp, 1, 1/ratioH, 
		attackH, releaseH) * gainH.dbamp;
	
	bandL = SelectX.ar(bypassL, [compL, low]);
	bandM = SelectX.ar(bypassM, [compM, mid]);
	bandH = SelectX.ar(bypassH, [compH, high]);
	
	bandL = bandL * (1 - muteL);
	bandM = bandM * (1 - muteM);
	bandH = bandH * (1 - muteH);
	
	wet = (bandL + bandM + bandH) * outGain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}", "[['mix', [0, 1]], ['input', [1, 16, 'lin'], { |v| v.round(1) }], ['preLevel', [-30, 30]], ['inLevel', [-inf, 24, 'db']], ['outGain', [-20, 50]], ['xover1', [40, 2000, 'exp'], { |v| v.round(1) }], ['xover2', [100, 12000, 'exp'], { |v| v.round(1) }], ['bypassL', [0, 1, 'lin'], { |v| v.round(1) }], ['bypassM', [0, 1, 'lin'], { |v| v.round(1) }], ['bypassH', [0, 1, 'lin'], { |v| v.round(1) }], ['muteL', [0, 1, 'lin'], { |v| v.round(1) }], ['muteM', [0, 1, 'lin'], { |v| v.round(1) }], ['muteH', [0, 1, 'lin'], { |v| v.round(1) }], ['threshL', [0, -53]], ['ratioL', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attackL', [0, 0.2]], ['releaseL', [0.005, 5]], ['gainL', [-20, 50]], ['threshM', [0, -53]], ['ratioM', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attackM', [0, 0.2]], ['releaseM', [0.005, 5]], ['gainM', [-20, 50]], ['threshH', [0, -53]], ['ratioH', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attackH', [0, 0.2]], ['releaseH', [0.005, 5]], ['gainH', [-20, 50]]]", "sidechain sound in multiband compressor"],
['filter', 'schbmulticmp10', "{arg
	mix = 1 ,
	busNumber = 1 ,
	preLevel = 0 , inLevel = -inf ,
	gain = 0 , 
	fMin = 30 ,
	fMax = 18000 ,
	thresh = -20 ,
	ratio = 5 ,
	attack = 0.0 ,
	release = 0.13 ;
	
	var main, sc, buses, edges, nBands, e0,e1,e2,e3,e4,e5,
	e6,e7,e8,e9,e10, eps, bands, scBands, compBands,
	wet, dry, x1, x2, x3, x4, x5, x6, x7, x8, x9;
	
	x1 = 57;
	x2 = 108;
	x3 = 204; 
	x4 = 388; 
	x5 = 735;
	x6 = 1393; 
	x7 = 2641; 
	x8 = 5008; 
	x9 = 9494;
	
	nBands=10;
	
	main = (\\in * preLevel.dbamp);
	
	buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
	sc = Select.ar(busNumber-1, buses) * inLevel.dbamp;
	
	// --- build band edges from args, forcing strictly increasing order ---
	eps = 1.001; // tiny spacing to prevent equal/descending edges
	
	e0  = fMin;
	e10 = fMax.max(e0 * eps);
	
	e1 = x1.max(e0 * eps);
	e2 = x2.max(e1 * eps);
	e3 = x3.max(e2 * eps);
	e4 = x4.max(e3 * eps);
	e5 = x5.max(e4 * eps);
	e6 = x6.max(e5 * eps);
	e7 = x7.max(e6 * eps);
	e8 = x8.max(e7 * eps);
	e9 = x9.max(e8 * eps);
	
	edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10];
	
	// --- split MAIN into 10 bands using the 11 edges ---
	bands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(main, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(main, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(main, lo), hi)
			}
		}
	});
	
	// --- split SIDECHAIN into 10 matching bands ---
	scBands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(sc, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(sc, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(sc, lo), hi)
			}
		}
	});
	
	// --- compress each band with the matching sidechain band (shared settings) ---
	compBands = Array.fill(nBands, { |i|
		Compander.ar(
			in: bands[i],
			control: scBands[i],
			thresh: thresh.dbamp,
			slopeBelow: 1,
			slopeAbove: 1 / ratio,
			clampTime: attack,
			relaxTime: release
		)
	});
	
	wet = Mix(compBands) * gain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}", "[['mix', [0, 1]], ['busNumber', [1, 16, 'lin'], { |v| v.round(1) }], ['preLevel', [-30, 30]], ['inLevel', [-inf, 24, 'db']], ['gain', [-20, 50]], ['fMin', [20, 200, 'exp'], { |val| val.round(1) }], ['fMax', [2000, 20000, 'exp'], { |val| val.round(10) }], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], { |val| val.round(0.1) }], ['attack', [0, 0.2]], ['release', [0.005, 5]]]", "sidechain bus multiband  compressor 10-bands"],
['filter', 'schinmulticmp10', "{arg mix = 0 , 
	input = 9 ,
	preLevel = 0 , inLevel = -inf ,
	gain = 0 , 
	fMin = 30 ,
	fMax = 18000 ,
	thresh = -20 ,
	ratio = 5 ,
	attack = 0.0 ,
	release = 0.13 ;
	var main, sc, buses, edges, nBands, e0,e1,e2,e3,e4,e5,
	e6,e7,e8,e9,e10, eps, bands, scBands, compBands,
	wet, dry, x1, x2, x3, x4, x5, x6, x7, x8, x9;
	
	x1 = 57;
	x2 = 108;
	x3 = 204; 
	x4 = 388; 
	x5 = 735;
	x6 = 1393; 
	x7 = 2641; 
	x8 = 5008; 
	x9 = 9494;
	
	nBands=10;
	
	main = (\\in * preLevel.dbamp);
	sc   = SoundIn.ar(input - 1) * inLevel.dbamp;
	
	eps = 1.001; 
	e0  = fMin;
	e10 = fMax.max(e0 * eps);
	
	e1 = x1.max(e0 * eps);
	e2 = x2.max(e1 * eps);
	e3 = x3.max(e2 * eps);
	e4 = x4.max(e3 * eps);
	e5 = x5.max(e4 * eps);
	e6 = x6.max(e5 * eps);
	e7 = x7.max(e6 * eps);
	e8 = x8.max(e7 * eps);
	e9 = x9.max(e8 * eps);
	
	edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10];
	
	bands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(main, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(main, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(main, lo), hi)
			}
		}
	});
	
	scBands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(sc, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(sc, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(sc, lo), hi)
			}
		}
	});
	
	compBands = Array.fill(nBands, { |i|
		Compander.ar(
			in: bands[i],
			control: scBands[i],
			thresh: thresh.dbamp,
			slopeBelow: 1,
			slopeAbove: 1 / ratio,
			clampTime: attack,
			relaxTime: release
		)
	});
	
	wet = Mix(compBands) * gain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}", "[['mix', [0, 1]], ['input', [1, 16, 'lin'], { |val| val.round(1) }], ['preLevel', [-30, 30]], ['inLevel', [-inf, 24, 'db']], ['gain', [-20, 50]], ['fMin', [20, 200, 'exp'], { |val| val.round(1) }], ['fMax', [2000, 20000, 'exp'], { |val| val.round(10) }], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], { |val| val.round(0.1) }], ['attack', [0, 0.2]], ['release', [0.005, 5]]]", "sidechain sound in multiband  compressor 10-bands"],
['filter', 'schinmulticmp20', "{arg mix = 1 , 
	input = 1 ,
	preLevel = 0 , inLevel = -inf ,
	gain = 0 , 
	fMin = 30 ,
	fMax = 18000 ,
	thresh = -20 ,
	ratio = 1 ,
	attack = 0.003 ,
	release = 0.08 ;
	var main, sc, buses, edges, nBands, e0,e1,e2,e3,e4,e5,
	e6,e7,e8,e9,e10,e11,e12,e13,e14,e15, e16,e17,e18,e19,e20, 
	eps, bands, scBands, compBands,
	wet, dry, x1, x2, x3, x4, x5, x6, x7, x8, x9, 
	x10, x11, x12, x13, x14, x15, x16, x17, x18, x19;
	
	x1 = 41; x2 = 57; x3 = 78; x4 = 108; x5 = 148;
	x6 = 204; x7 = 281; x8 = 388; x9 = 534; x10 = 735;
	x11 = 1012; x12 = 1393; x13 = 1918; x14 = 2641; x15 = 3637;
	x16 = 5008; x17 = 6895; x18 = 9494; x19 = 13073;
	
	nBands=20;
	
	main = (\\in * preLevel.dbamp);
	sc   = SoundIn.ar(input - 1) * inLevel.dbamp;
	
	eps = 1.001; 
	e0  = fMin;
	e20 = fMax.max(e0 * eps);
	
	e1  = x1.max(e0 * eps);
	e2  = x2.max(e1 * eps);
	e3  = x3.max(e2 * eps);
	e4  = x4.max(e3 * eps);
	e5  = x5.max(e4 * eps);
	e6  = x6.max(e5 * eps);
	e7  = x7.max(e6 * eps);
	e8  = x8.max(e7 * eps);
	e9  = x9.max(e8 * eps);
	e10 = x10.max(e9 * eps);
	e11 = x11.max(e10 * eps);
	e12 = x12.max(e11 * eps);
	e13 = x13.max(e12 * eps);
	e14 = x14.max(e13 * eps);
	e15 = x15.max(e14 * eps);
	e16 = x16.max(e15 * eps);
	e17 = x17.max(e16 * eps);
	e18 = x18.max(e17 * eps);
	e19 = x19.max(e18 * eps);
	
	edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10,
		e11,e12,e13,e14,e15,e16,e17,e18,e19,e20];
	
	bands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(main, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(main, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(main, lo), hi)
			}
		}
	});
	
	scBands = Array.fill(nBands, { |i|
		var lo = edges[i];
		var hi = edges[i + 1];
		
		if(i == 0) {
			BLowPass4.ar(sc, hi)
		} {
			if(i == (nBands - 1)) {
				BHiPass4.ar(sc, lo)
			} {
				BLowPass4.ar(BHiPass4.ar(sc, lo), hi)
			}
		}
	});
	
	compBands = Array.fill(nBands, { |i|
		Compander.ar(
			in: bands[i],
			control: scBands[i],
			thresh: thresh.dbamp,
			slopeBelow: 1,
			slopeAbove: 1 / ratio,
			clampTime: attack,
			relaxTime: release
		)
	});
	
	wet = Mix(compBands) * gain.dbamp;
	dry = main;
	
	(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
}", "[['mix', [0, 1]], ['input', [1, 16, 'lin'], { |val| val.round(1) }], ['preLevel', [-30, 30]], ['inLevel', [-inf, 9, 'db']], ['gain', [-20, 50]], ['fMin', [20, 200, 'exp'], { |val| val.round(1) }], ['fMax', [2000, 20000, 'exp'], { |val| val.round(10) }], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], { |val| val.round(0.1) }], ['attack', [0, 0.2]], ['release', [0.005, 5]]]", "sidechain sound in multiband  compressor 20-bands"],
['filter', 'schbmulticmp20', "{ arg
		// wet/dry + IO
		mix       = 1 ,
		busNumber = 1 ,
		preLevel  = 0 ,
		busLevel  = 0 ,
		gain      = 0 ,

		// band limits
		fMin      = 30    ,
		fMax      = 18000 ,

		// shared compressor settings (applies to ALL bands)
		thresh    = -12 ,
		ratio     = 2   ,
		attack    = 0.003 ,
		release   = 0.08  ;

		var main, sc, buses;
		var edges, nBands = 20;

		// enforced monotonic edges
		var e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10,e11,e12,e13,e14,e15,e16,e17,e18,e19,e20, eps;

		var bands, scBands, compBands;
		var wet, dry;
		
		// 19 crossovers (20 bands). Defaults are log-spaced for 30..18000.
		var x1 = 41, x2 = 57, x3 = 78, x4 = 108, x5 = 148;
		var x6 = 204, x7 = 281, x8 = 388, x9 = 534, x10 = 735;
		var x11 = 1012, x12 = 1393, x13 = 1918, x14 = 2641, x15 = 3637;
		var x16 = 5008, x17 = 6895, x18 = 9494, x19 = 13073;

		main = (\\in * preLevel.dbamp);

		buses = Radicles.aZ.getBuses.flop[1].flop[0].collect{|item| Ndef(item).bus.ar };
		sc = Select.ar(busNumber-1, buses) * busLevel.dbamp;

		// --- build band edges from args, forcing strictly increasing order ---
		eps = 1.001; // tiny spacing to prevent equal/descending edges

		e0  = fMin;
		e20 = fMax.max(e0 * eps);

		e1  = x1.max(e0 * eps);
		e2  = x2.max(e1 * eps);
		e3  = x3.max(e2 * eps);
		e4  = x4.max(e3 * eps);
		e5  = x5.max(e4 * eps);
		e6  = x6.max(e5 * eps);
		e7  = x7.max(e6 * eps);
		e8  = x8.max(e7 * eps);
		e9  = x9.max(e8 * eps);
		e10 = x10.max(e9 * eps);
		e11 = x11.max(e10 * eps);
		e12 = x12.max(e11 * eps);
		e13 = x13.max(e12 * eps);
		e14 = x14.max(e13 * eps);
		e15 = x15.max(e14 * eps);
		e16 = x16.max(e15 * eps);
		e17 = x17.max(e16 * eps);
		e18 = x18.max(e17 * eps);
		e19 = x19.max(e18 * eps);

		edges = [e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,e10,e11,e12,e13,e14,e15,e16,e17,e18,e19,e20];

		// --- split MAIN into 20 bands using the 21 edges ---
		bands = Array.fill(nBands, { |i|
			var lo = edges[i];
			var hi = edges[i + 1];

			if(i == 0) {
				BLowPass4.ar(main, hi)
			} {
				if(i == (nBands - 1)) {
					BHiPass4.ar(main, lo)
				} {
					BLowPass4.ar(BHiPass4.ar(main, lo), hi)
				}
			}
		});

		// --- split SIDECHAIN into 20 matching bands ---
		scBands = Array.fill(nBands, { |i|
			var lo = edges[i];
			var hi = edges[i + 1];

			if(i == 0) {
				BLowPass4.ar(sc, hi)
			} {
				if(i == (nBands - 1)) {
					BHiPass4.ar(sc, lo)
				} {
					BLowPass4.ar(BHiPass4.ar(sc, lo), hi)
				}
			}
		});

		// --- compress each band with the matching sidechain band (shared settings) ---
		compBands = Array.fill(nBands, { |i|
			Compander.ar(
				in: bands[i],
				control: scBands[i],
				thresh: thresh.dbamp,
				slopeBelow: 1,
				slopeAbove: 1 / ratio,
				clampTime: attack,
				relaxTime: release
			)
		});

		wet = Mix(compBands) * gain.dbamp;
		dry = main;

		(wet * mix.linlin(0, 1, 0, 1)) + (dry * mix.linlin(0, 1, 1, 0))
	}", "[['mix', [0, 1]], ['busNumber', [1, 16, 'lin'], { |v| v.round(1) }], ['preLevel', [-10, 40]], ['busLevel', [-10, 40]], ['gain', [-20, 50]], ['fMin', [20, 200, 'exp'], { |v| v.round(1) }], ['fMax', [2000, 20000, 'exp'], { |v| v.round(10) }], ['thresh', [0, -53]], ['ratio', [1, 30, 'exp'], { |v| v.round(0.1) }], ['attack', [0, 0.2]], ['release', [0.005, 5]]]", "sidechain sound in multiband compressor 20-bands"],
['filter', 'eqpeak3', "{arg loFreq = 80, 
			loGain = 0, midFreq = 2500, 
			midGain = 0, hiFreq = 12000, 
			hiGain = 0, gain = 0;
			
			var sig, lo, mid, hi, loRQ, midRQ, hiRQ, qCurve, loRQMin, loRQMax, 
			midRQMin, midRQMax, hiRQMin, hiRQMax, loAmt, midAmt, hiAmt;
			
			qCurve = 2.0;
			
			loRQMin = 0.45; loRQMax = 1.4;
			midRQMin = 0.5; midRQMax = 1.6;
			hiRQMin = 0.45; hiRQMax = 1.4;
			
			lo  = loGain.clip(-15, 15);
			mid = midGain.clip(-15, 15);
			hi  = hiGain.clip(-15, 15);
			
			loAmt  = (lo.abs  / 15).clip(0, 1).pow(qCurve);
			midAmt = (mid.abs / 15).clip(0, 1).pow(qCurve);
			hiAmt  = (hi.abs  / 15).clip(0, 1).pow(qCurve);
			
			loRQ  = loRQMin  + (loAmt  * (loRQMax  - loRQMin));
			midRQ = midRQMin + (midAmt * (midRQMax - midRQMin));
			hiRQ  = hiRQMin  + (hiAmt  * (hiRQMax  - hiRQMin));
			
			sig = \\in;
			
			sig = BPeakEQ.ar(sig, loFreq,  loRQ,  lo);
			sig = BPeakEQ.ar(sig, midFreq, midRQ, mid);
			sig = BPeakEQ.ar(sig, hiFreq,  hiRQ,  hi);
			
			sig * gain.dbamp;
		}", "[['loFreq', [20, 20000, 'exp']], ['loGain', [-15, 15, 'lin']], ['midFreq', [20, 20000, 'exp']], ['midGain', [-15, 15, 'lin']], ['hiFreq', [20, 20000, 'exp']], ['hiGain', [-15, 15, 'lin']], ['gain', [-15, 15, 'lin']]]", "eqpeak 3 with proportional q"],
['space', 'pan2', "{arg pan = 0 ;
	Pan2.ar(\\in, pan) * 3.dbamp;
}", "[['pan', [-1, 1]]]", "Two channel panner"],
['space', 'bal2', "{arg pan = 0 ;
	var source;
	source = \\in;
	Balance2.ar(source[0], source[1], pan) * 3.dbamp;
}", "[['pan', [-1, 1]]]", "Equal power panner balances two channels"],
['space', 'pan4', "{arg panx = 0 , pany = 0 ;
	Pan4.ar(\\in, panx, pany);
}", "[['panx', [-1, 1]], ['pany', [-1, 1]]]", "Four channel panner"],
['space', 'panAz3', "{arg pan = 0 , width=2, orientation=0.5;
	PanAz.ar(3, \\in, pan, 1, width, orientation);
}", "[['pan', [-1, 1]], ['width', [1, 4]], ['orientation', [0, 3]]]", "PanAz 3 equal power"],
['space', 'panAz5', "{arg pan = 0 , width=2, orientation=0.5;
	PanAz.ar(5, \\in, pan, 1, width, orientation);
}", "[['pan', [-1, 1]], ['width', [1, 6]], ['orientation', [0, 5]]]", "PanAz 5 equal power"],
['space', 'panAz6', "{arg pan = 0 , width=2, orientation=0.5;
	PanAz.ar(6, \\in, pan, 1, width, orientation);
}", "[['pan', [-1, 1]], ['width', [1, 7]], ['orientation', [0, 6]]]", "PanAz 6 equal power"],
['space', 'split', "{arg pan=0 ;
	var sig;
	sig = \\in;
	sig = Out.ar(pan, sig);
}", "[['pan', [0, 8], {|val| val.round(1)}]]", "to split channel output"],
['space', 'linpan2', "{arg pan=0 ;
    LinPan2.ar(\\in, pan);
}", "[['pan', [-1, 1]]]", "linear stereo panner"],
['space', 'panB', "{arg pan1=0 , pan2=0 ;
	var  w, x, y, z, sig;
	sig = \\in;
	#w, x, y, z = PanB.ar(sig, pan1, pan2);
	sig = DecodeB2.ar(\\num, w, x, y);
}", "[['pan1', [-3.1415926535898, 3.1415926535898]], ['pan2', [-1.5707963267949, 1.5707963267949]]]", "Ambisonic 2D B format panner"],
['space', 'dir', "{arg dirmul=1;
	var  sig;
	sig = \\in;
	sig*dirmul;
}", "[['dirmul', [0.5, 2]]]", "direct input to output"],
['space', 'panAz8', "{arg pan = 0 , width=2, orientation=0.5;
	PanAz.ar(8, \\in, pan, 1, width, orientation);
}", "[['pan', [-1, 1]], ['width', [1, 9]], ['orientation', [0, 8]]]", "PanAz 8 equal power"],
['space', 'panAz7', "{arg pan = 0 , width=2, orientation=0.5;
	PanAz.ar(7, \\in, pan, 1, width, orientation);
}", "[['pan', [-1, 1]], ['width', [1, 8]], ['orientation', [0, 7]]]", "PanAz 7 equal power"],
['space', 'panAz4', "{arg pan = 0 , width=2, orientation=0.5;
	PanAz.ar(4, \\in, pan, 1, width, orientation);
}", "[['pan', [-1, 1]], ['width', [1, 5]], ['orientation', [0, 4]]]", "PanAz 4 equal power"],
['space', 'rymer1', "{arg azimuth = 0 , elevation = 0 , rho = 1 ;
	var w, x, y, z, rymerSpeakers;
	rymerSpeakers = [ [25, 0], [-25, 0], [-60, 0], [-110, 0], [-160, 0], [160, 0], [110, 0], [60, 0], [-40, 40], [-120, 40], [120, 40], [40, 40], [-25, -40], [-130, -40], [130, -40], [25, -40] ];
	#w, x, y, z = BFEncode1.ar(\\in, azimuth, elevation, rho);
  BFDecode1.ar(w, x, y, z, rymerSpeakers.flop[0], rymerSpeakers.flop[1]);
}", "[['azimuth', [-1.5707963267949, 1.5707963267949]], ['elevation', [-1.5707963267949, 1.5707963267949]], ['rho', [0, 8]]]", "Rymer Auditorium 2: 16-chan ambisonics with rho"],
['space', 'rymer2', "{arg panx = 0 , pany = 0 , elevation = 0 ;
	var w, x, y, z, rymerSpeakers;
	rymerSpeakers = [ [25, 0], [-25, 0], [-60, 0], [-110, 0], [-160, 0], [160, 0], [110, 0], [60, 0], [-40, 40], [-120, 40], [120, 40], [40, 40], [-25, -40], [-130, -40], [130, -40], [25, -40] ];
	#w, x, y, z = BFEncode2.ar(\\in, panx, pany, elevation);
  BFDecode1.ar(w, x, y, z, rymerSpeakers.flop[0], rymerSpeakers.flop[1]);
}", "[['panx', [-1, 1]], ['pany', [-1, 1]], ['elevation', [-1.5707963267949, 1.5707963267949]]]", "Rymer Auditorium 2: 16-chan ambisonics x/y"],
['space', 'bfenc2', "{arg pan1=0 , pan2=0 , elev = 0 ;
	var  w, x, y, z, sig, spksDeg, spkElevation;
	sig = \\in;
	#w, x, y, z = BFEncode2.ar(sig, pan1, pan2, elev.degrad);
	spksDeg = ~speakDeg;
	spkElevation = ~elev;
	sig = BFDecode1.ar(w, x, y, z, spksDeg.degrad, spkElevation.degrad);
}", "[['pan1', [-1, 1]], ['pan2', [-1, 1]], ['elev', [-90, 90]]]", "Ambisonic 3D B format encoder xy points - x channels"],
['space', 'bfenc1', "{arg azi=0 , elev=0 ,
	rho = 0 ;
	var  w, x, y, z, sig, spksDeg, spkElevation;
	sig = \\in;
	#w, x, y, z = BFEncode1.ar(sig, azi.degrad, elev.degrad, rho);
	spksDeg = ~speakDeg;
	spkElevation = ~elev;
	sig = BFDecode1.ar(w, x, y, z, spksDeg.degrad, spkElevation.degrad);
}", "[['azi', [-180, 180]], ['elev', [-90, 90]], ['rho', [0, 4.0]]]", "Ambisonic 3D B format encoder azi, elev, rho - x channels"]
]
