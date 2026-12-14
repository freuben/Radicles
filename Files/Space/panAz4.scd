(
desc: "PanAz 4 equal power",
def: {arg pan = 0 -> [-1,1], width=2->[1,5], orientation=0.5->[0,4];
	PanAz.ar(4, \in, pan, 1, width, orientation);
}
)
