"use strict";
// ---------- utilidades ----------
const $ = (s, el = document) => el.querySelector(s);
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const ic = (n) => `<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONOS[n] || ICONOS.star}</svg>`;
const uuid = () => { const b = crypto.getRandomValues(new Uint8Array(16)); b[6] = (b[6] & 15) | 64; b[8] = (b[8] & 63) | 128; const h = [...b].map((x) => x.toString(16).padStart(2, "0")).join("").toUpperCase(); return [h.slice(0, 8), h.slice(8, 12), h.slice(12, 16), h.slice(16, 20), h.slice(20)].join("-"); };
const clone = (o) => JSON.parse(JSON.stringify(o));
const hex = (c) => (/^#[0-9a-f]{6}$/i.test(c || "") ? c : "#e4b3cb");
/** fechas de Swift: segundos desde 2001 */
const REF = 978307200, ahora = () => Date.now() / 1000 - REF, aSwift = (d) => d.getTime() / 1000 - REF, deSwift = (n) => new Date((n + REF) * 1000);
const pad = (n) => String(n).padStart(2, "0");
const MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
const Day = {
  str: (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`,
  date: (s) => { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d || 1); },
  get today() { return Day.str(new Date()); },
  time: (d = new Date()) => `${pad(d.getHours())}:${pad(d.getMinutes())}`,
  add: (s, n) => { const d = Day.date(s); d.setDate(d.getDate() + n); return Day.str(d); },
  month: (s, n) => { const d = Day.date(s); return Day.str(new Date(d.getFullYear(), d.getMonth() + n, 1)); },
  monday: (s) => Day.add(s, -((Day.date(s).getDay() + 6) % 7)),
  diff: (a, b) => Math.round((Day.date(b) - Day.date(a)) / 86400000),
  head(s) { if (s === Day.today) return "Hoy"; if (s === Day.add(Day.today, -1)) return "Ayer"; if (s === Day.add(Day.today, 1)) return "Mañana"; const [y, m, d] = s.split("-").map(Number); return `${d} de ${MESES[m - 1]}` + (y !== new Date().getFullYear() ? ` de ${y}` : ""); },
  short: (s) => { const [, m, d] = s.split("-").map(Number); return `${d} ${MESES[m - 1].slice(0, 3)}`; },
  my: (s) => { const m = MESES[Number(s.slice(5, 7)) - 1]; return m[0].toUpperCase() + m.slice(1) + " " + s.slice(0, 4); },
};
const num = (v, d = 0) => new Intl.NumberFormat("es-ES", { maximumFractionDigits: d, useGrouping: "always" }).format(v);
const eur = (v) => new Intl.NumberFormat("es-ES", { style: "currency", currency: "EUR" }).format(v);
const pl = (n, a, b) => `${num(n)} ${n === 1 ? a : b}`;
const dura = (s) => { const m = Math.floor(s / 60), h = Math.floor(m / 60), d = Math.floor(h / 24); if (d >= 365) { const y = Math.floor(d / 365), r = Math.floor((d % 365) / 30); return pl(y, "año", "años") + (r ? " y " + pl(r, "mes", "meses") : ""); } if (d >= 30) { const y = Math.floor(d / 30), r = d % 30; return pl(y, "mes", "meses") + (r ? " y " + pl(r, "día", "días") : ""); } if (d) return pl(d, "día", "días") + (h % 24 ? ` y ${h % 24} h` : ""); return h ? `${h} h y ${m % 60} min` : `${m} min`; };

// ---------- estado y servidor ----------
/** S: los datos (el mismo JSON que la app) · C: las cuentas ya hechas por el servidor · D: recetas y textos */
let S = null, C = null, D = null, REV = null, vital = null;
let ediciones = 0, sucio = false, mandando = false, espera = 0;
const API = "/rumbo/";
const UI = { tab: "hoy", dia: Day.today, comer: "diario", cine: "", humo: false, txt: {}, mes: null, semana: 0, vistas: [] };

class Fallo extends Error { constructor(c, t) { super(t); this.code = c; } }
async function pide(ruta, cuerpo, metodo) {
  const r = await fetch(API + ruta, cuerpo === undefined ? { cache: "no-store" } : { method: metodo || "PUT", headers: { "Content-Type": "application/json" }, body: JSON.stringify(cuerpo) });
  if (r.status === 204) return null;
  if (!r.ok) { let t = ""; try { t = (await r.json()).error; } catch {} throw new Fallo(r.status, t || "El servidor no responde"); }
  return r.json();
}
const cuenta = (op, x) => pide("cuentas", { op, ...x }, "POST");
const red = (mal) => $("#estado").classList.toggle("mal", mal);

function pon(r) { S = r.state; C = r.calc; REV = r.rev; aspecto(); pinta(); }
async function trae() {
  if (sucio || mandando) return;
  const e = ediciones;
  try { const r = await pide(`estado?web=1&dia=${UI.dia}`); red(false); if (r && e === ediciones && !sucio) pon(r); } catch { red(true); if (!S) $("#app").innerHTML = vacio("cloud", "No llego al servidor. Mira que Tailscale esté encendido."); }
}
/** cambia los datos aquí al momento y los manda */
function edita(f) {
  f(S); ediciones++; sucio = true; pinta();
  clearTimeout(espera); espera = setTimeout(manda, 200);
}
async function manda() {
  if (mandando) return;
  mandando = true;
  const e = ediciones; let otra = 0;
  try {
    const r = await pide(`estado?web=1&dia=${UI.dia}`, { base: REV, state: S });
    red(false);
    if (e === ediciones) { sucio = false; pon(r); } else otra = 50;   // ha habido más cambios: se manda otra vez desde la versión de antes
  } catch (x) {
    if (x.code) { sucio = false; mandando = false; aviso(x.code === 409 ? "Se había quedado antiguo. Repite el cambio." : "Ese cambio no se ha podido guardar."); return trae(); }
    red(true); otra = 3000;
  } finally { mandando = false; }
  if (otra) { clearTimeout(espera); espera = setTimeout(manda, otra); }
}
function escucha() {
  const es = new EventSource(API + "eventos");
  es.onmessage = (m) => { if (Number(m.data) !== REV) trae(); };
  es.onerror = () => { red(true); };
  es.onopen = () => red(false);
}
async function traeVital() {
  try {
    const r = await (await fetch("/vitalidad/widget", { cache: "no-store" })).json(), t = deSwift(r.updated);
    vital = Day.str(t) !== Day.today ? null : { t, items: ["steps", "activeEnergy", "sleep", "restingHR"].map((i) => r.items.find((x) => x.id === i)).filter(Boolean) };
  } catch { vital = null; }
}
window.addEventListener("beforeunload", (e) => { if (sucio) e.preventDefault(); });

// ---------- atajos de los datos ----------
const meta = (id) => S.year.metas.find((m) => m.id === id);
const cm = (id) => C.metas.find((m) => m.id === id) || { days: {}, streak: 0, week: 0, done: null };
const receta = (id) => D.recetas.find((r) => r.id === id);
const comidas = (d) => S.year.meals.filter((m) => m.date === d).sort((a, b) => (a.time < b.time ? -1 : 1));
const suma = (items) => items.reduce((a, b) => ({ kcal: a.kcal + b.macros.kcal, prot: a.prot + b.macros.prot, carb: a.carb + b.macros.carb, fat: a.fat + b.macros.fat, fiber: a.fiber + b.macros.fiber }), { kcal: 0, prot: 0, carb: 0, fat: 0, fiber: 0 });
const marca = (st, id, d, v) => { const k = id + "|" + d; if (v == null) { delete st.year.marks[k]; delete st.year.times[k]; } else { st.year.marks[k] = v ? 1 : 0; if (v && d === Day.today) st.year.times[k] = Day.time(); else delete st.year.times[k]; } };
/** marca un propósito y lo enseña ya, sin esperar a las cuentas */
function marcaMeta(m, d, v) {
  const c = cm(m.id);
  if (d === Day.today && m.started !== false) { if (c.done !== true && v) C.score.done++; if (c.done === true && !v) C.score.done--; c.done = v; }
  if (v == null) delete c.days[d]; else c.days[d] = v;
  edita((s) => { if (m.source === "pills") for (const p of s.year.pills) marca(s, "pill:" + p.id, d, v); else marca(s, m.id, d, v); });
}
const tagKey = (n) => String(Math.trunc(n));
