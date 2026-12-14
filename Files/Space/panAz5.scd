(
desc: "PanAz 5 equal power",
def: {arg pan = 0 -> [-1,1], width=2->[1,6], orientation=0.5->[0,5];
	PanAz.ar(5, \in, pan, 1, width, orientation);
}
)
