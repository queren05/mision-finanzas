#!/usr/bin/env python3
"""La IA de Rumbo: recibe lo que has comido (texto y fotos) y devuelve los alimentos o las preguntas.
Usa el Claude Code del servidor sin herramientas ni ajustes: no puede leer archivos ni ejecutar nada.
Solo escucha en local; lo que llega de fuera pasa antes por caudal-sync (que mira qué aparato es). No guarda nada."""
import base64, json, os, subprocess, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

DIR = os.path.dirname(os.path.abspath(__file__))
CLAUDE = os.path.expanduser("~/.local/bin/claude")
MODELO, TOPE, MAX = "sonnet", 200, 16_000_000   # preguntas al día y tamaño de cada una
turno = threading.BoundedSemaphore(3)
cuenta = {"dia": "", "n": 0}


class Fallo(Exception): pass


def mensaje(d):
    """las vueltas de la conversación en un solo mensaje, con sus fotos en orden"""
    partes = [{"type": "text", "text": "Ahora: %s. Apunta en el día %s." % (str(d.get("ahora", ""))[:40], str(d.get("dia", ""))[:10])}]
    fotos = 0
    for t in (d.get("turnos") or [])[-12:]:
        if not isinstance(t, dict): raise Fallo("Petición rara")
        quien = "Tú respondiste" if t.get("rol") == "ia" else "La persona"
        for f in (t.get("fotos") or [])[:3]:
            if fotos >= 5: break
            if not base64.b64decode(f, validate=True).startswith(b"\xff\xd8"): raise Fallo("La foto no vale")
            partes.append({"type": "image", "source": {"type": "base64", "media_type": "image/jpeg", "data": f}}); fotos += 1
        partes.append({"type": "text", "text": "%s: %s" % (quien, str(t.get("texto") or "(solo la foto)")[:3000])})
    if len(partes) < 2: raise Fallo("Falta lo que has comido")
    return {"type": "user", "message": {"role": "user", "content": partes}}


def consulta(d):
    """una pregunta a quien te entrena, con tu resumen delante"""
    t = [x for x in (d.get("turnos") or [])[-10:] if isinstance(x, dict) and str(x.get("texto") or "").strip()]
    if not t: raise Fallo("Falta la pregunta")
    partes = ["Hoy: %s.\n\n<datos>\n%s\n</datos>" % (str(d.get("ahora", ""))[:40], str(d.get("datos") or "")[:9000])]
    partes += ["%s: %s" % ("Tú respondiste" if x.get("rol") == "ia" else "La persona", str(x["texto"])[:3000]) for x in t]
    return {"type": "user", "message": {"role": "user", "content": [{"type": "text", "text": "\n\n".join(partes)}]}}


def pregunta(d):
    guia = "consejos" if d.get("tipo") == "consejos" else "comida"
    hoy = time.strftime("%Y-%m-%d")
    if cuenta["dia"] != hoy: cuenta.update(dia=hoy, n=0)
    if cuenta["n"] >= TOPE: raise Fallo("Demasiadas preguntas por hoy")
    m = consulta(d) if guia == "consejos" else mensaje(d); cuenta["n"] += 1
    with open(os.path.join(DIR, guia + ".json")) as f: esquema = f.read()
    orden = [CLAUDE, "-p", "--model", MODELO, "--effort", "low", "--tools", "", "--strict-mcp-config", "--setting-sources", "", "--no-session-persistence",
             "--disable-slash-commands", "--system-prompt-file", os.path.join(DIR, guia + ".txt"), "--json-schema", esquema,
             "--input-format", "stream-json", "--output-format", "stream-json", "--verbose"]
    with turno:
        try: p = subprocess.run(orden, input=json.dumps(m) + "\n", capture_output=True, text=True, timeout=90, cwd=os.path.join(DIR, "vacio"))
        except subprocess.TimeoutExpired: raise Fallo("Ha tardado demasiado")
    for l in reversed(p.stdout.splitlines()):
        try: r = json.loads(l)
        except ValueError: continue
        if r.get("type") == "result":
            if isinstance(r.get("structured_output"), dict): return r["structured_output"]
            print("sin respuesta:", str(r.get("result"))[:200], flush=True); break
    else: print("claude:", p.returncode, p.stderr[:200], flush=True)
    raise Fallo("La IA no ha respondido")


class H(BaseHTTPRequestHandler):
    def do_POST(self):
        a = time.time(); n = int(self.headers.get("Content-Length") or 0)
        try:
            if self.path != "/comida" or not 0 < n <= MAX: raise Fallo("Petición rara")
            d = json.loads(self.rfile.read(n))
            if not isinstance(d, dict): raise Fallo("Petición rara")
            code, out = 200, pregunta(d)
        except Fallo as e: code, out = 502, {"error": str(e)}
        except ValueError: code, out = 400, {"error": "Petición rara"}
        b = json.dumps(out, ensure_ascii=False).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
        print(time.strftime("%Y-%m-%d %H:%M:%S"), code, "%.1f s" % (time.time() - a), flush=True)
    def log_message(self, *a): pass


if __name__ == "__main__":
    s = ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1]) if len(sys.argv) > 1 else 8797), H); s.daemon_threads = True; s.serve_forever()
