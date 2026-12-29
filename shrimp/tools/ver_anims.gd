extends SceneTree
## tira de fotos de cada animación: -- <salida> <clip,clip…> [modelo]
func _initialize() -> void: _va()
func _va():
	await process_frame
	var A = OS.get_cmdline_user_args(); var lib: AnimationLibrary = load("res://assets/infectados/anims.res"); var lista = A[1].split(","); var mod = A[2] if A.size() > 2 else "pescador"
	var w = Node3D.new(); root.add_child(w); var cam = Camera3D.new(); w.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.6; cam.position = Vector3(6, 0.95, 5); cam.look_at_from_position(cam.position, Vector3(0, 0.85, 0))
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.1, 0.11, 0.13); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.6, 0.65, 0.75); e.environment.ambient_light_energy = 0.7; w.add_child(e)
	var s = DirectionalLight3D.new(); s.light_energy = 2.2; s.rotation_degrees = Vector3(-40, 70, 0); s.shadow_enabled = true; w.add_child(s); var pl = MeshInstance3D.new(); pl.mesh = PlaneMesh.new(); pl.mesh.size = Vector2(30, 30); w.add_child(pl); var pm = StandardMaterial3D.new(); pm.albedo_color = Color(0.25, 0.26, 0.28); pl.material_override = pm
	var n: Node3D = load("res://assets/infectados/%s.glb" % mod).instantiate(); w.add_child(n); var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false); ap.add_animation_library("m", lib)
	root.size = Vector2i(300, 260); await process_frame
	var hoja = Image.create(300 * 7, 260 * lista.size(), false, Image.FORMAT_RGB8)
	for k in lista.size():
		var L = lib.get_animation(lista[k]).length
		for f in 7:
			ap.play("m/" + lista[k]); ap.seek(min(L * f / 6.0, L - 0.01), true); ap.pause(); await process_frame; await process_frame; await RenderingServer.frame_post_draw
			var im = root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); hoja.blit_rect(im, Rect2i(0, 0, 300, 260), Vector2i(300 * f, 260 * k))
	hoja.save_jpg(A[0], 0.88); quit()
