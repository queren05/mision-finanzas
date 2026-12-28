"use strict";
// ---------- utilidades ----------
const $ = (s, el = document) => el.querySelector(s);
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const ic = (n, cls = "") => `<svg class="i ${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICONOS[n] || ""}</svg>`;
const uuid = () => (crypto.randomUUID ? crypto.randomUUID() : "x".repeat(32).replace(/x/g, () => ((Math.random() * 16) | 0).toString(16))).toUpperCase();
const r2 = (v) => Math.round(v * 100) / 100;
const clone = (o) => JSON.parse(JSON.stringify(o));
/** fecha de Swift (segundos desde 2001) */
const swiftNow = () => Date.now() / 1000 - 978307200;

// ---------- fechas (texto yyyy-MM-dd, hora local) ----------
const pad = (n) => String(n).padStart(2, "0");
const Day = {
  str: (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`,
  date: (s) => { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d || 1); },
  get today() { return Day.str(new Date()); },
  time: (d = new Date()) => `${pad(d.getHours())}:${pad(d.getMinutes())}`,
  add: (s, days) => { const d = Day.date(s); d.setDate(d.getDate() + days); return Day.str(d); },
  addMonths: (s, n) => {
    const d = Day.date(s), day = d.getDate();
    const t = new Date(d.getFullYear(), d.getMonth() + n, 1);
    const last = new Date(t.getFullYear(), t.getMonth() + 1, 0).getDate();
    t.setDate(Math.min(day, last));
    return Day.str(t);
  },
  daysIn: (s) => { const d = Day.date(s); return new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate(); },
  diff: (a, b) => Math.round((Day.date(b) - Day.date(a)) / 86400000),
  monthStart: (s) => s.slice(0, 7) + "-01",
  monthKey: (s) => s.slice(0, 7),
  MESES: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"],
  CORTOS: ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic"],
  header(s) {
    if (s === Day.today) return "Hoy";
    if (s === Day.add(Day.today, -1)) return "Ayer";
    const [y, m, d] = s.split("-").map(Number);
    return `${d} de ${Day.MESES[m - 1]}` + (y !== new Date().getFullYear() ? ` de ${y}` : "");
  },
  short: (s) => { const [, m, d] = s.split("-").map(Number); return `${d} ${Day.CORTOS[m - 1]}`; },
  month: (s) => { const m = Day.MESES[Number(s.slice(5, 7)) - 1]; return m[0].toUpperCase() + m.slice(1); },
  monthYear: (s) => `${Day.month(s)} ${s.slice(0, 4)}`,
};

// ---------- importes ----------
const fmt2 = new Intl.NumberFormat("es-ES", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const fmtE = new Intl.NumberFormat("es-ES", { style: "currency", currency: "EUR", minimumFractionDigits: 2, maximumFractionDigits: 2 });
const fmtE0 = new Intl.NumberFormat("es-ES", { style: "currency", currency: "EUR", maximumFractionDigits: 0 });
const Money = {
  eur: (v) => (S.settings?.hideCents ? fmtE0 : fmtE).format(Object.is(v, -0) ? 0 : v),
  signed: (v) => (v > 0 ? "+" : "") + Money.eur(v),
  num: (v) => fmt2.format(v),
  pct: (v) => (v >= 0 ? "+" : "") + fmt2.format(v) + " %",
  parse: (s) => { const t = String(s).replace(/[€\s]/g, "").replace(/\./g, "").replace(",", "."); const v = parseFloat(t); return isFinite(v) ? v : null; },
};
/** importe que se oculta con el ojo */
const amt = (v, { signed = false, cls = "" } = {}) => `<span class="num ${cls}">${UI.hide ? "•••• €" : signed ? Money.signed(v) : Money.eur(v)}</span>`;

// ---------- estado ----------
let S = null; // los datos (mismo JSON que la app del iPhone)
const UI = { hide: false };

const Calc = {
  accounts: () => S.accounts.filter((a) => !a.archived).sort((a, b) => a.order - b.order),
  account: (id) => S.accounts.find((a) => a.id === id),
  category: (id) => S.categories.find((c) => c.id === id),
  categories: (kind) => S.categories.filter((c) => c.kind === kind && !c.hidden),
  effect(t, acc) {
    switch (t.type) {
      case "expense": return t.accountId === acc ? -t.amount : 0;
      case "income": case "adjust": return t.accountId === acc ? t.amount : 0;
      case "transfer": return (t.accountId === acc ? -t.amount : 0) + (t.toAccountId === acc ? t.amount : 0);
    }
    return 0;
  },
  balance(a, upTo) {
    let b = a.initial || 0;
    for (const t of S.txs) if ((t.accountId === a.id || t.toAccountId === a.id) && !(upTo && t.date > upTo)) b += Calc.effect(t, a.id);
    for (const as of S.assets) for (const op of as.ops || []) {
      if (op.cashAccountId !== a.id || (upTo && op.date > upTo)) continue;
      if (op.side === "buy") b -= op.qty * op.price + (op.fee || 0);
      else if (op.side === "sell") b += op.qty * op.price - (op.fee || 0);
    }
    return b;
  },
  value: (a) => Calc.balance(a) + S.assets.filter((x) => x.accountId === a.id && !x.archived).reduce((s, x) => s + Calc.assetValue(x), 0),
  get netWorth() { return Calc.accounts().filter((a) => a.includeInTotal).reduce((s, a) => s + Calc.value(a), 0); },
  get cashTotal() { return Calc.accounts().filter((a) => a.includeInTotal).reduce((s, a) => s + Calc.balance(a), 0); },
  netWorthSeries(days = 30) {
    const inv = Calc.investValue, accs = Calc.accounts().filter((a) => a.includeInTotal), out = [];
    for (let k = days; k >= 0; k--) {
      const d = Day.add(Day.today, -k);
      out.push({ d, v: accs.reduce((s, a) => s + Calc.balance(a, d), 0) + inv });
    }
    return out;
  },
  price: (a) => S.quotes?.[a.ySymbol]?.price ?? a.manualPrice ?? 0,
  dayChange(a) { const q = S.quotes?.[a.ySymbol]; return q && q.previousClose > 0 ? (q.price / q.previousClose - 1) * 100 : null; },
  position(a) {
    let qty = 0, cost = 0, realized = 0;
    for (const op of [...(a.ops || [])].sort((x, y) => (x.date < y.date ? -1 : 1))) {
      if (op.side === "buy") { qty += op.qty; cost += op.qty * op.price + (op.fee || 0); }
      else if (op.side === "reward") qty += op.qty;
      else { const avg = qty > 0 ? cost / qty : 0, q = Math.min(op.qty, qty); realized += q * (op.price - avg) - (op.fee || 0); cost -= q * avg; qty -= q; }
    }
    return { qty, cost, realized };
  },
  assetValue: (a) => Calc.position(a).qty * Calc.price(a),
  get investValue() { return S.assets.filter((a) => !a.archived).reduce((s, a) => s + Calc.assetValue(a), 0); },
  get investCost() { return S.assets.filter((a) => !a.archived).reduce((s, a) => s + Calc.position(a).cost, 0); },
  periodStart(d) {
    const ms = Math.max(1, Math.min(28, S.settings.monthStart || 1));
    let base = Day.monthStart(d);
    if (Number(d.slice(8, 10)) < ms) base = Day.addMonths(base, -1);
    return base.slice(0, 8) + pad(ms);
  },
  periodRange: (start) => [start, Day.add(Day.addMonths(start, 1), -1)],
  txsIn: ([a, b]) => S.txs.filter((t) => t.date >= a && t.date <= b),
  spent: (r) => Calc.txsIn(r).filter((t) => t.type === "expense" && !t.excluded).reduce((s, t) => s + t.amount, 0),
  earned: (r) => Calc.txsIn(r).filter((t) => t.type === "income" && !t.excluded).reduce((s, t) => s + t.amount, 0),
  byCategory(r, kind = "expense") {
    const m = {};
    for (const t of Calc.txsIn(r)) if (t.type === kind && !t.excluded) m[t.categoryId || ""] = (m[t.categoryId || ""] || 0) + t.amount;
    return Object.entries(m).map(([k, v]) => ({ cat: Calc.category(k) || { id: "none", name: "Sin categoría", icon: "❔", color: "#a9b3c2" }, total: v }))
      .sort((a, b) => (a.total !== b.total ? b.total - a.total : a.cat.id < b.cat.id ? -1 : 1));
  },
  nextDate(r, d) {
    if (r.freq === "weekly") return Day.add(d, 7);
    if (r.freq === "yearly") return Day.addMonths(d, 12);
    const n = Day.addMonths(Day.monthStart(d), 1);
    return n.slice(0, 8) + pad(Math.min(r.day, Day.daysIn(n)));
  },
  upcoming(days = 14) {
    const end = Day.add(Day.today, days), out = [];
    for (const r of S.recurring) {
      if (!r.active) continue;
      let d = r.next, n = 0;
      while (d <= end && n < 10) { out.push({ r, date: d }); d = Calc.nextDate(r, d); n++; }
    }
    return out.sort((a, b) => (a.date < b.date ? -1 : 1));
  },
  // ---------- plan de ahorro (lo mismo que Plan.swift) ----------
  monday: (d) => Day.add(d, -((Day.date(d).getDay() + 6) % 7)),
  planStep(d) { const s = [...S.plan.steps].sort((a, b) => (a.from < b.from ? -1 : 1)); return s.filter((x) => x.from <= d).pop() || s[0] || { weekly: 0, monthly: 0 }; },
  week(d, today = Day.today) {
    const p = S.plan;
    if (!p || !p.on) return null;
    const start = Calc.monday(d), end = Day.add(start, 6);
    if (end < p.start) return null;
    const from = start > p.start ? start : p.start, m = {};
    for (const t of S.txs) {
      if (t.date < from || t.date > end || t.accountId !== p.spendId || t.excluded || t.recurringId) continue;
      if (t.type === "expense") m[t.date] = (m[t.date] || 0) + t.amount;
      else if (t.type === "income" && ["i_bizum", "i_pareja", "i_reemb"].includes(t.categoryId)) m[t.date] = (m[t.date] || 0) - t.amount;
    }
    const days = [0, 1, 2, 3, 4, 5, 6].map((k) => ({ date: Day.add(start, k), amount: m[Day.add(start, k)] || 0 }));
    const lim = today < end ? today : end, ref = from > lim ? from : lim;
    const budget = Calc.planStep(from).weekly, spent = days.reduce((s, x) => s + x.amount, 0), left = budget - spent, daysLeft = Day.diff(ref, end) + 1;
    return { start, end, budget, spent, left, days, daysLeft, perDay: left > 0 ? left / daysLeft : 0 };
  },
  saving(today = Day.today) {
    const p = S.plan;
    if (!p || !p.on) return null;
    const since = S.txs.filter((t) => t.type === "income" && t.accountId === p.saveId && t.categoryId === "i_nomina" && t.date <= today && t.date >= Day.add(p.start, -3)).map((t) => t.date).sort().pop();
    if (!since) return null;
    const kept = S.txs.filter((t) => t.date >= since && t.date <= today).reduce((s, t) => s + Calc.effect(t, p.saveId), 0);
    const target = Calc.planStep(Day.add(since, 4)).monthly;
    return { since, target, kept, toMove: Math.max(0, kept - target), short: Math.max(0, target - kept) };
  },
  allowance(today = Day.today) {
    if (S.plan && today >= S.plan.start) { const w = Calc.week(today, today); if (w) return { left: w.left, perDay: w.perDay, daysLeft: w.daysLeft, base: w.budget }; }
    const r = Calc.periodRange(Calc.periodStart(today));
    const budgeted = S.categories.filter((c) => c.kind === "expense" && c.budget > 0);
    const budget = budgeted.reduce((s, c) => s + c.budget, 0), ids = new Set(budgeted.map((c) => c.id));
    const counts = (id) => budget <= 0 || ids.has(id || "");
    const spent = Calc.txsIn(r).filter((t) => t.type === "expense" && !t.excluded && counts(t.categoryId)).reduce((s, t) => s + t.amount, 0);
    const toEnd = Day.diff(today, r[1]);
    const up = Calc.upcoming(toEnd).filter((u) => u.date <= r[1] && u.r.type === "expense" && counts(u.r.categoryId)).reduce((s, u) => s + u.r.amount, 0);
    const base = budget > 0 ? budget : Calc.earned(r), left = base - spent - up, days = Math.max(1, toEnd + 1);
    return { left, perDay: left > 0 ? left / days : 0, daysLeft: days, base };
  },
  get mood() { const a = Calc.allowance(); return a.base <= 0 ? "sleepy" : a.left < 0 ? "sad" : a.left / a.base > 0.5 ? "love" : "happy"; },
  knownTitles() {
    const seen = new Set(), out = [];
    for (const t of [...S.txs].sort((a, b) => (sortKey(a) > sortKey(b) ? -1 : 1))) if (t.title && !seen.has(t.title)) { seen.add(t.title); out.push(t.title); }
    return out;
  },
  guessCategory(text, kind) {
    const fold = (s) => s.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    const t = fold(text);
    if (t.length < 3) return null;
    for (const c of Calc.categories(kind)) for (const k of (c.keywords || "").split(",")) { const kw = fold(k.trim()); if (kw.length >= 2 && t.includes(kw)) return c; }
    return null;
  },
  // cuentas claras
  person: (id) => S.people.find((p) => p.id === id),
  debtBalance: (pid) => r2(S.debts.filter((d) => d.personId === pid).reduce((s, d) => s + d.amount, 0)),
  get owedToMe() { return S.people.map((p) => Calc.debtBalance(p.id)).filter((v) => v > 0).reduce((s, v) => s + v, 0); },
  get iOwe() { return -S.people.map((p) => Calc.debtBalance(p.id)).filter((v) => v < 0).reduce((s, v) => s + v, 0); },
  lastDebt: (pid) => S.debts.filter((d) => d.personId === pid).sort((a, b) => (a.date !== b.date ? (a.date < b.date ? 1 : -1) : b.created - a.created))[0],
  peopleSorted() {
    return [...S.people].sort((x, y) => {
      const a = Math.abs(Calc.debtBalance(x.id)), b = Math.abs(Calc.debtBalance(y.id));
      if ((a > 0) !== (b > 0)) return a > 0 ? -1 : 1;
      if (a !== b) return b - a;
      return x.name.localeCompare(y.name, "es");
    });
  },
};
const sortKey = (t) => t.date + " " + t.time;

// ---------- horas trabajadas ----------
const Hours = {
  hm: (m) => `${pad(Math.floor(m / 60) % 24)}:${pad(m % 60)}`,
  dec: (m) => Money.num(m / 60).replace(",00", ""),
  calc(s, c) {
    const a = s.start; let b = s.end; if (b <= a) b += 1440;
    let night = 0;
    for (let k = -1; k <= 1; k++) {
      const ns = c.nightStart + 1440 * k, ne = c.nightEnd > c.nightStart ? c.nightEnd + 1440 * k : c.nightEnd + 1440 * (k + 1);
      night += Math.max(0, Math.min(b, ne) - Math.max(a, ns));
    }
    let normal = b - a - night, br = Math.max(0, s.breakMin || 0);
    const fn = Math.min(br, normal); normal -= fn; br -= fn; night = Math.max(0, night - br);
    const gross = (normal / 60) * (s.normalRate ?? c.normalRate) + (night / 60) * (s.nightRate ?? c.nightRate);
    return { normalMin: normal, nightMin: night, gross: r2(gross) };
  },
  net: (g, c) => r2(g * (1 - (c.ssPct + c.irpfPct) / 100)),
};
const REF = { nightStart: 1320, nightEnd: 360, normalRate: 13.59, nightRate: 16.07, ssPct: 6.5, irpfPct: 2 };
const Work = {
  company: (id) => S.companies.find((c) => c.id === id),
  shifts: (month) => S.shifts.filter((s) => s.date.slice(0, 7) === month).sort((a, b) => (a.date !== b.date ? (a.date < b.date ? 1 : -1) : b.start - a.start)),
  summary(list) {
    const w = { normalMin: 0, nightMin: 0, gross: 0, net: 0, paidNet: 0, pendingNet: 0, days: new Set(list.map((s) => s.date)).size };
    for (const s of list) {
      const c = Work.company(s.companyId); if (!c) continue;
      const r = Hours.calc(s, c), n = Hours.net(r.gross, c);
      w.normalMin += r.normalMin; w.nightMin += r.nightMin; w.gross += r.gross; w.net += n;
      if (s.status === "pagado") w.paidNet += n; else w.pendingNet += n;
    }
    return w;
  },
  schedule(j, day) {
    if (day < j.start) return null;
    const wd = ((Day.date(day).getDay() + 6) % 7) + 1;
    return (j.schedules || []).filter((s) => s.from <= day && (!s.to || day <= s.to) && s.weekdays.includes(wd)).sort((a, b) => (a.from < b.from ? 1 : -1))[0] || null;
  },
  grossMonth: (j) => (j.grossYear ? r2(j.grossYear / (j.pays || 12)) : null),
  jobTx: (month) => S.job && S.txs.find((t) => t.recurringId === S.job.recurringId && t.type === "income" && t.date.slice(0, 7) === month),
  jobMonth(month) {
    const j = S.job; if (!j) return null;
    const first = month + "-01", n = Day.daysIn(first), last = month + "-" + pad(n);
    if (j.start > last) return null;
    const span = (a, b) => (a > b ? 0 : Day.diff(a, b) + 1);
    const from = j.start > first ? j.start : first;
    const m = { monthDays: n, days: span(from, last < Day.today ? last : Day.today), normalMin: 0, nightMin: 0, workedDays: 0 };
    const due = span(from, last);
    m.dayNet = r2(j.net / n); m.net = r2((j.net * m.days) / n); m.fullNet = r2((j.net * due) / n);
    const g = Work.grossMonth(j);
    if (g) { m.dayGross = r2(g / n); m.gross = r2((g * m.days) / n); m.fullGross = r2((g * due) / n); }
    const tx = Work.jobTx(month);
    m.paid = tx ? tx.amount : (j.paidMonths || []).includes(month) ? m.fullNet : null;
    let d = from;
    for (let i = 0; i < m.days; i++) {
      const sc = Work.schedule(j, d);
      if (sc) { const r = Hours.calc({ start: sc.start, end: sc.end, breakMin: sc.breakMin }, REF); m.normalMin += r.normalMin; m.nightMin += r.nightMin; m.workedDays++; }
      d = Day.add(d, 1);
    }
    return m;
  },
  monthSummary(month) {
    const w = Work.summary(Work.shifts(month)), m = Work.jobMonth(month);
    if (!m) return w;
    w.normalMin += m.normalMin; w.nightMin += m.nightMin; w.days += m.workedDays;
    if (m.paid != null) { w.net += m.paid; w.paidNet += m.paid; if (m.fullGross) w.gross += m.fullGross; }
    else { w.net += m.net; w.pendingNet += m.net; if (m.gross) w.gross += m.gross; }
    return w;
  },
};

// ---------- tiempo real con el servidor ----------
const Sync = {
  rev: 0,
  edits: 0,
  sentEdits: 0,
  pushing: false,
  timer: null,
  ok: true,
  async load() {
    const r = await fetch("../estado", { cache: "no-store" });
    if (r.status !== 200) throw new Error("sin datos");
    const j = await r.json();
    Sync.rev = j.rev; S = j.state;
  },
  /** algo ha cambiado aquí: sale enseguida */
  changed() {
    Sync.edits++;
    clearTimeout(Sync.timer);
    Sync.timer = setTimeout(Sync.push, 400);
  },
  async push() {
    if (Sync.pushing) { clearTimeout(Sync.timer); Sync.timer = setTimeout(Sync.push, 300); return; }
    Sync.pushing = true;
    const start = Sync.edits;
    try {
      const r = await fetch("../estado", { method: "PUT", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ base: Sync.rev, state: S }) });
      if (r.status !== 200) throw new Error("servidor " + r.status);
      const j = await r.json();
      Sync.status(true);
      if (Sync.edits !== start) { Sync.pushing = false; Sync.timer = setTimeout(Sync.push, 300); return; }
      Sync.sentEdits = start;
      Sync.apply(j);
    } catch (e) {
      Sync.status(false);
      clearTimeout(Sync.timer);
      Sync.timer = setTimeout(Sync.push, 4000);
    }
    Sync.pushing = false;
  },
  apply(j) {
    const changed = JSON.stringify(j.state) !== JSON.stringify(S);
    Sync.rev = j.rev;
    if (changed) { S = j.state; App.refresh(true); }
  },
  async pull() {
    if (Sync.edits !== Sync.sentEdits) return Sync.push();
    try {
      const r = await fetch("../estado?desde=" + Sync.rev, { cache: "no-store" });
      Sync.status(r.status === 200 || r.status === 204);
      if (r.status !== 200 || Sync.edits !== Sync.sentEdits) return;
      Sync.apply(await r.json());
    } catch { Sync.status(false); }
  },
  listen() {
    const es = new EventSource("../eventos");
    es.onmessage = (e) => { const n = Number(e.data); Sync.status(true); if (n !== Sync.rev) Sync.pull(); };
    es.onerror = () => Sync.status(false);
    document.addEventListener("visibilitychange", () => { if (!document.hidden) Sync.pull(); });
  },
  status(ok) {
    const el = $("#estado");
    if (!el) return;
    el.className = ok ? "vivo" : "mal";
    if (ok) setTimeout(() => el.classList.remove("vivo"), 1300);
  },
};

/** cambia los datos y lo manda al servidor */
function commit(fn, { render = true } = {}) {
  fn(S);
  Sync.changed();
  if (render) App.refresh();
}
