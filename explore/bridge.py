#!/usr/bin/env python3
"""EXPLORE (throwaway): OSC <-> WebSocket bridge for the browser client.
Standard library only. Serves client-web/index.html over HTTP and a WebSocket
on /ws on the same port; talks OSC (UDP) to RadFeed in sclang.

  python3 bridge.py                      # page on http://127.0.0.1:8080, sclang on 127.0.0.1:57120
  python3 bridge.py --host 0.0.0.0       # open to the network (phone, iPad)
  python3 bridge.py --sc 57120 --port 8080
WebSocket messages are JSON arrays: ["/radicles/state", -6.0, 0, 0, ...].
"""
import argparse, base64, hashlib, json, os, socket, struct, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# ---- OSC by hand ----
def _pad(b): return b + b"\0" * (4 - len(b) % 4)

def osc_encode(addr, *args):
    tags, data = ",", b""
    for a in args:
        if isinstance(a, bool) or isinstance(a, int):
            tags += "i"; data += struct.pack(">i", int(a))
        elif isinstance(a, float):
            tags += "f"; data += struct.pack(">f", a)
        else:
            tags += "s"; data += _pad(str(a).encode())
    return _pad(addr.encode()) + _pad(tags.encode()) + data

def _str(b, i):
    j = b.index(b"\0", i)
    return b[i:j].decode(errors="replace"), (j // 4 + 1) * 4

def osc_decode(b):
    if b.startswith(b"#bundle"):  # bundles: decode each element
        out, i = [], 16
        while i < len(b):
            n = struct.unpack(">i", b[i:i + 4])[0]; out += osc_decode(b[i + 4:i + 4 + n]); i += 4 + n
        return out
    addr, i = _str(b, 0)
    tags, i = _str(b, i)
    args = []
    for t in tags[1:]:
        if t == "i": args.append(struct.unpack(">i", b[i:i + 4])[0]); i += 4
        elif t == "f": args.append(round(struct.unpack(">f", b[i:i + 4])[0], 3)); i += 4
        elif t == "d": args.append(struct.unpack(">d", b[i:i + 8])[0]); i += 8
        elif t in "sS": s, i = _str(b, i); args.append(s)
        elif t == "b": n = struct.unpack(">i", b[i:i + 4])[0]; i = ((i + 4 + n + 3) // 4) * 4
    return [[addr] + args]

# ---- WebSocket by hand (text frames only) ----
class WS:
    def __init__(self, sock): self.sock, self.lock = sock, threading.Lock()
    def send(self, text):
        p = text.encode(); n = len(p)
        head = b"\x81" + (bytes([n]) if n < 126 else (b"\x7e" + struct.pack(">H", n) if n < 65536 else b"\x7f" + struct.pack(">Q", n)))
        with self.lock: self.sock.sendall(head + p)
    def recv(self):
        def read(n):
            d = b""
            while len(d) < n:
                c = self.sock.recv(n - len(d))
                if not c: raise ConnectionError
                d += c
            return d
        while True:
            b1, b2 = read(2)
            op, n = b1 & 15, b2 & 127
            if n == 126: n = struct.unpack(">H", read(2))[0]
            elif n == 127: n = struct.unpack(">Q", read(8))[0]
            mask = read(4) if b2 & 128 else b"\0\0\0\0"
            p = bytes(x ^ mask[i % 4] for i, x in enumerate(read(n)))
            if op == 8: raise ConnectionError
            if op == 9:
                with self.lock: self.sock.sendall(b"\x8a" + bytes([len(p)]) + p)
            elif op == 1: return p.decode()

clients, clients_lock = set(), threading.Lock()
last_strips = None

def broadcast(msg):
    text = json.dumps(msg)
    with clients_lock: cs = list(clients)
    for c in cs:
        try: c.send(text)
        except Exception:
            with clients_lock: clients.discard(c)

def main():
    global last_strips
    ap = argparse.ArgumentParser()
    ap.add_argument("--host", default="127.0.0.1"); ap.add_argument("--port", type=int, default=8080)
    ap.add_argument("--sc", type=int, default=57120); ap.add_argument("--sc-host", default="127.0.0.1")
    o = ap.parse_args()
    sc = (o.sc_host, o.sc)
    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); udp.bind(("127.0.0.1" if o.sc_host == "127.0.0.1" else "0.0.0.0", 0))

    def osc_in():
        global last_strips
        while True:
            data, _ = udp.recvfrom(65536)
            for m in osc_decode(data):
                if m[0] == "/radicles/strips": last_strips = m
                broadcast(m)
    def hello():
        while True:
            udp.sendto(osc_encode("/radicles/hello"), sc); time.sleep(5)
    threading.Thread(target=osc_in, daemon=True).start()
    threading.Thread(target=hello, daemon=True).start()

    page = os.path.join(os.path.dirname(os.path.abspath(__file__)), "client-web", "index.html")

    class H(BaseHTTPRequestHandler):
        def log_message(self, *a): pass
        def do_GET(self):
            if self.path == "/ws" and self.headers.get("Upgrade", "").lower() == "websocket":
                key = self.headers["Sec-WebSocket-Key"]
                acc = base64.b64encode(hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
                self.send_response(101); self.send_header("Upgrade", "websocket"); self.send_header("Connection", "Upgrade")
                self.send_header("Sec-WebSocket-Accept", acc); self.end_headers(); self.wfile.flush()
                ws = WS(self.connection)
                with clients_lock: clients.add(ws)
                if last_strips: ws.send(json.dumps(last_strips))
                try:
                    while True:
                        m = json.loads(ws.recv())  # ["/radicles/cmd", "vol t 1 -6"]
                        udp.sendto(osc_encode(*m), sc)
                except Exception: pass
                with clients_lock: clients.discard(ws)
                self.close_connection = True
            else:
                body = open(page, "rb").read()
                self.send_response(200); self.send_header("Content-Type", "text/html; charset=utf-8")
                self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)

    print(f"bridge: open http://{o.host if o.host != '0.0.0.0' else '<this-mac-ip>'}:{o.port}  (sclang at {sc[0]}:{sc[1]})", flush=True)
    ThreadingHTTPServer((o.host, o.port), H).serve_forever()

if __name__ == "__main__":
    main()
