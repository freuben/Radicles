// The environment Radicles.withSource runs code in. It holds only
// ~radSource (and ~radTurn, the turn of the command that is running: see
// RadTurn); every other ~variable is read from and written to the
// environment around it (`outer`), so code behaves exactly as without it.
// Routines started inside it inherit it, so a command's later steps
// (waiting for the server, for example) keep their source.
//
// It is deliberately not an Environment subclass: ~x = value is a primitive
// that writes straight into an Environment, while for any other object it
// falls back to currentEnvironment.put, which forwards here.

RadSourceEnvir {
	var <outer, <source, <turn;

	*run {arg source, func, turn;
		^this.new.init(currentEnvironment, source, turn).use(func);
	}

	init {arg outerEnvir, newSource, newTurn;
		outer = outerEnvir;
		source = newSource;
		turn = newTurn;
	}

	use {arg function;
		var result, saveEnvir;
		saveEnvir = currentEnvironment;
		currentEnvironment = this;
		protect {
			result = function.value(this);
		} {
			currentEnvironment = saveEnvir;
		};
		^result
	}

	at {arg key;
		^case
		{ key == \radSource } { source }
		{ key == \radTurn } { turn ?? { outer.at(key) } }
		{ outer.at(key) };
	}

	put {arg key, value;
		case
		{ key == \radSource } { source = value }
		{ key == \radTurn } { turn = value }
		{ outer.put(key, value) };
	}

	removeAt {arg key;
		^if(key == \radSource, { source = nil }, { outer.removeAt(key) });
	}

	// anything else (keys, includesKey, ...) is answered by the outer environment
	doesNotUnderstand {arg selector ... args;
		^outer.performList(selector, args);
	}
}
