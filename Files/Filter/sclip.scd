(
desc: "simple softclip distortion",
def: {arg vol=0 -> [-inf, 6, \db, 0, -inf, " dB" ];
	(\in*vol.dbamp).softclip;
 }
)
