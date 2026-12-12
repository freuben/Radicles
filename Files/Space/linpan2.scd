(
desc: "linear stereo panner",
def: {arg pan=0 -> [-1,1];
    LinPan2.ar(\in, pan);
}
)
