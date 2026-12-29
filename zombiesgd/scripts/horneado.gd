class_name Horneado
extends RefCounted
## Mapas con la luz calculada de antemano (cfg.luz): pone los materiales, las sondas de reflejos, el agua, los haces de las lámparas
## y unas luces baratas sin sombra que solo iluminan a personajes y armas (el escenario ya la trae pintada).

const CAPA = 1 << 10   # el escenario, aparte: las lámparas en vivo no lo tocan
const EMI := { "luz_calida": [Color(1, 0.74, 0.45), 2.6], "luz_fria": [Color(0.72, 0.9, 1), 2.4], "neon_rojo": [Color(1, 0.07, 0.05), 2.6], "neon_rosa": [Color(1, 0.12, 0.38), 2.6], "neon_azul": [Color(0.12, 0.55, 1), 2.6], "led": [Color(1, 0.55, 0.12), 1.8], "led_rojo": [Color(1, 0.1, 0.05), 2.2] }
const LISO := { "cristal": [Color(0.02, 0.028, 0.034), 0.06, 0.0], "laton": [Color(0.75, 0.55, 0.25), 0.3, 1.0], "raya": [Color(0.55, 0.4, 0.1), 0.6, 0.0] }

static func es_choque(n: String) -> bool: return n.begins_with("col_")

static func monta(root: Node3D, cfg: Dictionary) -> void:
	var L: Dictionary = cfg.luz; var base: String = cfg.dir; var sh = load("res://assets/shaders/horneado.gdshader"); var sred = load("res://assets/shaders/red.gdshader")
	var ruido = _ruido(false); var mats := {}
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m; var p = String(mi.name).split("__")
		if p.size() < 2: continue
		var z: String = "P" if p[0].begins_with("puerta") else p[0]; var t: String = p[1]; var k = z + t
		if not mats.has(k): mats[k] = _material(base, z, t, L, sh, sred, ruido)
		mi.material_override = mats[k]; mi.layers = CAPA; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for s in L.get("sondas", []):
		var r = ReflectionProbe.new(); r.position = MapBuilder.v3(s.pos); r.size = MapBuilder.v3(s.size); r.box_projection = true; r.interior = s.get("dentro", false); r.update_mode = ReflectionProbe.UPDATE_ONCE; r.max_distance = 60.0; r.enable_shadows = false; r.cull_mask = CAPA
		r.ambient_mode = ReflectionProbe.AMBIENT_COLOR; var c = s.get("amb", [0.3, 0.35, 0.4]); r.ambient_color = Color(c[0], c[1], c[2]); r.ambient_color_energy = float(s.get("amb_e", 1.0)); r.blend_distance = 1.0; root.add_child(r)
	if L.has("agua"):
		var a = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(L.agua[3], L.agua[4]); a.mesh = pm; a.position = Vector3(L.agua[0], L.agua[1], L.agua[2]); var sm = ShaderMaterial.new(); sm.shader = load("res://assets/shaders/agua.gdshader"); sm.set_shader_parameter("ondas", _ruido(true)); a.material_override = sm; a.layers = CAPA; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.name = "agua"; a.set_meta("prop_done", true); root.add_child(a)
	var lj = base + "luces.json"
	if FileAccess.file_exists(lj):
		var sc = load("res://assets/shaders/cono.gdshader")
		for l in JSON.parse_string(FileAccess.get_file_as_string(lj)):
			var o = OmniLight3D.new(); o.position = MapBuilder.v3(l.p) + Vector3(0, -0.2, 0); o.light_color = Color(l.c[0], l.c[1], l.c[2]); o.omni_range = float(l.r); o.light_energy = float(l.e) * float(L.get("vivas", 1.0)); o.omni_attenuation = 1.1; o.light_cull_mask = 0xFFFFF & ~CAPA; o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 26.0; o.distance_fade_length = 6.0; root.add_child(o)
			if not l.cono: continue
			var h = min(3.6, float(l.p[1])); var cm = CylinderMesh.new(); cm.top_radius = 0.16; cm.bottom_radius = h * 0.62; cm.height = h; cm.radial_segments = 20; cm.rings = 1; cm.cap_top = false; cm.cap_bottom = false
			var ci = MeshInstance3D.new(); ci.mesh = cm; ci.position = MapBuilder.v3(l.p) + Vector3(0, 0.1 - h / 2, 0); var mm = ShaderMaterial.new(); mm.shader = sc; mm.set_shader_parameter("color", o.light_color); mm.set_shader_parameter("fuerza", float(L.get("haz", 0.10))); ci.material_override = mm; ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ci.layers = CAPA; ci.set_meta("prop_done", true); root.add_child(ci)

static func _material(base: String, z: String, t: String, L: Dictionary, sh: Shader, sred: Shader, ruido: Texture2D) -> Material:
	if EMI.has(t): var e = StandardMaterial3D.new(); e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var c: Color = EMI[t][0] * EMI[t][1]; c.a = 1.0; e.albedo_color = c; e.disable_receive_shadows = true; return e
	if t == "ventana": var v = StandardMaterial3D.new(); v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; v.albedo_texture = load("res://assets/shaders/ventana.jpg"); v.albedo_color = Color(1.9, 1.15, 0.52); return v
	if LISO.has(t): var s = StandardMaterial3D.new(); s.albedo_color = LISO[t][0]; s.roughness = LISO[t][1]; s.metallic = LISO[t][2]; return s
	var m = ShaderMaterial.new(); var T = base + "textures/" + t
	m.set_shader_parameter("luz", load(base + "luz/" + z + ".png"))
	if t == "red": m.shader = sred; m.set_shader_parameter("tex_c", load(T + "_c.png")); return m
	m.shader = sh; m.set_shader_parameter("tex_c", load(T + "_c.jpg")); m.set_shader_parameter("tex_n", load(T + "_n.png")); m.set_shader_parameter("tex_orm", load(T + "_orm.jpg")); m.set_shader_parameter("manchas", ruido)
	m.set_shader_parameter("luz_mult", float(L.get("mult", {}).get(z, 1.0))); m.set_shader_parameter("mojado", float(L.get("mojado", {}).get(z + ":" + t, 0.0))); m.set_shader_parameter("brillo", float(L.get("brillo", {}).get(t, 1.0))); m.set_shader_parameter("relieve", float(L.get("relieve", {}).get(t, 1.0)))
	return m

static func _ruido(normal: bool) -> Texture2D: return load("res://assets/shaders/ondas_n.png" if normal else "res://assets/shaders/manchas.png")
