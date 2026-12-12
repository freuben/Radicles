(
desc: "Basic limiter",
def: {arg mix = 1 -> [0,1], level= 1 -> [0,1];
	var sig;
	sig = Limiter.ar(\in, level);
	sig = ((sig*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)));
}
)
