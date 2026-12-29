extends Node3D
## Revisión de los infectados: godot --path . res://tools/bichos_view.tscn -- out=<png> [anim=Walk] [t=0.4] [dist=5] [y=1.0] [solo=a,c]
func _ready() -> void:
	var a = {}
	for x in OS.get_cmdline_user_args(): var kv = x.split("=", true, 1); a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var we = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.09, 0.1, 0.12); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.58, 0.7); e.ambient_light_energy = 0.35; e.tonemap_mode = Environment.TONE_MAPPER_AGX if a.has("agx") else Environment.TONE_MAPPER_FILMIC; e.glow_enabled = true; we.environment = e; add_child(we)
	for q in [[Vector3(-35, -40, 0), Color(1, 0.88, 0.7), 1.5, true], [Vector3(-20, 150, 0), Color(0.45, 0.65, 1.0), 1.6, false]]:
		var l = DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]; add_child(l)
	var fl = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; var fm = StandardMaterial3D.new(); fm.albedo_color = Color(0.2, 0.2, 0.21); fm.roughness = 0.5; fl.material_override = fm; add_child(fl)
	var ks = String(a.get("solo", "a,c,r,brute,bloat")).split(","); var i = 0
	var an = String(a.get("anim", "Walk")).split(",")
	for k in ks:
		var n = Zombies.make(k if not k in ["brute", "bloat"] else "a", k if k in ["brute", "bloat"] else "normal"); add_child(n)
		n.position = Vector3((i - (ks.size() - 1) / 2.0) * 1.5, 0, 0); n.rotation_degrees.y = float(a.get("rot", "0"))
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.play(an[i % an.size()]); ap.advance(float(a.get("t", "0.4")) + i * 0.13); i += 1
	var c = Camera3D.new(); add_child(c); c.fov = 45; c.position = Vector3(0, float(a.get("y", "1.3")) + 0.1, float(a.get("dist", "6.2"))); c.look_at(Vector3(0, float(a.get("y", "1.0")), 0)); c.current = true
	for f in 8: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a.out); get_tree().quit()
