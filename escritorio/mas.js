"use strict";
// ---------- Más y lo que cuelga de ahí ----------
const setRow = (title, icon, color, badge, act, arg = "") => `<div class="li set"><button class="setrow" data-act="${act}" data-arg="${esc(arg)}"><span class="sq" style="background:linear-gradient(${color}, color-mix(in srgb, ${color} 75%, #000))">${ic(icon)}</span><span class="grow">${title}</span><span class="badge2">${badge}</span><span class="chev">${ic("chevron-right")}</span></button></div>`;
const PALETTE = ["#e4b3cb", "#8fb4ff", "#6fd49b", "#f0c46a", "#ff9f7a", "#b39cff", "#62cfd0", "#ff8686", "#c3d36a", "#d9a0f5", "#7ac8ff", "#f59fc4", "#a9b3c2"];
const colorRow = (cur, act) => `<div class="chips" style="padding:8px 2px">${PALETTE.map((c) => `<button data-act="${act}" data-arg="${c}" style="width:32px;height:32px;border-radius:50%;flex:none;background:${c};box-shadow:${cur === c ? "inset 0 0 0 3px #fff" : "none"};transform:scale(${cur === c ? 1.15 : 1});transition:transform .3s cubic-bezier(.3,1.6,.5,1)"></button>`).join("")}</div>`;

const More = {
  render() {
    const month = Day.today.slice(0, 7), w = Work.monthSummary(month);
    return {
      title: "Más",
      body: `<div class="card row" style="gap:14px;padding:16px"><span style="width:58px;height:58px;border-radius:50%;display:grid;place-items:center;font-size:28px;font-weight:800;color:#000;background:linear-gradient(var(--accent), color-mix(in srgb, var(--accent) 78%, #000))">${esc(S.settings.name.slice(0, 1))}</span><span><b style="font-size:20px;display:block">${esc(S.settings.name)}</b><span style="font-size:15px">${amt(Calc.netWorth)}</span></span></div>
        <div class="ghead">Gestión</div><div class="list">
          ${setRow("Análisis", "chart-pie", "#30d158", "", "push", "analisis")}
          ${setRow("Horas trabajadas", "briefcase", "#40c8e0", Hours.dec(w.normalMin + w.nightMin) + " h", "push", "horas")}
          ${setRow("Impresiones 3D", "printer", "#ff9f0a", "", "push", "impresiones")}
          ${setRow("Cuentas claras", "users", "#bf5af2", S.people.length, "push", "cuentas")}
          ${setRow("Inversiones", "trending-up", "#30d158", "", "push", "inversiones")}
          ${setRow("Cuentas", "landmark", "#0a84ff", Calc.accounts().length, "push", "cuentasBanco")}
          ${setRow("Categorías y presupuestos", "layout-grid", "#ff9f0a", S.categories.length, "push", "categorias")}
          ${setRow("Recurrentes", "repeat", "#bf5af2", S.recurring.filter((r) => r.active).length, "push", "recurrentes")}
          ${setRow("Objetivos", "target", "#ff375f", S.goals.length, "push", "objetivos")}
        </div>
        <div class="ghead">Ajustes</div><div class="list">
          ${setRow("Personalizar", "paintbrush", "#ff375f", "", "push", "personalizar")}
          <div class="li set"><label class="frow"><span class="lab p">Tu nombre</span><input id="set-name" value="${esc(S.settings.name)}" style="text-align:right;background:none;border:0;outline:0;font-size:17px;color:var(--text2)"></label></div>
          <div class="li set"><label class="frow"><span class="lab p">Abrir con los importes ocultos</span><input type="checkbox" class="toggle" data-set="hideAmountsOnLaunch" ${S.settings.hideAmountsOnLaunch ? "checked" : ""}></label></div>
          <div class="li set"><div class="frow"><span class="lab p">El mes empieza el día ${S.settings.monthStart}</span><div class="seg small" style="width:100px;background:var(--fill)"><button data-act="monthStart" data-arg="-1">−</button><button data-act="monthStart" data-arg="1">+</button></div></div></div>
          <div class="li set plain" style="padding:10px 0"><span>Color de la app</span>${colorRow(S.settings.accent, "accent")}</div>
        </div>
        <div class="ghead">Datos</div><div class="list">
          <div class="li set"><button class="setrow" data-act="export"><span class="sq" style="background:#0a84ff">${ic("file-text")}</span><span class="grow">Exportar copia de seguridad</span></button></div>
        </div>`,
    };
  },
  accounts() {
    const archived = S.accounts.filter((a) => a.archived);
    return {
      title: "Cuentas",
      right: `<button class="circ" data-act="newAccount">${ic("plus")}</button>`,
      body: `<div class="list">${Calc.accounts().map((a) => `<div class="li"><button class="row" style="width:100%;text-align:left;padding:10px 0" data-act="openAccount" data-arg="${a.id}">${bubble(a.icon, a.color, 40)}<span class="grow"><b style="display:block">${esc(a.name)}</b><span class="sec" style="font-size:12px">${ACCOUNT_TYPES[a.type]?.[0] ?? ""}</span></span><b>${amt(Calc.value(a))}</b><span class="ter">${ic("chevron-right")}</span></button></div>`).join("")}</div>
        ${archived.length ? `<div class="ghead">Archivadas</div><div class="list">${archived.map((a) => `<div class="li plain"><button class="setrow sec" data-act="editAccount" data-arg="${a.id}">${esc(a.icon + " " + a.name)}</button></div>`).join("")}</div>` : ""}`,
    };
  },
  account(id) {
    const a = Calc.account(id);
    if (!a) return { title: "", body: `<div class="empty">Cuenta eliminada</div>` };
    const txs = S.txs.filter((t) => t.accountId === a.id || t.toAccountId === a.id).sort((x, y) => (sortKey(x) > sortKey(y) ? -1 : 1));
    const inv = Calc.value(a) - Calc.balance(a);
    return {
      title: a.name, inline: true,
      right: `<button class="circ" data-act="accountMenu" data-arg="${a.id}">${ic("circle-ellipsis")}</button>`,
      body: `<div style="padding:20px;border-radius:26px;color:#fff;${grad(a.color)}"><b style="opacity:.85">${esc(a.icon + " " + a.name)}</b><div class="rnd" style="font-size:38px;font-weight:800">${amt(Calc.balance(a))}</div>${inv > 0 ? `<b style="opacity:.8;font-size:15px">+ ${Money.eur(inv)} en inversiones</b>` : ""}</div>
        <div class="ghead">Movimientos</div><div class="list">${txs.slice(0, App.limit).map((t) => txRow(t, true)).join("") || `<div class="li plain sec" style="padding:14px 0">Sin movimientos</div>`}</div>
        ${txs.length > App.limit ? `<button class="pillbtn acc" style="margin:14px auto;display:block" data-act="more">Ver más</button>` : ""}`,
    };
  },
  categories() {
    const kind = More.catKind || "expense";
    return {
      title: "Categorías",
      right: `<button class="circ" data-act="newCategory">${ic("plus")}</button>`,
      body: `<div class="seg small" style="margin-bottom:14px"><button class="${kind === "expense" ? "on" : ""}" style="${kind === "expense" ? "background:var(--card2);color:var(--text)" : ""}" data-act="catKind" data-arg="expense">Gastos</button><button class="${kind === "income" ? "on" : ""}" style="${kind === "income" ? "background:var(--card2);color:var(--text)" : ""}" data-act="catKind" data-arg="income">Ingresos</button></div>
        <div class="list">${S.categories.filter((c) => c.kind === kind).map((c) => `<div class="li"><button class="row" style="width:100%;text-align:left;padding:9px 0" data-act="editCategory" data-arg="${c.id}">${bubble(c.icon, c.color, 38)}<span class="grow"><span style="display:block" class="${c.hidden ? "sec" : ""}">${esc(c.name)}</span>${c.budget > 0 ? `<span class="sec" style="font-size:12px">Presupuesto: ${Money.eur(c.budget)} al mes</span>` : ""}</span>${c.hidden ? `<span class="sec">${ic("eye-off")}</span>` : ""}</button></div>`).join("")}</div>`,
    };
  },
  recurring() {
    const monthly = S.recurring.filter((r) => r.active && !r.until).reduce((s, r) => s + (r.freq === "monthly" ? r.amount : r.freq === "weekly" ? (r.amount * 52) / 12 : r.amount / 12), 0);
    const FREQ = { weekly: "Cada semana", monthly: "Cada mes", yearly: "Cada año" };
    return {
      title: "Recurrentes",
      body: `<div class="card row"><b class="grow">Fijo al mes</b><b>${Money.eur(monthly)}</b></div><div style="height:18px"></div>
        <div class="list">${S.recurring.map((r) => `<div class="li"><div class="row" style="padding:10px 0"><span class="grow"><b style="display:block" class="${r.active ? "" : "sec"}">${esc(r.name)}</b><span class="sec" style="font-size:12px">${(r.until ? "A plazos, hasta el " + Day.header(r.until) : FREQ[r.freq])} · próximo ${Day.header(r.next).toLowerCase()}</span></span><b class="num">${Money.eur(r.amount)}</b></div>
          <div class="acts"><button data-act="toggleRecurring" data-arg="${r.id}" title="${r.active ? "Pausar" : "Reanudar"}">${r.active ? "❚❚" : "▶"}</button><button class="del" data-act="askDelRecurring" data-arg="${r.id}">${ic("trash-2")}</button></div></div>`).join("")}</div>`,
    };
  },
  goals() {
    const saved = (g) => (g.accountId && Calc.account(g.accountId) ? Calc.value(Calc.account(g.accountId)) : g.saved);
    return {
      title: "Objetivos",
      body: `<div class="stack" style="gap:14px">${S.goals.map((g) => { const s = saved(g), months = g.deadline ? Math.max(1, (Day.date(g.deadline).getFullYear() - new Date().getFullYear()) * 12 + Day.date(g.deadline).getMonth() - new Date().getMonth()) : 0; return `<div class="card">
        <div class="row"><span style="font-size:34px">${esc(g.icon)}</span><span class="grow"><b style="display:block">${esc(g.name)}</b>${g.deadline ? `<span class="sec" style="font-size:12px">Para el ${Day.header(g.deadline)}</span>` : ""}</span><b style="font-size:20px;color:${g.color}">${Math.round((s / Math.max(g.target, 0.01)) * 100)} %</b></div>
        <div style="margin:10px 0">${bar(s / Math.max(g.target, 0.01), g.color, 12)}</div>
        <div class="row"><b class="grow" style="font-size:15px">${amt(s)}</b><span class="sec" style="font-size:15px">de ${Money.eur(g.target)}</span></div>
        ${g.accountId && Calc.account(g.accountId) ? `<div class="sec" style="font-size:12px;margin-top:6px">Se mide con el saldo de ${esc(Calc.account(g.accountId).name)}</div>` : ""}
        ${g.deadline && s < g.target ? `<b style="font-size:13px;color:${g.color};display:block;margin-top:6px">Aparta ${Money.eur((g.target - s) / months)} al mes</b>` : ""}</div>`; }).join("") || `<div class="empty">${ic("target")}Sin objetivos</div>`}</div>`,
    };
  },
  personalize() {
    const s = S.settings;
    const seg = (key, opts) => `<div class="seg small" style="background:var(--fill)">${opts.map(([v, l]) => `<button class="${s[key] === v ? "on" : ""}" style="${s[key] === v ? "background:var(--accent);color:#000" : ""}" data-act="setOpt" data-arg="${key}|${v}">${l}</button>`).join("")}</div>`;
    const blk = (title, html) => `<div class="li set plain" style="padding:12px 0"><div class="sec" style="font-size:13px;margin-bottom:8px">${title}</div>${html}</div>`;
    const tog = (key, label) => `<div class="li set plain"><label class="frow"><span class="lab p">${label}</span><input type="checkbox" class="toggle" data-set="${key}" ${s[key] ? "checked" : ""}></label></div>`;
    const TABS = { movimientos: "Movimientos", cuentas: "Cuentas claras", inversiones: "Inversiones", analisis: "Análisis", horas: "Horas", objetivos: "Objetivos", impresiones: "Impresiones 3D" };
    return {
      title: "Personalizar",
      body: `<div class="ghead">Aspecto</div><div class="list">
          ${blk("Tema", seg("theme", [["dark", "Oscuro"], ["light", "Claro"], ["system", "Sistema"]]))}
          ${blk("Letra", seg("font", [["sencilla", "Sencilla"], ["burbuja", "Burbuja"], ["elegante", "Elegante"], ["maquina", "Máquina"]]))}
          ${blk("Tarjetas", seg("cardStyle", [["solida", "Sólida"], ["cristal", "Cristal"], ["contorno", "Contorno"]]))}
          ${blk("Esquinas", seg("corners", [["suaves", "Suaves"], ["redondas", "Redondas"], ["muy", "Muy redondas"]]))}
          ${blk("Espacio", seg("density", [["comoda", "Cómoda"], ["compacta", "Compacta"]]))}
          ${blk("Fondo", seg("background", [["liso", "Liso"], ["agua", "Agua"], ["brillo", "Brillo"], ["puntos", "Puntos"]]))}
          ${tog("amoled", "Negro puro")}${tog("hideCents", "Sin céntimos")}${tog("reducedMotion", "Menos movimiento")}</div>
        <div class="ghead">Gotita</div><div class="list">${tog("mascot", "Gotita en Inicio")}
          ${blk("Complemento", `<div class="chips">${[["nada", "Nada"], ["gorro", "Gorro"], ["gafas", "Gafas"], ["lazo", "Lazo"], ["corona", "Corona"], ["auriculares", "Cascos"], ["flor", "Flor"]].map(([v, l]) => `<button class="chip ${s.mascotHat === v ? "on" : ""}" data-act="setOpt" data-arg="mascotHat|${v}" style="display:flex;align-items:center;gap:6px;padding:6px 12px 6px 6px">${gotita("happy", 28, v)}${l}</button>`).join("")}</div>`)}</div>
        <div class="ghead">${App.pc() ? "Pestañas en el ordenador" : "Pestañas"}</div><div class="list">${Object.entries(TABS).map(([k, l]) => { const i = App.mine().indexOf(k); return `<div class="li set plain"><div class="frow"><span class="lab p">${l}</span>${i >= 0 ? `<button class="circ" style="width:30px;height:30px;font-size:13px" data-act="tabMove" data-arg="${k}|-1">${ic("arrow-up")}</button><button class="circ" style="width:30px;height:30px;font-size:13px" data-act="tabMove" data-arg="${k}|1">${ic("arrow-down")}</button>` : ""}<input type="checkbox" class="toggle" data-tab="${k}" ${i >= 0 ? "checked" : ""}></div></div>`; }).join("")}</div>`,
    };
  },
};

// ---------- Horas trabajadas ----------
const WorkV = {
  month: null,
  render() {
    if (!WorkV.month) WorkV.month = Day.today.slice(0, 7);
    const m = WorkV.month, w = Work.monthSummary(m), jm = Work.jobMonth(m), j = S.job, shifts = Work.shifts(m);
    const slips = [...(S.payslips || [])].sort((a, b) => (a.month < b.month ? 1 : -1));
    const tile = (icon, label, v, c) => `<div class="tile" style="background:${c}"><div class="row" style="gap:8px"><span style="font-size:18px">${icon}</span><span><span class="cap" style="font-weight:500">${label}</span><b style="font-size:15px;margin:0">${v}</b></span></div></div>`;
    return {
      title: "Horas trabajadas",
      body: `<div class="stack" style="gap:18px">
        <div class="row"><button class="circ" style="width:32px;height:32px;font-size:15px" data-act="workMove" data-arg="-1">${ic("chevron-left")}</button><b class="grow" style="text-align:center;font-size:20px">${Day.monthYear(m + "-01")}</b><button class="circ" style="width:32px;height:32px;font-size:15px" data-act="workMove" data-arg="1">${ic("chevron-right")}</button></div>
        <div class="card p20"><div class="row" style="align-items:flex-start"><div class="grow"><div class="lbl">${jm && jm.paid != null ? "Cobrado" : "Neto estimado"}</div><div class="rnd" style="font-size:40px;font-weight:800">${amt(w.net)}</div><div class="sec" style="font-size:15px">Bruto ${Money.eur(w.gross)}</div></div>
          <div style="text-align:right"><b class="rnd" style="font-size:28px">${Hours.dec(w.normalMin + w.nightMin)} h</b><div class="sec" style="font-size:12px">${w.days} días</div></div></div>
          <div class="row" style="gap:12px;margin-top:14px">${tile("☀️", "Normales", Hours.dec(w.normalMin) + " h", "rgba(255,204,0,.12)")}${tile("🌙", "Nocturnas", Hours.dec(w.nightMin) + " h", "rgba(94,92,230,.16)")}</div>
          ${w.pendingNet > 0 ? `<div class="row" style="margin-top:12px"><span class="sec grow">Pendiente de cobrar</span><b class="org">${amt(w.pendingNet)}</b></div>` : ""}</div>
        ${j ? `<div><div class="ghead">Contrato</div><div class="card"><div class="row"><span style="font-size:26px">💼</span><span class="grow"><b style="display:block">${esc(j.company)}</b><span class="sec" style="font-size:12px">Desde el ${Day.header(j.start).toLowerCase()} · cobro el día ${j.payDay}</span></span></div>
          <div style="margin-top:12px;display:flex;flex-direction:column;gap:6px;font-size:15px">
            ${j.grossYear ? `<div class="row"><span class="sec grow">Bruto al año</span><b class="num">${Money.eur(j.grossYear)}</b></div><div class="row"><span class="sec grow">Bruto al mes</span><b class="num">${Money.eur(Work.grossMonth(j))}</b></div>` : ""}
            <div class="row"><span class="sec grow">Neto al mes</span><b class="num">${Money.eur(j.net)}</b></div>
            ${j.ssPct != null ? `<div class="row"><span class="sec grow">Seguridad Social · IRPF</span><b class="num">${Money.num(j.ssPct)} % · ${Money.num(j.irpfPct ?? 0)} %</b></div>` : ""}
            ${jm ? `<div class="row"><span class="sec grow">Al día</span><b class="num">${Money.eur(jm.dayNet)}</b></div>` : ""}
            ${(j.schedules || []).map((s) => { const n = ["L", "M", "X", "J", "V", "S", "D"], wd = [...s.weekdays].sort(), lab = wd.length > 2 && wd[wd.length - 1] - wd[0] === wd.length - 1 ? `${n[wd[0] - 1]}–${n[wd[wd.length - 1] - 1]}` : wd.map((d) => n[d - 1]).join(" "); return `<div class="row"><span class="sec grow">Horario (${lab})</span><b class="num">${Hours.hm(s.start)} – ${Hours.hm(s.end)}</b></div>`; }).join("")}
          </div></div></div>` : ""}
        ${slips.length || j ? `<div><div class="ghead">Nóminas</div><div class="list">${slips.map((p) => `<div class="li"><button class="row" style="width:100%;text-align:left;padding:10px 0" data-act="openPayslip" data-arg="${p.id}"><span class="iconb" style="background:rgba(10,132,255,.2);color:#0a84ff;font-size:19px">${ic("file-text")}</span><span class="grow"><b style="display:block">${Day.monthYear(p.month + "-01")}</b><span class="sec" style="font-size:12px">${esc(p.company)}${p.days ? ` · ${p.days} días` : ""}</span></span><b>${p.net != null ? amt(p.net) : ""}</b><span class="ter">${ic("chevron-right")}</span></button></div>`).join("") || `<div class="li plain sec" style="padding:14px 0">Sin nóminas</div>`}</div></div>` : ""}
        <div><div class="ghead">Turnos</div><div class="list">${shifts.map((s) => { const c = Work.company(s.companyId), r = c ? Hours.calc(s, c) : null; return `<div class="li"><div class="row" style="padding:10px 0"><i style="width:10px;height:10px;border-radius:50%;background:${c?.color ?? "#888"}"></i><span class="grow"><b style="display:block">${Day.header(s.date)}</b><span class="sec" style="font-size:12px">${Hours.hm(s.start)}–${Hours.hm(s.end)} · ${esc(c?.name ?? "")}${s.note ? " · " + esc(s.note) : ""}</span></span><span style="text-align:right"><b style="display:block">${r ? amt(Hours.net(r.gross, c)) : ""}</b><span class="${s.status === "pagado" ? "inc" : "org"}" style="font-size:12px;font-weight:600">${s.status === "pagado" ? "Pagado" : "Pendiente"}</span></span></div></div>`; }).join("") || `<div class="li plain sec" style="padding:14px 0">Sin turnos este mes</div>`}</div></div>
      </div>`,
    };
  },
  payslip(id) {
    const p = (S.payslips || []).find((x) => x.id === id);
    if (!p) return { title: "", body: `<div class="empty">Nómina eliminada</div>` };
    const earn = p.items.filter((i) => !i.deduction), ded = p.items.filter((i) => i.deduction);
    const item = (i) => `<div class="li plain" style="padding:10px 0"><div class="row"><b class="grow" style="font-size:15px">${esc(i.name)}${i.pct ? ` <span class="sec" style="font-weight:400">${Money.num(i.pct)} %</span>` : ""}</b><b class="num ${i.deduction ? "neg" : ""}">${i.deduction ? "−" : ""}${Money.eur(i.amount)}</b></div>${MEANING(i.name) ? `<div class="sec" style="font-size:13px;margin-top:3px">${MEANING(i.name)}</div>` : ""}</div>`;
    const t = (label, v, c) => `<div class="tile"><div class="cap">${label}</div><b class="${c}">${v != null ? amt(v) : "—"}</b></div>`;
    return {
      title: Day.monthYear(p.month + "-01"), inline: true,
      body: `<div class="stack" style="gap:18px">
        <div class="row" style="gap:10px">${t("Bruto", p.gross)}${t("Te quitan", p.deductions, "neg")}${t("Te llega", p.net, "inc")}</div>
        ${p.days && p.net ? `<div class="sec" style="text-align:center;font-size:15px">${esc(p.company)} · del ${Day.short(p.from)} al ${Day.short(p.to)} · ${p.days} días · ${Money.eur(p.net / p.days)} al día</div>` : ""}
        ${p.image ? `<img class="payimg" src="../archivo/${encodeURIComponent(p.image)}" data-act="zoom" data-arg="../archivo/${encodeURIComponent(p.image)}" alt="">` : ""}
        ${earn.length ? `<div><div class="ghead">Lo que ganas</div><div class="list">${earn.map(item).join("")}</div></div>` : ""}
        ${ded.length ? `<div><div class="ghead">Lo que te quitan</div><div class="list">${ded.map(item).join("")}</div></div>` : ""}
        ${p.note ? `<div class="card" style="font-size:15px;line-height:1.45">${esc(p.note)}</div>` : ""}
      </div>`,
    };
  },
};
function MEANING(name) {
  const n = name.toLowerCase(), has = (...k) => k.some((x) => n.includes(x));
  if (has("salario base")) return "Lo fijo de tu categoría según el convenio.";
  if (has("plus convenio")) return "Un extra fijo que marca el convenio.";
  if (has("absorbible")) return "Lo que la empresa pone por encima del convenio. Si el convenio sube, puede desaparecer.";
  if (has("pagas extra", "prorrata")) return "Las pagas extra repartidas cada mes: no hay paga aparte en verano ni en Navidad.";
  if (has("contingencias comunes")) return "Seguridad Social: tu pensión y las bajas por enfermedad.";
  if (has("equidad", "mei")) return "Aporte extra para la hucha de las pensiones.";
  if (has("formación", "formacion")) return "Para cursos de formación.";
  if (has("desempleo")) return "Lo que te da derecho a paro.";
  if (has("irpf")) return "Adelanto del impuesto de la renta; se ajusta en la declaración.";
  if (has("horas extra")) return "Horas por encima de tu jornada.";
  if (has("nocturn")) return "Extra por trabajar de noche.";
  if (has("dieta", "kilometraje", "transporte")) return "Gastos que te devuelve la empresa; no cotizan.";
  return "";
}

// ---------- Impresiones 3D ----------
const Print3D = {
  render() {
    return {
      title: "Impresiones 3D",
      right: `<a class="circ" href="https://queren05.github.io/cola-3d/" target="_blank" rel="noopener" style="color:var(--text)">${ic("external-link")}</a>`,
      body: `<iframe class="frame3d" src="https://queren05.github.io/cola-3d/" allow="clipboard-write"></iframe>`,
      keep: true,
    };
  },
};
