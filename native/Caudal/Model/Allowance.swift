import Foundation

// MARK: - Disponible hoy

struct Allowance {
    var left: Double
    var perDay: Double
    var daysLeft: Int
    var upcoming: Double
    var fromBudget: Bool
    /// presupuesto o ingresos del mes (0: aún no se puede calcular)
    var base: Double
    /// sale del tope semanal del plan de ahorro
    var weekly = false
}

extension Store {
    /// presupuesto del mes − lo gastado en las categorías con presupuesto − sus cargos pendientes, repartido entre los días que quedan.
    /// Sin presupuestos: lo ingresado − todo lo gastado − los cargos pendientes.
    func allowance(today: String = Day.today) -> Allowance {
        if let p = state.plan, today >= p.start, let w = state.week(of: today, today: today) {
            return Allowance(left: w.left, perDay: w.perDay, daysLeft: w.daysLeft, upcoming: 0, fromBudget: true, base: w.budget, weekly: true)
        }
        let r = periodRange(periodStart(for: today))
        let budgeted = state.categories.filter { $0.kind == .expense && $0.budget > 0 }
        let budget = budgeted.reduce(0) { $0 + $1.budget }
        let ids = Set(budgeted.map(\.id))
        let counts: (String?) -> Bool = { budget <= 0 || ids.contains($0 ?? "") }
        let spent = txs(in: r).filter { $0.type == .expense && !$0.excluded && counts($0.categoryId) }.reduce(0) { $0 + $1.amount }
        let toEnd = Day.cal.dateComponents([.day], from: Day.date(today), to: Day.date(r.upperBound)).day ?? 0
        let up = upcoming(days: toEnd).filter { $0.date <= r.upperBound && $0.r.type == "expense" && counts($0.r.categoryId) }.reduce(0) { $0 + $1.r.amount }
        let base = budget > 0 ? budget : earned(in: r)
        let left = base - spent - up
        let days = max(1, toEnd + 1)
        return Allowance(left: left, perDay: left > 0 ? left / Double(days) : 0, daysLeft: days, upcoming: up, fromBudget: budget > 0, base: base)
    }
}
