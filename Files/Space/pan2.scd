(
desc: "Two channel panner",
def: {arg pan = 0 -> [-1,1];
	Pan2.ar(\in, pan) * 3.dbamp;
}
)
