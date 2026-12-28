"use strict";
// ---------- hoja (sube desde abajo), diálogo, aviso y menú ----------
const Sheet = {
  cur: null,
  open(obj) {
    Sheet.cur = obj;
    const el = $("#sheet");
    el.className = "open";
    el.innerHTML = `<div class="veil" data-act="sheetClose"></div><div class="panel"><div class="grab"></div>
      <div class="bar-top"><button class="pillbtn" data-act="sheetClose">${obj.cancel ?? "Cancelar"}</button><div class="mid">${esc(obj.title)}</div>${obj.save === false ? `<span style="width:96px"></span>` : `<button class="pillbtn acc" data-act="sheetSave"><b>${obj.saveLabel ?? "Guardar"}</b></button>`}</div>
      <div class="body" id="sheet-body">${obj.body()}</div></div>`;
    obj.after?.();
  },
  refresh(keepScroll = true) {
    if (!Sheet.cur) return;
    const b = $("#sheet-body"), y = b.scrollTop;
    b.innerHTML = Sheet.cur.body();
    if (keepScroll) b.scrollTop = y;
    Sheet.cur.after?.();
  },
  part(id) { const el = document.getElementById(id); if (el && Sheet.cur?.parts?.[id]) el.outerHTML = Sheet.cur.parts[id](); },
  close() {
    const el = $("#sheet");
    if (!Sheet.cur) return;
    Sheet.cur = null;
    el.classList.add("closing");
    setTimeout(() => { if (!Sheet.cur) { el.className = ""; el.innerHTML = ""; } }, 280);
  },
  saved(then) {
    const p = $("#sheet .panel");
    p.insertAdjacentHTML("beforeend", `<div class="saved"><div>${ic("circle-check")}Guardado</div></div>`);
    setTimeout(() => { Sheet.close(); then?.(); }, 550);
  },
  shake(id) { const el = document.getElementById(id); if (!el) return; el.classList.remove("shake"); void el.offsetWidth; el.classList.add("shake"); },
};

const Dialog = {
  fns: [],
  open({ title, message = "", input = null, buttons }) {
    Dialog.fns = buttons.map((b) => b.fn);
    const el = $("#dialog");
    el.innerHTML = `<div class="box"><h4>${esc(title)}</h4>${message ? `<p>${esc(message)}</p>` : ""}${input ? `<input id="dlg-in" placeholder="${esc(input.placeholder || "")}" value="${esc(input.value || "")}" inputmode="${input.mode || "text"}">` : ""}
      <div class="btns">${buttons.map((b, i) => `<button class="${b.cls || ""}" data-act="dlg" data-arg="${i}">${esc(b.label)}</button>`).join("")}</div></div>`;
    el.className = "open";
    setTimeout(() => $("#dlg-in")?.focus(), 30);
  },
  run(i) {
    const v = $("#dlg-in")?.value;
    Dialog.close();
    Dialog.fns[i]?.(v);
  },
  close() { $("#dialog").className = ""; },
  confirm(title, message, label, fn, cls = "red") { Dialog.open({ title, message, buttons: [{ label, cls, fn }, { label: "Cancelar" }] }); },
};

const Toast = {
  t: null, undo: null,
  show(text, undo = null) {
    const el = $("#toast");
    Toast.undo = undo;
    el.innerHTML = `${undo ? `<span style="color:#ff453a">${ic("trash-2")}</span>` : ""}<span class="ell">${esc(text)}</span>${undo ? `<button data-act="undo">Deshacer</button>` : ""}`;
    el.className = "";
    void el.offsetWidth;
    el.className = "open";
    clearTimeout(Toast.t);
    Toast.t = setTimeout(() => { el.className = ""; Toast.undo = null; }, undo ? 5000 : 2600);
  },
};

const Menu = {
  fns: [],
  open(anchor, items) {
    Menu.close();
    Menu.fns = [];
    const html = items.map((it) => {
      if (it === "hr") return "<hr>";
      if (it.header) return `<div class="mh">${esc(it.header)}</div>`;
      Menu.fns.push(it.fn);
      return `<button class="${it.on ? "on" : ""}" data-act="menu" data-arg="${Menu.fns.length - 1}" style="${it.red ? "color:#ff453a" : ""}">${it.icon ? ic(it.icon) : ""}${esc(it.label)}</button>`;
    }).join("");
    const m = document.createElement("div");
    m.className = "menu"; m.id = "menu"; m.innerHTML = html;
    document.body.appendChild(m);
    const r = anchor.getBoundingClientRect(), mw = m.offsetWidth, mh = m.offsetHeight;
    m.style.left = Math.max(8, Math.min(innerWidth - mw - 8, r.right - mw)) + "px";
    m.style.top = (r.bottom + mh + 8 > innerHeight ? Math.max(8, r.top - mh - 6) : r.bottom + 6) + "px";
  },
  close() { $("#menu")?.remove(); },
};

// ---------- apuntar / editar movimiento ----------
const TYPE_COLOR = { expense: "#ff9f7a", income: "#4ad68f", transfer: "#8fb4ff", adjust: "#8e8e93" };
const TYPE_LABEL = { expense: "Gasto", income: "Ingreso", transfer: "Transferencia", adjust: "Ajuste de saldo" };
function cleanDigits(v) {
  let out = "", comma = false, dec = 0;
  for (const ch of v.replace(/\./g, ",")) {
    if (ch === ",") { if (!comma) { comma = true; out += out ? "," : "0,"; } continue; }
    if (!/\d/.test(ch)) continue;
    if (comma) { if (dec >= 2) continue; dec++; }
    if (!comma && out === "0") out = "";
    if (!comma && out.length >= 9) continue;
    out += ch;
  }
  return out;
}
function digitsOf(v) { let d = Money.num(Math.abs(v)).replace(/\./g, ""); if (d.endsWith(",00")) d = d.slice(0, -3); return d; }
const accOptions = (sel) => Calc.accounts().map((a) => `<option value="${a.id}" ${a.id === sel ? "selected" : ""}>${esc(a.icon + " " + a.name)}</option>`).join("");
const nowLocal = () => Day.today + "T" + Day.time();

function txEditor(original = null) {
  const accs = Calc.accounts();
  const e = {
    type: original?.type ?? "expense", digits: original ? digitsOf(original.amount) : "", title: original?.title ?? "", note: original?.note ?? "",
    categoryId: original?.categoryId ?? null, userPicked: !!original?.categoryId, accountId: original?.accountId ?? S.accounts[0]?.id ?? "",
    toAccountId: original?.toAccountId ?? accs[1]?.id ?? accs[0]?.id ?? "", when: original ? original.date + "T" + original.time : nowLocal(),
    excluded: original?.excluded ?? false, focus: !original, titleFocus: false,
  };
  const types = original?.type === "adjust" ? ["adjust"] : ["expense", "income", "transfer"];
  const amountVal = () => Money.parse(e.digits) ?? 0;
  const auto = () => { if (e.type !== "transfer" && !e.userPicked) { const c = Calc.guessCategory(e.title, e.type === "income" ? "income" : "expense"); if (c) e.categoryId = c.id; } };
  const parts = {
    "ed-amount": () => {
      const a = Calc.account(e.accountId), n = e.digits.length;
      return `<div class="amount" id="ed-amount" data-act="edFocusAmount"><div class="n num ${n > 8 ? "l2" : n > 6 ? "l1" : ""}"><span style="color:${TYPE_COLOR[e.type]}">${e.type === "expense" ? "−" : e.type === "income" ? "+" : ""}</span><span style="${e.digits ? "" : "color:var(--text2)"}">${e.digits || "0"}</span>${e.focus ? `<span class="caret" style="background:${TYPE_COLOR[e.type]}"></span>` : ""}<span class="sec">€</span></div>
        ${a && e.type !== "transfer" ? `<div class="s">Saldo de ${esc(a.name)}: ${Money.eur(Calc.balance(a))}</div>` : ""}</div>`;
    },
    "ed-cats": () => {
      if (e.type === "transfer" || e.type === "adjust") return `<div id="ed-cats"></div>`;
      const cats = Calc.categories(e.type === "income" ? "income" : "expense");
      return `<div id="ed-cats"><div class="lbl" style="margin:0 0 8px 4px">Categoría</div><div class="catgrid">${cats.map((c) => { const on = e.categoryId === c.id; return `<button class="${on ? "on" : ""} press" data-act="edCat" data-arg="${c.id}" style="${on ? `background:${hex2rgba(c.color, 0.35)};box-shadow:inset 0 0 0 2px ${c.color}` : ""}"><span class="e">${esc(c.icon)}</span><small>${esc(c.name)}</small></button>`; }).join("")}</div></div>`;
    },
    "ed-sugs": () => {
      const q = e.title.toLowerCase();
      const sug = e.titleFocus ? Calc.knownTitles().filter((t) => !q || (t.toLowerCase().startsWith(q) && t.toLowerCase() !== q)).slice(0, 8) : [];
      return `<div id="ed-sugs" class="sugs" style="${sug.length ? "" : "display:none"}">${sug.map((s) => `<button data-act="edSug" data-arg="${esc(s)}">${esc(s)}</button>`).join("")}</div>`;
    },
  };
  const obj = {
    title: original ? "Editar" : "Nuevo movimiento",
    e, parts, original,
    body: () => `<div class="stack" style="gap:18px">
      <div class="seg" style="margin-top:6px">${types.map((t) => `<button class="${e.type === t ? "on" : ""}" style="${e.type === t ? `background:${TYPE_COLOR[t]}` : ""}" data-act="edType" data-arg="${t}">${TYPE_LABEL[t]}</button>`).join("")}</div>
      ${parts["ed-amount"]()}
      ${e.type === "transfer" ? `<div class="form"><div class="frow"><span class="lab">Desde</span><select data-ed="accountId">${accOptions(e.accountId)}</select></div>
          <div class="frow" style="justify-content:center;min-height:40px"><button data-act="edSwap" style="font-size:26px;color:var(--accent)">${ic("arrow-up-down")}</button></div>
          <div class="frow"><span class="lab">Hacia</span><select data-ed="toAccountId">${accOptions(e.toAccountId)}</select></div></div>`
        : parts["ed-cats"]() + `<div class="form"><div class="frow">${ic("credit-card")}<span class="lab">Cuenta</span><select data-ed="accountId">${accOptions(e.accountId)}</select></div></div>`}
      <div class="form">
        <div class="frow">${ic("text-cursor-input")}<input data-ed="title" id="ed-title" placeholder="Concepto (p. ej. Mercadona)" value="${esc(e.title)}" autocomplete="off"></div>
        ${parts["ed-sugs"]()}
        <div class="frow">${ic("sticky-note")}<input data-ed="note" placeholder="Nota" value="${esc(e.note)}" autocomplete="off"></div>
        <div class="frow">${ic("calendar")}<span class="lab">Fecha</span><input type="datetime-local" data-ed="when" value="${e.when}"></div>
        ${e.type === "expense" || e.type === "income" ? `<label class="frow">${ic("eye-off")}<span class="lab">Excluir de las estadísticas</span><input type="checkbox" class="toggle" data-ed="excluded" ${e.excluded ? "checked" : ""}></label>` : ""}
      </div>
      ${original ? `<button class="danger" data-act="edDelete">${ic("trash-2")} Eliminar movimiento</button>` : ""}
    </div>`,
    input(key, el) {
      if (key === "excluded") e.excluded = el.checked;
      else e[key] = el.value;
      if (key === "title") { auto(); Sheet.part("ed-cats"); Sheet.part("ed-sugs"); }
      if (key === "accountId") Sheet.part("ed-amount");
    },
    focusIn(el) {
      if (el.dataset.ed === "title") { e.titleFocus = true; Sheet.part("ed-sugs"); }
      if (e.focus) { e.focus = false; Sheet.part("ed-amount"); }
    },
    focusOut(el) { if (el.dataset.ed === "title") setTimeout(() => { e.titleFocus = false; Sheet.part("ed-sugs"); }, 150); },
    key(ev) {
      if (!e.focus) return false;
      if (/^[0-9.,]$/.test(ev.key)) e.digits = cleanDigits(e.digits + ev.key);
      else if (ev.key === "Backspace") e.digits = e.digits.slice(0, -1);
      else if (ev.key === "Enter") { obj.save(); return true; }
      else return false;
      Sheet.part("ed-amount");
      return true;
    },
    save() {
      const amount = amountVal();
      if (!(amount > 0)) { Sheet.shake("ed-amount"); return; }
      if (e.type === "transfer" && e.accountId === e.toAccountId) { Sheet.shake("ed-amount"); return; }
      const [date, time] = e.when.split("T");
      const t = original ? clone(original) : { id: uuid(), type: "expense", amount: 0, accountId: e.accountId, date, time: "12:00", title: "", note: "", excluded: false };
      t.type = e.type;
      t.amount = e.type === "adjust" ? (original && original.amount < 0 ? -amount : amount) : amount;
      t.accountId = e.accountId;
      if (e.type === "transfer") t.toAccountId = e.toAccountId; else delete t.toAccountId;
      if (e.type !== "transfer" && e.categoryId) t.categoryId = e.categoryId; else delete t.categoryId;
      t.title = e.title.trim(); t.note = e.note; t.date = date; t.time = (time || "12:00").slice(0, 5); t.excluded = !!e.excluded;
      commit((s) => { const i = s.txs.findIndex((x) => x.id === t.id); if (i >= 0) s.txs[i] = t; else s.txs.push(t); });
      Sheet.saved();
    },
  };
  return obj;
}

// ---------- Cuentas claras: apuntar ----------
const DEBT_COLOR = { owe: "var(--income)", debt: "var(--neg)", split: "var(--accent)", theypaid: "var(--orange)" };
function debtEditor(kind = "owe", personId = null) {
  const e = { kind, digits: "", concept: "", selected: personId ? [personId] : [], includeMe: true, between: 2, date: Day.today, alsoTx: false, accountId: Calc.accounts()[0]?.id ?? "", focus: true };
  const amount = () => Money.parse(e.digits) ?? 0;
  const color = () => DEBT_COLOR[e.kind];
  const share = () => {
    const a = amount(); if (!(a > 0)) return "";
    if (e.kind === "split") { const n = e.selected.length + (e.includeMe ? 1 : 0); return !e.selected.length || !n ? "Elige a las personas" : `Cada uno: ${Money.eur(a / n)} · te deben ${Money.eur((a / n) * e.selected.length)}`; }
    if (e.kind === "theypaid") return `Te toca pagar ${Money.eur(a / e.between)}`;
    return "";
  };
  const PH = { owe: "Ej.: entradas del cine", debt: "Ej.: gasolina", split: "Ej.: cena del viernes", theypaid: "Ej.: pizzas" };
  const parts = {
    "de-amount": () => `<div id="de-amount" class="amount" data-act="edFocusAmount"><div class="n num"><span style="${e.digits ? "" : "color:var(--text2)"}">${e.digits || "0"}</span>${e.focus ? `<span class="caret" style="background:${color()}"></span>` : ""}<span class="sec">€</span></div>${share() ? `<b style="color:${color()};font-size:15px">${share()}</b>` : ""}</div>`,
  };
  const obj = {
    title: "Apuntar", e, parts,
    body: () => `<div class="stack" style="gap:18px">
      <div class="seg">${[["owe", "Me debe"], ["debt", "Le debo"], ["split", "A medias"], ["theypaid", "Pagó otro"]].map(([k, l]) => `<button class="${e.kind === k ? "on" : ""}" style="${e.kind === k ? `background:${DEBT_COLOR[k]}` : ""}" data-act="deKind" data-arg="${k}">${l}</button>`).join("")}</div>
      ${parts["de-amount"]()}
      <div class="card p14"><div class="lbl" style="margin-bottom:10px">${e.kind === "split" ? "Entre quiénes" : e.kind === "theypaid" ? "¿Quién pagó?" : "Con quién"}</div>
        <div class="chips" style="gap:10px;padding:4px 2px">${Calc.peopleSorted().map((p) => { const on = e.selected.includes(p.id); return `<button data-act="dePick" data-arg="${p.id}" style="display:flex;flex-direction:column;align-items:center;gap:6px;width:64px;flex:none;opacity:${!e.selected.length || on ? 1 : 0.55}"><span style="position:relative;transform:scale(${on ? 1.08 : 1});transition:transform .3s">${avatar(p, 52)}${on ? `<span style="position:absolute;right:-4px;bottom:-4px;color:${color()};background:#fff;border-radius:50%;font-size:18px;line-height:0">${ic("circle-check")}</span>` : ""}</span><span class="ell" style="font-size:12px;width:64px;text-align:center;font-weight:${on ? 700 : 400}">${esc(p.name)}</span></button>`; }).join("")}
          <button data-act="newPerson" style="display:flex;flex-direction:column;align-items:center;gap:6px;width:64px;flex:none"><span style="width:52px;height:52px;border-radius:50%;background:var(--fill2);display:grid;place-items:center;font-size:22px">${ic("plus")}</span><span style="font-size:12px">Nuevo</span></button></div>
        ${e.kind === "split" ? `<label class="frow"><span class="lab p">Yo también participo</span><input type="checkbox" class="toggle" data-ed="includeMe" ${e.includeMe ? "checked" : ""}></label>` : ""}
        ${e.kind === "theypaid" ? `<div class="frow"><span class="lab p">Entre ${e.between} contándote a ti</span><div class="seg small" style="width:100px;background:var(--fill)"><button data-act="deBetween" data-arg="-1">−</button><button data-act="deBetween" data-arg="1">+</button></div></div>` : ""}
      </div>
      <div class="form"><div class="frow">${ic("text-cursor-input")}<input data-ed="concept" placeholder="${PH[e.kind]}" value="${esc(e.concept)}" autocomplete="off"></div>
        <div class="frow">${ic("calendar")}<span class="lab">Fecha</span><input type="date" data-ed="date" value="${e.date}"></div>
        ${e.kind === "split" || e.kind === "owe" ? `<label class="frow">${ic("arrow-left-right")}<span class="lab">Apuntar lo que pagué en Movimientos</span><input type="checkbox" class="toggle" data-ed="alsoTx" ${e.alsoTx ? "checked" : ""}></label>${e.alsoTx ? `<div class="frow"><span class="lab">Cuenta</span><select data-ed="accountId">${accOptions(e.accountId)}</select></div>` : ""}` : ""}</div>
      <button class="bigbtn press" style="background:${color()};opacity:${amount() > 0 && e.selected.length ? 1 : 0.5}" data-act="sheetSave">${ic("check")} Guardar</button></div>`,
    input(key, el) {
      if (key === "includeMe" || key === "alsoTx") { e[key] = el.checked; Sheet.refresh(); return; }
      e[key] = el.value;
    },
    focusIn() { if (e.focus) { e.focus = false; Sheet.part("de-amount"); } },
    key(ev) {
      if (!e.focus) return false;
      if (/^[0-9.,]$/.test(ev.key)) e.digits = cleanDigits(e.digits + ev.key);
      else if (ev.key === "Backspace") e.digits = e.digits.slice(0, -1);
      else if (ev.key === "Enter") { obj.save(); return true; }
      else return false;
      Sheet.part("de-amount");
      const btn = $("#sheet .bigbtn"); if (btn) btn.style.opacity = amount() > 0 && e.selected.length ? 1 : 0.5;
      return true;
    },
    save() {
      const a = amount();
      if (!(a > 0) || !e.selected.length) { Sheet.shake("de-amount"); return; }
      const c = e.concept.trim(), d = e.date, moves = [];
      const mk = (o) => ({ id: uuid(), concept: "", created: swiftNow(), date: d, ...o });
      if (e.kind === "split") {
        const n = e.selected.length + (e.includeMe ? 1 : 0), each = r2(a / n), g = uuid();
        for (const pid of e.selected) moves.push(mk({ personId: pid, amount: each, kind: "split", concept: c || "Gasto a medias", group: g, total: a }));
      } else if (e.kind === "theypaid") moves.push(mk({ personId: e.selected[0], amount: -r2(a / e.between), kind: "theypaid", concept: c || "Pagó por ti", total: a }));
      else moves.push(mk({ personId: e.selected[0], amount: e.kind === "owe" ? a : -a, kind: e.kind, concept: c }));
      commit((s) => {
        s.debts.push(...moves);
        if (e.alsoTx && (e.kind === "split" || e.kind === "owe") && e.accountId) {
          const names = e.selected.map((id) => Calc.person(id)?.name).filter(Boolean).join(", ");
          s.txs.push({ id: uuid(), type: "expense", amount: a, accountId: e.accountId, date: d, time: Day.time(), title: c || (e.kind === "split" ? "Gasto a medias" : `Pagado por ${names}`), note: `Con ${names} (Cuentas)`, excluded: false });
        }
      });
      Sheet.saved();
    },
  };
  return obj;
}

// ---------- persona ----------
const PERSON_COLORS = ["#b9a4ff", "#8f7bff", "#5fe0a0", "#2ecc9a", "#ff8a7a", "#ff5f6d", "#ffcc66", "#ffa94d", "#7cc8ff", "#4d9dff", "#ff9ecf", "#ff6fb5", "#8fe3e0", "#c9d36a", "#e0c3a0", "#f4f2fa", "#9aa3b5", "#c792ea"];
const EMOJIS = ["😎", "🤠", "🥸", "🤓", "😏", "🥳", "😴", "🤑", "😇", "🤪", "😈", "👻", "🤡", "👽", "🤖", "🙃", "🧔", "👨", "👩", "🧑", "👱", "👸", "🤴", "🧙", "🥷", "💃", "🕺", "🧑‍🍳", "🦸", "🐻", "🦊", "🐸", "🐱", "🐶", "🦁", "🐼", "🐵", "🐙", "🦄", "🐯", "🐨", "🐷", "🐧", "🦖", "🐬", "🍕", "🍔", "🌮", "🍣", "🍩", "🍺", "☕", "🍓", "🥑", "⚽", "🏀", "🎮", "🎧", "🎸", "🎨", "📸", "✈️", "🚗", "⭐", "🔥", "💎", "🌈", "⚡", "🍀", "💖", "👑", "🚀", "🌸", "🏆"];
function personEditor(original = null, onSave = null) {
  const p = original ? clone(original) : { id: uuid(), name: "", emoji: EMOJIS[Math.floor(Math.random() * 16)], color: PERSON_COLORS[S.people.length % PERSON_COLORS.length], nick: "", phone: "" };
  const obj = {
    title: original ? "Editar persona" : "Nueva persona", p,
    body: () => `<div class="stack" style="gap:18px"><div style="display:grid;place-items:center;padding:8px">${avatar(p, 96)}</div>
      <div class="form"><div class="frow"><input data-ed="name" placeholder="Nombre (ej.: Álex)" value="${esc(p.name)}"></div><div class="frow"><input data-ed="nick" placeholder="Apodo o nota (opcional)" value="${esc(p.nick)}"></div><div class="frow"><input data-ed="phone" placeholder="Móvil para WhatsApp (opcional)" value="${esc(p.phone)}"></div></div>
      <div><div class="ghead">Color</div><div class="chips" style="padding:6px 4px">${PERSON_COLORS.map((c) => `<button data-act="peColor" data-arg="${c}" style="width:32px;height:32px;border-radius:50%;flex:none;background:${c};box-shadow:${p.color === c ? "inset 0 0 0 3px #fff" : "none"};transform:scale(${p.color === c ? 1.15 : 1})"></button>`).join("")}</div></div>
      <div class="card" style="display:grid;grid-template-columns:repeat(auto-fill,minmax(42px,1fr));gap:6px">${EMOJIS.map((x) => `<button data-act="peEmoji" data-arg="${x}" style="font-size:24px;height:42px;border-radius:50%;background:${p.emoji === x ? hex2rgba(p.color, 0.35) : "transparent"}">${x}</button>`).join("")}</div>
      ${original ? `<button class="danger" data-act="peDelete">Borrar persona y sus movimientos</button>` : ""}</div>`,
    input(key, el) { p[key] = el.value; },
    save() {
      p.name = p.name.trim();
      if (!p.name) return;
      commit((s) => { const i = s.people.findIndex((x) => x.id === p.id); if (i >= 0) s.people[i] = p; else s.people.push(p); });
      Sheet.close();
      onSave?.(p);
    },
  };
  return obj;
}

// ---------- cuenta ----------
function accountEditor(original = null) {
  const a = original ? clone(original) : { id: uuid(), name: "", type: "corriente", currency: "EUR", initial: 0, color: PALETTE[S.accounts.length % PALETTE.length], icon: "", includeInTotal: true, archived: false, order: 0, note: "" };
  let initial = "";
  return {
    title: original ? "Editar cuenta" : "Nueva cuenta",
    body: () => `<div class="stack" style="gap:18px"><div class="form"><div class="frow"><input data-ed="icon" value="${esc(a.icon)}" placeholder="🏦" style="flex:none;width:44px;font-size:26px"><input data-ed="name" value="${esc(a.name)}" placeholder="Nombre" style="font-weight:600;font-size:20px"></div>
        <div class="frow"><span class="lab p">Tipo</span><select data-ed="type">${Object.entries(ACCOUNT_TYPES).map(([k, [l, i]]) => `<option value="${k}" ${a.type === k ? "selected" : ""}>${i} ${l}</option>`).join("")}</select></div>
        ${original ? "" : `<div class="frow"><span class="lab p">Saldo actual</span><input data-ed="initial" placeholder="0,00" inputmode="decimal" style="text-align:right;flex:none;width:140px"></div>`}</div>
      <div><div class="ghead">Color</div>${colorRow(a.color, "acColor")}</div>
      <div class="form"><label class="frow"><span class="lab p">Suma al patrimonio</span><input type="checkbox" class="toggle" data-ed="includeInTotal" ${a.includeInTotal ? "checked" : ""}></label>
        <label class="frow"><span class="lab p">Archivada</span><input type="checkbox" class="toggle" data-ed="archived" ${a.archived ? "checked" : ""}></label>
        <div class="frow"><input data-ed="note" placeholder="Nota" value="${esc(a.note)}"></div></div>
      ${original ? `<button class="danger" data-act="acDelete" data-arg="${a.id}">Eliminar cuenta</button>` : ""}</div>`,
    a,
    input(key, el) { if (key === "includeInTotal" || key === "archived") a[key] = el.checked; else if (key === "initial") initial = el.value; else a[key] = el.value; },
    save() {
      if (!a.name.trim()) return;
      if (!original) { a.initial = Money.parse(initial) ?? 0; if (!a.icon) a.icon = ACCOUNT_TYPES[a.type][1]; a.order = Math.max(-1, ...S.accounts.map((x) => x.order)) + 1; }
      commit((s) => { const i = s.accounts.findIndex((x) => x.id === a.id); if (i >= 0) s.accounts[i] = a; else s.accounts.push(a); });
      Sheet.close();
    },
  };
}

// ---------- categoría ----------
function categoryEditor(original = null, kind = "expense") {
  const c = original ? clone(original) : { id: uuid(), kind, name: "", icon: "📦", color: PALETTE[S.categories.length % PALETTE.length], budget: 0, keywords: "", hidden: false };
  let budget = c.budget ? digitsOf(c.budget) : "";
  return {
    title: original ? "Editar categoría" : "Nueva categoría", c,
    body: () => `<div class="stack" style="gap:18px"><div class="form"><div class="frow"><input data-ed="icon" value="${esc(c.icon)}" style="flex:none;width:44px;font-size:26px"><input data-ed="name" value="${esc(c.name)}" placeholder="Nombre" style="font-weight:600;font-size:20px"></div>
        ${c.kind === "expense" ? `<div class="frow"><span class="lab p">Presupuesto al mes</span><input data-ed="budget" value="${esc(budget)}" placeholder="Sin presupuesto" inputmode="decimal" style="text-align:right;flex:none;width:160px"></div>` : ""}
        <div class="frow"><input data-ed="keywords" value="${esc(c.keywords)}" placeholder="Palabras clave (mercadona, lidl…)"></div>
        <label class="frow"><span class="lab p">Ocultar</span><input type="checkbox" class="toggle" data-ed="hidden" ${c.hidden ? "checked" : ""}></label></div>
      <div><div class="ghead">Color</div>${colorRow(c.color, "caColor")}</div>
      ${original ? `<button class="danger" data-act="caDelete" data-arg="${c.id}">Eliminar categoría</button>` : ""}</div>`,
    input(key, el) { if (key === "hidden") c.hidden = el.checked; else if (key === "budget") budget = el.value; else c[key] = el.value; },
    save() {
      if (!c.name.trim()) return;
      c.budget = Money.parse(budget || "0") ?? 0;
      commit((s) => { const i = s.categories.findIndex((x) => x.id === c.id); if (i >= 0) s.categories[i] = c; else s.categories.push(c); });
      Sheet.close();
    },
  };
}

// ---------- personalizar inicio ----------
const HOME_INFO = { semana: ["Esta semana", "calendar"], patrimonio: ["Patrimonio y gráfico", "chart-line"], cuentas: ["Cuentas", "credit-card"], horas: ["Horas trabajadas", "clock"], mes: ["Resumen del mes", "calendar"], categorias: ["En qué gastas", "chart-pie"], proximos: ["Próximos cargos", "calendar-clock"], recientes: ["Últimos movimientos", "list"], inversiones: ["Inversiones", "trending-up"], deudas: ["Cuentas claras", "users"], disponible: ["Disponible hoy", "droplet"] };
function homeCustomizer() {
  const row = (it, i, on) => !HOME_INFO[it.id] ? "" : `<div class="li set plain"><div class="frow"><button data-act="hcToggle" data-arg="${it.id}" style="font-size:24px;color:${on ? "#ff453a" : "#30d158"}">${on ? "⊖" : "⊕"}</button><span class="acc">${ic(HOME_INFO[it.id][1])}</span><span class="lab p">${HOME_INFO[it.id][0]}</span>
    ${on ? `<button class="circ" style="width:30px;height:30px;font-size:13px" data-act="hcMove" data-arg="${it.id}|-1">${ic("arrow-up")}</button><button class="circ" style="width:30px;height:30px;font-size:13px" data-act="hcMove" data-arg="${it.id}|1">${ic("arrow-down")}</button>` : ""}</div></div>`;
  return {
    title: "Personalizar inicio", save: false, cancel: "Listo",
    body: () => {
      const on = S.home.filter((x) => x.on), off = S.home.filter((x) => !x.on);
      return `<div class="ghead">En inicio</div><div class="list">${on.map((it, i) => row(it, i, true)).join("")}</div>
        <div class="ghead">Añadir</div><div class="list">${off.map((it, i) => row(it, i, false)).join("") || `<div class="li plain sec" style="padding:14px 0">Ya está todo en inicio</div>`}</div>
        <div class="ghead">Cuentas</div><div class="list"><div class="li set plain"><div class="frow"><span class="lab p">Estilo</span><select data-ed="accountsStyle">${Home.STYLES.map(([v, l]) => `<option value="${v}" ${S.accountsStyle === v ? "selected" : ""}>${l}</option>`).join("")}</select></div></div>
          ${Calc.accounts().map((a) => `<div class="li set plain"><div class="frow"><span>${esc(a.icon)}</span><span class="lab p">${esc(a.name)}</span><button class="circ" style="width:30px;height:30px;font-size:13px" data-act="hcAcc" data-arg="${a.id}|-1">${ic("arrow-up")}</button><button class="circ" style="width:30px;height:30px;font-size:13px" data-act="hcAcc" data-arg="${a.id}|1">${ic("arrow-down")}</button></div></div>`).join("")}</div>
        <div style="height:16px"></div><button class="danger" data-act="hcReset">Restablecer</button>`;
    },
    input(key, el) { if (key === "accountsStyle") commit((s) => { s.accountsStyle = el.value; }); },
  };
}
