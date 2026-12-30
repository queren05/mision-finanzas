class_name Efectos
extends Node3D
## Sangre, chispas, tierra, casquillos, agujeros y trazas: todo con depósitos fijos, sin crear nada en mitad del tiroteo.
var _d := {}
var _ag: Array[MeshInstance3D] = []
var _ia := 0
var _tz: Array = []
var _iz := 0
var _cas: Array = []
var _ic := 0
var nivel := 1.0
var _cm: StandardMaterial3D; var _cr: StandardMaterial3D

func _ready() -> void:
	_d.sangre = _deposito(12, 26, 0.55, _mat(Color(0.20, 0.012, 0.010), true, "nube"), Vector2(0.10, 0.10), 2.2, 9.0, 24.0, Vector2(0.4, 1.7), 0.30)
	_d.niebla = _deposito(10, 7, 0.45, _mat(Color(0.26, 0.02, 0.016, 0.55), true, "nube"), Vector2(0.34, 0.34), 0.6, 0.8, 50.0, Vector2(0.6, 1.5))
	_d.chispa = _deposito(10, 12, 0.32, _mat(Color(4.0, 1.9, 0.6), false, "punto"), Vector2(0.012, 0.09), 5.0, 9.0, 38.0, Vector2(0.4, 1.0), 0.0, true)
	_d.polvo = _deposito(12, 8, 0.85, _mat(Color(0.34, 0.36, 0.40, 0.30), true, "nube"), Vector2(0.30, 0.30), 0.9, 0.3, 30.0, Vector2(0.5, 1.6))
	_d.tierra = _deposito(6, 40, 1.1, _mat(Color(0.42, 0.33, 0.25), true, "nube"), Vector2(0.05, 0.05), 3.4, 9.8, 40.0, Vector2(0.4, 1.9))
	_d.humo = _deposito(6, 14, 1.8, _mat(Color(0.62, 0.57, 0.50, 0.26), true, "nube"), Vector2(1.1, 1.1), 0.8, -0.15, 80.0, Vector2(0.6, 1.5))
	_d.trozos = _deposito(5, 18, 1.0, _mat(Color(0.30, 0.055, 0.035), true, "punto"), Vector2(0.085, 0.060), 3.2, 9.8, 65.0, Vector2(0.5, 1.6))
	var q = QuadMesh.new(); q.size = Vector2(0.085, 0.085); var m = _mat(Color(0.012, 0.012, 0.014, 0.92), false, "agujero")
	for i in 40: var a = MeshInstance3D.new(); a.mesh = q; a.material_override = m; a.visible = false; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(a); _ag.append(a)
	var tm = _mat(Color(3.2, 2.0, 0.9), false, "punto"); tm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 8: var a = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = Vector3(0.012, 0.012, 1); a.mesh = b; a.material_override = tm; a.visible = false; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(a); _tz.append([a, Vector3.ZERO, Vector3.ZERO, -1.0, 1.0])
	var cm = StandardMaterial3D.new(); _cm = cm; _cr = StandardMaterial3D.new(); _cr.albedo_color = Color(0.45, 0.04, 0.03); _cr.roughness = 0.45; cm.albedo_color = Color(0.72, 0.50, 0.20); cm.metallic = 0.9; cm.roughness = 0.32; var cy = CylinderMesh.new(); cy.top_radius = 0.0042; cy.bottom_radius = 0.0048; cy.height = 0.036; cy.radial_segments = 8; cy.rings = 1
	for i in 16: var a = MeshInstance3D.new(); a.mesh = cy; a.material_override = cm; a.visible = false; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(a); _cas.append([a, Vector3.ZERO, Vector3.ZERO, 0.0, 0])

## Descarga eléctrica: cinta quebrada que cambia de forma mientras dura
var _ry := []
var _rm: StandardMaterial3D
func rayo(a: Vector3, b: Vector3) -> void:
	if _rm == null: _rm = StandardMaterial3D.new(); _rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _rm.cull_mode = BaseMaterial3D.CULL_DISABLED; _rm.vertex_color_use_as_albedo = true; _rm.disable_fog = true; _rm.albedo_color = Color(1.3, 1.3, 1.3)
	var m = MeshInstance3D.new(); m.mesh = ImmediateMesh.new(); m.material_override = _rm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3.ONE * -80, Vector3.ONE * 160); add_child(m); var l = OmniLight3D.new(); l.light_color = Color(0.35, 0.9, 1.0); l.light_energy = 5.0; l.omni_range = 6.0; add_child(l); l.global_position = b; _ry.append([m, a, b, 0.0, l, 0.0]); _echa("chispa", b, (a - b).normalized())
func _va_rayos(dt: float) -> void:
	for q in _ry.duplicate():
		q[3] += dt; q[5] -= dt; var u = q[3] / 0.24; if u >= 1.0: _ry.erase(q); q[0].queue_free(); q[4].queue_free(); continue
		q[4].light_energy = 5.0 * (1.0 - u) * randf_range(0.6, 1.0); if q[5] > 0: continue
		q[5] = 0.035; var c = get_viewport().get_camera_3d(); if c == null: continue
		var im: ImmediateMesh = q[0].mesh; im.clear_surfaces(); var a: Vector3 = q[1]; var b: Vector3 = q[2]; var L = a.distance_to(b); var n = clampi(int(L * 5.0), 6, 40); var dr = (b - a) / maxf(L, 0.01)
		for h in 3:
			var am = [0.035, 0.08, 0.13][h] * minf(L, 3.0) / 1.5; var gr = [0.011, 0.006, 0.004][h] * (1.0 - u * 0.6); var co = Color([Color(0.75, 1, 1), Color(0.2, 0.75, 1), Color(0.35, 0.45, 1)][h], 1.0 - u); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in n + 1: var k = float(i) / n; var p = a.lerp(b, k) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * am * sin(k * PI); var s = dr.cross((c.global_position - p).normalized()).normalized() * gr; im.surface_set_color(co); im.surface_add_vertex(p - s); im.surface_set_color(co); im.surface_add_vertex(p + s)
			im.surface_end()

static var _tx := {}
static func _textura(n: String) -> ImageTexture:
	if _tx.has(n): return _tx[n]
	var s = 64; var im = Image.create(s, s, true, Image.FORMAT_RGBA8); var r = FastNoiseLite.new(); r.seed = 4; r.frequency = 0.07; r.fractal_octaves = 4
	for y in s:
		for x in s:
			var u = Vector2(x + 0.5, y + 0.5) / s * 2 - Vector2.ONE; var l = u.length(); var a = 0.0
			if n == "punto": a = clampf((1.0 - l) * 2.2, 0, 1)
			elif n == "nube": a = clampf((1.0 - l) * 1.5, 0, 1) * clampf(0.55 + r.get_noise_2d(x, y) * 1.5, 0, 1)
			else: a = clampf((0.42 - l + r.get_noise_2d(x * 3, y * 3) * 0.12) * 9.0, 0, 1) + clampf((0.95 - l) * 0.55, 0, 0.35)
			im.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0, 1)))
	im.generate_mipmaps(); _tx[n] = ImageTexture.create_from_image(im); return _tx[n]
func _mat(c: Color, luz: bool, tx: String) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.albedo_texture = _textura(tx); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if luz else BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.roughness = 0.9
	if tx != "agujero": m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true
	return m
func _deposito(n: int, cuantas: int, vida: float, m: StandardMaterial3D, t: Vector2, v: float, g: float, ab: float, esc: Vector2, roza := 0.0, alinea := false) -> Dictionary:
	var pm = ParticleProcessMaterial.new(); pm.direction = Vector3(0, 0, -1); pm.spread = ab; pm.initial_velocity_min = v * 0.25; pm.initial_velocity_max = v; pm.gravity = Vector3(0, -g, 0); pm.scale_min = esc.x; pm.scale_max = esc.y; pm.angle_min = -180; pm.angle_max = 180; pm.damping_min = roza; pm.damping_max = roza * 3
	if alinea: pm.particle_flag_align_y = true; pm.angle_min = 0; pm.angle_max = 0; m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var c = Gradient.new(); c.set_color(0, Color(1, 1, 1, 1)); c.set_color(1, Color(1, 1, 1, 0)); c.add_point(0.5, Color(1, 1, 1, 0.8)); var ct = GradientTexture1D.new(); ct.gradient = c; pm.color_ramp = ct
	if t.x > 0.2: var cu = Curve.new(); cu.add_point(Vector2(0, 0.35)); cu.add_point(Vector2(1, 1)); var cx = CurveTexture.new(); cx.curve = cu; pm.scale_curve = cx
	var q = QuadMesh.new(); q.size = t; q.material = m; var L = []
	for i in n: var p = GPUParticles3D.new(); p.amount = cuantas; p.lifetime = vida; p.one_shot = true; p.explosiveness = 0.95; p.process_material = pm; p.draw_pass_1 = q; p.emitting = false; p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); L.append(p)
	return { "l": L, "i": 0 }
func _echa(n: String, p: Vector3, d: Vector3) -> void:
	var q = _d[n]; var e: GPUParticles3D = q.l[q.i]; q.i = (q.i + 1) % q.l.size(); e.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT), p); e.reset_physics_interpolation(); e.force_update_transform(); RenderingServer.particles_set_emission_transform(e.get_base(), e.global_transform); e.restart(); e.emitting = true
func sangre(p: Vector3, d: Vector3) -> void: _echa("sangre", p, (d + Vector3(0, 0.25, 0)).normalized()); _echa("niebla", p, -d)
func cabeza(p: Vector3, d: Vector3) -> void: _echa("trozos", p, (d + Vector3(0, 1.0, 0)).normalized()); _echa("sangre", p, Vector3.UP); _echa("niebla", p, Vector3.UP); _echa("niebla", p, d)
func tierra(p: Vector3) -> void: _echa("tierra", p + Vector3(0, 0.05, 0), Vector3.UP); _echa("humo", p + Vector3(0, 0.2, 0), Vector3.UP)
func explosion(p: Vector3) -> void:
	_echa("tierra", p, Vector3.UP); for i in 3: _echa("humo", p + Vector3(randf_range(-0.6, 0.6), 0.2 + i * 0.25, randf_range(-0.6, 0.6)), Vector3.UP)
	for i in 5: _echa("chispa", p, Vector3(randf_range(-1, 1), randf_range(0.2, 1), randf_range(-1, 1)).normalized())
	var l = OmniLight3D.new(); l.light_color = Color(1, 0.62, 0.28); l.omni_range = 13; l.light_energy = 14; add_child(l); l.global_position = p + Vector3(0, 0.5, 0); var t = l.create_tween(); t.tween_property(l, "light_energy", 0.0, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_callback(l.queue_free)
	var m = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = Vector2(3.4, 3.4); m.mesh = q; var s = _mat(Color(5.0, 2.6, 0.9, 1.0), false, "nube"); s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.proximity_fade_enabled = true; s.proximity_fade_distance = 0.7; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p + Vector3(0, 0.6, 0); m.scale = Vector3.ONE * 0.35
	var u = m.create_tween(); u.tween_property(m, "scale", Vector3.ONE * 1.25, 0.10); u.parallel().tween_property(s, "albedo_color", Color(1.6, 0.45, 0.10, 0.0), 0.30); u.tween_callback(m.queue_free)
func impacto(p: Vector3, n: Vector3, metal: bool) -> void:
	_echa("chispa" if metal else "polvo", p + n * 0.02, n); if metal and randf() < 0.4: _echa("polvo", p + n * 0.02, n)
	var a = _ag[_ia]; _ia = (_ia + 1) % _ag.size(); a.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).rotated(n, randf() * TAU), p + n * 0.006); a.visible = true; a.reset_physics_interpolation()
func traza(a: Vector3, b: Vector3) -> void:
	var l = a.distance_to(b); if l < 4: return
	var q = _tz[_iz]; _iz = (_iz + 1) % _tz.size(); q[1] = a; q[2] = (b - a) / l; q[3] = 0.5; q[4] = l
func casquillo(t: Transform3D, v: Vector3, rojo := false) -> void:
	var c = _cas[_ic]; c[0].material_override = _cr if rojo else _cm; if rojo: t.basis = t.basis.scaled(Vector3(2.0, 1.7, 2.0)); _ic = (_ic + 1) % _cas.size(); c[0].global_transform = t; c[0].visible = true; c[1] = v + t.basis.x.normalized() * randf_range(1.5, 2.3) + Vector3(0, randf_range(1.2, 1.9), 0) + t.basis.z.normalized() * randf_range(0.1, 0.6); c[2] = Vector3(randf_range(-22, 22), randf_range(-14, 14), randf_range(-22, 22)); c[3] = 0.0; c[4] = 0
func _process(dt: float) -> void:
	_va_rayos(dt)
	for q in _tz:
		if q[3] < 0: continue
		q[3] += dt * 210; var a: MeshInstance3D = q[0]
		if q[3] > q[4]: a.visible = false; q[3] = -1.0; continue
		var L = minf(3.2, q[4] - q[3]); a.visible = true; a.global_transform = Transform3D(Basis.looking_at(q[2], Vector3.UP if absf(q[2].y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, L)), q[1] + q[2] * (q[3] + L / 2))
	for c in _cas:
		if not c[0].visible: continue
		c[3] += dt; c[1].y -= 11 * dt; var n: MeshInstance3D = c[0]; n.global_position += c[1] * dt; n.global_basis = Basis.from_euler(c[2] * dt) * n.global_basis
		if n.global_position.y < 0.012 and c[1].y < 0:
			n.global_position.y = 0.012; if c[4] < 2: c[1] = c[1] * Vector3(0.45, -0.32, 0.45); c[2] *= 0.5; c[4] += 1
			else: c[1] = Vector3.ZERO; c[2] = Vector3.ZERO
		if c[3] > 6: n.visible = false
