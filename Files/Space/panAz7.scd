(
desc: "PanAz 7 equal power",
def: {arg pan = 0 -> [-1,1], width=2->[1,8], orientation=0.5->[0,7];
	PanAz.ar(7, \in, pan, 1, width, orientation);
}
)
