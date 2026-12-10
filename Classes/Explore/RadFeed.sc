// EXPLORE (throwaway, branch explore/gui-clients): a minimal read-only OSC
// feed of the mixer, for trying GUI clients in other processes, browsers and
// computers. Not part of Radicles; never merged.
//
// Protocol (all to the client that sent /radicles/hello):
//   in:  /radicles/hello [replyPort]   register (repeat every few seconds: keep-alive)
//        /radicles/bye                 unregister
//        /radicles/ask             ask for the structure again
//        /radicles/cmd "<text>"        run a Radicles command as if typed
//   out: /radicles/strips n, then per strip: name kind addr volMin volMax
//        /radicles/state  per strip: volume (dB, or "mod") mute solo
//        /radicles/meters per strip: peak dB since the last message
//        /radicles/posted "<text>"     (reply to /radicles/cmd: what was run)
RadFeed {
	classvar <clients, <task, <structure, <meterSynth, <meters, <>rate = 10, <>timeout = 15;

	*start {
		clients = clients ? IdentityDictionary.new; // key: "ip:port" symbol -> [NetAddr, lastSeen]
		OSCdef(\radFeedHello, {|msg, time, addr|
			var port = msg[1] ? addr.port, a = NetAddr(addr.ip, port.asInteger);
			var key = (a.ip ++ ":" ++ a.port).asSymbol, isNew = clients[key].isNil;
			clients[key] = [a, Main.elapsedTime];
			if(isNew, { ("RadFeed: client " ++ key).postln; this.sendStrips([a]) });
		}, '/radicles/hello');
		OSCdef(\radFeedBye, {|msg, time, addr|
			clients.keysValuesDo{|k, v| if(v[0].ip == addr.ip and: { v[0].port == (msg[1] ? addr.port).asInteger }, { clients.removeAt(k) }) };
		}, '/radicles/bye');
		OSCdef(\radFeedAsk, {|msg, time, addr| this.sendStrips }, '/radicles/ask');
		OSCdef(\radFeedCmd, {|msg, time, addr|
			var text = msg[1].asString;
			{
				if(Radicles.cW.notNil, {
					Radicles.cW.callFunc(text);
					this.send(['/radicles/posted', text]);
				}, { "RadFeed: no call window (Radicles.start)".warn });
			}.defer;
		}, '/radicles/cmd');
		OSCdef(\radFeedMeter, {|msg| meters = msg.copyToEnd(3) }, '/radFeedMeter');
		task.stop;
		task = Routine({ loop { this.tick; rate.reciprocal.wait } }).play(AppClock);
		("RadFeed: listening on port " ++ NetAddr.langPort).postln;
	}

	*stop {
		task.stop; task = nil;
		[\radFeedHello, \radFeedBye, \radFeedAsk, \radFeedCmd, \radFeedMeter].do{|k| OSCdef(k).free };
		meterSynth !? { meterSynth.free }; meterSynth = nil;
		structure = nil;
	}

	*az { ^Radicles.aZ }

	*names { ^this.az !? {|a| a.mixTrackNames } ? [] }

	// kind and the address a typed command uses: track1 -> [track, "t 1"]
	*kindAddr {|name|
		var s = name.asString, num = s.select(_.isDecDigit);
		^case
		{ s.beginsWith("track") } { [\track, "t " ++ num] }
		{ s.beginsWith("bus") } { [\bus, "b " ++ num] }
		{ s == "master" } { [\master, "m"] }
		{ [\other, s] }
	}

	*send {|msg, to|
		(to ?? { clients.values.collect(_.first) }).do{|a| try { a.sendMsg(*msg) } };
	}

	*sendStrips {|to|
		var names = this.names, msg = ['/radicles/strips', names.size];
		names.do{|n|
			var spec = (this.az.getSpec(n, \volume) ? \db).asSpec, ka = this.kindAddr(n);
			msg = msg ++ [n, ka[0], ka[1], spec.minval.max(-90), spec.maxval];
		};
		this.send(msg, to);
	}

	*tick {
		var names = this.names, now = Main.elapsedTime, state;
		if(clients.isNil, { ^this });
		clients.keysValuesDo{|k, v| if(now - v[1] > timeout, { clients.removeAt(k); ("RadFeed: dropped " ++ k).postln }) };
		if(names != structure, {
			structure = names.copy;
			this.sendStrips;
			this.makeMeters;
		});
		if(clients.isEmpty or: { names.isEmpty }, { ^this });
		state = ['/radicles/state'];
		names.do{|n, i|
			// the mixer window reads getKeysValues: the node map, else the control's default
			var kv = Ndef(n).getKeysValues, vol, mute;
			vol = kv.detect{|x| x[0] == \volume } !? {|x| x[1] };
			mute = kv.detect{|x| x[0] == \mute } !? {|x| x[1] };
			if(vol.isNumber.not, { vol = "mod" });
			mute = if(mute.isNumber, { mute }, { this.az.muteStates !? {|m| m[i] } ? 0 });
			state = state ++ [vol, mute, (this.az.soloStates !? {|s| s[i] } ? 0)];
		};
		this.send(state);
		if(meters.notNil and: { meters.size == names.size }, {
			this.send(['/radicles/meters'] ++ meters.collect{|a| a.max(1e-5).ampdb.round(0.1) });
		});
	}

	// one synth at the end of the server reading each strip's space bus (the
	// bus the mixer window's meters read), peak over 1/rate seconds
	*makeMeters {
		var server = Server.default, buses;
		meterSynth !? { meterSynth.free }; meterSynth = nil; meters = nil;
		if(server.serverRunning.not or: { structure.isEmpty }, { ^this });
		buses = structure.collect{|n| Ndef(("space" ++ n.asString.capitalise).asSymbol).bus };
		if(buses.any(_.isNil), { structure = nil; ^this }); // not ready yet: retry next tick
		fork {
			SynthDef(\radFeedMeter, {
				var trig = Impulse.ar(rate), peaks;
				peaks = buses.collect{|b|
					var in = In.ar(b.index, b.numChannels).asArray;
					in.collect{|c| Peak.ar(c, Delay1.ar(trig)) }.reduce(\max)
				};
				SendReply.ar(trig, '/radFeedMeter', peaks);
			}).add;
			server.sync;
			meterSynth = Synth.tail(RootNode(server), \radFeedMeter);
		};
	}
}
