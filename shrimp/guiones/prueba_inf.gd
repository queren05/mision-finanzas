extends Node3D
## Banco de pruebas de infectados sin mapa: -- <guion> <carpeta> <tipo,tipo> ; guiones: anda, muere, cara, repta, clip:<nombre>
var jugador: Jugador; var ritmo := 0.0; var vivos: Array[Infectado] = []; var fx: Efectos; var mapa = null; var usa_cerca := false; var apuntado_a = null; var c: Camera3D; var A: PackedStringArray; var nf := 0; var t := 0.0; var Q: Array
func tapado(_a, _b) -> bool: return false
func quita(z) -> void: vivos.erase(z); z.queue_free()
func disparo() -> void: pass
func vaina() -> void: pass
func culatazo() -> void: pass
func _ready() -> void:
	A = OS.get_cmdline_user_args(); seed(int(A[3]) if A.size() > 3 else 3); var W = WorldEnvironment.new(); var e = Environment.new(); W.environment = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.12, 0.15); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.62, 0.75); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX; add_child(W)
	for q in [[Vector3(-45, 40, 0), 1.9, Color(1, 0.93, 0.82)], [Vector3(-20, 200, 0), 1.1, Color(0.5, 0.7, 1)]]: var l = DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; l.shadow_enabled = q[1] > 1.5; add_child(l)
	var s = StaticBody3D.new(); var sh = CollisionShape3D.new(); var b = BoxShape3D.new(); b.size = Vector3(60, 1, 60); sh.shape = b; sh.position.y = -0.5; s.add_child(sh); add_child(s); var m = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(60, 60); m.mesh = pm; var mt = StandardMaterial3D.new(); var ck = GradientTexture2D.new(); mt.albedo_color = Color(0.22, 0.23, 0.25); m.material_override = mt; add_child(m)
	for i in 24: var li = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = Vector3(60, 0.004, 0.02) if i < 12 else Vector3(0.02, 0.004, 60); li.mesh = bm; li.position = Vector3(0, 0, (i - 6) * 1.0) if i < 12 else Vector3((i - 18) * 1.0, 0, 0); add_child(li)
	var nr = NavigationRegion3D.new(); var nm = NavigationMesh.new(); nm.vertices = PackedVector3Array([Vector3(-29, 0, -29), Vector3(-29, 0, 29), Vector3(29, 0, 29), Vector3(29, 0, -29)]); nm.add_polygon(PackedInt32Array([0, 1, 2, 3])); nr.navigation_mesh = nm; add_child(nr)
	fx = Efectos.new(); add_child(fx); jugador = Jugador.new(); jugador.juego = null; jugador.position = Vector3(0, 0.05, 9 if A[0] != "cara" else 7.0); jugador.bot = { "x": true }; add_child(jugador); jugador.arma.visible = false; jugador.salud = 1e9; c = Camera3D.new(); c.fov = 38; add_child(c); c.current = true
	for i in 5: await get_tree().physics_frame
	var T = A[2].split(","); var n = T.size()
	for i in n: var z = Infectado.new(); z.juego = self; z.tipo = T[i]; z.de_pie = A[0] != "sale"; z.position = Vector3((i - (n - 1) / 2.0) * 1.25, 0, 0); z.vida = 300; add_child(z); vivos.append(z); z.grito = A[0] != "grita"
	if A[0].begins_with("clip:"): for z in vivos: z.set_meta("clip", A[0].split(":")[1]); z._toca(A[0].split(":")[1], 0.0, 1.0)
	if A[0].begins_with("lado:"): var K = A[0].split(":")[1].split(","); for k in vivos.size(): vivos[k].set_meta("clip", K[k]); vivos[k]._toca(K[k], 0.0, 1.0); vivos[k].position = Vector3((k - (n - 1) / 2.0) * 1.7, 0, 0); vivos[k].rotation.y = 0.95
	if A[0] == "repta": for z in vivos: z.golpea(200, { "hueso": "LeftLeg", "zona": 3, "p": z.pos_hueso("LeftLeg") }, Vector3(0, 0, -1))
	Q = { "anda": [0.4, 0.8, 1.2, 1.6, 2.0, 2.4, 3.0, 4.5, 6.0, 7.5, 9.0, 9.4], "muere": [0.5, 0.6, 0.7, 0.85, 1.0, 1.2, 1.4, 1.7, 2.0, 2.5, 3.2, 4.0], "cara": [0.5, 1.0, 1.5, 2.0, 2.3, 2.6], "repta": [0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.4, 3.0], "sale": [0.4, 0.8, 1.2, 1.6, 2.0, 2.4, 2.8, 3.2, 3.6, 4.0], "grita": [1.2, 1.5, 1.8, 2.1, 2.4, 2.7] }.get(A[0], [0.02, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2, 1.4])
	t = 0; _ok = true
var _ok := false; var _ya := false
func _process(dt: float) -> void:
	if not _ok: return
	c.make_current(); jugador.arma.visible = false; t += dt; var z0 = vivos[0] if vivos.size() else null
	for z in vivos.duplicate():
		if z.has_meta("clip"): z.ap.advance(dt)
		else: z.actualiza(dt)
	if A[0] == "muere" and t > 0.45 and not _ya:
		_ya = true; var i = 0
		for z in vivos: var h = ["Spine1", "Head", "LeftUpLeg", "Spine2"][i % 4]; z.vida = 1; z.golpea([60.0, 40.0, 60.0, 270.0][i % 4], { "hueso": h, "zona": [1, 0, 3, 1][i % 4], "p": z.pos_hueso(h) }, Vector3([0.0, 0.2, 0.0, -0.3][i % 4], 0, -1).normalized()); i += 1
	if z0: var o = Vector3.ZERO; for z in vivos: o += z.global_position / vivos.size()
	var o2 = Vector3.ZERO
	for z in vivos: o2 += z.global_position / maxf(1, vivos.size())
	if A[0].begins_with("lado:"): c.position = Vector3(0, 1.0, 9.0); c.fov = 26 if vivos.size() < 5 else 34; c.look_at(Vector3(0, 0.85, 0))
	elif A[0] == "cara": _cara()
	else: c.position = o2 + Vector3(2.6, 1.7, 3.4 + 0.9 * vivos.size()); c.look_at(o2 + Vector3(0, 0.80, 0))
	if nf < Q.size() and t >= Q[nf]: _ok = false; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/x%02d.jpg" % [A[1], nf], 0.9); nf += 1; _ok = true
	RenderingServer.render_loop_enabled = nf >= Q.size() or Q[nf] - t < 0.09
	if nf >= Q.size(): get_tree().quit()
func _cara() -> void:
	var hh = Vector3.ZERO
	for z in vivos: hh += z.pos_hueso("Head") / vivos.size()
	c.position = hh + Vector3(0.25, 0.08, 0.55 + 0.85 * vivos.size()); c.look_at(hh + Vector3(0, -0.06, 0))
