# Trying the GUI clients (explore/gui-clients, a throwaway)

Three mixer views that know nothing of Radicles: each one draws what a small
OSC feed sends (strips, volume, mute, solo, meters) and sends back typed
commands (`vol t 1 -6`, `mute t 1`, `solo t 1`).

## 0. Radicles with the feed (in the IDE)

1. In the Radicles folder: `git checkout explore/gui-clients`, then
   Language > Recompile Class Library. (Afterwards: `git checkout dev` and
   recompile again.)
2. In the IDE, as usual: `Radicles.start`, then in the call window `start 2`
   and something to hear, e.g. `lp 1 marilyn1`.
3. Evaluate `RadFeed.start;` The post window says the port it listens on
   (normally 57120; `NetAddr.langPort` says it too). `RadFeed.stop;` stops it.

## A. SuperCollider window in a second sclang

In Terminal, in the Radicles folder:

```
/Applications/SuperCollider.app/Contents/MacOS/sclang explore/client-sc.scd 57120
```

A window "Radicles (feed client)" opens with one strip per track, bus and
master. Move a fader: the IDE posts `vol t 1 ...`. Type `vol t 1 -20` in the
call window: the fader follows. Ctrl-C in Terminal to stop.
From another computer: `... client-sc.scd 57120 <ip-of-the-Radicles-Mac>`.

## B. Browser (this Mac, phone or iPad)

In Terminal, in the Radicles folder:

```
python3 explore/bridge.py --sc 57120
```

Open http://127.0.0.1:8080 in a browser on this Mac. For a phone or iPad on
the same network: `python3 explore/bridge.py --sc 57120 --host 0.0.0.0`, then
open `http://<ip-of-this-Mac>:8080` on the phone (System Settings > Wi-Fi >
Details shows the IP; macOS may ask to allow incoming connections for python).
The line at the top shows each command run and the fader round trip in ms.
Ctrl-C in Terminal to stop.

## C. Open Stage Control (untested)

Needs Open Stage Control (free, openstagecontrol.ammd.net), not installed
here. Start it with: Load `explore/client-osc.json`, Custom module
`explore/client-osc-module.js`, OSC port `7000`, then Start and open the
page it gives. It has 8 strips; the ones not in the mixer are hidden.
