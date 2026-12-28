import Foundation

/// Datos inventados para las capturas del simulador (`-demo`). Nunca se usan en el iPhone.
extension Casa {
    func carga_demo() {
        func j<T: Decodable>(_ s: String) -> T { try! JSONDecoder().decode(T.self, from: Data(s.utf8)) }
        quien = "ana"
        vivo = j(#"{"cpu":12,"ram":47,"cpu_c":49,"baja":11400000,"sube":900000}"#)
        sistema = j(#"{"dia":[52,54,51,55,53,57,60,55,54,58,62,57,55,53,59,66,58,54,52,55,57,53,51,49],"disco_c":45,"reiniciar":false,"siembra":{"estado":"OK","detalle":""}}"#)
        espacio = j(#"{"libre":374,"total":3936,"aviso":150}"#)
        servicios = j(#"{"lista":[{"id":"jellyfin","n":"Jellyfin","bien":true},{"id":"x","n":"Jellyseerr","bien":true},{"id":"sonarr","n":"Sonarr","bien":true},{"id":"radarr","n":"Radarr","bien":true},{"id":"immich-server","n":"Immich","bien":true}],"grupos":[{"id":"minepanel","n":"Minepanel","q":"Servidores de Minecraft","si":false},{"id":"n8n","n":"n8n","q":"Automatizaciones","si":true},{"id":"flood","n":"Flood","q":"Otra vista de las descargas","si":false}],"caidos":[]}"#)
        direcciones = j(#"{"lan":"192.168.1.10","fuera":"100.64.0.1","lista":[{"n":"Este panel","p":7577,"q":""},{"n":"Jellyfin","p":8097,"q":"ver pelis y series"},{"n":"Jellyseerr","p":5055,"q":"pedir"},{"n":"Immich","p":2283,"q":"fotos"},{"n":"Radarr","p":7878,"q":"pelis"},{"n":"Sonarr","p":8989,"q":"series"}]}"#)
        descargas = j(#"{"pausado":false,"lista":[{"k":"a","n":"Tokyo Vice","cartel":null,"sub":"T2 10 capítulos","p":0.64,"gb":18.3,"v":8000000,"eta":840,"e":"baja"},{"k":"b","n":"Dune","cartel":null,"sub":"Peli · 2021","p":0.2,"gb":5.9,"v":0,"eta":-1,"e":"turno"},{"k":"c","n":"Metrópolis","cartel":null,"sub":"Peli · 1927","p":0,"gb":4.1,"v":0,"eta":-1,"e":"nadie"}]}"#)
        viendo = j(#"[{"quien":"Luis","que":"Modern Family · Piloto","p":0.4,"donde":"Tele del salón","pausa":false,"convierte":false}]"#)
        peticiones = j(#"[{"id":1,"tipo":"movie","quien":"Luis","fecha":"2026-12-27","temporadas":[],"titulo":"Braveheart","cartel":null}]"#)
        let t = #"[{"tipo":"tv","id":1,"titulo":"Tokyo Vice","ano":"2022","sub":"T2 10 capítulos"},{"tipo":"movie","id":2,"titulo":"Braveheart","ano":"1995","sub":"Peli"},{"tipo":"movie","id":3,"titulo":"Metrópolis","ano":"1927","sub":"Peli"},{"tipo":"tv","id":4,"titulo":"The Mandalorian","ano":"2019","sub":"T3 8 capítulos"},{"tipo":"movie","id":5,"titulo":"Nosferatu","ano":"1922","sub":"Peli"},{"tipo":"movie","id":6,"titulo":"El gabinete del doctor Caligari","ano":"1920","sub":"Peli"}]"#
        nuevo = j(t); ideas = j("{\"moda\":\(t),\"pelis\":\(t),\"series\":\(t)}")
        atascadas = j(#"[{"app":"sonarr","id":1,"titulo":"Sweetpea","ano":2024,"falta":"T2: 2 de 6","mirado":"27/12 04:40","bajando":false,"opciones":[{"ref":"1","nombre":"Sweetpea.S02.1080p.WEB-DL","donde":"Tracker","gb":9.1,"semillas":12,"castellano":"si","nota":""}]},{"app":"radarr","id":2,"titulo":"Metrópolis","ano":1927,"falta":"","mirado":"27/12 04:40","bajando":false,"opciones":[]}]"#)
        reparto = j(#"{"libre":374,"partes":[["Series",1873],["Pelis",942],["Anime",596],["Fotos y resto",112]]}"#)
        guardados = j(#"[{"app":"sonarr","id":1,"titulo":"Shameless","ano":2011,"gb":167,"calidad":"134 capítulos","vista":{"ana":"2026-12-25"},"alta":"2026-08-13","limpiar":false},{"app":"sonarr","id":2,"titulo":"BoJack Horseman","ano":2014,"gb":111,"calidad":"76 capítulos","vista":{},"alta":"2026-08-13","limpiar":true},{"app":"sonarr","id":3,"titulo":"Better Call Saul","ano":2015,"gb":101,"calidad":"63 capítulos","vista":{},"alta":"2026-08-13","limpiar":true},{"app":"radarr","id":4,"titulo":"Dune","ano":2021,"gb":5.9,"calidad":"Bluray-1080p","vista":{},"alta":"2026-12-20","limpiar":false},{"app":"radarr","id":5,"titulo":"Braveheart","ano":1995,"gb":6.2,"calidad":"Bluray-1080p","vista":{},"alta":"2026-12-27","limpiar":false}]"#)
        claude = j(#"{"lista":[{"id":"a","n":"Servidor","estado":"trabajando"},{"id":"b","n":"Web","estado":"lista"},{"id":"c","n":"Juegos","estado":"desconectada"}],"login":14.9,"viejo":false}"#)
        avisos = j(#"{"activo":false}"#)
        trackers = j(#"[{"n":"Tracker","ratio":1.55,"hnr":0,"siembra":109,"hasta_uno":302.4,"hasta_min":1576.9,"minimo":0.4}]"#)
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-tab"), a.indices.contains(i + 1), let p = Pestana(rawValue: a[i + 1]) { tab = p }
    }
}
