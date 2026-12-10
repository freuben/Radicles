// EXPLORE (throwaway): client A, a mixer view in a SECOND sclang that knows
// nothing of Radicles: it draws what RadFeed sends and sends typed commands
// back. Run from a terminal (see README):
//   sclang explore/client-sc.scd [radiclesPort] [radiclesHost] [seconds]
(
var argv = thisProcess.argv, port = (argv[0] ? 57120).asInteger, host = argv[1] ? "127.0.0.1";
var life = argv[2] !? (_.asFloat), radicles = NetAddr(host, port);
var win, strips = [], build, keepAlive, held = Set[];
var green = Color(0.3, 0.8, 0.4), mutedCol = Color(0.9, 0.6, 0.2), bg = Color.grey(0.12);

win = Window("Radicles (feed client)", Rect(100, 100, 400, 360)).background_(bg).front;
win.onClose = { radicles.sendMsg('/radicles/bye'); keepAlive.stop; OSCdef(\fs).free; OSCdef(\fst).free; OSCdef(\fm).free;
	if(life.notNil, { 0.exit }) };

// rebuild the strips whenever the structure arrives
build = {|msg|
	var n = msg[1], layout;
	strips = n.collect{|i|
		var name, kind, addr, lo, hi, strip;
		#name, kind, addr, lo, hi = msg[2 + (i * 5) .. 6 + (i * 5)];
		strip = (name: name, kind: kind, addr: addr.asString, spec: ControlSpec(lo, hi, \db));
		strip[\label] = StaticText().string_(name).stringColor_(Color.white).align_(\center).font_(Font("Monaco", 10));
		strip[\db] = StaticText().string_("").stringColor_(Color.white).align_(\center).font_(Font("Monaco", 9));
		strip[\meter] = LevelIndicator().fixedWidth_(10).warning_(0.8).critical_(0.97).meterColor_(green).warningColor_(Color.yellow).criticalColor_(Color.red);
		strip[\fader] = Slider().fixedWidth_(22).background_(Color.grey(0.25));
		strip[\fader].mouseDownAction = { held.add(name) };
		strip[\fader].mouseUpAction = { held.remove(name) };
		strip[\fader].action = {|sl|
			var v = strip[\spec].map(sl.value).round(0.5);
			strip[\db].string = v.asString;
			radicles.sendMsg('/radicles/cmd', "vol " ++ strip[\addr] ++ " " ++ v);
		};
		strip[\mute] = Button().states_([["M", Color.white, Color.grey(0.3)], ["M", Color.black, mutedCol]])
		.action_({|b| radicles.sendMsg('/radicles/cmd', ["unmute ", "mute "][b.value] ++ strip[\addr]) });
		strip[\solo] = if(kind == \master, { View().fixedSize_(Size(25, 20)) }, {
			Button().states_([["S", Color.white, Color.grey(0.3)], ["S", Color.black, Color.yellow]])
			.action_({|b| radicles.sendMsg('/radicles/cmd', ["unsolo ", "solo "][b.value] ++ strip[\addr]) }) });
		strip[\view] = View().background_(if(kind == \master, Color.grey(0.2), Color.grey(0.16))).layout_(
			VLayout(strip[\db], HLayout(strip[\fader], strip[\meter]), HLayout(strip[\mute], strip[\solo]), strip[\label]).margins_(4));
		strip
	};
	win.layout = HLayout(*strips.collect(_[\view])).margins_(6).spacing_(6);
	win.setInnerExtent(max(200, strips.size * 80), 360);
};

OSCdef(\fs, {|msg| { build.(msg) }.defer }, '/radicles/strips');

OSCdef(\fst, {|msg| {
	if(win.isClosed.not and: { msg.size - 1 == (strips.size * 3) }, {
		strips.do{|s, i|
			var vol = msg[1 + (i * 3)], mute = msg[2 + (i * 3)], solo = msg[3 + (i * 3)];
			if(vol.isNumber, {
				if(held.includes(s[\name]).not, { s[\fader].value = s[\spec].unmap(vol); s[\db].string = vol.round(0.1).asString });
				s[\fader].enabled = true;
			}, { s[\fader].enabled = false; s[\db].string = vol.asString });
			s[\mute].value = mute.asInteger.clip(0, 1);
			if(s[\solo].respondsTo(\value_) and: { s[\solo].isKindOf(Button) }, { s[\solo].value = solo.asInteger.clip(0, 1) });
		};
	});
}.defer }, '/radicles/state');

OSCdef(\fm, {|msg| {
	if(win.isClosed.not and: { msg.size - 1 == strips.size }, {
		strips.do{|s, i| var db = msg[1 + i]; s[\meter].value = db.linlin(-60, 0, 0, 1); s[\meter].peakLevel = db.linlin(-60, 0, 0, 1) };
	});
}.defer }, '/radicles/meters');

// register, and repeat (the feed forgets clients it has not heard from)
keepAlive = fork { loop { radicles.sendMsg('/radicles/hello'); 5.wait } };
("client: talking to Radicles at " ++ host ++ ":" ++ port ++ ", listening on " ++ NetAddr.langPort).postln;
if(life.notNil, { AppClock.sched(life, { win.close; nil }) });
)
