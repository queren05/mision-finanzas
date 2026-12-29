class_name Infectado
extends Node3D
## Infectado: animaciones capturadas de personas, golpes por hueso y salida de boquetes. La puntería se calcula contra sus huesos.
enum { SALE, VA, ATACA, TROPIEZA, MUERE }
const MODELOS := { "pescador": "res://assets/infectados/pescador.glb", "marinero": "res://assets/infectados/marinero.glb", "corredor": "res://assets/infectados/corredor.glb" }
const ANDAR := ["anda_brazos", "anda_borracho", "anda_torcido", "anda_encogido", "anda_rigido", "anda_acecho", "anda_pierna"]
const CORRER := ["corre_brazos", "corre_loco", "corre_doblado"]
const TRAMOS := [["Head", "", 0.135, 0], ["Neck", "Head", 0.09, 0], ["Hips", "Spine1", 0.185, 1], ["Spine1", "Neck", 0.215, 1], ["LeftArm", "LeftForeArm", 0.085, 2], ["LeftForeArm", "LeftHand", 0.08, 2], ["RightArm", "RightForeArm", 0.10, 2], ["RightForeArm", "RightHand", 0.12, 2], ["LeftUpLeg", "LeftLeg", 0.11, 3], ["LeftLeg", "LeftFoot", 0.085, 3], ["RightUpLeg", "RightLeg", 0.11, 3], ["RightLeg", "RightFoot", 0.085, 3]]
static var _anims: AnimationLibrary
var juego
var tipo := "pescador"
var est := SALE
var vida := 100.0
var vel := Vector3.ZERO
var sk: Skeleton3D
var ap: AnimationPlayer
var hu := {}
var re: Reaccion
var paso_an := ""
var esc_vel := 1.0
var camino := PackedVector3Array()
var ci := 0
var _tc := 0.0
var _t := 0.0
var _pego := false
var _an := ""
var rumbo := 0.0
var sombra: MeshInstance3D
var _gr := 0.0
var _mudo := 0.0
var atasco := 0.0
var sin_cabeza := false
var muerto_t := 0.0
var _acum := 0.0
var _hondo := 0.0
var de_pie := false        # entra andando desde lo oscuro, sin salir del suelo

class Reaccion extends SkeletonModifier3D:
	var g := {}          # hueso -> [ángulo, velocidad] en ejes del esqueleto
	var mira := Vector2.ZERO
	var cab := -1; var cue := -1
	var sin_cab := false
	func empuja(b: int, w: Vector3) -> void:
		if not g.has(b): g[b] = [Vector3.ZERO, Vector3.ZERO]
		g[b][1] += w
	func _process_modification_with_delta(dt: float) -> void:
		var s = get_skeleton(); dt = minf(dt, 0.033)
		for b in g.keys():
			var q = g[b]; q[1] += (-q[0] * 150.0 - q[1] * 13.0) * dt; q[0] += q[1] * dt; q[0] = q[0].limit_length(0.9)
			if q[0].length_squared() < 1e-6 and q[1].length_squared() < 1e-4: g.erase(b); continue
			var p = s.get_bone_global_pose(b); var e = Basis(q[0].normalized(), q[0].length()) if q[0].length() > 0.0005 else Basis(); s.set_bone_global_pose(b, Transform3D(e * p.basis, p.origin))
		if mira != Vector2.ZERO and not sin_cab:
			for b in [cue, cab]: var p = s.get_bone_global_pose(b); s.set_bone_global_pose(b, Transform3D(Basis(Vector3.UP, mira.x * 0.5) * Basis(Vector3.RIGHT, mira.y * 0.5) * p.basis, p.origin))
		if sin_cab: s.set_bone_pose_scale(cab, Vector3.ONE * 0.001)

func _ready() -> void:
	var m: Node3D = load(MODELOS[tipo]).instantiate(); add_child(m); sk = m.find_children("*", "Skeleton3D", true, false)[0]; ap = m.find_child("AnimationPlayer", true, false); if _anims == null: _anims = load("res://assets/infectados/anims.res")
	ap.add_animation_library("m", _anims); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; ap.playback_default_blend_time = 0.22
	for b in sk.get_bone_count(): hu[String(sk.get_bone_name(b)).replace("mixamorig_", "").replace("mixamorig:", "").replace("mixamorig", "")] = b
	re = Reaccion.new(); re.cab = hu.Head; re.cue = hu.Neck; sk.add_child(re)
	for n in m.find_children("*", "MeshInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.lod_bias = 1.0; n.layers = 1 | (1 << 11)
		for i in n.mesh.get_surface_count(): n.set_surface_override_material(i, _material(n.mesh.surface_get_material(i)))
	var e = randf_range(0.96, 1.05); scale = Vector3.ONE * e
	sombra = MeshInstance3D.new(); var q = PlaneMesh.new(); q.size = Vector2(1.7, 1.7); sombra.mesh = q; sombra.material_override = _sombra(); sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sombra.position.y = 0.022; add_child(sombra); sombra.top_level = true
	rotation.y = rumbo; ci = 0; _mudo = randf_range(2, 6); _t = 0
	if de_pie: est = VA; _elige(); ap.advance(0.0)
	else: var s = ["sale_1", "sale_2"].pick_random(); _toca(s, 0.0, 1.45 if tipo != "corredor" else 1.9); est = SALE; ap.advance(0.0)
static var _mats := {}
static var _somb: StandardMaterial3D
static func _material(m: StandardMaterial3D) -> StandardMaterial3D:
	if not _mats.has(m): var n = m.duplicate(); n.roughness = 1.0; n.rim_enabled = true; n.rim = 0.35; n.rim_tint = 0.3; n.metallic_specular = 0.42; n.emission_enabled = n.albedo_texture != null; n.emission_texture = n.albedo_texture; n.emission = Color(0.33, 0.35, 0.40); n.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; n.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX; _mats[m] = n
	return _mats[m]
static func _sombra() -> StandardMaterial3D:
	if _somb == null:
		_somb = StandardMaterial3D.new(); _somb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _somb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var g = GradientTexture2D.new(); var gr = Gradient.new(); gr.set_color(0, Color(0, 0, 0, 0.72)); gr.set_color(1, Color(0, 0, 0, 0)); gr.add_point(0.45, Color(0, 0, 0, 0.34)); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 64; g.height = 64; _somb.albedo_texture = g; _somb.render_priority = -1
	return _somb

func _toca(n: String, mezcla := 0.22, v := 1.0) -> void: _an = n; ap.play("m/" + n, mezcla, v); if mezcla == 0.0: ap.seek(0, true)
func _an_len() -> float: return ap.current_animation_length / maxf(0.01, ap.speed_scale * ap.get_playing_speed())
func pos_hueso(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(hu[n]).origin

func actualiza(dt: float) -> void:
	_t += dt; var J: Jugador = juego.jugador; var d = J.global_position - global_position; d.y = 0; var lej = d.length()
	match est:
		SALE:
			if not _pego and _t > 0.12: _pego = true; juego.fx.tierra(global_position); Sonido.en("tierra", global_position, -3)
			if _t > _an_len() - 0.25: est = VA; _pego = false; _elige()
		VA: _anda(dt, d, lej)
		ATACA:
			var l = _anims.get_animation(_an); var g = float(l.get_meta("golpe", 0.68)) / maxf(0.1, ap.get_playing_speed()); _gira(atan2(d.x, d.z), dt, 5.0 if _t < g else 1.0); var av = 0.0
			if _t < g and lej > 1.05: av = 1.5
			vel = vel.lerp(d.normalized() * av, 1 - exp(-dt * 8)); _mueve(dt, lej)
			if not _pego and _t >= g:
				_pego = true
				if J.vivo and lej < 1.75 and absf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)) < 1.0 and absf(J.global_position.y - global_position.y) < 1.3: J.dano(26 if tipo != "corredor" else 20, global_position)
			if _t > _an_len() - 0.2: est = VA; _elige()
		TROPIEZA: vel = vel.lerp(Vector3.ZERO, 1 - exp(-dt * 5)); _mueve(dt, lej); if _t > 0.6: est = VA; _elige()
		MUERE:
			muerto_t += dt; vel = vel.lerp(Vector3.ZERO, 1 - exp(-dt * 6)); global_position += vel * dt; if muerto_t > 7.0: position.y -= dt * 0.14; _hondo += dt * 0.14
			if muerto_t > 10.5: juego.quita(self); return
	if est in [VA, ATACA]:
		var l = to_local(J.cam.global_position); re.mira = re.mira.lerp(Vector2(clampf(atan2(l.x, l.z), -0.9, 0.9), clampf(-atan2(l.y - 1.55, Vector2(l.x, l.z).length()), -0.5, 0.5)), 1 - exp(-dt * 4)); _mudo -= dt
		if _mudo < 0: _mudo = randf_range(5, 12); Sonido.en("gru_" + str(randi() % 8), global_position + Vector3(0, 1.5, 0), -5, 1.0 if tipo != "corredor" else 1.2, 0.12)
	else: re.mira = re.mira.lerp(Vector2.ZERO, 1 - exp(-dt * 8))
	# de lejos se anima la mitad de veces
	_acum += dt; if lej < 16 or Engine.get_process_frames() % 2 == get_instance_id() % 2: ap.advance(_acum); _acum = 0
	var h = pos_hueso("Hips"); sombra.global_transform = Transform3D(Basis(Vector3.UP, rotation.y).scaled(Vector3.ONE * clampf(0.75 + (1.1 - h.y + global_position.y) * 0.5, 0.5, 1.2)), Vector3(h.x, maxf(global_position.y, 0.0) + 0.024, h.z)); sombra.visible = h.y - global_position.y > 0.12 and _hondo < 0.1

func _elige() -> void:
	_t = 0; var r: float = juego.ritmo
	if tipo == "corredor": paso_an = "corre_deprisa"
	elif paso_an == "" or paso_an == "anda_pierna" or est != VA or true:
		if paso_an == "": paso_an = CORRER.pick_random() if randf() < r else ANDAR.pick_random()
	esc_vel = randf_range(1.15, 1.45) if paso_an.begins_with("anda") else randf_range(1.25, 1.55) if tipo != "corredor" else randf_range(1.45, 1.7); _toca(paso_an, 0.28, esc_vel); ap.seek(randf() * ap.current_animation_length * 0.9)

func _anda(dt: float, d: Vector3, lej: float) -> void:
	_tc -= dt
	if _tc <= 0: _tc = 0.35 + randf() * 0.25 + lej * 0.02; camino = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, juego.jugador.global_position, true); ci = 1
	var o = d
	while ci < camino.size() and Vector2(camino[ci].x - global_position.x, camino[ci].z - global_position.z).length() < 0.45: ci += 1
	if ci < camino.size() and lej > 1.6: o = camino[ci] - global_position; o.y = 0
	var v0 = float(_anims.get_animation(paso_an).get_meta("vel")) * esc_vel * scale.x; var q = o.normalized() * v0; var s = Vector3.ZERO
	for z in juego.vivos:
		if z == self or z.est == MUERE: continue
		var e = global_position - z.global_position; e.y = 0; var l = e.length(); if l < 0.95: s += e / maxf(l, 0.05) * (0.95 - l) * 2.6
	q += s; _gira(atan2(q.x, q.z) if lej > 1.4 else atan2(d.x, d.z), dt, 4.2); var ali = clampf(cos(wrapf(atan2(q.x, q.z) - rotation.y, -PI, PI)), 0.15, 1.0); vel = vel.lerp(q * ali, 1 - exp(-dt * 7)); var ant = global_position; _mueve(dt, lej)
	var re_ = (global_position - ant).length() / maxf(dt, 0.001); if re_ < v0 * 0.2 and lej > 2: atasco += dt
	else: atasco = maxf(0, atasco - dt)
	ap.speed_scale = clampf(re_ / maxf(v0, 0.1), 0.55, 1.15)
	if lej < 1.32 and juego.jugador.vivo and absf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)) < 0.7 and not juego.tapado(global_position + Vector3(0, 1.2, 0), juego.jugador.cam.global_position):
		est = ATACA; _t = 0; _pego = false; ap.speed_scale = 1.0; _toca("ataca_" + str(randi_range(1, 4)), 0.16, 1.12 if tipo != "corredor" else 1.35); Sonido.en("gru_" + str(randi() % 6), global_position + Vector3(0, 1.5, 0), -5, 1.0, 0.12)
	elif not juego.jugador.vivo and lej < 1.8 and _an != "quieto_1": vel = Vector3.ZERO; paso_an = "anda_borracho"

func _gira(a: float, dt: float, r: float) -> void: rotation.y += clampf(wrapf(a - rotation.y, -PI, PI), -r * dt, r * dt)
func _mueve(dt: float, _lej: float) -> void:
	var n = global_position + vel * dt; var J: Vector3 = juego.jugador.global_position; var e = n - J; e.y = 0; var m = 0.92 if juego.jugador.vivo else 0.4
	if e.length() < m and absf(J.y - n.y) < 1.5: n = J + (e.normalized() if e.length() > 0.01 else Vector3.FORWARD) * m; n.y = global_position.y
	var c = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, n); c.y = 0.0 if c.y < 0.35 else c.y; if Vector2(c.x - n.x, c.z - n.z).length() < 1.5: n.x = c.x; n.z = c.z
	n.y = lerpf(global_position.y, c.y, minf(1, dt * 8)); global_position = n

## Rayo contra los huesos: {t, zona, hueso, p} o vacío
func rayo(o: Vector3, d: Vector3, gordo := 0.0) -> Dictionary:
	var c = global_position + Vector3(0, 0.9, 0) - o; var tc = c.dot(d); if tc < -1.5 or (c - d * tc).length() > 1.7 + gordo: return {}
	var mejor = {}
	for q in TRAMOS:
		if sin_cabeza and q[3] == 0: continue
		var a = pos_hueso(q[0]); var b = a + (sk.global_transform.basis * sk.get_bone_global_pose(hu.Head).basis.y).normalized() * 0.15 if q[1] == "" else pos_hueso(q[1]); if q[1] == "": a = a.lerp(b, 0.35)
		var r = float(q[2]) * scale.x + gordo; var ab = b - a; var pts = Geometry3D.get_closest_points_between_segments(o, o + d * 90.0, a, b); var dd = pts[0].distance_to(pts[1]); if dd > r or ab.length() < 0.0001: continue
		var t = (pts[0] - o).dot(d) - sqrt(maxf(0, r * r - dd * dd)); if t > 0 and (mejor.is_empty() or t < mejor.t - (0.12 if q[3] == 0 else 0.0)): mejor = { "t": t, "zona": q[3], "hueso": q[0], "p": o + d * t }
	return mejor

func golpea(n: float, h: Dictionary, d: Vector3, culata := false) -> bool:
	if est == MUERE: return false
	vida -= n; var L = global_basis.inverse() * d; var f = 9.0 if not culata else 20.0; var eje = Vector3.UP.cross(L).normalized()
	re.empuja(hu.get(h.hueso, hu.Spine1), eje * f * (1.0 if h.zona != 0 else 1.25)); re.empuja(hu.Spine1, (eje * 0.35 + Vector3.UP * (h.p - global_position).dot(global_basis.x) * -1.6) * f); vel += d * Vector3(1, 0, 1) * (0.35 if not culata else 2.2)
	if vida <= 0: _muere(d, h, culata); return true
	if est == VA and (culata or randf() < (0.34 if h.zona == 3 else 0.05)): est = TROPIEZA; _t = 0; ap.speed_scale = 1; _toca("quieto_1", 0.14, 1.6)
	return false
func _muere(d: Vector3, h: Dictionary, culata: bool) -> void:
	est = MUERE; _t = 0; ap.speed_scale = 1.0; var fr = d.dot(global_basis.z)     # >0: el tiro llega por detrás
	_toca("muere_" + str(randi_range(1, 5)), 0.10, randf_range(1.0, 1.2)); vel = d * Vector3(1, 0, 1) * (1.6 if culata else 0.9 + 0.5 * float(fr < 0)); Sonido.en(["z_death1", "z_death2", "z_death3"].pick_random(), global_position + Vector3(0, 1.4, 0), -5, 0.9, 0.12)
	if h.zona == 0 and not culata: sin_cabeza = true; re.sin_cab = true; juego.fx.cabeza(pos_hueso("Head"), d); Sonido.en("headshot", h.p, -3)
