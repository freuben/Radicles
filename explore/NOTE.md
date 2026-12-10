# GUI alternatives once Assemblage speaks OSC: what the prototype showed

10 Dec 2026, branch `explore/gui-clients` (thrown away; this note is what is
kept). Model: Opus.

## What was built

- **The feed** (`Classes/Explore/RadFeed.sc`, 125 lines, no existing class
  touched). A client says `/radicles/hello` (and again every 5 s, or it is
  forgotten after 15 s). It then gets the strips in mixer order (name, kind,
  the address a command uses: `t 1`, `b 1`, `m`, and the volume range), ten
  times a second every strip's volume, mute and solo, and ten times a second
  a peak meter per strip. One message back: `/radicles/cmd "vol t 1 -6"` runs
  the command exactly as if typed in the call window (`Radicles.cW.callFunc`),
  so it is posted and recorded like any typed command.
- **A: SuperCollider Qt in a second sclang** (`client-sc.scd`, 72 lines).
- **B: browser** (`client-web/index.html`, 110 lines) plus a bridge
  (`bridge.py`, 138 lines, Python standard library only: OSC and WebSocket by
  hand, serves the page too).
- **C: Open Stage Control** (`client-osc.json` generated, plus
  `client-osc-module.js`, 60 lines). Untested: not installed here.

Checked with Radicles on a muted test server: A and B both showed the strips,
meters moving with a sine, faders and mute/solo buttons from either client
changed the mixer, the other client followed, and a track added with `t add`
appeared in both within a tick.

## What each was like

- **A (Qt):** quickest to write, it is the same toolkit as today's mixer. It
  felt like the current window, which is its strength and its limit: it only
  runs where SuperCollider is installed. Nothing fought back.
- **B (browser):** the bridge was the only real work, and it was small. The
  page itself was easy and works on a phone or iPad with touch. A fader is
  hand-made (div + pointer events); meters are smooth. Fought back: browsers
  can't speak OSC, so there is always a bridge process (or the feed itself
  would have to speak WebSockets, which sclang can't do without a plugin).
- **C (Open Stage Control):** the layout is a file, not a program, but the
  feed's "one message for all strips" shape does not suit it: each widget
  wants its own address, so a custom module (JavaScript) has to split the
  messages and turn widget moves into commands. Its strips are fixed (8,
  extra ones hidden), so a mixer that grows is awkward.

## Latency

Measured on one Mac (localhost): a command sent by a client runs and is
answered in **1-4 ms**. The client sees the new value **about 100 ms** later
(the browser showed 93 ms): that is the feed's 10 per second polling, not the
network. Pushing changes when they happen (instead of polling) would bring it
to a few ms. Not heard: the server was muted, so how a fader *feels* is for
Federico to try.

## What the feed taught about the engine, the document and the protocol

- **Nothing tells you something changed.** The structure is found by comparing
  the list of strip names every tick; values by reading them every tick
  (`NodeProxy:set` does not notify). A real feed needs the engine to say "strip
  added", "volume changed", "muted" when it happens: the same hooks the document
  model already wants.
- **Solo and mute live in lists by position** (`soloStates`, `muteStates` in
  Assemblage), not by strip name. Mute is also in the Ndef (`mute`), solo is
  not. This is the "strips are keyed by name" rule not yet reaching the mixer.
- **Volume:** read as the mixer window does (`getKeysValues`). A modulated
  volume is not a number (sent as "mod"); during a ramp the node map holds the
  target, not what is heard. The volume range starts at -inf (sent as -90).
- **Meters exist only while the mixer window is open** (its own synth). The
  feed adds a second synth at the end of the server reading each strip's space
  bus. That is a side door: not posted, not through `.radcode`. Metering
  should become an engine service the window and any client share.
- **A command per fader step.** Each fader step is a typed command, posted
  and recorded: a finger drag makes dozens of post lines. Fine for knowing
  what ran, noisy for a performance record. The protocol may want a
  "continuous" kind (posted once when the hand lets go, as `radpostcont`
  already half does).
- **Addresses:** clients should not parse names (`track1` -> `t 1`); the feed
  gives each strip its command address. If commands accepted document
  addresses (`track1`), one name would do for both.
- **Ports:** the IDE is normally 57120, but any other sclang running shifts
  it (here 57121-57124). Clients need the port told to them; `hello` takes a
  reply port for tools that send from another port than they listen on.

## What each would need to become the real GUI

- **A:** everything today's mixer does (sends, effects slots, pan, inputs),
  rebuilt against the feed; then the current window could be retired. Most
  work, least new.
- **B:** the same widgets in HTML, a bridge that starts with Radicles (or a
  WebSocket in the engine), and some care for many strips on a phone screen.
  The only route that reaches a phone, iPad or a second laptop without
  installing anything there.
- **C:** a module per feature and a fixed number of strips; good for a
  hand-made control surface for one piece, not for the general mixer.

## Other routes, a line each

- **TouchOSC** (paid, iPad/phone): like C, nice hardware-like feel, fixed
  layouts, Lua scripting to split messages. Good for a per-piece surface.
- **Native app (SwiftUI):** best touch and meters, a real app to build and
  maintain; only once the protocol is settled.
- **Terminal view** (sclang or Python printing strips): a few dozen lines,
  useful as a monitor over ssh or when the screen is busy.
- **Max or Pd:** possible, but another environment to keep.

## Recommendation

Build the feed for real first: named strips, push on change, meters as an
engine service, and commands as today. Then make the browser (B) the remote
client and keep a Qt client (A) for the local window; both were small on top
of the feed. Leave Open Stage Control and TouchOSC for per-piece surfaces.
