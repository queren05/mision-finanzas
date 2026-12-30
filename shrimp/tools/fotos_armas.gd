extends Node3D
## Foto de lado de cada arma con fondo transparente -> assets/ui/movil/arma_*.png  (escena tools/fotos_armas.tscn)
func _ready() -> void:
	var v = SubViewport.new(); v.size = Vector2i(960, 480); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e = WorldEnvironment.new(); var a = Environment.new(); a.background_mode = Environment.BG_COLOR; a.background_color = Color(0, 0, 0, 0); a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; a.ambient_light_color = Color(0.8, 0.88, 1); a.ambient_light_energy = 1.3; e.environment = a; v.add_child(e)
	for q in [[Vector3(-40, -60, 0), 3.0], [Vector3(-10, -130, 0), 2.0], [Vector3(30, -90, 0), 1.0]]: var l = DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; v.add_child(l)
	var c = Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(c); c.current = true
	for n in Arma.ORDEN:
		var m: Node3D = load("res://assets/armas/" + n + ".glb").instantiate(); v.add_child(m); var b = AABB(); var p = true
		for x in m.find_children("*", "MeshInstance3D", true, false): if x.name != "lente": var q = m.global_transform.affine_inverse() * x.global_transform * x.get_aabb(); b = q if p else b.merge(q); p = false
		var o = b.get_center(); c.size = maxf(b.size.y, b.size.z / 2.0) * 1.03; c.position = o + Vector3(-3, 0, 0); c.look_at(o)
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im = v.get_texture().get_image(); var u = im.get_used_rect(); im = im.get_region(u); im.resize(480, int(480.0 * u.size.y / u.size.x), Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/ui/movil/arma_" + n + ".png"); m.queue_free()
	get_tree().quit()
