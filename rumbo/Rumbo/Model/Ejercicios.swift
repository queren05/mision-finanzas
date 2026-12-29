import Foundation

// MARK: - Músculos y ejercicios

enum Musculo: String, CaseIterable, Codable, Identifiable {
    case pecho, espalda, trapecio, lumbar, hombro, biceps, triceps, antebrazo, abdomen, oblicuos, cuadriceps, femoral, gluteo, aductores, gemelos
    var id: String { rawValue }
    var name: String {
        switch self {
        case .pecho: "Pecho"; case .espalda: "Espalda"; case .trapecio: "Trapecio"; case .lumbar: "Lumbares"; case .hombro: "Hombro"; case .biceps: "Bíceps"; case .triceps: "Tríceps"
        case .antebrazo: "Antebrazo"; case .abdomen: "Abdomen"; case .oblicuos: "Oblicuos"; case .cuadriceps: "Cuádriceps"; case .femoral: "Femoral"; case .gluteo: "Glúteo"; case .aductores: "Aductores"; case .gemelos: "Gemelos"
        }
    }
    /// cómo se llama cada zona en el dibujo del cuerpo
    static let dibujo: [String: Musculo] = ["chest": .pecho, "upper-back": .espalda, "trapezius": .trapecio, "lower-back": .lumbar, "deltoids": .hombro, "biceps": .biceps, "triceps": .triceps, "forearm": .antebrazo,
                                            "abs": .abdomen, "obliques": .oblicuos, "quadriceps": .cuadriceps, "hamstring": .femoral, "gluteal": .gluteo, "adductors": .aductores, "calves": .gemelos, "tibialis": .gemelos]
    /// los que se eligen para entrenar; el resto trabaja con ellos
    static let zonas: [Musculo] = [.pecho, .espalda, .hombro, .biceps, .triceps, .abdomen, .cuadriceps, .femoral, .gluteo, .gemelos]
    /// al tocar una zona pequeña en el dibujo se elige la grande
    var zona: Musculo {
        switch self { case .trapecio, .lumbar: .espalda; case .antebrazo: .biceps; case .oblicuos: .abdomen; case .aductores: .cuadriceps; default: self }
    }
    var grande: Bool { [.pecho, .espalda, .cuadriceps, .femoral, .gluteo].contains(self) }
}

struct Ejercicio: Identifiable, Hashable {
    var name: String
    /// número del dibujo (vacío: no hay)
    var pic: String
    var main: [Musculo]
    var also: [Musculo]
    /// barra, mancuernas, máquina, polea, cuerpo
    var gear: String
    var sets: Int
    var reps: ClosedRange<Int>
    /// segundos de descanso
    var rest: Int
    /// 1 básico, 2 complementario, 3 de aislamiento
    var level: Int
    /// parecidos entre sí: no se ponen dos en la misma rutina
    var kind: String
    var words: [String]
    var steps: [String]
    var tip: String
    var id: String { name }
    /// el peso va en cada mano
    var each: Bool { gear == "mancuernas" }
    var timed: Bool { kind == "plancha" }
}

enum Ejercicios {
    private static func e(_ n: String, _ pic: String, _ main: [Musculo], _ also: [Musculo], _ gear: String, _ sets: Int, _ lo: Int, _ hi: Int, _ rest: Int, _ level: Int, _ kind: String, _ words: String, _ steps: String, _ tip: String) -> Ejercicio {
        Ejercicio(name: n, pic: pic, main: main, also: also, gear: gear, sets: sets, reps: lo...hi, rest: rest, level: level, kind: kind, words: words.split(separator: "|").map(String.init), steps: steps.split(separator: "|").map(String.init), tip: tip)
    }
    static let all: [Ejercicio] = pecho + espalda + hombro + brazo + pierna + centro + sinNada
    private static let index: [String: Ejercicio] = Dictionary(all.map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
    static func by(_ name: String) -> Ejercicio? { index[name] }

    private static let pecho: [Ejercicio] = [
        e("Press banca", "0042", [.pecho], [.triceps, .hombro], "barra", 4, 6, 10, 120, 1, "press plano", "", "Túmbate con los ojos bajo la barra y los pies firmes en el suelo.|Junta los omóplatos y agarra la barra algo más ancho que los hombros.|Bájala despacio hasta la mitad del pecho, con los codos a unos 45 grados.|Empuja hasta estirar los brazos sin despegar la espalda.", "No rebotes la barra en el pecho ni abras los codos en cruz."),
        e("Press inclinado", "0043", [.pecho], [.hombro, .triceps], "barra", 4, 8, 10, 120, 1, "press inclinado", "", "Pon el banco a unos 30 grados.|Baja la barra a la parte alta del pecho, por debajo de la clavícula.|Empuja hacia arriba sin levantar los hombros del banco.", "Con el banco muy levantado trabaja el hombro y no el pecho."),
        e("Press banca con mancuernas", "0055", [.pecho], [.triceps, .hombro], "mancuernas", 4, 8, 12, 90, 1, "press plano", "press banca con mancuernas|press con mancuernas|press mancuernas", "Túmbate con una mancuerna en cada mano a los lados del pecho.|Empuja hasta juntarlas casi arriba, sin que choquen.|Baja despacio hasta notar que el pecho se estira.", "Baja hasta la altura del pecho; más abajo carga el hombro."),
        e("Press inclinado con mancuernas", "0061", [.pecho], [.hombro, .triceps], "mancuernas", 3, 8, 12, 90, 1, "press inclinado", "press inclinado con mancuernas|inclinado con mancuernas", "Banco a unos 30 grados y mancuernas a los lados del pecho.|Empuja hacia arriba y un poco hacia dentro.|Baja en dos o tres segundos.", "No arquees la espalda para ayudarte: si pasa, baja el peso."),
        e("Press de pecho en máquina", "0066", [.pecho], [.triceps, .hombro], "máquina", 3, 10, 12, 90, 2, "press plano", "", "Ajusta el asiento para que los agarres queden a mitad del pecho.|Empuja hasta casi estirar los brazos.|Vuelve despacio sin que las pesas lleguen a apoyar.", "Mantén la espalda pegada al respaldo."),
        e("Aperturas en máquina", "0047", [.pecho], [.hombro], "máquina", 3, 12, 15, 60, 3, "apertura", "aperturas en maquina|pec deck|contractora", "Siéntate con los codos a la altura del pecho.|Junta los brazos delante apretando el pecho un segundo.|Abre despacio hasta notar el estiramiento.", "El movimiento sale del pecho, no de las manos."),
        e("Aperturas", "0056", [.pecho], [.hombro], "mancuernas", 3, 12, 15, 60, 3, "apertura", "", "Túmbate con las mancuernas arriba y los codos un poco doblados.|Abre los brazos en arco hasta la altura del pecho.|Vuelve por el mismo camino, como si abrazaras un árbol.", "No estires del todo los codos."),
        e("Cruces en polea", "0048", [.pecho], [.hombro], "polea", 3, 12, 15, 60, 3, "apertura", "cruces en polea|cruce de poleas|cruces", "Ponte en medio de las dos poleas altas, un pie adelantado.|Lleva las manos abajo y al centro con los codos algo doblados.|Aprieta un segundo y vuelve despacio.", "No te eches hacia delante para tirar con el cuerpo."),
        e("Flexiones", "0077", [.pecho], [.triceps, .hombro, .abdomen], "cuerpo", 3, 8, 15, 60, 1, "press plano", "", "Manos algo más anchas que los hombros y cuerpo recto.|Baja hasta que el pecho casi toque el suelo.|Empuja sin que se hunda la cadera.", "Si no salen, apoya las rodillas o las manos en un banco."),
        e("Fondos", "0054", [.pecho, .triceps], [.hombro], "cuerpo", 3, 6, 12, 90, 1, "fondos", "", "Sujétate en las paralelas con los brazos estirados.|Inclínate un poco hacia delante y baja hasta doblar los codos a 90 grados.|Empuja hasta arriba.", "No bajes de más si te molesta el hombro."),
    ]
    private static let espalda: [Ejercicio] = [
        e("Dominadas", "0087", [.espalda], [.biceps, .trapecio], "cuerpo", 4, 5, 10, 120, 1, "tirón vertical", "", "Cuélgate con las manos algo más anchas que los hombros.|Baja los hombros y tira llevando el pecho a la barra.|Baja despacio hasta estirar los brazos.", "Sin balanceos. Si no llegas, usa la máquina asistida o una goma."),
        e("Dominadas supinas", "0089", [.espalda, .biceps], [.abdomen], "cuerpo", 3, 5, 10, 120, 1, "tirón vertical", "dominadas supinas|dominada supina|chin up", "Agarra la barra con las palmas hacia ti, al ancho de los hombros.|Sube hasta pasar la barbilla.|Baja controlando hasta abajo.", "No encojas los hombros al subir."),
        e("Jalón al pecho", "0093", [.espalda], [.biceps], "polea", 4, 8, 12, 90, 1, "tirón vertical", "", "Siéntate con los muslos bien sujetos.|Tira de la barra hacia la parte alta del pecho llevando los codos abajo.|Aprieta la espalda y sube despacio.", "No te eches hacia atrás para tirar."),
        e("Jalón con agarre estrecho", "0096", [.espalda], [.biceps], "polea", 3, 10, 12, 90, 2, "tirón vertical", "jalon estrecho|jalon con agarre estrecho|jalon agarre estrecho", "Coge el agarre en V y siéntate con el pecho arriba.|Tira hacia el pecho con los codos pegados al cuerpo.|Vuelve despacio hasta estirar.", "Piensa en bajar los codos, no en tirar con las manos."),
        e("Remo", "0026", [.espalda], [.biceps, .trapecio, .lumbar], "barra", 4, 8, 10, 120, 1, "remo", "", "Inclínate con la espalda recta y las rodillas algo dobladas.|Lleva la barra hacia el ombligo juntando los omóplatos.|Baja controlando sin perder la postura.", "Si la espalda se redondea, llevas demasiado peso."),
        e("Remo en polea", "0025", [.espalda], [.biceps, .trapecio], "polea", 3, 10, 12, 90, 2, "remo", "remo en polea|remo gironda|remo bajo", "Siéntate con las rodillas algo dobladas y la espalda recta.|Tira hacia el abdomen con los codos cerca del cuerpo.|Vuelve dejando que la espalda se estire.", "No balancees el cuerpo adelante y atrás."),
        e("Remo con mancuerna", "0024", [.espalda], [.biceps, .hombro], "mancuernas", 3, 10, 12, 75, 2, "remo", "remo con mancuerna|remo con mancuernas|remo a una mano", "Apoya una rodilla y una mano en el banco, espalda paralela al suelo.|Lleva la mancuerna hacia la cadera.|Baja hasta estirar el brazo. Repite con el otro lado.", "Lleva el codo hacia atrás, no hacia fuera."),
        e("Remo en T", "0029", [.espalda], [.biceps, .trapecio, .lumbar], "máquina", 3, 8, 12, 90, 2, "remo", "remo en t|remo t|t bar", "Colócate sobre la barra con la espalda recta e inclinada.|Tira hacia el pecho apretando los omóplatos.|Baja despacio.", "Mantén el pecho alto todo el rato."),
        e("Pullover en polea", "0092", [.espalda], [.triceps, .pecho], "polea", 3, 12, 15, 60, 3, "pullover", "pullover en polea", "De pie frente a la polea alta, brazos casi estirados.|Lleva la barra hasta los muslos moviendo solo los hombros.|Sube despacio hasta la altura de la cara.", "Si doblas los codos se convierte en tríceps."),
        e("Peso muerto", "0099", [.lumbar, .femoral, .gluteo], [.espalda, .trapecio, .cuadriceps], "barra", 4, 5, 8, 150, 1, "bisagra", "", "Pies al ancho de la cadera y la barra pegada a las espinillas.|Espalda recta, pecho arriba y mete tripa.|Empuja el suelo con las piernas y sube la barra pegada al cuerpo.|Bájala por el mismo camino.", "Nunca con la espalda redondeada. Empieza con poco peso."),
        e("Extensiones de espalda", "0103", [.lumbar], [.gluteo, .femoral], "cuerpo", 3, 12, 15, 60, 3, "lumbar", "extensiones de espalda|hiperextensiones|lumbares|lumbar", "Ajusta el apoyo justo debajo de la cadera.|Baja con la espalda recta.|Sube hasta quedar en línea, sin pasarte.", "No subas de golpe ni te arquees arriba."),
        e("Encogimientos", "0005", [.trapecio], [.antebrazo], "mancuernas", 3, 12, 15, 60, 3, "encogimiento", "encogimientos|encogimiento|trapecio", "De pie con una mancuerna en cada mano.|Sube los hombros hacia las orejas y aguanta un segundo.|Baja despacio.", "Arriba y abajo, sin girar los hombros."),
    ]
    private static let hombro: [Ejercicio] = [
        e("Press militar", "0004", [.hombro], [.triceps, .trapecio], "barra", 4, 6, 10, 120, 1, "press hombro", "", "Siéntate con la espalda apoyada y la barra a la altura de la barbilla.|Empuja hacia arriba hasta estirar los brazos.|Baja despacio hasta la barbilla.", "Aprieta el abdomen para no arquear la espalda."),
        e("Press de hombro con mancuernas", "0012", [.hombro], [.triceps], "mancuernas", 4, 8, 12, 90, 1, "press hombro", "press de hombro con mancuernas|press hombro con mancuernas|press militar con mancuernas", "Mancuernas a la altura de las orejas, palmas al frente.|Empuja hacia arriba sin que choquen.|Baja hasta que los codos queden a la altura del hombro.", "No bajes el peso de golpe."),
        e("Press Arnold", "0006", [.hombro], [.triceps], "mancuernas", 3, 10, 12, 90, 2, "press hombro", "press arnold|arnold", "Empieza con las mancuernas delante de la cara y las palmas hacia ti.|Sube girando las manos hasta que miren al frente.|Baja deshaciendo el giro.", "Haz el giro mientras subes, no antes."),
        e("Press de hombro en máquina", "0003", [.hombro], [.triceps], "máquina", 3, 10, 12, 90, 2, "press hombro", "press de hombro en maquina|press hombro en maquina|maquina de hombro", "Ajusta el asiento para que los agarres queden a la altura de los hombros.|Empuja hasta casi estirar los brazos.|Baja despacio.", "Pega la espalda al respaldo."),
        e("Elevaciones laterales", "0018", [.hombro], [.trapecio], "mancuernas", 4, 12, 15, 60, 2, "lateral", "", "De pie con las mancuernas a los lados.|Sube los brazos hasta la altura del hombro, codos algo doblados.|Baja en dos o tres segundos.", "Mejor poco peso y sin impulso."),
        e("Elevaciones frontales", "0033", [.hombro], [.pecho], "mancuernas", 3, 12, 15, 60, 3, "frontal", "elevaciones frontales|elevacion frontal|frontales", "Mancuernas delante de los muslos.|Sube un brazo hasta la altura del hombro y cambia.|Controla la bajada.", "No te balancees para subirlas."),
        e("Pájaros", "0032", [.hombro], [.espalda, .trapecio], "mancuernas", 3, 12, 15, 60, 3, "posterior", "pajaros|pajaro|elevaciones posteriores|hombro posterior", "Inclínate con la frente apoyada en el banco.|Abre los brazos hacia los lados hasta la altura de la espalda.|Baja despacio.", "Es para la parte de atrás del hombro: usa poco peso."),
        e("Remo al mentón", "0014", [.hombro, .trapecio], [.biceps], "barra", 3, 10, 12, 75, 3, "frontal", "remo al menton|remo menton", "Agarra la barra al ancho de los hombros.|Súbela pegada al cuerpo hasta el pecho, codos arriba.|Baja despacio.", "Si te molesta el hombro, no subas de la mitad del pecho."),
    ]
    private static let brazo: [Ejercicio] = [
        e("Curl de bíceps", "0211", [.biceps], [.antebrazo], "barra", 3, 8, 12, 75, 2, "curl", "", "De pie con la barra y las palmas hacia delante.|Sube doblando los codos, que no se mueven del costado.|Baja despacio hasta casi estirar.", "Sin echar la espalda hacia atrás."),
        e("Curl con mancuernas", "0224", [.biceps], [.antebrazo], "mancuernas", 3, 10, 12, 60, 2, "curl", "curl con mancuernas|curl de biceps con mancuernas|curl biceps con mancuernas", "Mancuernas a los lados, codos pegados.|Sube girando la palma hacia ti.|Baja en tres segundos.", "Si se mueven los codos, baja el peso."),
        e("Curl martillo", "0213", [.biceps], [.antebrazo], "mancuernas", 3, 10, 12, 60, 2, "curl martillo", "", "Mancuernas con las palmas mirándose.|Sube sin girar la muñeca.|Baja despacio y cambia de brazo.", "El codo se queda quieto junto al cuerpo."),
        e("Curl en banco Scott", "0239", [.biceps], [.antebrazo], "barra", 3, 10, 12, 60, 3, "curl aislado", "curl en banco scott|curl scott|banco scott|predicador|curl predicador", "Apoya bien los brazos en el banco.|Sube hasta que el antebrazo quede casi vertical.|Baja despacio, sin estirar de golpe.", "La bajada es lo importante aquí."),
        e("Curl concentrado", "0220", [.biceps], [.antebrazo], "mancuernas", 3, 10, 12, 60, 3, "curl aislado", "curl concentrado|concentrado", "Sentado, apoya el codo en la cara interior del muslo.|Sube la mancuerna hacia el hombro.|Aprieta un segundo y baja despacio.", "No ayudes con el cuerpo."),
        e("Curl en polea", "0212", [.biceps], [.antebrazo], "polea", 3, 12, 15, 60, 3, "curl", "curl en polea|biceps en polea", "Coge la barra de la polea baja, codos pegados.|Sube hasta el pecho.|Baja sin que las pesas apoyen.", "Quédate cerca de la polea."),
        e("Tríceps en polea", "0205", [.triceps], [], "polea", 3, 10, 12, 60, 2, "extensión", "", "Codos pegados al cuerpo y barra a la altura del pecho.|Empuja hacia abajo hasta estirar los brazos.|Sube solo hasta que el antebrazo quede horizontal.", "Los codos no se mueven."),
        e("Tríceps con cuerda", "0206", [.triceps], [], "polea", 3, 12, 15, 60, 3, "extensión", "triceps con cuerda|triceps cuerda|triceps en polea con cuerda", "Coge la cuerda con los codos pegados.|Baja y abre la cuerda al final.|Vuelve despacio.", "Aguanta un segundo abajo."),
        e("Press francés", "0183", [.triceps], [], "barra", 3, 8, 12, 75, 2, "extensión tumbado", "", "Tumbado, sube la barra con los brazos estirados.|Dobla solo los codos y baja la barra hacia la frente.|Vuelve a estirar.", "Los codos miran al techo, sin abrirse."),
        e("Extensión tras nuca", "0201", [.triceps], [], "barra", 3, 10, 12, 60, 3, "extensión arriba", "extension tras nuca|triceps tras nuca|extension por encima de la cabeza", "Con la barra por encima de la cabeza y brazos estirados.|Baja por detrás doblando los codos.|Estira otra vez.", "Aprieta el abdomen para no arquearte."),
        e("Press cerrado", "0049", [.triceps], [.pecho, .hombro], "barra", 3, 8, 10, 90, 1, "press cerrado", "press cerrado|banca agarre cerrado|press banca cerrado", "Como el press banca, con las manos al ancho de los hombros.|Baja la barra a la parte baja del pecho con los codos pegados.|Empuja hasta estirar.", "No juntes más las manos: sufre la muñeca."),
        e("Fondos en banco", "0162", [.triceps], [.pecho, .hombro], "cuerpo", 3, 10, 15, 60, 2, "fondos", "fondos en banco|fondos banco", "Manos en el borde del banco y piernas estiradas.|Baja doblando los codos hasta 90 grados.|Empuja hasta arriba.", "La espalda pasa rozando el banco."),
        e("Patada de tríceps", "0204", [.triceps], [], "mancuernas", 3, 12, 15, 60, 3, "extensión", "patada de triceps|patadas de triceps", "Inclínate con el brazo pegado al cuerpo.|Estira el codo hacia atrás del todo.|Vuelve despacio.", "Solo se mueve el antebrazo."),
    ]
    private static let pierna: [Ejercicio] = [
        e("Sentadilla", "0122", [.cuadriceps, .gluteo], [.femoral, .lumbar, .aductores], "barra", 4, 6, 10, 150, 1, "sentadilla", "", "Barra sobre la parte alta de la espalda y pies al ancho de los hombros.|Baja como si te sentaras, con el pecho arriba.|Llega al menos a muslos paralelos al suelo.|Sube empujando con todo el pie.", "Las rodillas siguen la dirección de los pies, sin meterse hacia dentro."),
        e("Sentadilla con mancuernas", "0130", [.cuadriceps, .gluteo], [.femoral], "mancuernas", 4, 10, 12, 90, 1, "sentadilla", "sentadilla con mancuernas|sentadillas con mancuernas", "Una mancuerna en cada mano, a los lados.|Baja sentándote hacia atrás con la espalda recta.|Sube empujando con los talones.", "No dejes que los talones se levanten."),
        e("Sentadilla sumo", "0152", [.gluteo, .aductores], [.cuadriceps, .femoral], "mancuernas", 3, 10, 15, 75, 2, "sentadilla", "sentadilla sumo|sumo", "Pies muy separados con las puntas hacia fuera.|Baja con la mancuerna entre las piernas.|Sube apretando el glúteo.", "Rodillas hacia fuera, igual que los pies."),
        e("Sentadilla hack", "0123", [.cuadriceps], [.gluteo], "máquina", 3, 8, 12, 120, 2, "sentadilla", "sentadilla hack|hack|jaca", "Espalda y hombros bien apoyados en la máquina.|Baja despacio hasta 90 grados o algo más.|Sube sin bloquear las rodillas.", "Los pies algo adelantados para cuidar la rodilla."),
        e("Prensa", "0127", [.cuadriceps, .gluteo], [.femoral], "máquina", 4, 10, 12, 120, 1, "prensa", "", "Pies a media altura de la plataforma, al ancho de los hombros.|Baja hasta que las rodillas queden a 90 grados.|Empuja sin estirar del todo.", "No despegues la parte baja de la espalda del asiento."),
        e("Zancadas", "0115", [.cuadriceps, .gluteo], [.femoral, .aductores], "mancuernas", 3, 10, 12, 90, 1, "zancada", "", "Da un paso largo hacia delante.|Baja hasta que la rodilla de atrás casi toque el suelo.|Empuja con el pie de delante para volver. Cambia de pierna.", "El cuerpo recto y la rodilla sin pasarse mucho del pie."),
        e("Subidas al cajón", "0137", [.cuadriceps, .gluteo], [.femoral], "mancuernas", 3, 10, 12, 75, 2, "zancada", "subidas al cajon|subida al cajon|step up", "Pon un pie entero sobre el banco.|Sube empujando con esa pierna.|Baja despacio y cambia.", "No te impulses con el pie de abajo."),
        e("Extensión de cuádriceps", "0142", [.cuadriceps], [], "máquina", 3, 12, 15, 60, 3, "extensión pierna", "", "Ajusta el rodillo justo por encima del pie.|Estira las piernas y aprieta un segundo.|Baja despacio.", "Sin tirones: la rodilla lo agradece."),
        e("Aductores en máquina", "0157", [.aductores], [], "máquina", 3, 12, 15, 60, 3, "aductor", "aductores|aductor", "Siéntate con las piernas abiertas y apoyadas.|Júntalas apretando.|Ábrelas despacio.", "Empieza con poca apertura."),
        e("Peso muerto rumano", "0118", [.femoral, .gluteo], [.lumbar], "barra", 4, 8, 10, 120, 1, "bisagra", "", "De pie con la barra pegada a los muslos.|Lleva la cadera hacia atrás bajando la barra por las piernas.|Para cuando notes tirar el femoral y sube apretando el glúteo.", "Rodillas casi quietas y espalda siempre recta."),
        e("Curl femoral", "0117", [.femoral], [.gemelos], "máquina", 3, 10, 12, 75, 2, "curl femoral", "", "Túmbate con el rodillo justo por encima de los talones.|Dobla las rodillas llevando los talones al glúteo.|Baja en tres segundos.", "No levantes la cadera."),
        e("Curl femoral sentado", "0119", [.femoral], [.gemelos], "máquina", 3, 10, 12, 75, 2, "curl femoral", "curl femoral sentado|femoral sentado", "Siéntate con la espalda bien apoyada.|Lleva los talones hacia abajo y atrás.|Vuelve despacio.", "No dejes que el peso te suba de golpe."),
        e("Buenos días", "0101", [.femoral, .lumbar], [.gluteo], "barra", 3, 10, 12, 90, 3, "bisagra", "buenos dias", "Barra ligera en la espalda y pies al ancho de la cadera.|Inclínate llevando la cadera atrás.|Sube apretando el glúteo.", "Con muy poco peso hasta dominarlo."),
        e("Hip thrust", "", [.gluteo], [.femoral, .cuadriceps], "barra", 4, 8, 12, 90, 1, "puente", "", "Apoya la parte alta de la espalda en un banco y la barra sobre la cadera.|Sube la cadera hasta quedar recto de rodillas a hombros.|Aprieta un segundo y baja.", "Barbilla hacia el pecho para no arquear la espalda. Pon una almohadilla en la barra."),
        e("Puente de glúteo", "0109", [.gluteo], [.femoral, .lumbar], "cuerpo", 3, 15, 20, 45, 2, "puente", "puente de gluteo|puente", "Túmbate boca arriba con los pies cerca del glúteo.|Sube la cadera apretando.|Aguanta dos segundos y baja.", "Empuja con los talones."),
        e("Patada de glúteo en polea", "0112", [.gluteo], [.femoral], "polea", 3, 12, 15, 60, 3, "patada", "patada de gluteo|patadas de gluteo", "Engancha la tobillera y sujétate a la máquina.|Lleva la pierna atrás sin mover la espalda.|Vuelve despacio y cambia.", "Movimiento corto y apretando."),
        e("Abductores en máquina", "0156", [.gluteo], [], "máquina", 3, 15, 20, 60, 3, "abductor", "abductores|abductor", "Siéntate con las piernas juntas y apoyadas por fuera.|Ábrelas empujando.|Ciérralas despacio.", "Inclínate un poco hacia delante para notar más el glúteo."),
        e("Gemelos", "0282", [.gemelos], [], "máquina", 4, 12, 15, 45, 2, "gemelo", "", "Apoya la punta de los pies en el escalón.|Baja el talón hasta estirar bien.|Sube todo lo que puedas y aguanta un segundo.", "Recorrido completo mejor que mucho peso."),
        e("Gemelos sentado", "0279", [.gemelos], [], "máquina", 3, 15, 20, 45, 3, "gemelo sentado", "gemelos sentado|gemelo sentado", "Sentado con el peso sobre las rodillas.|Baja el talón despacio.|Sube y aprieta arriba.", "Sin rebotar abajo."),
        e("Gemelos de pie con barra", "0281", [.gemelos], [], "barra", 3, 12, 15, 45, 3, "gemelo", "gemelos de pie|gemelos con barra", "Barra en la espalda y pies al ancho de la cadera.|Ponte de puntillas y aguanta un segundo.|Baja despacio.", "Hazlo junto a una pared si pierdes el equilibrio."),
    ]
    private static let centro: [Ejercicio] = [
        e("Abdominales", "0291", [.abdomen], [], "cuerpo", 3, 12, 20, 45, 2, "encoger", "", "Túmbate con las piernas dobladas.|Sube los hombros llevando las costillas hacia la cadera.|Baja despacio sin apoyar del todo.", "No tires del cuello con las manos."),
        e("Crunch en polea", "0288", [.abdomen], [.oblicuos], "polea", 3, 12, 15, 60, 2, "encoger", "crunch en polea|abdominales en polea|abdominal en polea", "Sujeta la cuerda junto a la cabeza.|Encógete llevando los codos hacia los muslos.|Vuelve despacio.", "Dobla la tripa, no la cadera."),
        e("Elevaciones de piernas", "0021", [.abdomen], [.oblicuos], "cuerpo", 3, 10, 15, 45, 1, "piernas", "elevaciones de piernas|elevacion de piernas", "Tumbado en el banco, sujétate por detrás de la cabeza.|Sube las piernas juntas.|Baja despacio sin que lleguen a apoyar.", "Si se arquea la espalda, dobla las rodillas."),
        e("Bicicleta abdominal", "0284", [.abdomen, .oblicuos], [], "cuerpo", 3, 16, 24, 45, 2, "giro", "bicicleta abdominal|abdominales bicicleta", "Tumbado con las piernas en alto.|Lleva el codo hacia la rodilla contraria.|Cambia de lado sin parar.", "Despacio se nota mucho más."),
        e("Plancha", "", [.abdomen], [.oblicuos, .hombro], "cuerpo", 3, 30, 60, 45, 1, "plancha", "", "Apoya antebrazos y puntas de los pies.|Cuerpo recto, abdomen y glúteo apretados.|Aguanta respirando con normalidad.", "Cuando se hunda la cadera, para."),
        e("Plancha lateral", "0113", [.oblicuos], [.abdomen, .hombro], "cuerpo", 3, 20, 45, 45, 2, "plancha", "plancha lateral", "De lado, apoya un antebrazo y el borde del pie.|Sube la cadera hasta quedar recto.|Aguanta y cambia de lado.", "El codo justo debajo del hombro."),
        e("Rueda abdominal", "0286", [.abdomen], [.hombro, .espalda], "barra", 3, 6, 12, 60, 3, "rueda", "rueda abdominal|ab wheel|rueda", "De rodillas, manos en la barra con discos o la rueda.|Rueda hacia delante sin que se hunda la espalda.|Vuelve tirando con el abdomen.", "Ve solo hasta donde controles."),
        e("Inclinaciones laterales", "0294", [.oblicuos], [.lumbar], "mancuernas", 3, 12, 15, 45, 3, "lateral tronco", "inclinaciones laterales|inclinacion lateral|oblicuos", "De pie con una mancuerna en una mano.|Inclínate hacia ese lado.|Sube con el lado contrario y luego cambia.", "Sin girar el cuerpo."),
    ]

    /// en casa, sin material
    private static let sinNada: [Ejercicio] = [
        e("Sentadilla sin peso", "", [.cuadriceps, .gluteo], [.femoral], "cuerpo", 4, 15, 25, 60, 1, "sentadilla", "sentadilla sin peso|sentadillas sin peso|sentadillas al aire", "Pies al ancho de los hombros y brazos al frente.|Baja sentándote atrás en tres segundos.|Sube empujando con todo el pie.", "Si se queda fácil, para dos segundos abajo."),
        e("Zancadas sin peso", "", [.cuadriceps, .gluteo], [.femoral, .aductores], "cuerpo", 3, 12, 20, 60, 1, "zancada", "zancadas sin peso", "Da un paso largo hacia atrás.|Baja hasta que la rodilla casi toque el suelo.|Vuelve empujando con el pie de delante y cambia.", "Agárrate a una silla si pierdes el equilibrio."),
        e("Puente a una pierna", "", [.gluteo, .femoral], [.lumbar], "cuerpo", 3, 10, 15, 60, 1, "puente a una pierna", "puente a una pierna|puente una pierna", "Boca arriba, un pie apoyado y la otra pierna estirada.|Sube la cadera apretando el glúteo.|Baja despacio y cambia.", "La cadera no se tuerce hacia un lado."),
        e("Femoral deslizando", "", [.femoral], [.gluteo], "cuerpo", 3, 8, 12, 75, 2, "curl femoral", "femoral deslizando|curl deslizando", "Boca arriba, talones sobre un trapo en suelo liso.|Sube la cadera y aléjalos despacio.|Tráelos de vuelta sin bajar la cadera.", "Empieza solo con la parte de alejar los pies."),
        e("Flexiones en pica", "", [.hombro], [.triceps, .pecho], "cuerpo", 3, 6, 12, 75, 1, "press hombro", "flexiones en pica|flexion en pica|pike", "Manos en el suelo y cadera arriba, como una V al revés.|Baja la cabeza hacia el suelo entre las manos.|Empuja hasta estirar los brazos.", "Acerca los pies para hacerlo más difícil."),
        e("Flexiones cerradas", "", [.triceps, .pecho], [.hombro], "cuerpo", 3, 6, 12, 75, 2, "press cerrado", "flexiones cerradas|flexiones diamante", "Como una flexión, con las manos juntas bajo el pecho.|Baja con los codos pegados al cuerpo.|Empuja hasta arriba.", "Con las rodillas apoyadas si no salen."),
        e("Superman", "", [.espalda, .lumbar], [.gluteo], "cuerpo", 3, 12, 15, 45, 2, "superman", "superman", "Boca abajo con los brazos estirados.|Levanta a la vez brazos, pecho y piernas.|Lleva los codos hacia las costillas y vuelve.", "Mira al suelo para no forzar el cuello."),
        e("Ángeles boca abajo", "", [.espalda], [.hombro, .trapecio], "cuerpo", 3, 10, 15, 45, 2, "angeles", "angeles boca abajo|angeles", "Boca abajo con los brazos en cruz, sin tocar el suelo.|Llévalos en arco hasta la cadera.|Vuelve despacio.", "Junta los omóplatos todo el rato."),
        e("Gemelos a una pierna", "", [.gemelos], [], "cuerpo", 3, 12, 20, 45, 1, "gemelo", "gemelos a una pierna|gemelo a una pierna|gemelos sin peso", "De pie sobre un escalón, apoyando una sola pierna.|Baja el talón despacio.|Sube todo lo que puedas y cambia.", "Apóyate con un dedo en la pared."),
    ]

    // MARK: qué trabaja cada cosa

    /// 1 si es lo principal, medio si ayuda
    static func trabaja(_ x: Exercise) -> [(Musculo, Double)] {
        if let k = by(x.name) { return k.main.map { ($0, 1) } + k.also.map { ($0, 0.5) } }
        switch x.muscle {
        case "Piernas": return [(.cuadriceps, 1), (.gluteo, 0.5), (.femoral, 0.5)]
        case "Espalda y piernas": return [(.lumbar, 1), (.femoral, 1), (.gluteo, 1)]
        default: return Musculo.allCases.first { $0.name == x.muscle }.map { [($0, 1)] } ?? []
        }
    }
    /// series de cada músculo en esos entrenos
    static func series(_ l: [Workout]) -> [Musculo: Double] {
        var out: [Musculo: Double] = [:]
        for w in l { for x in w.items { for (m, k) in trabaja(x) { out[m, default: 0] += k * Double(max(x.sets, 1)) } } }
        return out
    }
}

// MARK: - Rutinas

/// un ejercicio de la rutina, con lo que toca hacer
struct Tarea: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var sets: Int
    var lo: Int
    var hi: Int
    var rest: Int
    /// lo que te propongo levantar (0: elige tú)
    var kg: Double = 0
    var ejercicio: Ejercicio? { Ejercicios.by(name) }
}

struct Rutina {
    /// gimnasio, mancuernas, casa
    static let sitios: [(id: String, name: String, icon: String)] = [("gimnasio", "Gimnasio", "dumbbell.fill"), ("mancuernas", "Mancuernas", "figure.strengthtraining.traditional"), ("casa", "Sin nada", "house.fill")]
    static func cabe(_ e: Ejercicio, _ sitio: String) -> Bool { sitio == "casa" ? e.gear == "cuerpo" && !["tirón vertical", "lumbar"].contains(e.kind) && e.name != "Fondos" : sitio == "mancuernas" ? ["mancuernas", "cuerpo"].contains(e.gear) : true }

    /// ejercicios para esas zonas: primero los básicos, repartidos y sin repetir movimiento
    static func hacer(_ zonas: [Musculo], minutos: Int, sitio: String, antes: [Workout] = [], semilla: Int = 0, cuerpo b: Cuerpo = Cuerpo(level: "medio")) -> [Tarea] {
        // lo tuyo primero, luego los músculos grandes
        let zs = Musculo.zonas.filter { zonas.contains($0) }.enumerated().sorted { x, y in
            func k(_ m: Musculo) -> Int { (b.focus.contains(m) ? 0 : 2) + (m.grande ? 0 : 1) }
            return (k(x.element), x.offset) < (k(y.element), y.offset)
        }.map(\.element)
        guard !zs.isEmpty else { return [] }
        let tope = min(minutos <= 30 ? 5 : minutos <= 45 ? 7 : minutos <= 60 ? 8 : 10, zs.count == 1 ? (zs[0].grande ? 5 : 4) : 10)
        var out: [Ejercicio] = [], vuelta = 0
        // los que ya haces tienen preferencia: así se ve si subes
        let hechos = semilla == 0 ? Set(antes.flatMap { $0.items.map(\.name) }) : []
        func cola(_ z: Musculo) -> [Ejercicio] {
            Ejercicios.all.filter { e in cabe(e, sitio) && b.fits(e) && e.main.contains { $0.zona == z } }.sorted { a, c in
                // el básico primero; entre iguales, el que tenga la zona como lo principal y luego va rotando
                let x = (facil(a, b), hechos.contains(a.name) ? 0 : 1, a.main.first?.zona == z ? 0 : 1, giro(a, semilla)), y = (facil(c, b), hechos.contains(c.name) ? 0 : 1, c.main.first?.zona == z ? 0 : 1, giro(c, semilla))
                return x < y
            }
        }
        let colas = zs.map(cola)
        while out.count < tope && vuelta < 6 {
            // las zonas grandes repiten antes que las pequeñas
            for (i, z) in zs.enumerated() where out.count < tope && (vuelta == 0 || z.grande || vuelta >= 2 || zs.allSatisfy { !$0.grande }) {
                if let e = colas[i].first(where: { e in !out.contains { $0.kind == e.kind } }) { out.append(e) }
            }
            vuelta += 1
        }
        // si casi no queda nada (sin material o con molestias), se completa con abdomen y glúteo
        for z in [Musculo.abdomen, .gluteo, .pecho] where out.count < 3 { out += cola(z).filter { e in !out.contains { $0.kind == e.kind } }.prefix(3 - out.count) }
        let orden = out.enumerated().sorted { a, b in
            func k(_ e: Ejercicio) -> Int { e.main.first?.zona == .abdomen ? 9 : e.level }
            return (k(a.element), a.offset) < (k(b.element), b.offset)
        }
        var l = orden.map { tarea($0.element, antes, b) }
        // que quepa en el tiempo: primero sobran series de lo menos importante y luego ejercicios
        while minutosDe(l) > minutos + 4 && l.count > 2 {
            if let i = l.lastIndex(where: { $0.sets > 3 }) { l[i].sets -= 1 }
            else if let i = l.lastIndex(where: { $0.sets > 2 }), l.count <= 4 { l[i].sets -= 1 }
            else {
                // el último de una zona que ya tenga otro; si no, el último
                let i = l.indices.last { k in let z = l[k].ejercicio?.main.first?.zona; return l.indices.contains { $0 != k && l[$0].ejercicio?.main.first?.zona == z } } ?? l.count - 1
                l.remove(at: i)
            }
        }
        return l
    }
    /// cinco de calentar, 45 s por serie y los descansos
    static func minutosDe(_ l: [Tarea]) -> Int { l.isEmpty ? 0 : Int((Double(l.reduce(0) { $0 + $1.sets * (45 + $1.rest) }) / 60).rounded()) + 5 }
    private static let sinPeso: Set<String> = ["Sentadilla sin peso", "Zancadas sin peso", "Puente a una pierna", "Femoral deslizando", "Flexiones en pica", "Flexiones cerradas", "Superman", "Ángeles boca abajo", "Gemelos a una pierna"]
    /// cuánto pega contigo (menos es antes): al empezar, máquina y mancuernas; para fuerza, barra; con material, nada de lo de casa
    private static func facil(_ e: Ejercicio, _ b: Cuerpo) -> Int {
        if sinPeso.contains(e.name) { return b.place == "casa" ? e.level : b.place == "mancuernas" ? 3 : 6 }
        if e.name == "Peso muerto" && b.style != "fuerza" { return 2 }
        if b.style == "fuerza" && b.level != "nuevo" { return e.level == 1 && e.gear == "barra" ? 0 : e.level }
        if b.level == "nuevo" { return e.level == 1 ? (e.gear == "máquina" ? 0 : e.gear == "barra" ? 2 : 1) : e.level == 2 && e.gear == "máquina" ? 1 : e.level }
        return e.level
    }
    private static func giro(_ e: Ejercicio, _ s: Int) -> Int { e.name.unicodeScalars.reduce(s % 97 &* 31) { ($0 &* 33 &+ Int($1.value)) % 9973 } }

    /// series, repeticiones y descanso a tu medida
    static func tarea(_ e: Ejercicio, _ antes: [Workout], _ b: Cuerpo = Cuerpo(level: "medio")) -> Tarea {
        var t = Tarea(name: e.name, sets: e.sets, lo: e.reps.lowerBound, hi: e.reps.upperBound, rest: e.rest)
        if b.level == "nuevo" { t.sets = min(t.sets, 3) } else if b.level == "avanzado" && e.level <= 2 { t.sets += 1 }
        if b.focus.contains(where: { z in e.main.contains { $0.zona == z } }) && b.level != "nuevo" { t.sets = min(t.sets + 1, 5) }
        if !e.timed && e.kind != "gemelo" && e.main.first?.zona != .abdomen {
            if b.style == "fuerza" && e.level == 1 && (e.gear == "barra" || e.name == "Prensa") && b.level != "nuevo" { t.lo = 4; t.hi = 6; t.rest = 180 }
            else if b.style == "salud" { t.sets = min(t.sets, 3); t.lo = max(t.lo, 10); t.hi = max(t.hi, 15); t.rest = min(t.rest, 90) }
            else if b.level == "nuevo" { t.lo = max(t.lo, 8); t.hi = max(t.hi, 12) }
        }
        t.kg = propuesta(e, antes, hi: t.hi, lo: t.lo)
        return t
    }

    /// lo de la última vez, y un poco más si la hiciste entera
    static func propuesta(_ e: Ejercicio, _ antes: [Workout], hi: Int? = nil, lo: Int? = nil) -> Double {
        guard let x = antes.sorted(by: { $0.date < $1.date }).last(where: { $0.items.contains { $0.name == e.name && $0.kg > 0 } })?.items.last(where: { $0.name == e.name && $0.kg > 0 }) else { return 0 }
        let hi = hi ?? e.reps.upperBound, lo = lo ?? e.reps.lowerBound
        // si cambian mucho las repeticiones, el peso equivalente
        if x.reps > hi + 3 || (x.reps > 0 && x.reps < lo - 2) { return (x.best / (1 + Double(hi) / 30) / 2.5).rounded(.down) * 2.5 }
        guard x.reps >= hi else { return x.kg }
        return x.kg + (e.each ? 2 : e.gear == "barra" || e.main.contains { [.cuadriceps, .gluteo].contains($0) } ? 2.5 : 5)
    }
    /// parecidos para cambiarlo por otro
    static func otros(_ t: Tarea, sitio: String, menos: [Tarea], cuerpo b: Cuerpo = Cuerpo(level: "medio")) -> [Ejercicio] {
        guard let e = t.ejercicio, let z = e.main.first?.zona else { return [] }
        return Ejercicios.all.filter { x in x.name != e.name && cabe(x, sitio) && b.fits(x) && x.main.contains { $0.zona == z } && !menos.contains { $0.name == x.name } }.sorted { ($0.kind == e.kind ? 0 : 1, $0.level) < ($1.kind == e.kind ? 0 : 1, $1.level) }
    }
}

// MARK: - Entreno en marcha

struct Serie: Codable, Hashable { var kg: Double; var reps: Int }

struct EnCurso: Codable, Hashable {
    struct Fila: Codable, Hashable, Identifiable { var id: String = UUID().uuidString; var kg: Double; var reps: Int; var done = false }
    struct Bloque: Codable, Hashable, Identifiable { var id: String = UUID().uuidString; var tarea: Tarea; var filas: [Fila] }
    var start: Date
    var blocks: [Bloque]
    /// cuándo acaba el descanso
    var restEnd: Date? = nil

    init(_ l: [Tarea], start: Date) {
        self.start = start
        blocks = l.map { t in Bloque(tarea: t, filas: (0..<t.sets).map { _ in Fila(kg: t.kg, reps: t.ejercicio?.timed == true ? t.lo : t.hi) }) }
    }
    var done: Int { blocks.reduce(0) { $0 + $1.filas.filter(\.done).count } }
    var total: Int { blocks.reduce(0) { $0 + $1.filas.count } }

    /// lo hecho de verdad; nil si no hay ninguna serie
    func workout(weight: Double, end: Date) -> Workout? {
        var items: [Exercise] = []
        for b in blocks {
            let f = b.filas.filter { $0.done && $0.reps > 0 }
            guard !f.isEmpty else { continue }
            var x = Exercise(name: b.tarea.name, muscle: b.tarea.ejercicio?.main.first?.name ?? "", sets: f.count)
            if b.tarea.ejercicio?.timed == true { x.minutes = (Double(f.reduce(0) { $0 + $1.reps }) / 6).rounded() / 10 }
            else {
                x.reps = Int((Double(f.reduce(0) { $0 + $1.reps }) / Double(f.count)).rounded()); x.kg = f.map(\.kg).max() ?? 0
                x.series = f.map { Serie(kg: $0.kg, reps: $0.reps) }
            }
            items.append(x)
        }
        guard !items.isEmpty else { return nil }
        // si te dejaste el entreno abierto, cuenta lo que se tarda normalmente
        let n = Double(items.reduce(0) { $0 + $1.sets }), real = end.timeIntervalSince(start) / 60, min = Swift.min(Swift.max(real, 1), n * 5 + 10)
        func num(_ v: Double) -> String { v == v.rounded() ? "\(Int(v))" : String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") }
        let text = items.map { x in x.reps > 0 ? "\(x.name) \(x.sets)x\(x.reps)" + (x.kg > 0 ? " con \(num(x.kg)) kg" : "") : "\(x.name) \(num(x.minutes)) min" }.joined(separator: ", ")
        return Workout(date: Day.str(start), text: text, items: items, minutes: min.rounded(), kcal: (5 * weight * min / 60 / 5).rounded() * 5)
    }
}
