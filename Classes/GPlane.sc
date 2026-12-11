// GPlane (prototype): a plane from a generator, set from the language on the
// Radicles clock. gpl 1 rand: val (0-1), a new random value rate times a
// beat; gpl 1 rand weights1: chosen by weight from a plane data file
// (desc:, values: [...], weights: [...]).

GPlane : Plane {

	// gpl N rand [data] [rate]
	*rand {arg num, data, rate = 1;
		var key = this.keyOf(\gpl, num), choose, file;
		if(rate.isNumber.not or: { rate <= 0 }, { ("the rate is values a beat, more than 0 (not " ++ rate ++ ")").radwarn; ^nil });
		if(data.isNil, {
			choose = "1.0.rand";
		}, {
			file = this.readFile(data, "plane data file") ?? { ^nil };
			if(file[\values].isNil or: { file[\values].isEmpty }, { ("no values in " ++ data).radwarn; ^nil });
			choose = file[\values].cs ++ ".wchoose(" ++ (file[\weights] ?? { 1 ! file[\values].size })
			.normalizeSum.collect{|w| w.round(0.0001) }.cs ++ ")";
		});
		this.register(\gpl, num, \rand, (data ? "").asString);
		("Ndef(" ++ key.cs ++ ", {|val=0| val }).wakeUp;").radcode;
		("Tdef(" ++ key.cs ++ ", { loop { Ndef(" ++ key.cs ++ ").set('val', " ++ choose ++ "); "
			++ (1 / rate).round(0.0001).cs ++ ".wait } }).play(Plane.clock);").radcode;
	}
}
