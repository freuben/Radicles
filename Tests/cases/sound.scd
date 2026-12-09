// Is there sound? (Dec 2026) The snapshot tests compare the code a command
// posts, so they pass even if the result is silence. Other cases check the
// sound after the commands they test (block-units, fade, load-transition...);
// these check what no other test plays a source for. Their posted code is
// not compared (snapshot: false): only the sound decides. The helpers
// (~radSound, ~radSilent) are in RadTest.scd.

// a sound file looped and played: heard on its block, its track and the master
~radTest.("files-sound",
	setup: ["start 2"],
	cmds: [["lp 1 drums1", 3], ["pl 2 drums1", 3]],
	check: { ~radSound.([\block1, \track1, \block2, \track2, \master]) },
	snapshot: false
);

// mute silences a track (and what it sends to the master); unmute brings it back
~radTest.("mute-and-unmute",
	setup: ["start 2", "blk 1 sine"],
	code: {
		~radSndBefore = ~radSound.([\track1, \master]);
		Radicles.cW.callFunc("mute t 1"); 0.5.wait;
		~radSndMuted = ~radSilent.([\track1, \master]);
		~radSndBlock = ~radSound.(\block1);
		Radicles.cW.callFunc("unmute t 1"); 0.5.wait;
		~radSndBack = ~radSound.([\track1, \master]) },
	check: {
		case
		{ ~radSndBefore != true } { "before mute: " ++ ~radSndBefore }
		{ ~radSndMuted != true } { "after mute t 1: " ++ ~radSndMuted }
		{ ~radSndBlock != true } { "the block stopped when its track was muted: " ++ ~radSndBlock }
		{ ~radSndBack != true } { "after unmute t 1: " ++ ~radSndBack }
		{ true }
	},
	snapshot: false
);

// solo is at the master's input: soloing a silent track silences the master;
// unsolo brings the playing track back, and soloing it keeps it
~radTest.("solo",
	setup: ["start 2", "blk 1 sine"],
	code: {
		~radSndBefore = ~radSound.(\master);
		//the master's input is rebuilt with a crossfade (its fade time, 0.5 s)
		Radicles.cW.callFunc("solo t 2"); 1.wait;
		~radSndSolo2 = ~radSilent.(\master);
		Radicles.cW.callFunc("unsolo t 2"); 1.wait;
		~radSndBack = ~radSound.(\master);
		Radicles.cW.callFunc("solo t 1"); 1.wait;
		~radSndSolo1 = ~radSound.(\master) },
	check: {
		case
		{ ~radSndBefore != true } { "before solo: " ++ ~radSndBefore }
		{ ~radSndSolo2 != true } { "after solo t 2 (silent track): " ++ ~radSndSolo2 }
		{ ~radSndBack != true } { "after unsolo t 2: " ++ ~radSndBack }
		{ ~radSndSolo1 != true } { "after solo t 1 (playing track): " ++ ~radSndSolo1 }
		{ true }
	},
	snapshot: false
);

// a send makes sound on the bus
~radTest.("send-sounds-on-bus",
	setup: ["start 2 1", "blk 1 sine"],
	cmds: [["snd t 1 1 1 -6", 2]],
	check: { ~radSound.([\bus1, \track1, \master]) },
	snapshot: false
);

// sndry: the send makes sound on the bus too (the track's own output to the
// master goes off; the master still has the bus)
~radTest.("sndry-sounds-on-bus",
	setup: ["start 2 1", "blk 1 sine"],
	cmds: [["sndry t 1 1 1 0", 2]],
	check: { ~radSound.([\bus1, \master]) },
	snapshot: false
);

// a track removed: the others still sound, on their tracks and the master
~radTest.("t-rm-others-still-sound",
	setup: ["start 3", "blk 1 sine", "blk 3 sine"],
	cmds: [["t rm 2", 6]],
	check: { ~radSound.([\track1, \track3, \master]) },
	snapshot: false
);
