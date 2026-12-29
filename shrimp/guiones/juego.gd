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
var cam_menu: Camera3D
var _t := 0.0
var _t_fin := 0.0
var invencible := false

func _ready() -> void:
	mapa = Mapa.new(); add_child(mapa); fx = Efectos.new(); add_child(fx)
	cam_menu = Camera3D.new(); cam_menu.fov = 52; cam_menu.far = 700; add_child(cam_menu); cam_menu.current = true
	ui = load("res://guiones/interfaz.gd").new(); ui.juego = self; add_child(ui); Ajustes.cambia.connect(_ajustes); _ajustes(); _precalienta(); get_tree().auto_accept_quit = true
	if OS.get_cmdline_user_args().size() > 0 and ResourceLoader.exists("res://guiones/pruebas.gd"): var p = load("res://guiones/pruebas.gd").new(); p.juego = self; add_child(p)

func _ajustes() -> void: mapa.cantidad([0.45, 0.8, 1.0][Ajustes.v.calidad]); (mapa.get_meta("amb") as Environment).glow_enabled = Ajustes.v.calidad > 0; tope = [14, 20, 24][Ajustes.v.calidad]
## Un infectado de cada tipo y cada efecto se dibujan una vez antes de empezar, para que no haya tirones la primera vez
func _precalienta() -> void:
	for t in Infectado.MODELOS: load(Infectado.MODELOS[t])
	load("res://assets/infectados/anims.res"); var p = Vector3(0, -60, 0); cam_menu.position = Vector3(0, -59, 6); fx.sangre(p, Vector3.UP); fx.tierra(p); fx.cabeza(p, Vector3.UP); fx.impacto(p, Vector3.UP, true); fx.impacto(p, Vector3.UP, false)

func empieza() -> void:
	limpia(); jugador = Jugador.new(); jugador.juego = self; add_child(jugador); jugador.global_position = Vector3(-1.5, 0.05, 11.5); jugador.giro = Vector2(0, 0.12); jugador.reset_physics_interpolation(); jugador.muerto.connect(_muerto); jugador.herido.connect(ui.herido); jugador.arma.recargada.connect(func(): pass)
	oleada = 0; puntos = 0; bajas = 0; cabezas = 0; tiros = 0; dados = 0; _espera = 3.0; quedan = 0; est = JUEGA; _raton(true); ui.partida()
func limpia() -> void:
	for z in vivos: z.queue_free()
	vivos.clear(); apuntado_a = null; if is_instance_valid(jugador): jugador.queue_free(); jugador = null
func menu() -> void: get_tree().paused = false; limpia(); est = MENU; cam_menu.current = true; _raton(false); ui.menu()
func pausa(si: bool) -> void:
	if si and est == JUEGA: est = PAUSA; get_tree().paused = true; _raton(false); ui.pausa()
	elif not si and est == PAUSA: est = JUEGA; get_tree().paused = false; _raton(true); ui.sigue()
func _raton(si: bool) -> void: if not Ajustes.pruebas: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if si else Input.MOUSE_MODE_VISIBLE
func _notification(q: int) -> void: if q == NOTIFICATION_APPLICATION_FOCUS_OUT and est == JUEGA and not Ajustes.pruebas: pausa(true)
func _muerto() -> void: est = FIN; _t_fin = 0; Sonido.toca("s_game_over", -6, 1, 0); if puntos > Ajustes.v.record: Ajustes.v.record = puntos; Ajustes.guarda()

func _process(dt: float) -> void:
	_t += dt
	if est == MENU:   # paseo lento por el muelle
		var k = fmod(_t, 42.0) / 14.0; var tomas = [[Vector3(-6.2, 1.5, 15.6), Vector3(-3.4, 1.7, 14.6), Vector3(9, 6.2, -6)], [Vector3(19.2, 2.0, 11.0), Vector3(17.6, 2.3, 12.6), Vector3(-9, 5.2, 9)], [Vector3(-2.6, 1.4, -10.0), Vector3(-1.2, 1.7, -8.6), Vector3(-7.4, 3.4, -24)]]; var q = tomas[int(k) % 3]; var f = fmod(k, 1.0)
		cam_menu.position = (q[0] as Vector3).lerp(q[1], f); cam_menu.look_at(q[2] + Vector3(sin(_t * 0.2) * 0.2, 0, 0)); ui.funde_menu(clampf(minf(f, 1.0 - f) * 14.0, 0, 1)); return
	if est == PAUSA: return
	for i in range(vivos.size() - 1, -1, -1): vivos[i].actualiza(dt)
	if est == FIN: _t_fin += dt; if _t_fin > 1.8 and not ui.en_fin: _raton(false); ui.fin()
	_oleadas(dt)
	if est != JUEGA: return
	var c = jugador.cam; var o = c.global_position; var d = -c.global_basis.z; apuntado_a = null
	if Ajustes.mando or Engine.get_process_frames() % 3 == 0:
		for z in vivos: if z.est != Infectado.MUERE and not z.rayo(o, d, 0.10).is_empty(): apuntado_a = z; break
	var cerca = -1
	for i in Mapa.MUNICION.size(): if jugador.global_position.distance_to(Mapa.MUNICION[i][0]) < 1.9: cerca = i
	usa_cerca = cerca >= 0; ui.usa("Munición", 500, puntos >= 500 and jugador.arma.reserva < 210) if usa_cerca else ui.usa("", 0, false)
	if usa_cerca and jugador.recien("usar") and puntos >= 500 and jugador.arma.reserva < 210: puntos -= 500; jugador.arma.reserva = 210; Sonido.toca("load2", -3, 0.8)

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
	for b in mapa.bocas:
		var d = b.distance_to(jugador.global_position); if d < 4.5: continue
		var libre = true
		for z in vivos: if z.global_position.distance_to(b) < 1.3 and z.est != Infectado.MUERE: libre = false
		if libre: L.append([d + randf() * 16, b])
	if L.is_empty(): return false
	L.sort_custom(func(x, y): return x[0] < y[0]); if tipo == "": tipo = "corredor" if oleada >= 3 and randf() < minf(0.3, (oleada - 2) * 0.07) else ["pescador", "marinero"].pick_random()
	var z = Infectado.new(); z.juego = self; z.tipo = tipo; z.vida = (70 + oleada * 28) * (0.8 if tipo == "corredor" else 1.0); var p: Vector3 = L[0][1]; var q = jugador.global_position - p; z.rumbo = atan2(q.x, q.z) + randf_range(-0.5, 0.5); z.position = p; add_child(z); vivos.append(z); return true
func quita(z: Infectado) -> void: vivos.erase(z); z.queue_free()
func tapado(a: Vector3, b: Vector3) -> bool: var q = PhysicsRayQueryParameters3D.create(a, b, 1); return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---------------------------------------------------------------- disparos
func disparo() -> void:
	tiros += 1; var c = jugador.cam; var s = jugador.dispersion(); var a = randf() * TAU; var r = sqrt(randf()) * s; var d = (-c.global_basis.z + c.global_basis.x * cos(a) * r + c.global_basis.y * sin(a) * r).normalized(); var o = c.global_position; var fin = 120.0
	var q = PhysicsRayQueryParameters3D.create(o, o + d * 120, 1); var w = get_world_3d().direct_space_state.intersect_ray(q); if not w.is_empty(): fin = o.distance_to(w.position)
	var g = []
	for z in vivos: if z.est != Infectado.MUERE: var h = z.rayo(o, d); if not h.is_empty() and h.t < fin: g.append([h.t, z, h])
	g.sort_custom(func(x, y): return x[0] < y[0]); var n = 0; var dan = 38.0
	for e in g:   # atraviesa a un segundo con menos fuerza
		var m = [3.2, 1.0, 0.75, 0.7][e[2].zona]; _acierta(e[1], dan * m * randf_range(0.92, 1.08), e[2], d, false); n += 1; dan *= 0.55; if n >= 2: break
	if n > 0: dados += 1
	if n < 2 and not w.is_empty(): var metal = w.position.y > 0.05; fx.impacto(w.position, w.normal, metal); if randf() < 0.4: Sonido.en("hitmark", w.position, -16, 0.6)
	if randf() < 0.45: fx.traza(jugador.arma.punta(), o + d * minf(fin, 90))
	var b = jugador.arma.global_basis; fx.casquillo(Transform3D(b.orthonormalized() * Basis(Vector3.RIGHT, PI / 2), jugador.arma.to_global(Vector3(0.026, 0.040, -0.055))), jugador.velocity)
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
