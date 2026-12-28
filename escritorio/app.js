"use strict";
// ---------- pantallas y navegación ----------
const SCREENS = {
  inicio: () => Home.render(),
  movimientos: () => Txs.render(),
  analisis: () => Stats.render(),
  cuentas: () => Debts.render(),
  inversiones: () => Invest.render(),
  horas: () => WorkV.render(),
  objetivos: () => More.goals(),
  impresiones: () => ({ ...Print3D.render(), wide: true }),
  mas: () => More.render(),
  persona: (id) => Debts.person(id),
  cuenta: (id) => More.account(id),
  activo: (id) => Invest.asset(id),
  nomina: (id) => WorkV.payslip(id),
  cuentasBanco: () => More.accounts(),
  categorias: () => More.categories(),
  recurrentes: () => More.recurring(),
  personalizar: () => More.personalize(),
};
const TAB_INFO = { inicio: ["Inicio", "house"], movimientos: ["Movimientos", "scroll-text"], cuentas: ["Cuentas", "users"], inversiones: ["Inversiones", "chart-line"], analisis: ["Análisis", "chart-pie"], horas: ["Horas", "briefcase"], objetivos: ["Objetivos", "target"], impresiones: ["3D", "printer"], mas: ["Más", "circle-ellipsis"] };

const App = {
  tab: "inicio",
  stacks: {},
  charts: {},
  limit: 80,
  rendered: null,
  tabs: () => ["inicio", ...App.mine().filter((t) => TAB_INFO[t]), "mas"],
  /** en el ordenador hay sitio para más pestañas: se eligen aparte (solo en este navegador) */
  pc: () => matchMedia("(min-width: 900px)").matches,
  pcTabs() {
    try { const v = JSON.parse(localStorage.getItem("caudal-pestanas-pc")); if (Array.isArray(v)) return v; } catch {}
    return ["movimientos", "cuentas", "inversiones", "analisis", "horas", "objetivos", "impresiones"];
  },
  setPcTabs(v) { try { localStorage.setItem("caudal-pestanas-pc", JSON.stringify(v)); } catch {} App.refresh(); },
  mine: () => (App.pc() ? App.pcTabs() : S.settings.tabs),
  stack() { return (App.stacks[App.tab] ||= [{ s: App.tab }]); },
  go(name) {
    if (App.tabs().includes(name)) return App.setTab(name);
    App.push(name);
  },
  setTab(t) {
    if (App.tab === t) { App.stacks[t] = [{ s: t }]; } else App.tab = t;
    App.limit = 80;
    App.render(); scrollTo({ top: 0 });
  },
  push(s, arg) { App.stack().push({ s, arg }); App.limit = 80; App.render(); scrollTo({ top: 0 }); },
  back() { if (App.stack().length > 1) { App.stack().pop(); App.render(); scrollTo({ top: 0 }); } },
  theme() {
    const s = S.settings, r = document.documentElement;
    const light = s.theme === "light" || (s.theme === "system" && matchMedia("(prefers-color-scheme: light)").matches);
    r.className = [light ? "claro" : "", s.amoled && !light ? "amoled" : "", "f-" + s.font, s.density === "compacta" ? "compacta" : "", "c-" + s.corners, s.cardStyle, s.reducedMotion ? "quieto" : ""].filter(Boolean).join(" ");
    r.style.setProperty("--accent", s.accent);
    if (s.amoled && !light) r.style.setProperty("--bg", "#000"); else r.style.removeProperty("--bg");
    const f = $("#fondo");
    f.className = s.background === "brillo" ? "fondo-brillo" : s.background === "puntos" ? "fondo-puntos" : "";
    f.innerHTML = s.background === "agua" ? `<svg viewBox="0 0 1200 800" preserveAspectRatio="none" style="width:100%;height:100%"><defs><linearGradient id="fa" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${s.accent}" stop-opacity=".1"/><stop offset=".5" stop-color="${s.accent}" stop-opacity="0"/></linearGradient></defs><rect width="1200" height="400" fill="url(#fa)"/>${[[0.8, 0.1], [0.86, 0.14], [0.92, 0.2]].map(([b, o], i) => `<path class="ola${i ? 2 : ""}" d="M0 ${800 * b} ${Array.from({ length: 13 }, (_, k) => `Q${k * 200 + 50} ${800 * b + (k % 2 ? 14 : -14)} ${k * 200 + 100} ${800 * b}`).join(" ")} V800 H0Z" fill="${s.accent}" fill-opacity="${o}"/>`).join("")}</svg>` : "";
    document.querySelector('meta[name="theme-color"]').content = light ? "#f2f2f7" : "#000";
  },
  render() {
    App.theme();
    const top = App.stack()[App.stack().length - 1];
    const v = SCREENS[top.s](top.arg);
    const key = top.s + ":" + (top.arg || "");
    // la web de 3D no se recarga con cada cambio de datos
    if (v.keep && App.rendered === key && $("#screen iframe")) { App.renderTabs(); return; }
    App.rendered = key;
    const back = App.stack().length > 1;
    const focus = document.activeElement?.id, sel = focus && document.activeElement.selectionStart;
    $("#app").innerHTML = `<div class="top ${v.inline ? "inline" : ""}" id="top"><div class="l">${back ? `<button class="circ" data-act="back">${ic("chevron-left")}</button>` : v.left || ""}</div><div class="mid">${esc(v.title)}</div><div class="r">${v.right || ""}</div></div>
      ${v.inline ? "" : `<h1 class="big ${v.wide ? "wide" : "narrow"}">${esc(v.title)}</h1>`}<div id="screen" class="${v.wide ? "wide" : "narrow"}">${v.body}</div>`;
    if (focus) { const el = document.getElementById(focus); if (el) { el.focus(); try { el.setSelectionRange(sel, sel); } catch {} } }
    v.after?.();
    App.renderTabs();
    App.onScroll();
  },
  renderTabs() {
    const tabs = App.tabs();
    if (!tabs.includes(App.tab)) App.tab = "inicio";
    $("#tabs").innerHTML = `<div class="marca">${gotita(Calc.mood, 34)}Caudal</div>` + tabs.map((t) => `<button class="${t === App.tab ? "on" : ""}" data-act="tab" data-arg="${t}">${ic(TAB_INFO[t][1])}<span>${t === "cuentas" && App.pc() ? "Cuentas claras" : TAB_INFO[t][0]}</span></button>`).join("");
    const top = App.stack()[App.stack().length - 1].s;
    $("#fab").classList.toggle("hide", !(top === "inicio" || top === "movimientos"));
  },
  /** vuelve a pintar (por un cambio aquí o del servidor) sin perder el sitio */
  refresh(remote = false) {
    if (!S) return;
    const y = scrollY;
    App.render();
    scrollTo({ top: y });
    if (remote && Sheet.cur?.remoteRefresh) Sheet.refresh();
  },
  onScroll() { $("#top")?.classList.toggle("scrolled", scrollY > 40); },
};

// ---------- acciones ----------
const findTx = (id) => S.txs.find((t) => t.id === id);
const ACT = {
  tab: (t) => App.setTab(t),
  back: () => App.back(),
  go: (s) => App.go(s),
  push: (s) => App.push(s),
  more: () => { App.limit += 200; App.refresh(); },
  toggleHide: () => { UI.hide = !UI.hide; App.refresh(); },
  wink: (a, el) => { el.innerHTML = gotita("wink", 38); setTimeout(() => (el.innerHTML = gotita(Calc.mood, 38)), 1200); },
  customize: () => Sheet.open(homeCustomizer()),
  newTx: () => Sheet.open(txEditor()),
  editTx: (id) => { const t = findTx(id); if (t) Sheet.open(txEditor(t)); },
  dupTx: (id) => { const t = findTx(id); if (!t) return; commit((s) => s.txs.push({ ...clone(t), id: uuid(), date: Day.today, time: Day.time() })); Toast.show("Duplicado"); },
  askDelTx: (id) => {
    const t = findTx(id); if (!t) return;
    const what = { income: "este ingreso", transfer: "esta transferencia", adjust: "este ajuste" }[t.type] || "este gasto";
    Dialog.confirm(`¿Seguro que quieres eliminar ${what}?`, `${t.title || TYPE_LABEL[t.type]} · ${Money.eur(Math.abs(t.amount))} · ${Day.header(t.date)}. Podrás deshacerlo justo después.`, "Eliminar", () => delTx(t));
  },
  undo: () => { Toast.undo?.(); $("#toast").className = ""; },
  txMonth: (m) => { Txs.month = m; App.refresh(); },
  txFilter: (a, el) => Menu.open(el, [
    { header: "Tipo" },
    { label: "Todo", on: !Txs.type, fn: () => { Txs.type = null; App.refresh(); } },
    ...Object.entries(TYPE_LABEL).map(([k, l]) => ({ label: l, on: Txs.type === k, fn: () => { Txs.type = k; App.refresh(); } })),
    "hr", { header: "Cuenta" },
    { label: "Todas las cuentas", on: !Txs.account, fn: () => { Txs.account = null; App.refresh(); } },
    ...Calc.accounts().map((a) => ({ label: a.icon + " " + a.name, on: Txs.account === a.id, fn: () => { Txs.account = a.id; App.refresh(); } })),
  ]),
  accStyleMenu: (a, el) => Menu.open(el, [...Home.STYLES.map(([v, l, i]) => ({ label: l, icon: i, on: S.accountsStyle === v, fn: () => commit((s) => { s.accountsStyle = v; }) })), "hr", { label: "Ordenar cuentas", icon: "arrow-up-down", fn: () => Sheet.open(homeCustomizer()) }]),
  openAccount: (id) => App.push("cuenta", id),
  openWork: () => App.go("horas"),
  openPerson: (id) => App.push("persona", id),
  openAsset: (id) => App.push("activo", id),
  openPayslip: (id) => App.push("nomina", id),
  zoom: (src) => { $("#zoom").innerHTML = `<img src="${src}">`; $("#zoom").className = "open"; },
  statsMove: (k) => { Stats.start = Day.addMonths(Stats.start, Number(k)); Stats.sel = Stats.open = null; App.refresh(); },
  statsKind: (k) => { Stats.income = k === "1"; Stats.sel = Stats.open = null; App.refresh(); },
  statsCat: (id) => { const closing = Stats.open === id; Stats.open = Stats.sel = closing ? null : id; Stats.showAll = false; App.refresh(); },
  statsAll: () => { Stats.showAll = !Stats.showAll; App.refresh(); },
  workMove: (k) => { WorkV.month = Day.addMonths(WorkV.month + "-01", Number(k)).slice(0, 7); App.refresh(); },
  // cuentas claras
  newDebt: (arg) => { const [k, pid] = arg.split("|"); Sheet.open(debtEditor(k, pid || null)); },
  newPerson: () => {
    const prev = Sheet.cur;
    Sheet.open(personEditor(null, (p) => { if (prev?.e?.selected) { prev.e.selected = prev.e.kind === "split" ? [...prev.e.selected, p.id] : [p.id]; Sheet.open(prev); } }));
  },
  editPerson: (id) => Sheet.open(personEditor(Calc.person(id))),
  peColor: (c) => { Sheet.cur.p.color = c; Sheet.refresh(); },
  peEmoji: (x) => { Sheet.cur.p.emoji = x; delete Sheet.cur.p.photo; Sheet.refresh(); },
  peDelete: () => { const p = Sheet.cur.p; Dialog.confirm(`¿Seguro que quieres borrar a ${p.name}?`, "Se borrarán también todas sus cuentas.", "Borrar persona y sus movimientos", () => { commit((s) => { s.debts = s.debts.filter((d) => d.personId !== p.id); s.people = s.people.filter((x) => x.id !== p.id); }); Sheet.close(); if (App.stack().length > 1) App.back(); }); },
  deKind: (k) => { const e = Sheet.cur.e; e.kind = k; if (k !== "split" && e.selected.length > 1) e.selected = [e.selected[0]]; Sheet.refresh(); },
  dePick: (id) => { const e = Sheet.cur.e; if (e.kind === "split") e.selected = e.selected.includes(id) ? e.selected.filter((x) => x !== id) : [...e.selected, id]; else e.selected = [id]; Sheet.refresh(); },
  deBetween: (k) => { const e = Sheet.cur.e; e.between = Math.max(2, Math.min(20, e.between + Number(k))); Sheet.refresh(); },
  askDelDebt: (id) => { const m = S.debts.find((d) => d.id === id); if (!m) return; Dialog.confirm("¿Seguro que quieres borrar este movimiento?", `${m.concept || DEBT_KINDS[m.kind]} · ${Money.eur(Math.abs(m.amount))} · ${Calc.person(m.personId)?.name ?? ""}`, "Borrar", () => commit((s) => { s.debts = s.debts.filter((d) => d.id !== id); })); },
  settle: (pid) => {
    const p = Calc.person(pid), b = Calc.debtBalance(pid);
    Dialog.confirm(b > 0 ? `¿${p.name} te lo ha pagado todo?` : `¿Ya le has pagado todo a ${p.name}?`, `Se apuntará un pago de ${Money.eur(Math.abs(b))}.`, "Sí, dejar la cuenta a cero", () => { settle(pid); Toast.show(`¡Cuentas saldadas con ${p.name}! 🎉`); }, "main");
  },
  partial: (pid) => {
    const p = Calc.person(pid), b = Calc.debtBalance(pid);
    Dialog.open({ title: "Pago parcial", message: b > 0 ? `¿Cuánto te ha pagado ${p.name}?` : `¿Cuánto le has pagado a ${p.name}?`, input: { placeholder: "Importe", mode: "decimal" }, buttons: [{ label: "Apuntar", cls: "main", fn: (v) => { const x = Money.parse(v || ""); if (x > 0) settle(pid, x); } }, { label: "Cancelar" }] });
  },
  remind: (pid) => {
    const p = Calc.person(pid), b = Calc.debtBalance(pid);
    const items = S.debts.filter((d) => d.personId === pid && d.amount > 0 && d.kind !== "ipay").sort((a, c) => (a.date < c.date ? -1 : 1)).slice(-8).map((d) => `• ${d.concept || DEBT_KINDS[d.kind]} (${Day.short(d.date)}): ${Money.eur(d.amount)}`).join("\n");
    const text = `¡Hola ${p.name}! 👋 Te paso las cuentas: me debes ${Money.eur(b)}.\n${items}\n¿Me lo pasas por Bizum cuando puedas? 🙏`;
    const digits = p.phone.replace(/\D/g, "");
    if (digits) open(`https://wa.me/${p.phone.startsWith("+") ? digits : digits.length === 9 ? "34" + digits : digits}?text=${encodeURIComponent(text)}`, "_blank");
    else navigator.clipboard.writeText(text).then(() => Toast.show("Mensaje copiado: pégalo donde quieras"));
  },
  // editor de movimientos
  edType: (t) => { const e = Sheet.cur.e; e.type = t; if (!e.userPicked) { e.categoryId = null; const c = Calc.guessCategory(e.title, t === "income" ? "income" : "expense"); if (c) e.categoryId = c.id; } Sheet.refresh(); },
  edCat: (id) => { const e = Sheet.cur.e; e.categoryId = id; e.userPicked = true; Sheet.part("ed-cats"); },
  edSug: (s) => { const e = Sheet.cur.e; e.title = s; e.titleFocus = false; const c = Calc.guessCategory(s, e.type === "income" ? "income" : "expense"); if (c && !e.userPicked) e.categoryId = c.id; Sheet.refresh(); },
  edSwap: () => { const e = Sheet.cur.e; [e.accountId, e.toAccountId] = [e.toAccountId, e.accountId]; Sheet.refresh(); },
  edFocusAmount: () => { const e = Sheet.cur.e; document.activeElement?.blur(); if (!e.focus) { e.focus = true; Sheet.refresh(); } },
  edDelete: () => {
    const o = Sheet.cur.original;
    Dialog.confirm(`¿Seguro que quieres eliminar este ${o.type === "income" ? "ingreso" : o.type === "transfer" ? "movimiento" : "gasto"}?`, "Podrás deshacerlo justo después.", "Eliminar", () => { Sheet.close(); delTx(o); });
  },
  sheetClose: () => Sheet.close(),
  sheetSave: () => Sheet.cur?.save?.(),
  dlg: (i) => Dialog.run(Number(i)),
  menu: (i) => { const f = Menu.fns[Number(i)]; Menu.close(); f?.(); },
  // personalizar inicio
  hcToggle: (id) => commit((s) => { const i = s.home.findIndex((x) => x.id === id), it = s.home.splice(i, 1)[0]; it.on = !it.on; if (it.on) { let last = -1; s.home.forEach((x, k) => { if (x.on) last = k; }); s.home.splice(last + 1, 0, it); } else s.home.push(it); }) || Sheet.refresh(),
  hcMove: (arg) => { const [id, d] = arg.split("|"); commit((s) => { const on = s.home.filter((x) => x.on), i = on.findIndex((x) => x.id === id), j = i + Number(d); if (j < 0 || j >= on.length) return; [on[i], on[j]] = [on[j], on[i]]; s.home = [...on, ...s.home.filter((x) => !x.on)]; }); Sheet.refresh(); },
  hcAcc: (arg) => { const [id, d] = arg.split("|"); commit((s) => { const list = Calc.accounts(), i = list.findIndex((a) => a.id === id), j = i + Number(d); if (j < 0 || j >= list.length) return; [list[i], list[j]] = [list[j], list[i]]; list.forEach((a, k) => { s.accounts.find((x) => x.id === a.id).order = k; }); }); Sheet.refresh(); },
  hcReset: () => { commit((s) => { s.home = Object.keys(HOME_INFO).map((id) => ({ id, on: !["semana", "inversiones", "deudas", "disponible"].includes(id) })); }); Sheet.refresh(); },
  // cuentas
  newAccount: () => Sheet.open(accountEditor()),
  editAccount: (id) => Sheet.open(accountEditor(Calc.account(id))),
  acColor: (c) => { Sheet.cur.a.color = c; Sheet.refresh(); },
  acDelete: (id) => { const a = Calc.account(id); Dialog.confirm(`¿Seguro que quieres eliminar la cuenta «${a.name}»?`, "Si solo quieres quitarla de la vista, archívala.", "Eliminar cuenta y sus movimientos", () => { commit((s) => { s.txs = s.txs.filter((t) => t.accountId !== id && t.toAccountId !== id); s.accounts = s.accounts.filter((x) => x.id !== id); }); Sheet.close(); if (App.stack().length > 1) App.back(); }); },
  accountMenu: (id, el) => Menu.open(el, [
    { label: "Ajustar saldo", icon: "sliders-horizontal", fn: () => { const a = Calc.account(id); Dialog.open({ title: "Ajustar saldo", message: "Escribe el saldo que ves en tu banco y se apuntará la diferencia.", input: { value: digitsOf(Calc.balance(a)), mode: "decimal" }, buttons: [{ label: "Ajustar", cls: "main", fn: (v) => { const x = Money.parse(v || ""); if (x == null) return; const diff = r2(x - Calc.balance(a)); if (Math.abs(diff) < 0.005) return; commit((s) => s.txs.push({ id: uuid(), type: "adjust", amount: diff, accountId: id, date: Day.today, time: Day.time(), title: "Ajuste de saldo", note: "", excluded: false })); } }, { label: "Cancelar" }] }); } },
    { label: "Editar cuenta", icon: "pencil", fn: () => Sheet.open(accountEditor(Calc.account(id))) },
  ]),
  // categorías
  catKind: (k) => { More.catKind = k; App.refresh(); },
  newCategory: () => Sheet.open(categoryEditor(null, More.catKind || "expense")),
  editCategory: (id) => Sheet.open(categoryEditor(Calc.category(id))),
  caColor: (c) => { Sheet.cur.c.color = c; Sheet.refresh(); },
  caDelete: (id) => { const c = Calc.category(id); Dialog.confirm(`¿Seguro que quieres eliminar «${c.name}»?`, "Sus movimientos se quedan sin categoría.", "Eliminar", () => { commit((s) => { s.txs.forEach((t) => { if (t.categoryId === id) delete t.categoryId; }); s.categories = s.categories.filter((x) => x.id !== id); }); Sheet.close(); }); },
  // recurrentes
  toggleRecurring: (id) => commit((s) => { const r = s.recurring.find((x) => x.id === id); r.active = !r.active; }),
  askDelRecurring: (id) => { const r = S.recurring.find((x) => x.id === id); Dialog.confirm("¿Seguro que quieres eliminar este recurrente?", `«${r.name}» dejará de apuntarse solo. Lo ya apuntado se queda.`, "Eliminar", () => commit((s) => { s.recurring = s.recurring.filter((x) => x.id !== id); })); },
  // ajustes
  accent: (c) => commit((s) => { s.settings.accent = c; }),
  monthStart: (k) => commit((s) => { s.settings.monthStart = Math.max(1, Math.min(28, s.settings.monthStart + Number(k))); }),
  setOpt: (arg) => { const [k, v] = arg.split("|"); commit((s) => { s.settings[k] = v; }); },
  tabMove: (arg) => { const [k, d] = arg.split("|"); if (App.pc()) { const t = App.pcTabs(), i = t.indexOf(k), j = i + Number(d); if (j >= 0 && j < t.length) { [t[i], t[j]] = [t[j], t[i]]; App.setPcTabs(t); } return; } commit((s) => { const t = s.settings.tabs, i = t.indexOf(k), j = i + Number(d); if (j < 0 || j >= t.length) return; [t[i], t[j]] = [t[j], t[i]]; }); },
  export: () => { const a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([JSON.stringify(S, null, 2)], { type: "application/json" })); a.download = "caudal-copia.json"; a.click(); },
};

function delTx(t) {
  commit((s) => { s.txs = s.txs.filter((x) => x.id !== t.id); });
  Toast.show(`«${t.title || TYPE_LABEL[t.type]}» eliminado`, () => commit((s) => { if (!s.txs.some((x) => x.id === t.id)) s.txs.push(t); }));
}
function settle(pid, amount = null) {
  const b = Calc.debtBalance(pid); if (!b) return;
  const paid = Math.min(Math.abs(b), amount ?? Math.abs(b));
  commit((s) => s.debts.push({ id: uuid(), personId: pid, amount: b > 0 ? -paid : paid, kind: b > 0 ? "pay" : "ipay", concept: "", date: Day.today, created: swiftNow() }));
}

// ---------- eventos ----------
document.addEventListener("click", (ev) => {
  if (!ev.target.closest("#menu") && $("#menu") && !ev.target.closest("[data-act$='Menu'],[data-act=txFilter]")) Menu.close();
  const el = ev.target.closest("[data-act]");
  if (!el) return;
  const f = ACT[el.dataset.act];
  if (!f) return;
  ev.preventDefault();
  f(el.dataset.arg ?? "", el, ev);
});
document.addEventListener("input", (ev) => {
  const el = ev.target;
  if (el.id === "txq") { Txs.q = el.value; App.refresh(); return; }
  if (el.id === "set-name") { commit((s) => { s.settings.name = el.value; }, { render: false }); return; }
  if (el.dataset.ed && Sheet.cur?.input) { Sheet.cur.input(el.dataset.ed, el); return; }
});
document.addEventListener("change", (ev) => {
  const el = ev.target;
  if (el.dataset.set) commit((s) => { s.settings[el.dataset.set] = el.checked; });
  if (el.dataset.tab && App.pc()) { const t = App.pcTabs().filter((x) => x !== el.dataset.tab); if (el.checked) t.push(el.dataset.tab); App.setPcTabs(t); return; }
  if (el.dataset.tab) commit((s) => { const t = s.settings.tabs; if (el.checked && !t.includes(el.dataset.tab)) { if (t.length >= 4) t.pop(); t.push(el.dataset.tab); } if (!el.checked) s.settings.tabs = t.filter((x) => x !== el.dataset.tab); });
  if (el.dataset.ed && Sheet.cur?.input && (el.type === "checkbox" || el.tagName === "SELECT")) Sheet.cur.input(el.dataset.ed, el);
});
document.addEventListener("focusin", (ev) => { if (Sheet.cur?.focusIn && ev.target.closest("#sheet") && ev.target.matches("input,select,textarea")) Sheet.cur.focusIn(ev.target); });
document.addEventListener("focusout", (ev) => { if (Sheet.cur?.focusOut && ev.target.closest("#sheet")) Sheet.cur.focusOut(ev.target); });
document.addEventListener("keydown", (ev) => {
  if (ev.key === "Escape") {
    if ($("#zoom").className) return ($("#zoom").className = "");
    if ($("#menu")) return Menu.close();
    if ($("#dialog").className) return Dialog.close();
    if (Sheet.cur) return Sheet.close();
    return App.back();
  }
  if ($("#dialog").className === "open" && ev.key === "Enter") { Dialog.run(0); return; }
  const typing = ev.target.matches?.("input,select,textarea");
  if (Sheet.cur && !typing && !ev.metaKey && !ev.ctrlKey && Sheet.cur.key?.(ev)) { ev.preventDefault(); return; }
  if (!Sheet.cur && !typing && !ev.metaKey && !ev.ctrlKey && (ev.key === "n" || ev.key === "+")) { ev.preventDefault(); ACT.newTx(); }
});
$("#zoom").addEventListener("click", () => ($("#zoom").className = ""));
addEventListener("scroll", App.onScroll, { passive: true });
// el puntero sobre el gráfico del patrimonio
document.addEventListener("mousemove", (ev) => {
  const svg = ev.target.closest?.("svg[data-chart=nw]");
  const lab = $("#nw-label"), val = $("#nw-value"), series = App.charts.nw;
  if (!lab || !series) return;
  if (!svg) { if (lab.dataset.on) { lab.dataset.on = ""; lab.textContent = "Patrimonio"; val.innerHTML = amt(Calc.netWorth); $("svg[data-chart=nw] .rule").style.display = "none"; } return; }
  const r = svg.getBoundingClientRect(), k = Math.round(((ev.clientX - r.left) / r.width) * (series.length - 1)), p = series[Math.max(0, Math.min(series.length - 1, k))];
  lab.dataset.on = "1"; lab.textContent = Day.header(p.d); val.innerHTML = amt(p.v);
  const line = svg.querySelector(".rule"), x = (Math.max(0, Math.min(series.length - 1, k)) / (series.length - 1)) * 600;
  line.style.display = ""; line.setAttribute("x1", x); line.setAttribute("x2", x);
});
matchMedia("(min-width: 900px)").addEventListener("change", () => S && App.refresh());
matchMedia("(prefers-color-scheme: light)").addEventListener("change", () => S && App.theme());
matchMedia("(min-width: 900px)").addEventListener("change", () => S && App.refresh());

// ---------- arranque ----------
(async function start() {
  try {
    await Sync.load();
  } catch {
    $("#app").innerHTML = `<div class="empty" style="padding-top:30vh">${ic("refresh-cw")}No llego al servidor de casa</div>`;
    setTimeout(start, 4000);
    return;
  }
  UI.hide = !!S.settings.hideAmountsOnLaunch;
  const h = decodeURIComponent(location.hash.slice(1));
  if (h && TAB_INFO[h]) App.go(h);
  App.render();
  if (h === "nuevo") ACT.newTx();
  if (!location.search.includes("quieto")) Sync.listen();
  // a medianoche cambian «Hoy» y «Ayer»
  setInterval(() => App.refresh(), 60_000);
})();
