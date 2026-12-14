(
desc: "PanAz 8 equal power",
def: {arg pan = 0 -> [-1,1], width=2->[1,9], orientation=0.5->[0,8];
	PanAz.ar(8, \in, pan, 1, width, orientation);
}
)
