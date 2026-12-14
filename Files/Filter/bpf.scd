(
desc: "band pass filter",
def: {arg freq=600 -> [20,20000,\exp], q=30 -> [0.01,30.0], vol=0 -> [-53, 0], mix=1 -> [0,1], lagTime=40 -> [0,10];
var signal;
signal = BPF.ar(\in, freq, q.lag(lagTime))*q.lag(lagTime).linlin(0.01,30,10,1);
vol.dbamp * ((signal*mix.linlin(0,1,0,1))+(\in*mix.linlin(0,1,1,0)));}
)
