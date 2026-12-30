extends Node3D
var apuntado_a = null
var usa_cerca = false
func disparo() -> void: pass
func culatazo() -> void: pass
func _ready() -> void:
	var e = WorldEnvironment.new(); var v = Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.09, 0.11, 0.14); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.5, 0.6, 0.75); v.ambient_light_energy = 0.5; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = 1.25; e.environment = v; add_child(e)
	for q in [[Vector3(2, 3, -1), Color(1, 0.75, 0.45), 4.0], [Vector3(-3, 3, 1), Color(0.6, 0.8, 1), 3.0]]: var o = OmniLight3D.new(); o.position = q[0]; o.light_color = q[1]; o.light_energy = q[2]; o.omni_range = 12; add_child(o)
	var b = StaticBody3D.new(); var c = CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b); var j = Jugador.new(); j.juego = self; add_child(j); j.bot = { "x": true }; var A = j.arma; var k = 0
	var U = OS.get_cmdline_user_args(); var L = Arma.ORDEN if U.size() < 1 or U[0] == "x" else Array(U[0].split(","))
	if U.size() > 1 and U[1] == "corre":   # de quieto a correr, y cuánto se dobla cada muñeca. Tercer dato "busca": prueba posturas
		var P = [[]] if U.size() < 3 else [[]] + _posturas()
		for n in L:
			A.mochila = [Arma.nueva(n)]; A.cual = 0; A._monta()
			for q in P:
				Arma.prueba_s = q; j.bot = { "x": true }; await _s(1.6 if q.is_empty() else 0.5); var r = _dobla(A)
				if U.size() < 3: await _f(k); k += 1
				j.bot = { "mueve": Vector2(0, -1), "correr": true }
				for w in ([0.1, 0.12, 0.5, 0.17, 0.17] if U.size() < 3 else [0.6]):
					await _s(w); r += _dobla(A)
					if U.size() < 3: await _f(k); k += 1
				print("MUÑECA ", n, " ", q, " ", snappedf(A.sprint, 0.01), " ", r)
		get_tree().quit(); return
	if U.size() > 1 and U[1] == "hombros":
		for n in L:
			A.mochila = [Arma.nueva(n)]; A.cual = 0; A._monta(); j.bot = { "x": true }; await _s(1.6)
			var T = [A.transform]; j.bot = { "mueve": Vector2(0, -1), "correr": true }; await _s(1.0); T.append(A.transform); j.bot = { "apuntar": true }; await _s(1.0); T.append(A.transform)
			var mejor = [[999.0], [999.0]]
			for l in 2:
				var g = A._t3(A.ag["derecha" if l == 0 else "izquierda"].mano); var m = Vector3(1 if l == 0 else -1, 1, 1)
				for x in range(10, 34, 3): for y in range(-46, -14, 4): for z in range(0, 56, 5): for p in [Vector3(0.1, -1, 0.1), Vector3(0.4, -1, 0.1), Vector3(1.0, -1, 0.1), Vector3(1.2, -0.3, 0.1), Vector3(1.0, 0.2, 0.1)]:
					var h = Vector3(x, y, z) * 0.01 * m; var a = []
					for q in T: a.append(_angulo(q * g, h, p * m))
					var co = maxf(a[0], maxf(a[1], a[2] * 0.8)) + 0.4 * a[0] + absf(x - 20) * 0.6 + absf(y + 27) * 0.3 + maxf(0, z - 25) * 0.3
					if co < mejor[l][0]: mejor[l] = [co, h, p * m, a.map(func(e): return int(e))]
			print("HOMBRO ", n, " derecho ", mejor[0], " izquierdo ", mejor[1]); Arma.prueba_h = []
		get_tree().quit(); return
	for n in L:
		k = Arma.ORDEN.find(n) * 12; A.mochila = [Arma.nueva(n)]; A.cual = 0; A._monta(); j.bot = { "x": true }; await _s(0.62); await _f(k); await _s(1.0); await _f(k + 1); j.bot = { "apuntar": true }; await _s(0.5); await _f(k + 2); j.bot = { "x": true }; await _s(0.5)
		A.cargador = 0 if not A._d.has("cartucho") else 3; A.recarga(); var ee = 1.0 if A._d.has("cartucho") else A._d.t / 2.05; var i = 0
		for q in [0.24, 0.40, 0.75, 1.10, 1.26, 1.60, 1.95]:
			while A.rec >= 0 and A.rec < q * ee * (0.45 if A._d.has("cartucho") else 1.0): await get_tree().process_frame
			await _f(k + 3 + i); i += 1
		while A.rec >= 0: await get_tree().process_frame
		await _s(0.3); A.culatazo(); await _s(0.13); await _f(k + 10); await _s(0.7); A.culatazo(); await _s(0.13); await _f(k + 11); await _s(0.7)
	get_tree().quit()
func vaina() -> void: pass
func _s(t): await get_tree().create_timer(t).timeout
func _f(n): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-1000/s/525248042788/scratchpad/arma/w%02d.jpg" % int(n), 0.9)

func _posturas() -> Array:
	var r = []
	for z in [0.05, 0.12, 0.18]: for y in [-0.05, -0.01, 0.03]: for rx in [-0.45, -0.2, 0.1, 0.5]: for ry in [0.0, 0.25, 0.5]: r.append([Vector3(-0.045, y, z), Vector3(rx, ry, 0.12)])
	return r
func _dobla(A: Arma) -> Array:
	var m = []
	for h in A.br:
		var s: Skeleton3D = h.sk; var fa = -(s.get_bone_global_pose(h.ix.antebrazo).basis * h.L.antebrazo.basis.inverse()).z; var fm = -(s.get_bone_global_pose(h.ix.mano).basis * h.L.mano.basis.inverse()).z; m.append(int(rad_to_deg(fa.angle_to(fm))))
	return m

func _angulo(g: Transform3D, hombro: Vector3, polo: Vector3) -> float:   # las mismas cuentas que Arma._brazo
	var l1 = 0.28; var l2 = 0.27; var d = g.origin - hombro; var di = d.length(); var u = d / di
	if di > (l1 + l2) * 0.985: hombro = g.origin - u * (l1 + l2) * 0.985; di = (l1 + l2) * 0.985
	var a = acos(clampf((l1 * l1 + di * di - l2 * l2) / (2 * l1 * di), -1, 1)); var p = (polo - u * polo.dot(u)).normalized(); var codo = hombro + u * cos(a) * l1 + p * sin(a) * l1
	return rad_to_deg((g.origin - codo).angle_to(-g.basis.z))
