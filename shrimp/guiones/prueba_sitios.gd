extends Node3D
## Busca paredes lisas y despejadas para las máquinas: -- <mapa>
func _ready() -> void:
	var n = OS.get_cmdline_user_args()[0]; var M = Mapa.new(); M.cual = n; add_child(M)
	for i in 40: await get_tree().physics_frame
	for id in M.puertas: if id != "salida": M.abre(id)
	for i in 300: await get_tree().physics_frame
	var ini = Vector3(M.D.inicio[0], 0.1, M.D.inicio[1]); var nm = get_world_3d().navigation_map
	var E = get_world_3d().direct_space_state; var l = M.D.limites; var R = []
	var ray = func(a: Vector3, b: Vector3): return E.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 4))
	var x = float(l[0])
	while x < l[2]:
		var z = float(l[1])
		while z < l[3]:
			var p = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, Vector3(x, 0.1, z)); if Vector2(p.x - x, p.z - z).length() > 0.3 or p.y > 0.6: z += 0.8; continue
			var ca = NavigationServer3D.map_get_path(nm, ini, p, true); if ca.size() == 0 or ca[-1].distance_to(p) > 0.4: z += 0.8; continue
			for g in 4:
				var f = Vector3.FORWARD.rotated(Vector3.UP, g * PI / 2); var s = f.cross(Vector3.UP); var ds = []; var ok = true
				for w in [-0.95, 0.0, 0.95]:
					for h in [0.25, 1.0, 1.9]:
						var q = ray.call(Vector3(x, h, z) + s * w, Vector3(x, h, z) + s * w + f * 2.2)
						if q.is_empty() : ok = false; break
						ds.append(q.position.distance_to(Vector3(x, h, z) + s * w))
					if not ok: break
				if not ok or ds.max() - ds.min() > 0.15 or ds[0] < 0.9: continue
				var pa = Vector3(x, 0, z) + f * ds[0]; var lib = true
				for c in M.cosas: if Vector2(c.p.x - pa.x, c.p.z - pa.z).length() < 2.0: lib = false
				for B in M.bocas: if Vector2(B[0].x - pa.x, B[0].z - pa.z).length() < 2.2: lib = false
				if lib: R.append([snappedf(pa.x, 0.01), snappedf(pa.z, 0.01), int(rad_to_deg(g * PI / 2)) % 360 ])
			z += 0.8
		x += 0.8
	var v = []
	for r in R:
		var ya = false
		for q in v: if absf(q[0] - r[0]) < 2.6 and absf(q[1] - r[1]) < 2.6 and q[2] == r[2]: ya = true
		if not ya: v.append(r)
	print("SITIOS ", n, " ", v); get_tree().quit()
