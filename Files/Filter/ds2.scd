(
desc: "softclip: basic digital distrotion",
def: {arg drive=1->[1,200], adjVol=1->[0.2,2.0, {|val| val.round(0.01)-0.01}], lag=0.1->[0.01,15]; var lagdr; lagdr = drive.lag(lag);((\in*lagdr).softclip * (lagdr.sqrt/lagdr))*adjVol}
)
