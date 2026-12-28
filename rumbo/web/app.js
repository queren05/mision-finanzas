"use strict";
const DESEOS = "https://queren05.github.io/deseos/";
const TABS = [["hoy", "Hoy", "check"], ["gimnasio", "Gimnasio", "dumbbell"], ["comida", "Comer", "utensils"], ["cine", "Cine", "clapperboard"], ["deseos", "Deseos", "gift"]];
const VISTAS = { hoy: vHoy, gimnasio: vGym, comida: vComer, cine: vCine, humo: vHumo };
let hoja = null;

function aspecto() {
  const t = S.settings.theme, claro = t === "light" || t === "claro" || ((t === "system" || t === "auto") && matchMedia("(prefers-color-scheme: light)").matches);
  document.documentElement.classList.toggle("claro", claro);
  document.documentElement.style.setProperty("--accent", hex(S.settings.accent));
}
let vista = "";
function pinta() {
  if (!S || !C || !D) return;
  const f = document.activeElement, id = f && f.id, sel = id && "selectionStart" in f ? (() => { try { return [f.selectionStart, f.selectionEnd]; } catch { return null; } })() : null;
  const el = $("#app"), nueva = UI.tab + UI.comer;
  el.innerHTML = VISTAS[UI.tab]();
  el.classList.toggle("ancha", ["hoy", "humo", "cine"].includes(UI.tab) || (UI.tab === "comida" && UI.comer === "menu"));
  if (vista !== nueva) { vista = nueva; [...el.querySelectorAll(".card")].slice(0, 12).forEach((c, i) => { c.classList.add("entra"); c.style.animationDelay = i * 35 + "ms"; }); }
  $("#tabs").innerHTML = TABS.map(([k, n, i]) => `<button class="${k === UI.tab || (k === "hoy" && UI.tab === "humo") ? "on" : ""}" data-a="tab" data-id="${k}">${ic(i)}<span>${n}</span></button>`).join("");
  pintaHoja();
  const g = id && document.getElementById(id);
  if (g && g !== document.activeElement) { g.focus({ preventScroll: true }); if (sel && sel[0] != null) try { g.setSelectionRange(...sel); } catch {} }
}
function pintaHoja(nueva) {
  const s = $("#sheet");
  if (!hoja) { s.className = ""; s.innerHTML = ""; return; }
  // lo que se está escribiendo en un formulario no se toca
  if (!nueva && s.contains(document.activeElement) && document.activeElement.closest("form") && !document.activeElement.matches("[data-t]")) return;
  const r = HOJAS[hoja.q](hoja);
  if (!r) { hoja = null; return pintaHoja(); }
  const y = nueva ? 0 : $(".pb", s)?.scrollTop || 0;
  s.className = "open" + (nueva ? "" : " ya");
  s.innerHTML = `<div class="veil" data-a="cierra"></div><div class="panel" role="dialog" aria-modal="true" aria-label="${esc(r[0])}"><div class="ph"><span style="width:44px"></span><b class="ell">${esc(r[0])}</b><button class="circ" data-a="cierra" aria-label="Cerrar">${ic("x")}</button></div><div class="pb">${r[1]}</div></div>`;
  $(".pb", s).scrollTop = y;
}
const abre = (q, x = {}) => { hoja = { q, ...x }; pintaHoja(true); };
const cierra = () => { hoja = null; UI.elige = null; UI.mes = null; pintaHoja(); };
let tt = 0;
function aviso(t) { const e = $("#toast"); e.textContent = t; e.classList.add("ver"); clearTimeout(tt); tt = setTimeout(() => e.classList.remove("ver"), 2600); }
const seguro = (t) => confirm(t);
const va = (t) => { UI.tab = t; history.replaceState(null, "", "#" + t); scrollTo(0, 0); pinta(); };

const peli = () => S.films.find((f) => f.id === hoja.id);
const cambiaPeli = (f) => { const id = hoja.id; edita((s) => f(s.films.find((x) => x.id === id))); };
const olvida = (f, id) => { for (const k of ["liked", "disliked", "saved", "maybe"]) f[k] = f[k].filter((x) => x !== id); };
function vota(id, v) { edita((s) => { const f = s.year.food; olvida(f, id); if (v === "si") f.liked.push(id); if (v === "no") f.disliked.push(id); if (v === "guardar") { f.saved.push(id); f.liked.push(id); } if (v === "quiza") f.maybe.push(id); }); }

const A = {
  tab: (e) => { if (e.id === "deseos") return void window.open(DESEOS, "_blank", "noopener"); UI.mazo = null; va(e.id); },
  humo: () => va("humo"), irgym: () => va("gimnasio"), cierra,
  ajustes: () => abre("ajustes"), meta: (e) => abre("meta", { id: e.id }), ano: () => abre("ano"), logros: () => abre("logros"), medallas: () => abre("medallas"),
  marca: (e) => { const m = meta(e.id); marcaMeta(m, Day.today, cm(e.id).done === true ? null : true); },
  mes: (e) => { UI.mes = Day.month(UI.mes, Number(e.n)); UI.elige = null; pintaHoja(); },
  dianota: (e) => { UI.elige = { id: e.id, d: e.d }; pintaHoja(); },
  pondia: (e) => { UI.elige = null; marcaMeta(meta(e.id), e.d, e.v === "" ? null : e.v === "1"); },
  caja: (e) => edita((s) => { const p = s.year.pills.find((x) => x.id === e.id); p.count = Math.max(0, Math.min(400, p.count + 10 * Number(e.n))); if (p.count && !p.from) p.from = Day.today; }),
  borralogro: (e) => { if (seguro("¿Eliminar este logro?")) edita((s) => { s.year.wins = s.year.wins.filter((w) => w.id !== e.id); }); },
  // gimnasio
  gymcorrige: (e) => { const w = S.year.workouts.find((x) => x.id === e.id); UI.corrige = e.id; UI.txt.gym = w.text; UI.gymdia = w.date; UI.gym = w; pinta(); scrollTo(0, 0); $("#gym").focus(); },
  gymcancela: () => { UI.corrige = null; UI.txt.gym = ""; UI.gymdia = null; UI.gym = null; pinta(); },
  gymborra: (e) => { if (seguro("¿Eliminar este entreno?")) { if (UI.corrige === e.id) A.gymcancela(); edita((s) => { s.year.workouts = s.year.workouts.filter((w) => w.id !== e.id); }); } },
  // comer
  comer: (e) => { UI.comer = e.id; UI.mazo = null; pinta(); }, gustos: () => abre("gustos"), cuerpo: () => abre("cuerpo"),
  dia: (e) => { UI.dia = Day.add(UI.dia, Number(e.n)); C.consejos = []; pinta(); traeCuentas(); },
  plato: (e) => abre("plato", { id: e.id }), receta: (e) => abre("receta", { id: e.id }),
  voto: (e) => { const m = UI.mazo || C.mazo, id = m[0]; UI.ultimo = id; UI.mazo = m.slice(1); vota(id, e.id); },
  deshaz: () => { const id = UI.ultimo; UI.ultimo = null; UI.mazo = [id, ...(UI.mazo || C.mazo).filter((x) => x !== id)]; edita((s) => olvida(s.year.food, id)); },
  otravez: () => { UI.mazo = null; edita((s) => { s.year.food.disliked = []; }); },
  semana: (e) => { UI.semana = Number(e.id); pinta(); },
  hazmenu: async (e) => { if (S.year.food.menu[e.id] && !seguro("¿Cambiar el menú de esa semana?")) return; const r = await cuenta("menu", { monday: e.id, seed: Math.floor(Math.random() * 1e6) }); edita((s) => { for (let k = 0; k < 7; k++) { const d = Day.add(e.id, k); s.year.food.menu[d] = r.menu[d]; } s.year.food.bought = []; }); },
  gente: (e) => edita((s) => { s.year.food.people = Math.max(1, Math.min(6, s.year.food.people + Number(e.n))); }),
  compra: (e) => edita((s) => { const f = s.year.food; f.bought = f.bought.includes(e.id) ? f.bought.filter((x) => x !== e.id) : [...f.bought, e.id]; }),
  copialista: () => { const t = C.compra[lunCompra()].items.filter((i) => !S.year.food.bought.includes(i.name)).map((i) => `${i.name}: ${cant(i.unit === "ud" ? Math.ceil(i.qty) : i.qty, i.unit)}`).join("\n"), a = document.createElement("textarea"); a.value = t; document.body.append(a); a.select(); aviso(document.execCommand("copy") ? "Lista copiada" : "No se ha podido copiar"); a.remove(); },
  comoeste: (e) => { const r = receta(e.id); edita((s) => s.year.meals.push({ id: uuid(), date: Day.today, time: Day.time(), text: r.name, items: [{ ...r.bite, id: uuid() }] })); cierra(); aviso("Apuntado"); },
  guarda: (e) => { if (S.year.food.saved.includes(e.id)) edita((s) => { s.year.food.saved = s.year.food.saved.filter((x) => x !== e.id); }); else vota(e.id, "guardar"); },
  gramos: (e) => cambiaBocado(e.id, (b) => { const p = b.grams >= 100 ? 10 : 5, g = Math.max(5, Math.min(2000, b.grams + p * Number(e.n))), k = g / Math.max(b.grams, 1); for (const x in b.macros) b.macros[x] *= k; b.grams = g; b.exact = true; }),
  quitabocado: (e) => { const id = hoja.id; edita((s) => { const m = s.year.meals.find((x) => x.id === id); m.items = m.items.filter((b) => b.id !== e.id); }); },
  borraplato: (e) => { if (seguro("¿Eliminar esta comida?")) { cierra(); edita((s) => { s.year.meals = s.year.meals.filter((m) => m.id !== e.id); }); } },
  // cine
  cine: (e) => { UI.cine = e.id; pinta(); }, peli: (e) => abre("peli", { id: e.id }),
  busca: () => { UI.res = null; UI.txt.buscar = ""; abre("busca"); $("#buscar").focus(); }, buscakind: (e) => { UI.kind = e.id; busca(); },
  anade: (e) => { const f = { ...UI.res[e.n], id: uuid(), created: ahora() }, ya = S.films.find((x) => x.imdb === f.imdb); if (ya) return abre("peli", { id: ya.id }); edita((s) => s.films.unshift(f)); abre("peli", { id: f.id }); },
  estado: (e) => cambiaPeli((f) => { f.status = e.id; if (e.id === "vista" && !f.watched.length) f.watched = [Day.today]; }),
  nota: (e) => cambiaPeli((f) => { const n = Number(e.n) / 2; f.rating = f.rating === n ? 0 : n; }), encanta: () => cambiaPeli((f) => { f.liked = !f.liked; }),
  vistahoy: () => cambiaPeli((f) => { f.watched.push(Day.today); f.status = "vista"; }),
  quitavista: (e) => cambiaPeli((f) => { const i = f.watched.indexOf(e.id); if (i >= 0) f.watched.splice(i, 1); }),
  borrapeli: () => { if (seguro("¿Eliminarla? Se borrarán tu nota, tu reseña y tu diario.")) { const id = hoja.id; cierra(); edita((s) => { s.films = s.films.filter((f) => f.id !== id); }); } },
  // sin humo
  ultimo: () => abre("ultimo"), diad: () => abre("diad"), ganas: () => abre("ganas"), desliz: () => abre("desliz"), recaida: () => abre("recaida"), humodatos: () => abre("humodatos"),
  fumo: () => edita((s) => { s.smoke.log.push(ahora()); s.smoke.measuring = true; }),
  porque: (e) => edita((s) => { s.smoke.tags[tagKey(Math.max(...s.smoke.log))] = e.id; }),
  quitacig: () => { if (seguro("¿Quitar el último?")) edita((s) => { const m = Math.max(...s.smoke.log); s.smoke.log = s.smoke.log.filter((x) => x !== m); delete s.smoke.tags[tagKey(m)]; }); },
  prep: (e) => edita((s) => { const p = s.smoke.prep; s.smoke.prep = p.includes(e.id) ? p.filter((x) => x !== e.id) : [...p, e.id]; }),
  promesa: () => { C.humo.pledged = true; edita((s) => { if (!s.smoke.pledges.includes(Day.today)) s.smoke.pledges.push(Day.today); }); },
  superadas: () => { cierra(); edita((s) => s.smoke.cravings.push(ahora())); aviso("Una menos"); },
  // ajustes
  semanas: (e) => edita((s) => { const m = s.year.metas.find((x) => x.id === e.id); m.perWeek = Math.max(1, Math.min(7, m.perWeek + Number(e.n))); }),
  nuevameta: () => edita((s) => { const cs = ["#8cc2ff", "#86ddb4", "#ffa983", "#bfaeff", "#f6c850", "#f2afcb", "#ff9a8f", "#9be0e6"]; s.year.metas.push({ id: uuid(), name: "Nuevo propósito", icon: "star.fill", color: cs[s.year.metas.length % 8], perWeek: 7, source: "hand", on: true, from: Day.today }); }),
  borrameta: (e) => { if (seguro(`¿Eliminar «${meta(e.id).name}»?`)) edita((s) => { s.year.metas = s.year.metas.filter((m) => m.id !== e.id); }); },
  borrarec: (e) => { if (seguro("¿Eliminar este recordatorio?")) edita((s) => { s.reminders = s.reminders.filter((r) => r.id !== e.id); }); },
};
function cambiaBocado(id, f) { const h = hoja.id; edita((s) => f(s.year.meals.find((x) => x.id === h).items.find((b) => b.id === id))); }
async function traeCuentas() { const d = UI.dia; try { const r = await pide(`estado?web=1&dia=${d}`); if (r && d === UI.dia && !sucio) pon(r); } catch { red(true); } }

const FORM = {
  async logro() {
    const t = (UI.txt.logro || "").trim(); if (!t) return;
    const w = { id: uuid(), date: Day.today, text: t };
    if (UI.foto) { w.photo = uuid() + ".jpg"; const r = await fetch(API + "archivo/" + w.photo, { method: "PUT", headers: { "Content-Type": "application/octet-stream" }, body: UI.foto }); if (!r.ok) return aviso("No se ha podido subir la foto."); }
    UI.txt.logro = ""; UI.foto = null; edita((s) => s.year.wins.unshift(w));
  },
  async gym() {
    const t = (UI.txt.gym || "").trim(); if (!t) return;
    const w = await cuenta("entreno", { text: t, date: $("#gymdia").value || Day.today }), id = UI.corrige;
    if (id) w.id = id;
    UI.corrige = null; UI.txt.gym = ""; UI.gym = null; UI.gymdia = null;
    edita((s) => { const l = s.year.workouts, i = l.findIndex((x) => x.id === w.id); if (i >= 0) l[i] = w; else l.unshift(w); });
  },
  async come() {
    const t = (UI.txt.come || "").trim(); if (!t) return;
    const r = await cuenta("comida", { text: t, date: UI.dia, time: UI.dia === Day.today ? Day.time() : "14:00" });
    if (!r.meal.items.length) return aviso("No conozco nada de eso.");
    UI.txt.come = ""; UI.leido = null; edita((s) => s.year.meals.push(r.meal));
  },
  async masplato() {
    const t = (UI.txt.masplato || "").trim(), id = hoja.id; if (!t) return;
    const r = await cuenta("comida", { text: t }); if (!r.meal.items.length) return aviso("No conozco nada de eso.");
    UI.txt.masplato = ""; edita((s) => s.year.meals.find((m) => m.id === id).items.push(...r.meal.items));
  },
  cuerpo(d) { cierra(); edita((s) => { Object.assign(s.year.body, { height: Number(d.get("height")), born: Number(d.get("born")), sex: d.get("sex"), aim: d.get("aim"), ready: true }); s.year.weight = Number(d.get("weight")); }); },
  ultimo(d) { const t = new Date(d.get("d")); cierra(); edita((s) => { const k = s.smoke; k.start = aSwift(t); delete k.quitDay; delete k.planSet; k.measuring = false; for (const m of s.year.metas) if (m.source === "smoke") m.from = [m.from || Day.str(t), Day.str(t)].sort()[0]; }); },
  diad(d) { cierra(); edita((s) => { s.smoke.quitDay = aSwift(Day.date(d.get("d"))); }); },
  desliz(d) { const t = Math.floor(aSwift(new Date(d.get("d")))); cierra(); edita((s) => { s.smoke.slips.push(t); s.smoke.slipSize[tagKey(t)] = Number(d.get("t")); if (d.get("p")) s.smoke.tags[tagKey(t)] = d.get("p"); }); },
  recaida(d) { const t = aSwift(new Date(d.get("d"))); cierra(); edita((s) => { const k = s.smoke; k.attempts.push({ start: k.start, end: Math.max(k.start, t) }); k.seen = []; if (d.get("otra")) k.start = ahora(); else { delete k.start; delete k.quitDay; k.measuring = true; } }); },
  humodatos(d) { cierra(); edita((s) => { for (const k of ["perDay", "perPack", "minutesEach"]) s.smoke[k] = Math.round(Number(d.get(k))); s.smoke.packPrice = Number(d.get("packPrice")); s.smoke.reasons = d.get("reasons").split("\n").map((x) => x.trim()).filter(Boolean); }); },
  recordatorio(d, f) { f.reset(); document.activeElement.blur(); edita((s) => s.reminders.push({ id: uuid(), title: d.get("t").trim(), note: "", date: aSwift(new Date(d.get("d"))), repeats: d.get("r") })); aviso("Te avisará el iPhone"); },
};
const CAMBIA = {
  caja: (e) => e.value && edita((s) => { s.year.pills.find((p) => p.id === e.dataset.id).from = e.value; }),
  nunca: (e) => { UI.mazo = null; edita((s) => { const f = s.year.food; f.never = f.never.filter((x) => x !== e.dataset.id); if (e.checked) f.never.push(e.dataset.id); }); },
  hora: (e) => { const id = hoja.id; if (e.value) edita((s) => { s.year.meals.find((m) => m.id === id).time = e.value; }); },
  crudo: async (e) => { const id = e.dataset.id, raw = e.checked, b = S.year.meals.find((m) => m.id === hoja.id).items.find((x) => x.id === id), n = await cuenta("bocado", { name: b.name, grams: b.grams, exact: b.exact, raw }); cambiaBocado(id, (x) => Object.assign(x, n, { id })); },
  resena: (e) => cambiaPeli((f) => { f.review = e.value; }),
  nombre: (e) => e.value.trim() && edita((s) => { s.settings.name = e.value.trim(); }),
  peso: (e) => { const v = Number(e.value); if (v >= 40 && v <= 180) edita((s) => { s.year.weight = v; }); },
  metanombre: (e) => e.value.trim() && edita((s) => { s.year.metas.find((m) => m.id === e.dataset.id).name = e.value.trim(); }),
  metaon: (e) => edita((s) => { s.year.metas.find((m) => m.id === e.dataset.id).on = e.checked; }),
};

document.addEventListener("click", (ev) => { const b = ev.target.closest("[data-a]"); if (!b || b.disabled) return; const f = A[b.dataset.a]; if (f) Promise.resolve(f(b.dataset)).catch(falla); });
document.addEventListener("submit", (ev) => { const f = ev.target.closest("[data-f]"); if (!f) return; ev.preventDefault(); Promise.resolve(FORM[f.dataset.f](new FormData(f), f)).catch(falla); });
document.addEventListener("change", async (ev) => {
  const e = ev.target;
  if (e.id === "logrofoto") { UI.foto = e.files[0] ? await reduce(e.files[0]).catch(() => null) : null; if (!UI.foto && e.files[0]) aviso("No puedo leer esa foto."); return pinta(); }
  if (e.id === "gymdia") { UI.gymdia = e.value; return; }
  if (e.dataset.c) Promise.resolve(CAMBIA[e.dataset.c](e)).catch(falla);
});
const falla = (e) => { console.error(e); aviso(e instanceof Fallo || e instanceof TypeError ? "El servidor no responde. Prueba otra vez." : "Algo ha fallado."); };
/** la foto, a un tamaño normal y en JPEG */
async function reduce(f) { const b = await createImageBitmap(f), k = Math.min(1, 1600 / Math.max(b.width, b.height)), c = document.createElement("canvas"); c.width = b.width * k; c.height = b.height * k; c.getContext("2d").drawImage(b, 0, 0, c.width, c.height); return new Promise((r, m) => c.toBlob((x) => (x ? r(x) : m()), "image/jpeg", 0.85)); }

// lo que se escribe se va leyendo mientras tanto
const leer = {}, turno = {};
function luego(k, f) { clearTimeout(leer[k]); leer[k] = setTimeout(async () => { const n = (turno[k] = (turno[k] || 0) + 1); try { await f(() => n === turno[k]); } catch {} }, 260); }
document.addEventListener("input", (ev) => {
  const e = ev.target; if (!e.matches("[data-t]")) return;
  UI.txt[e.id] = e.value;
  if (e.id === "gym") luego("gym", async (ok) => { const r = e.value.trim() ? await cuenta("entreno", { text: e.value }) : null; if (ok()) { UI.gym = r; const x = $("#gymleido"); if (x) x.innerHTML = leidoGym(); } });
  if (e.id === "come") luego("come", async (ok) => { const r = e.value.trim() ? await cuenta("comida", { text: e.value }) : null; if (ok()) { UI.leido = r; const x = $("#comeleido"); if (x) x.innerHTML = leidoComida(); } });
  if (e.id === "buscar") busca();
});
function busca() {
  luego("busca", async (ok) => {
    const q = (UI.txt.buscar || "").trim(), k = UI.kind || "pelicula"; if (!q) { UI.res = null; return pinta(); }
    const j = await pide("buscar?q=" + encodeURIComponent(q)); if (!ok() || hoja?.q !== "busca") return;
    UI.res = (j.d || []).filter((r) => { const t = (r.q || "").toLowerCase(); return String(r.id).startsWith("tt") && r.l && (k === "serie" ? t.includes("series") : ["feature", "tv movie", "video", "short"].includes(t)); })
      .map((r) => ({ id: "", kind: k, title: r.l, year: r.y ? String(r.y) : "", director: r.s || "", genre: "", synopsis: "", runtime: 0, season: k === "serie" ? r.yr || "" : "", posterURL: (r.i?.imageUrl || "").replace("._V1_.jpg", "._V1_UX500_.jpg"), status: "quiero", rating: 0, liked: false, review: "", watched: [], created: 0, imdb: r.id, jellyfin: "" }));
    pinta();
  });
}
document.addEventListener("keydown", (e) => { if (e.key === "Escape" && hoja) cierra(); if (e.key === "Enter" && !e.shiftKey && e.target.matches("textarea#come, textarea#gym")) { e.preventDefault(); e.target.closest("form").requestSubmit(); } });
document.addEventListener("visibilitychange", () => { if (!document.hidden) { nuevoDia(); trae(); traeVital().then(pinta); } });
let elDia = Day.today;
function nuevoDia() { if (elDia !== Day.today) { if (UI.dia === elDia) UI.dia = Day.today; elDia = Day.today; return true; } }
setInterval(() => { const r = $("#reloj"); if (r && S.smoke.start != null) r.innerHTML = reloj(); }, 1000);
setInterval(() => { if (nuevoDia()) trae(); traeVital(); }, 60000);

(async () => {
  const h = location.hash.slice(1); if (VISTAS[h]) UI.tab = h;
  while (!D) { try { D = await pide("cuentas"); red(false); } catch { red(true); $("#app").innerHTML = vacio("cloud", "No llego al servidor. Mira que Tailscale esté encendido."); await new Promise((r) => setTimeout(r, 3000)); } }
  await Promise.all([trae(), traeVital()]); pinta(); escucha();
})();
