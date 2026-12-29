class_name Arma
extends Node3D
## Armas en primera persona: brazos con cinemática inversa, retroceso con muelles, recarga pieza a pieza y cambio entre las que lleves.
signal dispara
signal recargada

## cad: segundos entre tiros · auto · tam/res: cargador y reserva · dano · perd: perdigones · disp: dispersión sin apuntar · ret: retroceso · t: recarga · cer: recorrido del cerrojo
## alt: altura de la mira · ap: distancia al apuntar · zoom: campo de visión al apuntar · boca y eje: punta y altura del cañón · pasa: infectados que atraviesa
const DATOS := {
	"pistola": { "nom": "Percebe P-17", "cad": 0.13, "auto": false, "tam": 17, "res": 119, "dano": 36.0, "perd": 1, "disp": 0.75, "ret": 0.95, "t": 1.55, "t_v": 1.8, "cer": 0.030, "alt": 0.0445, "ap": 0.34, "zoom": 0.80, "boca": 0.133, "eje": 0.025, "pasa": 1, "cad_p": Vector3(0.085, -0.125, -0.36), "exp": Vector3(0.016, 0.034, -0.03), "son": "tiro_pistola", "fg": 0.62, "agil": 1.0, "pu": true, "precio": 0 },
	"subfusil": { "nom": "Nécora N-9", "cad": 0.066, "auto": true, "tam": 32, "res": 224, "dano": 27.0, "perd": 1, "disp": 0.85, "ret": 0.62, "t": 1.85, "t_v": 2.2, "cer": 0.040, "alt": 0.0870, "ap": 0.19, "zoom": 0.78, "boca": 0.306, "eje": 0.036, "pasa": 1, "cad_p": Vector3(0.112, -0.150, -0.265), "exp": Vector3(0.022, 0.040, -0.058), "son": "tiro_subfusil", "fg": 0.34, "agil": 1.0, "pu": true, "precio": 1000 },
	"sg4": { "nom": "Lonja SG-4", "cad": 0.082, "auto": true, "tam": 30, "res": 210, "dano": 38.0, "perd": 1, "disp": 1.0, "ret": 1.0, "t": 2.05, "t_v": 2.45, "cer": 0.055, "alt": 0.0905, "ap": 0.165, "zoom": 0.72, "boca": 0.51, "eje": 0.034, "pasa": 2, "cad_p": Vector3(0.118, -0.150, -0.275), "exp": Vector3(0.026, 0.040, -0.055), "son": "disparo", "fg": 1.0, "agil": 0.95, "precio": 1400 },
	"escopeta": { "nom": "Cigala 12", "cad": 0.78, "auto": false, "tam": 6, "res": 48, "dano": 30.0, "perd": 9, "disp": 1.0, "ret": 3.3, "t": 0.52, "t_v": 0.52, "cer": 0.060, "alt": 0.0690, "ap": 0.17, "zoom": 0.80, "boca": 0.575, "eje": 0.036, "pasa": 1, "cad_p": Vector3(0.118, -0.140, -0.265), "exp": Vector3(0.026, 0.036, -0.052), "son": "tiro_escopeta", "fg": 1.45, "agil": 0.93, "cartucho": true, "precio": 1500 },
	"precision": { "nom": "Faro F-7", "cad": 0.30, "auto": false, "tam": 10, "res": 70, "dano": 210.0, "perd": 1, "disp": 2.6, "ret": 2.5, "t": 2.35, "t_v": 2.8, "cer": 0.060, "alt": 0.1040, "ap": 0.205, "zoom": 0.24, "boca": 0.72, "eje": 0.035, "pasa": 4, "cad_p": Vector3(0.122, -0.165, -0.270), "exp": Vector3(0.026, 0.040, -0.060), "son": "tiro_precision", "fg": 1.35, "agil": 0.88, "mira": true, "precio": 2500 },
	"ametralladora": { "nom": "Bogavante B-60", "cad": 0.098, "auto": true, "tam": 80, "res": 320, "dano": 48.0, "perd": 1, "disp": 1.7, "ret": 1.25, "t": 4.0, "t_v": 4.5, "cer": 0.050, "alt": 0.1030, "ap": 0.20, "zoom": 0.80, "boca": 0.66, "eje": 0.036, "pasa": 3, "cad_p": Vector3(0.130, -0.175, -0.270), "exp": Vector3(0.030, 0.034, -0.070), "son": "tiro_ametralladora", "fg": 1.15, "agil": 0.82, "precio": 3000 },
}
const ORDEN := ["pistola", "subfusil", "sg4", "escopeta", "precision", "ametralladora"]
var mochila: Array = []      # [{n, car, res}]
var cual := 0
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

func _ready() -> void:
	for n in ORDEN:
		var a: Node3D = load("res://assets/armas/" + n + ".glb").instantiate(); add_child(a); a.visible = false; var M := { "nodo": a, "ag": JSON.parse_string(FileAccess.get_file_as_string("res://assets/armas/agarre_" + n + ".json")), "m": {} }
		for p in ["arma", "cerrojo", "tirador", "gatillo", "cargador", "lente"]:
			var x = a.find_child(p, true, false); if x == null: continue
			M.m[p] = x
			if p == "lente": var l = ShaderMaterial.new(); l.shader = _visor(); x.material_override = l; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: _mat(x)
		_mod[n] = M
	for k in 2:
		var g: Node3D = load("res://assets/armas/" + ["brazo_d", "brazo_i"][k] + ".glb").instantiate(); add_child(g); var s: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]; g.transform = Transform3D(); _mat(g.find_children("*", "MeshInstance3D", true, false)[0])
		var d = { "sk": s, "ix": {}, "L": {} }
		for b in s.get_bone_count(): var n = String(s.get_bone_name(b)); n = "brazo" if n.begins_with("brazo") else n; d.ix[n] = b; d.L[n] = s.get_bone_global_rest(b)
		br.append(d)
	luz = OmniLight3D.new(); luz.omni_range = 11; luz.light_color = Color(1, 0.66, 0.34); luz.light_energy = 0; luz.shadow_enabled = false; add_child(luz)
	fogo = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = Vector2(1, 1); fogo.mesh = q; var f = ShaderMaterial.new(); f.shader = _fogonazo(); fogo.material_override = f; fogo.visible = false; fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fogo)
	foco = SpotLight3D.new(); foco.spot_range = 24; foco.spot_angle = 27; foco.spot_angle_attenuation = 0.8; foco.spot_attenuation = 0.9; foco.light_color = Color(0.90, 0.96, 1); foco.light_energy = 3.2; foco.position = Vector3(-0.045, 0.02, -0.30); foco.shadow_enabled = false; foco.visible = false; add_child(foco)
	if mochila.is_empty(): mochila = [nueva("pistola")]
	_monta()

static func nueva(n: String) -> Dictionary: return { "n": n, "car": DATOS[n].tam, "res": DATOS[n].res }
func nombre() -> String: return mochila[cual].n
func tiene(n: String) -> int:
	for i in mochila.size(): if mochila[i].n == n: return i
	return -1
## Coge un arma: ocupa el hueco libre o cambia la de la mano
func coge(n: String, huecos := 2) -> void:
	var i = tiene(n); if i >= 0: mochila[i].res = DATOS[n].res; cambia(i); return
	if mochila.size() < huecos: mochila.append(nueva(n)); cambia(mochila.size() - 1)
	else: mochila[cual] = nueva(n); _monta()
func _monta() -> void:
	for n in _mod: _mod[n].nodo.visible = false
	var M = _mod[nombre()]; _d = DATOS[nombre()]; M.nodo.visible = true; malla = M.m; ag = M.ag; rec = -1; golpe = -1; bomba = 9.0; _hechos = {}; _cad = 0.1; sacar = 0.42; _seg = 0; _cer = 0
	var p = Vector3(0, _d.eje, -_d.boca); fogo.position = p + Vector3(0, 0, -0.035); luz.position = p + Vector3(0, 0, -0.10)
func cambia(i: int) -> void:
	if i == cual or i < 0 or i >= mochila.size(): return
	_sig = i; if _guarda < 0: _guarda = 0.0; rec = -1; Sonido.toca("load1", -20, 0.8)

func _mat(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 12; m.extra_cull_margin = 2.0
	for i in m.mesh.get_surface_count():
		var s: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate(); s.use_z_clip_scale = true; s.z_clip_scale = 0.12; s.use_fov_override = true; s.fov_override = 58.0; s.rim_enabled = true; s.rim = 0.25; s.rim_tint = 0.4; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.set_surface_override_material(i, s); _mats.append(s)

func _visor() -> Shader:
	var s = Shader.new(); s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float fov = 58.0;\nuniform float enc = 1.0;\nvoid vertex(){ mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(fov) * 0.5); p[0][0] *= f / abs(p[1][1]); p[1][1] = f * sign(p[1][1]); vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION = p * v; POSITION.z = mix(POSITION.w, POSITION.z, 0.12); }\nvarying vec3 q;\nvoid fragment(){ vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 ej = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 0.0, -1.0)); vec3 up = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0)); vec3 la = cross(ej, up); vec2 a = vec2(dot(v, la), dot(v, up)) / max(dot(v, ej), 0.01); float r = length(a) * 1000.0; float d = smoothstep(2.6, 1.5, r) + 0.75 * smoothstep(1.5, 0.6, abs(r - 21.0)) * step(0.18, abs(fract(atan(a.y, a.x) / 1.5708 + 0.5) - 0.5) * 2.0 + 0.0); ALBEDO = vec3(1.0, 0.10, 0.05) * 3.2 * d * enc + vec3(0.02, 0.035, 0.04) * 0.35; ALPHA = 1.0; }"; return s
func _fogonazo() -> Shader:
	var s = Shader.new(); s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float sem = 0.0;\nuniform float tam = 1.0;\nuniform float fov = 58.0;\nfloat h(float n){ return fract(sin(n) * 43758.5453); }\nfloat no(float x){ float i = floor(x); float f = fract(x); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }\nvoid vertex(){ mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(fov) * 0.5); p[0][0] *= f / abs(p[1][1]); p[1][1] = f * sign(p[1][1]); vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); c.xy += VERTEX.xy * 0.34 * tam * (0.8 + 0.5 * h(sem)); POSITION = p * c; POSITION.z = mix(POSITION.w, POSITION.z, 0.12); }\nvoid fragment(){ vec2 u = UV * 2.0 - 1.0; float r = length(u); float a = atan(u.y, u.x) + sem * 3.0; float pu = 0.0; for (int i = 0; i < 5; i++) { float c = float(i) * 1.2566 + (h(sem + float(i)) - 0.5) * 0.6; float d = abs(mod(a - c + 3.14159, 6.28318) - 3.14159); pu += smoothstep(0.30, 0.0, d) * smoothstep(0.55 + 0.45 * h(sem * 2.0 + float(i)), 0.0, r); } float n = smoothstep(0.34, 0.0, r); float k = pu * (0.6 + 0.5 * no(a * 9.0 + r * 14.0)) + n * 2.0; ALBEDO = mix(vec3(1.0, 0.34, 0.08), vec3(1.0, 0.88, 0.62), clamp(k, 0.0, 1.0)) * k * 3.5 * smoothstep(1.0, 0.7, r); ALPHA = 1.0; }"; return s

func puede() -> bool: return rec < 0 and golpe < 0 and sacar <= 0.05 and sprint < 0.35 and _guarda < 0
func recarga() -> void:
	if rec >= 0 or cargador >= _d.tam or reserva <= 0 or golpe >= 0 or _guarda >= 0 or bomba < 0.5: return
	rec = 0; rec_vacio = cargador == 0; _hechos = {}
func _una(k: String, u: float, t: float, son: String, db := -6.0, tono := 1.0) -> bool:
	if u >= t and not _hechos.has(k): _hechos[k] = true; if son != "": Sonido.toca(son, db, tono); return true
	return false
func culatazo() -> bool:
	if golpe >= 0 or sacar > 0.1 or _guarda >= 0: return false
	golpe = 0; rec = -1; _hechos = {}; return true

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
		_cad = maxf(_cad, -dt) + _d.cad; _cad_r = _d.cad; cargador -= 1; _seg += 1; calor = minf(1.0, calor + 0.17 * minf(_d.ret, 1.5))
		var ap = lerpf(1.0, 0.55, apunta) * _d.ret; v_pos += Vector3(randf_range(-0.12, 0.12), 0.10, 1.55) * ap; v_rot += Vector3(randf_range(1.5, 2.3), randf_range(-0.9, 0.9), randf_range(-1.8, 1.8)) * ap; _fg = 1.0 + dt / 0.045
		if _d.has("cartucho"): bomba = 0.0; _hechos = {}
		else: _cer = _d.cer
		(fogo.material_override as ShaderMaterial).set_shader_parameter("sem", randf() * 90.0); dispara.emit()
var _pide := 0.0

static func _s(a: float, b: float, x: float) -> float: var t = clampf((x - a) / (b - a), 0, 1); return t * t * t * (t * (t * 6 - 15) + 10)
static func _pico(a: float, m: float, b: float, x: float) -> float: return _s(a, m, x) * (1.0 - _s(m, b, x))

## fase: media vuelta por paso · an: cuánto se nota el paso (0 quieto, 1 andando, 1,5 corriendo) · vl: velocidad en ejes de la mirada
func anima(dt: float, giro: Vector2, fase: float, an: float, vl: Vector3, t: float, quiere_ap: bool, corre: bool, agach: float) -> void:
	apunta = move_toward(apunta, 1.0 if quiere_ap and rec < 0 and golpe < 0 and sprint < 0.4 and _guarda < 0 and sacar < 0.2 else 0.0, dt / (0.19 if not _d.has("mira") else 0.27)); sprint = move_toward(sprint, 1.0 if corre and rec < 0 and golpe < 0 and _guarda < 0 else 0.0, dt / 0.26); calor = maxf(0, calor - dt * 0.8); bomba += dt
	if _guarda >= 0:
		_guarda += dt; if _guarda >= 0.20: _guarda = -1.0; cual = _sig; _monta()
	else: sacar = maxf(0, sacar - dt)
	var n = clampi(int(ceil(dt / 0.006)), 1, 12); var h = dt / n; var obj = Vector3(clampf(-vl.x * 0.0030, -0.014, 0.014), clampf(-vl.y * 0.006, -0.035, 0.030), clampf(-vl.z * 0.0026, -0.012, 0.012))
	for i in n:
		v_pos += (-r_pos * 340.0 - v_pos * 25.0) * h; r_pos += v_pos * h; v_rot += (-r_rot * 300.0 - v_rot * 21.0) * h; r_rot += v_rot * h; vba += (giro * 0.8 - ba * 130.0 - vba * 18.0) * h; ba += vba * h; v_ine += ((obj - ine) * 70.0 - v_ine * 12.5) * h; ine += v_ine * h
	ba = ba.limit_length(0.075); _cer = move_toward(_cer, _d.cer if cargador == 0 and rec < 0 and not _d.has("cartucho") else 0.0, dt * 1.3)
	var A = _s(0, 1, apunta); var S = _s(0, 1, sprint); var libre = 1.0 - A * 0.90
	var pos = (_d.cad_p as Vector3).lerp(Vector3(0, -_d.alt, -_d.ap), A); var rot = Vector3.ZERO
	# paso: un ocho tumbado, el arma va un pelín por detrás del cuerpo
	var f = fase - 0.35; var am = an * libre * Ajustes.v.balanceo; var mx = lerpf(0.0052, 0.0170, S); var my = lerpf(0.0034, 0.0085, S)
	pos += Vector3(sin(f) * mx, -cos(f * 2.0) * my, 0) * am; rot += Vector3(cos(f * 2.0 - 0.5) * lerpf(0.0035, 0.011, S), sin(f) * lerpf(0.0045, 0.020, S), sin(f - 0.4) * lerpf(0.0070, 0.022, S)) * am
	# respiración
	pos += Vector3(sin(t * 0.75) * 0.0010, sin(t * 1.5) * 0.0018, 0) * libre + Vector3(sin(t * 0.7), sin(t * 1.45), 0) * 0.00022 * A; rot += Vector3(sin(t * 1.5 - 0.6) * 0.0035, sin(t * 0.75) * 0.0025, 0) * libre
	pos += Vector3(-ba.x * 0.34, ba.y * 0.28, 0) * libre + ine * libre + r_pos * 0.030; rot += Vector3(ba.y * 0.8, -ba.x * 1.0, ba.x * 1.1) * (1.0 - A * 0.75) + Vector3(ine.y * 1.6, 0, ine.x * 2.6) * libre + r_rot * Vector3(0.030, 0.022, 0.030)
	if _d.has("pu") and nombre() == "pistola": pos += Vector3(-0.035, 0.004, 0.02) * S; rot += Vector3(0.16, 0.42, 0.24) * S
	else: pos += Vector3(-0.045, 0.012, 0.015) * S; rot += Vector3(-0.20, 0.68, 0.32) * S
	pos.y -= 0.012 * agach * (1 - A); rot.z += 0.10 * agach * (1 - A)
	var e = _s(0, 0.42, sacar) if _guarda < 0 else _s(0, 0.20, _guarda); pos += Vector3(0.02, -0.24, 0.05) * e; rot += Vector3(-0.9, 0.35, 0.3) * e
	# ---- recarga
	var bi = 0.0; var baja = Vector3.ZERO; var suelta = false; var reten = 0.0; var cor = 0.0; var ver_c = not _d.has("cartucho")
	if rec >= 0 and _d.has("cartucho"):   # cartucho a cartucho
		rec += dt; var c = rec - 0.30; var k = _s(0.0, 0.30, rec); var tc: float = _d.t
		if c >= tc:
			rec -= tc; _hechos = {}; if cargador >= _d.tam or reserva <= 0: rec = -1; sacar = 0.14; if rec_vacio: bomba = 0.0; _hechos = {}
		if rec >= 0:
			pos += Vector3(-0.030, 0.085, -0.010) * k; rot += Vector3(0.24, 0.12, -0.70) * k; bi = _s(0.0, 0.26, rec); var c2 = maxf(0.0, c) / tc; var lejos = 1.0 - _s(0.30, 0.62, c2) if c2 < 0.72 else _s(0.72, 1.0, c2); baja = Vector3(-0.05, -0.20, 0.10) * lejos; ver_c = c2 > 0.1 and c2 < 0.70
			if _una("mete", c2, 0.62, "cartucho", -5, 1.0): cargador += 1; reserva -= 1; v_pos += Vector3(0, 0.55, 0); v_rot += Vector3(1.0, 0, 0.6); recargada.emit()
	elif rec >= 0:
		rec += dt; var es: float = _d.t / 2.05; var u = rec / es; var fin = 2.45 if rec_vacio else 2.05; var k = _s(0.0, 0.30, u) * (1 - _s(fin - 0.42, fin, u)); var pi = nombre() == "pistola"
		if pi: pos += Vector3(-0.030, 0.050, 0.03) * k; rot += Vector3(0.42, 0.28, -0.42) * k
		else: pos += Vector3(-0.035, 0.105, -0.020) * k; rot += Vector3(0.34, 0.10, -0.62) * k
		bi = _s(0.04, 0.34, u) * (1 - _s(fin - 0.62, fin - 0.14, u)); var fu = _s(0.40, 0.66, u) * (1 - _s(0.92, 1.24, u)); baja = (Vector3(-0.01, -0.34, 0.10) if pi else Vector3(-0.05, -0.42, 0.13)) * fu; suelta = fu > 0.985
		if _una("saca", u, 0.36, "load1", -11, 1.05): v_pos += Vector3(0, -0.35, 0.1); v_rot.x -= 0.8
		if _una("mete", u, 1.21, "load2", -10, 1.0): v_pos += Vector3(0, 0.75, 0); v_rot += Vector3(1.6, 0, 0.8)
		if rec_vacio:
			reten = _pico(1.36, 1.62, 1.95, u); _cer = _d.cer if u < 1.64 else _cer
			if _una("cierra", u, 1.64, "load1", -11, 1.4): v_pos += Vector3(0.2, 0, -0.9); v_rot += Vector3(-0.8, 0, -1.0)
		if u >= fin - 0.30 and not _hechos.has("ya"): _hechos.ya = true; var q = mini(_d.tam - cargador, reserva); cargador += q; reserva -= q; recargada.emit()
		if u >= fin: rec = -1
	if _d.has("cartucho"):   # corredera
		if bomba < 0.62:
			cor = _pico(0.20, 0.34, 0.52, bomba) * 0.082; _cer = cor * 0.75; pos += Vector3(0, -0.006, 0.012) * (cor / 0.082); rot += Vector3(-0.05, 0.03, 0.05) * (cor / 0.082) * (1 - A * 0.6)
			if _una("b1", bomba, 0.22, "bomba1", -5): v_pos.z += 0.5; if j.juego: j.juego.vaina()
			if _una("b2", bomba, 0.40, "bomba2", -5): v_pos.z -= 0.7
		malla.tirador.position = Vector3(0, 0, cor)
	# ---- culatazo
	if golpe >= 0:
		golpe += dt; var g1 = _pico(0.0, 0.13, 0.52, golpe); var g0 = _pico(0, 0.05, 0.13, golpe); pos += Vector3(-0.09, 0.05, -0.20) * g1 + Vector3(0.03, 0, 0.07) * g0; rot += Vector3(0.22, 1.05, 0.75) * g1; if golpe > 0.52: golpe = -1
	transform = Transform3D(Basis.from_euler(rot), pos)
	var fv = lerpf(58.0, 44.0, A); for m in _mats: m.fov_override = fv
	if malla.has("lente"): malla.lente.material_override.set_shader_parameter("fov", fv)
	fogo.material_override.set_shader_parameter("fov", fv); fogo.material_override.set_shader_parameter("tam", _d.fg)
	malla.cerrojo.position = Vector3(0, 0, _cer); malla.gatillo.rotation.x = 0.25 * float(_cad > 0 and _cad > _cad_r - 0.12); malla.cargador.position = baja; malla.cargador.rotation = Vector3(0.5, 0, 0.2) * (baja.length() / 0.44); malla.cargador.visible = ver_c and not suelta
	_fg = maxf(0, _fg - dt / 0.045); fogo.visible = _fg > 0.25; luz.light_energy = 5.5 * minf(_fg, 1.0) * _d.fg
	visible = not (_d.has("mira") and A > 0.93)
	# ---- brazos
	var inv = transform.affine_inverse(); var D: Dictionary = ag.derecha; var I: Dictionary = ag.izquierda; var C: Dictionary = ag.cargador
	_brazo(br[0], _t3(D.mano), D.dedos, D.dedos, 0.0, D.ejes, inv * Vector3(0.20, -0.27, 0.13), inv.basis * Vector3(0.75, -1, 0.15), false)
	var ma = _t3(I.mano); ma.origin.z += cor; var mb = _t3(C.mano); mb.origin += baja; mb = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0.2) * (baja.length() / 0.44)) * mb.basis, mb.origin)
	if reten > 0: mb = mb.interpolate_with(Transform3D(mb.basis.rotated(Vector3.RIGHT, 0.5), Vector3(-0.075, -0.062, 0.02)), reten)
	var mk = ma.interpolate_with(mb, bi); mk.origin += Vector3(-0.05, -0.035, 0) * sin(bi * PI); _brazo(br[1], mk, I.dedos, C.dedos, bi, I.ejes, inv * Vector3(-0.19, -0.29, 0.06), inv.basis * Vector3(-0.8, -1, 0.1), true, reten + 0.55 * sin(bi * PI))

func _t3(a) -> Transform3D: return Transform3D(Basis(Vector3(a[0][0], a[1][0], a[2][0]), Vector3(a[0][1], a[1][1], a[2][1]), Vector3(a[0][2], a[1][2], a[2][2])), Vector3(a[0][3], a[1][3], a[2][3]))

func _brazo(b: Dictionary, m: Transform3D, da: Dictionary, dc: Dictionary, k: float, ejes: Dictionary, hombro: Vector3, polo: Vector3, _izq: bool, abre := 0.0) -> void:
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
			if f == "indice" and not _izq and _cad > _cad_r - 0.12 and _cad > 0: q += [0, 7, 5][i]
			s.set_bone_pose_rotation(ix, (s.get_bone_rest(ix).basis * (R.inverse() * (Basis(Vector3.UP, _giro_pul) if f == "pulgar" and i == 0 else Basis()) * Basis(ej, deg_to_rad(-q)) * R)).get_rotation_quaternion())
func _g(s: Skeleton3D, b: Dictionary, n: String, t: Transform3D) -> void:
	var i: int = b.ix[n]; var p = s.get_bone_parent(i); var l = t if p < 0 else s.get_bone_global_pose(p).affine_inverse() * t; s.set_bone_pose_position(i, l.origin); s.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())
func punta() -> Vector3: return to_global(Vector3(0, _d.eje, -_d.boca - 0.04))
