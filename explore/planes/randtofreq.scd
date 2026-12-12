(
desc: "Random values (a GPlane's val) to a sine block's freq, from 200 to 800 Hz",
map: [
	val: [\freq, {|v| v.linexp(0, 1, 200, 800)}]
],
mode: \follow,
glide: 0.02
)
