"""Un Jellyseerr de mentira para la prueba del emulador (puerto 7581)."""
import http.server, json, struct, urllib.parse, zlib
def png(w, h, c):
    t = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    return b"\x89PNG\r\n\x1a\n" + t(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + t(b"IDAT", zlib.compress((b"\0" + bytes(c) * w) * h)) + t(b"IEND", b"")
def carta(i, tipo="movie", e=1):
    return {"id": f"{tipo}-{i}", "titulo": f"Título de prueba {i}", "ano": 2000 + i, "cartel": f"{i}.png", "fondo": f"{i}.png", "estado": e, "pie": {1: "", 2: "Pendiente", 3: "Pedida", 5: "Ya la tienes"}[e]}
pedidas = {}
class H(http.server.BaseHTTPRequestHandler):
    def manda(self, n, b, t="application/json"):
        self.send_response(n); self.send_header("Content-Type", t); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = dict(urllib.parse.parse_qsl(u.query)); p = u.path
        if p.startswith("/medusa/img/"):
            n = int(p.rsplit("/", 1)[1].split(".")[0]); w = int(p.split("/")[3])
            return self.manda(200, png(w, w * 3 // 2 if w < 1000 else w * 9 // 16, (40 + n * 9 % 200, 60, 90 + n * 5 % 150)), "image/png")
        if "Token=" not in self.headers.get("Authorization", ""): return self.manda(401, b'{"error":"sin sesion"}')
        if p == "/medusa/inicio":
            r = {"baldas": [{"id": "mias", "titulo": "Mis peticiones", "items": [carta(1, e=3)]}, {"id": "tendencias", "titulo": "Tendencias", "items": [carta(2, "tv")] + [carta(i) for i in range(3, 16)]}, {"id": "anime", "titulo": "Anime", "items": [carta(i, "tv") for i in range(16, 30)]}]}
        elif p == "/medusa/buscar": r = {"items": [carta(i) for i in range(30, 36)]}
        else:
            tipo, i = q["id"].split("-"); e = pedidas.get(q["id"], 1)
            r = dict(carta(int(i), tipo, e), sinopsis="Una sinopsis de prueba bastante larga para ver cómo se reparte en varias líneas dentro de la ficha. " * 3, generos=["Drama", "Ciencia ficción"], nota=84, minutos=0 if tipo == "tv" else 132, jellyfin="", cancelable=7 if e != 1 else 0,
                     temporadas=[{"n": n, "caps": 10, "estado": 5 if n == 1 else e, "pie": "Ya la tienes" if n == 1 else "" if e == 1 else "Pendiente"} for n in range(1, 8)] if tipo == "tv" else [])
        self.manda(200, json.dumps(r).encode())
    def do_POST(self):
        d = json.loads(self.rfile.read(int(self.headers["Content-Length"]))); print("POST", self.path, d, flush=True)
        if self.path.endswith("pedir"): pedidas[d["id"]] = 2; r = {"texto": "Pedida. Se está buscando."}
        else: pedidas.pop(d["id"], None); r = {"texto": "Petición cancelada."}
        self.manda(200, json.dumps(r).encode())
http.server.ThreadingHTTPServer(("", 7581), H).serve_forever()
