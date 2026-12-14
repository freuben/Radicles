(
desc: "Rymer Auditorium 2: 16-chan ambisonics with rho",
def: {arg azimuth = 0 -> [-0.5pi,0.5pi], elevation = 0 -> [-0.5pi,0.5pi], rho = 1 -> [0,8];
	var w, x, y, z, rymerSpeakers;
	rymerSpeakers = [ [25, 0], [-25, 0], [-60, 0], [-110, 0], [-160, 0], [160, 0], [110, 0], [60, 0], [-40, 40], [-120, 40], [120, 40], [40, 40], [-25, -40], [-130, -40], [130, -40], [25, -40] ];
	#w, x, y, z = BFEncode1.ar(\in, azimuth, elevation, rho);
  BFDecode1.ar(w, x, y, z, rymerSpeakers.flop[0], rymerSpeakers.flop[1]);
}
)
