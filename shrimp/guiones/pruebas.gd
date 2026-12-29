extends Node
## Pruebas automáticas: -- foto <carpeta> | bot <semilla> <minutos> | arma <carpeta>
var juego
var A: PackedStringArray
var fallos := 0
func _ready() -> void: A = OS.get_cmdline_user_args(); process_mode = PROCESS_MODE_ALWAYS; _va.call_deferred()
func _esp(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func _n(k: int) -> void: for i in k: await get_tree().process_frame
func _foto(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(A[1] + "/" + n + ".jpg", 0.92)
func _pon(p: Vector3, yaw: float, pit := 0.0) -> void: var j = juego.jugador; j.global_position = p; j.giro = Vector2(deg_to_rad(pit), deg_to_rad(yaw)); j.reset_physics_interpolation()
func _va() -> void:
	match A[0]:
		"foto": await _fotos()
		"arma": await _arma()
		"bot": await _bot(int(A[1]), float(A[2]))
		"ui": await _ui()
		"inf": await _inf()
	get_tree().quit(1 if fallos else 0)
func _empieza() -> void: juego.ui._fm = false; juego.empieza(); juego.ui.velo.color.a = 0; juego.jugador.bot = { "x": true }; juego._espera = 9999
func _ui() -> void:
	await _n(30); juego.ui.velo.color.a = 0; juego.ui._fm = false; await _n(3); await _foto("u1"); juego.ui.ajustes(juego.ui.menu); await _n(6); await _foto("u2"); juego.ui.creditos(); await _n(4); await _foto("u3"); _empieza(); await _n(20); juego.pausa(true); await _n(5); await _foto("u4"); juego.pausa(false); juego.puntos = 2340; juego.bajas = 31; juego.oleada = 4; juego.tiros = 90; juego.dados = 61; juego.jugador.dano(200, Vector3(0, 0, 0)); await _esp(3.0); await _foto("u5")
func _fotos() -> void:
	await _n(20); _empieza(); await _n(30); var L = [[Vector3(-20, 0.05, -13), -112, 4], [Vector3(17.5, 0.05, 11.5), 68, 9], [Vector3(2.8, 0.05, -11.5), 40, 5], [Vector3(-1.5, 0.05, 11.5), 6, 4], [Vector3(-7.6, 0.05, -21.5), -12, 0], [Vector3(19.5, 0.05, 3), -80, 6], [Vector3(-7.4, 0.05, -29), 178, 0], [Vector3(-3, 0.05, 15), 120, 12]]
	for i in L.size(): _pon(L[i][0], L[i][1], L[i][2]); await _n(12); await _foto("f%d" % i)
func _inf() -> void:
	await _n(20); _empieza(); await _n(8); juego.invencible = true; var j = juego.jugador; var c = Camera3D.new(); juego.add_child(c); c.fov = 50; var k = 0
	for v in [Vector3(0, 0, 6), Vector3(-7, 0, -27)]:
		_pon(v + Vector3(0, 0.05, 6.5), 0, 0); c.global_position = v + Vector3(0.9, 1.45, 3.9); c.look_at(v + Vector3(0, 0.85, 0)); c.current = true; juego.jugador.arma.visible = false; var L = []
		for i in 3: var z = Infectado.new(); z.juego = juego; z.tipo = ["pescador", "marinero", "corredor"][i]; z.position = v + Vector3(-1.7 + i * 1.5, 0, 0); juego.add_child(z); juego.vivos.append(z); L.append(z)
		for t in [0.35, 0.6, 0.6, 0.7, 0.9]: await _esp(t); await _foto("i%02d" % k); k += 1
		c.global_position = j.global_position + Vector3(3.2, 0.9, -1.0); c.look_at(j.global_position + Vector3(0, 0.9, -0.9))
		await _esp(1.6); await _foto("i%02d" % k); k += 1; await _esp(0.45); await _foto("i%02d" % k); k += 1
		for z in L: z.vida = 1; z.golpea(50, { "hueso": "Spine1", "zona": 1, "p": z.global_position + Vector3(0, 1.3, 0) }, Vector3(0, 0, -1))
		await _esp(0.4); await _foto("i%02d" % k); k += 1; await _esp(1.4); await _foto("i%02d" % k); k += 1
		for z in L: juego.quita(z)
func _arma() -> void:
	await _n(20); _empieza(); await _n(10); var j = juego.jugador; _pon(Vector3(-1.5, 0.05, 11.5), 6, 2); await _esp(1.2); await _foto("a0"); j.bot = { "apuntar": true }; await _esp(0.7); await _foto("a1"); j.bot = { "x": true }; await _esp(0.5)
	j.arma.cargador = 0; j.arma.recarga()
	for k in 7:
		while j.arma.rec >= 0 and j.arma.rec < [0.25, 0.5, 1.0, 1.24, 1.62, 1.85, 2.2][k]: await _n(1)
		await _foto("a%d" % (k + 2))
	await _esp(1.0); j.bot = { "correr": true, "correr!": true, "mueve": Vector2(0, -1) }; await _esp(0.9); await _foto("a9"); j.bot = { "disparar": true, "disparar!": true }; await _esp(0.6); await _foto("a10")
	j.bot = { "golpe!": true }; await _n(2); j.bot = { "x": true }; await _esp(0.13); await _foto("a11"); _pon(Vector3(-1.5, 0.05, 6), 0, 0)
	for k in 3: var z = Infectado.new(); z.juego = juego; z.tipo = ["pescador", "marinero", "corredor"][k]; z.position = Vector3(-3.6 + k * 1.9, 0, 0.6 - k * 0.6); juego.add_child(z); juego.vivos.append(z)
	await _esp(0.9); await _foto("a12"); await _esp(1.6); await _foto("a13"); await _esp(2.6); await _foto("a14"); juego.invencible = true; await _esp(2.2); await _foto("a15")
## Un jugador que recorre todo, dispara y recarga; vigila que nada se salga, se atasque o dé error
func _bot(sem: int, mins: float) -> void:
	seed(sem); await _n(5); juego.empieza(); juego.ui.velo.color.a = 0; var j: Jugador = juego.jugador; var t = 0.0; var meta = Vector3.ZERO; var quieto = 0.0; var ant = j.global_position; var visitas = {}; var mapa = j.get_world_3d().navigation_map; var peor = 0.0; var muertes = 0; var min_d = 9.0; var ultimo = 0.0; var atascos = 0; await _n(4)
	while t < mins * 60.0:
		await get_tree().process_frame; var dt = get_process_delta_time(); t += dt; j = juego.jugador
		if juego.est == 3: muertes += 1; juego.empieza(); juego.ui.velo.color.a = 0; juego.oleada = randi_range(0, 7); juego._espera = 0.5; j = juego.jugador; await _n(3); ant = j.global_position; continue
		var p = j.global_position; visitas[Vector2i(int(floor(p.x / 3)), int(floor(p.z / 3)))] = 1
		if p.y < -0.6 or p.y > 3.2 or absf(p.x) > 26 or p.z > 21.6 or p.z < -36.4: fallos += 1; print("FUERA ", p); j.global_position = Vector3(0, 0.1, 12)
		if meta == Vector3.ZERO or p.distance_to(meta) < 1.2 or quieto > 4.0:
			if quieto > 4.0: atascos += 1; print("ATASCO vivos ", juego.vivos.map(func(q): return snappedf(q.global_position.distance_to(p), 0.1)), " en ", p.snapped(Vector3.ONE * 0.1), " hacia ", meta.snapped(Vector3.ONE * 0.1))
			quieto = 0
			for k in 30:
				meta = NavigationServer3D.map_get_random_point(mapa, 1, false); var u = NavigationServer3D.map_get_path(mapa, p, meta, true)
				if u.size() > 1 and u[-1].distance_to(meta) < 0.5 and meta.y < 0.6: break
		var c = NavigationServer3D.map_get_path(mapa, p, meta, true); var o = (c[1] if c.size() > 1 else meta) - p; o.y = 0; var b = {}; var z: Infectado = null; var zd = 9.0
		for q in juego.vivos: if q.est != Infectado.MUERE: var l = q.global_position.distance_to(p); min_d = minf(min_d, Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length() if absf(q.global_position.y - p.y) < 1 else 9.0); if l < zd and not juego.tapado(q.global_position + Vector3(0, 1.3, 0), j.cam.global_position): zd = l; z = q
		var mira = atan2(-o.x, -o.z); var pit = 0.0
		if z: var h = z.pos_hueso("Head") - j.cam.global_position; mira = atan2(-h.x, -h.z); pit = atan2(h.y, Vector2(h.x, h.z).length())
		b.mira = Vector2(-clampf(wrapf(mira - j.giro.y, -PI, PI) * 9, -7, 7), -clampf((pit - j.giro.x) * 9, -6, 6)); var lo = Basis(Vector3.UP, j.giro.y).inverse() * o.normalized(); b.mueve = Vector2(lo.x, lo.z)
		if z and absf(wrapf(mira - j.giro.y, -PI, PI)) < 0.06: b["disparar"] = true; b["disparar!"] = fmod(t, 0.3) < dt; b["apuntar"] = zd > 5
		if z and zd < 1.6 and randf() < 0.02: b["golpe!"] = true
		if j.arma.cargador < 6 and randf() < 0.1: b["recargar!"] = true
		if z == null and randf() < 0.01: b["saltar!"] = true
		if z == null: b["correr"] = true
		if randf() < 0.001: b["agachar!"] = true
		if j.arma.reserva < 60: j.arma.reserva = 210
		j.bot = b; if p.distance_to(ant) < 0.35: quieto += dt
		else: quieto = 0; ant = p
		if t - ultimo > 20: ultimo = t; print("t %d oleada %d vivos %d bajas %d fps %d" % [t, juego.oleada, juego.vivos.size(), juego.bajas, Engine.get_frames_per_second()])
	print("RESULTADO semilla %d  casillas %d  muertes %d  atascos %d  fallos %d  mínima distancia %.2f  nodos %d" % [sem, visitas.size(), muertes, atascos, fallos, min_d, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
