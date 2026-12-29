extends Node3D
var apuntado_a = null
var usa_cerca = false
func disparo() -> void: pass
func culatazo() -> void: pass
func _ready() -> void:
	var e = WorldEnvironment.new(); var v = Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.09, 0.11, 0.14); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.5, 0.6, 0.75); v.ambient_light_energy = 0.5; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = 1.25; e.environment = v; add_child(e)
	for q in [[Vector3(2, 3, -1), Color(1, 0.75, 0.45), 4.0], [Vector3(-3, 3, 1), Color(0.6, 0.8, 1), 3.0]]: var o = OmniLight3D.new(); o.position = q[0]; o.light_color = q[1]; o.light_energy = q[2]; o.omni_range = 12; add_child(o)
	var b = StaticBody3D.new(); var c = CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b); var j = Jugador.new(); j.juego = self; add_child(j); j.bot = { "x": true }; var A = j.arma; var k = 0
	for n in Arma.ORDEN:
		A.mochila = [Arma.nueva(n)]; A.cual = 0; A._monta(); j.bot = { "x": true }; await _s(0.8); await _f(k); j.bot = { "apuntar": true }; await _s(0.5); await _f(k + 1); j.bot = { "disparar": true, "disparar!": true }; await _s(0.1); await _f(k + 2); j.bot = { "x": true }; await _s(1.1)
		A.cargador = 0; A.recarga(); var ee = 1.0 if A._d.has("cartucho") else A._d.t / 2.05
		for q in [0.55, 1.0, 1.22]:
			while A.rec >= 0 and A.rec < q * ee * (0.45 if A._d.has("cartucho") else 1.0) + (0.12 if A._d.has("cartucho") else 0.0): await get_tree().process_frame
			await _f(k + 3 + [0.55, 1.0, 1.22].find(q))
		await _s(0.3); k += 6
	get_tree().quit()
func vaina() -> void: pass
func _s(t): await get_tree().create_timer(t).timeout
func _f(n): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-1000/s/525248042788/scratchpad/arma/w%02d.jpg" % int(n), 0.9)
