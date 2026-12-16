// Commands typed with the mixer window open take other paths than without
// it (found by Federico on 18 Nov 2026: all three passed without the window).

~radTest.("gui-blk-rm",
	setup: ["start 3", "mix", "blk 1 sine", "blk 2 sine", "blk 3 sine"],
	cmds: [["blk rm 2", 2], ["blk rm 1", 2]],
	gui: true,
	check: { (Block.ndefs.collect(_.key) == [\block3]) or: { "blocks: " ++ Block.ndefs.collect(_.key).cs } }
);
~radTest.("gui-t-rm",
	setup: ["start 5", "mix", "blk 1 sine", "blk 3 sine", "blk 5 sine"],
	cmds: [["t rm 3", 6], ["t rm", 6]],
	gui: true,
	// the level meters ran on while the window was rebuilt: ERROR 'at' not understood
	check: { (Radicles.aZ.mixTrackNames.select{|n| n.asString.beginsWith("track") } == [\track1, \track2, \track4])
		or: { "tracks: " ++ Radicles.aZ.mixTrackNames.cs } }
);
~radTest.("gui-snd-level",
	setup: ["start 3 3", "mix"],
	cmds: [["snd t 1 1 1", 2], ["snd t 3 1 3 -12", 2]],
	gui: true,
	check: { (Ndef(\busIn3).get(\volTrack3) == -12) or: { "volTrack3: " ++ Ndef(\busIn3).get(\volTrack3) } }
);

// 5b piece 5: a send is made by the engine, window or no window. A send
// chosen in a strip's send menu calls the engine as `snd` does: the same
// code is posted (apart from the source), and the send is in the engine.
// A typed `snd` is shown: the menu shows the bus, the knob the level.

// a strip's send menus and knobs in the window, by its name
~radSendViews = {|name|
	Radicles.aZ.instVarAt(\stripViews) !? {|v| v[name] } !? {|v| [v[\sendMenus], v[\sendKnobs]] }
};
// choose a bus (a String, "" for none) in a strip's send menu, as a click does
~radSendChoose = {|name, slot, item|
	{ var menu = ~radSendViews.(name)[0][slot - 1]; menu.valueAction = menu.items.indexOfEqual(item) }
};

~radTest.("gui-send-menu-chosen",
	setup: ["start 2 1", "mix"],
	code: {
		var type = {|cmd| { Radicles.cW.callFunc(cmd) } };
		1.wait;
		~radChosen = ~radStripRun.([~radSendChoose.(\track1, 1, "bus1")]);
		~radChosenSends = Radicles.aZ.stripAt(\track1, \sends) !? {|s| s.keys.asArray };
		~radChosen = ~radChosen ++ ~radStripRun.([~radSendChoose.(\track1, 1, "")]);
		~radChosenAfter = Radicles.aZ.stripAt(\track1, \sends);
		Radicles.cW.callFunc("nomix"); 2.wait;
		~radTyped = ~radStripRun.(["snd t 1 1 1", "snd t 1 1 0"].collect(type));
	},
	check: {
		var lines = {|r| r[\posted].collect(_[0]) }, sources = {|rs| rs.collect{|r| r[\posted].collect(_[1]) }.flat.asSet };
		var i;
		case
		{ ~radSendViews.(\track1).isNil } { "no send menus for track1" }
		{ ~radChosenSends != [\bus1] } { "after choosing bus1, track1 sends to " ++ ~radChosenSends.cs }
		{ ~radChosenAfter.notNil } { "after choosing none, track1 sends to " ++ ~radChosenAfter.cs }
		{ (i = ~radChosen.detectIndex{|r, i| lines.(r) != lines.(~radTyped[i]) }).notNil } {
			"chosen in the menu, posted " ++ lines.(~radChosen[i]).cs ++ "; typed " ++ lines.(~radTyped[i]).cs }
		{ lines.(~radChosen[0]).isEmpty } { "choosing bus1 posted nothing" }
		{ sources.(~radChosen) != Set[\menu] } { "chosen, sources " ++ sources.(~radChosen).cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// a typed snd is shown in the window: the menu shows the bus, the knob the level
~radTest.("gui-snd-shown",
	setup: ["start 2 2", "mix"],
	cmds: [["snd t 1 1 2 -6", 2]],
	check: {
		var views = ~radSendViews.(\track1), spec = Radicles.aZ.getSpec(\bus2, \volume).asSpec;
		case
		{ views.isNil } { "no send menus for track1" }
		{ views[0][0].item != "bus2" } { "the first send menu shows " ++ views[0][0].item.cs }
		{ (views[1][0].value - spec.unmap(-6)).abs > 1e-4 } {
			"the knob shows " ++ spec.map(views[1][0].value) ++ " dB, the send is at " ++ Ndef(\busIn2).get(\volTrack1) }
		{ views[0][1].item != "" } { "the second send menu shows " ++ views[0][1].item.cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// a bus not made yet, chosen in a menu that shows a send: the bus is made and
// takes that send's place, as before
~radTest.("gui-send-menu-new-bus-replaces",
	setup: ["start 2 1", "mix", ["snd t 1 1 1 -6", 2]],
	code: {
		1.wait;
		~radSendChoose.(\track1, 1, "bus2").value;
		8.wait;
	},
	check: {
		var sends = Radicles.aZ.stripAt(\track1, \sends) !? {|s| s.keys.asArray };
		case
		{ Radicles.aZ.mixTrackNames.includes(\bus2).not } { "bus 2 was not made: " ++ Radicles.aZ.mixTrackNames.cs }
		{ sends != [\bus2] } { "track1 sends to " ++ sends.cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// 5b piece 3: mute, solo and rec do the work in the engine, window or no
// window; the window is told and shows it, and its buttons call the engine
// as a command does. What is posted is the same with the window open or
// closed, typed or clicked (apart from the source), once per change.

// the mixer window's button for a strip, by name (nil if there is none)
~radStripButton = {|name, key|
	Radicles.aZ.instVarAt(\stripViews) !? {|v| v[name] } !? {|v| v[key] }
};
// what the strips have, read from the engine
// inMaster's text: after the first solo of a session it reads `Ndef.ar(...) * 1`
// for an unsoloed strip, before it `Ndef.ar(...)`; the same sound, so " * 1"
// is left out (the window half of a test runs before the solos, the other after)
~radStripState = {
	var az = Radicles.aZ;
	(mute: az.muteStates, solo: az.soloStates, rec: az.recStates,
		off: Ndef(\master).get(\off),
		inMaster: Ndef(\inMaster).source.cs.replace(" * 1,", ",").replace(" * 1]", "]"))
};
// what the window shows (nil where there is no button, or it is closed:
// after nomix the old buttons are still listed)
~radStripShown = {
	var az = Radicles.aZ;
	[\mute, \solo, \rec].collect{|key|
		az.mixTrackNames.collect{|name|
			~radStripButton.(name, key) !? {|b| if(b.isClosed, { nil }, { b.value }) } } }
};
// run each action (a function), wait until nothing more is posted; what it
// posted (code and source) and the strips' state after it
~radStripRun = {|actions|
	var posted = List.new, before = Radicles.postCapture, result;
	Radicles.postCapture = {|str, channel, source| posted.add([str, source]); before.value(str, channel, source) };
	result = actions.collect{|action|
		var last;
		posted.clear;
		action.value;
		// quiet for a second (the solo's master line comes after a fade)
		last = posted.size;
		block{|break| 100.do{ 1.wait; if(posted.size == last, { break.value }); last = posted.size } };
		0.2.wait; //(the window shows it on the GUI clock)
		(posted: posted.asArray.copy, state: ~radStripState.(), shown: ~radStripShown.())
	};
	Radicles.postCapture = before;
	result
};
~radStripCmds = ["mute t 1", "solo b 1", "recen t 2", "unmute t 1", "unsolo b 1", "recdis t 2"];
~radStripTyped = { ~radStripCmds.collect{|cmd| { Radicles.cW.callFunc(cmd) } } };
// the window shows what the engine has
~radStripShowsState = {|r|
	var shown = r[\shown];
	(shown[0] == r[\state][\mute]) and: { shown[2] == r[\state][\rec] }
	and: { shown[1].drop(-1) == r[\state][\solo].drop(-1) } and: { shown[1].last.isNil }
};

// typed with the window open: the button shows it, and the code is posted
// once, as without the window
~radTest.("gui-strip-typed",
	setup: ["start 2 1", "mix"],
	code: {
		1.wait;
		~radWithWin = ~radStripRun.(~radStripTyped.());
		Radicles.cW.callFunc("nomix"); 2.wait;
		~radNoWin = ~radStripRun.(~radStripTyped.());
	},
	check: {
		var i;
		case
		{ ~radStripButton.(\track1, \mute).isNil } { "no mute button for track1" }
		{ (i = ~radWithWin.detectIndex{|r, i| r[\posted] != ~radNoWin[i][\posted] }).notNil } {
			"'" ++ ~radStripCmds[i] ++ "' posted " ++ ~radWithWin[i][\posted].cs ++ " with the window, "
			++ ~radNoWin[i][\posted].cs ++ " without" }
		{ (i = ~radWithWin.detectIndex{|r, i| r[\state] != ~radNoWin[i][\state] }).notNil } {
			"after '" ++ ~radStripCmds[i] ++ "': " ++ ~radWithWin[i][\state].cs ++ " with the window, "
			++ ~radNoWin[i][\state].cs ++ " without" }
		{ (i = ~radWithWin.detectIndex{|r| ~radStripShowsState.(r).not }).notNil } {
			"after '" ++ ~radStripCmds[i] ++ "' the window shows " ++ ~radWithWin[i][\shown].cs
			++ ", the engine has " ++ ~radWithWin[i][\state].cs }
		{ ~radWithWin[0][\posted] != [["Ndef('track1').set('mute', 1);", \typed]] } {
			"mute t 1 posted " ++ ~radWithWin[0][\posted].cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// clicked in the window: the engine's state and the posted code are as when
// typed, apart from the source
~radTest.("gui-strip-clicked",
	setup: ["start 2 1", "mix"],
	code: {
		var click = {|name, key, value| { ~radStripButton.(name, key).valueAction = value } };
		1.wait;
		~radClicked = ~radStripRun.([click.(\track1, \mute, 1), click.(\bus1, \solo, 1), click.(\track2, \rec, 1),
			click.(\track1, \mute, 0), click.(\bus1, \solo, 0), click.(\track2, \rec, 0)]);
		Radicles.cW.callFunc("nomix"); 2.wait;
		~radNoWin = ~radStripRun.(~radStripTyped.());
	},
	check: {
		var i, lines = {|r| r[\posted].collect(_[0]) }, sources = {|rs| rs.collect{|r| r[\posted].collect(_[1]) }.flat.asSet };
		case
		{ ~radStripButton.(\track1, \mute).isNil } { "no mute button for track1" }
		{ (i = ~radClicked.detectIndex{|r, i| lines.(r) != lines.(~radNoWin[i]) }).notNil } {
			"clicking for '" ++ ~radStripCmds[i] ++ "' posted " ++ lines.(~radClicked[i]).cs ++ ", typed "
			++ lines.(~radNoWin[i]).cs }
		{ (i = ~radClicked.detectIndex{|r, i| r[\state] != ~radNoWin[i][\state] }).notNil } {
			"after clicking for '" ++ ~radStripCmds[i] ++ "': " ++ ~radClicked[i][\state].cs ++ ", typed "
			++ ~radNoWin[i][\state].cs }
		{ sources.(~radClicked) != Set[\button] } { "clicked, sources " ++ sources.(~radClicked).cs }
		{ sources.(~radNoWin) != Set[\typed] } { "typed, sources " ++ sources.(~radNoWin).cs }
		{ (i = ~radClicked.detectIndex{|r| ~radStripShowsState.(r).not }).notNil } {
			"after clicking for '" ++ ~radStripCmds[i] ++ "' the window shows " ++ ~radClicked[i][\shown].cs
			++ ", the engine has " ++ ~radClicked[i][\state].cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// a mute set straight on the Ndef (from the IDE) tells nobody: the window
// compares at its meters' rate and shows it
~radTest.("gui-mute-set-on-the-ndef",
	setup: ["start 2", "mix"],
	code: {
		1.wait;
		Ndef(\track1).set(\mute, 1); 1.5.wait;
		~radShownOn = ~radStripButton.(\track1, \mute) !? {|b| b.value };
		Ndef(\track1).set(\mute, 0); 1.5.wait;
		~radShownOff = ~radStripButton.(\track1, \mute) !? {|b| b.value };
	},
	check: {
		((~radShownOn == 1) and: { ~radShownOff == 0 })
		or: { "the button showed " ++ ~radShownOn.cs ++ " after mute 1, " ++ ~radShownOff.cs ++ " after mute 0" }
	},
	snapshot: false,
	gui: true
);

// the master's M and R buttons: the master is found by its name (it has no
// number), and building the window posts nothing (it presses no button)
~radTest.("gui-master-buttons-clicked",
	setup: ["start 2"],
	code: {
		var click = {|key, value| { ~radStripButton.(\master, key).valueAction = value } };
		~radMaster = ~radStripRun.([{ Radicles.cW.callFunc("mix") }, click.(\mute, 1),
			click.(\rec, 0), click.(\rec, 1), click.(\mute, 0)]);
	},
	check: {
		var r = ~radMaster, said = (~radSaid ? []).select{|str| str.contains("not found") };
		case
		{ ~radStripButton.(\master, \mute).isNil } { "no mute button for the master" }
		{ r[0][\posted].notEmpty } { "building the window posted " ++ r[0][\posted].cs }
		{ r[1][\posted] != [["Ndef('master').set('mute', 1);", \button]] } { "M posted " ++ r[1][\posted].cs }
		{ r[1][\state][\mute].last != 1 } { "the master is not muted: " ++ r[1][\state].cs }
		{ r[2][\posted].notEmpty or: { r[3][\posted].notEmpty } } { "R posted " ++ (r[2][\posted] ++ r[3][\posted]).cs }
		{ r[2][\state][\rec].last != 0 or: { r[3][\state][\rec].last != 1 } } {
			"the master's rec: " ++ r[2][\state][\rec].cs ++ " then " ++ r[3][\state][\rec].cs }
		{ r[4][\posted] != [["Ndef('master').set('mute', 0);", \button]] } { "M again posted " ++ r[4][\posted].cs }
		{ said.notEmpty } { "said: " ++ said.first }
		{ r.detect{|x| ~radStripShowsState.(x).not }.notNil } {
			"the window shows " ++ r.detect{|x| ~radStripShowsState.(x).not }[\shown].cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// the window rebuilt (a track added, then mix again): the new window's buttons
// follow, each line is posted once, one listener only, none after nomix
~radTest.("gui-strip-after-rebuild",
	setup: ["start 2 1", "mix"],
	code: {
		var type = {|cmd| { Radicles.cW.callFunc(cmd) } };
		1.wait;
		~radRebuilt = ~radStripRun.(["t add", "mix", "mute t 3", "solo t 1", "recen t 2"].collect(type));
		~radListeners = Radicles.aZ.dependants.size;
		~radClosed = ~radStripRun.(["nomix", "mute t 1"].collect(type));
		~radListenersAfter = (Radicles.aZ.dependants ? []).size;
	},
	check: {
		var r = ~radRebuilt, solo = r[3][\posted].collect(_[0]);
		case
		{ ~radStripButton.(\track3, \mute).isNil } { "no mute button for track3" }
		{ r[2][\posted] != [["Ndef('track3').set('mute', 1);", \typed]] } { "mute t 3 posted " ++ r[2][\posted].cs }
		{ solo.isEmpty or: { solo.asSet.size != solo.size } } { "solo t 1 posted " ++ solo.cs }
		{ r[4][\posted].notEmpty } { "recen t 2 posted " ++ r[4][\posted].cs }
		{ r[2..4].detect{|x| ~radStripShowsState.(x).not }.notNil } {
			"the window shows " ++ r[2..4].detect{|x| ~radStripShowsState.(x).not }[\shown].cs
			++ ", the engine has " ++ r[2..4].detect{|x| ~radStripShowsState.(x).not }[\state].cs }
		{ ~radListeners != 1 } { "listeners after two rebuilds: " ++ ~radListeners }
		{ ~radListenersAfter != 0 } { "listeners after nomix: " ++ ~radListenersAfter }
		{ ~radClosed[1][\posted] != [["Ndef('track1').set('mute', 1);", \typed]] } {
			"mute t 1 after nomix posted " ++ ~radClosed[1][\posted].cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// a click on track 2's M button after `t rm 1` is typed and before the window
// is rebuilt: the button calls the engine by the strip's name, so track 2 is
// muted (by place it would be track 3, now second). Whenever the click lands,
// track 2 is still there: no timing in it.
~radTest.("gui-click-while-a-track-is-removed",
	setup: ["start 3", "mix"],
	code: {
		var button;
		1.wait;
		button = ~radStripButton.(\track2, \mute);
		~radRemoved = ~radStripRun.([{ Radicles.cW.callFunc("t rm 1"); button !? { button.valueAction = 1 } }]);
	},
	check: {
		var muteLines = ~radRemoved[0][\posted].select{|p| p[0].contains("set('mute'") };
		case
		{ Radicles.aZ.mixTrackNames.includes(\track1) } { "track 1 was not removed" }
		{ Ndef(\track2).get(\mute) != 1 } { "track 2 is not muted" }
		{ Ndef(\track3).get(\mute) == 1 } { "track 3 was muted" }
		{ muteLines != [["Ndef('track2').set('mute', 1);", \button]] } { "posted " ++ muteLines.cs }
		{ ~radStripShowsState.(~radRemoved[0]).not } { "the window shows " ++ ~radRemoved[0][\shown].cs
			++ ", the engine has " ++ ~radRemoved[0][\state].cs }
		{ true }
	},
	snapshot: false,
	gui: true
);

// 5b piece 4 (Federico, 11 Dec 2026): a preset or session load sets solo and
// record arm on the strips' records and tells, as the commands do; the
// window's S and R buttons follow without the window being rebuilt (the
// buttons are the same ones). Set here as a load sets them.
~radTest.("gui-strip-load-shows",
	setup: ["start 2 1", "mix"],
	code: {
		var az = Radicles.aZ;
		1.wait;
		~radLoadButtons = [~radStripButton.(\track1, \solo), ~radStripButton.(\track2, \rec)];
		az.restoreSoloStates([1, 0, 0, 0]);
		az.recStates = [0, 1, 0, 1];
		1.wait;
		~radLoadShown = ~radStripShown.();
		~radLoadSame = [~radStripButton.(\track1, \solo), ~radStripButton.(\track2, \rec)]
			.collect{|button, i| button.notNil and: { button === ~radLoadButtons[i] } };
	},
	check: {
		var az = Radicles.aZ;
		case
		{ az.soloStates != [1, 0, 0, 0] or: { az.recStates != [0, 1, 0, 1] } } {
			"the engine has solo " ++ az.soloStates.cs ++ ", rec " ++ az.recStates.cs }
		{ ~radLoadSame != [true, true] } { "the window was rebuilt, or has no buttons: " ++ ~radLoadSame.cs }
		{ ~radLoadShown[1] != [1, 0, 0, nil] or: { ~radLoadShown[2] != [0, 1, 0, 1] } } {
			"the window shows solo " ++ ~radLoadShown[1].cs ++ ", rec " ++ ~radLoadShown[2].cs }
		{ true }
	},
	snapshot: false,
	gui: true
);
