import SwiftUI
import UniformTypeIdentifiers

// MARK: - Inicio

struct Inicio: View {
    @Environment(Casa.self) private var casa
    @State private var ve: Titulo?; @State private var toca: Int?; @Namespace private var ns
    private var saludo: String {
        let h = Calendar.current.component(.hour, from: Date()), s = h < 6 || h >= 21 ? "Buenas noches" : h < 14 ? "Buenos días" : "Buenas tardes"
        return casa.quien.isEmpty ? s : s + ", " + casa.quien.prefix(1).uppercased() + casa.quien.dropFirst()
    }
    var body: some View {
        Pantalla(titulo: saludo) {
            portada.entra(0)
            InvitaAvisos()
            if !casa.peticiones.isEmpty { Bloque(cab: Cabecera("Por aprobar")) { Filas(casa.peticiones, id: \.id) { Peticiones(p: $0) } } }
            tarjetas.entra(1)
            if !casa.viendo.isEmpty {
                Bloque(cab: Cabecera("Viendo ahora")) { Filas(casa.viendo, id: \.id) { x in
                    HStack(spacing: 14) { Redondo(icono: x.pausa == true ? "pause.fill" : "play.fill")
                        VStack(alignment: .leading, spacing: 2) { Text(x.que).font(.headline).lineLimit(1); Text(Txt.junta(x.quien, x.donde, x.pausa == true ? "en pausa" : nil, x.convierte == true ? "convirtiendo" : nil)).font(.subheadline).foregroundStyle(.secondary).lineLimit(1); Barra(p: x.p).padding(.top, 4) } }
                } }
            }
            if let d = casa.descargas, !d.lista.isEmpty { Bloque(cab: Cabecera("Bajando", "Ver todo") { casa.tab = .descargas }) { Filas(Array(d.lista.prefix(3)), id: \.id) { FilaDescarga(t: $0) } }.entra(2) }
            if let n = casa.nuevo, !n.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Cabecera("Recién llegado", "Actualizar") { Task { await casa.orden("escanear") } }
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: 12) { ForEach(n, id: \.clave) { x in Button { Toque.suave(); ve = x } label: { Cartel(x: x, sub: sub(x), ns: ns).frame(width: 114) }.buttonStyle(Hunde()).scrollTransition(axis: .horizontal) { c, f in c.scaleEffect(f.isIdentity ? 1 : 0.92).opacity(f.isIdentity ? 1 : 0.65) } } }.padding(.horizontal, 16).scrollTargetLayout()
                    }.padding(.horizontal, -16).scrollTargetBehavior(.viewAligned)
                }.entra(3)
            }
        }.sheet(item: $ve) { HojaFicha(x: $0).crece($0.clave, ns) }.animation(.smooth, value: casa.peticiones.count).animation(.smooth, value: casa.viendo.count)
    }
    private func sub(_ x: Titulo) -> String { let p = (x.sub ?? "").components(separatedBy: " · "); return x.sub == "Peli" ? x.ano ?? "" : p.count > 1 ? "\(p.count) temporadas" : x.sub ?? "" }
    private var portada: some View {
        let p = casa.problemas
        return VStack(alignment: .leading, spacing: 4) {
            Text("Servidor").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            Text(p.isEmpty ? (casa.vivo == nil ? "Conectando…" : "Todo bien") : Txt.cuantos(p.count, "aviso", "avisos")).font(.system(size: 40, weight: .heavy, design: .rounded)).minimumScaleFactor(0.7).lineLimit(1).contentTransition(.opacity)
            if p.isEmpty { HStack(spacing: 6) { Image(systemName: "checkmark.circle").foregroundStyle(Color.bien); Text("Procesador al \(casa.vivo?.cpu ?? 0) %, a \(casa.vivo?.cpu_c ?? 0) °C").foregroundStyle(.secondary).monospacedDigit().contentTransition(.numericText()).animation(.smooth, value: casa.vivo?.cpu) }.font(.subheadline.weight(.medium)).opacity(casa.vivo == nil ? 0 : 1) }
            else { ForEach(p.indices, id: \.self) { i in Button { casa.tab = p[i].1 } label: { Label(p[i].0, systemImage: "exclamationmark.triangle").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ojo).multilineTextAlignment(.leading) }.buttonStyle(Toca()) } }
            let dia = casa.sistema?.dia ?? []
            GraficaViva(v: dia, toca: $toca).frame(height: 112).padding(.top, 10).accessibilityLabel("Temperatura del procesador en las últimas 24 horas")
            Group {
                if let i = toca, dia.indices.contains(i) { HStack { Text("\(Int(dia[i].rounded())) °C").fontWeight(.bold).foregroundStyle(Color.acento).contentTransition(.numericText()); Text(horas(i, dia.count)).foregroundStyle(.secondary); Spacer() } }
                else { HStack { Text("Temperatura, hace 24 h"); Spacer(); Text("ahora") }.foregroundStyle(.tertiary) }
            }.font(.caption).monospacedDigit().frame(height: 16).padding(.bottom, 12)
            let v = casa.vivo, baja = (v?.baja ?? 0) > 300_000 || (v?.baja ?? 0) > (v?.sube ?? 0)
            Datos(l: [Dato(t: "Disco libre", v: casa.espacio.map { Txt.gb($0.libre) } ?? "—"), Dato(t: "Memoria", v: v.map { "\($0.ram) %" } ?? "—"), Dato(t: baja ? "Baja" : "Sube", v: v.map { Txt.vel(baja ? $0.baja : $0.sube) } ?? "—")])
        }.tarjeta()
    }
    private func horas(_ i: Int, _ n: Int) -> String { let h = 24 * Double(n - 1 - i) / Double(max(1, n - 1)); return h < 0.6 ? "ahora" : "hace \(Int(h.rounded())) h" }
    private var tarjetas: some View {
        let g = casa.guardados, limpia = (g ?? []).filter(\.limpiar).reduce(0) { $0 + $1.gb }, n = casa.descargas?.lista.count
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
            tj(.azul, "plus.circle", "Pedir", "Pelis y series") { casa.tab = .pedir }
            tj(.rosa, "arrow.down.to.line", "Descargas", n.map { $0 == 0 ? "Ninguna" : "\($0) en marcha" } ?? "…") { casa.tab = .descargas }
            tj(.verde, "film.stack", "Biblioteca", g.map { "\($0.filter { $0.gb > 0 }.count) títulos" } ?? "…") { casa.orden = "gb"; casa.tab = .biblioteca }
            tj(.arena, "sparkles", "Para limpiar", g == nil ? "…" : Txt.gb(limpia)) { casa.orden = "limpiar"; casa.tab = .biblioteca }
        }
    }
    private func tj(_ c: Color, _ i: String, _ n: String, _ v: String, _ f: @escaping () -> Void) -> some View {
        Button { Toque.suave(); f() } label: {
            VStack(alignment: .leading, spacing: 1) {
                HStack { Image(systemName: i).font(.system(size: 22, weight: .semibold)); Spacer(); Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).opacity(0.5) }
                Spacer(); Text(n).font(.subheadline.weight(.semibold)).opacity(0.8); Text(v).font(.title3.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText()).animation(.smooth, value: v)
            }.foregroundStyle(Color.black.opacity(0.82)).padding(16).frame(height: 118).background(c, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }.buttonStyle(Hunde())
    }
}
struct Peticiones: View {
    @Environment(Casa.self) private var casa
    var p: Peticion; @State private var no = false
    var body: some View {
        HStack(spacing: 12) {
            Mini(ruta: Foto.tmdb(p.cartel, "w154"), t: p.titulo ?? "?")
            VStack(alignment: .leading, spacing: 2) { Text(p.titulo ?? "Sin título").font(.headline).lineLimit(2); Text(Txt.junta(p.quien, p.tipo == "tv" ? "temporada " + p.temporadas.map(String.init).joined(separator: ", ") : "peli", Dia.hace(p.fecha))).font(.subheadline).foregroundStyle(.secondary).lineLimit(1) }.frame(maxWidth: .infinity, alignment: .leading)
            Button { no = true } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).frame(width: 38, height: 38).background(Color.primary.opacity(0.12), in: Circle()) }.buttonStyle(Toca()).accessibilityLabel("Rechazar")
            Espera { await casa.orden("aprobar", ["id": p.id]) } label: { Text("Aprobar") }.buttonStyle(Pildora())
        }.confirmationDialog("¿Rechazar \(p.titulo ?? "la petición")?", isPresented: $no, titleVisibility: .visible) { Button("Rechazar", role: .destructive) { Task { await casa.orden("rechazar", ["id": p.id]) } } }
    }
}

// MARK: - Descargas

struct FilaDescarga: View {
    @Environment(Casa.self) private var casa
    var t: Descarga; @State private var meter = false
    var body: some View {
        let parada = t.e == "pausa", mal = t.e == "ayuda" || t.e == "nadie"
        HStack(spacing: 14) {
            Mini(ruta: Foto.tmdb(t.cartel, "w154"), t: t.n)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.n).font(.headline).lineLimit(1)
                Text(Txt.junta(t.sub, t.gb > 0 ? Txt.gb(t.gb) : nil)).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                Text("\(Int(t.p * 100)) % · " + (t.motivo.map { "Ha bajado, pero " + $0 } ?? Txt.estado(t.e) ?? Txt.junta(Txt.vel(t.v), Txt.eta(t.eta).map { "faltan " + $0 }))).font(.subheadline).monospacedDigit().contentTransition(.numericText()).animation(.smooth, value: t.p).foregroundStyle(mal ? Color.ojo : Color.secondary).lineLimit(2)
                Barra(p: t.p).padding(.top, 4)
            }
            if t.motivo != nil { Button("Meter") { meter = true }.buttonStyle(Pildora(llena: false)) }
            else if t.e != "entrando" && t.e != "ayuda" {
                Espera { await casa.orden(parada ? "seguir_uno" : "pausar_uno", ["k": t.k]) } label: { Image(systemName: parada ? "play.fill" : "pause.fill").contentTransition(.symbolEffect(.replace)).font(.system(size: 15)).frame(width: 40, height: 40).background(Color.primary.opacity(0.12), in: Circle()) }.buttonStyle(Toca()).accessibilityLabel((parada ? "Seguir " : "Pausar ") + t.n)
            }
        }.alert("¿Meterla igual?", isPresented: $meter) { Button("Meterla") { Task { await casa.orden("meter", ["h": t.h ?? ""]) } }; Button("Cancelar", role: .cancel) {} } message: { Text("\(t.n) ha bajado, pero \(t.motivo ?? "").") }
    }
}
struct Bajando: View {
    @Environment(Casa.self) private var casa
    @State private var ve: Atascada?; @Namespace private var ns
    var body: some View {
        Pantalla(titulo: "Descargas") {
            if let d = casa.descargas {
                Bloque(cab: d.lista.isEmpty ? Cabecera("Bajando ahora") : Cabecera("Bajando ahora", d.pausado ? "Seguir todo" : "Pausar todo") { Task { await casa.orden(d.pausado ? "reanudar" : "pausar") } }) {
                    if d.lista.isEmpty { Vacio("No se está bajando nada.") } else { Filas(d.lista, id: \.id) { FilaDescarga(t: $0) } }
                }.entra(0)
            } else { Hueso(n: 2) }
            if let a = casa.atascadas?.filter({ !$0.bajando }) {
                Bloque(cab: Cabecera("Por llegar"), pie: "Cada noche se vuelve a buscar en castellano.") {
                    if a.isEmpty { Vacio("Todo lo pedido está o viene de camino.") }
                    else { Filas(a, id: \.clave) { x in
                        Button { Toque.suave(); ve = x } label: {
                            HStack(spacing: 14) { Mini(ruta: "/api/cartel?app=\(x.app)&id=\(x.id)", t: x.titulo)
                                VStack(alignment: .leading, spacing: 2) { Text(x.titulo).font(.headline).lineLimit(1); Text(Txt.junta(String(x.ano), x.falta)).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                                    Text(x.opciones.isEmpty ? (x.mirado == nil ? "Sin mirar" : "Nada en castellano") : Txt.cuantos(x.opciones.count, "opción encontrada", "opciones encontradas")).font(.subheadline).foregroundStyle(x.opciones.isEmpty ? Color.secondary : Color.bien) }
                                Spacer(minLength: 0); Chevron() }.contentShape(Rectangle())
                        }.buttonStyle(Toca()).origen(x.clave, ns, 12)
                    } }
                }.entra(1)
            } else { Hueso() }
        }.sheet(item: $ve) { HojaAtascada(x: $0).crece($0.clave, ns) }
    }
}

// MARK: - Pedir

struct Pedir: View {
    @Environment(Casa.self) private var casa
    @State private var q = ""; @State private var res: [Titulo]?; @State private var va = false; @State private var fallo: String?; @State private var tarea: Task<Void, Never>?
    @State private var que = "moda"; @State private var ve: Titulo?; @State private var archivo = false; @Namespace private var ns
    var body: some View {
        Pantalla(titulo: "Pedir") {
            Buscador(pista: "Pelis y series", t: $q) { busca(ya: true) }.onChange(of: q) { _, _ in busca() }
            if !va && res == nil && fallo == nil { Filas([0], id: \.self) { _ in atajo("doc.badge.arrow.up", "Subir un .torrent", "Para TorrentLand y similares") { archivo = true } } }
            if va && res == nil { Hueso(n: 5) }
            else if let fallo { Text(fallo).foregroundStyle(Color.mal) }
            else if let res {
                if res.isEmpty { Vacio("No sale nada con ese nombre.") }
                else { Filas(res, id: \.clave) { x in
                    Button { Toque.suave(); ve = x } label: {
                        HStack(spacing: 14) { Mini(ruta: Foto.tmdb(x.cartel, "w154"), t: x.titulo)
                            VStack(alignment: .leading, spacing: 2) { Text(x.titulo).font(.headline).lineLimit(2); Text(Txt.junta(x.ano, x.tipo == "tv" ? "serie" : "peli")).font(.subheadline).foregroundStyle(.secondary)
                                if let e = HojaFicha.estados[x.estado ?? 0] { Text(e).font(.subheadline.weight(.semibold)).foregroundStyle(x.estado == 5 ? Color.bien : Color.ojo) } }
                            Spacer(minLength: 0); Chevron() }.contentShape(Rectangle())
                    }.buttonStyle(Toca()).origen(x.clave, ns, 12)
                } }
            } else {
                VStack(spacing: 16) {
                    Fichas(l: [("moda", "De moda"), ("pelis", "Pelis"), ("series", "Series")], v: $que)
                    if let i = casa.ideas {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 12, alignment: .top)], spacing: 18) {
                            ForEach(que == "moda" ? i.moda : que == "pelis" ? i.pelis : i.series, id: \.clave) { x in Button { Toque.suave(); ve = x } label: { Cartel(x: x, sub: Txt.junta(x.ano, que == "moda" ? (x.tipo == "tv" ? "serie" : "peli") : nil), ns: ns) }.buttonStyle(Hunde()).transition(.opacity.combined(with: .scale(scale: 0.94))) }
                        }.id(que).transition(.opacity)
                    } else { HuesoCarteles() }
                }.entra(0)
            }
            Filas([0], id: \.self) { _ in atajo("square.grid.2x2", "Ver más en Jellyseerr", "Estrenos, géneros y plataformas") { casa.web = Web(puerto: 5055) } }
        }
        .sheet(item: $ve) { HojaFicha(x: $0).crece($0.clave, ns) }
        .fileImporter(isPresented: $archivo, allowedContentTypes: [UTType(importedAs: "org.bittorrent.torrent"), .data]) { r in if case .success(let u) = r { Task { await casa.recibe(u) } } }
    }
    private func atajo(_ i: String, _ t: String, _ s: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            HStack(spacing: 14) { Redondo(icono: i); VStack(alignment: .leading, spacing: 2) { Text(t).font(.headline); Text(s).font(.subheadline).foregroundStyle(.secondary).lineLimit(1) }; Spacer(minLength: 0); Chevron() }.contentShape(Rectangle())
        }.buttonStyle(Toca())
    }
    /// busca sola al parar de escribir un instante; lo que hubiera a medias se descarta y lo encontrado sigue a la vista hasta que llega lo nuevo
    private func busca(ya: Bool = false) {
        tarea?.cancel()
        let t = q.trimmingCharacters(in: .whitespaces)
        guard t.count > (ya ? 0 : 1) else { va = false; fallo = nil; if t.isEmpty { res = nil }; return }
        va = true
        tarea = Task {
            if !ya { try? await Task.sleep(for: .milliseconds(300)) }
            guard !Task.isCancelled else { return }
            do {
                let l: [Titulo] = Casa.demo ? casa.ideas?.moda ?? [] : try await casa.pide("/api/buscar?q=" + (t.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""))
                guard !Task.isCancelled else { return }
                withAnimation(.smooth(duration: 0.2)) { res = l; fallo = nil }
            } catch { guard !Task.isCancelled else { return }; res = nil; fallo = error.localizedDescription }
            va = false
        }
    }
}

// MARK: - Biblioteca

struct Biblioteca: View {
    @Environment(Casa.self) private var casa
    @State private var q = ""; @State private var ve: Guardado?; @State private var lleno = 0.0; @Namespace private var ns
    private static let col: [Color] = [.azul, .rosa, .verde, .arena]
    private var l: [Guardado] {
        let n = q.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil), t = (casa.guardados ?? []).filter { n.isEmpty || $0.titulo.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).contains(n) }
        switch casa.orden {
        case "limpiar": return t.filter(\.limpiar)
        case "falta": return t.filter { $0.gb == 0 }
        case "az": return t.sorted { $0.titulo.localizedCaseInsensitiveCompare($1.titulo) == .orderedAscending }
        case "alta": return t.sorted { $0.alta > $1.alta }
        default: return t
        }
    }
    var body: some View {
        Pantalla(titulo: "Biblioteca") {
            if let r = casa.reparto { reparto(r).entra(0) }
            VStack(alignment: .leading, spacing: 14) {
                Buscador(pista: "Buscar en la biblioteca", t: $q)
                Fichas(l: [("gb", "Lo que más ocupa"), ("limpiar", "Para limpiar"), ("alta", "Lo último"), ("az", "De la A a la Z"), ("falta", "Sin descargar")], v: Binding(get: { casa.orden }, set: { casa.orden = $0 }))
                if casa.guardados == nil { Hueso(n: 5) }
                else {
                    let l = l, t = l.reduce(0) { $0 + $1.gb }
                    Text(casa.orden == "limpiar" ? "\(Txt.cuantos(l.count, "título", "títulos")) que nadie ha puesto en 3 meses. Suman \(Txt.gb(t))." : "\(Txt.cuantos(l.count, "título", "títulos")), \(Txt.gb(t))").font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4)
                    if l.isEmpty { Vacio("No hay nada así.") }
                    else { Filas(l, id: \.clave) { x in
                        Button { Toque.suave(); ve = x } label: {
                            HStack(spacing: 14) { Mini(ruta: x.app == "carpeta" ? nil : "/api/cartel?app=\(x.app)&id=\(x.id)", t: x.titulo)
                                VStack(alignment: .leading, spacing: 2) { Text(x.titulo).font(.headline).lineLimit(1); Text(Txt.junta(x.ano, x.calidad)).font(.subheadline).foregroundStyle(.secondary).lineLimit(1); if x.gb > 0 { Text(x.visto).font(.subheadline).foregroundStyle(.secondary) } }
                                Spacer(minLength: 4); if x.gb > 0 { Text(Txt.gb(x.gb)).font(.headline).monospacedDigit() }; Chevron() }.contentShape(Rectangle())
                        }.buttonStyle(Toca()).origen(x.clave, ns, 12)
                    } }
                }
            }.entra(1)
        }.sheet(item: $ve) { HojaGuardado(x: $0).crece($0.clave, ns) }
    }
    private func reparto(_ r: Reparto) -> some View {
        let tot = r.partes.reduce(r.libre) { $0 + $1.gb }
        var a = 0.0
        let tramos: [(Double, Double, Color)] = r.partes.enumerated().map { i, p in let x = a / tot; a += p.gb; return (x, max(x + 0.004, a / tot - 0.006), Biblioteca.col[i % 4]) }
        return HStack(spacing: 22) {
            ZStack {
                Circle().stroke(Color.primary.opacity(0.13), lineWidth: 17)
                ForEach(tramos.indices, id: \.self) { i in Circle().trim(from: tramos[i].0 * lleno, to: tramos[i].1 * lleno).stroke(tramos[i].2, lineWidth: 17).rotationEffect(.degrees(-90)) }
                VStack(spacing: 0) { Text(Txt.gb(r.libre)).font(.title3.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText()); Text("libres").font(.caption).foregroundStyle(.secondary) }.padding(20)
            }.padding(9).frame(width: 140, height: 140).onAppear { withAnimation(.spring(duration: 1.1, bounce: 0.12).delay(0.15)) { lleno = 1 } }
            VStack(spacing: 9) { ForEach(Array(r.partes.enumerated()), id: \.offset) { i, p in HStack(spacing: 8) { Circle().fill(Biblioteca.col[i % 4]).frame(width: 10, height: 10); Text(p.n).lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 2); Text(Txt.gb(p.gb)).fontWeight(.bold).monospacedDigit().lineLimit(1) }.font(.subheadline) } }
        }.tarjeta()
    }
}
