class_name Arma
extends Node3D
## Armas en primera persona: brazos con cinemática inversa, retroceso con muelles, recarga pieza a pieza y cambio entre las que lleves.
signal dispara
signal recargada

## cad: segundos entre tiros · auto · tam/res: cargador y reserva · dano · perd: perdigones · disp: dispersión sin apuntar · ret: retroceso · t: recarga · cer: recorrido del cerrojo
## alt: altura de la mira · ap: distancia al apuntar · zoom: campo de visión al apuntar · boca y eje: punta y altura del cañón · pasa: infectados que atraviesa
const DATOS := {
	"pistola": { "nom": "Percebe P-17", "cad": 0.13, "auto": false, "tam": 17, "res": 119, "dano": 36.0, "perd": 1, "disp": 0.75, "ret": 0.95, "t": 1.55, "t_v": 1.8, "cer": 0.030, "alt": 0.0445, "ap": 0.43, "zoom": 0.80, "boca": 0.133, "eje": 0.025, "pasa": 1, "cad_p": Vector3(0.080, -0.150, -0.56), "exp": Vector3(0.016, 0.034, -0.03), "son": "pistola", "fg": 0.62, "agil": 1.0, "pu": true, "precio": 0 },
	"subfusil": { "nom": "Nécora N-9", "cad": 0.066, "auto": true, "tam": 32, "res": 224, "dano": 27.0, "perd": 1, "disp": 0.85, "ret": 0.62, "t": 1.85, "t_v": 2.2, "cer": 0.040, "alt": 0.0870, "ap": 0.19, "zoom": 0.78, "boca": 0.306, "eje": 0.036, "pasa": 1, "cad_p": Vector3(0.112, -0.150, -0.265), "exp": Vector3(0.022, 0.040, -0.058), "son": "subfusil", "fg": 0.34, "agil": 1.0, "pu": true, "precio": 1000 },
	"sg4": { "nom": "Lonja SG-4", "cad": 0.082, "auto": true, "tam": 30, "res": 210, "dano": 38.0, "perd": 1, "disp": 1.0, "ret": 1.0, "t": 2.05, "t_v": 2.45, "cer": 0.055, "alt": 0.0905, "ap": 0.165, "zoom": 0.72, "boca": 0.51, "eje": 0.034, "pasa": 2, "cad_p": Vector3(0.118, -0.150, -0.275), "exp": Vector3(0.026, 0.040, -0.055), "son": "fusil", "fg": 1.0, "agil": 0.95, "precio": 1400 },
	"escopeta": { "nom": "Cigala 12", "cad": 0.78, "auto": false, "tam": 6, "res": 48, "dano": 30.0, "perd": 9, "disp": 1.0, "ret": 3.3, "t": 0.52, "t_v": 0.52, "cer": 0.060, "alt": 0.0678, "cab": 0.0204, "ap": 0.17, "zoom": 0.80, "boca": 0.575, "eje": 0.036, "pasa": 1, "cad_p": Vector3(0.118, -0.140, -0.265), "exp": Vector3(0.026, 0.036, -0.052), "son": "escopeta", "fg": 1.45, "agil": 0.93, "cartucho": true, "precio": 1500 },
	"precision": { "nom": "Faro F-7", "cad": 0.30, "auto": false, "tam": 10, "res": 70, "dano": 210.0, "perd": 1, "disp": 2.6, "ret": 2.5, "t": 2.35, "t_v": 2.8, "cer": 0.060, "alt": 0.1040, "ap": 0.205, "zoom": 0.24, "boca": 0.72, "eje": 0.035, "pasa": 4, "cad_p": Vector3(0.122, -0.165, -0.270), "exp": Vector3(0.026, 0.040, -0.060), "son": "precision", "fg": 1.35, "agil": 0.88, "mira": true, "precio": 2500 },
	"ametralladora": { "nom": "Bogavante B-60", "cad": 0.098, "auto": true, "tam": 80, "res": 320, "dano": 48.0, "perd": 1, "disp": 1.7, "ret": 1.25, "t": 4.0, "t_v": 4.5, "cer": 0.050, "alt": 0.1030, "ap": 0.20, "zoom": 0.80, "boca": 0.66, "eje": 0.036, "pasa": 3, "cad_p": Vector3(0.130, -0.175, -0.270), "exp": Vector3(0.030, 0.034, -0.070), "son": "ametralladora", "fg": 1.15, "agil": 0.82, "precio": 3000 },
	"buey": { "nom": "Buey U-45", "cad": 0.098, "auto": true, "tam": 25, "res": 200, "dano": 44.0, "perd": 1, "disp": 0.95, "ret": 0.85, "t": 1.95, "t_v": 2.3, "cer": 0.045, "alt": 0.0910, "ap": 0.19, "zoom": 0.78, "boca": 0.352, "eje": 0.036, "pasa": 1, "cad_p": Vector3(0.114, -0.152, -0.265), "exp": Vector3(0.024, 0.040, -0.070), "son": "subfusil", "fg": 0.8, "agil": 0.98, "precio": 1300 },
	"asalto": { "nom": "Centollo C-47", "cad": 0.1, "auto": true, "tam": 30, "res": 240, "dano": 52.0, "perd": 1, "disp": 1.15, "ret": 1.3, "t": 2.2, "t_v": 2.65, "cer": 0.060, "alt": 0.0790, "ap": 0.19, "zoom": 0.76, "boca": 0.532, "eje": 0.034, "pasa": 2, "cad_p": Vector3(0.118, -0.145, -0.275), "exp": Vector3(0.026, 0.041, -0.012), "son": "asalto", "fg": 1.1, "agil": 0.94, "precio": 1800 },
	"tambor": { "nom": "Langosta L-12", "cad": 0.2, "auto": true, "tam": 20, "res": 100, "dano": 25.0, "perd": 8, "disp": 1.0, "ret": 2.0, "t": 2.9, "t_v": 3.3, "cer": 0.070, "alt": 0.0965, "ap": 0.20, "zoom": 0.80, "boca": 0.59, "eje": 0.042, "pasa": 1, "cad_p": Vector3(0.128, -0.165, -0.265), "exp": Vector3(0.028, 0.044, -0.074), "son": "escopeta", "fg": 1.4, "agil": 0.86, "precio": 3000 },
	"cachalote": { "nom": "Cachalote M-50", "cad": 0.62, "auto": false, "tam": 6, "res": 48, "dano": 620.0, "perd": 1, "disp": 3.2, "ret": 4.0, "t": 2.9, "t_v": 3.4, "cer": 0.090, "alt": 0.1240, "ap": 0.215, "zoom": 0.20, "boca": 0.89, "eje": 0.042, "pasa": 8, "cad_p": Vector3(0.130, -0.180, -0.270), "exp": Vector3(0.028, 0.046, -0.086), "son": "precision", "fg": 1.8, "agil": 0.80, "mira": true, "precio": 4000 },
	"medusa": { "nom": "Medusa M-1", "cad": 0.42, "auto": false, "tam": 12, "res": 72, "dano": 900.0, "perd": 1, "disp": 0.5, "ret": 1.5, "t": 2.3, "t_v": 2.6, "cer": 0.020, "alt": 0.0860, "ap": 0.24, "zoom": 0.80, "boca": 0.44, "eje": 0.042, "pasa": 1, "cad_p": Vector3(0.120, -0.158, -0.270), "exp": Vector3(0.024, 0.046, 0.060), "son": "medusa", "fg": 0.0, "agil": 0.95, "rayo": true, "precio": 0 },
}
const ORDEN := ["pistola", "subfusil", "buey", "sg4", "asalto", "escopeta", "tambor", "precision", "cachalote", "ametralladora", "medusa"]
var mochila: Array = []      # [{n, car, res}]
var cual := 0
var fuera := 0.0             # rato con las manos ocupadas: beber o esperar a la forja
var _fu := 0.0
var cargador: int:
	get: return mochila[cual].car
	set(x): mochila[cual].car = x
var reserva: int:
	get: return mochila[cual].res
	set(x): mochila[cual].res = x
var j: Jugador
var _d: Dictionary           # datos del arma en la mano
var malla := {}
var _mod := {}
var br := []                 # [derecho, izquierdo]
var ag := {}
var _cad := 0.0
var _cad_r := 1.0
var rec := -1.0
var rec_vacio := false
var apunta := 0.0
var sprint := 0.0
## por arma: hombro y hacia dónde cae el codo, derecho e izquierdo. Medidos con prueba_arma.gd para que la muñeca no se parta
const HOMBROS := {
	"pistola": [Vector3(0.18, -0.20, 0.18), Vector3(0.5, -1.0, 0.1), Vector3(-0.17, -0.20, 0.18), Vector3(-0.4, -1.0, 0.1)],
	"subfusil": [Vector3(0.22, -0.18, 0.4), Vector3(1.0, 0.2, 0.1), Vector3(-0.1, -0.18, 0.3), Vector3(-0.1, -1.0, 0.1)],
	"sg4": [Vector3(0.22, -0.18, 0.4), Vector3(1.0, 0.2, 0.1), Vector3(-0.31, -0.26, 0.15), Vector3(-1.2, -0.3, 0.1)],
	"escopeta": [Vector3(0.16, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.31, -0.26, 0.1), Vector3(-1.2, -0.3, 0.1)],
	"precision": [Vector3(0.19, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.28, -0.26, 0.15), Vector3(-1.2, -0.3, 0.1)],
	"ametralladora": [Vector3(0.16, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.31, -0.3, 0.1), Vector3(-1.2, -0.3, 0.1)],
	"asalto": [Vector3(0.19, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.28, -0.26, 0.15), Vector3(-1.0, 0.2, 0.1)],
	"tambor": [Vector3(0.19, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.31, -0.26, 0.1), Vector3(-1.2, -0.3, 0.1)],
	"buey": [Vector3(0.19, -0.22, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.31, -0.3, 0.15), Vector3(-1.0, 0.2, 0.1)],
	"cachalote": [Vector3(0.19, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.28, -0.26, 0.05), Vector3(-1.2, -0.3, 0.1)],
	"medusa": [Vector3(0.22, -0.18, 0.35), Vector3(1.0, 0.2, 0.1), Vector3(-0.28, -0.26, 0.15), Vector3(-1.0, 0.2, 0.1)] }
static var prueba_h := []
static var prueba_s := []   # postura al correr que prueba prueba_arma.gd
var golpe := -1.0
var sacar := 0.0
var _guarda := -1.0          # bajando el arma para cambiar
var _sig := 0
var bomba := 9.0             # corredera de la escopeta
var luz: OmniLight3D
var fogo: MeshInstance3D
var foco: SpotLight3D
var _fg := 0.0
var _cer := 0.0
# muelles: valor y velocidad
var r_pos := Vector3.ZERO; var v_pos := Vector3.ZERO
var r_rot := Vector3.ZERO; var v_rot := Vector3.ZERO
var ba := Vector2.ZERO; var vba := Vector2.ZERO      # balanceo al mirar
var ine := Vector3.ZERO; var v_ine := Vector3.ZERO   # inercia al arrancar, frenar y caer
var _seg := 0
var calor := 0.0
var _mats: Array[StandardMaterial3D] = []
var _hechos := {}
var cam_rot := Vector3.ZERO  # lo que la cabeza acompaña al arma
var _tt := 0.0
var _ocio := 0.0             # rato sin hacer nada: mira el arma
var _estreno := -1.0         # la primera vez que la sacas, la montas
var _lado := 1.0
var _aire := false
var _viejo := {}             # cargador vacío que cae: {m, v, w}
var _caen := {}
## posturas del arma: [momento, desplazamiento, giro]; entre una y otra pasa sin pararse
const K_REC := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.13, Vector3(0.002, -0.014, 0.008), Vector3(-0.06, -0.02, 0.07)], [0.34, Vector3(-0.030, 0.096, -0.015), Vector3(0.30, 0.08, -0.48)], [0.47, Vector3(-0.036, 0.072, -0.006), Vector3(0.22, 0.13, -0.62)], [0.80, Vector3(-0.036, 0.104, -0.020), Vector3(0.37, 0.05, -0.70)], [1.08, Vector3(-0.034, 0.108, -0.022), Vector3(0.34, 0.12, -0.58)], [1.24, Vector3(-0.032, 0.130, -0.028), Vector3(0.45, 0.10, -0.54)], [1.42, Vector3(-0.030, 0.098, -0.014), Vector3(0.29, 0.09, -0.47)], [1.66, Vector3(-0.010, 0.026, 0.006), Vector3(0.06, 0.01, -0.08)], [1.84, Vector3(0.002, -0.009, 0.003), Vector3(-0.035, 0.0, 0.045)], [2.05, Vector3.ZERO, Vector3.ZERO]]
const K_VACIO := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.14, Vector3(-0.010, 0.030, 0.004), Vector3(0.10, 0.06, -0.24)], [0.30, Vector3(-0.004, 0.078, -0.010), Vector3(0.26, -0.12, 0.30)], [0.40, Vector3(-0.010, 0.070, -0.004), Vector3(0.22, -0.08, 0.22)], [0.72, Vector3(-0.036, 0.100, -0.020), Vector3(0.36, 0.06, -0.68)], [1.08, Vector3(-0.034, 0.108, -0.022), Vector3(0.34, 0.12, -0.58)], [1.24, Vector3(-0.032, 0.130, -0.028), Vector3(0.45, 0.10, -0.52)], [1.44, Vector3(-0.026, 0.092, -0.004), Vector3(0.20, 0.17, -0.30)], [1.63, Vector3(-0.024, 0.088, 0.020), Vector3(0.25, 0.20, -0.34)], [1.73, Vector3(-0.022, 0.082, -0.016), Vector3(0.12, 0.13, -0.22)], [2.02, Vector3(-0.012, 0.034, 0.004), Vector3(0.07, 0.03, -0.06)], [2.24, Vector3(0.002, -0.010, 0.003), Vector3(-0.04, 0.0, 0.05)], [2.45, Vector3.ZERO, Vector3.ZERO]]
const K_MIRA := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.55, Vector3(-0.050, 0.060, -0.010), Vector3(0.20, 0.55, -0.50)], [1.25, Vector3(-0.056, 0.066, -0.014), Vector3(0.26, 0.62, -0.62)], [1.80, Vector3(-0.050, 0.040, 0.000), Vector3(0.12, -0.18, 0.46)], [2.50, Vector3(-0.054, 0.046, -0.004), Vector3(0.16, -0.24, 0.54)], [3.05, Vector3(0.002, -0.008, 0.002), Vector3(-0.03, 0.02, 0.04)], [3.30, Vector3.ZERO, Vector3.ZERO]]
const K_GOLPE := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.075, Vector3(0.040, -0.010, 0.075), Vector3(-0.10, -0.30, -0.22)], [0.145, Vector3(-0.100, 0.055, -0.215), Vector3(0.22, 1.10, 0.80)], [0.20, Vector3(-0.115, 0.050, -0.190), Vector3(0.18, 1.18, 0.92)], [0.36, Vector3(-0.060, -0.020, -0.020), Vector3(-0.10, 0.50, 0.40)], [0.50, Vector3(0.006, -0.012, 0.010), Vector3(-0.06, -0.05, -0.04)], [0.60, Vector3.ZERO, Vector3.ZERO]]
const K_GOLPE2 := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.08, Vector3(-0.045, 0.060, 0.060), Vector3(0.45, 0.35, 0.50)], [0.15, Vector3(-0.020, -0.030, -0.230), Vector3(-0.40, 0.30, -0.95)], [0.21, Vector3(0.000, -0.055, -0.205), Vector3(-0.50, 0.22, -1.05)], [0.38, Vector3(0.004, -0.050, -0.030), Vector3(-0.18, 0.05, -0.36)], [0.52, Vector3(0.0, 0.006, 0.006), Vector3(0.04, 0.0, 0.04)], [0.60, Vector3.ZERO, Vector3.ZERO]]
static func _cur(K: Array, u: float) -> Array:
	var n = K.size(); if u <= K[0][0]: return [K[0][1], K[0][2]]
	if u >= K[n - 1][0]: return [K[n - 1][1], K[n - 1][2]]
	var i = 0
	while u > K[i + 1][0]: i += 1
	var t0: float = K[i][0]; var t1: float = K[i + 1][0]; var h = t1 - t0; var x = (u - t0) / h; var o = []
	for c in [1, 2]:
		var a: Vector3 = K[i][c]; var b: Vector3 = K[i + 1][c]; var ma = Vector3.ZERO if i == 0 else (b - K[i - 1][c]) / (t1 - float(K[i - 1][0])); var mb = Vector3.ZERO if i + 2 >= n else ((K[i + 2][c] as Vector3) - a) / (float(K[i + 2][0]) - t0)
		var x2 = x * x; var x3 = x2 * x; o.append(a * (2 * x3 - 3 * x2 + 1) + ma * h * (x3 - 2 * x2 + x) + b * (3 * x2 - 2 * x3) + mb * h * (x3 - x2))
	return o
func paso(fz: float) -> void: _lado = -_lado; v_pos += Vector3(0.10 * _lado, -0.42, 0.10) * fz * (1.0 - 0.8 * apunta); v_rot += Vector3(-0.75, 0.25 * _lado, 0.55 * _lado) * fz * (1.0 - 0.85 * apunta)
func salta() -> void: v_pos += Vector3(0, -0.75, 0.15); v_rot += Vector3(1.3, 0, -0.7); _ocio = 0
func aterriza(v: float) -> void: var f = clampf(v / 6.0, 0.15, 1.4); v_pos += Vector3(0.10, -2.1, 0.25) * f; v_rot += Vector3(-3.2, 0.5, 1.9) * f; _ocio = 0
func duele(l: float) -> void: v_pos += Vector3(0.7 * l, -0.7, 0.8); v_rot += Vector3(2.4, 1.6 * l, 2.6 * l); _ocio = 0

func _ready() -> void:
	for n in ORDEN:
		var a: Node3D = load("res://assets/armas/" + n + ".glb").instantiate(); add_child(a); a.visible = false; var M := { "nodo": a, "ag": JSON.parse_string(FileAccess.get_file_as_string("res://assets/armas/agarre_" + n + ".json")), "m": {} }
		for p in ["arma", "cerrojo", "tirador", "gatillo", "cargador", "lente", "brillo"]:
			var x = a.find_child(p, true, false); if x == null: continue
			M.m[p] = x
			if p == "lente": var l = ShaderMaterial.new(); l.shader = _visor(); x.material_override = l; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif p == "brillo": _mat(x); _luce(x)
			else: _mat(x)
		_mod[n] = M
		if n != "escopeta": var cv = (M.m.cargador as MeshInstance3D).duplicate(); add_child(cv); cv.visible = false; _caen[n] = cv
	for k in 2:
		var g: Node3D = load("res://assets/armas/" + ["brazo_d", "brazo_i"][k] + ".glb").instantiate(); add_child(g); var s: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]; g.transform = Transform3D(); _mat(g.find_children("*", "MeshInstance3D", true, false)[0])
		var d = { "sk": s, "ix": {}, "L": {} }
		for b in s.get_bone_count(): var n = String(s.get_bone_name(b)); n = "brazo" if n.begins_with("brazo") else n; d.ix[n] = b; d.L[n] = s.get_bone_global_rest(b)
		br.append(d)
	luz = OmniLight3D.new(); luz.omni_range = 11; luz.light_color = Color(1, 0.66, 0.34); luz.light_energy = 0; luz.shadow_enabled = false; add_child(luz)
	fogo = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = Vector2(1, 1); fogo.mesh = q; var f = ShaderMaterial.new(); f.shader = _fogonazo(); fogo.material_override = f; fogo.visible = false; fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fogo)
	foco = SpotLight3D.new(); foco.spot_range = 24; foco.spot_angle = 27; foco.spot_angle_attenuation = 0.8; foco.spot_attenuation = 0.9; foco.light_color = Color(0.90, 0.96, 1); foco.light_energy = 3.2; foco.position = Vector3(-0.045, 0.02, -0.30); foco.shadow_enabled = Ajustes.ultra(); foco.shadow_bias = 0.04; foco.visible = false; add_child(foco)
	if mochila.is_empty(): mochila = [nueva("pistola")]
	_monta()

static func nueva(n: String) -> Dictionary: return { "n": n, "car": DATOS[n].tam, "res": DATOS[n].res }
func nombre() -> String: return mochila[cual].n
## Los datos del arma, contando si ha pasado por la forja
func datos(i: int) -> Dictionary: var m = mochila[i]; return _forjada(m.n) if m.get("forja", false) else DATOS[m.n]
const FORJA := { "pistola": ["Percebe Rey", 2.6, 1.5], "subfusil": ["Nécora Reina", 2.1, 1.6], "sg4": ["Subasta Final", 2.0, 1.5], "escopeta": ["Cigala Real", 2.0, 1.7], "precision": ["Luz de Costa", 2.4, 1.5], "ametralladora": ["Bogavante Azul", 1.9, 1.5], "buey": ["Buey de Mar", 2.1, 1.6], "asalto": ["Centollo Imperial", 2.0, 1.5], "tambor": ["Langosta Termidor", 1.9, 1.6], "cachalote": ["Moby", 2.2, 1.7], "medusa": ["Carabela", 2.5, 1.7] }
static var _fj := {}
static func _forjada(n: String) -> Dictionary:
	if _fj.has(n): return _fj[n]
	var d = DATOS[n].duplicate(); var f = FORJA.get(n, [d.nom + " II", 2.0, 1.5]); d.nom = f[0]; d.dano *= f[1]; d.tam = int(d.tam * f[2]); d.res = d.tam * 8; d.pasa += 1; d.ret *= 0.85; _fj[n] = d; return d
func forja(i: int) -> void:
	var m = mochila[i]; m.forja = true; var d = datos(i); m.car = d.tam; m.res = d.res; m.erase("vista"); if i == cual: _monta()
## La marca de la forja: vetas al rojo que recorren el metal
static var _veta: StandardMaterial3D
func _pinta_forja(si: bool) -> void:
	if _veta == null:
		var r = FastNoiseLite.new(); r.noise_type = FastNoiseLite.TYPE_CELLULAR; r.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB; r.frequency = 0.018; r.fractal_type = FastNoiseLite.FRACTAL_NONE; var g = Gradient.new(); g.set_color(0, Color(1, 0.55, 0.16, 1)); g.set_color(1, Color(0.25, 0.02, 0, 0)); g.add_point(0.05, Color(1, 0.22, 0.03, 0.6)); g.set_offset(2, 0.13)
		var x = NoiseTexture2D.new(); x.noise = r; x.seamless = true; x.width = 512; x.height = 512; x.color_ramp = g; x.generate_mipmaps = true; _veta = StandardMaterial3D.new(); _veta.albedo_texture = x; _veta.albedo_color = Color(0.85, 0.85, 0.85); _veta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _veta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _veta.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _veta.uv1_triplanar = true; _veta.uv1_scale = Vector3.ONE * 7.0
		_veta.use_z_clip_scale = true; _veta.z_clip_scale = 0.12; _veta.use_fov_override = true; _veta.fov_override = 58.0
	for m in _mod[nombre()].nodo.find_children("*", "MeshInstance3D", true, false): if String(m.name) != "lente" and not "mira" in String(m.name): m.material_overlay = _veta if si else null
## Beber: la izquierda sube la botella a la boca, con el mismo agarre que la empuñadura delantera de la Nécora
var _beb := -1.0
var _bot: Node3D
const K_BEBE := [[0.18, Vector3(-0.17, -0.46, -0.32), Vector3(0.1, 0, -0.2)], [0.55, Vector3(-0.085, -0.165, -0.36), Vector3(0.12, 0.25, -0.12)], [0.80, Vector3(-0.070, -0.150, -0.34), Vector3(0.25, 0.15, -0.10)], [1.05, Vector3(-0.012, -0.135, -0.265), Vector3(1.45, 0, 0)], [1.30, Vector3(-0.006, -0.112, -0.258), Vector3(1.80, 0, 0.04)], [1.52, Vector3(-0.008, -0.108, -0.262), Vector3(1.92, 0, 0.02)], [1.72, Vector3(-0.10, -0.20, -0.33), Vector3(0.6, 0.1, -0.2)], [1.98, Vector3(-0.22, -0.50, -0.30), Vector3(0.2, 0, -0.5)]]
func bebe(col: Color) -> void:
	if _bot == null:
		_bot = Node3D.new(); add_child(_bot)
		for q in [[[[0.0, -0.075], [0.019, -0.074], [0.0205, -0.068], [0.0205, 0.030], [0.0165, 0.055], [0.0085, 0.080], [0.0085, 0.112], [0.0, 0.112]], Color.WHITE, 0.12, 0.0], [[[0.0208, -0.040], [0.0210, -0.038], [0.0210, 0.014], [0.0208, 0.016]], Color(0.86, 0.83, 0.74), 0.8, 0.0], [[[0.0094, 0.100], [0.0098, 0.102], [0.0098, 0.113], [0.0, 0.114]], Color(0.80, 0.62, 0.28), 0.3, 0.9]]:
			var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N = 20; var P = q[0]
			for i in P.size(): for k in N + 1: var a = TAU * k / N; st.set_uv(Vector2(float(k) / N, float(i) / P.size())); st.add_vertex(Vector3(cos(a) * P[i][0], P[i][1], sin(a) * P[i][0]))
			for i in P.size() - 1: for k in N: var o = i * (N + 1) + k; for z in [o, o + N + 1, o + 1, o + 1, o + N + 1, o + N + 2]: st.add_index(z)
			st.generate_normals(); var m = StandardMaterial3D.new(); m.albedo_color = q[1]; m.roughness = q[2]; m.metallic = q[3]; m.cull_mode = BaseMaterial3D.CULL_DISABLED; st.set_material(m); var x = MeshInstance3D.new(); x.mesh = st.commit(); _bot.add_child(x); _mat(x)
	var s: StandardMaterial3D = (_bot.get_child(0) as MeshInstance3D).get_surface_override_material(0); s.albedo_color = Color(col.r * 0.40, col.g * 0.40, col.b * 0.40); s.emission_enabled = true; s.emission = col; s.emission_energy_multiplier = 0.06; _beb = 0.0; fuera = 2.1
func tiene(n: String) -> int:
	for i in mochila.size(): if mochila[i].n == n: return i
	return -1
## Coge un arma: ocupa el hueco libre o cambia la de la mano
func coge(n: String, huecos := 2) -> void:
	var i = tiene(n); if i >= 0: mochila[i].res = datos(i).res; cambia(i); return
	if mochila.size() < huecos: mochila.append(nueva(n)); cambia(mochila.size() - 1)
	else: mochila[cual] = nueva(n); _monta()
func _monta() -> void:
	for n in _mod: _mod[n].nodo.visible = false
	var M = _mod[nombre()]; _d = datos(cual); _pinta_forja(mochila[cual].get("forja", false)); M.nodo.visible = true; malla = M.m; ag = M.ag; rec = -1; golpe = -1; bomba = 9.0; _hechos = {}; _cad = 0.1; sacar = 0.42; _seg = 0; _cer = 0; _ocio = 0; _estreno = -1.0
	if not mochila[cual].has("vista"): mochila[cual].vista = true; _estreno = 0.0
	var p = Vector3(0, _d.eje, -_d.boca); fogo.position = p + Vector3(0, 0, -0.035); luz.position = p + Vector3(0, 0, -0.10)
func cambia(i: int) -> void:
	if i == cual or i < 0 or i >= mochila.size() or fuera > 0: return
	_sig = i; if _guarda < 0: _guarda = 0.0; rec = -1; Sonido.toca("load1", -20, 0.8)

func _mat(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 12; m.extra_cull_margin = 2.0
	for i in m.mesh.get_surface_count():
		var s: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate(); s.use_z_clip_scale = true; s.z_clip_scale = 0.12; s.use_fov_override = true; s.fov_override = 58.0; s.rim_enabled = true; s.rim = 0.25; s.rim_tint = 0.4; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.set_surface_override_material(i, s); _mats.append(s)

## El cristal encendido de la Medusa
var _br_m: StandardMaterial3D
func _luce(x: MeshInstance3D) -> void: var s: StandardMaterial3D = x.get_surface_override_material(0); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(0.35, 2.0, 2.4); var n = FastNoiseLite.new(); n.frequency = 0.012; n.fractal_octaves = 3; var t = NoiseTexture2D.new(); t.noise = n; t.seamless = true; t.width = 256; t.height = 256; s.albedo_texture = t; s.uv1_triplanar = true; s.uv1_scale = Vector3.ONE * 14.0; _br_m = s
func _visor() -> Shader:
	var s = Shader.new(); s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float fov = 58.0;\nuniform float enc = 1.0;\nvoid vertex(){ mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(fov) * 0.5); p[0][0] *= f / abs(p[1][1]); p[1][1] = f * sign(p[1][1]); vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION = p * v; POSITION.z = mix(POSITION.w, POSITION.z, 0.12); }\nvarying vec3 q;\nvoid fragment(){ vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 ej = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 0.0, -1.0)); vec3 up = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0)); vec3 la = cross(ej, up); vec2 a = vec2(dot(v, la), dot(v, up)) / max(dot(v, ej), 0.01); float r = length(a) * 1000.0; float d = smoothstep(2.6, 1.5, r) + 0.75 * smoothstep(1.5, 0.6, abs(r - 21.0)) * step(0.18, abs(fract(atan(a.y, a.x) / 1.5708 + 0.5) - 0.5) * 2.0 + 0.0); ALBEDO = vec3(1.0, 0.10, 0.05) * 3.2 * d * enc + vec3(0.02, 0.035, 0.04) * 0.35; ALPHA = 1.0; }"; return s
func _fogonazo() -> Shader:
	var s = Shader.new(); s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float sem = 0.0;\nuniform float tam = 1.0;\nuniform float fov = 58.0;\nfloat h(float n){ return fract(sin(n) * 43758.5453); }\nfloat no(float x){ float i = floor(x); float f = fract(x); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }\nvoid vertex(){ mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(fov) * 0.5); p[0][0] *= f / abs(p[1][1]); p[1][1] = f * sign(p[1][1]); vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); c.xy += VERTEX.xy * 0.34 * tam * (0.8 + 0.5 * h(sem)); POSITION = p * c; POSITION.z = mix(POSITION.w, POSITION.z, 0.12); }\nvoid fragment(){ vec2 u = UV * 2.0 - 1.0; float r = length(u); float a = atan(u.y, u.x) + sem * 3.0; float pu = 0.0; for (int i = 0; i < 5; i++) { float c = float(i) * 1.2566 + (h(sem + float(i)) - 0.5) * 0.6; float d = abs(mod(a - c + 3.14159, 6.28318) - 3.14159); pu += smoothstep(0.30, 0.0, d) * smoothstep(0.55 + 0.45 * h(sem * 2.0 + float(i)), 0.0, r); } float n = smoothstep(0.34, 0.0, r); float k = pu * (0.6 + 0.5 * no(a * 9.0 + r * 14.0)) + n * 2.0; ALBEDO = mix(vec3(1.0, 0.34, 0.08), vec3(1.0, 0.88, 0.62), clamp(k, 0.0, 1.0)) * k * 3.5 * smoothstep(1.0, 0.7, r); ALPHA = 1.0; }"; return s

func puede() -> bool: return _fu < 0.05 and rec < 0 and golpe < 0 and sacar <= 0.05 and sprint < 0.35 and _guarda < 0 and not (_estreno >= 0 and _estreno < 0.62)
func recarga() -> void:
	if rec >= 0 or cargador >= _d.tam or reserva <= 0 or golpe >= 0 or _guarda >= 0 or bomba < 0.5 or fuera > 0: return
	rec = 0; rec_vacio = cargador == 0; _hechos = {}; _estreno = -1.0
func _una(k: String, u: float, t: float, son: String, db := -6.0, tono := 1.0) -> bool:
	if u >= t and not _hechos.has(k): _hechos[k] = true; if son != "": Sonido.toca(son, db, tono); return true
	return false
func culatazo() -> bool:
	if golpe >= 0 or sacar > 0.1 or _guarda >= 0 or _fu > 0.05: return false
	golpe = 0; rec = -1; _hechos = {}; _estreno = -1.0; _lado = -_lado; return true

func tira(dt: float, gatillo: bool, recien: bool) -> void:
	_cad -= dt
	if not gatillo: _seg = 0
	if recien and rec >= 0 and _d.has("cartucho") and cargador > 0: rec = -1; sacar = 0.12     # la escopeta deja de cargar para disparar
	if recien: _pide = 0.16
	else: _pide -= dt
	if (gatillo and _d.auto or _pide > 0) and puede() and _cad <= 0:
		_pide = 0
		if cargador <= 0:
			if recien: Sonido.toca("dryfire", -4)
			recarga(); return
		_cad = maxf(_cad, -dt) + _d.cad * (0.75 if _bebe("doble") else 1.0); _cad_r = _d.cad; cargador -= 1; _seg += 1; calor = minf(1.0, calor + 0.17 * minf(_d.ret, 1.5))
		var ap = lerpf(1.0, 0.55, apunta) * _d.ret; v_pos += Vector3(randf_range(-0.12, 0.12), 0.10, 1.55) * ap; v_rot += Vector3(randf_range(1.5, 2.3), randf_range(-0.9, 0.9), randf_range(-1.8, 1.8)) * ap; _fg = 1.0 + dt / 0.045
		if _d.has("cartucho"): bomba = 0.0; _hechos = {}
		else: _cer = _d.cer
		(fogo.material_override as ShaderMaterial).set_shader_parameter("sem", randf() * 90.0); dispara.emit()
func _bebe(n: String) -> bool: return j != null and j.bebidas.has(n)
var _pide := 0.0
var _seca := false

static func _s(a: float, b: float, x: float) -> float: var t = clampf((x - a) / (b - a), 0, 1); return t * t * t * (t * (t * 6 - 15) + 10)
static func _pico(a: float, m: float, b: float, x: float) -> float: return _s(a, m, x) * (1.0 - _s(m, b, x))

## fase: media vuelta por paso · an: cuánto se nota el paso (0 quieto, 1 andando, 1,5 corriendo) · vl: velocidad en ejes de la mirada
func anima(dt: float, giro: Vector2, fase: float, an: float, vl: Vector3, t: float, quiere_ap: bool, corre: bool, agach: float) -> void:
	apunta = move_toward(apunta, 1.0 if quiere_ap and rec < 0 and golpe < 0 and sprint < 0.4 and _guarda < 0 and sacar < 0.2 else 0.0, dt / (0.19 if not _d.has("mira") else 0.27)); sprint = move_toward(sprint, 1.0 if corre and rec < 0 and golpe < 0 and _guarda < 0 else 0.0, dt / 0.26); calor = maxf(0, calor - dt * 0.8); bomba += dt; _tt = t
	if an > 0.25 or quiere_ap or giro.length() > 0.02 or rec >= 0 or golpe >= 0 or _guarda >= 0 or sacar > 0 or _cad > -0.5 or agach > 0.05: _ocio = maxf(0.0, _ocio - dt * 9.0) if _ocio > 9.0 and _ocio < 12.4 else 0.0
	else: _ocio += dt; if _ocio > 26.0: _ocio = 0.0
	if _guarda >= 0:
		_guarda += dt; if _guarda >= 0.20: _guarda = -1.0; cual = _sig; _monta()
	else: sacar = maxf(0, sacar - dt)
	var n = clampi(int(ceil(dt / 0.006)), 1, 12); var h = dt / n; var obj = Vector3(clampf(-vl.x * 0.0030, -0.014, 0.014), clampf(-vl.y * 0.006, -0.035, 0.030), clampf(-vl.z * 0.0026, -0.012, 0.012))
	for i in n:
		v_pos += (-r_pos * 340.0 - v_pos * 25.0) * h; r_pos += v_pos * h; v_rot += (-r_rot * 300.0 - v_rot * 21.0) * h; r_rot += v_rot * h; vba += (giro * 0.8 - ba * 130.0 - vba * 18.0) * h; ba += vba * h; v_ine += ((obj - ine) * 70.0 - v_ine * 12.5) * h; ine += v_ine * h
	if _br_m and _d.has("rayo"): _br_m.uv1_offset = Vector3(0, t * 0.35, t * 0.8); _br_m.albedo_color = Color(0.35, 2.0, 2.4) * (0.75 + 0.25 * sin(t * 5.0) + 1.6 * _fg) * lerpf(0.25, 1.0, float(cargador) / float(_d.tam))
	ba = ba.limit_length(0.075); _cer = move_toward(_cer, _d.cer if cargador == 0 and rec < 0 and not _d.has("cartucho") else 0.0, dt * 1.3)
	var A = _s(0, 1, apunta); var S = _s(0, 1, sprint); var libre = 1.0 - A * 0.90
	var pos = (_d.cad_p as Vector3).lerp(Vector3(0, -_d.alt, -_d.ap), A); var rot = Vector3(_d.get("cab", 0.0) * A, 0, 0)
	# paso: un ocho tumbado, el arma va un pelín por detrás del cuerpo
	var f = fase - 0.35; var am = an * libre * Ajustes.v.balanceo; var mx = lerpf(0.0052, 0.0170, S); var my = lerpf(0.0034, 0.0085, S)
	pos += Vector3(sin(f) * mx, -cos(f * 2.0) * my, 0) * am; rot += Vector3(cos(f * 2.0 - 0.5) * lerpf(0.0035, 0.011, S), sin(f) * lerpf(0.0045, 0.020, S), sin(f - 0.4) * lerpf(0.0070, 0.022, S)) * am
	pos += Vector3(0.010, -0.013, 0.006) * sin(A * PI); rot += Vector3(-0.03, 0.05, -0.11) * sin(A * PI)   # al apuntar sube en arco, no en línea recta
	if _ocio > 9.0 and _ocio < 12.3: var q = _cur(K_MIRA, _ocio - 9.0); pos += q[0]; rot += q[1]
	# respiración
	pos += Vector3(sin(t * 0.75) * 0.0010, sin(t * 1.5) * 0.0018, 0) * libre + Vector3(sin(t * 0.7), sin(t * 1.45), 0) * 0.00022 * A; rot += Vector3(sin(t * 1.5 - 0.6) * 0.0035, sin(t * 0.75) * 0.0025, 0) * libre
	pos += Vector3(-ba.x * 0.34, ba.y * 0.28, 0) * libre + ine * libre + r_pos * 0.030; rot += Vector3(ba.y * 0.8, -ba.x * 1.0, ba.x * 1.1) * (1.0 - A * 0.75) + Vector3(ine.y * 1.6, 0, ine.x * 2.6) * libre + r_rot * Vector3(0.030, 0.022, 0.030)
	if not prueba_s.is_empty(): pos += prueba_s[0] * S; rot += prueba_s[1] * S
	elif nombre() == "pistola": pos += Vector3(-0.045, -0.030, 0.045) * S; rot += Vector3(0.50, 0.08, 0.10) * S   # cañón arriba y recogida al pecho: las muñecas siguen al antebrazo
	else: pos += Vector3(-0.045, 0.012, 0.015) * S; rot += Vector3(-0.20, 0.68, 0.32) * S
	pos.y -= 0.012 * agach * (1 - A); rot.z += 0.10 * agach * (1 - A)
	var e = _s(0, 0.42, sacar) if _guarda < 0 else _s(0, 0.20, _guarda); fuera = maxf(0, fuera - dt); _fu = move_toward(_fu, 1.0 if fuera > 0 else 0.0, dt / 0.24); e = maxf(e, _s(0, 1, _fu)); pos += Vector3(0.02, -0.24, 0.05) * e; rot += Vector3(-0.9, 0.35, 0.3) * e
	# ---- recarga
	var bi = 0.0; var baja = Vector3.ZERO; var suelta = false; var reten = 0.0; var rz = 0.0; var cor = 0.0; var ver_c = not _d.has("cartucho"); var palma = 0.0; var puesto = false
	if rec >= 0 and _d.has("cartucho"):   # cartucho a cartucho
		rec += dt * (1.8 if _bebe("rapida") else 1.0); var c = rec - 0.30; var k = _s(0.0, 0.30, rec); var tc: float = _d.t
		if c >= tc:
			rec -= tc; _hechos = {}; if cargador >= _d.tam or reserva <= 0: rec = -1; sacar = 0.14; if rec_vacio: bomba = 0.0; _hechos = {}
		if rec >= 0:
			pos += Vector3(-0.030, 0.085, -0.010) * k; rot += Vector3(0.24, 0.12, -0.70) * k; bi = _s(0.0, 0.26, rec); var c2 = maxf(0.0, c) / tc; var lejos = 1.0 - _s(0.30, 0.62, c2) if c2 < 0.72 else _s(0.72, 1.0, c2); baja = Vector3(-0.05, -0.20, 0.10) * lejos; ver_c = c2 > 0.1 and c2 < 0.70
			if _una("mete", c2, 0.62, "cartucho", -5, 1.0): cargador += 1; reserva -= 1; v_pos += Vector3(0, 0.55, 0); v_rot += Vector3(1.0, 0, 0.6); recargada.emit()
	elif rec >= 0:
		rec += dt * (1.8 if _bebe("rapida") else 1.0); var es: float = _d.t / 2.05; var u = rec / es; var fin = 2.45 if rec_vacio else 2.05; var pi = nombre() == "pistola"; var kk = _cur(K_VACIO if rec_vacio else K_REC, u); var k = _s(0.0, 0.30, u) * (1 - _s(fin - 0.42, fin, u))
		pos += (kk[0] as Vector3) * (Vector3(0.9, 0.85, 1.0) if pi else Vector3.ONE); rot += (kk[1] as Vector3) * (Vector3(1.15, 1.0, 0.72) if pi else Vector3.ONE); if pi: pos.z += 0.03 * k; rot.y += 0.16 * k
		bi = _s(0.04, 0.34, u) * (1 - _s(fin - 0.62, fin - 0.14, u)); var fu = (_s(0.08, 0.40, u) if rec_vacio else _s(0.40, 0.66, u)) * (1 - _s(0.90, 1.23, u)); baja = (Vector3(-0.01, -0.34, 0.10) if pi else Vector3(-0.05, -0.42, 0.13)) * fu; suelta = fu > 0.985; palma = -0.040 * _pico(1.25, 1.34, 1.42, u)
		if rec_vacio and u < 0.55:   # el vacío cae solo mientras la mano va a por otro
			puesto = u < 0.29; suelta = not puesto
			if u >= 0.29 and not _hechos.has("cae") and _caen.has(nombre()): _hechos.cae = true; var cv = _caen[nombre()]; _viejo = { "m": cv, "T": transform * _mod[nombre()].nodo.transform * Transform3D(Basis(), Vector3.ZERO), "v": Vector3(0.16, -0.55, 0.05), "w": Vector3(1.5, 0.6, 3.2), "t": 0.0 }; cv.visible = true; Sonido.toca("load1", -13, 1.25)
		if _una("palma", u, 1.42, "load2", -19, 1.5): v_pos += Vector3(0, 0.45, 0); v_rot += Vector3(0.8, 0, 0.4)
		if not rec_vacio and _una("saca", u, 0.36, "load1", -11, 1.05): v_pos += Vector3(0, -0.35, 0.1); v_rot.x -= 0.8
		if _una("mete", u, 1.21, "load2", -10, 1.0): v_pos += Vector3(0, 0.75, 0); v_rot += Vector3(1.6, 0, 0.8)
		if rec_vacio:
			reten = _pico(1.36, 1.62, 1.95, u); _cer = _d.cer if u < 1.64 else _cer
			if _una("cierra", u, 1.64, "load1", -11, 1.4): v_pos += Vector3(0.2, 0, -0.9); v_rot += Vector3(-0.8, 0, -1.0)
		if u >= fin - 0.30 and not _hechos.has("ya"): _hechos.ya = true; var q = mini(_d.tam - cargador, reserva); cargador += q; reserva -= q; recargada.emit()
		if u >= fin: rec = -1
	if _estreno >= 0 and _guarda < 0 and rec < 0 and sacar < 0.16:   # la monta al estrenarla
		_estreno += dt; var u = _estreno
		if _d.has("cartucho"):
			if _una("estr", u, 0.10, "", 0): bomba = 0.16; _seca = true
		else:
			var k = _s(0.0, 0.24, u) * (1 - _s(0.52, 0.82, u)); pos += Vector3(-0.026, 0.062, 0.004) * k; rot += Vector3(0.20, 0.17, -0.30) * k; bi = _s(0.0, 0.22, u) * (1 - _s(0.56, 0.82, u)); reten = _s(0.02, 0.24, u) * (1 - _s(0.44, 0.66, u)); var ti = _pico(0.24, 0.40, 0.47, u); _cer = maxf(_cer, _d.cer * ti); rz = 0.045 * ti
			if _una("est1", u, 0.30, "load1", -12, 1.15): v_pos.z += 0.5
			if _una("est2", u, 0.44, "load1", -11, 1.45): v_pos += Vector3(0.15, 0, -0.9); v_rot += Vector3(-0.9, 0, -0.9)
		if u > 0.85: _estreno = -1.0
	if _d.has("cartucho"):   # corredera
		if bomba < 0.62:
			cor = _pico(0.20, 0.34, 0.52, bomba) * 0.082; _cer = cor * 0.75; pos += Vector3(0, -0.006, 0.012) * (cor / 0.082); rot += Vector3(-0.05, 0.03, 0.05) * (cor / 0.082) * (1 - A * 0.6)
			if _una("b1", bomba, 0.22, "bomba1", -5): v_pos.z += 0.9; v_rot += Vector3(0.6, 0, -0.9); if j.juego and not _seca: j.juego.vaina()
			if bomba > 0.4: _seca = false
			if _una("b2", bomba, 0.40, "bomba2", -5): v_pos.z -= 1.1; v_rot += Vector3(-0.7, 0, 0.8)
		malla.tirador.position = Vector3(0, 0, cor)
	# ---- culatazo
	if golpe >= 0:
		golpe += dt; var q = _cur(K_GOLPE if _lado > 0 else K_GOLPE2, golpe); pos += q[0]; rot += q[1]; if golpe > 0.60: golpe = -1
	# la cabeza acompaña un poco a las manos
	var cr = Vector3.ZERO
	if rec >= 0 and not _d.has("cartucho"): cr = Vector3(-0.020, 0.016, 0.020) * _s(0.1, 0.5, rec) * (1 - _s(_d.t - 0.5, _d.t, rec))
	if golpe >= 0: cr += Vector3(-0.02, 0.05 * _lado, -0.045 * _lado) * _pico(0.02, 0.15, 0.5, golpe)
	cam_rot = cam_rot.lerp(cr + Vector3(r_rot.x * -0.0022, r_rot.y * 0.0015, r_rot.z * 0.0045) * (1 - 0.6 * A), 1 - exp(-dt * 18))
	transform = Transform3D(Basis.from_euler(rot), pos)
	var fv = lerpf(58.0, 44.0, A); for m in _mats: m.fov_override = fv
	if malla.has("lente"): malla.lente.material_override.set_shader_parameter("fov", fv)
	fogo.material_override.set_shader_parameter("fov", fv); fogo.material_override.set_shader_parameter("tam", _d.fg)
	malla.cerrojo.position = Vector3(0, 0, _cer); malla.gatillo.rotation.x = 0.25 * float(_cad > 0 and _cad > _cad_r - 0.12); malla.cargador.position = baja if not puesto else Vector3.ZERO; malla.cargador.rotation = Vector3(0.5, 0, 0.2) * (baja.length() / 0.44) if not puesto else Vector3.ZERO; malla.cargador.visible = ver_c and not suelta
	_fg = maxf(0, _fg - dt / 0.045); fogo.visible = _fg > 0.25; luz.light_energy = 5.5 * minf(_fg, 1.0) * _d.fg
	visible = not (_d.has("mira") and A > 0.93)
	if not _viejo.is_empty():
		var c = _viejo; c.t += dt; c.v.y -= 7.5 * dt; c.T = Transform3D(Basis.from_euler(c.w * dt) * c.T.basis, c.T.origin + c.v * dt); c.m.transform = transform.affine_inverse() * c.T
		if c.t > 0.55: c.m.visible = false; _viejo = {}; Sonido.toca("load1", -21, 0.62)
	# ---- brazos
	var inv = transform.affine_inverse(); var D: Dictionary = ag.derecha; var I: Dictionary = ag.izquierda; var C: Dictionary = ag.cargador; var H: Array = prueba_h if not prueba_h.is_empty() else HOMBROS.get(nombre(), HOMBROS.sg4)
	_brazo(br[0], _t3(D.mano), D.dedos, D.dedos, 0.0, D.ejes, inv * H[0], inv.basis * H[1], false, 0.0, D.get("pul", []))
	var ma = _t3(I.mano); ma.origin.z += cor; var mb = _t3(C.mano); mb.origin += baja + Vector3(0, palma, 0); mb = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0.2) * (baja.length() / 0.44)) * mb.basis, mb.origin)
	if reten > 0: mb = mb.interpolate_with(Transform3D(mb.basis.rotated(Vector3.RIGHT, 0.5), Vector3(-0.075, -0.062, 0.02 + rz)), reten)
	if _bot: _bot.visible = _beb >= 0.18 and _beb < 1.98
	if _beb >= 0:
		_beb += dt; if _beb > 2.0: _beb = -1.0
		elif _beb >= 0.18:
			var q = _cur(K_BEBE, _beb); var B = inv * Transform3D(Basis.from_euler(q[1]), q[0]); _bot.transform = B; var S_: Dictionary = _mod["subfusil"].ag.izquierda; var hm = _t3(S_.mano); hm.origin -= Vector3(0, -0.030, -0.142); _brazo(br[1], B * hm, S_.dedos, S_.dedos, 0.0, S_.ejes, inv * Vector3(-0.26, -0.34, 0.10), inv.basis * Vector3(-0.8, -1.0, 0.1), true, 0.0, S_.get("pul", [])); return
	var mk = ma.interpolate_with(mb, bi); mk.origin += Vector3(-0.05, -0.035, 0) * sin(bi * PI); _brazo(br[1], mk, I.dedos, C.dedos, bi, I.ejes, inv * H[2], inv.basis * H[3], true, reten + 0.55 * sin(bi * PI), I.get("pul", []))

func _t3(a) -> Transform3D: return Transform3D(Basis(Vector3(a[0][0], a[1][0], a[2][0]), Vector3(a[0][1], a[1][1], a[2][1]), Vector3(a[0][2], a[1][2], a[2][2])), Vector3(a[0][3], a[1][3], a[2][3]))

func _brazo(b: Dictionary, m: Transform3D, da: Dictionary, dc: Dictionary, k: float, ejes: Dictionary, hombro: Vector3, polo: Vector3, _izq: bool, abre := 0.0, pul := []) -> void:
	var _giro_pul = -1.0 if not _izq else (1.0 * (1.0 - k) if _d.get("pu", false) else 0.0)
	var s: Skeleton3D = b.sk; var L: Dictionary = b.L; var mu = m.origin; var l1 = 0.28; var l2 = 0.27; var d = mu - hombro; var di = d.length(); var u = d / di
	if di > (l1 + l2) * 0.985: hombro = mu - u * (l1 + l2) * 0.985; di = (l1 + l2) * 0.985
	var a = acos(clampf((l1 * l1 + di * di - l2 * l2) / (2 * l1 * di), -1, 1)); var p = (polo - u * polo.dot(u)).normalized(); var codo = hombro + u * cos(a) * l1 + p * sin(a) * l1
	var fa = (mu - codo).normalized(); var up = (m.basis * Vector3.UP); up = (up - fa * up.dot(fa)); up = up.normalized() if up.length() > 0.05 else Vector3.UP
	var ba_ = Basis.looking_at(fa, up); var br_ = Basis.looking_at((codo - hombro).normalized(), up.slerp(-p, 0.5) if absf(up.dot(p)) < 0.95 else up)
	_g(s, b, "brazo", Transform3D(br_ * L.brazo.basis, hombro)); _g(s, b, "antebrazo", Transform3D(ba_ * L.antebrazo.basis, codo)); _g(s, b, "mano", m * L.mano)
	for f in da:
		for i in 3:
			var n = f + str(i + 1); var q = lerpf(da[f][i], dc[f][i], k) * (1.0 - 0.55 * clampf(abre, 0, 1)); var ej = Vector3(ejes[n][0], ejes[n][1], ejes[n][2]); var R: Basis = L[n].basis; var ix = b.ix[n]
			if f == "indice" and not _izq:
				if _cad > _cad_r - 0.12 and _cad > 0: q += [0, 7, 5][i]
				q *= 1.0 - 0.55 * maxf(sprint, clampf(rec * 5.0, 0, 1) if rec >= 0 else 0.0)      # el dedo fuera del gatillo al correr y al recargar
			elif f != "pulgar":   # las manos nunca están del todo quietas
				var h_ = float(["indice", "corazon", "medio", "anular", "menique"].find(f)); q += sin(_tt * 1.3 + h_ * 0.8 + (2.0 if _izq else 0.0)) * 1.3 - (9.0 * maxf(0.0, sin(_ocio * 9.0 - h_ * 0.9)) if _izq and _ocio > 5.0 and _ocio < 6.6 else 0.0)
			if f == "pulgar" and not pul.is_empty():   # pulgares apuntados falange a falange (agarre_pistola.py)
				var g = Quaternion(pul[i][0], pul[i][1], pul[i][2], pul[i][3]).normalized().slerp(Quaternion(ej.normalized(), deg_to_rad(-dc[f][i])), k); s.set_bone_pose_rotation(ix, (s.get_bone_rest(ix).basis * (R.inverse() * Basis(g) * R)).get_rotation_quaternion()); continue
			s.set_bone_pose_rotation(ix, (s.get_bone_rest(ix).basis * (R.inverse() * (Basis(Vector3.UP, _giro_pul) if f == "pulgar" and i == 0 else Basis()) * Basis(ej, deg_to_rad(-q)) * R)).get_rotation_quaternion())
func _g(s: Skeleton3D, b: Dictionary, n: String, t: Transform3D) -> void:
	var i: int = b.ix[n]; var p = s.get_bone_parent(i); var l = t if p < 0 else s.get_bone_global_pose(p).affine_inverse() * t; s.set_bone_pose_position(i, l.origin); s.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())
func punta() -> Vector3: return to_global(Vector3(0, _d.eje, -_d.boca - 0.04))
