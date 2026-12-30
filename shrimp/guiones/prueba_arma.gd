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
