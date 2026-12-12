(
desc: "A voice's pitch and loudness to a sine block (an APlane's freq and amp)",
map: [
	freq: [\freq, {|v| v}],
	amp:  [\mul,  {|v| (v * 2).min(0.5)}]
],
mode: \follow,
glide: 0.05
)
