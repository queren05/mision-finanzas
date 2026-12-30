import SwiftUI
import Observation
import WidgetKit

/// Todo el estado de la app, guardado en un JSON en Documentos.
@Observable
final class Store {
    var state: AppState {
        didSet {
            scheduleSave()
            MainActor.assumeIsolated { Sync.shared.localChange() }
            if Look.shared.s != state.settings { Look.shared.s = state.settings }
        }
    }
    var hideAmounts = false
    /// último movimiento borrado (para deshacer)
    var lastDeleted: Tx? = nil
    var refreshing = false
    /// se oculta el botón + flotante (pantallas que lo tapan, como Horas trabajadas)
    var hideFAB = false

    var widgetSync: Date? = nil
    var widgetSyncFailed = false
    /// copia del servidor esperando a que digas si la recuperas
    var pendingRestore: AppState? = nil
    var lastBackup: Date? = ServerCopy.last
    @ObservationIgnored var widgetUpload: Task<Void, Never>? = nil
    @ObservationIgnored private var saveTask: Task<Void, Never>? = nil
    @ObservationIgnored private let url: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("caudal.json")
    }()

    /// la tienda que está abierta ahora (para los atajos que apuntan gastos solos)
    static weak var live: Store? = nil

    init() {
        if let data = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(AppState.self, from: data) {
            state = s
        } else {
            state = Seed.david()
        }
        if state.seed < Seed.version && state.seed >= 3 { Seed.migrate(&state) }
        hideAmounts = state.settings.hideAmountsOnLaunch
        Look.shared.s = state.settings
        runRecurring()
        mergeInbox()
        Store.live = self
        MainActor.assumeIsolated { Sync.shared.attach(self) }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard let self, !Task.isCancelled else { return }
            self.saveNow()
        }
    }
    func saveNow() {
        if let data = try? JSONEncoder().encode(state) { try? data.write(to: url, options: .atomic) }
        updateWidgets(now: UIApplication.shared.applicationState != .active)
        PlanAvisos.programar(state)
    }
    func exportData() -> Data {
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? enc.encode(state)) ?? Data()
    }

    // MARK: búsquedas

    func moveAccounts(from: IndexSet, to: Int) {
        var list = accounts
        list.move(fromOffsets: from, toOffset: to)
        withAnimation(.spring) {
            for (i, a) in list.enumerated() { if let k = state.accounts.firstIndex(where: { $0.id == a.id }) { state.accounts[k].order = i } }
        }
    }
    // MARK: cambios

    func save(_ t: Tx) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            if let i = state.txs.firstIndex(where: { $0.id == t.id }) { state.txs[i] = t } else { state.txs.append(t) }
        }
    }
    func delete(_ t: Tx) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            // un gasto repartido se borra entero, con lo que te debían por él
            state.juntar(t.id)
            let entero = state.txs.first { $0.id == t.id } ?? t
            state.txs.removeAll { $0.id == t.id }
            lastDeleted = entero
        }
        Sound.play("pop")
    }
    func undoDelete() {
        guard let t = lastDeleted else { return }
        withAnimation(.spring) { state.txs.append(t); lastDeleted = nil }
    }
    func duplicate(_ t: Tx) {
        var c = t; c.id = UUID().uuidString; c.date = Day.today; c.time = Day.time(Date())
        save(c)
    }
    func save(_ a: Account) {
        if let i = state.accounts.firstIndex(where: { $0.id == a.id }) { state.accounts[i] = a } else {
            var n = a; n.order = (state.accounts.map(\.order).max() ?? -1) + 1; state.accounts.append(n)
        }
    }
    func deleteAccount(_ a: Account) {
        state.txs.removeAll { $0.accountId == a.id || $0.toAccountId == a.id }
        state.accounts.removeAll { $0.id == a.id }
    }
    /// apunta un ajuste para que el saldo de la cuenta sea el indicado
    func adjust(_ a: Account, to target: Double) {
        let diff = target - balance(a)
        guard abs(diff) >= 0.005 else { return }
        save(Tx(type: .adjust, amount: (diff * 100).rounded() / 100, accountId: a.id, date: Day.today, time: Day.time(Date()), title: "Ajuste de saldo"))
    }
    func save(_ c: Category) {
        if let i = state.categories.firstIndex(where: { $0.id == c.id }) { state.categories[i] = c } else { state.categories.append(c) }
    }
    /// cambia el orden de las categorías de gastos o de ingresos (el resto se queda donde está)
    func moveCategories(_ kind: CatKind, from: IndexSet, to: Int) {
        var list = state.categories.filter { $0.kind == kind }
        list.move(fromOffsets: from, toOffset: to)
        var it = list.makeIterator()
        withAnimation(.spring) {
            for i in state.categories.indices where state.categories[i].kind == kind { if let c = it.next() { state.categories[i] = c } }
        }
    }
    func deleteCategory(_ c: Category) {
        for i in state.txs.indices where state.txs[i].categoryId == c.id { state.txs[i].categoryId = nil }
        state.categories.removeAll { $0.id == c.id }
    }
    func save(_ r: Recurring) {
        if let i = state.recurring.firstIndex(where: { $0.id == r.id }) { state.recurring[i] = r } else { state.recurring.append(r) }
        runRecurring()
    }
    /// lo ahorrado para un objetivo
    func saved(_ g: Goal) -> Double {
        if let id = g.accountId, let a = account(id) { return value(a) }
        return g.saved
    }
    func save(_ g: Goal) {
        if let i = state.goals.firstIndex(where: { $0.id == g.id }) { state.goals[i] = g } else { state.goals.append(g) }
    }
    func save(_ a: Asset) {
        if let i = state.assets.firstIndex(where: { $0.id == a.id }) { state.assets[i] = a } else { state.assets.append(a) }
    }

    /// la categoría que encaja con el concepto (la última que le pusiste o por palabras clave)
    func guessCategory(_ text: String, kind: CatKind) -> Category? { state.guess(text, kind: kind) }
    /// conceptos usados antes (para autocompletar), del más reciente al más antiguo
    var knownTitles: [String] {
        var seen = Set<String>(); var out: [String] = []
        for t in state.txs.sorted(by: { $0.sortKey > $1.sortKey }) where !t.title.isEmpty && seen.insert(t.title).inserted { out.append(t.title) }
        return out
    }

    // MARK: recurrentes

    /// apunta los cargos pendientes hasta hoy
    func runRecurring() {
        let today = Day.today
        for i in state.recurring.indices {
            var r = state.recurring[i]
            guard r.active else { continue }
            var guardN = 0
            while r.next <= today && guardN < 60 {
                guardN += 1
                if r.type == "invest", let aid = r.assetId, let ai = state.assets.firstIndex(where: { $0.id == aid }) {
                    let p = price(state.assets[ai])
                    if p > 0 { state.assets[ai].ops.append(AssetOp(side: .buy, qty: r.amount / p, price: p, date: r.next, cashAccountId: r.accountId)) }
                } else {
                    let type = TxType(rawValue: r.type) ?? .expense
                    state.txs.append(Tx(type: type, amount: r.amount, accountId: r.accountId, toAccountId: r.toAccountId, categoryId: r.categoryId, date: r.next, time: "08:00", title: r.name, recurringId: r.id))
                }
                r.next = nextDate(r, after: r.next)
                if let u = r.until, r.next > u { r.active = false; break }
            }
            state.recurring[i] = r
        }
    }

    // MARK: datos

    func resetToSeed() { withAnimation { state = Seed.david() } }
    func eraseAll() {
        withAnimation {
            var s = AppState(); s.categories = Seed.categories(); s.seed = Seed.version; state = s
        }
    }

    /// copia de seguridad: la de esta app o la de la versión web (Misión Finanzas / Caudal 2)
    func importBackup(_ data: Data) throws -> String {
        if let s = try? JSONDecoder().decode(AppState.self, from: data) {
            withAnimation { state = s }
            return "Copia restaurada: \(s.txs.count) movimientos"
        }
        let s = try WebImport.convert(data)
        withAnimation { state = s }
        runRecurring()
        return "Importado de la versión web: \(s.accounts.count) cuentas y \(s.txs.count) movimientos"
    }
}


// MARK: - Widgets (por el servidor de casa) y gastos automáticos

extension Store {
    /// manda el resumen al servidor (agrupando cambios seguidos) y avisa a los widgets; sigue aunque la app pase a segundo plano
    func updateWidgets(now: Bool = false) {
        widgetUpload?.cancel()
        let d = widgetData()
        widgetUpload = Task { @MainActor in
            if !now { try? await Task.sleep(nanoseconds: 1_500_000_000) }
            guard !Task.isCancelled else { return }
            let bg = UIApplication.shared.beginBackgroundTask(withName: "widgets")
            defer { UIApplication.shared.endBackgroundTask(bg) }
            var ok = await d.upload()
            if !ok { try? await Task.sleep(nanoseconds: 2_000_000_000); ok = await d.upload() }
            widgetSync = ok ? Date() : widgetSync
            widgetSyncFailed = !ok
            if ok { WidgetCenter.shared.reloadAllTimelines() }
        }
    }

    /// apunta los gastos que han llegado de Atajos (Apple Pay) mientras la app estaba cerrada
    func mergeInbox() {
        let list = AutoInbox.take()
        guard !list.isEmpty else { return }
        for p in list {
            let card = p.card.lowercased()
            let acc = accounts.first { !card.isEmpty && (card.contains($0.name.lowercased()) || $0.name.lowercased().contains(card)) }
                ?? accounts.first { $0.type == .corriente } ?? accounts.first
            guard let acc else { continue }
            let title = p.merchant.trimmingCharacters(in: .whitespacesAndNewlines)
            save(Tx(type: .expense, amount: (p.amount * 100).rounded() / 100, accountId: acc.id, categoryId: guessCategory(title, kind: .expense)?.id,
                    date: Day.str(p.date), time: Day.time(p.date), title: title.isEmpty ? "Pago con tarjeta" : title, note: "Apuntado solo (Apple Pay)"))
        }
        saveNow()
    }
}

// MARK: - Avisos del banco (atajo con las notificaciones de Revolut)

/// lo que ha ido llegando, para poder revisarlo
struct AvisoVisto: Codable, Identifiable { var id = UUID().uuidString; var texto: String; var fecha: Date; var resultado: String }

enum AvisosVistos {
    private static let k = "avisos-vistos"
    static var lista: [AvisoVisto] {
        get { UserDefaults.standard.data(forKey: k).flatMap { try? JSONDecoder().decode([AvisoVisto].self, from: $0) } ?? [] }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(Array(newValue.prefix(40))), forKey: k) }
    }
}

extension Store {
    /// apunta lo que diga la notificación y devuelve una frase con lo que ha hecho
    func apuntarAviso(titulo: String?, mensaje: String, cuenta: String?) -> String {
        let ahora = Date()
        let r = state.movimiento(Aviso.leer(titulo: titulo, mensaje: mensaje), cuenta: cuenta, fecha: Day.str(ahora), hora: Day.time(ahora))
        let frase: String
        var nueva: String? = nil, tocada = state.accounts.first { $0.id == (cuenta ?? "") }?.id ?? state.plan?.spendId
        switch r {
        case .nada: frase = "Nada que apuntar"
        case .repetido: frase = "Ya estaba apuntado"
        case .duda:
            frase = "Sin entender"
            nueva = UUID().uuidString
            state.dudas.append(Duda(id: nueva!, date: Day.str(ahora), time: Day.time(ahora), text: [titulo ?? "", mensaje].filter { !$0.isEmpty }.joined(separator: ". "), amount: Aviso.leer(titulo: titulo, mensaje: mensaje).importe))
            saveNow()
            PlanAvisos.ahora("No he podido apuntar un gasto", [titulo ?? "", mensaje].filter { !$0.isEmpty }.joined(separator: ". "), id: "aviso-duda")
        case .apuntado(var t):
            // un recibo fijo que iba a apuntarse estos días: cuenta como ese recibo y no se repite
            if t.type == .expense, let i = state.recurring.firstIndex(where: {
                $0.active && $0.type == "expense" && $0.accountId == t.accountId && abs($0.amount - t.amount) < 0.005
                    && $0.next >= Day.add(t.date, days: -4) && $0.next <= Day.add(t.date, days: 4) }) {
                t.recurringId = state.recurring[i].id
                t.categoryId = state.recurring[i].categoryId ?? t.categoryId
                state.recurring[i].next = nextDate(state.recurring[i], after: state.recurring[i].next)
                if let u = state.recurring[i].until, state.recurring[i].next > u { state.recurring[i].active = false }
            }
            if let c = state.cobro(t) { t = c.tx; state.debts.append(c.pago) }
            save(t)
            tocada = t.type == .transfer ? t.toAccountId : t.accountId
            saveNow()
            frase = resumen(t)
            if PlanAvisos.cadaGasto {
                let partes = frase.components(separatedBy: ". ")
                PlanAvisos.ahora(partes[0], ([state.categories.first { $0.id == t.categoryId }?.name ?? (t.type == .transfer ? "Entre tus cuentas" : "Sin categoría")] + partes.dropFirst()).joined(separator: ". "), id: "aviso-gasto")
            }
        }
        if r != .nada, let s = Aviso.saldo(mensaje), let c = tocada {
            let l = dudasTras(s, cuenta: c, fecha: Day.str(ahora), hora: Day.time(ahora), nueva: nueva)
            if l != state.dudas { state.dudas = l; saveNow() }
        }
        AvisosVistos.lista.insert(AvisoVisto(texto: [titulo ?? "", mensaje].filter { !$0.isEmpty }.joined(separator: "\n"), fecha: ahora, resultado: frase), at: 0)
        return frase
    }

    private func resumen(_ t: Tx) -> String {
        switch t.type {
        case .transfer:
            if let s = state.saving(), s.short > 0.5, t.accountId == state.plan?.saveId { return "Has sacado \(Money.eur(t.amount)) del ahorro. Quedan \(Money.eur(s.kept)) de \(Money.eur(s.target))" }
            return "Traspaso de \(Money.eur(t.amount))"
        default:
            var f = "\(t.title): \(Money.eur(t.amount))"
            if let w = state.week(of: t.date), let p = state.plan, state.weekly(t, p) != 0 {
                f += w.left >= 0 ? ". Te quedan \(Money.eur(w.left)) esta semana" : ". Te has pasado \(Money.eur(-w.left)) esta semana"
            }
            return f
        }
    }
}

struct PendingTx: Codable { var amount: Double; var merchant: String; var card: String; var date: Date }

/// buzón de gastos que llegan desde Atajos
enum AutoInbox {
    static var url: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("inbox.json")
    }
    static func read() -> [PendingTx] { (try? JSONDecoder().decode([PendingTx].self, from: Data(contentsOf: url))) ?? [] }
    static func add(_ p: PendingTx) {
        var l = read(); l.append(p)
        if let d = try? JSONEncoder().encode(l) { try? d.write(to: url, options: .atomic) }
    }
    static func take() -> [PendingTx] {
        let l = read()
        if !l.isEmpty { try? FileManager.default.removeItem(at: url) }
        return l
    }
    /// «12,50 €», «€12.50», «1.234,56» → número
    static func parse(_ s: String) -> Double? {
        var t = s.filter { "0123456789,.".contains($0) }
        guard !t.isEmpty else { return nil }
        if let lastSep = t.lastIndex(where: { $0 == "," || $0 == "." }) {
            let decimals = t[t.index(after: lastSep)...]
            if decimals.count <= 2 {
                let intPart = t[..<lastSep].filter { $0.isNumber }
                t = intPart + "." + decimals
            } else { t = t.filter { $0.isNumber } }
        }
        return Double(t)
    }
}
