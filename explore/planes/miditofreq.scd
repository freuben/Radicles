(
desc: "MIDI notes to a sine block: pitch to freq, velocity to mul, and dur sets the glide",
map: [
	pitch: [\freq, {|v| v.midicps}],
	vel:   [\mul,  {|v| v / 127 * 0.4}],
	dur:   [\glide, {|v| v.min(1)}]
],
mode: \follow
)
