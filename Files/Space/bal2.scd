(
desc: "Equal power panner balances two channels",
def: {arg pan = 0 -> [-1,1];
	var source;
	source = \in;
	Balance2.ar(source[0], source[1], pan) * 3.dbamp;
}
)
