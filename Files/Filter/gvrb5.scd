(
desc: "A 2-channel Digital Reverb : GVerb - canyon setting",
def: {arg mix=0.5->[0,1], adjVol=1->[0.2,2.0,{|val| val.round(0.01)-0.01}];
	var drysig, wetsig;
	drysig = \in;
	wetsig= GVerb.ar(\in, 300, 103, 0.43, 0.51, 15, -5, -26, -20, 300,-40.dbamp);
	(((drysig/2) * mix.linlin(0,1,1,0)) + (wetsig * mix))*0.95*adjVol}
)
