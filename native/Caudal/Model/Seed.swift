import Foundation

/// Datos de partida: categorías por defecto.
enum Seed {
    static let version = 1

    static func categories() -> [Category] {
        let e: [(String, String, String, String)] = [
            ("c_super", "Supermercado", "🛒", "mercadona, lidl, carrefour, dia, alcampo, aldi, eroski, ahorramas, hipercor, consum, alimentacion, mini super"),
            ("c_rest", "Restaurantes", "🍽️", "restaurante, taberna, bar, sushi, glovo, just eat, uber eats, burger king, mcdonald, telepizza, kfc"),
            ("c_snack", "Cafés y snacks", "☕", "arbitrade, alliance vending, vending, starbucks, cafeteria"),
            ("c_transp", "Transporte", "🚇", "metro, renfe, emt, crtm, cabify, uber, bolt, blablacar, alsa"),
            ("c_coche", "Coche y gasolina", "⛽", "easypark, e. s, e.s, estacion de servicio, repsol, cepsa, moeve, galp, shell, gasolinera, parking, itv, peaje"),
            ("c_casa", "Vivienda", "🏠", "alquiler, hipoteca, comunidad, ibi"),
            ("c_fact", "Facturas", "💡", "iberdrola, endesa, naturgy, movistar, vodafone, orange, digi, pepephone"),
            ("c_subs", "Suscripciones", "📺", "netflix, spotify, hbo, disney, amazon prime, youtube premium, icloud, chatgpt"),
            ("c_ocio", "Ocio", "🎮", "steam, playstation, nintendo, cine, groupon, parque, snzy, entradas"),
            ("c_compras", "Compras", "🛍️", "amazon, aliexpress, shein, temu, zara, primark, toys r us, decathlon, mediamarkt, ikea"),
            ("c_tabaco", "Tabaco", "🚬", "estanco"),
            ("c_salud", "Salud", "💊", "farmacia, dentista, clinica, optica"),
            ("c_deporte", "Deporte", "🏋️", "vivagym, gimnasio, basic-fit, altafit"),
            ("c_amigos", "Amigos", "👥", ""),
            ("c_pareja", "Pareja", "❤️", ""),
            ("c_regalos", "Regalos", "🎁", ""),
            ("c_viajes", "Viajes", "✈️", "booking, airbnb, ryanair, iberia, vueling, hotel"),
            ("c_formacion", "Formación", "📚", "udemy, coursera, libreria"),
            ("c_comisiones", "Comisiones", "🏦", "comision, comisión, mantenimiento cuenta"),
            ("c_otros", "Otros gastos", "📦", ""),
        ]
        let i: [(String, String, String, String)] = [
            ("i_nomina", "Nómina", "💼", "nomina, nómina, salario"),
            ("i_bizum", "Bizum recibido", "📲", "bizum de"),
            ("i_reemb", "Reembolsos", "↩️", "refund, reembolso, devolucion"),
            ("i_familia", "Familia", "👨‍👩‍👦", ""),
            ("i_pareja", "Pareja", "❤️", ""),
            ("i_int", "Intereses y dividendos", "📈", "intereses, dividendo"),
            ("i_ventas", "Ventas", "🏷️", "wallapop, vinted"),
            ("i_otros", "Otros ingresos", "➕", ""),
        ]
        var out: [Category] = []
        for (n, c) in e.enumerated() { out.append(Category(id: c.0, kind: .expense, name: c.1, icon: c.2, color: palette[n % palette.count], keywords: c.3)) }
        for (n, c) in i.enumerated() { out.append(Category(id: c.0, kind: .income, name: c.1, icon: c.2, color: palette[(n + 2) % palette.count], keywords: c.3)) }
        return out
    }

    /// datos de partida: sin movimientos, con las categorías por defecto y dos cuentas para empezar
    static func inicial() -> AppState {
        var s = AppState()
        s.seed = version
        s.categories = categories()
        s.accounts = [
            Account(name: "Banco", type: .corriente, initial: 0, color: "#8fb4ff", icon: "🏦", order: 0),
            Account(name: "Efectivo", type: .efectivo, initial: 0, color: "#6fd49b", icon: "💶", order: 1),
        ]
        return s
    }
}
