(
desc: "direct input to output",
def: {arg dirmul=1->[0.5,2];
	var  sig;
	sig = \in;
	sig*dirmul;
}
)
