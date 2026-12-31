class_name Infectado
extends Node3D
## Infectado: animaciones capturadas de personas, golpes por hueso y salida de boquetes. La puntería se calcula contra sus huesos.
enum { SALE, VA, ATACA, TROPIEZA, MUERE, GRITA }
const MODELOS := { "pescador": "res://assets/infectados/pescador.glb", "marinero": "res://assets/infectados/marinero.glb", "corredor": "res://assets/infectados/corredor.glb", "recluso": "res://assets/infectados/recluso.glb", "bruto": "res://assets/infectados/bruto.glb" }
const ANDAR := ["anda_1", "anda_2", "anda_3", "anda_4", "anda_5", "anda_6"]
const TROTAR := ["trota_1", "trota_2", "trota_3", "trota_4"]
const CORRER := ["esprinta_1", "esprinta_2", "esprinta_3"]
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
var re: Cuerpo
var vida_max := 100.0
var repta := false         # sin piernas: se arrastra a por ti
var grito := false
var _mal := { "p": 0.0, "Left": 0.0, "Right": 0.0 }
var _gim := 0.0
var gordo := 1.0
var paso_an := ""
var esc_vel := 1.0
var lejano := false    # lejos y sin que se le vea: puede ir más deprisa sin que cante
var atras := 0.0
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

func _ready() -> void:
	var m: Node3D = load(MODELOS[tipo]).instantiate(); add_child(m); sk = m.find_children("*", "Skeleton3D", true, false)[0]; ap = m.find_child("AnimationPlayer", true, false); if _anims == null: _anims = load("res://assets/infectados/anims.res")
	ap.add_animation_library("m", _anims); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; ap.playback_default_blend_time = 0.22
	for b in sk.get_bone_count(): hu[String(sk.get_bone_name(b)).replace("mixamorig_", "").replace("mixamorig:", "").replace("mixamorig", "")] = b
	re = Cuerpo.new(); re.hu = hu; re.prepara(sk); sk.add_child(re); vida_max = vida; grito = randf() > 0.4 or tipo == "bruto"
	var va = [randi() % PIEL.size(), randi() % TELA.size()]
	for n in m.find_children("*", "MeshInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Ajustes.ultra() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.lod_bias = 1.0; n.layers = 1 | (1 << 11)
		for i in n.mesh.get_surface_count(): n.set_surface_override_material(i, _material(n.mesh.surface_get_material(i), va))
	var e = randf_range(0.95, 1.06) * (1.26 if tipo == "bruto" else 1.0); gordo = 1.35 if tipo == "bruto" else 1.0; var an = randf_range(0.94, 1.09) if tipo != "bruto" else 1.0; scale = Vector3(e * an, e, e * an)
	sombra = MeshInstance3D.new(); var q = PlaneMesh.new(); q.size = Vector2(1.7, 1.7); sombra.mesh = q; sombra.material_override = _sombra(); sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sombra.position.y = 0.022; add_child(sombra); sombra.top_level = true
	rotation.y = rumbo; ci = 0; _mudo = randf_range(2, 6); _t = 0
	if de_pie: est = VA; _elige(); ap.advance(0.0)
	else: var s = ["sale_1", "sale_2"].pick_random(); _toca(s, 0.0, 1.45 if tipo != "corredor" else 1.9); est = SALE; ap.advance(0.0)
## para que dos del mismo tipo no parezcan gemelos
const PIEL := [Color(1, 1, 1), Color(0.80, 0.86, 0.90), Color(0.90, 0.95, 0.74), Color(0.72, 0.60, 0.52)]
const TELA := [Color(1, 1, 1), Color(0.70, 0.71, 0.74), Color(0.88, 0.80, 0.68), Color(0.56, 0.53, 0.50)]
static var _mats := {}
static var _somb: StandardMaterial3D
static func _material(m: StandardMaterial3D, va := [0, 0]) -> StandardMaterial3D:
	var tela = "tela" in m.resource_name; var k = [m, va[1 if tela else 0]]
	if not _mats.has(k): var n = m.duplicate(); var c: Color = TELA[k[1]] if tela else PIEL[k[1]]; n.albedo_color *= c; n.set_meta("tono", c); n.roughness = 1.0; n.rim_enabled = true; n.rim = 0.16; n.rim_tint = 0.3; n.metallic_specular = _lustre(); n.emission_enabled = n.albedo_texture != null; n.emission_texture = n.albedo_texture; n.emission = _propia() * c; n.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; n.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX; _mats[k] = n
	return _mats[k]
static func _propia() -> Color: return Color(0.36, 0.37, 0.41) if Ajustes.ultra() else Color(0.56, 0.58, 0.62)   # en Ultra los iluminan las lámparas
static func _lustre() -> float: return 0.11 if Ajustes.ultra() else 0.27   # las lámparas de verdad ya sacan brillo de sobra
static func pon_ultra() -> void:
	for m in _mats: _mats[m].emission = _propia() * _mats[m].get_meta("tono"); _mats[m].metallic_specular = _lustre()
static func _sombra() -> StandardMaterial3D:
	if _somb == null:
		_somb = StandardMaterial3D.new(); _somb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _somb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var g = GradientTexture2D.new(); var gr = Gradient.new(); gr.set_color(0, Color(0, 0, 0, 0.72)); gr.set_color(1, Color(0, 0, 0, 0)); gr.add_point(0.45, Color(0, 0, 0, 0.34)); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 64; g.height = 64; _somb.albedo_texture = g; _somb.render_priority = -1
	return _somb

func _toca(n: String, mezcla := 0.22, v := 1.0) -> void: _an = n; ap.play("m/" + n, mezcla, v, v < 0); if mezcla == 0.0: ap.seek(0, true)
func _an_len() -> float: return ap.current_animation_length / maxf(0.01, absf(ap.speed_scale * ap.get_playing_speed()))
func _gime(son: String, db := -5.0, tono := 1.0) -> void: _gim = 1.1; Sonido.en(son, global_position + Vector3(0, 1.5 if not repta else 0.5, 0), db, tono * _voz * (0.72 if tipo == "bruto" else 1.2 if tipo == "corredor" else 1.0), 0.04)
var _voz := randf_range(0.88, 1.12)   # cada uno la suya
var _apoyo := 0
var _que := 0.0
## pisadas: suena el pie que acaba de quedar abajo
func _pisadas(lej: float) -> void:
	if est == SALE or est == MUERE or lej > 15.0 or vel.length() < 0.25: return
	var i = pos_hueso("LeftHand" if repta else "LeftFoot").y; var d = pos_hueso("RightHand" if repta else "RightFoot").y; if absf(i - d) < 0.035: return
	var a = -1 if i < d else 1; if a == _apoyo: return
	_apoyo = a; var M = juego.mapa; var p = global_position
	if repta: Sonido.pisa(Sonido.toma("arrastra_", 4), p, -7.0); return
	var n = Sonido.toma("paso_chapa_", 6) if M.chapa(p) else Sonido.toma("step_", 8) if M.dentro(p) else Sonido.toma("paso_agua_", 6)
	Sonido.pisa(n, p, (-3.0 if tipo == "bruto" else -10.0) + (2.0 if vel.length() > 2.0 else 0.0), 0.72 if tipo == "bruto" else 0.92)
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
			if repta: g = 0.62
			if _t < g and lej > 1.05: av = 1.5 if not repta else 0.5
			vel = vel.lerp(d.normalized() * av, 1 - exp(-dt * 8)); _mueve(dt, lej)
			if not _pego and _t >= g:
				_pego = true
				if J.vivo and lej < 1.75 and absf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)) < 1.0 and absf(J.global_position.y - global_position.y) < 1.3: J.dano({ "corredor": 20, "bruto": 48 }.get(tipo, 26) if not repta else 14, global_position)
			if _t > (_an_len() - 0.2 if not repta else 1.25): est = VA; _elige()
		GRITA:
			vel = vel.lerp(Vector3.ZERO, 1 - exp(-dt * 9)); _gira(atan2(d.x, d.z), dt, 3.0); _mueve(dt, lej); if _t > _an_len() - 0.22: est = VA; _elige()
		TROPIEZA: vel = vel.lerp(Vector3.ZERO, 1 - exp(-dt * 5)); _mueve(dt, lej); if _t > _dura: est = VA; _elige()
		MUERE:
			muerto_t += dt
			if muerto_t > 8.0: re.hunde(dt * 0.16); _hondo += dt * 0.16
			if muerto_t > 11.0: juego.quita(self); return
	_vida(dt, J, lej); _pisadas(lej); _que -= dt
	# de lejos se anima la mitad de veces
	_acum += dt; if (lej < 16 and _se_ve) or Engine.get_process_frames() % 2 == get_instance_id() % 2: ap.advance(_acum); _acum = 0
	var h = pos_hueso("Hips") if est != MUERE or re._pun.is_empty() else re._pun[0]; sombra.global_transform = Transform3D(Basis(Vector3.UP, rotation.y).scaled(Vector3.ONE * clampf(0.75 + (1.1 - h.y + global_position.y) * 0.5, 0.5, 1.2)), Vector3(h.x, maxf(global_position.y, 0.0) + 0.024, h.z)); sombra.visible = h.y - global_position.y > 0.12 and _hondo < 0.1

var _dura := 0.6
static var cine := false       # en el tráiler todos llevan todo el detalle
var _se_ve := true
## todo lo que se mueve encima de la animación: mirada, boca, brazos y detalle según lo lejos que esté
func _vida(dt: float, J: Jugador, lej: float) -> void:
	_se_ve = J.cam.is_position_in_frustum(global_position + Vector3(0, 1.0, 0)) or lej < 3.0; re.detalle = 0.0 if not _se_ve else 1.0 if lej < 9 else 0.65 if lej < 14 else 0.4 if lej < 24 else 0.0; re.suelo = global_position.y; if cine: _se_ve = true; re.detalle = 1.0
	_gim = maxf(0, _gim - dt)
	if est == MUERE: re.boca = 0.0; return
	var f = clampf(1.0 - (lej - 1.5) / 6.0, 0, 1); re.furia = lerpf(re.furia, f if J.vivo else 0.0, 1 - exp(-dt * 2)); re.pies = est == VA and not repta and _t > 0.4
	var bo = 0.55 * sin(clampf(_gim / 1.1, 0, 1) * PI); var al = 0.0
	if est in [VA, ATACA, GRITA]:
		var l = to_local(J.cam.global_position); re.mira = re.mira.lerp(Vector2(clampf(atan2(l.x, l.z), -1.1, 1.1), clampf(-atan2(l.y - (1.55 if not repta else 0.5), Vector2(l.x, l.z).length()), -0.6, 0.5)) * (1.0 if est != GRITA else 0.3), 1 - exp(-dt * 5)); _mudo -= dt
		if est == VA and J.vivo and lej < 4.2: al = clampf((4.2 - lej) / 2.4, 0, 0.85) * (1.0 if tipo != "bruto" else 0.5)
		if est == ATACA: bo = 0.95 if _t < 0.5 else maxf(0.0, 0.9 - (_t - 0.5) * 6.0); al = 0.35 if not repta else sin(clampf(_t / 1.2, 0, 1) * PI) * 1.2
		if est == GRITA: bo = sin(clampf(_t / _an_len(), 0, 1) * PI) * 1.1
		if _mudo < 0: _mudo = randf_range(4, 10); _gime(Sonido.toma("gru_", 14))
	else: re.mira = re.mira.lerp(Vector2.ZERO, 1 - exp(-dt * 8))
	re.boca = bo; re.alcanza = al; re.blanco = J.cam.global_position + Vector3(0, -0.28, 0)

func _esp_ya() -> void: re._t_esp = 0.0
func _elige() -> void:
	if repta: _t = 0; esc_vel = randf_range(1.5, 1.9); paso_an = "gatea"; _toca(paso_an, 0.3, esc_vel); return
	if tipo == "bruto" and paso_an == "": paso_an = "anda_bruto"
	_t = 0; var r: float = juego.ritmo
	if tipo == "corredor": paso_an = CORRER.pick_random()
	elif paso_an == "": var u = randf(); paso_an = CORRER.pick_random() if u < r * 0.45 else TROTAR.pick_random() if u < r * 1.5 else ANDAR.pick_random()
	esc_vel = randf_range(0.96, 1.08) if tipo != "corredor" else randf_range(1.02, 1.12)   # a la velocidad a la que se grabó: acelerar un paso lo vuelve de juguete
	_toca(paso_an, 0.28, esc_vel); ap.seek(randf() * ap.current_animation_length * 0.9)

## metros que le quedan por andar hasta el jugador
func queda() -> float:
	if camino.size() < 2: return global_position.distance_to(juego.jugador.global_position)
	var s = 0.0; var p = global_position
	for i in range(mini(ci, camino.size() - 1), camino.size()): s += p.distance_to(camino[i]); p = camino[i]
	return s
func aprieta() -> void:
	if est == VA and not repta and tipo != "bruto" and paso_an in ANDAR: paso_an = TROTAR.pick_random(); _elige()
func _anda(dt: float, d: Vector3, lej: float) -> void:
	_tc -= dt
	if _tc <= 0: _tc = 0.35 + randf() * 0.25 + lej * 0.02; camino = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, juego.jugador.global_position, true); ci = 1
	var o = d
	while ci < camino.size() and Vector2(camino[ci].x - global_position.x, camino[ci].z - global_position.z).length() < 0.45: ci += 1
	if ci < camino.size() and lej > 1.6: o = camino[ci] - global_position; o.y = 0
	var v0 = float(_anims.get_animation(paso_an).get_meta("vel")) * esc_vel * scale.x * (2.0 if lejano and tipo != "corredor" else 1.0); var q = o.normalized() * v0; var s = Vector3.ZERO
	for z in juego.vivos:
		if z == self or z.est == MUERE: continue
		var e = global_position - z.global_position; e.y = 0; var l = e.length(); if l < 0.95: s += e / maxf(l, 0.05) * (0.95 - l) * 2.6
	q += s; _gira(atan2(q.x, q.z) if lej > 1.4 else atan2(d.x, d.z), dt, 4.2); var ali = clampf(cos(wrapf(atan2(q.x, q.z) - rotation.y, -PI, PI)), 0.15, 1.0); vel = vel.lerp(q * ali, 1 - exp(-dt * 7)); var ant = global_position; _mueve(dt, lej)
	rotation.z = 0.0; var re_ = (global_position - ant).length() / maxf(dt, 0.001); if re_ < v0 * 0.2 and lej > 2: atasco += dt
	else: atasco = maxf(0, atasco - dt)
	ap.speed_scale = clampf(re_ / maxf(v0, 0.1), 0.55, 1.15)
	if not grito and _t > 1.0 and lej < 10 and lej > 3.5 and not repta and juego.jugador.vivo and _se_ve: grito = true; est = GRITA; _t = 0; ap.speed_scale = 1.0; _toca(["grita_1", "grita_2"].pick_random(), 0.25, 1.05); _gime("z_roar" + str(randi_range(1, 3)), 1.0, 0.95); return
	if lej < (1.32 if tipo != "bruto" else 1.7) and juego.jugador.vivo and absf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)) < 0.7 and not juego.tapado(global_position + Vector3(0, 1.2, 0), juego.jugador.cam.global_position):
		est = ATACA; _t = 0; _pego = false; ap.speed_scale = 1.0; _ataca()
	elif not juego.jugador.vivo and lej < 1.8 and _an != "quieto_1": vel = Vector3.ZERO; paso_an = "anda_6"

func _ataca() -> void:
	_gime(Sonido.toma("ata_", 8), -3.0); if repta: return
	var n = "ataca_" + str(randi_range(1, 8)); _toca(n, 0.16, clampf(float(_anims.get_animation(n).get_meta("golpe", 0.68)) / (0.62 if tipo != "bruto" else 0.85), 0.85, 1.9) * (1.0 if tipo != "corredor" else 1.2))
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
		var r = float(q[2]) * scale.x * self.gordo + gordo; var ab = b - a; var pts = Geometry3D.get_closest_points_between_segments(o, o + d * 90.0, a, b); var dd = pts[0].distance_to(pts[1]); if dd > r or ab.length() < 0.0001: continue
		var t = (pts[0] - o).dot(d) - sqrt(maxf(0, r * r - dd * dd)); if t > 0 and (mejor.is_empty() or t < mejor.t - (0.12 if q[3] == 0 else 0.0)): mejor = { "t": t, "zona": q[3], "hueso": q[0], "p": o + d * t }
	return mejor

func golpea(n: float, h: Dictionary, d: Vector3, culata := false) -> bool:
	if est == MUERE: return false
	vida -= n; var L = global_basis.inverse() * d; var f = 9.0 if not culata else 20.0; var eje = Vector3.UP.cross(L).normalized()
	re.empuja(hu.get(h.hueso, hu.Spine1), eje * f * (1.0 if h.zona != 0 else 1.25)); re.empuja(hu.Spine1, (eje * 0.35 + Vector3.UP * (h.p - global_position).dot(global_basis.x) * -1.6) * f); vel += d * Vector3(1, 0, 1) * (0.35 if not culata else 2.2)
	if vida <= 0: _muere(d, h, culata, n); return true
	if _que <= 0: _que = randf_range(0.5, 1.1); _gime(Sonido.toma("due_", 8), -6.0)
	if h.zona == 3 and tipo != "bruto":
		_mal.p += n
		if not repta and _mal.p > vida_max * 0.5: repta = true; est = VA; ap.speed_scale = 1.0; _elige(); _gime(Sonido.toma("mue_", 6), -6); return false
	if h.zona == 2 and tipo != "bruto" and re.sin_brazo == "" and (h.hueso.ends_with("ForeArm") or n > 90):
		var br = "Left" if h.hueso.begins_with("Left") else "Right"; _mal[br] += n
		if _mal[br] > vida_max * 0.42: re.sin_brazo = br; juego.fx.cabeza(pos_hueso(br + "ForeArm"), d); Sonido.en(Sonido.toma("headshot", 4, 1), h.p, -7)
	if repta: return false
	if est in [VA, GRITA] and (culata or n > vida_max * 0.45 or randf() < (0.30 if h.zona == 3 else 0.05)) and (tipo != "bruto" or randf() < 0.15): est = TROPIEZA; _t = 0; ap.speed_scale = 1; _dura = randf_range(0.65, 0.95); vel = d * Vector3(1, 0, 1) * (2.4 if culata else 1.3); _toca("tropieza_" + str(randi_range(1, 3)), 0.12, 1.15 * (1.0 if d.dot(global_basis.z) > 0 else -1.0))
	return false
func _muere(d: Vector3, h: Dictionary, culata: bool, n := 40.0) -> void:
	est = MUERE; _t = 0; ap.speed_scale = 1.0
	if not repta: _toca("muere_" + str(randi_range(1, 6)), 0.10, randf_range(1.0, 1.25))
	re.suelo = global_position.y; re.suelta(sk, (d + Vector3(0, 0.12 if tipo != "bruto" else 0.0, 0)) * (clampf(n / 26.0, 1.2, 5.5) if not culata else 3.6) / (1.0 if tipo != "bruto" else 2.6), h.p, vel); Sonido.en(Sonido.toma("mue_", 6), global_position + Vector3(0, 1.4, 0), -5, 0.9, 0.12)
	if h.zona == 0 and not culata: sin_cabeza = true; re.sin_cab = true; juego.fx.cabeza(pos_hueso("Head"), d); Sonido.en(Sonido.toma("headshot", 4, 1), h.p, -3)
