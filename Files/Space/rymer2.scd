(
desc: "Rymer Auditorium 2: 16-chan ambisonics x/y",
def: {arg panx = 0 -> [-1,1], pany = 0 -> [-1,1], elevation = 0 -> [-0.5pi,0.5pi];
	var w, x, y, z, rymerSpeakers;
	rymerSpeakers = [ [25, 0], [-25, 0], [-60, 0], [-110, 0], [-160, 0], [160, 0], [110, 0], [60, 0], [-40, 40], [-120, 40], [120, 40], [40, 40], [-25, -40], [-130, -40], [130, -40], [25, -40] ];
	#w, x, y, z = BFEncode2.ar(\in, panx, pany, elevation);
  BFDecode1.ar(w, x, y, z, rymerSpeakers.flop[0], rymerSpeakers.flop[1]);
}
)
