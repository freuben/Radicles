# Planes prototype: what it showed

*Prototype, branch `explore/planes`, 11 Dec 2026. Built by Opus from `BRIEF.md`. Never merged: a kept idea is rebuilt from `dev` with a design note and tests. To switch to the branch and back, see `README.md`.*

One DPlane, one APlane and one GPlane, heard through a block that follows them. A plane says *what*: a few values that change over time and hold what is true now. Sparks, sieves and points are not built.

## How it is built

- **A plane is one control-rate Ndef** with one channel per value: `Ndef('dpl1')` has `pitch`, `vel`, `dur`; `Ndef('apl1')` has `freq`, `amp`, `found`; `Ndef('gpl1')` has `val`. Its bus is the plane's buses.
- **DPlane and GPlane set their values from the language:** the Ndef's controls, set by a `Tdef` on the Radicles clock (the metronome's clock after `blk clock`, otherwise `TempoClock.default`). The `Tdef` starts on the next beat.
- **The APlane writes its values on the server:** `Pitch` and `Amplitude` on a track's output or an input.
- **A mapping is one small control-rate Ndef per block argument** (`dpl1_block1_freq`). It reads the plane's channels, applies the file's conversion, glides if the mapping says so, and is mapped to the argument with `Ndef('block1').set('freq', Ndef('dpl1_block1_freq'))`. That is how Radicles' modulators already work (`ModMap`), so the block, its window and the document treat it in the same way.
- **The conversion functions in a mapping file are posted as they are**, inside the mapping Ndef's code. The posted code reads like the file.
- **Stopping** a plane stops its `Tdef` (DPlane, GPlane) or pauses its Ndef (APlane). The buses keep their last values and a block that follows them stays where it is.
- **The commands** are in a file of their own, `Classes/Radicles/RadiclesCmdsPlanes.sc`. They are registered by one line in `RadiclesCmdsBase.sc` (`this.loadPlaneCmds;`). The old `Plane`, `APlane`, `GPlane` and `DPlane` stubs are replaced on this branch.

## The commands and the code they post

Taken from the cloud test snapshots (`Tests/snapshots/explore-planes/`). Each line is run as it is posted.

`dpl 1 midi tune`
```
Ndef('dpl1', {|pitch=60, vel=0, dur=1| [pitch, vel, dur] }).wakeUp;
Tdef('dpl1', { var notes = DPlane.notes("tune"); loop { notes.do{|n| Ndef('dpl1').set('pitch', n[0], 'vel', n[1], 'dur', n[2] / thisThread.clock.tempo); n[3].wait } } }).play(Plane.clock);
```

`plmap dpl1 block1 miditofreq`
```
Ndef('dpl1_block1_freq', { var p = Ndef('dpl1').kr(3); {|v| v.midicps}.(p[0]).lag({|v| v.min(1)}.(p[2])) });
Ndef('dpl1_block1_mul', { var p = Ndef('dpl1').kr(3); {|v| v / 127 * 0.4}.(p[1]).lag({|v| v.min(1)}.(p[2])) });
Ndef('block1').set('freq', Ndef('dpl1_block1_freq'), 'mul', Ndef('dpl1_block1_mul'));
```

`apl 1 pch track2` (`apl 1 pch in1` has `SoundIn.ar(0)` as its `in`)
```
Ndef('apl1', { var in = Mix(Ndef('track2').ar), freq, found, amp; # freq, found = Pitch.kr(in, minFreq: 60, maxFreq: 2000, median: 7); amp = Amplitude.kr(in, 0.01, 0.1).min(1); [Gate.kr(freq, found), amp, found] }).wakeUp;
```

`plmap apl1 block1 pitchtofreq`
```
Ndef('apl1_block1_freq', { var p = Ndef('apl1').kr(3); {|v| v}.(p[0]).lag(0.05) });
Ndef('apl1_block1_mul', { var p = Ndef('apl1').kr(3); {|v| (v * 2).min(0.5)}.(p[1]).lag(0.05) });
Ndef('block1').set('freq', Ndef('apl1_block1_freq'), 'mul', Ndef('apl1_block1_mul'));
```

`gpl 1 rand` (with a rate: `gpl 1 rand 8` waits `0.125`)
```
Ndef('gpl1', {|val=0| val }).wakeUp;
Tdef('gpl1', { loop { Ndef('gpl1').set('val', 1.0.rand); 1.wait } }).play(Plane.clock);
```

`gpl 1 rand weights1 8`
```
Ndef('gpl1', {|val=0| val }).wakeUp;
Tdef('gpl1', { loop { Ndef('gpl1').set('val', [0, 0.25, 0.5, 0.75, 1].wchoose([0.1, 0.2, 0.4, 0.2, 0.1])); 0.125.wait } }).play(Plane.clock);
```

`plmap gpl1 block1 val mul` (the quick form, unscaled)
```
Ndef('gpl1_block1_mul', { var p = Ndef('gpl1').kr(1).asArray; p[0] });
Ndef('block1').set('mul', Ndef('gpl1_block1_mul'));
```

`plmap gpl1 block1 randtofreq` when `freq` already followed `dpl1`: the old mapping goes first
```
Ndef('dpl1_block1_freq').clear;
Ndef('gpl1_block1_freq', { var p = Ndef('gpl1').kr(1).asArray; {|v| v.linexp(0, 1, 200, 800)}.(p[0]).lag(0.02) });
Ndef('block1').set('freq', Ndef('gpl1_block1_freq'));
```

`plunmap gpl1 block1` (the value is the one the block was following at that moment)
```
Ndef('block1').set('mul', 0.5);
Ndef('gpl1_block1_mul').clear;
```

`dpl 1 stop`, `gpl 1 stop`, `apl 1 stop`
```
Tdef('dpl1').stop;
Tdef('gpl1').stop;
Ndef('apl1').pause;
```

`plwin`
```
Plane.window;
```

What is wrong is said, in the same place: `// !! no plane called gpl9`, `// !! gpl1 has no value called pitch (it has val)`, `// !! block1 has no argument called amp (it has freq, phase, mul)`, `// !! block7 not found`, `// !! block1 does not follow gpl1`.

Two helpers stay in the posted code: `DPlane.notes("tune")` (the file's notes as `[pitch, vel, dur, delta]`) and `Plane.clock` (the Radicles clock). Everything else is plain JITLib.

## What each plane showed

**DPlane (`dpl 1 midi tune`): easy, and the most musical.** SimpleMIDIFile gives the notes with their times in ticks. Ticks divided by the file's division give beats, so the tune plays in beats on the Radicles clock and follows `bpm`. The file's own tempo is not used (a question below). Three choices were needed that the brief did not make:
- **Chords:** a plane holds one value per name, so when notes start together the last one is kept. A polyphonic plane needs points, or one plane per voice.
- **Rests:** `vel` goes to 0 in a rest, so a block whose loudness follows `vel` goes quiet.
- **`dur` in seconds** is the note's length in beats divided by the clock's tempo when the note starts.

The glide works as the brief hoped. `dur` becomes the lag time of the mapping (`.lag(...)` with a time that changes at each note). Long notes slide slowly into the next and short notes jump. The prototype's own tune, `tune`, is written by `DPlane.writeTune` the first time it is asked for. It is sixteen notes of long and short values, about 21 beats long.

**APlane (`apl 1 pch track2`): easy to build, and it needs ears.** One Ndef does `Pitch.kr` and `Amplitude.kr` on `Mix(Ndef('track2').ar)`. `freq` is held while no pitch is found (`Gate.kr`), so a block that follows it does not fall to a default in a breath. The thresholds (`minFreq: 60, maxFreq: 2000, median: 7`, `Pitch`'s default amplitude threshold) are guesses. They can only be checked by listening on the Mac. In the cloud the stand-in `marilyn1` is a 220 Hz tone, and the tests only check that the values are in range. **It listens after the track's fader**, so muting track 2 also silences the plane (a question below).

**GPlane (`gpl 1 rand`, `gpl 1 rand weights1`): trivial.** The weights are read from the data file when the command is typed and posted as code (`[0, 0.25, 0.5, 0.75, 1].wchoose([0.1, 0.2, 0.4, 0.2, 0.1])`), so the performer sees what it chooses from. The rate is in values a beat (`gpl 1 rand 4`); the default is 1.

**Mappings (`plmap`):** one Ndef per argument keeps everything readable, but it means many Ndefs: three for `miditofreq`. A plane value the block lacks, an argument the block lacks, a plane or block that is not there: each is said and left out. A second mapping of the same argument replaces the first (its Ndef is cleared). `plunmap` reads the values the block was following (synchronously, from the local server's shared memory) and sets them, so nothing jumps.

**The window (`plwin`):** one row per plane, a slider and a number per value, read from the buses 15 times a second. The sliders do not take the mouse. It rebuilds itself when a plane is added. It has not been seen yet: it needs the Mac.

**What was hard:** nothing in the code. The decisions were the hard part: chords, rests, tempo, what `\lag` means in a mapping, and pre- or post-fader analysis. They are listed below. Nothing needed a change to the mixer, the blocks or the document. One loose end showed in the tests: a DPlane or GPlane still playing when the server quits keeps setting its Ndef, and the server answers `FAILURE IN SERVER /n_set Node ... not found`. That is harmless, but a real version should stop the planes' `Tdef`s when the server quits (`ServerQuit`) or on Cmd-period.

## What it suggests for the draft's open questions

- **The token.** Without sparks there are no tokens, only values on buses. When a spark comes, the token can simply be the plane's values read at that moment as an `Event` (`(pitch: 64, vel: 100, dur: 0.75)`). A DPlane already has it in the language; an APlane would send it with `SendReply`. An `Event` is enough; no Radicles protocol is needed yet.
- **The clock.** DPlane and GPlane on the Radicles clock worked with no special code: a `Tdef` played on it, starting on the beat. The APlane runs on the server and needs no clock. That is the draft's split (clocked for D and G, event-driven for A), and it held.
- **How values map to arguments.** By name, with a conversion function per value in a file, worked well and read well. The quick form (`plmap dpl1 block1 pitch freq`, unscaled) is useful for testing and rarely for music: a 0–1 value on `freq` is inaudible. The next step should probably be a **spec form**: the plane value's spec onto the argument's spec, so `plmap gpl1 block1 val freq` would cover the argument's range with no file.
- **Follow or sample.** Only follow is built. `mode: \sample` is accepted with a warning, because sampling needs a spark to sample at. Points will need it: a point's arguments are read once per spark, not followed.
- **Where planes appear.** Planes are not sound, so they are not mixer strips. In the GUI their own window was enough. In the **document**, a mapped argument shows up today as a modulator with its code (`RadUnit.readArgs` reads any Ndef mapped to an argument that way), and the planes themselves are not in it. For sessions, planes need a section of their own (kind, type, source, rate) and so do mappings (plane, block, file). Both are small, because a plane is fully described by its command.

## What it means for the points prototype

- A point can read a plane the way a mapping does: `Ndef('dpl1').kr(3)` inside its function. For a spawned point, the values can be passed as arguments at the spark.
- **Sparks for a DPlane are already there:** the `Tdef` loop is at every note. A spark hook there (or a second `Tdef` reading the same notes) gives "a point per note" with no new machinery.
- **Sparks for an APlane** need `Onsets.kr` (or `found` going to 1) and `SendReply` to the language: the one piece that is genuinely new.
- Mapping files carry over. A point's mapping is the same file with `mode: \sample`.
- One Ndef per mapped argument is fine for blocks. For points, the conversions should be compiled into the point's own function, not made as separate Ndefs.

## Questions for Federico (each with a recommended answer)

1. **Command names:** `dpl`, `apl`, `gpl` for the three planes, `plmap`, `plunmap`, `plwin`. *Recommended: keep them.* They read like `blk`, `fx` and `mod`.
2. **Stopping:** `dpl 1 stop` (like `blk 1 stop`), keeping the last values. *Recommended: keep.*
3. **The GPlane's rate:** a number after the kind, in values a beat (`gpl 1 rand 4`), default 1. *Recommended: values a beat, so it follows `bpm`.*
4. **A MIDI file's own tempo:** the prototype ignores it and plays in beats on the Radicles clock, so `bpm` changes the tune's speed. *Recommended: keep this; a file's tempo could later be offered as a choice.*
5. **What `\lag` means in a mapping:** here it is the glide of the other values, not a block argument called `lag` (some blocks, such as `sinekey`, have one). *Recommended: rename it `\glide` to avoid the clash.*
6. **`vel` to `mul`:** the brief's example mapped `vel` to `\amp`, but Radicles' sine block's loudness is `mul`, so `miditofreq` uses `mul` (`v / 127 * 0.4`, the sine's own level). *Recommended: mapping files name the block's real arguments; no aliases.*
7. **Chords and rests in a DPlane:** the last note of a chord is kept; `vel` is 0 in a rest. *Recommended: keep both until there are points (polyphony belongs to points).*
8. **APlane before or after the fader:** it listens to the track's output, after its fader, so muting the track silences the plane. *Recommended: before the fader (the track's input after its effects), so a track can be muted and still drive a plane. This is one line to change.*
9. **Where the files live:** mappings and plane data as library units, one file each (`<library>/Files/PlaneMap/<name>.scd`, `<library>/Files/PlaneData/<name>.scd`); MIDI files in `RadiclesFiles/MIDIFiles/`. *Recommended: as the brief says.*
10. **A spec form for `plmap`** (plane spec onto argument spec, no file). *Recommended: yes, as the default quick form, instead of "unscaled".*

## Try this (about ten minutes)

On the dev Mac, on this branch (see `README.md`), with the audio device at 48 kHz.

```
Radicles.start
start 2
blk 1 sine
lp 2 marilyn1
plwin
```
A sine on track 1 and `marilyn1` looping on track 2; an empty Planes window ("no planes").

```
dpl 1 midi tune
```
Nothing changes in the sound yet. The window shows `dpl1` with `pitch`, `vel` and `dur` jumping at each note, starting on the next beat.

```
plmap dpl1 block1 miditofreq
```
The sine plays the tune as a gliding line: long notes slide slowly into the next, short ones jump, and it gets louder and softer with the velocities. There is a short silence (a rest) before the tune loops, about every 21 seconds.

```
dpl 1 stop
```
The sine holds the last note it reached. The window's `dpl1` row stops moving.

```
plunmap dpl1 block1
```
No change in the sound: the sine keeps that note, now as its own value.

```
apl 1 pch track2
plmap apl1 block1 pitchtofreq
```
The window shows `apl1`: `freq` follows Marilyn's voice, `amp` her loudness, `found` flicks between 0 and 1. The sine now shadows her melody and breathes with her. Listen for the octave errors and the glitches in consonants: that is `Pitch`'s thresholds (question 8 and the APlane notes above).

```
vol t 2 -12
```
Marilyn is quieter, and so is the sine (the plane listens after the fader).

```
apl 1 stop
```
The sine freezes on the last pitch and loudness it heard.

```
gpl 1 rand weights1 4
plunmap apl1 block1
plmap gpl1 block1 randtofreq
```
The sine jumps four times a beat between five pitches from 200 to 800 Hz, the middle one most often. The window shows all three planes, with only `gpl1` moving.

```
blk clock
bpm 120
gpl 1 stop
gpl 1 rand weights1 4
```
(`blk clock` makes the Radicles clock; a plane started after it plays on it, which is why the GPlane is stopped and started again.) The jumps are twice as fast.

```
plunmap gpl1 block1
gpl 1 stop
```
The sine stays on its last pitch.

## Still to hear or see on the Mac

- Everything above: no sound has been heard yet. The cloud tests show that the buses take the right values and that the blocks have sound.
- The planes window (`plwin`): the GUI test runs on the Mac overnight.
- The APlane on the real `marilyn1` and on the microphone (`apl 1 pch in1`): thresholds, octave errors.
- Whether the glide of `miditofreq` is too slow or too fast (`dur: [\glide,{|v| v.min(1)}]`).

## Test runs (cloud)

- Case `explore-planes`, all 11 cloud tests pass (`plwin` needs windows and is skipped in the cloud; it runs on the Mac overnight): https://github.com/freuben/Radicles/actions/runs/48795859438
- The whole suite: https://github.com/freuben/Radicles/actions/runs/48789963800. Every other case passed (the known problems were listed as known). The only failure was `explore-planes/dpl-map-file`: the planes went on running while the test's server quit. The fix (stop the planes and wait half a second after each test) changes only the test file and is in the run above.

## Time: inside and outside the grid (Federico, 12 Dec 2026)

Not built; to think through before planes are designed for real. Radicles
should work within the grid and outside it: sometimes a plane follows the
Radicles clock, sometimes it runs free. That is where it differs from a DAW.

A DPlane playing a MIDI file could have four ways of keeping time:

1. **Beats on the Radicles clock.** The file's ticks are beats; the
   Radicles clock's bpm sets the speed; the file's own tempo is ignored.
   (What the prototype does.)
2. **The file sets the clock.** The file's tempo settings change the
   Radicles clock's bpm as it plays.
3. **Free.** Ticks become seconds by the file's own tempo settings; the
   Radicles clock has no effect.
4. **Seconds, relative to the clock.** Ticks become seconds by the file's
   tempo settings, scaled by the Radicles clock: if its bpm halves, the file
   plays at half speed.

A GPlane needs the same question (its rate in values a beat today, so it
follows the clock; it could also be values a second, free). The question
is how every plane, and later points and sparks, says whether it is on the
grid or free, and how that is typed.

## Answers, 12 Dec 2026

- In a mapping file the glide is now `glide` (it was `lag`, which clashed with blocks that have a `lag` argument).
- An APlane on a track or a bus listens after its effects and fader, as built; on an input (`in1`) it listens to `SoundIn` directly.
- Time (question 4): see "Time: inside and outside the grid" above; to be thought through.
- The other questions: as recommended.

## Federico tried it, 14 Dec 2026

- **The planes window:** he pictured a graph of lines moving in time (a sliding window) rather than sliders. Keep the sliders as well: two views, sliders and line graphs. For the GUI work of step 8.
- **DPlane:** `dpl 1 midi tune` works. The "Try this" list was wrong about a rest before the tune loops: the prototype's tune has no rest (`writeTune` writes sixteen notes back to back), so a rest in a MIDI file has not been heard yet.
- **DPlane with another file:** `dpl 1 midi toccata` said `no notes to play in toccata`. The file in this folder is not a MIDI file: it is 305 bytes of a web page (a download that returned a page instead of the file). The message should say so ("not a MIDI file") rather than "no notes"; to do if planes are rebuilt. Still to try: a real multi-voice MIDI file (the prototype keeps one note at a time, the last of notes that start together).
- **APlane `pch`:** right on both `track2` and `in1`.
- **GPlane:** works.
