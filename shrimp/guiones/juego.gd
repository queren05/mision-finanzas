extends Node3D
## Partida: menú con el puerto de fondo, oleadas, disparos y puntos.
enum { MENU, JUEGA, PAUSA, FIN }
var est := MENU
var mapa: Mapa
var jugador: Jugador
var fx: Efectos
var ui
var vivos: Array[Infectado] = []
var ritmo := 0.0          # parte de infectados que corren
var oleada := 0
var quedan := 0
var _espera := 0.0
var _sale := 0.0
var puntos := 0
var bajas := 0
var cabezas := 0
var tiros := 0
var dados := 0
var apuntado_a: Infectado = null
var usa_cerca := false
var tope := 20
var _bruto := 0           # última oleada en la que salió uno
var cam_menu: Camera3D
var _t := 0.0
var _t_fin := 0.0
var invencible := false
var elegido := "muelle"
var mision := 0
var _t_mision := 0.0

func _ready() -> void:
	_mapa("muelle"); fx = Efectos.new(); add_child(fx)
	cam_menu = Camera3D.new(); cam_menu.fov = 52; cam_menu.far = 700; add_child(cam_menu); cam_menu.current = true
	ui = load("res://guiones/interfaz.gd").new(); ui.juego = self; add_child(ui); Ajustes.cambia.connect(_ajustes); _ajustes(); _precalienta(); get_tree().auto_accept_quit = true
	if OS.get_cmdline_user_args().size() > 0 and OS.get_cmdline_user_args()[0] != "intro" and ResourceLoader.exists("res://guiones/pruebas.gd"): var p = load("res://guiones/pruebas.gd").new(); p.juego = self; add_child(p)

## Lee los archivos del mapa en otro hilo, para que la pantalla no se quede colgada
func prepara(n: String) -> void:
	var L = load("res://guiones/arranque.gd").lista(n); var g = []; for p in L: ResourceLoader.load_threaded_request(p)
	for p in L:
		while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		g.append(ResourceLoader.load_threaded_get(p))
	await get_tree().process_frame; _guarda = g
var _guarda := []
func _mapa(n: String) -> void:
	if mapa and mapa.cual == n: return
	if mapa: remove_child(mapa); mapa.free()
	mapa = Mapa.new(); mapa.cual = n; add_child(mapa); move_child(mapa, 0); Sonido.mapa = mapa; mapa.cantidad([0.45, 0.8, 1.0, 1.0][Ajustes.v.calidad]); (mapa.get_meta("amb") as Environment).glow_enabled = Ajustes.v.calidad > 0
func _ajustes() -> void: mapa.pon_ultra(Ajustes.ultra()); mapa.cantidad([0.45, 0.8, 1.0, 1.0][Ajustes.v.calidad]); (mapa.get_meta("amb") as Environment).glow_enabled = Ajustes.v.calidad > 0; tope = ([14, 20, 24, 24] if not Ajustes.tactil else [10, 14, 18, 18])[Ajustes.v.calidad]
## Un infectado de cada tipo y cada efecto se dibujan una vez antes de empezar, para que no haya tirones la primera vez
func _precalienta() -> void:
	for t in Infectado.MODELOS: load(Infectado.MODELOS[t])
	load("res://assets/infectados/anims.res"); var p = Vector3(0, -60, 0); cam_menu.position = Vector3(0, -59, 6); fx.sangre(p, Vector3.UP); fx.tierra(p); fx.cabeza(p, Vector3.UP); fx.impacto(p, Vector3.UP, true); fx.impacto(p, Vector3.UP, false)

func empieza() -> void:
	limpia(); _mapa_nuevo(); jugador = Jugador.new(); jugador.juego = self; add_child(jugador); var ini = mapa.D.inicio; jugador.global_position = Vector3(ini[0], 0.05, ini[1]); jugador._seguro = jugador.global_position; jugador.giro = Vector2(0, deg_to_rad(ini[2])); jugador.reset_physics_interpolation(); jugador.muerto.connect(_muerto); jugador.herido.connect(ui.herido)
	oleada = 0; _bruto = 0; puntos = 500; mision = 0; _t_mision = 0; bajas = 0; cabezas = 0; tiros = 0; dados = 0; _espera = 3.0; quedan = 0; est = JUEGA; ha_salido = false; _raton(true); ui.partida(); _objetivo()
var _sucio := false        # el mapa ya se ha jugado: puertas abiertas
func _mapa_nuevo() -> void:
	if elegido != mapa.cual: _mapa(elegido)
	elif _sucio and not mapa.puertas.is_empty(): var n = mapa.cual; mapa.cual = ""; _mapa(n)
	_sucio = true
func limpia() -> void:
	for z in vivos: z.queue_free()
	vivos.clear(); apuntado_a = null; if is_instance_valid(jugador): jugador.queue_free(); jugador = null
func menu() -> void: get_tree().paused = false; limpia(); est = MENU; cam_menu.current = true; _raton(false); ui.menu()
func pausa(si: bool) -> void:
	if si and est == JUEGA: est = PAUSA; get_tree().paused = true; _raton(false); ui.pausa()
	elif not si and est == PAUSA: est = JUEGA; get_tree().paused = false; _raton(true); ui.sigue()
func _raton(si: bool) -> void:
	if Ajustes.tactil: Input.emulate_mouse_from_touch = not si; return
	if not Ajustes.pruebas: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if si else Input.MOUSE_MODE_VISIBLE
func _notification(q: int) -> void: if q in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and est == JUEGA and not Ajustes.pruebas: pausa(true)
func _muerto() -> void: est = FIN; _t_fin = 0; Sonido.toca("s_game_over", -6, 1, 0); if puntos > Ajustes.v.record: Ajustes.v.record = puntos; Ajustes.guarda()

func _process(dt: float) -> void:
	_t += dt
	if est == MENU:   # paseo lento por el muelle
		var k = fmod(_t, 42.0) / 14.0; var q = mapa.D.tomas[int(k) % 3].map(Mapa.v3); var f = fmod(k, 1.0)
		cam_menu.position = (q[0] as Vector3).lerp(q[1], f); cam_menu.look_at(q[2] + Vector3(sin(_t * 0.2) * 0.2, 0, 0)); ui.funde_menu(clampf(minf(f, 1.0 - f) * 14.0, 0, 1)); return
	if est == PAUSA: return
	for i in range(vivos.size() - 1, -1, -1): vivos[i].actualiza(dt)
	if est == FIN: _t_fin += dt; if _t_fin > 1.8 and not ui.en_fin: _raton(false); ui.fin()
	_oleadas(dt)
	if est != JUEGA: return
	var c = jugador.cam; var o = c.global_position; var d = -c.global_basis.z; apuntado_a = null
	if Ajustes.mando or Ajustes.tactil or Engine.get_process_frames() % 3 == 0:
		for z in vivos: if z.est != Infectado.MUERE and not z.rayo(o, d, 0.10).is_empty(): apuntado_a = z; break
	_usa(); if mapa.D.has("generador"): _va_mision(dt)

func _usa() -> void:
	var p = jugador.global_position; var mejor = {}; var md = 99.0; var fr = -jugador.cam.global_basis.z
	for c in mapa.cosas:
		if absf(c.p.y - p.y) > 1.6: continue
		var l = Vector2(c.p.x - p.x, c.p.z - p.z).length(); if l > c.r: continue
		var v = (c.get("mira", c.p + Vector3(0, 0.8, 0)) as Vector3) - jugador.cam.global_position; if l > 0.6 and v.normalized().dot(fr) < 0.35: continue
		var q = _ofrece(c); if q.is_empty(): continue
		if l < md: md = l; mejor = { "c": c, "q": q }
	usa_cerca = not mejor.is_empty(); if not usa_cerca: ui.usa("", 0, false); return
	var q = mejor.q; var si = q[2] and puntos >= q[1]; ui.usa(q[0], q[1], si)
	if jugador.recien("usar"):
		if si: puntos -= q[1]; _hace(mejor.c)
		else: Sonido.toca("dryfire", -10, 0.7)
## Lo que ofrece un sitio: [texto, precio, se puede]
func _ofrece(c: Dictionary) -> Array:
	var A = jugador.arma
	match c.que:
		"municion": return ["Munición", 500, A.reserva < A._d.res or A.cargador < A._d.tam]
		"arma":
			var n = c.arma; var i = A.tiene(n); if i >= 0: return ["Munición de " + Arma.DATOS[n].nom, int(Arma.DATOS[n].precio / 2.0), A.mochila[i].res < Arma.DATOS[n].res]
			return [Arma.DATOS[n].nom, int(Arma.DATOS[n].precio), A._guarda < 0]
		"puerta":
			var P = mapa.puertas[c.id]; if P.abierta: return []
			if P.q.get("luz", false) and not mapa.corriente: return ["Sin corriente", 0, false]
			return [P.q.nombre, int(P.q.precio), true]
		"generador": return [] if mapa.corriente else ["Arrancar el generador", 0, true]
		"suero": return ["Coger el suero", 0, true] if mision == 1 else []
		"radio": return ["Pedir la lancha por radio", 0, true] if mision == 2 else []
		"salida": return ["Salir de la isla", 0, true] if mision == 4 else []
	return []
func _hace(c: Dictionary) -> void:
	var A = jugador.arma
	match c.que:
		"municion": A.reserva = A._d.res; Sonido.toca("load2", -9, 0.8)
		"arma":
			var i = A.tiene(c.arma); Sonido.toca("load2", -9, 0.8)
			if i >= 0: A.mochila[i].res = Arma.DATOS[c.arma].res
			else: A.coge(c.arma)
		"puerta": mapa.abre(c.id)
		"generador": mapa.enciende(); Sonido.en("generador", c.p, 6, 1, 0); mision = 1; _objetivo()
		"suero": mision = 2; Sonido.toca("load2", -10, 1.3); mapa.oculta("suero"); _objetivo()
		"radio": mision = 3; _t_mision = 90; Sonido.toca("radio", -2, 1, 0); _objetivo()
		"salida": est = FIN; ha_salido = true; jugador.control = false; jugador.bot = { "x": true }; _t_fin = 0.6; Sonido.toca("s_round_end", -6, 1, 0); if puntos > Ajustes.v.record: Ajustes.v.record = puntos; Ajustes.guarda()
var ha_salido := false
const PASOS := ["Arranca el generador en la sala de calderas", "Coge el suero de la enfermería", "Pide la lancha con la radio de la garita del patio", "Aguanta hasta que llegue la lancha", "Sal por la puerta principal"]
func objetivo() -> String: return PASOS[mision] if mapa.D.has("generador") else ""
func _objetivo() -> void: if objetivo() != "": ui.objetivo(objetivo())
func _va_mision(dt: float) -> void:
	if mision == 3:
		_t_mision -= dt; if quedan < 6: quedan = 6
		if _t_mision <= 0: mision = 4; Sonido.toca("sirena", -4, 1, 0); mapa.abre_salida(); _objetivo()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		if est == JUEGA: pausa(true); get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- oleadas
func _oleadas(dt: float) -> void:
	var a = 0
	for z in vivos: if z.est != Infectado.MUERE: a += 1
	if est == JUEGA and quedan <= 0 and a == 0:
		_espera -= dt
		if _espera <= 0: oleada += 1; quedan = mini(6 + oleada * 3 + int(oleada * oleada * 0.35), 90); _espera = 7.0; _sale = 1.5; ritmo = clampf((oleada - 2) * 0.14, 0, 0.75); ui.oleada(oleada); Sonido.toca("s_round_start", -10, 1, 0)
	elif quedan > 0 and a < tope and est == JUEGA:
		_sale -= dt
		if _sale <= 0: _sale = randf_range(0.5, 1.0) * maxf(0.45, 2.4 - oleada * 0.22); if saca_uno(): quedan -= 1
	for z in vivos:   # si uno se atasca lejos, vuelve a salir por otro boquete
		if z.est == Infectado.VA and z.atasco > 6.0: quedan += 1; quita(z); break
func saca_uno(tipo := "") -> bool:
	var L = []
	for B in mapa.bocas:
		var b: Vector3 = B[0]; if not mapa.abiertas.has(B[1]): continue
		var d = b.distance_to(jugador.global_position); if d < 4.5: continue
		var libre = true
		for z in vivos: if z.global_position.distance_to(b) < 1.3 and z.est != Infectado.MUERE: libre = false
		if B[2] and d < 13 and jugador.cam.is_position_in_frustum(b + Vector3(0, 1, 0)) and not tapado(jugador.cam.global_position, b + Vector3(0, 1.4, 0)): libre = false   # los que entran andando, que no aparezcan a la vista
		if libre: L.append([d + randf() * 16, b, B[2]])
	if L.is_empty(): return false
	L.sort_custom(func(x, y): return x[0] < y[0]); if tipo == "": tipo = "corredor" if oleada >= 3 and randf() < minf(0.3, (oleada - 2) * 0.07) else ["pescador", "marinero"].pick_random() if mapa.cual != "prision" else ["recluso", "recluso", "marinero", "pescador"].pick_random()
	if oleada >= 5 and _bruto != oleada and tipo != "corredor": _bruto = oleada; tipo = "bruto"
	var z = Infectado.new(); z.juego = self; z.tipo = tipo; z.vida = (70 + oleada * 28) * { "corredor": 0.8, "bruto": 7.0 }.get(tipo, 1.0); var p: Vector3 = L[0][1]; var q = jugador.global_position - p; z.rumbo = atan2(q.x, q.z) + randf_range(-0.5, 0.5); z.position = p; z.de_pie = L[0][2]; add_child(z); vivos.append(z); return true
func quita(z: Infectado) -> void: vivos.erase(z); z.queue_free()
func tapado(a: Vector3, b: Vector3) -> bool: var q = PhysicsRayQueryParameters3D.create(a, b, 1); return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---------------------------------------------------------------- disparos
func disparo() -> void:
	tiros += 1; var c = jugador.cam; var D = jugador.arma._d; var s = jugador.dispersion(); var o = c.global_position; var B = c.global_basis; var suma = {}; var npe = int(D.perd); var a0 = randf() * TAU; var r0 = sqrt(randf()) * s
	for k in npe:
		var a = a0; var r = r0; if npe > 1: a = TAU * (k + randf() * 0.7) / npe; r = (0.0 if k == 0 else lerpf(0.022, 0.050, randf())) * lerpf(1.0, 0.72, jugador.arma.apunta)
		var d = (-B.z + B.x * cos(a) * r + B.y * sin(a) * r).normalized(); var fin = 120.0; var q = PhysicsRayQueryParameters3D.create(o, o + d * 120, 1); var w = get_world_3d().direct_space_state.intersect_ray(q); if not w.is_empty(): fin = o.distance_to(w.position)
		var g = []
		for z in vivos: if z.est != Infectado.MUERE: var h = z.rayo(o, d); if not h.is_empty() and h.t < fin: g.append([h.t, z, h])
		g.sort_custom(func(x, y): return x[0] < y[0]); var n = 0; var dan = float(D.dano)
		for e in g:   # atraviesa con menos fuerza cada vez
			var m = [3.2, 1.0, 0.75, 0.7][e[2].zona] if npe == 1 else [1.7, 1.0, 0.8, 0.7][e[2].zona] * clampf(1.25 - e[0] / 26.0, 0.25, 1.0); var x = dan * m * randf_range(0.92, 1.08)
			if not suma.has(e[1]): suma[e[1]] = [x, e[2], d]
			else:
				suma[e[1]][0] += x
				if e[2].zona == 0: suma[e[1]][1] = e[2]
			n += 1; dan *= 0.6; if n >= D.pasa: break
		if n < D.pasa and not w.is_empty(): fx.impacto(w.position, w.normal, w.position.y > 0.05); if k == 0 and randf() < 0.4: Sonido.en(["rebote", "rebote1", "rebote2"].pick_random(), w.position, -10, 1.0, 0.15)
		if randf() < (0.45 if npe == 1 else 0.2): fx.traza(jugador.arma.punta(), o + d * minf(fin, 90))
	if not suma.is_empty(): dados += 1
	for z in suma: _acierta(z, suma[z][0], suma[z][1], suma[z][2], false)
	if not D.has("cartucho"): vaina()
func vaina() -> void: var A = jugador.arma; fx.casquillo(Transform3D(A.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2), A.to_global(A._d.exp)), jugador.velocity, A._d.has("cartucho"))
func _acierta(z: Infectado, n: float, h: Dictionary, d: Vector3, cul: bool) -> void:
	fx.sangre(h.p, d); Sonido.en(["hit_flesh1", "hit_flesh2"].pick_random(), h.p, -5); var m = z.golpea(n, h, d, cul); puntos += 10; var cab = h.zona == 0
	if m: bajas += 1; cabezas += int(cab); puntos += 90 if cab else 50; if cul: puntos += 40
	ui.acierto(m, cab)
func culatazo() -> void:
	var o = jugador.cam.global_position; var d = -jugador.cam.global_basis.z; var mejor = null; var md = 2.0
	for z in vivos:
		if z.est == Infectado.MUERE: continue
		var q = z.global_position + Vector3(0, 1.3, 0) - o; var l = q.length(); if l < md and q.normalized().dot(d) > 0.62: md = l; mejor = z
	if mejor: _acierta(mejor, 95, { "hueso": "Spine1", "zona": 1, "p": mejor.global_position + Vector3(0, 1.4, 0) - d * 0.2 }, (d * Vector3(1, 0, 1)).normalized(), true); jugador.sacude = 0.5; if Ajustes.mando: Input.start_joy_vibration(0, 0.6, 0.6, 0.12)
