(
desc: "low pass filter with lag",
def: {arg freq=20000 -> [10,20000, \exp], lag=0.1 -> [0,30]; LPF.ar(\in, freq.lag(lag));}
)
