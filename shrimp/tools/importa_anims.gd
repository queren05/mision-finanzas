extends SceneTree
## clips.json (tools/mocap/construye.py) -> assets/infectados/anims.res
func _initialize() -> void:
	var J = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HOME") + "/shrimp-arte/mocap/clips.json"))
	var n: Node3D = load("res://assets/infectados/pescador.glb").instantiate(); root.add_child(n)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]; var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	var a0 = ap.get_animation(ap.get_animation_list()[0]); var ruta = String(a0.track_get_path(0)); ruta = ruta.substr(0, ruta.rfind(":") + 1)
	var W: Basis = Basis.IDENTITY; var nn: Node = sk
	while nn != n: W = (nn as Node3D).transform.basis.orthonormalized() * W; nn = nn.get_parent()
	print("ruta ", ruta, " giro del nodo ", W.get_euler(), " huesos ", sk.get_bone_count())
	var lib = AnimationLibrary.new(); var H = J.huesos; var ix = {}; for i in H.size(): ix[H[i]] = i
	for nom in J.clips:
		var c = J.clips[nom]; var an = Animation.new(); var T = c.q.size(); an.length = (T - 1) / float(c.fps); an.loop_mode = Animation.LOOP_LINEAR if c.bucle else Animation.LOOP_NONE
		var Q = []
		for b in sk.get_bone_count():
			var k = String(sk.get_bone_name(b)).replace("mixamorig_", "").replace("mixamorig:", "").replace("mixamorig", "")
			if not ix.has(k): if nom == "quieto_1": print("sin datos ", sk.get_bone_name(b)); Q.append(-1); continue
			Q.append(ix[k])
		var tr = []; var hp = -1
		for b in sk.get_bone_count():
			if Q[b] < 0: tr.append(-1); continue
			var t = an.add_track(Animation.TYPE_ROTATION_3D); an.track_set_path(t, NodePath(ruta + sk.get_bone_name(b))); tr.append(t)
			if H[Q[b]] == "Hips": hp = an.add_track(Animation.TYPE_POSITION_3D); an.track_set_path(hp, NodePath(ruta + sk.get_bone_name(b)))
		var ant = []; ant.resize(sk.get_bone_count())
		for f in T:
			var g = []; var tm = f / float(c.fps)
			for b in sk.get_bone_count():
				var p = sk.get_bone_parent(b); var pb: Basis = g[p] if p >= 0 else Basis()
				if Q[b] < 0: g.append(pb * sk.get_bone_rest(b).basis); continue
				var q = c.q[f][Q[b]]; var D = Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()); D = W.inverse() * D * W
				var G: Basis = (D * sk.get_bone_global_rest(b).basis).orthonormalized(); g.append(G); var l = (pb.inverse() * G).get_rotation_quaternion()
				if ant[b] != null and (ant[b] as Quaternion).dot(l) < 0: l = -l
				ant[b] = l; an.rotation_track_insert_key(tr[b], tm, l)
				if H[Q[b]] == "Hips": var h = c.h[f]; an.position_track_insert_key(hp, tm, W.inverse() * Vector3(h[0], h[1], h[2]))
		an.optimize(0.004, 0.004, 4); an.set_meta("vel", c.vel)
		for k in ["golpe", "rompe"]: if c.has(k): an.set_meta(k, c[k])
		lib.add_animation(nom, an)
	print(ResourceSaver.save(lib, "res://assets/infectados/anims.res", ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list().size()); quit()
