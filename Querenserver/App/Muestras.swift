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
    private static func foto<V: View>(_ n: String, _ v: V, _ modo: ColorScheme) {
        let r = ImageRenderer(content: v.environment(\.colorScheme, modo)); r.scale = 3
        guard let d = r.uiImage?.pngData() else { return }
        try? d.write(to: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("w-\(n).png"))
    }
}
