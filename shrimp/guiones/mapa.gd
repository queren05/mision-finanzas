class_name Mapa
extends Node3D
## Escenario con la luz calculada de antemano, mojado, con lluvia. Cada mapa trae sus sitios en <mapa>.json.

const SUELO := 1 << 13    # el suelo mojado, aparte: no puede salir en su propio reflejo
const CAPA := 1 << 10     # el escenario: las lámparas en vivo no lo tocan (ya la trae pintada)
signal abierta(id: String)
var cual := "muelle"
var D: Dictionary
var puertas := {}           # id -> {q, nodo, cuerpo, abierta}
var cosas: Array = []       # sitios donde se puede pulsar usar
var abiertas := {}          # zonas a las que ya se puede llegar
var corriente := true
const EMI := { "luz_calida": [Color(1, 0.74, 0.45), 3.4], "luz_fria": [Color(0.72, 0.9, 1), 3.0], "neon_rojo": [Color(1, 0.05, 0.03), 3.4], "led": [Color(1, 0.55, 0.12), 2.2], "led_rojo": [Color(1, 0.08, 0.04), 3.0], "fuego": [Color(1, 0.36, 0.07), 3.6] }
const LISO := { "cristal": [Color(0.02, 0.028, 0.034), 0.06, 0.0], "laton": [Color(0.75, 0.55, 0.25), 0.3, 1.0], "raya": [Color(0.55, 0.4, 0.1), 0.6, 0.0] }
const MOJADO := { "asfalto": 1.0, "muelle": 1.0, "suelo": 0.0 }
var bocas: Array = []        # [sitio, zona, de pie]
var nav: NavigationRegion3D
var _mapas: Array = []        # [material, zona, es suelo]
var _piezas: Array[MeshInstance3D] = []
var _claves: Array = []       # [foco de verdad, luz sencilla que lo sustituye]
var _solo_ultra: Array[Node3D] = []
var es_ultra := false
var neon: Array[StandardMaterial3D] = []
var luces_neon: Array[OmniLight3D] = []
var contra: DirectionalLight3D
var _t := 0.0
var lluvia: MultiMeshInstance3D
var salpica: MultiMeshInstance3D

func _ready() -> void:
	D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mapa/" + cual + ".json")); corriente = not D.has("generador")
	for b in D.bocas: bocas.append([Vector3(b[0], b[1], b[2]), b[3] if b.size() > 3 else "", b.size() > 4])
	for z in D.get("zonas0", [""]): abiertas[z] = true
	_escenario(D); _choques(D.col); _luces(D); _ambiente()
	if D.get("costa", false): _costa(D); if D.get("agua", true): _agua(D)
	_lluvia(); _municion(); _armeros(); _mision(); if Ajustes.ultra(): pon_ultra(true)
	var es = Espejo.new(); add_child(es); es.monta(self, _mapas.filter(func(q): return q[2]).map(func(q): return q[0]))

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
	if not ResourceLoader.exists("res://assets/mapa/" + cual + ".glb"): return
	var r: Node3D = load("res://assets/mapa/" + cual + ".glb").instantiate(); add_child(r); var mats := {}
	var sh = load("res://sombreado/mapa.gdshader"); var ss = load("res://sombreado/suelo.gdshader"); var sr = load("res://sombreado/red.gdshader"); var man = load("res://assets/mapa/manchas.png")
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n; var p = String(mi.name).split("__"); if p.size() < 2: mi.queue_free(); continue
		var z: String = p[0]; var t: String = p[1]; mi.layers = CAPA; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var suelo = t in MOJADO and z in D.suelos; mi.layers = SUELO if suelo else CAPA; var k = z + t + (String(mi.name) if suelo else "")
		if not mats.has(k):
			var m: Material
			if EMI.has(t): var e = StandardMaterial3D.new(); e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var c: Color = EMI[t][0] * EMI[t][1]; c.a = 1; e.albedo_color = c; m = e
			elif t == "ventana": var v = StandardMaterial3D.new(); v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; v.albedo_texture = load("res://assets/mapa/ventana.jpg"); v.albedo_color = Color(2.3, 1.4, 0.64); m = v
			elif LISO.has(t): var w = StandardMaterial3D.new(); w.albedo_color = LISO[t][0]; w.roughness = LISO[t][1]; w.metallic = LISO[t][2]; m = w
			else:
				var e = ShaderMaterial.new(); var T = "res://assets/mapa/tex/" + t; e.shader = sr if t == "red" else ss if suelo else sh; m = e
				e.set_shader_parameter("luz", load("res://assets/mapa/luz/" + z + ".png")); e.set_shader_parameter("tex_c", load(T + ("_c.png" if t == "red" else "_c.jpg")))
				if t != "red":
					e.set_shader_parameter("tex_n", load(T + "_n.png")); e.set_shader_parameter("tex_orm", load(T + "_orm.jpg")); e.set_shader_parameter("manchas", man); e.set_shader_parameter("grano", load("res://assets/mapa/grano.png")); e.set_shader_parameter("mojado", 0.0 if z in D.secas else MOJADO.get(t, 0.85))
					_mapas.append([e, z, suelo])
					if suelo and D.has("charcos"): var pc = PackedVector4Array(); for w in D.charcos: pc.append(Vector4(w[0], w[1], w[2], w[3])); e.set_shader_parameter("n_charcos", pc.size()); pc.resize(8); e.set_shader_parameter("charcos", pc)
					if suelo: var c = mi.get_aabb().get_center(); _pon_luces(e, _cerca(D, c, 10, 40.0).filter(func(q): return dentro(q[1]) == dentro(c)), 0.6 if z in D.secas else 1.0)
			mats[k] = m; if t == "neon_rojo": neon.append(m)
		mi.material_override = mats[k]; if not EMI.has(t) and t != "cristal": _piezas.append(mi)
	for s in D.sondas:
		var q = ReflectionProbe.new(); q.position = v3(s[0]); q.size = v3(s[1]); q.box_projection = true; q.interior = s[2]; q.update_mode = ReflectionProbe.UPDATE_ONCE; q.max_distance = 120.0; q.cull_mask = CAPA | SUELO; q.blend_distance = 1.5; q.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; add_child(q)

func _choques(L: Array) -> void:
	nav = NavigationRegion3D.new(); add_child(nav); L = L.duplicate(); L.append_array(Extras.bultos(cual)); for q in D.municion: L.append([[q[0], q[3] if q.size() > 3 else 0, q[1]], [1.24, 0.85, 0.62], [0, q[2], 0]])
	var b = StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; nav.add_child(b)
	for c in L:
		var s = CollisionShape3D.new(); var x = BoxShape3D.new(); x.size = v3(c[1]).abs(); s.shape = x; var g = c[2]
		s.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(g[1])) * Basis(Vector3.RIGHT, deg_to_rad(g[0])) * Basis(Vector3.BACK, deg_to_rad(g[2])), v3(c[0]) + Vector3(0, float(c[1][1]) / 2, 0)); b.add_child(s)
	# topes que solo nota el jugador: el borde del mapa y lo alto de los contenedores
	var t = StaticBody3D.new(); t.collision_layer = 8; t.collision_mask = 0; add_child(t); var alto = []
	for c in D.get("topes", []): alto.append(c)
	if D.get("tapa", false):
		for c in D.col: var h = float(c[0][1]) + float(c[1][1]); if h > 1.95 and h < 6.5 and absf(c[1][0] * c[1][2]) > 1.6: alto.append([[c[0][0], h - 0.1, c[0][2]], [c[1][0], 9.0, c[1][2]], [0, c[2][1], 0]])
	for c in alto: var s = CollisionShape3D.new(); var x = BoxShape3D.new(); x.size = v3(c[1]).abs(); s.shape = x; s.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(c[2][1] if c.size() > 2 else 0.0)), v3(c[0]) + Vector3(0, float(c[1][1]) / 2, 0)); t.add_child(s)
	_puertas(); var rn = "res://assets/mapa/nav_" + cual + ".res"
	if ResourceLoader.exists(rn) and not OS.has_environment("HACER_NAV"): nav.navigation_mesh = load(rn).duplicate(); return
	var m = NavigationMesh.new(); m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; m.cell_size = 0.15; m.cell_height = 0.1; m.agent_radius = 0.45; m.agent_height = 1.8; m.agent_max_climb = 0.3; m.agent_max_slope = 40; m.geometry_collision_mask = 1 | 4; var l = D.limites; m.filter_baking_aabb = AABB(Vector3(l[0], -0.6, l[1]), Vector3(l[2] - l[0], float(D.get("alto", 3.0)), l[3] - l[1])); nav.navigation_mesh = m; nav.bake_navigation_mesh(false); ResourceSaver.save(m, rn, ResourceSaver.FLAG_COMPRESS)

func _luces(D: Dictionary) -> void:
	for l in D.luces:
		var o = OmniLight3D.new(); o.position = v3(l.p) + Vector3(0, -0.2, 0); o.light_color = Color(l.c[0], l.c[1], l.c[2]); o.omni_range = float(l.r); o.light_energy = float(l.e); o.omni_attenuation = 0.8 if l.r > 15 else 1.1; o.light_cull_mask = 0xFFFFF & ~(CAPA | SUELO); o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 34; o.distance_fade_length = 8; o.light_volumetric_fog_energy = 0.0; add_child(o); if l.has("clave"): _claves.append([l, o, null])
		if l.c[1] < 0.2 and l.r > 10: luces_neon.append(o)
	var luna = DirectionalLight3D.new(); luna.rotation_degrees = Vector3(-52, -140, 0); luna.light_color = Color(0.68, 0.78, 1); luna.light_energy = 0.34; luna.light_cull_mask = 0xFFFFF & ~(CAPA | SUELO); luna.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(luna)
	# contraluz solo para los infectados: siempre les recorta la silueta, mire donde mire el jugador
	Sonido.relampago.connect(_relampago); contra = DirectionalLight3D.new(); contra.light_color = Color(0.82, 0.89, 1.0); contra.light_energy = 1.3; contra.light_specular = 0.35; contra.light_cull_mask = 1 << 11; contra.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(contra)
	var sh = load("res://sombreado/halo.gdshader"); var q = QuadMesh.new(); q.size = Vector2.ONE
	for h in D.halos:
		var m = MeshInstance3D.new(); m.mesh = q; m.position = v3(h[0]); var gr = 5.2 * float(h[2]) ** 0.7; m.scale = Vector3.ONE * gr; var s = ShaderMaterial.new(); s.shader = sh; s.set_shader_parameter("color", Color(h[1][0], h[1][1], h[1][2])); s.set_shader_parameter("fuerza", 0.30 if h[2] < 1.4 else 0.16); s.set_shader_parameter("tiembla", 1.0 if h[1][1] < 0.2 and h[2] > 1.2 else 0.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 11; add_child(m)

func _ambiente() -> void:
	var w = WorldEnvironment.new(); var e = Environment.new(); w.environment = e; var s = Sky.new(); var m = ShaderMaterial.new(); m.shader = load("res://sombreado/cielo.gdshader"); m.set_shader_parameter("manchas", load("res://assets/mapa/manchas.png")); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.45, 0.48, 0.53); e.ambient_light_energy = 0.62; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.62; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.050, 0.070, 0.105); e.fog_light_energy = 1.0; e.fog_density = 0.0125; e.fog_height = 1.2; e.fog_height_density = 0.045; e.fog_sky_affect = 0.0
	e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_strength = 0.95; e.glow_bloom = 0.02; e.glow_hdr_threshold = 1.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; for i in 7: e.set_glow_level(i, [0.0, 0.5, 0.8, 1.0, 0.6, 0.0, 0.0][i])
	e.adjustment_enabled = true; e.adjustment_color_correction = _revelado(); add_child(w); set_meta("amb", e)
	if RenderingServer.get_current_rendering_method() == "forward_plus": e.ssao_enabled = Ajustes.v.calidad > 0; e.ssao_radius = 0.9; e.ssao_intensity = 3.2; e.ssao_power = 1.7; e.ssao_light_affect = 0.25; RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 40, 90)

## Ultra: las lámparas principales pasan a ser luces de verdad, con sombras, humo y reflejos; el resto de la luz sigue calculada
func pon_ultra(si: bool) -> void:
	if si == es_ultra: return
	es_ultra = si; var e: Environment = get_meta("amb"); Infectado.pon_ultra()
	for q in _mapas:
		var n = "res://assets/mapa/luz/" + q[1]; var f = n + ("_viva" if si and ResourceLoader.exists(n + "_viva.png") else "") + ".png"
		q[0].shader = load("res://sombreado/" + ("suelo" if q[2] else "mapa") + ("_ultra" if si else "") + ".gdshader"); q[0].set_shader_parameter("luz", load(f))
	for m in _piezas: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if si else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in _claves:
		if si and q[2] == null: q[2] = _foco(q[0])
		q[1].visible = not si; if q[2]: q[2].visible = si
	if si and _solo_ultra.is_empty(): _aire()
	for n in _solo_ultra: n.visible = si
	e.ssr_enabled = false;   # solo refleja lo que hay en pantalla: el arma y los objetos rayaban los charcos. Reflejan las sondas
	e.ssil_enabled = si; e.ssil_radius = 3.0; e.ssil_intensity = 0.9; e.ssil_normal_rejection = 1.0
	e.volumetric_fog_enabled = si; e.volumetric_fog_density = 0.0022; e.volumetric_fog_albedo = Color(0.80, 0.85, 0.92); e.volumetric_fog_anisotropy = 0.45; e.volumetric_fog_length = 46.0; e.volumetric_fog_detail_spread = 1.7; e.volumetric_fog_ambient_inject = 0.0; e.volumetric_fog_sky_affect = 0.0
	e.ambient_light_energy = 0.44 if si else 0.62; contra.light_energy = 0.7 if si else 1.3
	if si: RenderingServer.environment_set_volumetric_fog_volume_size(120, 96)
func _foco(l: Dictionary) -> SpotLight3D:
	var s = SpotLight3D.new(); var d = v3(l.d).normalized(); add_child(s); s.position = v3(l.p); s.basis = Basis.looking_at(d, Vector3.RIGHT if absf(d.y) > 0.9 else Vector3.UP)
	s.light_color = Color(l.c[0], l.c[1], l.c[2]); s.light_energy = float(l.w) * 0.060; s.spot_range = float(l.clave[0]); s.spot_attenuation = 2.0; s.spot_angle = minf(float(l.ang) * 0.5, 74.0); s.spot_angle_attenuation = 0.55; s.light_size = 0.03; s.light_volumetric_fog_energy = float(l.clave[1])
	s.shadow_enabled = true; s.shadow_bias = 0.03; s.shadow_normal_bias = 0.8; s.shadow_blur = 0.8; s.distance_fade_enabled = true; var le = clampf(s.spot_range * 2.4, 20.0, 44.0); s.distance_fade_begin = le; s.distance_fade_shadow = le - 4.0; s.distance_fade_length = 6; return s
func _aire() -> void:
	if not D.has("humo"): return
	var f = FastNoiseLite.new(); f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; f.frequency = 0.045; f.fractal_octaves = 3; var n = NoiseTexture3D.new(); n.width = 48; n.height = 48; n.depth = 48; n.seamless = true; n.noise = f
	for h in D.humo:
		var v = FogVolume.new(); v.position = v3(h[0]); v.size = v3(h[1]); var m = ShaderMaterial.new(); m.shader = load("res://sombreado/humo.gdshader"); m.set_shader_parameter("ruido", n); m.set_shader_parameter("densidad", float(h[2])); v.material = m; add_child(v); _solo_ultra.append(v)
	_solo_ultra.append(_multi(900, "polvo.gdshader", Vector2.ONE))

## revelado de película en una tabla de color (no cuesta rendimiento): negros con peso, sombras frías, luces cálidas y colores vivos domados
func _revelado() -> ImageTexture3D:
	var N = 24; var L: Array[Image] = []
	for b in N:
		var im = Image.create(N, N, false, Image.FORMAT_RGB8)
		for g in N: for r in N:
			var c = Vector3(r, g, b) / (N - 1.0); var l = c.dot(Vector3(0.30, 0.59, 0.11)); var mx = maxf(c.x, maxf(c.y, c.z)); var sat = (mx - minf(c.x, minf(c.y, c.z))) / (mx + 0.001)
			c = Vector3(l, l, l).lerp(c, 1.0 - 0.30 * smoothstep(0.45, 1.0, sat)); var t = smoothstep(0.04, 0.60, l); c *= Vector3(0.86, 0.99, 1.10).lerp(Vector3(1.07, 1.0, 0.90), t)
			for k in 3: var x = clampf(c[k], 0, 1); c[k] = lerpf(x, x * x * (3.0 - 2.0 * x), 0.42)
			c = c * 0.985 + Vector3(0.004, 0.007, 0.010); im.set_pixel(r, g, Color(c.x, c.y, c.z))
		L.append(im)
	var x3 = ImageTexture3D.new(); x3.create(Image.FORMAT_RGB8, N, N, N, false, L); return x3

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
	var m = MultiMeshInstance3D.new(); m.multimesh = mm; m.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1 << 11; var s = ShaderMaterial.new(); s.shader = load("res://sombreado/" + sh); s.set_shader_parameter("techo", _techos()); m.material_override = s; add_child(m); return m
func _lluvia() -> void: lluvia = _multi(2600, "lluvia.gdshader", Vector2(1, 1)); salpica = _multi(420, "salpica.gdshader", Vector2(1, 1))
func cantidad(f: float) -> void: lluvia.multimesh.visible_instance_count = int(2600 * f); salpica.multimesh.visible_instance_count = int(420 * f)

func _process(dt: float) -> void:
	if not _tareas.is_empty(): _mira_tareas()
	_t += dt; var k = 1.0   # el rótulo de neón falla de vez en cuando
	if not corriente: k = 0.0
	var f = fmod(_t, 9.0) if corriente else 0.0; if f > 7.6: k = 0.25 + 0.75 * float(sin(_t * 41.0) * sin(_t * 23.0) > -0.15)
	RenderingServer.global_shader_parameter_set("parpadeo", k); var c: Color = EMI.neon_rojo[0] * EMI.neon_rojo[1] * lerpf(0.05, 1.0, k); c.a = 1
	for m in neon: m.albedo_color = c
	for l in luces_neon: l.light_energy = 0.8 * k
	var cam = get_viewport().get_camera_3d(); if cam: contra.rotation = Vector3(-0.62, cam.global_rotation.y + PI + 0.7, 0)
	if cam and costa: costa.position = Vector3(cam.global_position.x * 0.9, 5, cam.global_position.z * 0.9)

func dentro(p: Vector3) -> bool:
	for q in D.techos: if p.x > q[0] and p.x < q[2] and p.z > q[1] and p.z < q[3]: return true
	return false
func moja(p: Vector3) -> bool:
	if not dentro(p): return true
	for w in D.get("charcos", []): if p.y < 1.0 and Vector2(p.x - w[0], p.z - w[1]).length() < w[2] * 0.8: return true
	return false
func chapa(p: Vector3) -> bool: return D.has("charcos") and p.y > 2.0 and dentro(p)   # las galerías altas son de rejilla
## relámpago: dos fogonazos por toda la calle
func _relampago() -> void:
	var e: Environment = get_meta("amb"); var a = e.ambient_light_energy; var c = contra.light_energy; var b = e.background_energy_multiplier; var t = create_tween()
	for k in [1.0, 0.25, 0.7]:
		var f = func(x: float): var u = 1.0 - Sonido.dentro * 0.75; e.background_energy_multiplier = b * (1.0 + 2.6 * x * u); contra.light_energy = c * (1.0 + 2.2 * x * u); e.ambient_light_energy = a * (1.0 + 0.9 * x * u)
		t.tween_method(f, 0.0, k, 0.03); t.tween_method(f, k, 0.0, 0.11 if k < 1 else 0.07)
func _techos() -> PackedVector4Array:
	var a = PackedVector4Array(); for q in D.techos: a.append(Vector4(q[0], q[1], q[2], q[3]))
	a.resize(6); return a
static func v2(q, y := 0.0) -> Vector3: return Vector3(q[0], y, q[1])

## Objeto suelto (sin luz calculada): lo iluminan las lámparas en vivo
func pieza(n: String, p: Vector3, g := 0.0, padre: Node = null) -> Node3D:
	var x: Node3D = load("res://assets/mapa/" + n + ".glb").instantiate(); x.position = p; x.rotation_degrees.y = g; (padre if padre else self).add_child(x)
	for m in x.find_children("*", "MeshInstance3D", true, false):
		if not "__" in String(m.name): continue
		var k = String(m.name).split("__")[1].split("_00")[0]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _suelta(k)
	return x
var _sm := {}
func _suelta(k: String) -> StandardMaterial3D:
	if _sm.has(k): return _sm[k]
	var s = StandardMaterial3D.new(); _sm[k] = s
	if k == "glow": s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.albedo_color = Color(1.45, 1.45, 1.45)
	elif k == "led": s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(0.5, 2.4, 0.7)
	elif EMI.has(k): s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = EMI[k][0] * EMI[k][1]
	elif LISO.has(k): s.albedo_color = LISO[k][0]; s.roughness = LISO[k][1]; s.metallic = LISO[k][2]
	else: var T = "res://assets/mapa/tex/" + k; s.albedo_texture = load(T + "_c.jpg"); s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.normal_enabled = true; s.normal_texture = load(T + "_n.png"); s.roughness_texture = load(T + "_orm.jpg"); s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; s.roughness = 0.75
	return s
func _municion() -> void:
	for q in D.municion:
		var p = v2(q, q[3] if q.size() > 3 else 0.0); var n = pieza("municion", p, q[2]); cosas.append({ "que": "municion", "p": p, "r": 1.9 })
		var h = MeshInstance3D.new(); var pl = PlaneMesh.new(); pl.size = Vector2(1.9, 1.2); h.mesh = pl; h.material_override = Infectado._sombra(); h.position.y = 0.02; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(h)
## Armas colgadas de la pared: [arma, x, y, z, giro]
func _armeros() -> void:
	for q in D.get("armas", []):
		var p = Vector3(q[1], q[2], q[3]); var s = pieza("soporte", p, q[4]); var a: Node3D = load("res://assets/armas/" + q[0] + ".glb").instantiate(); s.add_child(a); var d = Arma.DATOS[q[0]]; var cu = 0.36 if q[0] != "pistola" else 0.05
		a.rotation_degrees = Vector3(0, 90, 0); a.position = Vector3((float(d.boca) - cu) / 2.0, -0.02, 0.085); var e = minf(1.0, 0.98 / (float(d.boca) + cu)); a.scale = Vector3.ONE * e
		for m in a.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if String(m.name) == "lente": m.visible = false
		var f = Basis(Vector3.UP, deg_to_rad(q[4])) * Vector3(0, 0, 1); var o = OmniLight3D.new(); o.position = p + f * 0.55 + Vector3(0, 0.45, 0); o.omni_range = 1.7; o.light_energy = 0.9; o.light_color = Color(1, 0.86, 0.66); o.light_cull_mask = 1; o.distance_fade_enabled = true; o.distance_fade_begin = 16; o.distance_fade_length = 4; add_child(o)
		cosas.append({ "que": "arma", "arma": q[0], "p": p + f * 0.7 - Vector3(0, float(q[2]), 0), "r": 1.5, "mira": p })

# ---------------------------------------------------------------- puertas
func _puertas() -> void:
	for q in D.get("puertas", []):
		var n = Node3D.new(); n.position = v3(q.p); n.rotation_degrees.y = q.g; nav.add_child(n); var v = pieza("reja", Vector3.ZERO, 0, n); var b = StaticBody3D.new(); b.collision_layer = 4; b.collision_mask = 0; var s = CollisionShape3D.new(); var x = BoxShape3D.new(); x.size = Vector3(float(q.ancho), 2.7, 0.16); s.shape = x; s.position.y = 1.35; b.add_child(s); n.add_child(b)
		puertas[q.id] = { "q": q, "hoja": v, "cuerpo": b, "abierta": false }; cosas.append({ "que": "puerta", "id": q.id, "p": v3(q.p), "r": 2.0 })
func abre(id: String) -> void:
	var P = puertas[id]; if P.abierta: return
	P.abierta = true; for z in P.q.zonas: abiertas[z] = true
	Sonido.en("reja", v3(P.q.p) + Vector3(0, 1.2, 0), 2); create_tween().tween_property(P.hoja, "position:x", float(P.q.ancho) * 0.97 * float(P.q.get("lado", 1)), 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	P.cuerpo.free(); _camina(); abierta.emit(id)
## Rehace los caminos en otro hilo y los cambia de golpe, para que nadie se quede sin camino mientras tanto
var _pide_nav := 0
func _camina() -> void:
	_pide_nav += 1; var k = _pide_nav; var m = NavigationMesh.new(); for q in ["geometry_parsed_geometry_type", "geometry_collision_mask", "cell_size", "cell_height", "agent_radius", "agent_height", "agent_max_climb", "agent_max_slope", "filter_baking_aabb"]: m.set(q, nav.navigation_mesh.get(q))
	var g = NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(m, g, nav); _tareas.append([WorkerThreadPool.add_task(func(): NavigationServer3D.bake_from_source_geometry_data(m, g)), m, k])
var _tareas := []
func _mira_tareas() -> void:
	for q in _tareas.duplicate():
		if WorkerThreadPool.is_task_completed(q[0]): WorkerThreadPool.wait_for_task_completion(q[0]); _tareas.erase(q); if q[2] == _pide_nav: nav.navigation_mesh = q[1]
func _exit_tree() -> void:
	for q in _tareas: WorkerThreadPool.wait_for_task_completion(q[0])
	_tareas.clear()
func enciende() -> void: corriente = true
func oculta(n: String) -> void:
	if has_meta(n): (get_meta(n) as Node3D).visible = false
func abre_salida() -> void: abre("salida")
func _mision() -> void:
	for k in ["generador", "radio", "salida"]:
		if D.has(k): cosas.append({ "que": k, "p": v3(D[k]), "r": 1.9 if k != "salida" else 1.6 })
	if D.has("suero"): var s = pieza("suero", v3(D.suero), -90); set_meta("suero", s); var o = OmniLight3D.new(); o.light_color = Color(0.3, 1, 0.7); o.omni_range = 2.2; o.light_energy = 0.8; o.position.y = 0.25; o.light_cull_mask = 0xFFFFF & ~(CAPA | SUELO); s.add_child(o); cosas.append({ "que": "suero", "p": v3(D.suero) * Vector3(1, 0, 1), "r": 1.9 })
