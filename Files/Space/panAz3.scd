(
desc: "PanAz 3 equal power",
def: {arg pan = 0 -> [-1,1], width=2->[1,4], orientation=0.5->[0,3];
	PanAz.ar(3, \in, pan, 1, width, orientation);
}
)
