(
desc: "A 2-channel Digital Reverb : GVerb - bathroom setting",
def: {arg mix=0.5->[0,1], adjVol=1->[0.2,2.0,{|val| val.round(0.01)-0.01}];
	var drysig, wetsig;
	drysig = \in;
	wetsig= GVerb.ar(\in, 5, 0.6, 0.62, 0.48, 15, -6, -11, -13,300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}
)
