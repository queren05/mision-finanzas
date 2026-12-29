class_name Mapa
extends Node3D
## El Muelle 17: escenario con la luz calculada de antemano, mojado, con lluvia, mar y costa.

const CAPA := 1 << 10     # el escenario: las lámparas en vivo no lo tocan (ya la trae pintada)
const TECHO := Vector4(-14.2, -36.2, 14.2, -20.0)
const EMI := { "luz_calida": [Color(1, 0.74, 0.45), 3.4], "luz_fria": [Color(0.72, 0.9, 1), 3.0], "neon_rojo": [Color(1, 0.05, 0.03), 3.4], "led": [Color(1, 0.55, 0.12), 2.2], "led_rojo": [Color(1, 0.08, 0.04), 3.0] }
const LISO := { "cristal": [Color(0.02, 0.028, 0.034), 0.06, 0.0], "laton": [Color(0.75, 0.55, 0.25), 0.3, 1.0], "raya": [Color(0.55, 0.4, 0.1), 0.6, 0.0] }
const MOJADO := { "asfalto": 1.0, "muelle": 1.0, "suelo": 0.0 }
var bocas: Array[Vector3] = []
var nav: NavigationRegion3D
var neon: Array[StandardMaterial3D] = []
var luces_neon: Array[OmniLight3D] = []
var contra: DirectionalLight3D
var _t := 0.0
var lluvia: MultiMeshInstance3D
var salpica: MultiMeshInstance3D

func _ready() -> void:
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mapa/luces.json"))
	for b in D.bocas: bocas.append(Vector3(b[0], b[1], b[2]))
	_escenario(D); _choques(D.col); _luces(D); _ambiente(); _costa(D); _agua(D); _lluvia(); _municion()

static func v3(a) -> Vector3: return Vector3(a[0], a[1], a[2])

func _cerca(D: Dictionary, c: Vector3, n: int, alcance: float) -> Array:
	var l = []
	for h in D.halos: var p = v3(h[0]); var d = Vector2(p.x - c.x, p.z - c.z).length(); if d < alcance: l.append([d / (0.4 + h[2]), p, Color(h[1][0], h[1][1], h[1][2]) * h[2]])
	l.sort_custom(func(a, b): return a[0] < b[0]); return l.slice(0, n)
func _pon_luces(m: ShaderMaterial, l: Array, mult: float) -> void:
	var p = PackedVector4Array(); var c = PackedVector3Array()
	for q in l: p.append(Vector4(q[1].x, q[1].y, q[1].z, 60.0)); c.append(Vector3(q[2].r, q[2].g, q[2].b) * mult)
	m.set_shader_parameter("n_luces", l.size()); p.resize(10); c.resize(10); m.set_shader_parameter("lp", p); m.set_shader_parameter("lc", c)

func _escenario(D: Dictionary) -> void:
	var r: Node3D = load("res://assets/mapa/muelle.glb").instantiate(); add_child(r); var mats := {}
	var sh = load("res://sombreado/mapa.gdshader"); var ss = load("res://sombreado/suelo.gdshader"); var sr = load("res://sombreado/red.gdshader"); var man = load("res://assets/mapa/manchas.png")
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n; var p = String(mi.name).split("__"); if p.size() < 2: mi.queue_free(); continue
		var z: String = p[0]; var t: String = p[1]; mi.layers = CAPA; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var suelo = t in MOJADO and z in ["P", "I"]; var k = z + t + (String(mi.name) if suelo else "")
		if not mats.has(k):
			var m: Material
			if EMI.has(t): var e = StandardMaterial3D.new(); e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var c: Color = EMI[t][0] * EMI[t][1]; c.a = 1; e.albedo_color = c; m = e
			elif t == "ventana": var v = StandardMaterial3D.new(); v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; v.albedo_texture = load("res://assets/mapa/ventana.jpg"); v.albedo_color = Color(2.3, 1.4, 0.64); m = v
			elif LISO.has(t): var w = StandardMaterial3D.new(); w.albedo_color = LISO[t][0]; w.roughness = LISO[t][1]; w.metallic = LISO[t][2]; m = w
			else:
				var e = ShaderMaterial.new(); var T = "res://assets/mapa/tex/" + t; e.shader = sr if t == "red" else ss if suelo else sh; m = e
				e.set_shader_parameter("luz", load("res://assets/mapa/luz/" + z + ".png")); e.set_shader_parameter("tex_c", load(T + ("_c.png" if t == "red" else "_c.jpg")))
				if t != "red":
					e.set_shader_parameter("tex_n", load(T + "_n.png")); e.set_shader_parameter("tex_orm", load(T + "_orm.jpg")); e.set_shader_parameter("manchas", man); e.set_shader_parameter("mojado", 0.0 if z == "I" else MOJADO.get(t, 0.85))
					if suelo: var c = mi.get_aabb().get_center(); _pon_luces(e, _cerca(D, c, 10, 40.0).filter(func(q): return (q[1].z < -20.4) == (z == "I")), 1.0 if z == "P" else 0.6)
			mats[k] = m; if t == "neon_rojo": neon.append(m)
		mi.material_override = mats[k]
	for s in [[Vector3(0, 4, 8), Vector3(60, 14, 28), false], [Vector3(0, 3, -13), Vector3(60, 14, 15), false], [Vector3(0, 3, -28), Vector3(28, 9, 16), true]]:
		var q = ReflectionProbe.new(); q.position = s[0]; q.size = s[1]; q.box_projection = true; q.interior = s[2]; q.update_mode = ReflectionProbe.UPDATE_ONCE; q.max_distance = 120.0; q.cull_mask = CAPA; q.blend_distance = 1.5; q.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; add_child(q)

func _choques(L: Array) -> void:
	nav = NavigationRegion3D.new(); add_child(nav); L = L.duplicate(); for q in MUNICION: L.append([[q[0].x, 0, q[0].z], [1.24, 0.85, 0.62], [0, q[1], 0]])
	var b = StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; nav.add_child(b)
	for c in L:
		var s = CollisionShape3D.new(); var x = BoxShape3D.new(); x.size = v3(c[1]).abs(); s.shape = x; var g = c[2]
		s.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(g[1])) * Basis(Vector3.RIGHT, deg_to_rad(g[0])) * Basis(Vector3.BACK, deg_to_rad(g[2])), v3(c[0]) + Vector3(0, float(c[1][1]) / 2, 0)); b.add_child(s)
	if ResourceLoader.exists("res://assets/mapa/nav.res") and not OS.has_environment("HACER_NAV"): nav.navigation_mesh = load("res://assets/mapa/nav.res"); return
	var m = NavigationMesh.new(); m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; m.cell_size = 0.15; m.cell_height = 0.1; m.agent_radius = 0.45; m.agent_height = 1.8; m.agent_max_climb = 0.3; m.agent_max_slope = 40; m.filter_baking_aabb = AABB(Vector3(-25, -0.6, -36), Vector3(50, 3.0, 57)); nav.navigation_mesh = m; nav.bake_navigation_mesh(false); ResourceSaver.save(m, "res://assets/mapa/nav.res", ResourceSaver.FLAG_COMPRESS)

func _luces(D: Dictionary) -> void:
	for l in D.luces:
		var o = OmniLight3D.new(); o.position = v3(l.p) + Vector3(0, -0.2, 0); o.light_color = Color(l.c[0], l.c[1], l.c[2]); o.omni_range = float(l.r); o.light_energy = float(l.e); o.omni_attenuation = 0.8 if l.r > 15 else 1.1; o.light_cull_mask = 0xFFFFF & ~CAPA; o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 34; o.distance_fade_length = 8; add_child(o)
		if l.c[1] < 0.2 and l.r > 10: luces_neon.append(o)
	var luna = DirectionalLight3D.new(); luna.rotation_degrees = Vector3(-52, -140, 0); luna.light_color = Color(0.52, 0.68, 1); luna.light_energy = 0.34; luna.light_cull_mask = 0xFFFFF & ~CAPA; luna.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(luna)
	# contraluz solo para los infectados: siempre les recorta la silueta, mire donde mire el jugador
	contra = DirectionalLight3D.new(); contra.light_color = Color(0.72, 0.84, 1.0); contra.light_energy = 1.3; contra.light_specular = 0.35; contra.light_cull_mask = 1 << 11; contra.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(contra)
	var sh = load("res://sombreado/halo.gdshader"); var q = QuadMesh.new(); q.size = Vector2.ONE
	for h in D.halos:
		var m = MeshInstance3D.new(); m.mesh = q; m.position = v3(h[0]); var gr = 5.2 * float(h[2]) ** 0.7; m.scale = Vector3.ONE * gr; var s = ShaderMaterial.new(); s.shader = sh; s.set_shader_parameter("color", Color(h[1][0], h[1][1], h[1][2])); s.set_shader_parameter("fuerza", 0.30 if h[2] < 1.4 else 0.16); s.set_shader_parameter("tiembla", 1.0 if h[1][1] < 0.2 and h[2] > 1.2 else 0.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 11; add_child(m)

func _ambiente() -> void:
	var w = WorldEnvironment.new(); var e = Environment.new(); w.environment = e; var s = Sky.new(); var m = ShaderMaterial.new(); m.shader = load("res://sombreado/cielo.gdshader"); m.set_shader_parameter("manchas", load("res://assets/mapa/manchas.png")); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.36, 0.46, 0.62); e.ambient_light_energy = 0.68; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.45; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.050, 0.070, 0.105); e.fog_light_energy = 1.0; e.fog_density = 0.0085; e.fog_sky_affect = 0.0
	e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_strength = 0.95; e.glow_bloom = 0.02; e.glow_hdr_threshold = 1.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; for i in 7: e.set_glow_level(i, [0.0, 0.5, 0.8, 1.0, 0.6, 0.0, 0.0][i])
	e.adjustment_enabled = true; e.adjustment_contrast = 1.0; e.adjustment_saturation = 1.08; add_child(w); set_meta("amb", e)

func _costa(_D: Dictionary) -> void:
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var R = 420.0; var a0 = tan(deg_to_rad(-6.0)); var a1 = tan(deg_to_rad(18.0)); var N = 96; var F = 6
	for i in N + 1:
		for j in F + 1:
			var u = float(i) / N; var la = lerpf(-6.0, 18.0, float(j) / F); var an = (u - 0.5) * TAU   # centro de la imagen: norte (-z); hacia la derecha, este
			st.set_uv(Vector2(u, 1.0 - float(j) / F)); st.add_vertex(Vector3(sin(an) * R, tan(deg_to_rad(la)) * R, -cos(an) * R))
	for i in N: for j in F: var k = i * (F + 1) + j; for q in [k, k + 1, k + F + 1, k + 1, k + F + 2, k + F + 1]: st.add_index(q)
	var m = MeshInstance3D.new(); m.mesh = st.commit(); m.position.y = 5; var s = ShaderMaterial.new(); s.shader = load("res://sombreado/costa.gdshader"); s.set_shader_parameter("tex", load("res://assets/mapa/costa.png")); s.render_priority = -20; m.material_override = s; m.layers = CAPA; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1000; add_child(m); m.set_meta("costa", true); costa = m
var costa: MeshInstance3D

func _agua(D: Dictionary) -> void:
	var a = MeshInstance3D.new(); var p = PlaneMesh.new(); p.size = Vector2(150, 46); p.subdivide_width = 6; a.mesh = p; a.position = Vector3(0, -1.9, 44); a.layers = CAPA; var s = ShaderMaterial.new(); s.shader = load("res://sombreado/agua.gdshader"); s.set_shader_parameter("ondas", load("res://assets/mapa/ondas_n.png")); _pon_luces(s, _cerca(D, Vector3(4, 0, 22), 10, 60), 1.2); a.material_override = s; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(a)

func _multi(n: int, sh: String, dibujo: Vector2) -> MultiMeshInstance3D:
	var q = QuadMesh.new(); q.size = dibujo; var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = n; var r = RandomNumberGenerator.new(); r.seed = 5
	for i in n: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var m = MultiMeshInstance3D.new(); m.multimesh = mm; m.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 11; var s = ShaderMaterial.new(); s.shader = load("res://sombreado/" + sh); s.set_shader_parameter("techo", TECHO); m.material_override = s; add_child(m); return m
func _lluvia() -> void: lluvia = _multi(2600, "lluvia.gdshader", Vector2(1, 1)); salpica = _multi(420, "salpica.gdshader", Vector2(1, 1))
func cantidad(f: float) -> void: lluvia.multimesh.visible_instance_count = int(2600 * f); salpica.multimesh.visible_instance_count = int(420 * f)

func _process(dt: float) -> void:
	_t += dt; var k = 1.0   # el rótulo de neón falla de vez en cuando
	var f = fmod(_t, 9.0); if f > 7.6: k = 0.25 + 0.75 * float(sin(_t * 41.0) * sin(_t * 23.0) > -0.15)
	RenderingServer.global_shader_parameter_set("parpadeo", k); var c: Color = EMI.neon_rojo[0] * EMI.neon_rojo[1] * lerpf(0.12, 1.0, k); c.a = 1
	for m in neon: m.albedo_color = c
	for l in luces_neon: l.light_energy = 0.8 * k
	var cam = get_viewport().get_camera_3d(); if cam: contra.rotation = Vector3(-0.62, cam.global_rotation.y + PI + 0.7, 0); costa.position = Vector3(cam.global_position.x * 0.9, 5, cam.global_position.z * 0.9)

const MUNICION := [[Vector3(16.4, 0, -16.6), 0.0], [Vector3(-7.4, 0, 14.2), -28.0], [Vector3(4.4, 0, -21.2), 186.0]]
func _municion() -> void:
	for q in MUNICION:
		var n: Node3D = load("res://assets/mapa/municion.glb").instantiate(); n.position = q[0]; n.rotation_degrees.y = q[1]; add_child(n)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var k = String(m.name).split("__")[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s = StandardMaterial3D.new()
			if EMI.has(k): s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(0.5, 2.4, 0.7)
			else: var T = "res://assets/mapa/tex/" + k; s.albedo_texture = load(T + "_c.jpg"); s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.normal_enabled = true; s.normal_texture = load(T + "_n.png"); s.orm_texture = null; s.roughness_texture = load(T + "_orm.jpg"); s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; s.roughness = 0.75
			m.material_override = s
		var h = MeshInstance3D.new(); var pl = PlaneMesh.new(); pl.size = Vector2(1.9, 1.2); h.mesh = pl; h.material_override = Infectado._sombra(); h.position.y = 0.02; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(h)
