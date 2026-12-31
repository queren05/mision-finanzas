extends Node
## Pruebas automáticas: -- foto <carpeta> | bot <semilla> <minutos> | arma <carpeta>
var juego
var A: PackedStringArray
var fallos := 0
func _ready() -> void: A = OS.get_cmdline_user_args(); process_mode = PROCESS_MODE_ALWAYS; _va.call_deferred()
func _esp(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func _n(k: int) -> void: for i in k: await get_tree().process_frame
func _foto(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var ap = not RenderingServer.render_loop_enabled; if ap: RenderingServer.render_loop_enabled = true; await _n(1)
	await RenderingServer.frame_post_draw; if ap: RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(A[1] + "/" + n + ".jpg", 0.92)
func _pon(p: Vector3, yaw: float, pit := 0.0) -> void: var j = juego.jugador; j.global_position = p; j.giro = Vector2(deg_to_rad(pit), deg_to_rad(yaw)); j.reset_physics_interpolation()
func _va() -> void:
	match A[0]:
		"foto": await _fotos()
		"arma": await _arma()
		"bot": await _bot(int(A[1]), float(A[2]))
		"mision": await _mision(int(A[1]))
		"pris": await _pris()
		"armas": await _armas()
		"bordes": await _bordes(A[1])
		"elige": await _elige()
		"ui": await _ui()
		"inf": await _inf()
		"tactil": await _tactil()
		"extras": await _extras()
		"mini": await _mini()
		"coste": await _coste()
	get_tree().quit(1 if fallos else 0)
func _empieza() -> void: juego.ui._fm = false; juego.empieza(); juego.ui.velo.color.a = 0; juego.jugador.bot = { "x": true }; juego._espera = 9999
## Corre y salta contra todo en todas direcciones, desde muchos sitios: no se puede salir del mapa ni caer
func _bordes(m: String) -> void:
	seed(5); juego.elegido = m; await _n(5); juego.empieza(); juego._espera = 9999; juego.invencible = true; var j: Jugador = juego.jugador; var nm = j.get_world_3d().navigation_map; var li = juego.mapa.D.limites; await _n(10); var caidas = 0; var ini = j.global_position; var hechos = 0
	for id in juego.mapa.puertas: if id != "salida": juego.mapa.abre(id)
	await _n(400)
	for k in 420:
		if hechos >= 170: break
		for z in juego.vivos.duplicate(): juego.quita(z)
		var q = NavigationServer3D.map_get_random_point(nm, 1, true); var ca = NavigationServer3D.map_get_path(nm, ini, q, true); if ca.size() == 0 or ca[-1].distance_to(q) > 0.3: continue
		hechos += 1
		var g = (k % 16) * TAU / 16.0; j.global_position = q + Vector3(0, 0.05, 0); j.velocity = Vector3.ZERO; j.giro = Vector2(0, g); var mal = false
		for i in 130:
			j.bot = { "mueve": Vector2(sin(i * 0.05) * 0.5, -1), "correr": true, "correr!": i == 0, "saltar!": i % 24 == 0 }; await _n(1); var p = j.global_position
			if p.y < -0.6 or p.x < li[0] - 0.4 or p.x > li[2] + 0.4 or p.z < li[1] - 0.4 or p.z > li[3] + 0.4: mal = true; print("SALE ", p.snapped(Vector3.ONE * 0.1), " desde ", q.snapped(Vector3.ONE * 0.1)); break
		if mal: caidas += 1
	fallos = caidas; print("RESULTADO bordes ", m, " sitios ", hechos, " salidas ", caidas)
## El camino de verdad: menú, elegir el penal, carga en otro hilo y a jugar; luego vuelve y entra en el muelle
func _elige() -> void:
	await _n(20); await _foto("e0"); juego.ui.mapas(); await _n(6); await _foto("e1")
	for m in ["prision", "muelle"]:
		juego.elegido = m; juego.ui._jugar(); var t = 0; while (juego.est == 0 or juego.mapa.cual != m) and t < 4000: await _n(1); t += 1; if t == 40: await _foto("e2" + m)
		await _n(60); await _foto("e3" + m); print("ENTRA ", m, " ", juego.mapa.cual == m, " en ", t); juego.ui.velo.color.a = 0
		if m == "prision": juego.menu(); await _n(40); await _foto("e4")
func _ui() -> void:
	await _n(30); juego.ui.velo.color.a = 0; juego.ui._fm = false; await _n(3); await _foto("u1"); juego.ui.ajustes(juego.ui.menu); await _n(6); await _foto("u2"); juego.ui.creditos(); await _n(4); await _foto("u3"); _empieza(); await _n(20); juego.pausa(true); await _n(5); await _foto("u4"); juego.pausa(false); juego.puntos = 2340; juego.bajas = 31; juego.oleada = 4; juego.tiros = 90; juego.dados = 61; juego.jugador.dano(200, Vector3(0, 0, 0)); await _esp(3.0); await _foto("u5")
func _fotos() -> void:
	await _n(20); _empieza(); await _n(30); var L = [[Vector3(-20, 0.05, -13), -112, 4], [Vector3(17.5, 0.05, 11.5), 68, 9], [Vector3(2.8, 0.05, -11.5), 40, 5], [Vector3(-1.5, 0.05, 11.5), 6, 4], [Vector3(-7.6, 0.05, -21.5), -12, 0], [Vector3(19.5, 0.05, 3), -80, 6], [Vector3(-7.4, 0.05, -29), 178, 0], [Vector3(-3, 0.05, 15), 120, 12]]
	var cu = range(L.size()) if A.size() < 3 else Array(A[2].split(",")).map(func(x): return int(x))
	RenderingServer.render_loop_enabled = false
	for i in cu: _pon(L[i][0], L[i][1], L[i][2]); await _n(12); await _foto("f%d" % i)
func _pris() -> void:
	var mu = "mapa=muelle" in A; RenderingServer.render_loop_enabled = false; juego.elegido = "muelle" if mu else "prision"; await _n(20); _empieza(); await _n(30); var L = [[Vector3(-6, 0.05, 24), -24, 8], [Vector3(0, 0.05, 0.5), 0, 4], [Vector3(-10.5, 0.05, -3), 10, 0], [Vector3(-11, 0.05, -29), 80, 0], [Vector3(10.6, 0.05, -31.5), -70, -4], [Vector3(11.4, 0.05, 0.6), 0, 0], [Vector3(14.4, 0.05, -5), -40, 0], [Vector3(-14, 0.05, 4), 220, 4], [Vector3(-1, 0.05, 4.6), 0, 2], [Vector3(22.8, 0.05, -29.8), -90, -14], [Vector3(-9.6, 0.05, -5.1), 90, 0], [Vector3(-14.2, 0.05, -30.3), 90, -6], [Vector3(-3.2, 0.05, -8.6), -28, 4], [Vector3(1.6, 0.05, -24.0), 172, 6], [Vector3(-2.2, 0.05, -2.2), -8, 0], [Vector3(-0.6, 0.05, -6.9), 18, -34]]
	if mu: L = [[Vector3(0, 0.05, 6.0), 0, 2], [Vector3(-14.0, 0.05, 2.0), -120, 2], [Vector3(14.0, 0.05, 2.0), 130, 3], [Vector3(0.5, 0.05, -12.0), 0, 6], [Vector3(-3.5, 0.05, -21.0), -20, 2], [Vector3(-9.0, 0.05, -31.0), -120, 2], [Vector3(-18.0, 0.05, -14.0), -60, 2], [Vector3(-9.5, 0.05, 1.5), 50, -14], [Vector3(6.0, 0.05, 9.0), 30, -10]]
	RenderingServer.render_loop_enabled = false
	for i in (range(L.size()) if A.size() < 3 else Array(A[2].split(",")).map(func(x): return int(x))):
		if i == 9: juego.mapa.abre("galeria")
		if i == 14 and juego.vivos.is_empty():
			for k in 4: var z = Infectado.new(); z.juego = juego; z.tipo = ["recluso", "pescador", "marinero", "corredor"][k]; z.de_pie = true; z.position = [Vector3(-1.6, 0, -11.0), Vector3(0.7, 0, -10.0), Vector3(-2.6, 0, -11.6), Vector3(0.4, 0, -13.5)][k]; juego.add_child(z); juego.vivos.append(z)
		_pon(L[i][0], L[i][1], L[i][2]); await _n(70 if i != 14 else 90); if Ajustes.ultra(): RenderingServer.render_loop_enabled = true; await _n(3); print("DIBUJA ", Time.get_ticks_msec()); RenderingServer.render_loop_enabled = false
		await _foto("p%02d" % i)
func _armas() -> void:
	await _n(20); _empieza(); await _n(10); var j = juego.jugador; _pon(Vector3(-1.5, 0.05, 11.5), 6, 2); var k = 0; juego.invencible = true
	for n in Arma.ORDEN:
		j.arma.mochila = [Arma.nueva(n)]; j.arma.cual = 0; j.arma._monta(); await _esp(0.9); await _foto("r%02d" % k); j.bot = { "apuntar": true }; await _esp(0.7); await _foto("r%02d" % (k + 1)); j.bot = { "x": true }; await _esp(0.4); j.bot = { "disparar": true, "disparar!": true }; await _esp(0.07); await _foto("r%02d" % (k + 2)); j.bot = { "correr": true, "correr!": true, "mueve": Vector2(0, -1) }; await _esp(0.9); await _foto("r%02d" % (k + 3)); j.bot = { "x": true }; _pon(Vector3(-1.5, 0.05, 11.5), 6, 2); await _esp(0.3); k += 4
func _inf() -> void:
	RenderingServer.render_loop_enabled = false; await _n(20); _empieza(); await _n(8); juego.invencible = true; var j = juego.jugador; var c = Camera3D.new(); juego.add_child(c); c.fov = 50; var k = 0
	for v in [Vector3(0, 0, 6), Vector3(-7, 0, -27)]:
		_pon(v + Vector3(0, 0.05, 6.5), 0, 0); c.global_position = v + Vector3(0.9, 1.45, 3.9); c.look_at(v + Vector3(0, 0.85, 0)); c.current = true; juego.jugador.arma.visible = false; var L = []
		for i in 4: var z = Infectado.new(); z.juego = juego; z.tipo = ["pescador", "marinero", "recluso", "corredor"][i]; z.position = v + Vector3(-2.0 + i * 1.3, 0, 0); juego.add_child(z); juego.vivos.append(z); L.append(z)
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
## Hace la misión entera del penal: abre puertas, arranca el generador, coge el suero, pide la lancha y sale
func _mision(sem: int) -> void:
	seed(sem); juego.elegido = "prision"; await _n(5); juego.empieza(); juego.ui.velo.color.a = 0; var j: Jugador = juego.jugador; var nm = j.get_world_3d().navigation_map; juego.puntos = 90000; var P = {}
	for c in juego.mapa.cosas: P[c.get("id", c.que if c.que != "arma" else c.arma)] = c
	for q in ["subfusil" if false else "galeria", "comedor", "paso", "escopeta", "sg4", "calderas", "tuneles", "ametralladora", "generador", "precision", "enfermeria", "suero", "pasillo", "radio", "salida"]:
		var c = P[q]; var t = 0.0; var m0 = juego.mision; var ok = false; var ant = Vector3.ZERO; var quieto = 0.0
		if q == "salida": while juego.mision == 3 and t < 120: juego.jugador.salud = 1e6; j.bot = { "x": true }; await get_tree().process_frame; t += get_process_delta_time()
		t = 0.0; m0 = juego.mision
		while t < 90:
			await get_tree().process_frame; var dt = get_process_delta_time(); t += dt; j.salud = 1e6; var p = j.global_position; var d = c.p - p; var w = NavigationServer3D.map_get_path(nm, p, c.p, true); var o = (w[1] if w.size() > 1 else c.p) - p; o.y = 0; if o.length() < 0.35 and w.size() > 2: o = w[2] - p; o.y = 0
			var cerca = Vector2(d.x, d.z).length() < float(c.r) - 0.25 and absf(d.y) < 1.5; var mi = (c.get("mira", c.p + Vector3(0, 0.8, 0)) as Vector3) - j.cam.global_position; var gy = atan2(-mi.x, -mi.z) if cerca else atan2(-o.x, -o.z); var pit = atan2(mi.y, Vector2(mi.x, mi.z).length()) if cerca else 0.0
			var b = { "mira": Vector2(-clampf(wrapf(gy - j.giro.y, -PI, PI) * 9, -7, 7), -clampf((pit - j.giro.x) * 9, -6, 6)) }; var lo = Basis(Vector3.UP, j.giro.y).inverse() * o.normalized(); if not cerca: b.mueve = Vector2(lo.x, lo.z)
			if cerca and juego.usa_cerca and absf(wrapf(gy - j.giro.y, -PI, PI)) < 0.1: b["usar!"] = true
			for z in juego.vivos: if z.est != Infectado.MUERE and z.global_position.distance_to(p) < 1.4: z.golpea(900, { "hueso": "Spine1", "zona": 1, "p": z.global_position }, Vector3.FORWARD)
			j.bot = b; quieto = quieto + dt if p.distance_to(ant) < 0.02 else 0.0; ant = p; if quieto > 1.5 and not cerca: b["saltar!"] = true; quieto = 0
			match c.que:
				"puerta": ok = juego.mapa.puertas[c.id].abierta
				"arma": ok = j.arma.tiene(c.arma) >= 0
				"salida": ok = juego.ha_salido
				_: ok = juego.mision > m0
			if ok: break
		print("PASO %s %s %.1f s en %s" % [q, "bien" if ok else "MAL", t, j.global_position.snapped(Vector3.ONE * 0.1)]); if not ok: fallos += 1; j.global_position = c.p
		j.bot = { "x": true }; await _n(20)
	print("RESULTADO misión fallos %d mision %d salido %s" % [fallos, juego.mision, juego.ha_salido])
## Un jugador que recorre todo, dispara y recarga; vigila que nada se salga, se atasque o dé error
func _bot(sem: int, mins: float) -> void:
	seed(sem); if A.size() > 3: juego.elegido = A[3]
	await _n(5); juego.empieza(); juego.ui.velo.color.a = 0; var j: Jugador = juego.jugador; var t = 0.0; var meta = Vector3.ZERO; var quieto = 0.0; var ant = j.global_position; var visitas = {}; var mapa = j.get_world_3d().navigation_map; var peor = 0.0; var muertes = 0; var min_d = 9.0; var ultimo = 0.0; var atascos = 0; var matados = 0; var bj = 0; var dis = 0; var tj = 0; await _n(4)
	while t < mins * 60.0:
		await get_tree().process_frame; var dt = get_process_delta_time(); t += dt; j = juego.jugador; matados += maxi(0, juego.bajas - bj); bj = juego.bajas; dis += maxi(0, juego.tiros - tj); tj = juego.tiros
		if juego.est == 3: muertes += 1; juego.empieza(); juego.ui.velo.color.a = 0; juego.oleada = randi_range(0, 7); juego._espera = 0.5; j = juego.jugador; await _n(3); ant = j.global_position; continue
		if randf() < 0.0007 and not juego.mapa.puertas.is_empty(): var pu = juego.mapa.puertas.keys().pick_random(); if pu != "salida": juego.mapa.abre(pu)
		var p = j.global_position; visitas[Vector2i(int(floor(p.x / 3)), int(floor(p.z / 3)))] = 1
		var li = juego.mapa.D.limites
		if p.y < -0.6 or p.y > float(juego.mapa.D.get("alto", 3.0)) or p.x < li[0] - 0.4 or p.x > li[2] + 0.4 or p.z > li[3] + 0.4 or p.z < li[1] - 0.4: fallos += 1; print("FUERA ", p); j.global_position = j._seguro
		if meta == Vector3.ZERO or p.distance_to(meta) < 1.2 or quieto > 4.0:
			if quieto > 4.0: atascos += 1; print("ATASCO nav ", juego.mapa.nav.navigation_mesh.get_polygon_count(), " camino ", NavigationServer3D.map_get_path(mapa, p, meta, true), " regiones ", NavigationServer3D.map_get_regions(mapa).size(), " vivos ", juego.vivos.map(func(q): return snappedf(q.global_position.distance_to(p), 0.1)), " en ", p.snapped(Vector3.ONE * 0.1), " hacia ", meta.snapped(Vector3.ONE * 0.1))
			quieto = 0
			for k in 30:
				meta = NavigationServer3D.map_get_random_point(mapa, 1, false); var u = NavigationServer3D.map_get_path(mapa, p, meta, true)
				if u.size() > 1 and u[-1].distance_to(meta) < 0.5 and meta.y < 0.6: break
				meta = Vector3(p.x, 0.2, p.z)   # todavía no se puede llegar: que pruebe otro sitio
		var c = NavigationServer3D.map_get_path(mapa, p, meta, true); var o = (c[1] if c.size() > 1 else meta) - p; o.y = 0; var b = {}; var z: Infectado = null; var zd = 9.0
		for q in juego.vivos: if q.est != Infectado.MUERE: var l = q.global_position.distance_to(p); min_d = minf(min_d, Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length() if absf(q.global_position.y - p.y) < 1 else 9.0); if l < zd and not juego.tapado(q.global_position + Vector3(0, 1.3, 0), j.cam.global_position): zd = l; z = q
		var mira = atan2(-o.x, -o.z); var pit = 0.0
		if z: var h = z.pos_hueso("Head") - j.cam.global_position; mira = atan2(-h.x, -h.z); pit = atan2(h.y, Vector2(h.x, h.z).length())
		b.mira = Vector2(-clampf(wrapf(mira - j.giro.y, -PI, PI) * 9, -7, 7), -clampf((pit - j.giro.x) * 9, -6, 6)); var lo = Basis(Vector3.UP, j.giro.y).inverse() * o.normalized(); b.mueve = Vector2(lo.x, lo.z)
		if z and absf(wrapf(mira - j.giro.y, -PI, PI)) < 0.06: b["disparar"] = true; b["disparar!"] = fmod(t, 0.3) < dt; b["apuntar"] = zd > 5
		if z and zd < 1.6 and randf() < 0.02: b["golpe!"] = true
		if j.arma.cargador < j.arma._d.tam * 0.2 and randf() < 0.1: b["recargar!"] = true
		if z == null and randf() < 0.01: b["saltar!"] = true
		if z == null: b["correr"] = true
		if randf() < 0.001: b["agachar!"] = true
		if j.arma.reserva < j.arma._d.tam: j.arma.reserva = j.arma._d.res
		if randf() < 0.0015: j.arma.coge(Arma.ORDEN.pick_random())
		if randf() < 0.002: b["cambiar!"] = true
		if j.arma._d.has("cartucho") and b.has("disparar"): b["disparar!"] = fmod(t, 0.9) < dt
		if z == null and randf() < 0.004: var co = juego.mapa.cosas.pick_random(); if co.que != "salida": var pc = NavigationServer3D.map_get_closest_point(mapa, co.p); var cc = NavigationServer3D.map_get_path(mapa, p, pc, true); if cc.size() > 1 and cc[-1].distance_to(pc) < 0.5: meta = pc
		if juego.usa_cerca and randf() < 0.05: juego.puntos = maxi(juego.puntos, 6000); b["usar!"] = true
		if z and zd > 4 and randf() < 0.004: b["granada!"] = true
		j.bot = b; if p.distance_to(ant) < 0.35: quieto += dt
		else: quieto = 0; ant = p
		if t - ultimo > 20: ultimo = t; print("t %d oleada %d vivos %d bajas %d fps %d" % [t, juego.oleada, juego.vivos.size(), juego.bajas, Engine.get_frames_per_second()])
	if dis > 150 and matados == 0: fallos += 1; print("LOS TIROS NO MATAN")
	print("RESULTADO bajas %d de %d tiros  semilla %d  casillas %d  muertes %d  atascos %d  fallos %d  mínima distancia %.2f  nodos %d" % [matados, dis, sem, visitas.size(), muertes, atascos, fallos, min_d, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])

## Miniaturas de los mapas para el móvil
func _mini() -> void:
	juego.ui.visible = false
	for q in [["muelle", 3.0], ["prision", 3.0]]:
		juego.elegido = q[0]; juego._mapa(q[0]); juego._t = q[1]; await _n(30); await RenderingServer.frame_post_draw; var im = get_viewport().get_texture().get_image(); im.resize(960, 540, Image.INTERPOLATE_LANCZOS); im.save_jpg("res://assets/ui/movil/mapa_" + q[0] + ".jpg", 0.9)
func _dedo(i: int, p: Vector2, si: bool) -> void: var e = InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = si; Input.parse_input_event(e)
func _arrastra(i: int, a: Vector2, b: Vector2, n: int) -> void:
	for k in n: var e = InputEventScreenDrag.new(); e.index = i; e.position = a.lerp(b, (k + 1.0) / n); Input.parse_input_event(e); await _n(1)
## Juega con dedos de mentira y comprueba que cada mando hace lo suyo
func _tactil() -> void:
	RenderingServer.render_loop_enabled = false
	if DisplayServer.get_name() == "headless": get_window().content_scale_size = Vector2i(1920, 1080); get_window().size = Vector2i(1560, 720)
	await _n(30); juego.ui.velo.color.a = 0; juego.ui._fm = false; await _n(4); await _foto("t0"); juego.ui.mapas(); await _n(6); await _foto("t1"); juego.ui.ajustes(juego.ui.menu); await _n(6); await _foto("t2")
	juego.empieza(); juego.ui.velo.color.a = 0; juego._espera = 9999; juego.invencible = true; var j = juego.jugador; j.arma.mochila = [Arma.nueva("sg4"), Arma.nueva("escopeta")]; j.arma._monta(); await _n(60); var T = juego.ui.tac; var B = {}; for b in T.bot: B[b.n] = b.c * get_viewport().get_screen_transform().get_scale()
	var es = get_viewport().get_screen_transform().get_scale(); var ok = {}; var p0 = j.global_position; var c = Vector2(280, 780) * es; _dedo(0, c, true); await _n(1); await _arrastra(0, c, c + Vector2(0, -120) * es, 6); await _n(40); ok.anda = j.global_position.distance_to(p0) > 0.8; await _arrastra(0, c + Vector2(0, -120) * es, c + Vector2(0, -190) * es, 4); await _n(25); ok.corre = j.correr; await _foto("t3")
	var g0 = j.giro.y; var m = Vector2(1300, 420) * es; _dedo(1, m, true); await _arrastra(1, m, m + Vector2(260, 0) * es, 10); _dedo(1, m, false); ok.mira = absf(wrapf(j.giro.y - g0, -PI, PI)) > 0.4; _dedo(0, c, false); await _n(20); ok.para = Vector2(j.velocity.x, j.velocity.z).length() < 0.3
	var b0 = j.arma.cargador; _dedo(2, B.disparar, true); await _n(30); ok.dispara = j.arma.cargador < b0 - 2; await _foto("t4"); _dedo(2, B.disparar, false); await _n(10); var b1 = j.arma.cargador; await _n(15); ok.deja = j.arma.cargador == b1
	_dedo(2, B.apuntar, true); _dedo(2, B.apuntar, false); await _n(25); ok.apunta = j.arma.apunta > 0.9; await _foto("t5"); _dedo(2, B.apuntar, true); _dedo(2, B.apuntar, false); await _n(25); ok.desapunta = j.arma.apunta < 0.1
	_dedo(2, B.recargar, true); await _n(3); _dedo(2, B.recargar, false); await _n(20); ok.recarga = j.arma.rec > 0; await _foto("t6"); await _n(120)
	_dedo(2, B.agachar, true); await _n(3); _dedo(2, B.agachar, false); await _n(20); ok.agacha = j.agach > 0.9; _dedo(2, B.agachar, true); await _n(3); _dedo(2, B.agachar, false); await _n(20); _dedo(2, B.saltar, true); await _n(6); ok.salta = j.velocity.y > 1.0; _dedo(2, B.saltar, false); await _n(50)
	_dedo(2, T._d_c * es, true); _dedo(2, T._d_c * es, false); await _n(40); ok.cambia = j.arma.nombre() == "escopeta"; var ot = T._otra().get_center() * es; _dedo(2, ot, true); _dedo(2, ot, false); await _n(40); ok.cambia_otra = j.arma.nombre() == "sg4"; _dedo(2, ot, true); _dedo(2, ot, false); await _n(40); ok.cambia_vuelta = j.arma.nombre() == "escopeta"; juego.saca_uno("marinero"); juego.vivos[0].global_position = j.global_position + Vector3(sin(j.giro.y), 0, cos(j.giro.y)) * -3.5; await _n(12); await _foto("t7"); _dedo(2, B.pausa, true); _dedo(2, B.pausa, false); await _n(6); ok.pausa = juego.est == 2; await _foto("t8")
	for k in ok: if not ok[k]: fallos += 1
	print("RESULTADO tactil ", ok, " fallos ", fallos)

## Milisegundos por imagen con muchos infectados alrededor (sin dibujar)
func _coste() -> void:
	await _n(20); _empieza(); juego.invencible = true; juego.jugador.salud = 1e9; await _n(30)
	for q in [0, 6, 18]:
		for z in juego.vivos.duplicate(): juego.quita(z)
		for i in q: var z = Infectado.new(); z.juego = juego; z.tipo = ["pescador", "marinero", "corredor", "recluso"][i % 4]; z.de_pie = true; z.vida = 9999; z.position = juego.jugador.global_position + Vector3(sin(i * 0.35 - 3.1), 0, cos(i * 0.35 - 3.1)) * (3.0 + i * 0.6); juego.add_child(z); juego.vivos.append(z)
		await _n(30); var a = Time.get_ticks_usec(); await _n(240); print("COSTE ", q, " infectados: ", snappedf((Time.get_ticks_usec() - a) / 240000.0, 0.01), " ms")

## Compra de todo, comprueba que hace lo que dice y le saca foto: -- extras <carpeta> <mapa>
func _ok(n: String, si: bool) -> void: print("OK   " if si else "MAL  ", n); if not si: fallos += 1
func _extras() -> void:
	RenderingServer.render_loop_enabled = false; juego.elegido = A[2]; await _n(20); _empieza(); await _n(30); juego.invencible = true; var j: Jugador = juego.jugador; var E: Extras = juego.extras; var S = Extras.SITIOS[A[2]]
	_ok("sin corriente no vende", E.con_luz("blindado") == not juego.mapa.D.has("generador")); juego.mapa.enciende(); await _n(150); var k = 0
	for c in juego.mapa.cosas:
		if not c.que in ["bebida", "forja", "caja"]: continue
		var T = Extras._lugar(S[c.id] if c.que != "caja" else S.caja[c.i]); var g = rad_to_deg(T.basis.get_euler().y); juego.puntos = 20000; j.arma.fuera = 0; _pon(T * Vector3(0.0, 0.05, 1.95 if c.que != "caja" else 2.0), g, -4 if c.que != "caja" else -14); await _n(8); var a = juego.puntos
		await _foto("m%02d_%s" % [k, c.get("id", "caja%d" % c.get("i", 0))]); k += 1; if c.que == "caja" and c.i != 0: continue
		_pon(T * Vector3(0, 0.05, 1.1), g, 0); await _n(4); var q = juego._ofrece(c); print(c.que, " ", q); if q.is_empty(): _ok("ofrece " + str(c), false); continue
		j.bot = { "usar!": true }; await _n(2); j.bot = { "x": true }; _ok("cobra " + q[0], a - juego.puntos == q[1])
		match c.que:
			"bebida": await _esp(2.4); _ok("la lleva " + c.id, j.bebidas.has(c.id)); if c.id == "blindado": _ok("aguante", j.salud > 200)
			"forja":
				await _esp(1.4); _pon(T * Vector3(0, 0.05, 1.9), g, 0); await _n(2); await _foto("f1"); await _esp(2.4); _pon(T * Vector3(0, 0.05, 1.1), g, 0); await _n(3); var an = float(j.arma._d.dano); j.bot = { "usar!": true }; await _n(2); j.bot = { "x": true }; _ok("forjada", j.arma._d.dano > an); await _esp(1.6); await _foto("f2")
			"caja":
				_pon(T * Vector3(0, 0.05, 1.7), g, -8); await _esp(1.2); await _foto("c1"); await _esp(3.0); await _foto("c2"); _pon(T * Vector3(0, 0.05, 1.1), g, 0); await _n(3); var ar = E._c_arma; j.bot = { "usar!": true }; await _n(2); j.bot = { "x": true }; await _esp(0.8); _ok("arma de la caja " + ar, j.arma.tiene(ar) >= 0); await _foto("c3")
	var p = j.global_position; for id in Extras.PODERES: E.suelta(p + Basis(Vector3.UP, j.giro.y) * Vector3([-1.0, -0.5, 0.0, 0.5, 1.0][Extras.PODERES.keys().find(id)], 0, -1.9), id)
	await _n(10); await _foto("p1"); j.arma.reserva = 0
	for id in Extras.PODERES: E._coge_poder(id)
	await _n(5); _ok("munición", j.arma.reserva > 0); _ok("letal y dobles", E.tiene("letal") and E.tiene("dobles")); var b = juego.puntos; juego.gana(10); _ok("puntos dobles", juego.puntos - b == 20); await _esp(1.2); await _foto("p2")
	juego.invencible = false; if not j.bebidas.has("segunda"): j.bebidas.segunda = true
	j.dano(9999, j.global_position + Vector3(1, 0, 0)); _ok("segunda ola", j.vivo and j.caido > 0 and j.bebidas.is_empty()); await _esp(0.7); await _foto("s1"); await _esp(4.0); _ok("de pie", j.caido <= 0 and j.agach < 0.1)
	juego.invencible = true; var bo = 0; while juego.mapa.bocas[bo][2] or not juego.mapa.abiertas.has(juego.mapa.bocas[bo][1]): bo += 1
	_ok("cinco tablones", E.quedan_tablas(bo) == 5); _pon(juego.mapa.bocas[bo][0] + Vector3(0, 0.05, 1.7), 0, -22); await _n(8); await _foto("t1"); E.cola.append({ "i": bo, "tipo": "recluso", "t": 0.1 }); await _esp(1.5); await _foto("t2"); await _esp(5.0); _ok("rompe y sale", E.quedan_tablas(bo) == 0 and juego.vivos.size() == 1); await _foto("t3")
	for z in juego.vivos.duplicate(): juego.quita(z)
	j.bot = { "usar": true }; await _esp(4.0); j.bot = { "x": true }; _ok("se repone", E.quedan_tablas(bo) == 5)
	var pg = j.global_position; for i in 4: var z = Infectado.new(); z.juego = juego; z.tipo = ["recluso", "marinero", "pescador", "corredor"][i]; z.de_pie = true; z.vida = 100; z.position = pg + Vector3(-1.5 + i, 0, -3.6); juego.add_child(z); juego.vivos.append(z)
	juego.explota(pg + Vector3(0, 0.3, -3.6)); await _n(2); await _foto("g1"); await _esp(0.12); await _foto("g2"); _ok("la explosión mata", juego.vivos.all(func(z): return z.est == Infectado.MUERE)); for z in juego.vivos.duplicate(): juego.quita(z)
	var gr = j.granadas; j.arma.fuera = 0; await _esp(0.5); j.bot = { "granada!": true }; await _n(2); j.bot = { "x": true }; _ok("lanza", j.granadas == gr - 1); await _esp(3.2)
	j.arma.mochila = [Arma.nueva("medusa")]; j.arma.cual = 0; j.arma._monta(); await _esp(2.2); for i in 4: var z = Infectado.new(); z.juego = juego; z.tipo = ["recluso", "marinero", "pescador", "corredor"][i]; z.de_pie = true; z.vida = 100; z.position = pg + Vector3((i % 2) * 1.6 - 0.2, 0, -2.6 - i * 0.7); juego.add_child(z); juego.vivos.append(z)
	_pon(pg, 0, -3); await _n(4); await _foto("d0"); j.bot = { "disparar!": true, "disparar": true }; await _n(3); j.bot = { "x": true }; await _foto("d1"); await _n(4); await _foto("d2"); await _esp(1.0); var mu = juego.vivos.filter(func(z): return z.est == Infectado.MUERE).size(); print("medusa ", mu); _ok("la Medusa encadena", mu >= 3); for z in juego.vivos.duplicate(): juego.quita(z)
	juego.invencible = false; E._usos = 9; E._c_arma = "marcha"; E._c_est = 1; E._c_t = 0; var o = E.cual_caja; await _esp(8.0); _ok("la caja se muda", E.cual_caja != o and E._c_est == 0); j.dano(9999, j.global_position + Vector3(1, 0, 0)); _ok("muere", not j.vivo); print("RESULTADO extras ", A[2], " fallos ", fallos)
