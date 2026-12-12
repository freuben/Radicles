(
desc: "more gain",
def: {arg gain=0->[ -inf, 24, \db, 0, -inf,  "dB" ];
	(\in*gain.dbamp)}
)
