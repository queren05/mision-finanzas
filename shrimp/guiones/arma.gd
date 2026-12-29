class_name Arma
extends Node3D
## El SG-4 en primera persona: brazos con cinemática inversa, retroceso con muelles, recarga pieza a pieza.
signal dispara
signal recargada

const CADENCIA := 0.082
const T_REC := 2.05
const T_REC_VACIO := 2.45
var cargador := 30
var reserva := 210
var j: Jugador
var malla := {}
var br := []          # [derecho, izquierdo]
var ag := {}
var _cad := 0.0
var rec := -1.0
var rec_vacio := false
var apunta := 0.0
var sprint := 0.0
var golpe := -1.0
var sacar := 0.0
var luz: OmniLight3D
var fogo: MeshInstance3D
var foco: SpotLight3D
var _fg := 0.0
var _cer := 0.0       # cerrojo atrás (m)
# muelles: valor y velocidad
var r_pos := Vector3.ZERO; var v_pos := Vector3.ZERO
var r_rot := Vector3.ZERO; var v_rot := Vector3.ZERO
var ba := Vector2.ZERO; var vba := Vector2.ZERO      # balanceo al mirar
var _seg := 0        # disparos seguidos
var calor := 0.0
var _mats: Array[StandardMaterial3D] = []
const CAD := Vector3(0.118, -0.150, -0.275)
const APU := Vector3(0.0, -0.0905, -0.165)

func _ready() -> void:
	ag = JSON.parse_string(FileAccess.get_file_as_string("res://assets/armas/agarres.json"))
	var a: Node3D = load("res://assets/armas/sg4.glb").instantiate(); add_child(a)
	for n in ["arma", "cerrojo", "tirador", "gatillo", "cargador", "lente"]: malla[n] = a.find_child(n, true, false)
	for n in malla: if n != "lente": _mat(malla[n])
	var l = ShaderMaterial.new(); l.shader = _visor(); malla.lente.material_override = l; malla.lente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 2:
		var g: Node3D = load("res://assets/armas/" + ["brazo_d", "brazo_i"][k] + ".glb").instantiate(); add_child(g); var s: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]; g.transform = Transform3D(); _mat(g.find_children("*", "MeshInstance3D", true, false)[0])
		var d = { "sk": s, "ix": {}, "L": {} }
		for b in s.get_bone_count(): var n = String(s.get_bone_name(b)); n = "brazo" if n.begins_with("brazo") else n; d.ix[n] = b; d.L[n] = s.get_bone_global_rest(b)
		br.append(d)
	luz = OmniLight3D.new(); luz.omni_range = 11; luz.light_color = Color(1, 0.66, 0.34); luz.light_energy = 0; luz.shadow_enabled = false; luz.position = Vector3(0, 0.04, -0.62); add_child(luz)
	fogo = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = Vector2(1, 1); fogo.mesh = q; var f = ShaderMaterial.new(); f.shader = _fogonazo(); fogo.material_override = f; fogo.position = Vector3(0, 0.0375, -0.545); fogo.visible = false; fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fogo)
	foco = SpotLight3D.new(); foco.spot_range = 24; foco.spot_angle = 27; foco.spot_angle_attenuation = 0.8; foco.spot_attenuation = 0.9; foco.light_color = Color(0.90, 0.96, 1); foco.light_energy = 3.2; foco.position = Vector3(-0.045, 0.02, -0.46); foco.shadow_enabled = false; foco.visible = false; add_child(foco)
	sacar = 0.55

func _mat(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 12; m.extra_cull_margin = 2.0
	for i in m.mesh.get_surface_count():
		var s: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate(); s.use_z_clip_scale = true; s.z_clip_scale = 0.12; s.use_fov_override = true; s.fov_override = 58.0; s.rim_enabled = true; s.rim = 0.25; s.rim_tint = 0.4; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.set_surface_override_material(i, s); _mats.append(s)

func _visor() -> Shader:
	var s = Shader.new(); s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float fov = 58.0;\nuniform float enc = 1.0;\nvoid vertex(){ mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(fov) * 0.5); p[0][0] *= f / abs(p[1][1]); p[1][1] = f * sign(p[1][1]); vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION = p * v; POSITION.z = mix(POSITION.w, POSITION.z, 0.12); }\nvarying vec3 q;\nvoid fragment(){ vec3 v = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 ej = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 0.0, -1.0)); vec3 up = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0)); vec3 la = cross(ej, up); vec2 a = vec2(dot(v, la), dot(v, up)) / max(dot(v, ej), 0.01); float r = length(a) * 1000.0; float d = smoothstep(2.6, 1.5, r) + 0.75 * smoothstep(1.5, 0.6, abs(r - 21.0)) * step(0.18, abs(fract(atan(a.y, a.x) / 1.5708 + 0.5) - 0.5) * 2.0 + 0.0); ALBEDO = vec3(1.0, 0.10, 0.05) * 3.2 * d * enc + vec3(0.02, 0.035, 0.04) * 0.35; ALPHA = 1.0; }"; return s
func _fogonazo() -> Shader:
	var s = Shader.new(); s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float sem = 0.0;\nuniform float fov = 58.0;\nfloat h(float n){ return fract(sin(n) * 43758.5453); }\nfloat no(float x){ float i = floor(x); float f = fract(x); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }\nvoid vertex(){ mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(fov) * 0.5); p[0][0] *= f / abs(p[1][1]); p[1][1] = f * sign(p[1][1]); vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); c.xy += VERTEX.xy * 0.34 * (0.8 + 0.5 * h(sem)); POSITION = p * c; POSITION.z = mix(POSITION.w, POSITION.z, 0.12); }\nvoid fragment(){ vec2 u = UV * 2.0 - 1.0; float r = length(u); float a = atan(u.y, u.x) + sem * 3.0; float pu = 0.0; for (int i = 0; i < 5; i++) { float c = float(i) * 1.2566 + (h(sem + float(i)) - 0.5) * 0.6; float d = abs(mod(a - c + 3.14159, 6.28318) - 3.14159); pu += smoothstep(0.30, 0.0, d) * smoothstep(0.55 + 0.45 * h(sem * 2.0 + float(i)), 0.0, r); } float n = smoothstep(0.34, 0.0, r); float k = pu * (0.6 + 0.5 * no(a * 9.0 + r * 14.0)) + n * 2.0; ALBEDO = mix(vec3(1.0, 0.34, 0.08), vec3(1.0, 0.88, 0.62), clamp(k, 0.0, 1.0)) * k * 3.5 * smoothstep(1.0, 0.7, r); ALPHA = 1.0; }"; return s

func puede() -> bool: return rec < 0 and golpe < 0 and sacar <= 0 and sprint < 0.35
func recarga() -> void:
	if rec >= 0 or cargador >= 30 or reserva <= 0 or golpe >= 0: return
	rec = 0; rec_vacio = cargador == 0; _hechos = {}
var _hechos := {}
func _una(k: String, t: float, son: String, db := -6.0, tono := 1.0) -> bool:
	if rec >= t and not _hechos.has(k): _hechos[k] = true; if son != "": Sonido.toca(son, db, tono); return true
	return false
func culatazo() -> bool:
	if golpe >= 0 or sacar > 0: return false
	golpe = 0; rec = -1; _hechos = {}; return true

func tira(dt: float, gatillo: bool, recien: bool) -> void:
	_cad -= dt
	if not gatillo: _seg = 0
	if gatillo and puede() and _cad <= 0:
		if cargador <= 0:
			if recien: Sonido.toca("dryfire", -4)
			recarga(); return
		_cad = maxf(_cad, -dt) + CADENCIA; cargador -= 1; _seg += 1; calor = minf(1.0, calor + 0.17)
		var ap = lerpf(1.0, 0.55, apunta); v_pos += Vector3(randf_range(-0.12, 0.12), 0.10, 1.55) * ap; v_rot += Vector3(randf_range(1.5, 2.3), randf_range(-0.9, 0.9), randf_range(-1.8, 1.8)) * ap; _cer = 0.055; _fg = 1.0 + dt / 0.045
		(fogo.material_override as ShaderMaterial).set_shader_parameter("sem", randf() * 90.0); dispara.emit()

static func _s(a: float, b: float, x: float) -> float: var t = clampf((x - a) / (b - a), 0, 1); return t * t * t * (t * (t * 6 - 15) + 10)
static func _pico(a: float, m: float, b: float, x: float) -> float: return _s(a, m, x) * (1.0 - _s(m, b, x))

func anima(dt: float, giro: Vector2, vel: float, suelo: bool, dist: float, t: float, quiere_ap: bool, corre: bool, agach: float) -> void:
	apunta = move_toward(apunta, 1.0 if quiere_ap and rec < 0 and golpe < 0 and sprint < 0.4 else 0.0, dt / 0.19); sprint = move_toward(sprint, 1.0 if corre and rec < 0 and golpe < 0 else 0.0, dt / 0.22); sacar = maxf(0, sacar - dt); calor = maxf(0, calor - dt * 0.8)
	var n = clampi(int(ceil(dt / 0.006)), 1, 12); var h = dt / n
	for i in n:
		v_pos += (-r_pos * 340.0 - v_pos * 25.0) * h; r_pos += v_pos * h; v_rot += (-r_rot * 300.0 - v_rot * 21.0) * h; r_rot += v_rot * h; vba += (giro * 0.9 - ba * 150.0 - vba * 19.0) * h; ba += vba * h
	ba = ba.limit_length(0.075); _cer = move_toward(_cer, 0.055 if cargador == 0 and rec < 0 else 0.0, dt * 1.3)
	var A = _s(0, 1, apunta); var S = _s(0, 1, sprint); var libre = 1.0 - A * 0.88; var an = clampf(vel / 4.5, 0, 1.5) * (1.0 if suelo else 0.0)
	var w = dist * 2.05; var pos = CAD.lerp(APU, A); var rot = Vector3(0, 0, 0)
	pos += Vector3(sin(w) * 0.0095, -absf(cos(w)) * 0.0105 + 0.004, 0) * an * libre * (1 + S * 1.6); rot += Vector3(sin(w * 2.0) * 0.006, sin(w) * 0.011, cos(w) * 0.014) * an * libre * (1 + S * 1.8)
	pos += Vector3(sin(t * 0.9) * 0.0014, sin(t * 1.7) * 0.0022, 0) * libre + Vector3(sin(t * 0.7), sin(t * 1.5), 0) * 0.00025 * A
	pos += Vector3(-ba.x * 0.36, ba.y * 0.30, 0) * libre + r_pos * 0.030 * Vector3(1, 1, 1.0); rot += Vector3(ba.y * 0.9, -ba.x * 1.1, ba.x * 1.3) * (1.0 - A * 0.7) + r_rot * Vector3(0.030, 0.022, 0.030)
	pos += Vector3(-0.045, 0.020, 0.015) * S; rot += Vector3(-0.20, 0.72, 0.34) * S; pos.y -= 0.012 * agach * (1 - A); rot.z += 0.10 * agach * (1 - A)
	var e = _s(0, 0.55, sacar); pos += Vector3(0.02, -0.22, 0.05) * e; rot += Vector3(-0.9, 0.35, 0.3) * e
	# ---- recarga
	var bi = 0.0; var baja = Vector3.ZERO; var suelta = false; var kg = 0.0; var reten = 0.0
	if rec >= 0:
		rec += dt; var fin = T_REC_VACIO if rec_vacio else T_REC; var v2 = fin - 0.42; var k = _s(0.0, 0.30, rec) * (1 - _s(v2, fin, rec))
		pos += Vector3(-0.035, 0.105, -0.020) * k; rot += Vector3(0.34, 0.10, -0.62) * k
		bi = _s(0.04, 0.34, rec) * (1 - _s(fin - 0.62, fin - 0.14, rec)); var fu = _s(0.40, 0.66, rec) * (1 - _s(0.92, 1.24, rec)); baja = Vector3(-0.05, -0.42, 0.13) * fu; suelta = fu > 0.985
		if _una("saca", 0.36, "load1", -5, 1.12): v_pos += Vector3(0, -0.35, 0.1); v_rot.x -= 0.8
		if _una("mete", 1.21, "load2", -4, 1.0): v_pos += Vector3(0, 0.75, 0); v_rot += Vector3(1.6, 0, 0.8); cargador = 0 if rec_vacio else cargador
		if rec_vacio:
			reten = _pico(1.36, 1.62, 1.95, rec); _cer = 0.055 if rec < 1.64 else _cer
			if _una("cierra", 1.64, "load1", -5, 1.45): v_pos += Vector3(0.2, 0, -0.9); v_rot += Vector3(-0.8, 0, -1.0)
		if rec >= fin - 0.30 and not _hechos.has("ya"): _hechos.ya = true; var f = mini(30 - cargador, reserva); cargador += f; reserva -= f; recargada.emit()
		if rec >= fin: rec = -1
	# ---- culatazo
	if golpe >= 0:
		golpe += dt; var g1 = _pico(0.0, 0.13, 0.52, golpe); var g0 = _pico(0, 0.05, 0.13, golpe); pos += Vector3(-0.09, 0.05, -0.20) * g1 + Vector3(0.03, 0, 0.07) * g0; rot += Vector3(0.22, 1.05, 0.75) * g1; if golpe > 0.52: golpe = -1
	transform = Transform3D(Basis.from_euler(rot), pos)
	for m in _mats: m.fov_override = lerpf(58.0, 44.0, A)
	malla.lente.material_override.set_shader_parameter("fov", lerpf(58.0, 44.0, A)); fogo.material_override.set_shader_parameter("fov", lerpf(58.0, 44.0, A))
	malla.cerrojo.position = Vector3(0, 0, _cer); malla.gatillo.rotation.x = 0.25 * float(_cad > 0); malla.cargador.position = baja; malla.cargador.rotation = Vector3(0.5, 0, 0.2) * (baja.length() / 0.44); malla.cargador.visible = not suelta
	_fg = maxf(0, _fg - dt / 0.045); fogo.visible = _fg > 0.25; luz.light_energy = 5.5 * minf(_fg, 1.0)
	# ---- brazos
	var inv = transform.affine_inverse(); var D: Dictionary = ag.derecha; var I: Dictionary = ag.izquierda; var C: Dictionary = ag.cargador
	_brazo(br[0], _t3(D.mano), D.dedos, D.dedos, 0.0, D.ejes, inv * Vector3(0.20, -0.27, 0.13), inv.basis * Vector3(0.75, -1, 0.15), false)
	var ma = _t3(I.mano); var mb = _t3(C.mano); mb.origin += baja; mb = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0.2) * (baja.length() / 0.44)) * mb.basis, mb.origin)
	if reten > 0: mb = mb.interpolate_with(Transform3D(mb.basis.rotated(Vector3.RIGHT, 0.5), Vector3(-0.075, -0.062, 0.02)), reten)
	var mk = ma.interpolate_with(mb, bi); mk.origin += Vector3(-0.05, -0.035, 0) * sin(bi * PI); _brazo(br[1], mk, I.dedos, C.dedos, bi, I.ejes, inv * Vector3(-0.19, -0.29, 0.06), inv.basis * Vector3(-0.8, -1, 0.1), true, reten + 0.55 * sin(bi * PI))

func _t3(a) -> Transform3D: return Transform3D(Basis(Vector3(a[0][0], a[1][0], a[2][0]), Vector3(a[0][1], a[1][1], a[2][1]), Vector3(a[0][2], a[1][2], a[2][2])), Vector3(a[0][3], a[1][3], a[2][3]))

func _brazo(b: Dictionary, m: Transform3D, da: Dictionary, dc: Dictionary, k: float, ejes: Dictionary, hombro: Vector3, polo: Vector3, _izq: bool, abre := 0.0) -> void:
	var s: Skeleton3D = b.sk; var L: Dictionary = b.L; var mu = m.origin; var l1 = 0.28; var l2 = 0.27; var d = mu - hombro; var di = d.length(); var u = d / di
	if di > (l1 + l2) * 0.985: hombro = mu - u * (l1 + l2) * 0.985; di = (l1 + l2) * 0.985
	var a = acos(clampf((l1 * l1 + di * di - l2 * l2) / (2 * l1 * di), -1, 1)); var p = (polo - u * polo.dot(u)).normalized(); var codo = hombro + u * cos(a) * l1 + p * sin(a) * l1
	var fa = (mu - codo).normalized(); var up = (m.basis * Vector3.UP); up = (up - fa * up.dot(fa)); up = up.normalized() if up.length() > 0.05 else Vector3.UP
	var ba_ = Basis.looking_at(fa, up); var br_ = Basis.looking_at((codo - hombro).normalized(), up.slerp(-p, 0.5) if absf(up.dot(p)) < 0.95 else up)
	_g(s, b, "brazo", Transform3D(br_ * L.brazo.basis, hombro)); _g(s, b, "antebrazo", Transform3D(ba_ * L.antebrazo.basis, codo)); _g(s, b, "mano", m * L.mano)
	for f in da:
		for i in 3:
			var n = f + str(i + 1); var q = lerpf(da[f][i], dc[f][i], k) * (1.0 - 0.55 * clampf(abre, 0, 1)); var ej = Vector3(ejes[n][0], ejes[n][1], ejes[n][2]); var R: Basis = L[n].basis; var ix = b.ix[n]
			if f == "indice" and not _izq and _cad > 0: q += [0, 7, 5][i]
			s.set_bone_pose_rotation(ix, (s.get_bone_rest(ix).basis * (R.inverse() * (Basis(Vector3.UP, -1.0) if f == "pulgar" and i == 0 and not _izq else Basis()) * Basis(ej, deg_to_rad(-q)) * R)).get_rotation_quaternion())
func _g(s: Skeleton3D, b: Dictionary, n: String, t: Transform3D) -> void:
	var i: int = b.ix[n]; var p = s.get_bone_parent(i); var l = t if p < 0 else s.get_bone_global_pose(p).affine_inverse() * t; s.set_bone_pose_position(i, l.origin); s.set_bone_pose_rotation(i, l.basis.get_rotation_quaternion())
func punta() -> Vector3: return to_global(Vector3(0, 0.0375, -0.55))
