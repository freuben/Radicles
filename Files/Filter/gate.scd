(
desc: "gate with no envelope",
def: {arg gates=1->[0,1,{|val| val.round}], adjVol=1->[0,10];
	Gate.ar(\in, gates.round(1))*adjVol}
)
