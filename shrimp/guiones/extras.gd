class_name Extras
extends Node3D
## Caja misteriosa, bebidas, forja y potenciadores. Vive dentro del mapa: al cambiar de mapa o repetir partida nace de nuevo.
const BEBIDAS := {
	"segunda": ["Segunda Ola", 500, Color(0.30, 0.62, 1.0)], "doble": ["Doble Pinza", 2000, Color(1.0, 0.68, 0.16)], "ligera": ["Pata Ligera", 2000, Color(1.0, 0.48, 0.16)],
	"blindado": ["Caldo Blindado", 2500, Color(1.0, 0.22, 0.16)], "rapida": ["Tinta Rápida", 3000, Color(0.25, 0.95, 0.48)] }
const ORDEN := ["blindado", "rapida", "doble", "ligera", "segunda"]
const PODERES := { "muni": "Munición al máximo", "letal": "Muerte de un toque", "dobles": "Puntos dobles", "bomba": "Bomba de profundidad", "clavos": "Carpintero" }
## Sitios pegados a la pared: x, z y giro
const SITIOS := {
	"prision": { "segunda": [-10.2, 2.2, 0], "blindado": [-26.2, 1.64, 180], "doble": [-26.2, -34.0, 0], "rapida": [17.8, -4.0, 180], "ligera": [2.6, -37.8, 0], "forja": [-18.2, -34.0, 0], "caja": [[13.0, 22.65, 0], [-17.4, -16.0, 0], [-4.6, -37.8, 0], [14.6, -20.0, 180]] },
	"muelle": { "segunda": [-9.0, -2.18, 0], "blindado": [7.0, -34.55, 0], "rapida": [13.42, 7.2, 90], "doble": [2.83, -7.2, 90], "ligera": [-15.4, -7.12, 180], "forja": [-9.0, -34.55, 0], "caja": [[-10.99, 6.4, 270], [9.4, -8.43, 180], [-4.2, -20.23, 180]] } }
const PRECIO_CAJA := 950
const PRECIO_FORJA := 5000
var juego
var mapa: Mapa
var con := {}                # potenciadores en marcha: {letal: 30.0}
var _sueltos := []           # {n, id, t, y}
var _de_oleada := 0
var _olas := 0               # veces que se ha comprado la segunda ola
var _luces := {}             # máquina: {mats, luz, base}
var _tt := 0.0
# caja
var cajas := []
var cual_caja := 0
var _usos := 0
var _c_est := 0              # 0 cerrada, 1 girando, 2 ofreciendo, 3 se marcha
var _c_t := 0.0
var _c_arma := ""
var _c_gira := 0.0
var _c_i := 0
var _exp := {}
var _haz: MeshInstance3D
# boquetes con tablones
var tablas := {}             # boca: [tablones]
var cola := []               # infectados que aún están rompiendo: {i, tipo, t}
var _pone := 0.0
var _puestos := 0
# forja
var _f_est := 0; var _f_t := 0.0; var _f_i := -1; var _f_mo: Node3D; var _f_n := ""

static func _lugar(q) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], 0, q[1]))
## Cajas de choque para el jugador y para los caminos de los infectados
static func bultos(m: String) -> Array:
	var L = []; if not SITIOS.has(m): return L
	var S = SITIOS[m]
	for k in S:
		for q in (S[k] if k == "caja" else [S[k]]):
			var t = { "forja": Vector3(1.55, 2.3, 0.95), "caja": Vector3(1.40, 0.56, 0.72) }.get(k, Vector3(1.0, 2.15, 0.72)); var p = _lugar(q) * Vector3(0, 0, t.z / 2); L.append([[p.x, 0, p.z], [t.x, t.y, t.z], [0, q[2], 0]])
	return L
func _ready() -> void:
	mapa = get_parent(); var S = SITIOS.get(mapa.cual, {})
	for k in ORDEN: if S.has(k): _maquina("bebida_" + k, S[k], BEBIDAS[k][2], { "que": "bebida", "id": k })
	if S.has("forja"): _maquina("forja", S.forja, Color(1, 0.42, 0.12), { "que": "forja", "id": "forja" }); _f_mo = Node3D.new(); _f_mo.transform = _lugar(S.forja) * Transform3D(Basis(), Vector3(0, 1.36, 0.55)); add_child(_f_mo)
	for i in mapa.bocas.size():
		var B = mapa.bocas[i]; if B[2]: continue
		tablas[i] = []; for k in 5: _tablon(i, false)
		mapa.cosas.append({ "que": "tablas", "i": i, "p": B[0], "r": 1.9, "mira": B[0] + Vector3(0, 0.5, 0) })
	for q in S.get("caja", []):
		var T = _lugar(q); var n = mapa.pieza("caja", T.origin, q[2], self); var ta = mapa.pieza("caja_tapa", Vector3(0, 0.475, 0.02), 0, n); var i = cajas.size(); var l = OmniLight3D.new(); l.position = Vector3(0, 0.75, 0.35); l.omni_range = 3.2; l.light_color = Color(0.35, 0.8, 1); l.light_energy = 0.0; n.add_child(l); _sombra(n, Vector2(2.0, 1.3), 0.36)
		cajas.append({ "n": n, "tapa": ta, "luz": l, "mats": _brillos(n), "T": T }); mapa.cosas.append({ "que": "caja", "i": i, "p": T * Vector3(0, 0, 0.8), "r": 1.7, "mira": T * Vector3(0, 0.5, 0.35) })
	if cajas.size():
		cual_caja = 0; _haz = MeshInstance3D.new(); var cy = CylinderMesh.new(); cy.top_radius = 0.42; cy.bottom_radius = 0.30; cy.height = 24; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 20; _haz.mesh = cy; var sm = ShaderMaterial.new(); sm.shader = Shader.new()
		sm.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nuniform float f = 1.0;\nvoid fragment(){ float b = pow(abs(dot(NORMAL, VIEW)), 2.2); ALBEDO = vec3(0.035, 0.16, 0.24) * b * f * (0.25 + 0.75 * UV.y) * (0.92 + 0.08 * sin(TIME * 2.0 + UV.y * 30.0)); }"
		_haz.material_override = sm; _haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_haz)
		for n in Arma.ORDEN: _exp[n] = _escaparate(n)
		_exp["marcha"] = mapa.pieza("caja_marcha", Vector3.ZERO, 0, self); _exp["marcha"].visible = false; _coloca_caja()
func _sombra(n: Node3D, t: Vector2, z: float) -> void: var h = MeshInstance3D.new(); var pl = PlaneMesh.new(); pl.size = t; h.mesh = pl; h.material_override = Infectado._sombra(); h.position = Vector3(0, 0.02, z); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(h)
func _brillos(n: Node) -> Array:
	var L = []
	for m in n.find_children("*", "MeshInstance3D", true, false): if "__glow" in String(m.name): var s = m.material_override.duplicate(); m.material_override = s; L.append(s)
	return L
func _maquina(glb: String, q, c: Color, cosa: Dictionary) -> void:
	var T = _lugar(q); var n = mapa.pieza(glb, T.origin, q[2], self); var l = OmniLight3D.new(); l.position = Vector3(0, 1.55, 1.15); l.omni_range = 4.0; l.omni_attenuation = 1.3; l.light_color = c.lerp(Color.WHITE, 0.25); l.light_energy = 0; l.distance_fade_enabled = true; l.distance_fade_begin = 26; l.distance_fade_length = 6; n.add_child(l); _sombra(n, Vector2(1.7, 1.5) if cosa.id != "forja" else Vector2(2.3, 1.8), 0.40)
	_luces[cosa.id] = { "mats": _brillos(n), "luz": l, "f": 0.0, "n": n }; cosa.p = T * Vector3(0, 0, 1.0); cosa.r = 1.5; cosa.mira = T * Vector3(0, 1.25, 0.5); mapa.cosas.append(cosa)
func _escaparate(n: String, padre: Node = null) -> Node3D:
	var r = Node3D.new(); (padre if padre else self).add_child(r); r.visible = false; var a: Node3D = load("res://assets/armas/" + n + ".glb").instantiate(); r.add_child(a); a.position = Vector3(0, 0, (float(Arma.DATOS[n].boca) - (0.36 if n != "pistola" else 0.05)) / 2.0)
	for m in a.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if String(m.name) == "lente": m.visible = false
	return r
func quedan_tablas(i: int) -> int: return tablas[i].size() if tablas.has(i) else 0
func _tablon(i: int, cae: bool) -> void:
	var L = tablas[i]; var k = 0; while L.any(func(q): return q[1] == k): k += 1
	var b: Vector3 = mapa.bocas[i][0]; var r = RandomNumberGenerator.new(); r.seed = i * 31 + k; var g = i * 1.9 + r.randf_range(-0.16, 0.16); var n = mapa.pieza("tablon", Vector3.ZERO, 0, self); var p = b + Basis(Vector3.UP, i * 1.9) * Vector3(r.randf_range(-0.06, 0.06), 0.075 + 0.012 * (k % 2), (k - 2) * 0.205); var gi = Vector3(r.randf_range(-0.03, 0.03), g, r.randf_range(-0.05, 0.05)); n.rotation = gi; n.position = p; L.append([n, k])
	if cae: n.position = p + Vector3(0, 0.7, 0); n.rotation = gi + Vector3(0.5, 0.4, 0); var t = n.create_tween(); t.tween_property(n, "position", p, 0.20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.parallel().tween_property(n, "rotation", gi, 0.20); t.tween_callback(func(): Sonido.en("tabla_pone", p, -3))
func _arranca(i: int) -> void:
	var L = tablas[i]; if L.is_empty(): return
	var q = L.pop_at(randi() % L.size()); var n: Node3D = q[0]; var p = n.position; Sonido.en("tabla_rompe", p, -2); juego.fx.tierra(p); var a = randf() * TAU; var f = p + Vector3(cos(a), 0, sin(a)) * randf_range(0.9, 1.5); var t = n.create_tween(); t.tween_property(n, "position", (p + f) / 2 + Vector3(0, 0.9, 0), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.parallel().tween_property(n, "rotation", n.rotation + Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4)), 0.5)
	t.tween_property(n, "position", Vector3(f.x, p.y - 0.05, f.z), 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.tween_property(n, "rotation", Vector3(0, a, 0), 0.08); t.tween_interval(1.2); t.tween_property(n, "scale", Vector3.ONE * 0.01, 0.35); t.tween_callback(n.queue_free)
func con_luz(id: String) -> bool: return mapa.corriente or not mapa.D.has("generador") or id in ["segunda", "caja"]
func tiene(p: String) -> bool: return con.has(p)

# ---------------------------------------------------------------- comprar
func ofrece(c: Dictionary) -> Array:
	var J: Jugador = juego.jugador
	match c.que:
		"bebida":
			var B = BEBIDAS[c.id]; if J.bebidas.has(c.id) or J.arma.fuera > 0 or J.caido > 0: return []
			if not con_luz(c.id): return ["Sin corriente", 0, false]
			if c.id == "segunda" and _olas >= 3: return ["Agotada", 0, false]
			return [B[0], B[1], true]
		"forja":
			if not con_luz("forja"): return ["Sin corriente", 0, false]
			if _f_est == 2: return ["Recoger " + Arma._forjada(_f_n).nom, 0, true]
			if _f_est != 0 or J.arma.fuera > 0 or J.arma._guarda >= 0: return []
			return ["Ya está forjada", 0, false] if J.arma.mochila[J.arma.cual].get("forja", false) else ["Forjar " + J.arma._d.nom, PRECIO_FORJA, true]
		"tablas": return ["Tapar el boquete", 0, true] if tablas[c.i].size() < 5 and not cola.any(func(q): return q.i == c.i) and mapa.abiertas.has(mapa.bocas[c.i][1]) else []
		"caja":
			if c.i != cual_caja: return []
			if _c_est == 0: return ["Caja misteriosa", PRECIO_CAJA, J.arma.fuera <= 0]
			if _c_est == 2: return ["Coger " + Arma.DATOS[_c_arma].nom, 0, J.arma._guarda < 0 and J.arma.fuera <= 0]
	return []
func hace(c: Dictionary) -> void:
	var J: Jugador = juego.jugador; var A = J.arma
	match c.que:
		"tablas":
			if _pone > 0: return
			_pone = 0.55; _tablon(c.i, true); _puestos += 1; if _puestos <= 20: juego.gana(10)
		"bebida":
			if c.id == "segunda": _olas += 1
			Sonido.toca("moneda", -8); Sonido.toca("maquina", -9); A.rec = -1; A.bebe(BEBIDAS[c.id][2]); var id = c.id
			await get_tree().create_timer(0.55, false).timeout
			if is_instance_valid(J): Sonido.toca("lata", -6)
			await get_tree().create_timer(0.95, false).timeout
			if is_instance_valid(J) and J.vivo and J.caido <= 0: J.bebidas[id] = true; if id == "blindado": J.salud = J.tope
			if is_instance_valid(J) and J.vivo: Sonido.toca("bebe", -7, 1, 0); juego.ui.bebidas()
		"forja":
			if _f_est == 2: _f_est = 0; _f_quita(); A.forja(_f_i); Sonido.toca("load2", -7, 0.8); return
			A.rec = -1; _f_i = A.cual; _f_n = A.nombre(); _f_est = 1; _f_t = 0; A.fuera = 3.6; Sonido.toca("moneda", -8); Sonido.en("forja", _f_mo.global_position, 2, 1, 0); var e = _escaparate(_f_n, _f_mo); e.visible = true; e.rotation.y = PI / 2
		"caja":
			if _c_est == 0: _c_est = 1; _c_t = 0; _c_gira = 0; _usos += 1; _c_arma = _elige(); Sonido.en("puerta", _boca(), -4, 1.2); Sonido.en("caja_musica", _boca(), 0, 1, 0)
			elif _c_est == 2: A.coge(_c_arma); Sonido.toca("load2", -8, 0.8); _cierra()
func _elige() -> String:
	if cajas.size() > 1 and _usos >= 4 and randf() < (0.15 if _usos < 8 else 0.30): return "marcha"
	var L = Arma.ORDEN.filter(func(n): return juego.jugador.arma.tiene(n) < 0 and n != "pistola"); return L.pick_random() if L.size() else "sg4"
func _boca() -> Vector3: return cajas[cual_caja].T * Vector3(0, 0.6, 0.35)
func _coloca_caja() -> void:
	for i in cajas.size(): for m in cajas[i].mats: m.albedo_color = Color.WHITE * (1.5 if i == cual_caja else 0.05)
	_haz.global_position = cajas[cual_caja].T * Vector3(0, 12.4, 0.35); _haz.visible = true
func _cierra() -> void: _c_est = 0; for k in _exp: _exp[k].visible = false
func _f_quita() -> void: for h in _f_mo.get_children(): h.queue_free()

# ---------------------------------------------------------------- potenciadores
func ola_nueva() -> void: _de_oleada = 0; _puestos = 0
var _or: StandardMaterial3D
func _oro() -> StandardMaterial3D:
	if _or == null: _or = StandardMaterial3D.new(); _or.vertex_color_use_as_albedo = true; _or.vertex_color_is_srgb = true; _or.metallic = 0.55; _or.roughness = 0.32; _or.emission_enabled = true; _or.emission = Color(1.0, 0.55, 0.10); _or.emission_energy_multiplier = 0.12; _or.rim_enabled = true; _or.rim = 0.8
	return _or
func suelta(p: Vector3, id := "") -> void:
	if id == "": if _de_oleada >= 4 or _sueltos.size() >= 2 or randf() > 0.032: return
	if id == "": id = PODERES.keys().pick_random(); _de_oleada += 1
	var q = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p); if q.distance_to(p) > 1.6: return
	var n = mapa.pieza("poder_" + id, q + Vector3(0, 0.95, 0), 0, self); n.scale = Vector3.ONE * 1.15; for x in n.find_children("*", "MeshInstance3D", true, false): if "glow" in String(x.name): x.material_override = _oro()
	var l = OmniLight3D.new(); l.light_color = Color(1, 0.78, 0.3); l.omni_range = 3.0; l.light_energy = 0.35; n.add_child(l); _sueltos.append({ "n": n, "id": id, "t": 0.0, "y": q.y + 0.95 }); Sonido.en("poder_sale", q + Vector3(0, 1, 0), 0, 1, 0)
func _coge_poder(id: String) -> void:
	var J: Jugador = juego.jugador; Sonido.toca("poder", -5, 1, 0); juego.ui.aviso(PODERES[id])
	match id:
		"muni": J.granadas = 4; for i in J.arma.mochila.size(): J.arma.mochila[i].res = J.arma.datos(i).res
		"letal", "dobles": con[id] = 30.0
		"clavos":
			juego.gana(200)
			for i in tablas:
				while tablas[i].size() < 5 and not cola.any(func(q): return q.i == i): _tablon(i, true); await get_tree().create_timer(0.04, false).timeout
		"bomba":
			juego.gana(400); juego.ui.destello(Color(1, 0.95, 0.85), 0.9); Sonido.toca("bomba1", -2); J.sacude = 1.0; var L = juego.vivos.duplicate(); L.sort_custom(func(a, b): return a.global_position.distance_squared_to(J.global_position) < b.global_position.distance_squared_to(J.global_position))
			for z in L:
				if is_instance_valid(z) and z.est != Infectado.MUERE: juego.revienta(z, (z.global_position - J.global_position).normalized())
				await get_tree().create_timer(0.09, false).timeout
## Te levantas solo: la ola barre a los que tienes encima
func cae() -> void:
	var J: Jugador = juego.jugador; juego.ui.bebidas(); juego.ui.destello(Color(0.35, 0.65, 1.0), 0.75); Sonido.toca("bebe", -4, 0.7, 0); Sonido.toca("trueno_1", -14)
	for z in juego.vivos.duplicate(): if z.est != Infectado.MUERE and z.global_position.distance_to(J.global_position) < 4.5: juego.revienta(z, (z.global_position - J.global_position).normalized())

func _process(dt: float) -> void:
	_tt += dt; if juego == null: return
	for k in _luces:
		var q = _luces[k]; var si = 1.0 if con_luz(k) else 0.0; if q.f != si: q.f = move_toward(q.f, si, dt * 0.8)
		var pa = q.f * (1.0 if fmod(_tt * 0.37 + hash(k) % 10, 5.0) > 0.12 else 0.55); q.luz.light_energy = 0.75 * pa; for m in q.mats: m.albedo_color = Color.WHITE * lerpf(0.05, 1.45, pa)
	if juego.est != 1 or not is_instance_valid(juego.jugador): return
	var J: Jugador = juego.jugador
	for k in con.keys(): con[k] -= dt; if con[k] <= 0: con.erase(k); Sonido.toca("poder_sale", -10, 0.7, 0)
	for s in _sueltos.duplicate():
		s.t += dt; s.n.rotation.y = s.t * 1.9; s.n.position.y = s.y + sin(s.t * 2.1) * 0.05; s.n.visible = s.t < 18 or fmod(s.t, 0.5 if s.t < 23 else 0.25) < (0.32 if s.t < 23 else 0.13); var d = J.global_position - s.n.global_position; var cerca = Vector2(d.x, d.z).length() < 1.25 and absf(d.y) < 1.6 and J.vivo
		if cerca or s.t > 27: _sueltos.erase(s); s.n.queue_free(); if cerca: _coge_poder(s.id)
	_pone = maxf(0, _pone - dt)
	for q in cola.duplicate():
		q.t -= dt; if q.t > 0: continue
		if tablas[q.i].is_empty():
			var b: Vector3 = mapa.bocas[q.i][0]; if juego.vivos.any(func(z): return z.est != Infectado.MUERE and z.global_position.distance_to(b) < 1.2): q.t = 0.3; continue
			cola.erase(q); juego.nace(q.tipo, b, false)
		else: q.t = randf_range(0.65, 1.0); _arranca(q.i)
	if cajas.size(): _va_caja(dt)
	if _f_est == 1:
		_f_t += dt; _f_mo.position.y = 1.36 + 0.02 * sin(_tt * 40.0) * clampf(3.0 - _f_t, 0, 1); _luces.forja.luz.light_energy = 0.8 + 3.0 * absf(sin(_f_t * 7.0)) * float(_f_t < 3.0)
		if _f_t > 3.3: _f_est = 2; _f_t = 0; Sonido.en("poder", _f_mo.global_position, -4, 0.8, 0)
func _va_caja(dt: float) -> void:
	var C = cajas[cual_caja]; var ab = 1.0 if _c_est in [1, 2, 3] else 0.0; C.tapa.rotation.x = lerp_angle(C.tapa.rotation.x, -1.85 * ab, 1 - exp(-dt * (7.0 if ab > 0 else 9.0))); C.luz.light_energy = lerpf(C.luz.light_energy, 0.5 + 1.8 * ab, 1 - exp(-dt * 6)); if _c_est == 0: return
	_c_t += dt; var su = smoothstep(0.0, 2.6, _c_t) if _c_est == 1 else 1.0
	if _c_est == 1:
		_c_gira -= dt; if _c_gira <= 0 and _c_t < 3.5: _c_gira = 0.05 + 0.30 * pow(_c_t / 3.6, 3.0); _c_i += 1; _ensena(Arma.ORDEN[_c_i % Arma.ORDEN.size()])
		if _c_t >= 3.7:
			_ensena(_c_arma); _c_t = 0; _c_est = 2 if _c_arma != "marcha" else 3
			if _c_est == 3: juego.puntos += PRECIO_CAJA; Sonido.en("caja_adios", _boca(), 2, 1, 0)
	elif _c_est == 2:
		su = 1.0 - smoothstep(6.0, 12.0, _c_t); if _c_t > 12.0: _cierra(); return
	elif _c_est == 3:
		su = 1.0 + maxf(0, _c_t - 1.6) * 2.6; if _c_t > 3.6: _cierra(); _usos = 0; var o = cual_caja; cajas[o].luz.light_energy = 0; cajas[o].tapa.rotation.x = 0; while cual_caja == o: cual_caja = randi() % cajas.size()
		if _c_est == 0: _coloca_caja(); return
	for k in _exp: if _exp[k].visible: _exp[k].global_transform = C.T * Transform3D(Basis(Vector3.UP, PI / 2 + (sin(_tt * 1.3) * 0.12 if _c_est != 3 else _c_t * 5.0)), Vector3(0, 0.42 + 0.62 * su, 0.36))
func _ensena(n: String) -> void: for k in _exp: _exp[k].visible = k == n
