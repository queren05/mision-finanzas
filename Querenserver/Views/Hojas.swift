import SwiftUI

/// hoja con foto arriba, titulo encima y lo que haga falta debajo
struct Hoja<C: View>: View {
    @Environment(\.dismiss) private var cierra
    var fondo: String? = nil; var titulo: String; var sub: String = ""; @ViewBuilder var c: () -> C
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let fondo {
                    Color.clear.aspectRatio(16 / 9, contentMode: .fit).overlay { Foto(ruta: Foto.tmdb(fondo, "w780")) }.clipped()
                        .mask(LinearGradient(stops: [.init(color: .black, location: 0.55), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom)).padding(.horizontal, -20).padding(.bottom, -58)
                } else { Color.clear.frame(height: 14) }
                VStack(alignment: .leading, spacing: 5) { Text(titulo).font(.title.weight(.heavy)); if !sub.isEmpty { Text(sub).font(.subheadline).foregroundStyle(.secondary) } }.padding(.trailing, fondo == nil ? 44 : 0)
                c()
            }.padding(.horizontal, 20).padding(.bottom, 28)
        }
        .scrollIndicators(.hidden).background(Color.black).overlay(alignment: .topTrailing) { Button { cierra() } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).frame(width: 38, height: 38).cristal(Circle()) }.buttonStyle(Toca()).padding(14).accessibilityLabel("Cerrar") }
        .presentationDragIndicator(.visible).presentationCornerRadius(30).presentationBackground(.black).fontDesign(.rounded).tint(Color.acento)
    }
}

struct HojaFicha: View {
    static let estados = [2: "Ya está pedida", 3: "Está en camino", 4: "La tienes a medias", 5: "Ya la tienes"]
    @Environment(Casa.self) private var casa
    @Environment(\.dismiss) private var cierra
    @Environment(\.openURL) private var abre
    var x: Titulo
    @State private var f: Ficha?; @State private var temps: [Temporada]?; @State private var si: Set<Int> = []; @State private var fallo: String?; @State private var perfil = 4
    var body: some View {
        let e = f?.estado ?? 0
        Hoja(fondo: f?.fondo, titulo: f?.titulo ?? x.titulo, sub: f.map { Txt.junta($0.ano, ($0.min ?? 0) > 0 ? "\($0.min!) min" : nil, ($0.temporadas ?? 0) > 0 ? Txt.cuantos($0.temporadas!, "temporada", "temporadas") : nil, ($0.nota ?? 0) > 0 ? Txt.num($0.nota!) + " de nota" : nil, ($0.generos ?? []).prefix(2).joined(separator: ", ")) } ?? x.ano ?? "") {
            if let t = temps { eligeTemporadas(t) }
            else if let f {
                if let s = Self.estados[e] { Text(s).font(.subheadline.weight(.bold)).foregroundStyle(e == 5 ? Color.bien : Color.ojo) }
                Text((f.sinopsis ?? "").isEmpty ? "Sin sinopsis en español." : f.sinopsis!).lineSpacing(3)
                if x.tipo == "movie" && (e < 2 || e > 5) { Calidad(tipo: "movie", v: $perfil) }
                VStack(spacing: 10) {
                    if e >= 4 { Button { abre(URL(string: "http://\(Servidor.fuera):8097")!) } label: { Label("Ver en Jellyfin", systemImage: "play.fill") }.buttonStyle(Grande()) }
                    if x.tipo == "tv" ? e != 5 : (e < 2 || e > 5) {
                        Espera { if x.tipo == "tv" { await trae() } else if await casa.orden("pedir", ["tipo": "movie", "id": x.id, "perfil": perfil]) { cierra() } } label: { Text(x.tipo == "tv" ? "Elegir temporadas" : "Pedir") }.buttonStyle(Grande(tipo: e >= 4 && e <= 5 ? 1 : 0))
                    }
                }
            } else if let fallo { Text(fallo).foregroundStyle(Color.mal) } else { VStack(alignment: .leading, spacing: 12) { ForEach(0..<4, id: \.self) { i in Capsule().frame(maxWidth: i == 3 ? 180 : .infinity).frame(height: 12) } }.foregroundStyle(Color.primary.opacity(0.13)).modifier(Brillo()).padding(.vertical, 10) }
        }.animation(.smooth(duration: 0.35), value: f == nil)
        .task {
            if Casa.demo { f = Ficha(titulo: x.titulo, ano: x.ano, sinopsis: "Una historia de ejemplo para ver cómo queda la ficha con un texto de varias líneas, como los que vienen de verdad.", nota: 7.8, generos: ["Drama", "Intriga"], min: 118, estado: 1); return }
            do { let y: Ficha = try await casa.pide("/api/ficha?tipo=\(x.tipo)&id=\(x.id)"); perfil = y.perfil ?? 4; f = y } catch is CancellationError {} catch { fallo = error.localizedDescription }
        }
    }
    private func trae() async {
        do { let t: [Temporada] = try await casa.pide("/api/temporadas?id=\(x.id)"); let l = t.filter { $0.estado < 2 }; if l.count <= 3 && (f?.estado ?? 1) < 2 { si = Set(l.map(\.n)) }; withAnimation { temps = t } } catch is CancellationError {} catch { casa.aviso = error.localizedDescription; cierra() }
    }
    @ViewBuilder private func eligeTemporadas(_ t: [Temporada]) -> some View {
        let l = t.filter { $0.estado < 2 }, est = [2: "pedida", 3: "en camino", 4: "a medias", 5: "ya está"]
        Text(l.isEmpty ? "Ya están pedidas todas las temporadas." : "¿Qué temporadas quieres?").foregroundStyle(.secondary)
        if l.count > 3 { HStack { Button("Todas") { Toque.elige(); si = Set(l.map(\.n)) }; Button("Solo la última") { Toque.elige(); si = Set(l.suffix(1).map(\.n)) } }.buttonStyle(Pildora(llena: false)) }
        Filas(t, id: \.id, sangria: 0) { x in
            Button { Toque.elige(); if si.contains(x.n) { si.remove(x.n) } else { si.insert(x.n) } } label: {
                HStack { VStack(alignment: .leading, spacing: 2) { Text("Temporada \(x.n)").font(.headline); Text(Txt.junta(x.ano, Txt.cuantos(x.caps, "capítulo", "capítulos"), est[x.estado])).font(.subheadline).foregroundStyle(.secondary) }; Spacer()
                    if x.estado < 2 { Image(systemName: si.contains(x.n) ? "checkmark.circle.fill" : "circle").contentTransition(.symbolEffect(.replace)).font(.title2).foregroundStyle(si.contains(x.n) ? Color.acento : Color.secondary) } }.contentShape(Rectangle())
            }.buttonStyle(Toca()).disabled(x.estado >= 2).accessibilityAddTraits(si.contains(x.n) ? .isSelected : [])
        }
        if !l.isEmpty { Calidad(tipo: "tv", v: $perfil) }
        if !l.isEmpty { Espera { if await casa.orden("pedir", ["tipo": "tv", "id": x.id, "temporadas": si.sorted(), "perfil": perfil]) { cierra() } } label: { Text(si.isEmpty ? "Elige alguna" : "Pedir " + Txt.cuantos(si.count, "temporada", "temporadas")).contentTransition(.numericText()).animation(.smooth, value: si.count) }.buttonStyle(Grande()).disabled(si.isEmpty) }
    }
}

struct HojaGuardado: View {
    @Environment(Casa.self) private var casa
    @Environment(\.dismiss) private var cierra
    var x: Guardado
    @State private var f: Ficha?; @State private var previa: Previa?; @State private var no: String?; @State private var sueltas = false
    var body: some View {
        Hoja(fondo: f?.fondo, titulo: f?.titulo ?? x.titulo, sub: Txt.junta(x.ano, (f?.generos ?? []).prefix(2).joined(separator: ", "))) {
            Datos(l: [Dato(t: "Ocupa", v: x.gb > 0 ? Txt.gb(x.gb) : "Nada"), Dato(t: "La ha visto", v: x.vista.isEmpty ? "Nadie" : Txt.cuantos(x.vista.count, "persona", "personas")), Dato(t: "Añadida", v: Dia.corto(x.alta))]).tarjeta()
            Text(Txt.junta(x.calidad, x.vista.sorted { $0.value > $1.value }.map { $0.key + ($0.value.isEmpty ? "" : " " + Dia.hace($0.value)) }.joined(separator: ", "))).font(.subheadline).foregroundStyle(.secondary)
            if let s = f?.sinopsis, !s.isEmpty { Text(s).lineSpacing(3) }
            if x.app == "carpeta" { Text("No la lleva Sonarr. Para borrarla, pídeselo a Claude.").font(.subheadline).foregroundStyle(Color.ojo) }
            else {
                if x.app == "sonarr" && x.gb > 0 { Button("Borrar temporadas") { Toque.suave(); sueltas = true }.buttonStyle(Grande(tipo: 1)) }
                Espera { await mira() } label: { Label(x.gb > 0 ? "Borrar del servidor" : "Dejar de buscarla", systemImage: "trash") }.buttonStyle(Grande(tipo: 2))
            }
        }
        .task { if let t = x.tmdb, !Casa.demo { f = try? await casa.pide("/api/ficha?tipo=\(x.app == "radarr" ? "movie" : "tv")&id=\(t)") } }
        .sheet(isPresented: $sueltas) { HojaSueltas(x: x) { cierra() } }
        .alert("Ahora no", isPresented: Binding(get: { no != nil }, set: { if !$0 { no = nil } })) { Button("Vale") {} } message: { Text(no ?? "") }
        .alert(previa.map { ($0.gb > 0 ? "¿Borrar " : "¿Quitar ") + $0.titulo + "?" } ?? "", isPresented: Binding(get: { previa != nil }, set: { if !$0 { previa = nil } }), presenting: previa) { p in
            Button(p.gb > 0 ? "Borrar" : "Quitar", role: .destructive) { Task { if await casa.orden("borrar", ["app": x.app, "id": x.id, "titulo": p.titulo]) { cierra() } } }
            Button("Cancelar", role: .cancel) {}
        } message: { p in Text((p.gb > 0 ? "Se borra del disco, de Jellyfin y de las peticiones. No se puede deshacer. Ganas \(Txt.gb(p.gb))." : "Deja de buscarse y se quita de las peticiones.") + (p.compartidos > 0 ? " Viene en un pack con otros títulos, así que parte del espacio no se libera." : "")) }
    }
    private func mira() async {
        do {
            let p: Previa = try await casa.pide("/api/previa?app=\(x.app)&id=\(x.id)")
            if p.bajando { no = "\(p.titulo) se está bajando. Espera a que acabe." }
            else if p.bloqueado { no = "\(p.titulo) se está compartiendo y el tracker lo exige. Podrás borrarla en \(Txt.cuantos(Int(p.faltan_dias.rounded(.up)), "día", "días"))." }
            else { previa = p }
        } catch is CancellationError {} catch { no = error.localizedDescription }
    }
}

/// borrar temporadas sueltas: lo demás de la serie se queda y lo borrado no se vuelve a bajar solo
struct HojaSueltas: View {
    @Environment(Casa.self) private var casa
    @Environment(\.dismiss) private var cierra
    var x: Guardado; var hecho: () -> Void
    @State private var l: [Guardada]?; @State private var si: Set<Int> = []; @State private var previa: Previa?; @State private var no: String?
    private var gb: Double { (l ?? []).filter { si.contains($0.n) }.reduce(0) { $0 + $1.gb } }
    private var cuales: String { let t = si.sorted().map(String.init); return si == [0] ? "los especiales" : t.count == 1 ? "la temporada " + t[0] : "las temporadas " + t.dropLast().joined(separator: ", ") + " y " + (t.last ?? "") }
    var body: some View {
        Hoja(titulo: x.titulo) {
            if let l {
                Filas(l, id: \.id, sangria: 0) { t in
                    Button { Toque.elige(); if si.contains(t.n) { si.remove(t.n) } else { si.insert(t.n) } } label: {
                        HStack { VStack(alignment: .leading, spacing: 2) { Text(t.n == 0 ? "Especiales" : "Temporada \(t.n)").font(.headline); Text(Txt.junta(Txt.cuantos(t.caps, "capítulo", "capítulos"), Txt.gb(t.gb))).font(.subheadline).foregroundStyle(.secondary) }; Spacer()
                            Image(systemName: si.contains(t.n) ? "checkmark.circle.fill" : "circle").contentTransition(.symbolEffect(.replace)).font(.title2).foregroundStyle(si.contains(t.n) ? Color.acento : Color.secondary) }.contentShape(Rectangle())
                    }.buttonStyle(Toca()).accessibilityAddTraits(si.contains(t.n) ? .isSelected : [])
                }
                Espera { await mira() } label: { Text(si.isEmpty ? "Elige alguna" : "Borrar " + Txt.cuantos(si.count, "temporada", "temporadas") + ", " + Txt.gb(gb)) }.buttonStyle(Grande(tipo: 2)).disabled(si.isEmpty)
            } else { ProgressView().frame(maxWidth: .infinity) }
        }
        .task { if Casa.demo { l = (1...11).map { Guardada(n: $0, gb: 13.4, caps: 12) }; return }
            do { l = try await casa.pide("/api/guardadas?id=\(x.id)") } catch is CancellationError {} catch { casa.aviso = error.localizedDescription; cierra() } }
        .alert("Ahora no", isPresented: Binding(get: { no != nil }, set: { if !$0 { no = nil } })) { Button("Vale") {} } message: { Text(no ?? "") }
        .alert("¿Borrar \(cuales)?", isPresented: Binding(get: { previa != nil }, set: { if !$0 { previa = nil } }), presenting: previa) { p in
            Button("Borrar", role: .destructive) { Task { if await casa.orden("borrar_temporadas", ["id": x.id, "titulo": p.titulo, "temporadas": si.sorted()]) { cierra(); hecho() } } }
            Button("Cancelar", role: .cancel) {}
        } message: { p in Text(aviso(p)) }
    }
    private func aviso(_ p: Previa) -> String {
        let m = (p.a_medias ?? [:]).sorted { $0.key < $1.key }.map { "\($0.key) va por la \($0.value) y no la ha acabado. " }.joined()
        return m + "No se puede deshacer y no se volverán a bajar solas. Ganas \(Txt.gb(p.gb))." + (p.compartidos > 0 ? " Vienen en un pack con otras, así que parte del espacio no se libera." : "")
    }
    private func mira() async {
        do {
            let p: Previa = try await casa.pide("/api/previa?app=sonarr&id=\(x.id)&t=" + si.sorted().map(String.init).joined(separator: ","))
            if p.bajando { no = "Se está bajando. Espera a que acabe." }
            else if p.bloqueado { no = "Se está compartiendo y el tracker lo exige. Podrás borrarla en \(Txt.cuantos(Int(p.faltan_dias.rounded(.up)), "día", "días"))." }
            else { previa = p }
        } catch is CancellationError {} catch { no = error.localizedDescription }
    }
}

struct HojaAtascada: View {
    @Environment(Casa.self) private var casa
    @Environment(\.dismiss) private var cierra
    var x: Atascada
    var body: some View {
        let y = casa.atascadas?.first { $0.clave == x.clave } ?? x
        Hoja(titulo: x.titulo, sub: Txt.junta(String(x.ano), y.mirado.map { "mirado el " + $0 })) {
            if y.opciones.isEmpty { Text("No he encontrado ninguna versión en castellano.").foregroundStyle(.secondary) }
            else { Filas(y.opciones, id: \.id, sangria: 0) { o in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) { Text(o.nombre).font(.subheadline.weight(.medium)); Text(Txt.junta(o.donde, Txt.gb(o.gb), Txt.cuantos(o.semillas, "semilla", "semillas"), o.castellano == "si" ? "castellano" : nil, o.nota)).font(.footnote).foregroundStyle(.secondary) }.frame(maxWidth: .infinity, alignment: .leading)
                    Espera { if await casa.orden("bajar", ["app": x.app, "id": x.id, "ref": o.ref]) { cierra() } } label: { Text("Bajar") }.buttonStyle(Pildora())
                }
            } }
            Espera { await casa.orden("repasar", ["app": x.app, "id": x.id]) } label: { Label("Buscar ahora", systemImage: "magnifyingglass") }.buttonStyle(Grande(tipo: 1))
            Text("Buscar puede tardar un minuto.").font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct EligeTitulo: View {
    @Environment(Casa.self) private var casa
    @Environment(\.dismiss) private var cierra
    var t: Subida
    @State private var q = ""; @State private var tipo = "movie"; @State private var res: [Titulo]?
    var body: some View {
        Hoja(titulo: "¿Qué es?", sub: t.nombre) {
            Text(Txt.junta(Txt.gb(t.gb), Txt.cuantos(t.videos, "vídeo", "vídeos"), t.donde)).font(.subheadline).foregroundStyle(.secondary)
            if t.ya { Text("Ya está en el servidor. Si sigues, solo se mete en la biblioteca.").font(.subheadline).foregroundStyle(Color.ojo) }
            if t.cabe || t.ya {
                Fichas(l: [("movie", "Peli"), ("tv", "Serie")], v: $tipo)
                Buscador(pista: "Título", t: $q) { Task { await busca() } }
                if let res {
                    if res.isEmpty { Text("No sale nada. Escribe el título de otra forma.").foregroundStyle(.secondary) }
                    else { Filas(Array(res.prefix(5)), id: \.clave) { x in
                        HStack(spacing: 14) { Mini(ruta: Foto.tmdb(x.cartel, "w154"), t: x.titulo)
                            VStack(alignment: .leading, spacing: 2) { Text(x.titulo).font(.headline).lineLimit(2); Text(Txt.junta(x.ano, x.estado == 5 && x.tipo == "movie" ? "ya la tienes, la cambiará" : nil)).font(.subheadline).foregroundStyle(.secondary) }.frame(maxWidth: .infinity, alignment: .leading)
                            Espera { if await casa.orden("subir", ["h": t.hash, "tipo": tipo, "id": x.id]) { cierra(); casa.tab = .descargas } } label: { Text("Es esta") }.buttonStyle(Pildora()) }
                    } }
                } else { ProgressView().frame(maxWidth: .infinity) }
            } else { Text("No cabe: ocupa \(Txt.gb(t.gb)) y quedan \(Txt.gb(t.libre)).").foregroundStyle(Color.mal) }
        }
        .onAppear { q = t.buscar; tipo = t.tipo }.task(id: tipo + q) { if res != nil { try? await Task.sleep(for: .milliseconds(300)) }; if !Task.isCancelled, !q.isEmpty || !t.buscar.isEmpty { await busca() } }
    }
    private func busca() async {
        let s = (q.isEmpty ? t.buscar : q).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        do { let l: [Titulo] = try await casa.pide("/api/buscar?q=" + s); guard !Task.isCancelled else { return }; let m = l.filter { $0.tipo == tipo }; res = m.filter { $0.ano == t.ano } + m.filter { $0.ano != t.ano } } catch { guard !Task.isCancelled else { return }; res = []; casa.aviso = error.localizedDescription }
    }
}

// MARK: - Servidor

struct Sala: View {
    @Environment(Casa.self) private var casa
    @State private var ve: Direccion?; @State private var revisa = false; @State private var sale = false; @State private var apaga: Grupo?; @State private var iconos = false; @Namespace private var ns
    var body: some View {
        Pantalla(titulo: "Servidor") {
            Button { Toque.suave(); revisa = true } label: { HStack(spacing: 14) { Redondo(icono: "checklist", color: .acento); VStack(alignment: .leading, spacing: 2) { Text("Revisar todo").font(.headline); Text("Servicios, internet, discos y copias").font(.subheadline).foregroundStyle(.secondary) }; Spacer(minLength: 0); Chevron() }.contentShape(Rectangle()).tarjeta(14) }.buttonStyle(Hunde(escala: 0.98)).origen("revisa", ns, 22).entra(0)
            if let d = casa.direcciones {
                Bloque(cab: Cabecera("Servicios"), pie: "Las direcciones de fuera necesitan Tailscale encendido.") { Filas(d.lista, id: \.id) { x in
                    let s = casa.servicios?.lista.first { $0.n == x.n }
                    Button { Toque.suave(); ve = x } label: {
                        HStack(spacing: 14) { Logo(n: x.n)
                            VStack(alignment: .leading, spacing: 1) { Text(x.n).font(.headline); Group { Text("Casa \(d.lan):\(String(x.p))"); Text("Fuera \(d.fuera):\(String(x.p))") }.font(.footnote).foregroundStyle(.secondary).monospacedDigit() }
                            Spacer(minLength: 0); Circle().fill(s?.bien == false ? Color.mal : Color.bien).frame(width: 9, height: 9).accessibilityLabel(s?.bien == false ? "parado" : "funciona"); Chevron() }.contentShape(Rectangle())
                    }.buttonStyle(Toca())
                } }.entra(1)
            } else { Hueso(n: 6) }
            if let g = casa.servicios?.grupos {
                Bloque(cab: Cabecera("Encender y apagar")) { Filas(g, id: \.id) { x in
                    HStack(spacing: 14) { Logo(n: x.n, apagado: !x.si); VStack(alignment: .leading, spacing: 2) { Text(x.n).font(.headline); Text(x.q).font(.subheadline).foregroundStyle(.secondary).lineLimit(1) }
                        Spacer(minLength: 0); Toggle(x.n, isOn: Binding(get: { x.si }, set: { v in if v { Task { casa.aviso = "Encendiendo \(x.n)…"; await casa.orden("encender", ["id": x.id]) } } else { apaga = x } })).labelsHidden().tint(.green) }
                } }
            }
            if let c = casa.claude {
                Bloque(cab: Cabecera("Conversaciones de Claude", "Reconectar") { casa.aviso = "Revisando…"; Task { await casa.orden("claude") } },
                       pie: c.viejo ? "La revisión automática no ha corrido en los últimos 20 minutos." : "Se revisan solas cada 5 minutos." + (c.login.map { $0 < 0 ? " El login ha caducado: abre claude en el servidor y escribe /login." : " Tendrás que renovar el login en \(Int($0)) días." } ?? "")) {
                    Filas(c.lista, id: \.id, sangria: 0) { x in
                        let bien = ["lista", "trabajando"].contains(x.estado)
                        HStack(spacing: 13) { Circle().fill(bien ? Color.bien : x.estado.hasSuffix("ndo") ? Color.ojo : Color.mal).frame(width: 9, height: 9); Text(x.n).font(.headline); Spacer(); Text(["lista": "Conectada", "trabajando": "Trabajando", "desconectada": "Desconectada", "reconectando": "Reconectando", "levantando": "Arrancando", "parada": "Parada"][x.estado] ?? x.estado).font(.subheadline).foregroundStyle(.secondary) }.padding(.vertical, 4)
                    }
                }
            }
            AjusteAvisos().entra(3)
            if let t = casa.trackers {
                Bloque(cab: Cabecera("Ratio"), pie: "Lo que puedes bajar cambia según subes y bajas. Se actualiza cada 10 minutos.") { Filas(t, id: \.id, sangria: 0) { x in FilaRatio(x: x) } }
            }
            Button { Toque.suave(); iconos = true } label: { HStack(spacing: 14) { Image("logo-" + Iconos.actual).resizable().frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 10.5, style: .continuous)); VStack(alignment: .leading, spacing: 2) { Text("Icono de la app").font(.headline); Text("12 versiones").font(.subheadline).foregroundStyle(.secondary) }; Spacer(minLength: 0); Chevron() }.contentShape(Rectangle()).tarjeta(14) }.buttonStyle(Hunde(escala: 0.98))
            Button("Cerrar sesión", role: .destructive) { sale = true }.font(.headline).foregroundStyle(Color.mal).frame(maxWidth: .infinity).padding(.vertical, 6)
        }
        .sheet(item: $ve) { HojaServicio(x: $0) }.sheet(isPresented: $iconos) { Iconos() }.sheet(isPresented: $revisa) { HojaRevision().crece("revisa", ns) }
        .confirmationDialog("¿Cerrar sesión?", isPresented: $sale, titleVisibility: .visible) { Button("Cerrar sesión", role: .destructive) { Task { await casa.cierra() } } }
        .alert("¿Apagar \(apaga?.n ?? "")?", isPresented: Binding(get: { apaga != nil }, set: { if !$0 { apaga = nil } }), presenting: apaga) { g in Button("Apagar", role: .destructive) { casa.aviso = "Apagando \(g.n)…"; Task { await casa.orden("apagar", ["id": g.id]) } }; Button("Cancelar", role: .cancel) {} } message: { _ in Text("Sus datos se quedan. Lo puedes encender cuando quieras.") }
    }
}
struct HojaServicio: View {
    @Environment(Casa.self) private var casa
    @Environment(\.dismiss) private var cierra
    @Environment(\.openURL) private var abre
    var x: Direccion; @State private var seguro = false
    var body: some View {
        let s = casa.servicios?.lista.first { $0.n == x.n }, d = casa.direcciones
        Hoja(titulo: x.n, sub: Txt.junta(s?.bien == false ? "Parado" : "Funcionando", x.q)) {
            Filas([("En casa", d?.lan ?? ""), ("Fuera, con Tailscale", d?.fuera ?? "")], id: \.0, sangria: 0) { t, h in
                let u = "\(h):\(String(x.p))"
                Button { abre(URL(string: "http://" + u)!) } label: { HStack { VStack(alignment: .leading, spacing: 2) { Text(t).font(.headline); Text(u).font(.subheadline).foregroundStyle(.secondary).monospacedDigit() }; Spacer(); Image(systemName: "arrow.up.right").foregroundStyle(.tertiary) }.contentShape(Rectangle()) }
                    .buttonStyle(.plain).contextMenu { Button { UIPasteboard.general.string = "http://" + u } label: { Label("Copiar", systemImage: "doc.on.doc") } }
            }
            if s != nil { Button { seguro = true } label: { Label("Reiniciar", systemImage: "arrow.clockwise") }.buttonStyle(Grande(tipo: 1)) }
        }.presentationDetents([.medium, .large])
        .alert("¿Reiniciar \(x.n)?", isPresented: $seguro) { Button("Reiniciar", role: .destructive) { cierra(); casa.aviso = "Reiniciando \(x.n)…"; Task { await casa.orden("reiniciar", ["id": s?.id ?? ""]) } }; Button("Cancelar", role: .cancel) {} }
            message: { Text(x.n == "Jellyfin" ? "Se cortará a quien esté viendo algo." : x.n == "AdGuard" ? "Internet puede fallar unos segundos en casa." : "Estará parado unos segundos.") }
    }
}
struct HojaRevision: View {
    @Environment(Casa.self) private var casa
    @State private var l: [Prueba]?; @State private var fallo: String?; @State private var vez = 0
    var body: some View {
        let mal = (l ?? []).filter { !$0.ok }.count
        Hoja(titulo: l == nil ? "Revisando…" : mal == 0 ? "Todo bien" : Txt.cuantos(mal, "cosa por mirar", "cosas por mirar"), sub: l == nil && fallo == nil ? "Tarda unos segundos." : "") {
            if let fallo { Text(fallo).foregroundStyle(Color.mal) }
            if let l { Filas(l, id: \.id, sangria: 36) { x in HStack(alignment: .top, spacing: 13) { Image(systemName: x.ok ? "checkmark.circle" : "exclamationmark.triangle").symbolEffect(.bounce, value: l.count).font(.title3).foregroundStyle(x.ok ? Color.bien : Color.ojo); Text(x.t).font(.subheadline); Spacer(minLength: 0) } } } else if fallo == nil { Hueso(n: 6) }
            if l != nil || fallo != nil { Button { l = nil; fallo = nil; vez += 1 } label: { Label("Revisar otra vez", systemImage: "arrow.clockwise") }.buttonStyle(Grande(tipo: 1)) }
        }.task(id: vez) { do { let r: [Prueba] = try await casa.pide("/api/revision", espera: 90); withAnimation(.smooth) { l = r }; UINotificationFeedbackGenerator().notificationOccurred(r.allSatisfy(\.ok) ? .success : .warning) } catch is CancellationError {} catch { fallo = error.localizedDescription } }
    }
}

/// elegir el icono de la pantalla de inicio
struct Iconos: View {
    static let l = ["Anillo", "Blanco", "Punto", "Play", "Fino", "Aurora", "Cielo", "Rosa", "Menta", "Arena", "Claro", "Bloque"]
    @MainActor static var actual: String { UIApplication.shared.alternateIconName.map { String($0.dropFirst("AppIcon-".count)) } ?? "Anillo" }
    @State private var v = Iconos.actual; @State private var fallo: String?
    var body: some View {
        Hoja(titulo: "Icono de la app", sub: "Toca uno y se cambia al momento.") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 16)], spacing: 20) {
                ForEach(Iconos.l, id: \.self) { k in
                    Button { pon(k) } label: {
                        VStack(spacing: 9) {
                            Image("logo-" + k).resizable().aspectRatio(1, contentMode: .fit).frame(maxWidth: 88).clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.primary.opacity(0.16), lineWidth: 1) }
                                .padding(4).overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.acento, lineWidth: v == k ? 3 : 0) }
                            Text(k).font(.subheadline.weight(v == k ? .bold : .medium)).foregroundStyle(v == k ? Color.primary : Color.secondary)
                        }
                    }.buttonStyle(Hunde()).accessibilityAddTraits(v == k ? .isSelected : [])
                }
            }.animation(.spring(duration: 0.3), value: v)
            if let fallo { Text(fallo).font(.subheadline).foregroundStyle(Color.ojo) }
        }
    }
    private func pon(_ k: String) {
        guard k != v else { return }; Toque.elige(); fallo = nil
        UIApplication.shared.setAlternateIconName(k == "Anillo" ? nil : "AppIcon-" + k) { e in Task { @MainActor in if e == nil { v = k } else { fallo = "El iPhone no me ha dejado cambiarlo." } } }
    }
}

/// ratio de un tracker y lo que aun se puede bajar
struct FilaRatio: View {
    var x: Tracker
    var body: some View {
        let uno = x.hasta_uno ?? 0, justo = uno < 100
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) { Text(x.n).font(.headline); Text(x.error != nil ? "No responde ahora" : "\(x.siembra ?? 0) compartiendo · " + ((x.hnr ?? 0) == 0 ? "sin H&R" : Txt.cuantos(x.hnr!, "H&R nuevo", "H&R nuevos"))).font(.subheadline).foregroundStyle(.secondary) }
                Spacer(); Text(x.ratio.map { Txt.num($0, 2) } ?? "—").font(.title3.weight(.heavy)).monospacedDigit().contentTransition(.numericText()).foregroundStyle((x.ratio ?? 1) < 1 ? Color.mal : Color.primary)
            }
            if x.hasta_uno != nil {
                Datos(l: [Dato(t: "Sin caer de 1", v: uno > 0 ? Txt.gb(uno) : "Nada", c: uno <= 0 ? .mal : justo ? .ojo : .bien), Dato(t: "Límite del tracker (\(Txt.num(x.minimo ?? 0.4)))", v: Txt.gb(max(0, x.hasta_min ?? 0)))])
            }
        }
    }
}
