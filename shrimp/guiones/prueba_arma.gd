extends Node3D
var apuntado_a = null
var usa_cerca = false
func disparo() -> void: pass
func culatazo() -> void: pass
func _ready() -> void:
	var e = WorldEnvironment.new(); var v = Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.09, 0.11, 0.14); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.5, 0.6, 0.75); v.ambient_light_energy = 0.5; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = 1.25; e.environment = v; add_child(e)
	for q in [[Vector3(2, 3, -1), Color(1, 0.75, 0.45), 4.0], [Vector3(-3, 3, 1), Color(0.6, 0.8, 1), 3.0]]: var o = OmniLight3D.new(); o.position = q[0]; o.light_color = q[1]; o.light_energy = q[2]; o.omni_range = 12; add_child(o)
	var b = StaticBody3D.new(); var c = CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); b.add_child(c); add_child(b); var j = Jugador.new(); j.juego = self; add_child(j); j.bot = { "x": true }; await _s(1.0); await _f("0"); j.bot = { "apuntar": true }; await _s(0.5); await _f("1"); j.bot = { "x": true }; await _s(0.4); j.arma.cargador = 0; j.arma.recarga()
	var L = [0.35, 0.55, 1.0, 1.24, 1.62, 1.95]
	for k in L.size():
		while j.arma.rec >= 0 and j.arma.rec < L[k]: await get_tree().process_frame
		await _f(str(k + 2))
	await _s(1.2); j.bot = { "correr": true, "correr!": true, "mueve": Vector2(0, -1) }; await _s(0.9); await _f("8"); j.bot = { "disparar": true, "disparar!": true }; await _s(0.5); while j.arma._fg < 0.9: await get_tree().process_frame
	await _f("9"); j.bot = { "golpe!": true }; await get_tree().process_frame; await get_tree().process_frame; j.bot = { "x": true }; await _s(0.10); await _f("10"); await _s(1); await _f("11"); get_tree().quit()
func _s(t): await get_tree().create_timer(t).timeout
func _f(n): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-1000/s/525248042788/scratchpad/arma/w%02d.jpg" % int(n), 0.9)
