(
desc: "to split channel output",
def: {arg pan=0 -> [0,8,{|val| val.round(1)}];
	var sig;
	sig = \in;
	sig = Out.ar(pan, sig);
}
)
