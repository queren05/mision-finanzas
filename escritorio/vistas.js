"use strict";
// ---------- piezas ----------
const hex2rgba = (h, a) => { let s = (h || "#a9b3c2").replace("#", ""); if (s.length === 3) s = [...s].map((c) => c + c).join(""); const n = parseInt(s, 16); return `rgba(${(n >> 16) & 255},${(n >> 8) & 255},${n & 255},${a})`; };
const bubble = (icon, color, size = 44) => `<span class="iconb" style="width:${size}px;height:${size}px;font-size:${size * 0.48}px;background:${hex2rgba(color, 0.22)};box-shadow:inset 0 0 0 1px ${hex2rgba(color, 0.35)}">${esc(icon)}</span>`;
const grad = (c) => `background:linear-gradient(135deg, ${hex2rgba(c, 0.95)}, ${hex2rgba(c, 0.45)})`;
const shead = (title, action, act, arg = "") => `<div class="shead"><h3>${esc(title)}</h3>${action ? `<button data-act="${act}" data-arg="${esc(arg)}">${esc(action)}</button>` : ""}</div>`;
const bar = (v, color, h = 8) => `<div class="bar" style="height:${h}px"><i style="width:${Math.max(0, Math.min(1, v)) * 100}%;background:${color}"></i></div>`;

function txTitle(t) {
  if (t.title) return t.title;
  if (t.type === "transfer") return `${Calc.account(t.accountId)?.name ?? "?"} → ${Calc.account(t.toAccountId)?.name ?? "?"}`;
  return Calc.category(t.categoryId)?.name ?? { expense: "Gasto", income: "Ingreso", transfer: "Transferencia", adjust: "Ajuste de saldo" }[t.type];
}
function txRow(t, showDate = false, acts = true) {
  const c = Calc.category(t.categoryId);
  let icon;
  if (t.type === "transfer") icon = `<span class="iconb" style="background:rgba(10,132,255,.25);color:#0a84ff;font-size:17px">${ic("arrow-left-right")}</span>`;
  else if (t.type === "adjust") icon = `<span class="iconb" style="background:rgba(142,142,147,.25);color:var(--text2);font-size:17px">${ic("sliders-horizontal")}</span>`;
  else icon = bubble(c?.icon ?? "❔", c?.color ?? "#a9b3c2");
  const sub = [];
  if (showDate) sub.push(Day.short(t.date));
  sub.push(t.time);
  if (t.note) sub.push(t.note); else if (t.type === "transfer") sub.push("Transferencia"); else { const a = Calc.account(t.accountId); if (a) sub.push(a.name); }
  const shown = t.type === "income" || t.type === "adjust" ? t.amount : -t.amount;
  const color = t.type === "income" || (t.type === "adjust" && t.amount >= 0) ? "inc" : t.type === "transfer" ? "sec" : "";
  return `<div class="li"><button class="txrow" data-act="editTx" data-arg="${t.id}">${icon}
    <span class="grow"><div class="t ell">${esc(txTitle(t))}</div><div class="s ell">${esc(sub.join(" · "))}</div></span>
    <span class="a">${amt(shown, { signed: t.type === "income" || (t.type === "adjust" && shown > 0), cls: color })}${t.excluded ? `<div class="x">Excluido</div>` : ""}</span></button>
    ${acts ? `<div class="acts"><button data-act="dupTx" data-arg="${t.id}" title="Duplicar">${ic("copy")}</button><button class="del" data-act="askDelTx" data-arg="${t.id}" title="Eliminar">${ic("trash-2")}</button></div>` : ""}</div>`;
}

// ---------- Gotita ----------
function gotita(mood = "happy", size = 38, hat = S.settings.mascotHat, color = S.settings.mascotColor || S.settings.accent, blink = false) {
  const ink = "#2a2030", w = 100, h = 100, er = 4.5, eyeY = 60, lx = 40, rx = 60;
  const mix = (c, t, k) => { const a = hex2rgba(c, 1).match(/\d+/g).map(Number), b = t === "w" ? [255, 255, 255] : [0, 0, 0]; return `rgb(${a.slice(0, 3).map((v, i) => Math.round(v + (b[i] - v) * k)).join(",")})`; };
  const id = "g" + Math.random().toString(36).slice(2, 8);
  let s = `<svg width="${size}" height="${size}" viewBox="0 0 100 100" class="gotita"><defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${mix(color, "w", 0.35)}"/><stop offset=".5" stop-color="${color}"/><stop offset="1" stop-color="${mix(color, "b", 0.12)}"/></linearGradient></defs>`;
  s += `<ellipse cx="50" cy="97" rx="20" ry="2" fill="rgba(0,0,0,.12)"/>`;
  s += `<path d="M50 4 C62 22 88 42 88 62 C88 82 71 93 50 93 C29 93 12 82 12 62 C12 42 38 22 50 4Z" fill="url(#${id})"/>`;
  s += `<ellipse cx="30" cy="56.5" rx="5" ry="8.5" fill="rgba(255,255,255,.55)"/><circle cx="31" cy="70" r="3" fill="rgba(255,255,255,.55)"/>`;
  s += `<ellipse cx="30" cy="68.5" rx="5" ry="2.5" fill="rgba(255,128,161,.45)"/><ellipse cx="70" cy="68.5" rx="5" ry="2.5" fill="rgba(255,128,161,.45)"/>`;
  const closed = (x, happy) => `<path d="M${x - er} ${eyeY} Q${x} ${happy ? eyeY - er * 1.6 : eyeY + er * 1.2} ${x + er} ${eyeY}" stroke="${ink}" stroke-width="2.8" fill="none" stroke-linecap="round"/>`;
  const open = (x, r) => `<circle cx="${x}" cy="${eyeY}" r="${r}" fill="${ink}"/><circle cx="${x - r * 0.3}" cy="${eyeY - r * 0.35}" r="${r * 0.38}" fill="#fff"/>`;
  const heart = (x) => { const k = er * 1.3; return `<path d="M${x} ${eyeY + k * 0.8} C${x - k * 1.6} ${eyeY - k * 0.2} ${x - k * 0.6} ${eyeY - k * 1.3} ${x} ${eyeY - k * 0.3} C${x + k * 0.6} ${eyeY - k * 1.3} ${x + k * 1.6} ${eyeY - k * 0.2} ${x} ${eyeY + k * 0.8}Z" fill="#ff4f7a"/>`; };
  if (mood === "love") s += heart(lx) + heart(rx);
  else if (blink || mood === "sleepy") s += closed(lx, mood !== "sleepy") + closed(rx, mood !== "sleepy");
  else if (mood === "wink") s += closed(lx, true) + open(rx, er);
  else s += `<g class="ojos">${open(lx, er) + open(rx, er)}</g>`;
  const my = 72;
  if (mood === "sad") s += `<path d="M45 ${my + 2} Q50 ${my - 2.5} 55 ${my + 2}" stroke="${ink}" stroke-width="2.8" fill="none" stroke-linecap="round"/>`;
  else if (mood === "sleepy") s += `<path d="M47 ${my} L53 ${my}" stroke="${ink}" stroke-width="2.8" stroke-linecap="round"/><path d="M76 30 L84 30 L76 38 L84 38" stroke="${ink}" stroke-opacity=".6" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`;
  else s += `<path d="M44 ${my - 0.5} Q50 ${my + 5} 56 ${my - 0.5}" stroke="${ink}" stroke-width="2.8" fill="none" stroke-linecap="round"/>`;
  const acc = {
    gorro: `<path d="M30 30 C32 2 68 2 70 30Z" fill="#ff8fa3"/><rect x="27" y="27" width="46" height="8" rx="4" fill="#ffd1da"/><circle cx="50" cy="6" r="6" fill="#fff"/>`,
    gafas: `<circle cx="40" cy="60" r="7" fill="rgba(255,255,255,.25)"/><circle cx="60" cy="60" r="7" fill="rgba(255,255,255,.25)"/><circle cx="40" cy="60" r="7.4" stroke="${ink}" stroke-width="2.2" fill="none"/><circle cx="60" cy="60" r="7.4" stroke="${ink}" stroke-width="2.2" fill="none"/><path d="M48.5 60 L51.5 60" stroke="${ink}" stroke-width="2.2"/>`,
    lazo: `<path d="M50 20 L36 12 L37 30Z M50 20 L64 12 L63 30Z" fill="#ff6b9a"/><circle cx="50" cy="20" r="3.5" fill="#ff3d7f"/>`,
    corona: `<path d="M34 24 L34 10 L42 17 L50 5 L58 17 L66 10 L66 24Z" fill="#ffc94d"/><circle cx="50" cy="17" r="2.2" fill="#ff6b6b"/>`,
    auriculares: `<path d="M20.6 61 A32 30 0 0 1 79.4 61" stroke="#8fc8ff" stroke-width="4" fill="none" stroke-linecap="round" transform="translate(0,-14)"/><rect x="11" y="48" width="10" height="18" rx="5" fill="#8fc8ff"/><rect x="79" y="48" width="10" height="18" rx="5" fill="#8fc8ff"/>`,
    flor: [0, 1, 2, 3, 4].map((i) => `<circle cx="${68 + Math.cos((i * 72 * Math.PI) / 180) * 5}" cy="${36 + Math.sin((i * 72 * Math.PI) / 180) * 5}" r="4.5" fill="#ffb3c7"/>`).join("") + `<circle cx="68" cy="36" r="3.5" fill="#ffd166"/>`,
  };
  return s + (acc[hat] || "") + "</svg>";
}

// ---------- gráficos ----------
/** línea con área (patrimonio); `id` para el puntero */
function areaChart(points, { id, color = "var(--accent)", h = 130 } = {}) {
  const W = 600, vs = points.map((p) => p.v), min = Math.min(...vs), max = Math.max(...vs);
  const span = max - min || Math.max(1, Math.abs(max) * 0.05);
  const pad = h * 0.08;
  const xy = points.map((p, i) => [(i / Math.max(1, points.length - 1)) * W, pad + (1 - (p.v - min) / span) * (h - pad * 2)]);
  let d = `M${xy[0][0]},${xy[0][1]}`;
  for (let i = 1; i < xy.length; i++) { const [x0, y0] = xy[i - 1], [x1, y1] = xy[i], cx = (x0 + x1) / 2; d += ` C${cx},${y0} ${cx},${y1} ${x1},${y1}`; }
  const gid = "a" + id;
  return `<svg class="chart" data-chart="${id}" viewBox="0 0 ${W} ${h}" preserveAspectRatio="none" style="height:${h}px">
    <defs><linearGradient id="${gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${color}" stop-opacity=".45"/><stop offset="1" stop-color="${color}" stop-opacity="0"/></linearGradient></defs>
    <path d="${d} L${W},${h} L0,${h}Z" fill="url(#${gid})"/>
    <path d="${d}" fill="none" stroke="${color}" stroke-width="3" stroke-linecap="round" vector-effect="non-scaling-stroke"/>
    <line class="rule" x1="0" x2="0" y1="0" y2="${h}" stroke="var(--text)" stroke-opacity=".35" vector-effect="non-scaling-stroke" style="display:none"/>
  </svg>`;
}
/** donut: lista de {v, color, id} */
function donut(items, { size = 120, inner = 0.62, sel = null, gap = 2 } = {}) {
  const tot = items.reduce((s, x) => s + x.v, 0) || 1, R = size / 2, cx = R, cy = R;
  let a0 = -Math.PI / 2, out = "";
  for (const x of items) {
    const frac = x.v / tot, a1 = a0 + frac * Math.PI * 2, g = items.length > 1 ? (gap / R) : 0;
    const outer = sel && sel === x.id ? R : sel ? R * 0.94 : R * 0.97, ri = R * inner;
    const s0 = a0 + g / 2, s1 = Math.max(s0 + 0.001, a1 - g / 2), large = s1 - s0 > Math.PI ? 1 : 0;
    const p = (r, a) => `${cx + r * Math.cos(a)},${cy + r * Math.sin(a)}`;
    out += `<path data-act="${x.act || ""}" data-arg="${x.id}" d="M${p(outer, s0)} A${outer},${outer} 0 ${large} 1 ${p(outer, s1)} L${p(ri, s1)} A${ri},${ri} 0 ${large} 0 ${p(ri, s0)}Z" fill="${x.color}" opacity="${!sel || sel === x.id ? 1 : 0.3}"/>`;
    a0 = a1;
  }
  return `<svg class="donut" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">${out}</svg>`;
}

// ---------- Inicio ----------
const Home = {
  render() {
    const h = new Date().getHours();
    const greet = (h < 6 ? "Buenas noches" : h < 14 ? "Buenos días" : h < 21 ? "Buenas tardes" : "Buenas noches") + ", " + S.settings.name;
    const cards = S.home.filter((x) => x.on).map((x, i) => {
      const html = Home.card(x.id);
      return html ? `<div class="appear ${x.id === "semana" || x.id === "patrimonio" || x.id === "cuentas" ? "full" : ""}" style="animation-delay:${Math.min(i, 6) * 0.04}s">${html}</div>` : "";
    }).join("");
    return {
      title: greet,
      left: S.settings.mascot ? `<button data-act="wink" class="gotita-btn" style="width:44px;height:44px;display:grid;place-items:center">${gotita(Calc.mood, 38)}</button>` : "",
      right: `<button class="circ" data-act="toggleHide">${ic(UI.hide ? "eye-off" : "eye")}</button>`,
      wide: true,
      body: `<div class="stack home">${cards}<button class="card press" data-act="customize" style="text-align:center;font-size:15px;font-weight:600;padding:14px">${ic("layout-grid")} Personalizar inicio</button></div>`,
    };
  },
  card(id) {
    switch (id) {
      case "semana": return Home.week();
      case "patrimonio": return Home.hero();
      case "cuentas": return Home.accounts();
      case "horas": return S.companies.length || S.job ? Home.work() : "";
      case "mes": return Home.month();
      case "categorias": return Home.cats();
      case "proximos": return Home.upcoming();
      case "recientes": return Home.recent();
      case "inversiones": return Home.invest();
      case "deudas": return Home.debts();
      case "disponible": return Home.allowance();
    }
    return "";
  },
  week() {
    const p = S.plan;
    if (!p || !p.on) return "";
    const today = Day.today, waiting = today < p.start, w = Calc.week(waiting ? p.start : today);
    if (!w) return "";
    if (waiting) return `<div class="card p20">${shead("Plan de ahorro")}<b>Empieza el ${esc(Day.header(p.start).toLowerCase())}</b><div class="sec">${amt(w.budget)} a la semana</div></div>`;
    const top = Math.max(w.budget / 7, 0.01, ...w.days.map((d) => d.amount));
    const bars = w.days.map((d, i) => { const v = Math.max(0, d.amount), now = d.date === today; return `<div style="flex:1;text-align:center;opacity:${d.date > today ? 0.5 : 1}"><div style="height:54px;border-radius:99px;background:rgba(127,127,127,.15);display:flex;align-items:flex-end;overflow:hidden"><div style="width:100%;border-radius:99px;height:${v > 0 ? Math.max(8, (54 * v) / top) : 0}px;background:${v > (w.budget / 7) * 1.5 ? "#ff9f0a" : "var(--accent)"}"></div></div><div class="${now ? "acc" : "sec"}" style="font-size:11px;font-weight:${now ? 800 : 500};margin-top:6px">${"LMXJVSD"[i]}</div></div>`; }).join("");
    const s = Calc.saving(), money = (v) => amt(v);
    const line = !s ? "Esperando la nómina" : s.short > 0.5 ? `<span class="neg">Has sacado ${money(s.short)} del ahorro</span>` : s.toMove > 0.5 && today <= Day.add(s.since, 5) ? `Pasa ${money(s.toMove)} a ${esc(Calc.account(p.spendId)?.name || "tu cuenta")}` : `<span class="inc">Guardados ${money(s.kept)}</span>`;
    return `<div class="card p20 hero">${shead("Esta semana")}<div class="big ${w.left < 0 ? "neg" : ""}">${amt(Math.abs(w.left))}</div>
      <div class="sec" style="font-size:15px;margin-bottom:14px">${w.left < 0 ? `te has pasado de ${amt(w.budget)}` : `te quedan de ${amt(w.budget)} · ${amt(w.perDay)} al día`}</div>
      <div style="display:flex;gap:8px">${bars}</div><div class="hdiv" style="margin:14px 0"></div><div style="font-size:15px;font-weight:600">${line}</div></div>`;
  },
  hero() {
    const series = Calc.netWorthSeries(30), now = Calc.netWorth, diff = now - series[0].v;
    App.charts.nw = series;
    return `<div class="card p20 hero">
      <div class="lbl" id="nw-label">Patrimonio</div>
      <div class="big" id="nw-value">${amt(now)}</div>
      <div class="row" style="gap:6px;font-size:15px;font-weight:600" ${""}><span class="${diff >= 0 ? "inc" : "neg"}">${ic(diff >= 0 ? "arrow-up-right" : "arrow-down-right")} ${amt(diff, { signed: true })}</span><span class="sec" style="font-weight:400">en 30 días</span></div>
      ${areaChart(series, { id: "nw" })}
      <div class="stats2"><div><span class="cap">Efectivo</span><b>${amt(Calc.cashTotal)}</b></div><div><span class="cap">Inversiones</span><b>${amt(Calc.investValue)}</b></div></div>
    </div>`;
  },
  STYLES: [["cuadricula", "Cuadrícula de 4", "grid-2x2"], ["carrusel", "Carrusel", "columns-2"], ["lista", "Lista", "list"], ["pequeno", "Pequeñas", "grid-3x3"], ["grande", "Grandes", "rows-3"]],
  accCard(a, h) {
    return `<button class="accard press" data-act="openAccount" data-arg="${a.id}" style="height:${h}px;${grad(a.color)}">
      <span class="ico">${esc(a.icon)}${ic("chevron-right")}</span><span class="nm ell">${esc(a.name)}</span><span class="v">${amt(Calc.value(a))}</span></button>`;
  },
  accounts() {
    const st = S.accountsStyle, accs = Calc.accounts();
    const styleIcon = (Home.STYLES.find((x) => x[0] === st) || Home.STYLES[0])[2];
    let inner;
    if (st === "cuadricula") inner = `<div class="grid2">${accs.map((a) => Home.accCard(a, 118)).join("")}</div>`;
    else if (st === "lista") inner = `<div class="card p12">${accs.map((a, i) => `${i ? '<div class="hdiv" style="margin-left:50px"></div>' : ""}<button class="row press" data-act="openAccount" data-arg="${a.id}" style="width:100%;padding:9px 0">${bubble(a.icon, a.color, 38)}<span class="grow ell" style="text-align:left;font-weight:600">${esc(a.name)}</span><b>${amt(Calc.value(a))}</b></button>`).join("")}</div>`;
    else if (st === "pequeno") inner = `<div class="grid3">${accs.map((a) => `<button class="accard press" data-act="openAccount" data-arg="${a.id}" style="height:92px;padding:11px;border-radius:18px;box-shadow:none;${grad(a.color)}"><span style="font-size:20px">${esc(a.icon)}</span><span class="nm ell" style="font-size:12px">${esc(a.name)}</span><span class="v" style="font-size:15px">${amt(Calc.value(a))}</span></button>`).join("")}</div>`;
    else if (st === "grande") inner = `<div class="stack" style="gap:12px">${accs.map((a) => `<button class="accard press" data-act="openAccount" data-arg="${a.id}" style="height:170px;padding:20px;border-radius:26px;${grad(a.color)}"><span class="ico" style="font-size:34px">${esc(a.icon)}<span style="font-size:12px;font-weight:700;padding:5px 10px;border-radius:99px;background:rgba(255,255,255,.18)">${esc(ACCOUNT_TYPES[a.type]?.[0] ?? "")}</span></span><span class="nm" style="font-size:17px">${esc(a.name)}</span><span class="v rnd" style="font-size:34px">${amt(Calc.value(a))}</span></button>`).join("")}</div>`;
    else inner = `<div class="acc-strip">${accs.map((a) => Home.accCard(a, 128)).join("")}</div>`;
    return `<div><div class="shead" style="margin-bottom:10px"><h3>Cuentas</h3><button class="circ" style="width:34px;height:34px;font-size:15px;background:var(--card);color:var(--text)" data-act="accStyleMenu">${ic(styleIcon)}</button></div>${inner}</div>`;
  },
  work() {
    const month = Day.today.slice(0, 7), w = Work.monthSummary(month), jm = Work.jobMonth(month);
    const item = (text, label, v) => `<div class="grow"><b style="font-size:20px;display:block" class="${label === "pendiente" && v > 0 ? "org" : ""}">${text ?? amt(v)}</b><span class="sec" style="font-size:12px">${label}</span></div>`;
    return `<button class="card press" data-act="openWork" style="width:100%;text-align:left">
      <div class="row" style="margin-bottom:12px"><b style="font-size:20px" class="grow">${ic("briefcase")} Trabajo de ${Day.month(Day.today).toLowerCase()}</b><span class="sec">${ic("chevron-right")}</span></div>
      <div class="row">${jm ? item(null, "llevas (neto)", w.net) + item(null, "al día", jm.dayNet) + item(null, "pendiente", w.pendingNet) : item(Hours.dec(w.normalMin + w.nightMin) + " h", "trabajadas") + item(null, "neto estimado", w.net) + item(null, "pendiente", w.pendingNet)}</div>
    </button>`;
  },
  tile: (label, v, icon, color) => `<div class="tile"><span style="color:${color}">${ic(icon)}</span><div class="cap">${label}</div><b>${amt(v)}</b></div>`,
  month() {
    const start = Calc.periodStart(Day.today), r = Calc.periodRange(start), pr = Calc.periodRange(Day.addMonths(start, -1));
    const spent = Calc.spent(r), earned = Calc.earned(r), elapsed = Day.diff(start, Day.today);
    const prevSpent = Calc.spent([pr[0], [pr[1], Day.add(pr[0], elapsed)].sort()[0]]), prevTotal = Calc.spent(pr);
    const budget = S.categories.filter((c) => c.kind === "expense").reduce((s, c) => s + c.budget, 0);
    let cmp = "";
    if (prevSpent > 0 && prevTotal >= 100) {
      const pct = (spent / prevSpent - 1) * 100;
      cmp = `<div style="font-size:13px;font-weight:500" class="${pct <= 0 ? "inc" : "org"}">${ic(pct <= 0 ? "thumbs-up" : "triangle-alert")} Llevas un ${Money.num(Math.abs(pct))} % ${pct <= 0 ? "menos" : "más"} que el mes pasado</div>`;
    }
    return `<div class="card">${shead(Day.month(start))}
      <div class="row" style="gap:12px;margin-bottom:14px">${Home.tile("Gastado", spent, "circle-arrow-down", "var(--neg)")}${Home.tile("Ingresado", earned, "circle-arrow-up", "var(--income)")}</div>
      <div class="row" style="margin-bottom:${cmp || budget ? 14 : 0}px"><span class="sec grow">Balance del mes</span><b class="${earned - spent >= 0 ? "inc" : "neg"}">${amt(earned - spent, { signed: true })}</b></div>
      ${cmp}${budget > 0 ? `<div style="margin-top:14px"><div class="row" style="margin-bottom:6px"><b class="grow" style="font-size:15px">Presupuesto</b><span class="sec" style="font-size:12px">${Money.eur(spent)} de ${Money.eur(budget)}</span></div>${bar(spent / budget, spent > budget ? "#ff453a" : "var(--accent)")}</div>` : ""}
    </div>`;
  },
  cats() {
    const r = Calc.periodRange(Calc.periodStart(Day.today)), cats = Calc.byCategory(r).slice(0, 6), total = cats.reduce((s, c) => s + c.total, 0);
    return `<div class="card">${shead("En qué gastas", "Análisis", "go", "analisis")}
      ${cats.length ? `<div class="row" style="gap:18px">${donut(cats.map((c) => ({ v: c.total, color: c.cat.color, id: c.cat.id })))}
        <div class="grow" style="display:flex;flex-direction:column;gap:8px">${cats.slice(0, 4).map((c) => `<div class="row" style="gap:8px"><span>${esc(c.cat.icon)}</span><span class="grow ell" style="font-size:15px">${esc(c.cat.name)}</span><b class="sec" style="font-size:12px">${Math.round((c.total / Math.max(total, 0.01)) * 100)} %</b></div>`).join("")}</div></div>`
        : `<div class="sec">Aún no hay gastos este mes</div>`}
    </div>`;
  },
  upcoming() {
    const up = Calc.upcoming(21).slice(0, 4);
    if (!up.length) return "";
    return `<div class="card">${shead("Próximos cargos")}<div class="stack" style="gap:12px">${up.map((u) => `<div class="row">
      <span style="font-size:30px;color:${u.r.type === "invest" ? "var(--income)" : "var(--accent)"}">${ic(u.r.type === "invest" ? "trending-up" : "calendar")}</span>
      <span class="grow"><b style="display:block">${esc(u.r.name)}</b><span class="sec" style="font-size:15px">${Day.header(u.date)}</span></span><b>${amt(-u.r.amount)}</b></div>`).join("")}</div></div>`;
  },
  recent() {
    const rec = [...S.txs].sort((a, b) => (sortKey(a) > sortKey(b) ? -1 : 1)).slice(0, 6);
    return `<div class="card">${shead("Últimos movimientos", "Ver todos", "go", "movimientos")}<div class="list" style="background:none;box-shadow:none;padding:0;backdrop-filter:none">${rec.map((t) => txRow(t, true, false)).join("")}</div></div>`;
  },
  invest() {
    const as = S.assets.filter((a) => !a.archived).sort((a, b) => Calc.assetValue(b) - Calc.assetValue(a));
    return `<div class="card">${shead("Inversiones", "Ver", "go", "inversiones")}<b style="font-size:24px;display:block;margin-bottom:12px">${amt(Calc.investValue)}</b>
      ${as.length ? as.slice(0, 4).map((a) => { const ch = Calc.dayChange(a); return `<div class="row" style="margin-top:8px"><b class="grow ell" style="font-size:15px">${esc(a.name)}</b>${ch != null ? `<b style="font-size:12px" class="${ch >= 0 ? "inc" : "neg"}">${ch >= 0 ? "+" : ""}${Money.num(ch)} %</b>` : ""}<b style="font-size:15px">${amt(Calc.assetValue(a))}</b></div>`; }).join("") : `<div class="sec">Sin inversiones</div>`}</div>`;
  },
  debts() {
    const ps = Calc.peopleSorted().filter((p) => Math.abs(Calc.debtBalance(p.id)) > 0.004);
    return `<div class="card">${shead("Cuentas claras", "Ver", "go", "cuentas")}
      <div class="row" style="gap:12px;margin-bottom:12px">${Home.tile("Te deben", Calc.owedToMe, "arrow-down-left", "var(--income)")}${Home.tile("Debes", Calc.iOwe, "arrow-up-right", "var(--neg)")}</div>
      ${ps.slice(0, 4).map((p) => { const b = Calc.debtBalance(p.id); return `<div class="row" style="margin-top:12px"><span>${esc(p.emoji)}</span><b class="grow" style="font-size:15px">${esc(p.name)}</b><b style="font-size:15px" class="${b >= 0 ? "inc" : "neg"}">${amt(b, { signed: true })}</b></div>`; }).join("")}</div>`;
  },
  allowance() {
    const a = Calc.allowance(), lvl = a.base > 0 ? Math.max(0, Math.min(1, a.left / a.base)) : 0;
    return `<div class="card">${shead("Disponible hoy")}
      <div class="tank" style="position:relative;height:170px;border-radius:18px;overflow:hidden;background:var(--fill)">
        <svg viewBox="0 0 400 170" preserveAspectRatio="none" style="position:absolute;inset:0;width:100%;height:100%">
          <g style="transform:translateY(${(1 - lvl) * 170}px);transition:transform 2s cubic-bezier(.2,.9,.3,1.1)">
            <path class="ola2" d="M0 6 Q50 -6 100 6 T200 6 T300 6 T400 6 T500 6 T600 6 T700 6 T800 6 V400 H0Z" fill="${hex2rgba(S.settings.accent, 0.45)}"/>
            <path class="ola" d="M0 8 Q50 0 100 8 T200 8 T300 8 T400 8 T500 8 T600 8 T700 8 T800 8 V400 H0Z" fill="var(--accent)"/>
          </g></svg>
        <div style="position:absolute;left:18px;top:18px;font-size:40px;font-weight:800" class="rnd">${a.base <= 0 ? `<span style="font-size:20px">Sin presupuesto</span>` : amt(a.perDay)}</div>
        ${S.settings.mascot ? `<div style="position:absolute;right:18px;top:${Math.min(116, Math.max(0, (1 - lvl) * 170 - 40))}px">${gotita(Calc.mood, 54)}</div>` : ""}
      </div>
      ${a.base > 0 ? `<div style="font-size:15px;font-weight:600;margin-top:10px;padding:0 4px" class="${a.left >= 0 ? "sec" : "neg"}">${UI.hide ? "•••• €" : a.left >= 0 ? `${Money.eur(a.left)} para ${a.daysLeft} días` : `Te has pasado ${Money.eur(-a.left)}`}</div>` : ""}</div>`;
  },
};
const ACCOUNT_TYPES = { corriente: ["Cuenta corriente", "🏦"], ahorro: ["Ahorro", "🐷"], efectivo: ["Efectivo", "💶"], tarjeta: ["Tarjeta de crédito", "💳"], exchange: ["Exchange cripto", "🪙"], broker: ["Bróker", "📊"], activo: ["Bien (casa, coche…)", "🏠"], deuda: ["Préstamo o hipoteca", "📉"], otro: ["Otro", "💼"] };

// ---------- Movimientos ----------
const Txs = {
  q: "", month: Day.today.slice(0, 7), type: null, account: null,
  filtered() {
    const q = Txs.q.trim().toLowerCase();
    return S.txs.filter((t) => {
      if (!q && t.date.slice(0, 7) !== Txs.month) return false;
      if (Txs.type && t.type !== Txs.type) return false;
      if (Txs.account && t.accountId !== Txs.account && t.toAccountId !== Txs.account) return false;
      if (q) {
        const cat = (Calc.category(t.categoryId)?.name || "").toLowerCase(), hay = (t.title + " " + t.note).toLowerCase();
        if (!hay.includes(q) && !cat.includes(q) && !Money.num(t.amount).includes(q)) return false;
      }
      return true;
    }).sort((a, b) => (sortKey(a) > sortKey(b) ? -1 : 1));
  },
  render() {
    const list = Txs.filtered(), groups = [];
    for (const t of list) {
      const v = t.type === "expense" ? -t.amount : t.type === "transfer" ? (Txs.account ? (t.toAccountId === Txs.account ? t.amount : -t.amount) : 0) : t.amount;
      const g = groups.find((x) => x.day === t.date);
      if (g) { g.items.push(t); g.total += v; } else groups.push({ day: t.date, items: [t], total: v });
    }
    const months = [...new Set(S.txs.map((t) => t.date.slice(0, 7))).add(Day.today.slice(0, 7))].sort();
    const out = list.filter((t) => t.type === "expense" && !t.excluded).reduce((s, t) => s + t.amount, 0);
    const inc = list.filter((t) => t.type === "income" && !t.excluded).reduce((s, t) => s + t.amount, 0);
    const pill = (label, v, color, icon) => `<div class="pill"><span class="dot" style="color:${color};background:${color.replace(")", ",.18)").replace("var(--neg,.18)", "rgba(255,107,107,.18)")}">${ic(icon)}</span><span><span class="cap">${label}</span><b>${amt(v)}</b></span></div>`;
    const filtered = Txs.type || Txs.account;
    return {
      title: "Movimientos",
      right: `<button class="circ" data-act="txFilter" style="${filtered ? "color:var(--accent)" : ""}">${ic("list-filter")}</button>`,
      body: `<label class="search">${ic("search")}<input id="txq" placeholder="Buscar concepto, nota o importe" value="${esc(Txs.q)}" autocomplete="off"></label>
        <div class="chips" id="months" style="opacity:${Txs.q ? 0.35 : 1}">${months.map((m) => `<button class="chip press ${m === Txs.month ? "on" : ""}" data-act="txMonth" data-arg="${m}">${Day.month(m + "-01")}</button>`).join("")}</div>
        <div class="pills">${pill("Gastos", out, "rgb(255,107,107)", "arrow-down")}${pill("Ingresos", inc, "rgb(74,214,143)", "arrow-up")}</div>
        ${groups.map((g) => `<div class="gtitle"><b>${Day.header(g.day)}</b><span>${amt(g.total, { signed: true })}</span></div><div class="list">${g.items.map((t) => txRow(t)).join("")}</div>`).join("")}
        ${groups.length ? "" : `<div class="empty">${ic(Txs.q ? "search" : "scroll-text")}${Txs.q ? "Sin resultados" : "Sin movimientos"}</div>`}`,
      after() { const m = $("#months .on"); if (m) m.scrollIntoView({ inline: "end", block: "nearest" }); },
    };
  },
};

// ---------- Análisis ----------
const Stats = {
  start: null, income: false, sel: null, open: null, showAll: false,
  render() {
    if (!Stats.start) Stats.start = Calc.periodStart(Day.today);
    const r = Calc.periodRange(Stats.start), kind = Stats.income ? "income" : "expense";
    const cats = Calc.byCategory(r, kind), total = cats.reduce((s, c) => s + c.total, 0), sel = cats.find((c) => c.cat.id === Stats.sel);
    const spent = Calc.spent(r), earned = Calc.earned(r);
    const days = Math.max(1, Math.min(Day.diff(r[0], Day.today) + 1, 31));
    const saving = earned > 0 ? ((earned - spent) / earned) * 100 : 0;
    const kpi = (label, v, icon, c) => `<div class="card p14"><span style="color:${c};font-size:24px">${ic(icon)}</span><div class="cap" style="margin:8px 0">${label}</div><b class="num" style="font-size:20px">${UI.hide && v.includes("€") ? "•••• €" : v}</b></div>`;
    // últimos 6 meses
    const bars = [];
    for (let k = 5; k >= 0; k--) { const s = Day.addMonths(Stats.start, -k), rr = Calc.periodRange(s); bars.push({ label: Day.month(s).slice(0, 3), inc: Calc.earned(rr), out: Calc.spent(rr) }); }
    const bmax = Math.max(1, ...bars.flatMap((b) => [b.inc, b.out]));
    const budgets = S.categories.filter((c) => c.kind === "expense" && c.budget > 0), spentBy = Object.fromEntries(Calc.byCategory(r).map((c) => [c.cat.id, c.total]));
    const top = {};
    for (const t of Calc.txsIn(r)) if (t.type === "expense" && !t.excluded) { const k = t.title || Calc.category(t.categoryId)?.name || "Sin concepto"; top[k] = (top[k] || 0) + t.amount; }
    const topL = Object.entries(top).sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).slice(0, 6);
    return {
      title: "Análisis", wide: true,
      body: `<div class="stack dash" style="gap:18px">
        <div class="row full" style="padding-top:4px"><button class="press" style="font-size:30px;color:var(--accent)" data-act="statsMove" data-arg="-1">${ic("chevron-left")}</button><b class="grow" style="text-align:center;font-size:20px">${Day.monthYear(Stats.start)}</b><button class="press" style="font-size:30px;color:var(--accent);${r[1] >= Day.today ? "opacity:.3;pointer-events:none" : ""}" data-act="statsMove" data-arg="1">${ic("chevron-right")}</button></div>
        <div class="grid2 appear full">${kpi("Gastado", Money.eur(spent), "circle-arrow-down", "var(--neg)")}${kpi("Ingresado", Money.eur(earned), "circle-arrow-up", "var(--income)")}${kpi("Ahorro", earned > 0 ? Money.pct(saving) : "—", "banknote", saving >= 0 ? "var(--income)" : "var(--neg)")}${kpi("Media al día", Money.eur(spent / days), "calendar", "var(--accent)")}</div>
        <div class="card appear donutcard" style="animation-delay:.05s">
          <div class="seg small" style="background:var(--fill)"><button class="${!Stats.income ? "on" : ""}" style="${!Stats.income ? "background:var(--card2);color:var(--text)" : ""}" data-act="statsKind" data-arg="0">Gastos</button><button class="${Stats.income ? "on" : ""}" style="${Stats.income ? "background:var(--card2);color:var(--text)" : ""}" data-act="statsKind" data-arg="1">Ingresos</button></div>
          ${cats.length ? `<div style="position:relative;display:grid;place-items:center;margin:14px 0">${donut(cats.map((c) => ({ v: c.total, color: c.cat.color, id: c.cat.id, act: "statsCat" })), { size: 230, inner: 0.64, sel: Stats.sel, gap: 2.5 })}
              <div style="position:absolute;text-align:center;width:130px;pointer-events:none"><div class="lbl ell">${sel ? esc(sel.cat.icon + " " + sel.cat.name) : "Total"}</div><b style="font-size:22px">${amt(sel ? sel.total : total)}</b>${sel ? `<div class="cap">${Money.num((sel.total / Math.max(total, 0.01)) * 100)} %</div>` : ""}</div></div>
            <div class="stack" style="gap:14px">${cats.map((c) => Stats.catLine(c, cats, r, kind, total)).join("")}</div>`
            : `<div class="sec" style="text-align:center;padding:50px 0">Nada en este periodo</div>`}
        </div>
        <div class="card appear" style="animation-delay:.1s"><b style="display:block;margin-bottom:12px">Últimos 6 meses</b>
          <div class="row" style="gap:14px;font-size:12px;margin-bottom:8px"><span><i style="display:inline-block;width:8px;height:8px;border-radius:50%;background:var(--income)"></i> Ingresos</span><span><i style="display:inline-block;width:8px;height:8px;border-radius:50%;background:#ff9f7a"></i> Gastos</span></div>
          <div style="display:flex;align-items:flex-end;gap:10px;height:180px">${bars.map((b) => `<div style="flex:1;display:flex;flex-direction:column;align-items:center;gap:6px;height:100%"><div style="flex:1;width:100%;display:flex;align-items:flex-end;justify-content:center;gap:3px"><i title="${Money.eur(b.inc)}" style="width:42%;height:${(b.inc / bmax) * 100}%;background:var(--income);border-radius:5px 5px 2px 2px;min-height:2px"></i><i title="${Money.eur(b.out)}" style="width:42%;height:${(b.out / bmax) * 100}%;background:#ff9f7a;border-radius:5px 5px 2px 2px;min-height:2px"></i></div><span class="cap">${b.label}</span></div>`).join("")}</div>
        </div>
        ${budgets.length ? `<div class="card appear" style="animation-delay:.15s"><b style="display:block;margin-bottom:14px">Presupuestos</b><div class="stack" style="gap:14px">${budgets.map((c) => { const s = spentBy[c.id] || 0; return `<div><div class="row" style="margin-bottom:6px"><span class="grow" style="font-size:15px;font-weight:500">${esc(c.icon + " " + c.name)}</span><b style="font-size:12px" class="${s > c.budget ? "neg" : "sec"}">${Money.eur(s)} / ${Money.eur(c.budget)}</b></div>${bar(s / c.budget, s > c.budget ? "#ff453a" : s > c.budget * 0.8 ? "#ff9f0a" : c.color)}</div>`; }).join("")}</div></div>` : ""}
        <div class="card appear" style="animation-delay:.2s"><b style="display:block;margin-bottom:10px">Dónde más gastas</b>${topL.length ? topL.map(([k, v], i) => `<div class="row" style="margin-top:10px"><b style="width:24px;height:24px;border-radius:50%;background:var(--fill2);display:grid;place-items:center;font-size:12px">${i + 1}</b><span class="grow ell" style="font-size:15px">${esc(k)}</span><b style="font-size:15px">${amt(v)}</b></div>`).join("") : `<div class="sec">Sin gastos</div>`}</div>
      </div>`,
    };
  },
  catLine(c, cats, r, kind, total) {
    const open = Stats.open === c.cat.id;
    let extra = "";
    if (open) {
      const list = Calc.txsIn(r).filter((t) => t.type === kind && !t.excluded && (t.categoryId || "") === c.cat.id).sort((a, b) => (sortKey(a) > sortKey(b) ? -1 : 1));
      const g = {};
      for (const t of list) { const k = t.title || "Sin concepto"; g[k] = g[k] || [0, 0]; g[k][0] += t.amount; g[k][1]++; }
      const concepts = Object.entries(g).sort((a, b) => b[1][0] - a[1][0] || (a[0] < b[0] ? -1 : 1));
      const shown = Stats.showAll ? list : list.slice(0, 8);
      extra = `<div class="breakdown" style="background:${hex2rgba(c.cat.color, 0.08)}">
        ${concepts.length > 1 ? `<div class="mini" style="margin-bottom:8px">POR CONCEPTO</div>${concepts.map(([k, v]) => `<div class="row" style="gap:8px;margin-top:8px"><span class="ell" style="font-size:15px">${esc(k)}</span>${v[1] > 1 ? `<b class="sec" style="font-size:12px">×${v[1]}</b>` : ""}<span class="grow"></span><span class="sec" style="font-size:12px">${Money.num((v[0] / Math.max(total, 0.01)) * 100)} %</span><b style="font-size:15px">${amt(v[0])}</b></div><div style="margin-top:6px">${bar(v[0] / Math.max(concepts[0][1][0], 0.01), hex2rgba(c.cat.color, 0.7), 4)}</div>`).join("")}<div style="height:12px"></div>` : ""}
        <div class="mini">MOVIMIENTOS · ${list.length}</div><div class="list" style="background:none;box-shadow:none;padding:0;backdrop-filter:none">${shown.map((t) => txRow(t, true, false)).join("")}</div>
        ${list.length > 8 ? `<button style="color:var(--accent);font-weight:600;font-size:15px;margin-top:4px" data-act="statsAll">${Stats.showAll ? "Ver menos" : `Ver los ${list.length}`}</button>` : ""}</div>`;
    }
    return `<div><button class="catline" data-act="statsCat" data-arg="${c.cat.id}" style="opacity:${!Stats.sel || Stats.sel === c.cat.id ? 1 : 0.45}">
      <div class="row" style="gap:8px;margin-bottom:6px"><span>${esc(c.cat.icon)}</span><span class="grow" style="font-size:15px;font-weight:500">${esc(c.cat.name)}</span><b style="font-size:15px">${amt(c.total)}</b><span class="ter" style="transition:transform .3s;transform:rotate(${open ? 180 : 0}deg)">${ic("chevron-down")}</span></div>
      ${bar(c.total / Math.max(cats[0].total, 0.01), c.cat.color, 6)}</button>${extra}</div>`;
  },
};

// ---------- Cuentas claras ----------
const DEBT_KINDS = { owe: "Te debe", debt: "Le debes", split: "Gasto a medias", theypaid: "Pagó por ti", pay: "Te ha pagado", ipay: "Le has pagado" };
function avatar(p, size = 44) {
  return `<span class="avatar" style="width:${size}px;height:${size}px;font-size:${size * 0.5}px;background:radial-gradient(circle at 35% 30%, ${hex2rgba(p.color, 0.55)}, ${hex2rgba(p.color, 0.15)} ${size}px);box-shadow:inset 0 0 0 2px ${p.color}">${p.photo ? `<img src="data:image/jpeg;base64,${p.photo}" style="width:100%;height:100%;border-radius:50%;object-fit:cover">` : esc(p.emoji)}</span>`;
}
function debtRow(m, showName = true) {
  const p = Calc.person(m.personId), isPay = m.kind === "pay" || m.kind === "ipay";
  const title = m.kind === "pay" ? `${p?.name ?? ""} te ha pagado` : m.kind === "ipay" ? `Le has pagado a ${p?.name ?? ""}` : m.concept || DEBT_KINDS[m.kind];
  const sub = [showName && !isPay ? p?.name : null, DEBT_KINDS[m.kind], Day.short(m.date)].filter(Boolean).join(" · ");
  return `<div class="li"><div class="row" style="padding:9px 0">${p ? avatar(p, 40) : ""}<span class="grow"><b class="ell" style="display:block">${esc(title)}</b><span class="sec ell" style="font-size:12px;display:block">${esc(sub)}</span></span>
    ${isPay ? `<b class="sec" style="font-size:15px">${ic("check")} ${Money.eur(Math.abs(m.amount))}</b>` : `<b class="${m.amount > 0 ? "inc" : "neg"}">${amt(m.amount, { signed: true })}</b>`}</div>
    <div class="acts"><button class="del" data-act="askDelDebt" data-arg="${m.id}">${ic("trash-2")}</button></div></div>`;
}
const Debts = {
  render() {
    if (!S.people.length) return { title: "Cuentas", right: `<button class="circ" data-act="newPerson">${ic("user-plus")}</button>`, body: `<div class="empty"><div style="font-size:64px">🤝</div>Que no se te olvide nadie<br><br><button class="pillbtn acc" data-act="newPerson">${ic("user-plus")} Añadir a alguien</button></div>` };
    const them = Calc.owedToMe, me = Calc.iOwe, net = them - me;
    const action = (t, icon, c, k) => `<button class="press" data-act="newDebt" data-arg="${k}" style="flex:1;padding:14px 0;border-radius:18px;background:var(--card);display:flex;flex-direction:column;align-items:center;gap:6px"><span style="font-size:28px;color:${c}">${ic(icon)}</span><b style="font-size:12px">${t}</b></button>`;
    const recent = [...S.debts].sort((a, b) => (a.date !== b.date ? (a.date < b.date ? 1 : -1) : b.created - a.created)).slice(0, 8);
    return {
      title: "Cuentas",
      right: `<button class="circ" data-act="newPerson">${ic("user-plus")}</button>`,
      body: `<div class="stack" style="gap:18px">
        <div class="card p20"><div class="lbl">Balance total</div><div class="rnd" style="font-size:42px;font-weight:800">${amt(net, { signed: net !== 0, cls: net > 0 ? "inc" : net < 0 ? "neg" : "" })}</div>
          <div class="sec" style="font-size:15px;margin-bottom:8px">${net > 0 ? "A tu favor: te deben más de lo que debes" : net < 0 ? "En contra: debes más de lo que te deben" : "Todo en paz 🙌"}</div>
          ${them + me > 0 ? `<div style="display:flex;gap:3px;height:10px"><i style="width:${(them / (them + me)) * 100}%;min-width:4px;border-radius:99px;background:var(--income)"></i><i style="flex:1;border-radius:99px;background:var(--neg)"></i></div>
          <div class="row" style="font-size:13px;margin-top:8px"><span class="grow"><i style="display:inline-block;width:8px;height:8px;border-radius:50%;background:var(--income)"></i> <span class="sec">Te deben</span> <b>${amt(them)}</b></span><span><i style="display:inline-block;width:8px;height:8px;border-radius:50%;background:var(--neg)"></i> <span class="sec">Debes</span> <b>${amt(me)}</b></span></div>` : ""}</div>
        <div class="row" style="gap:10px">${action("Me debe", "arrow-down-left", "var(--income)", "owe")}${action("Le debo", "arrow-up-right", "var(--neg)", "debt")}${action("A medias", "users", "var(--accent)", "split")}${action("Pagó otro", "credit-card", "var(--orange)", "theypaid")}</div>
        <div><div class="ghead">Personas</div><div class="list">${Calc.peopleSorted().map((p) => { const b = Calc.debtBalance(p.id), l = Calc.lastDebt(p.id); return `<div class="li"><button class="row press" style="width:100%;text-align:left;padding:10px 0" data-act="openPerson" data-arg="${p.id}">${avatar(p, 46)}
            <span class="grow"><b>${esc(p.name)}</b>${p.nick ? ` <span class="sec">· ${esc(p.nick)}</span>` : ""}<span class="sec" style="display:block;font-size:12px">${l ? "Último movimiento: " + Day.header(l.date).toLowerCase() : "Sin movimientos"}</span></span>
            <span style="text-align:right">${b === 0 ? `<b class="sec" style="font-size:15px">En paz</b>` : `<b class="${b > 0 ? "inc" : "neg"}">${amt(Math.abs(b))}</b><span class="sec" style="display:block;font-size:11px">${b > 0 ? "te debe" : "le debes"}</span>`}</span><span class="ter">${ic("chevron-right")}</span></button></div>`; }).join("")}</div></div>
        ${recent.length ? `<div><div class="ghead">Últimos movimientos</div><div class="list">${recent.map((m) => debtRow(m)).join("")}</div></div>` : ""}
      </div>`,
    };
  },
  person(id) {
    const p = Calc.person(id);
    if (!p) return { title: "", body: `<div class="empty">Persona eliminada</div>` };
    const b = Calc.debtBalance(p.id), moves = S.debts.filter((d) => d.personId === p.id).sort((a, c) => (a.date !== c.date ? (a.date < c.date ? 1 : -1) : c.created - a.created));
    const small = (t, k, c) => `<button class="press" data-act="newDebt" data-arg="${k}|${p.id}" style="flex:1;padding:12px 0;border-radius:14px;font-size:15px;font-weight:600;color:${c};background:color-mix(in srgb, ${c} 18%, transparent)">${t}</button>`;
    return {
      title: p.name, inline: true,
      right: `<button class="pillbtn acc" data-act="editPerson" data-arg="${p.id}">Editar</button>`,
      body: `<div class="stack" style="gap:18px"><div style="text-align:center;display:flex;flex-direction:column;align-items:center;gap:8px;padding:8px 0">${avatar(p, 92)}<b style="font-size:24px">${esc(p.name)}</b>${p.nick ? `<span class="sec">${esc(p.nick)}</span>` : ""}
          ${b === 0 ? `<b class="rnd" style="font-size:36px">En paz</b>` : `<b class="rnd ${b > 0 ? "inc" : "neg"}" style="font-size:40px">${amt(Math.abs(b))}</b>`}<span class="sec">${b > 0 ? "te debe" : b < 0 ? "le debes" : "no os debéis nada 🙌"}</span></div>
        ${b !== 0 ? `<button class="bigbtn press" style="background:${b > 0 ? "#30d158" : "#ff9f0a"}" data-act="settle" data-arg="${p.id}">${ic("circle-check")} ${b > 0 ? "Me lo ha pagado todo" : "Ya le he pagado todo"}</button>
          <div class="row" style="gap:10px"><button class="pillbtn press grow" data-act="partial" data-arg="${p.id}">${ic("contrast")} Pago parcial</button>${b > 0 ? `<button class="pillbtn press grow" style="color:#25b562" data-act="remind" data-arg="${p.id}">${ic("message-circle")} Recordar</button>` : ""}</div>` : ""}
        <div class="row" style="gap:10px">${small("Me debe", "owe", "var(--income)")}${small("Le debo", "debt", "var(--neg)")}${small("A medias", "split", "var(--accent)")}</div>
        <div><div class="ghead">Historial</div><div class="list">${moves.map((m) => debtRow(m, false)).join("") || `<div class="li plain sec" style="padding:14px 0">Sin movimientos</div>`}</div></div></div>`,
    };
  },
};

// ---------- Inversiones ----------
const Invest = {
  render() {
    const as = S.assets.filter((a) => !a.archived).sort((a, b) => Calc.assetValue(b) - Calc.assetValue(a));
    const value = Calc.investValue, cost = Calc.investCost, gain = value - cost, pct = cost > 0 ? (gain / cost) * 100 : 0;
    const today = as.reduce((s, a) => { const q = S.quotes?.[a.ySymbol]; return q && q.previousClose > 0 ? s + Calc.position(a).qty * (q.price - q.previousClose) : s; }, 0);
    const total = Math.max(value, 0.01);
    return {
      title: "Inversiones",
      body: `<div class="stack" style="gap:18px">
        <div class="card p20 appear"><div class="lbl">Cartera</div><div class="rnd" style="font-size:42px;font-weight:800">${amt(value)}</div>
          <div class="row" style="margin-top:6px"><div class="grow"><div class="cap" style="font-weight:400">Rentabilidad</div><b class="${gain >= 0 ? "inc" : "neg"}">${amt(gain, { signed: true })}</b> <b style="font-size:12px" class="${gain >= 0 ? "inc" : "neg"}">${Money.pct(pct)}</b></div><div style="text-align:right"><div class="cap" style="font-weight:400">Hoy</div><b class="${today >= 0 ? "inc" : "neg"}">${amt(today, { signed: true })}</b></div></div>
          <div class="sec" style="font-size:13px;margin-top:8px">Invertido: ${Money.eur(cost)}</div></div>
        ${as.length ? `<div class="card appear" style="animation-delay:.05s"><b style="display:block;margin-bottom:10px">Reparto</b><div style="display:flex;gap:3px;height:14px;border-radius:99px;overflow:hidden">${as.map((a) => `<i style="width:${(Calc.assetValue(a) / total) * 100}%;min-width:4px;background:${a.color};border-radius:4px"></i>`).join("")}</div>
          ${as.map((a) => `<div class="row" style="margin-top:10px"><i style="width:10px;height:10px;border-radius:50%;background:${a.color}"></i><span class="grow ell" style="font-size:15px">${esc(a.name)}</span><b class="num" style="font-size:15px">${Money.num((Calc.assetValue(a) / total) * 100)} %</b></div>`).join("")}</div>` : ""}
        ${as.map((a, i) => { const pos = Calc.position(a), v = Calc.assetValue(a), g = v - pos.cost, ch = Calc.dayChange(a); return `<button class="card p14 press appear row" style="width:100%;text-align:left;gap:14px;animation-delay:${0.08 + i * 0.04}s" data-act="openAsset" data-arg="${a.id}">
            <span style="width:48px;height:48px;border-radius:14px;display:grid;place-items:center;font-size:12px;font-weight:900;color:${a.color};background:${hex2rgba(a.color, 0.25)}">${esc(a.symbol.slice(0, 4))}</span>
            <span class="grow"><b class="ell" style="display:block">${esc(a.name)}</b><span class="sec num" style="font-size:12px">${Money.eur(Calc.price(a))} ${ch != null ? `<b class="${ch >= 0 ? "inc" : "neg"}">${Money.pct(ch)}</b>` : ""}</span></span>
            <span style="text-align:right"><b style="display:block">${amt(v)}</b><b style="font-size:12px" class="${g >= 0 ? "inc" : "neg"}">${amt(g, { signed: true })}</b></span></button>`; }).join("")}
        ${as.length ? "" : `<div class="empty">${ic("trending-up")}Sin inversiones</div>`}
      </div>`,
    };
  },
  asset(id) {
    const a = S.assets.find((x) => x.id === id);
    if (!a) return { title: "", body: `<div class="empty">Inversión eliminada</div>` };
    const pos = Calc.position(a), v = Calc.assetValue(a), ch = Calc.dayChange(a);
    const row = (k, val) => `<div class="row" style="min-height:34px"><span class="sec grow">${k}</span><b class="num">${val}</b></div>`;
    return {
      title: a.symbol, inline: true,
      body: `<div class="stack" style="gap:18px"><div><div class="lbl">Precio</div><div class="rnd num" style="font-size:40px;font-weight:800">${Money.eur(Calc.price(a))}</div>${ch != null ? `<b class="${ch >= 0 ? "inc" : "neg"}">${Money.pct(ch)} hoy</b>` : ""}</div>
        <div class="card">${row("Valor", Money.eur(v))}${row("Participaciones", Money.num(pos.qty))}${row("Precio medio", Money.eur(pos.qty > 0 ? pos.cost / pos.qty : 0))}${row("Invertido", Money.eur(pos.cost))}${row("Rentabilidad", `${Money.signed(v - pos.cost)} (${Money.pct(pos.cost > 0 ? (v / pos.cost - 1) * 100 : 0)})`)}${pos.realized ? row("Realizada", Money.signed(pos.realized)) : ""}${a.isin ? row("ISIN", esc(a.isin)) : ""}${row("Símbolo", esc(a.ySymbol))}</div>
        <div class="card"><b style="display:block;margin-bottom:6px">Operaciones</b>${[...a.ops].sort((x, y) => (x.date < y.date ? 1 : -1)).map((op) => `<div class="row" style="margin-top:10px"><span style="font-size:26px" class="${op.side === "sell" ? "neg" : "inc"}">${ic(op.side === "sell" ? "arrow-up-right" : "arrow-down-left")}</span><span class="grow"><b style="font-size:15px">${{ buy: "Compra", sell: "Venta", reward: "Recompensa" }[op.side]} · ${Money.num(op.qty)}</b><span class="sec" style="display:block;font-size:12px">${Day.header(op.date)} · ${Money.eur(op.price)}</span></span><b class="num" style="font-size:15px">${Money.eur(op.qty * op.price)}</b></div>`).join("")}</div></div>`,
    };
  },
};
