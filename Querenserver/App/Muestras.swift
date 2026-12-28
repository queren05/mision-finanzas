import SwiftUI

/// Solo para la compilacion (`-widgets`): dibuja los widgets con datos inventados y los guarda, para compararlos con los originales
@MainActor enum Muestras {
    static func saca() {
        let hoy = Date(timeIntervalSince1970: 1_800_000_000), t = 1_800_000_000
        func e(_ s: String) -> Estado? { Estado(Data(s.utf8)) }
        let cuatro = #"[["Dune",64,"baja",4,"Peli · 2021"],["Tokyo Vice",30,"turno",-1,"T2 10 capítulos"],["El reino del planeta de los simios",12,"nadie",-1,"Peli · 2024"],["Shōgun",100,"entrando",-1,"T1 10 capítulos"]]"#
        let normal = e(#"{"t":\#(t - 60),"dl":\#(cuatro),"dln":4,"baja":"11.7 MB/s","pausa":0,"libre":343,"limpiar":1100}"#)
        let vacio = e(#"{"t":\#(t - 60),"dl":[],"dln":0,"baja":"0 MB/s","pausa":0,"libre":343,"limpiar":1100}"#)
        let uno = e(#"{"t":\#(t - 52 * 60),"dl":[["Dune",64,"baja",4,"Peli · 2021"]],"dln":1,"baja":"11.7 MB/s","pausa":0,"libre":60,"limpiar":1100}"#)
        let casos: [(String, Estado?, Memoria, ColorScheme)] = [("claro", normal, Memoria(), .light), ("oscuro", normal, Memoria(), .dark), ("tocar", normal, Memoria(a: "pause", at: Double(t)), .light), ("vacio", vacio, Memoria(), .light), ("uno", uno, Memoria(), .light), ("nada", nil, Memoria(), .dark), ("pagina2", normal, Memoria(pag: 1), .dark)]
        for (n, d, m, modo) in casos {
            let c = Lienzo(ahora: hoy, d: d, m: m)
            for (k, tam, w, h) in [("s", WDescargasVista.Tam.s, 162.0, 162.0), ("m", .m, 342, 162), ("l", .l, 342, 358)] { foto("\(n)-\(k)", WDescargasVista(c: c, tam: tam).frame(width: w, height: h).background(WC.fondo).clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous)), modo) }
            for (k, tam, w, h) in [("c", WDescargasBloqueo.Tam.redondo, 58.0, 58.0), ("r", .ancho, 148, 58), ("i", .linea, 234, 26)] { foto("\(n)-\(k)", WDescargasBloqueo(c: c, tam: tam).frame(width: w, height: h).foregroundStyle(.white).tint(.white).background(Color(0x24365C)), .dark) }
        }
        // en un iPhone mas grande: el conjunto se escala
        foto("claro-m-max", WDescargasVista(c: Lienzo(ahora: hoy, d: normal, m: Memoria()), tam: .m).frame(width: 364, height: 170).background(WC.fondo).clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous)), .light)
    }
    /// los otros cuatro, con los casos de las imagenes de referencia
    static func resto() {
        let t = 1_800_000_000, hoy = Date(timeIntervalSince1970: Double(t))
        let hist = "[4,3,3,2,2,2,3,5,8,11,9,8,12,20,16,10,8,7,14,35,41,28,11,9]"
        func datos(_ x: String, _ pet: String, _ n: Int, disco: Int = 97, libre: Int = 343, hace: Int = 60) -> Estado? {
            let l = [x] + (1...30).map { "[\"app-\($0 < 10 ? "0" : "")\($0)\",1,\(t - ($0 % 2 == 1 ? 11 : 3) * 86400)]" }
            return Estado(Data("{\"t\":\(t - hace),\"boot\":\(t - 12 * 86400),\"cpu\":9,\"mem\":48,\"temp\":47,\"disk\":[[\"Sistema\",41],[\"Storage\",\(disco)]],\"hist\":\(hist),\"s\":[\(l.joined(separator: ","))],\"pet\":\(pet),\"petn\":\(n),\"libre\":\(libre)}".utf8))
        }
        let ag = "[\"adguard-home\",1,\(t - 3 * 86400)]", tres = #"[[1,"Braveheart","peli"],[2,"Los anillos de poder","serie"],[3,"El bueno, el feo y el malo","peli"]]"#
        let malo = datos("[\"tailscale\",2,\(t - 600)],[\"jellystat\",0,\(t - 7200)]," + ag, tres, 3), bien = datos(ag, "[]", 0, disco: 88), uno = datos(ag, #"[[1,"Braveheart","peli"]]"#, 1, disco: 88, hace: 52 * 60)
        let p = Double(t) - 1
        var abierto = Ordenes(), parar = Ordenes(), toca = Ordenes(), calla = Ordenes()
        abierto.abierta = true; parar.abierta = true; parar.pag = 1; parar.seguro = "app-01"; parar.hasta = p + 20
        toca.pend = ["tailscale": Pendiente(a: "restart", at: p, era: Double(t) - 600), "1": Pendiente(a: "decline", at: p, era: 0), "2": Pendiente(a: "decline", at: p, era: 0), "3": Pendiente(a: "decline", at: p, era: 0)]
        calla.pend = ["jellystat": Pendiente(a: "start", at: p - 90, era: 0)]
        let casos: [(String, Estado?, Ordenes, ColorScheme)] = [("claro", malo, Ordenes(), .light), ("oscuro", malo, Ordenes(), .dark), ("tocar", malo, toca, .light), ("vacio", bien, Ordenes(), .light), ("uno", uno, Ordenes(), .dark), ("nada", nil, Ordenes(), .light), ("abierto", malo, abierto, .light), ("parar", malo, parar, .light), ("calla", malo, calla, .dark)]
        let tams: [(String, TamW, CGFloat, CGFloat)] = [("s", .s, 162, 162), ("m", .m, 342, 162), ("l", .l, 342, 358)]
        let bloqueos: [(String, WDescargasBloqueo.Tam, CGFloat, CGFloat)] = [("c", .redondo, 58, 58), ("r", .ancho, 148, 58), ("i", .linea, 234, 26)]
        func pinta<V: View>(_ n: String, _ v: V, _ w: CGFloat, _ h: CGFloat, _ f: Color, _ m: ColorScheme) { foto(n, v.frame(width: w, height: h).background(f).clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous)), m) }
        func azul<V: View>(_ n: String, _ v: V, _ w: CGFloat, _ h: CGFloat) { foto(n, v.frame(width: w, height: h).foregroundStyle(.white).tint(.white).background(Color(0x24365C)), .dark) }
        for (n, d, m, modo) in casos {
            let c = Mesa(ahora: hoy, d: d, m: m), cp = Mesa(ahora: hoy, d: d, m: m, viejo: 35 * 60)
            for (k, tam, w, h) in tams {
                pinta("panel-\(n)-\(k)", WPanelVista(c: cp, tam: tam), w, h, Paleta.panel.fondo, modo)
                pinta("estado-\(n)-\(k)", WEstadoVista(c: c, tam: tam), w, h, Paleta.estado.fondo, modo)
                pinta("peticiones-\(n)-\(k)", WPeticionesVista(c: c, tam: tam), w, h, Paleta.cine.fondo, modo)
                if n == "claro" || n == "oscuro" { pinta("pedir-\(n)-\(k)", WPedirVista(tam: tam), w, h, Paleta.cine.fondo, modo) }
            }
            for (k, tam, w, h) in bloqueos where n != "abierto" && n != "parar" {
                azul("panel-\(n)-\(k)", WPanelBloqueo(c: cp, tam: tam), w, h); azul("estado-\(n)-\(k)", WEstadoBloqueo(c: c, tam: tam), w, h); azul("peticiones-\(n)-\(k)", WPeticionesBloqueo(c: c, tam: tam), w, h)
            }
        }
    }
    private static func foto<V: View>(_ n: String, _ v: V, _ modo: ColorScheme) {
        let r = ImageRenderer(content: v.environment(\.colorScheme, modo)); r.scale = 3
        guard let d = r.uiImage?.pngData() else { return }
        try? d.write(to: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("w-\(n).png"))
    }
}
