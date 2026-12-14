(
desc: "slap echo",
def: {arg delayTime=0.08->[0.08,0.2], mix=0.5->[0,1], 
	adjVol=1->[0.2,2.0,{|val| val.round(0.01)-0.01}]; 
	var drysig, wetsig;
	drysig = \in;
	wetsig = CombL.ar(\in, 12, delayTime, 0);
	((drysig * mix.linlin(0,1,1,0)) + (wetsig * mix))*adjVol;
}
)
