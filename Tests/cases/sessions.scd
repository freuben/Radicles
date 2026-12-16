// Sessions: does `save` + `load` bring a session back? (audit of 30 Oct 2026,
// kept as regression tests for the Sessions and Scenes work)
// Each scenario is a pair of tests, run in separate sclang processes like a
// real save, quit, restart and load:
//   <name>-save : builds a session, saves it with `save`, writes a fingerprint
//   <name>-load : starts fresh, loads it with `load ... run`, compares
// The fingerprint covers mixer layout, every Ndef's control values, effects,
// blocks, buffers, HID mappings, tempo, libraries and the call window text.
// A failing load test lists what came back different. Gaps that are known
// (not saved yet) are marked `known`, so they show as KNOWN, not FAIL.
// The pairs depend on each other: run the whole case, in order.

// The fingerprint (~radFp) and the pair (~radAuditPair) are shared with
// sessions-step6.scd: Tests/fixtures/sessions-fingerprint.scd.
(~radTestDir +/+ "fixtures/sessions-fingerprint.scd").load;

// 1. Mixer: volumes, pan, trim, mute, solo, a send, bus and master levels
~radAuditPair.("mixer", ["start 3 1", "vol t 1 -10", "pan t 2 0.5", "trim [1,3] 5",
	"mute t 3", "solo t 1", "snd t 1 1 1 -6", "vol b 1 -3", "vol m -2"]);

// 2. Effects on a track (two slots), a bus and the master, with a setting
~radAuditPair.("fx", ["start 2 1", "fx t 1 pch", "fxset t 1 1 pitchRatio 0.5", "fx t 1 2 dl1",
	"fx b 1 pch", "fx m pch"]);

// 3. Modulation of an effect argument and of a mixer volume
~radAuditPair.("mod", ["start 2 1", "fx t 1 pch", "fxset t 1 1 pitchRatio sin",
	"modfxset 1 1 [freq, 5]", "vol t 2 sin"]);

// 4. Blocks with settings, one playing a sound file
~radAuditPair.("blocks", ["start 3 1", "blk 1 sinekey", "blksetn 1 [key, 5, oct, 2]",
	["pl 2 drums1", 3], "blk 3 sine", "blkset 3 freq 300"]);

// 5. Modulation of a block argument
~radAuditPair.("blockmod", ["start 2", "blk 1 sine", "blkset 1 freq sin",
	"modblkset 1 freq [freq, 5]"], known: "a modulator's own settings are not saved (Sessions and Scenes)");

// 6. Buffers: a looped sound file and a wavetable block
~radAuditPair.("buffers", ["start 2", ["lp 1 drums1", 3], ["blk 2 osc1 sine1harm6", 3]],
	known: "wavetable blocks fail to reload: runLiveBlocks passes the wavetable name (Sessions and Scenes)");

// 7. Tempo
~radAuditPair.("tempo", ["start 2", "clock", "bpm 80"], known: "tempo is not saved (Sessions and Scenes)");

// 8. Sends, including a send that leaves the master path (sndry)
~radAuditPair.("sends", ["start 3 1", "snd t 1 1 1 -6", "sndry t 2 1 1 -3"]);

// 9. A track added after start (stereo); saved since step 3 PR 1 (t add
// keeps mixTrackNames up to date, which saving reads)
~radAuditPair.("addtrack", ["start 2", "t add 2", "vol t 3 -5"]);

// 10. Solo
~radAuditPair.("solo", ["start 2", "solo t 1"]);

// 11. Selected libraries
~radAuditPair.("libs", ["start 2", "imp [Main, MarkLib]"],
	known: "selected libraries are not saved (Sessions and Scenes)");

// 12. Loading into a session that is already running (different layout and effects)
~radAuditPair.("over", ["start 2 1", "fx t 1 pch", "vol t 2 -12"],
	["start 3", "fx t 3 dl1", "vol t 1 -20", ["load radaudit_over run", 15]],
	known: "load only acts on a fresh start (Sessions and Scenes, phase 3)");

// 13. The master's limiter (clip2 on spaceMaster) after loading (fixed in PR #65)
~radTest.("load-keeps-limiter",
	setup: [["load radaudit_fx run", 15]],
	check: {
		Ndef('spaceMaster').objects.size > 1
			or: { "spaceMaster has no limiter after load (rebuilt by mapOutFunc without it)" }
	});

// 14. The session's times: mixlag, ctllag, fxlag and blklag, and the times single controls
// were given (vollag, trimlag, panlag, sndlag). The load test puts the two
// mixer-wide times back to their defaults first, so the session must bring
// them.
~radTest.("times-save",
	setup: ["mixlag 1", "start 2 1", ["snd t 1 1 1 -6", 2], "vollag t 1 2", "trimlag t 2 3",
		"panlag t 1 1.5", "sndlag t 1 4", "ctllag 0.02", "fxlag 2", "blklag 3", "pan m 0.25 0.05",
		//(a last move of the send over the short time: the time of a control's last
		//move is not kept, and is the short time after a load)
		["sndset t 1 1 -9 0.05", 1], ["save radaudit_times", 2]],
	check: { ~radAuditSaved = true; ~radFpSave.("times") },
	teardown: {
		Radicles.ctlLag = 0.05; Radicles.mixLag = 0.05; Radicles.fxLag = 0.5; Radicles.blkLag = 0.5;
		if(~radAuditSaved != true, {
			try { PresetFile.remove(\radicles, \radaudit_times, false, path: 0, post: false) };
			~radSessionFolderClean.("radaudit_times") }) });
~radTest.("times-load",
	setup: [["load radaudit_times run", 15]],
	check: {
		var same = ~radFpCompare.("times");
		case
		{ same != true } { same }
		//(the effects' and the blocks' lag times: fxlag N, blklag N)
		{ Radicles.fxLag != 2 } { "fxlag after the load: " ++ Radicles.fxLag }
		{ Radicles.blkLag != 3 } { "blklag after the load: " ++ Radicles.blkLag }
		{ true }
	},
	teardown: { Radicles.ctlLag = 0.05; Radicles.mixLag = 0.05; Radicles.fxLag = 0.5; Radicles.blkLag = 0.5 });
