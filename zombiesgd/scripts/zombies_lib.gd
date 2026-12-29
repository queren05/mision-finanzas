extends Node
## Modelos de enemigos (Sketchfab + animaciones de Mixamo): se escalan a la altura real y se varía el tono.
## Tipos: zombi normal, perro infernal, Bruto (jefe enorme) e Hinchado (revienta al morir).

## Los infectados son propios (tools/arte): comparten esqueleto y animaciones (bichos_anims.res).
const B := "res://assets/models/bichos/"
const KINDS := { "a": B + "pescador.glb", "c": B + "marinero.glb", "r": B + "corredor.glb", "brute": B + "bruto.glb", "bloat": B + "hinchado.glb", "dog": "res://assets/models/zombies/hound/scene.gltf" }
# altura de cada tipo (m) y tinte
const TYPES := {
	"normal": { "height": 1.82 },
	"dog": { "height": 1.05 },
	"brute": { "height": 2.55, "kind": "brute" },
	"bloat": { "height": 1.95, "kind": "bloat" },
}
var scenes = {}
var zlod = 1.0   # <1: los zombis pasan antes a su malla simplificada

func _ready() -> void:
	for k in KINDS: scenes[k] = load(KINDS[k])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("zlod="): zlod = float(a.split("=")[1])
	# las animaciones de andar, correr y estar quieto se repiten
	for k in scenes:
		var n: Node = scenes[k].instantiate()
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
		# animaciones readaptadas a este esqueleto (tools/retarget_zombie.gd): las que traía dejaban las piernas abiertas y patinando
		var fixed = B + "bichos_anims.res" if k != "dog" else ""
		if ap and ResourceLoader.exists(fixed) and not OS.get_cmdline_user_args().has("oldanims"):
			var src: AnimationLibrary = load(fixed)
			var lib: AnimationLibrary = ap.get_animation_library("")
			for a in src.get_animation_list():
				if lib.has_animation(a): lib.remove_animation(a)
				lib.add_animation(a, src.get_animation(a))
		if ap:
			for a in ap.get_animation_list():
				if a in ["Idle", "Idle2", "Walk", "Shamble", "Run", "idle01", "walk_7", "run_fast"]: ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		n.free()

func make(kind: String, type := "normal") -> Node3D:
	var t: Dictionary = TYPES.get(type, TYPES.normal)
	if t.has("kind"): kind = t.kind
	var n: Node3D = scenes[kind].instantiate()
	var h = _height(n)
	# (el reposo de zr_A es agachado y con las piernas abiertas: erguido con las animaciones nuevas salía un 7 % más alto que su cuerpo de colisión)
	n.scale = Vector3.ONE * (float(t.height) / max(0.01, h)) 
	if t.has("fat"): n.scale.x *= float(t.fat); n.scale.z *= float(t.fat)
	var tint = Color.from_hsv(0.25 + randf_range(-0.04, 0.04), randf_range(0.0, 0.10), randf_range(0.82, 1.0)) if kind != "dog" else Color(1, 1, 1)
	if t.has("tint"): tint = t.tint
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GS.settings.get("quality", "alta") == "alta" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0; mi.visibility_range_end_margin = 5.0
		mi.lod_bias = zlod
		for si in mi.mesh.get_surface_count():
			var src = mi.get_active_material(si)
			if src is StandardMaterial3D:
				var mat: StandardMaterial3D = src.duplicate(); mat.albedo_color = mat.albedo_color * tint
				if kind == "dog": mat.metallic = 0.0; mat.roughness = max(mat.roughness, 0.75)
				else:   # mojados: el caparazón y el hule brillan
					mat.vertex_color_use_as_albedo = false; mat.albedo_color = Color(tint.r * 1.45, tint.g * 1.45, tint.b * 1.45); mat.rim_enabled = true; mat.rim = 0.55; mat.rim_tint = 0.4   # la oclusión ya va en la textura de color; el borde de luz los separa del fondo
				if type == "dog": mat.rim_enabled = true; mat.rim = 0.4
				mi.set_surface_override_material(si, mat)
	n.add_child(sombra(1.5 if type == "brute" else 1.0, n.scale.x))
	return n

## mancha de sombra bajo los pies: pega al personaje al suelo aunque el mapa no tenga sombras en vivo
var _som_mat: ShaderMaterial
var _som_malla: QuadMesh
func sombra(r := 1.0, esc := 1.0) -> MeshInstance3D:
	if _som_mat == null:
		_som_mat = ShaderMaterial.new(); _som_mat.shader = load("res://assets/shaders/sombra.gdshader")
		_som_malla = QuadMesh.new(); _som_malla.size = Vector2(1.5, 1.5); _som_malla.orientation = PlaneMesh.FACE_Y; _som_malla.material = _som_mat
	var m = MeshInstance3D.new(); m.name = "sombra"; m.mesh = _som_malla; m.scale = Vector3.ONE * r / esc; m.position.y = 0.025 / esc; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 30.0
	return m

var heights = {}
## altura real con el esqueleto en reposo (de los pies a la coronilla), relativa al nodo raíz del modelo
func _height(n: Node3D) -> float:
	var key = n.scene_file_path
	if heights.has(key): return heights[key]
	var sk: Skeleton3D = null
	for c in n.find_children("*", "Skeleton3D", true, false): sk = c; break
	var h = 1.8
	if sk:
		var t = Transform3D.IDENTITY; var c: Node = sk
		while c != null and c != n:
			if c is Node3D: t = (c as Node3D).transform * t
			c = c.get_parent()
		var lo = INF; var hi = -INF
		for i in sk.get_bone_count():
			var y = (t * sk.get_bone_global_rest(i).origin).y
			lo = min(lo, y); hi = max(hi, y)
		h = (hi - lo) * 1.04
	heights[key] = h
	return h
