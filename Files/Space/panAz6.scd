(
desc: "PanAz 6 equal power",
def: {arg pan = 0 -> [-1,1], width=2->[1,7], orientation=0.5->[0,6];
	PanAz.ar(6, \in, pan, 1, width, orientation);
}
)
