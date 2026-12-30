class_name Cuerpo
extends SkeletonModifier3D
## Lo que da vida al infectado por encima del movimiento grabado: mirada, mandíbula, dedos, pinzas, antenas, cola, golpes por hueso, pies clavados y cuerpo que cae de verdad.
var hu := {}                 # nombre -> hueso
var g := {}                  # golpes: hueso -> [ángulo, velocidad]
var mira := Vector2.ZERO     # hacia dónde mira (guiñada, cabeceo)
var detalle := 1.0           # 0 lejos: solo lo que se nota
var furia := 0.0             # 0 tranquilo, 1 encima del jugador
var boca := 0.0              # cuánto quiere abrir la mandíbula
var alcanza := 0.0           # brazos hacia el jugador
var blanco := Vector3.ZERO   # punto que quiere agarrar (mundo)
var sin_cab := false
var sin_brazo := ""          # "Left" o "Right"
var pies := false
var suelo := 0.0
var _t := 0.0
var _boca := 0.3
var _al := 0.0
var _sac := Vector2.ZERO; var _sac_o := Vector2.ZERO; var _t_sac := 0.0      # miradas nerviosas
var _esp := 0.0; var _t_esp := 1.0; var _lado := 1.0                         # espasmos
var _sem := 0.0
var _dd := []                # dedos: [hueso, reposo, eje, base, amplitud, fase]
var _pz := []                # pinzas
var _oj := []; var _pal := []
var _ant := []               # antenas: {b: [3], a: Vector2, v: Vector2}
var _cola := []
var _r := {}                 # reposo local de los huesos de más
var _ant_p := Vector3.ZERO; var _ant_q := Vector3.ZERO; var _ant_v := Vector3.ZERO
var _pie := [{}, {}]

func prepara(s: Skeleton3D) -> void:
	_sem = randf() * 100; _lado = [-1.0, 1.0].pick_random()
	for L in ["Left", "Right"]:
		var sg = 1.0 if L == "Left" else -1.0; var cad = [["HandMiddle1", ""]]
		for i in 4:
			var a = L + "Dedo%d" % i
			if not hu.has(a + "a"): continue
			var ra: Basis = s.get_bone_global_rest(hu[a + "a"]).basis; var d = (s.get_bone_global_rest(hu[a + "b"]).origin - s.get_bone_global_rest(hu[a + "a"]).origin).normalized(); var ab = (s.get_bone_global_rest(hu[L + "Dedo3a"]).origin - s.get_bone_global_rest(hu[L + "Dedo0a"]).origin).normalized(); var ej = (ab - d * ab.dot(d)).normalized() * sg
			_dd.append([hu[a + "a"], ra.inverse() * ej, 0.10, 0.42, i * 0.7 + sg, false]); _dd.append([hu[a + "b"], s.get_bone_global_rest(hu[a + "b"]).basis.inverse() * ej, 0.05, 0.55, i * 0.7 + sg + 0.5, false])
		if hu.has(L + "Pulgara"): _dd.append([hu[L + "Pulgara"], s.get_bone_global_rest(hu[L + "Pulgara"]).basis.inverse() * Vector3(0, 0, sg), 0.0, 0.25, 2.0 + sg, true])
		if hu.has(L + "Pinza"):
			var b = hu[L + "Pinza"]; var m = s.get_bone_global_rest(hu[L + "Hand"]).origin; var p = s.get_bone_global_rest(b).origin; var e = (p - m); var dir = (s.get_bone_global_rest(hu[L + "HandMiddle1"]).origin - m).normalized(); var ej = dir.cross(e).normalized(); _pz.append([b, s.get_bone_global_rest(b).basis.inverse() * ej, sg])
	for k in ["L", "R"]:
		if hu.has("Ojo" + k): _oj.append([hu["Ojo" + k], randf() * 9])
		if hu.has("Pal" + k): _pal.append([hu["Pal" + k], 1.0 if k == "L" else -1.0, randf() * 9])
		if hu.has("Ant%s1" % k): _ant.append({ "b": [hu["Ant%s1" % k], hu["Ant%s2" % k], hu["Ant%s3" % k]], "a": Vector2.ZERO, "v": Vector2.ZERO, "f": randf() * 9 })
	if hu.has("Cola1"): _cola = [hu.Cola1, hu.Cola2, hu.Cola3]
	for b in s.get_bone_count(): _r[b] = s.get_bone_rest(b).basis.get_rotation_quaternion()

func empuja(b: int, w: Vector3) -> void:
	if not g.has(b): g[b] = [Vector3.ZERO, Vector3.ZERO]
	g[b][1] += w
func _gira(s: Skeleton3D, b: int, B: Basis) -> void: var p = s.get_bone_global_pose(b); s.set_bone_global_pose(b, Transform3D(B * p.basis, p.origin))
## gira un hueso de más respecto a su reposo, con el eje dado en ejes del esqueleto
func _extra(s: Skeleton3D, b: int, v: Vector3) -> void:
	var l = v.length(); if l < 0.0005: s.set_bone_pose_rotation(b, _r[b]); return
	var R: Basis = s.get_bone_global_rest(b).basis; s.set_bone_pose_rotation(b, _r[b] * Quaternion((R.inverse() * v).normalized(), l))

func _process_modification_with_delta(dt: float) -> void:
	var s = get_skeleton(); dt = minf(dt, 0.033); _t += dt
	if not _pun.is_empty(): _cae(s, dt); _cosas(s, dt); return
	for b in g.keys():
		var q = g[b]; q[1] += (-q[0] * 130.0 - q[1] * 11.5) * dt; q[0] += q[1] * dt; q[0] = q[0].limit_length(0.95)
		if q[0].length_squared() < 1e-6 and q[1].length_squared() < 1e-4: g.erase(b); continue
		if q[0].length() > 0.0005: _gira(s, b, Basis(q[0].normalized(), q[0].length()))
	# respiración ronca, y espasmos que le tuercen el hombro o el cuello
	_t_esp -= dt; if _t_esp < 0: _t_esp = randf_range(1.4, 5.0) * (1.0 - 0.6 * furia); _esp = randf_range(0.5, 1.0); _lado = [-1.0, 1.0].pick_random()
	_esp = maxf(0, _esp - dt * 3.2); var e = sin(_esp * 9.0) * _esp
	if detalle > 0.3:
		var re = sin(_t * (2.4 + 3.0 * furia) + _sem); _gira(s, hu.Spine1, Basis(Vector3.RIGHT, re * 0.028) * Basis(Vector3.UP, e * 0.16 * _lado)); _gira(s, hu.Spine2, Basis(Vector3.RIGHT, -re * 0.030) * Basis(Vector3.BACK, e * 0.12 * _lado))
	# mirada: el cuello acompaña, con vistazos nerviosos
	if not sin_cab:
		_t_sac -= dt; if _t_sac < 0: _t_sac = randf_range(0.25, 1.8); _sac_o = Vector2(randf_range(-0.22, 0.22), randf_range(-0.10, 0.14)) * (1.0 - 0.7 * furia)
		_sac = _sac.lerp(_sac_o, 1 - exp(-dt * 14)); var m = mira + _sac; var lad = sin(_t * 0.9 + _sem) * 0.10 + e * 0.35 * _lado
		_gira(s, hu.Spine2, Basis(Vector3.UP, m.x * 0.22)); _gira(s, hu.Neck, Basis(Vector3.UP, m.x * 0.32) * Basis(Vector3.RIGHT, m.y * 0.35)); _gira(s, hu.Head, Basis(Vector3.UP, m.x * 0.40) * Basis(Vector3.RIGHT, m.y * 0.55) * Basis(Vector3.BACK, lad))
	_brazos(s, dt)
	if pies and detalle > 0.5: _pies(s, dt)
	_cosas(s, dt)

## los brazos se estiran a por ti cuando te tiene cerca
func _brazos(s: Skeleton3D, dt: float) -> void:
	_al = lerpf(_al, alcanza, 1 - exp(-dt * 5)); if _al < 0.02: return
	var o = s.global_transform.affine_inverse() * blanco
	for k in 2:
		var L = ["Left", "Right"][k]; if L == sin_brazo: continue
		var a: int = hu[L + "Arm"]; var f: int = hu[L + "ForeArm"]; var h: int = hu[L + "Hand"]; var pa = s.get_bone_global_pose(a).origin; var pf = s.get_bone_global_pose(f).origin; var ph = s.get_bone_global_pose(h).origin; var sg = 1.0 - 2.0 * k
		var ob = o + Vector3(sg * 0.13, sin(_t * 5.0 + k * 2.1) * 0.07 - 0.08, 0); var w = _al * (0.55 + 0.35 * sin(_t * 2.3 + k * 2.6 + _sem)); var l1 = pa.distance_to(pf); var l2 = pf.distance_to(ph); var ds = ob - pa; ds = ds.normalized() * minf(ds.length(), (l1 + l2) * 0.93); _dos(s, a, f, h, pa + (ph - pa).lerp(ds, clampf(w, 0, 1)), Vector3(sg * 0.8, -0.7, -0.2), false)
## dos huesos hasta un punto; polo: hacia dónde dobla
func _dos(s: Skeleton3D, a: int, f: int, h: int, ob: Vector3, polo: Vector3, plano: bool) -> void:
	var pa = s.get_bone_global_pose(a).origin; var pf = s.get_bone_global_pose(f).origin; var Th = s.get_bone_global_pose(h); var l1 = pa.distance_to(pf); var l2 = pf.distance_to(Th.origin); var d = ob - pa; var di = clampf(d.length(), 0.08, (l1 + l2) * 0.998); var u = d.normalized()
	var p = polo if not plano else pf - pa - u * (pf - pa).dot(u) + polo * 0.02; p = p - u * p.dot(u); if p.length() < 0.002: p = polo - u * polo.dot(u)
	p = p.normalized(); var c = clampf((l1 * l1 + di * di - l2 * l2) / (2 * l1 * di), -1, 1); var co = pa + (u * c + p * sqrt(1 - c * c)) * l1
	_gira(s, a, Basis(Quaternion((pf - pa).normalized(), (co - pa).normalized()))); var pf2 = s.get_bone_global_pose(f).origin; var ph2 = s.get_bone_global_pose(h).origin; _gira(s, f, Basis(Quaternion((ph2 - pf2).normalized(), (pa + u * di - pf2).normalized())))
	if plano: var t = s.get_bone_global_pose(h); s.set_bone_global_pose(h, Transform3D(Th.basis, t.origin))
## el pie que apoya se queda clavado en el sitio hasta que lo levanta
func _pies(s: Skeleton3D, dt: float) -> void:
	var W = s.global_transform; var I = W.affine_inverse()
	for k in 2:
		var L = ["Left", "Right"][k]; var h: int = hu[L + "Foot"]; var p = W * s.get_bone_global_pose(h).origin; var q: Dictionary = _pie[k]; var alt = p.y - suelo
		if q.is_empty(): q.p = p; q.w = 0.0; q.min = alt; q.a = p
		var v = (p - q.a) / maxf(dt, 0.001); q.a = p; q.min = minf(q.min + dt * 0.05, alt); var apoya = alt < q.min + 0.045 and absf(v.y) < 0.55
		if apoya and q.w < 0.01: q.p = p
		if Vector2(q.p.x - p.x, q.p.z - p.z).length() > 0.17: apoya = false
		q.w = move_toward(q.w, 1.0 if apoya else 0.0, dt * (14.0 if apoya else 9.0)); if q.w < 0.01: continue
		if not apoya: q.p = q.p.lerp(p, 1 - exp(-dt * 10))
		var ob = p.lerp(Vector3(q.p.x, p.y, q.p.z), q.w); _dos(s, hu[L + "UpLeg"], hu[L + "Leg"], h, I * ob, Vector3(0, 0, 1), true)

## mandíbula, ojos, dedos, pinzas, antenas y cola
func _cosas(s: Skeleton3D, dt: float) -> void:
	if sin_cab: s.set_bone_pose_scale(hu.Head, Vector3.ONE * 0.001)
	if sin_brazo != "": s.set_bone_pose_scale(hu[sin_brazo + "ForeArm"], Vector3.ONE * 0.001)
	var H = s.global_transform * s.get_bone_global_pose(hu.Head); var vh = (H.origin - _ant_p) / maxf(dt, 0.001) if _ant_p != Vector3.ZERO else Vector3.ZERO; _ant_p = H.origin; var ac = ((vh - _ant_v) / maxf(dt, 0.001)).limit_length(60.0); _ant_v = vh
	if detalle < 0.25:
		if not _pun.is_empty() and not _cola.is_empty(): _cola_cae(s)
		return
	var viva = 1.0 if _pun.is_empty() else maxf(0.0, 1.0 - _t_pun * 0.7)
	if not sin_cab:
		if hu.has("Jaw"):
			var ob = clampf(0.14 + 0.09 * sin(_t * 1.7 + _sem) + boca, 0, 1) if viva > 0 else 0.55; _boca = lerpf(_boca, ob, 1 - exp(-dt * 16)); _extra(s, hu.Jaw, Vector3(_boca * 0.62 + sin(_t * 31.0) * 0.018 * boca * viva, sin(_t * 2.1 + _sem) * 0.05 * viva, 0))
		for o in _oj: _extra(s, o[0], Vector3(-mira.y * 0.3 + sin(_t * 1.9 + o[1]) * 0.14 * viva, mira.x * 0.35 + sin(_t * 1.3 + o[1] * 2.0) * 0.20 * viva, 0) + Vector3(_sac.y, _sac.x, 0) * 1.2)
		for q in _pal: var f = _t * (5.0 + 9.0 * boca) + q[2]; _extra(s, q[0], Vector3(-0.16 - 0.5 * _boca + sin(f) * 0.16 * viva, q[1] * (0.10 + 0.35 * boca) + sin(f * 0.7) * 0.10 * viva, q[1] * 0.25 * _boca))
		# antenas: dos muelles que se quedan atrás cuando la cabeza se mueve
		var loc = (H.basis.orthonormalized().inverse() * ac) * 0.055
		for a in _ant:
			var fz = Vector2(loc.y - loc.z * 0.6, -loc.x); a.v += (fz * 9.0 - a.a * 70.0 - a.v * 5.0) * dt; a.a = (a.a + a.v * dt).limit_length(0.8); var i = 0
			for b in a.b: i += 1; _extra(s, b, Vector3(a.a.x * 0.45 * i + sin(_t * 2.2 + a.f - i * 0.8) * 0.07 * i * viva, a.a.y * 0.45 * i + sin(_t * 1.6 + a.f * 2.0 - i * 0.7) * 0.09 * i * viva, 0))
	if not _cola.is_empty():
		var i = 0
		for b in _cola: i += 1; _extra(s, b, Vector3(0.10 * sin(_t * 3.1 + _sem - i * 0.8) + vh.y * 0.05, (0.16 + 0.10 * furia) * sin(_t * 4.3 + _sem - i * 0.9), 0) * (0.3 + 0.7 * viva))
		if not _pun.is_empty(): _cola_cae(s)
	if detalle < 0.6: return
	for d in _dd:
		if sin_brazo != "" and (d[4] > 0) == (sin_brazo == "Left") and false: continue
		var c = d[2] + d[3] * (0.5 + 0.5 * sin(_t * (1.7 + 2.4 * furia) + d[4] * 1.9 + _sem)) * viva - 0.35 * _al * (0.0 if d[5] else 1.0) + (0.25 if viva == 0 else 0.0); s.set_bone_pose_rotation(d[0], _r[d[0]] * Quaternion((d[1] as Vector3).normalized(), c))
	for p in _pz:   # la pinza se abre despacio y se cierra de golpe
		var f = fmod(_t * (0.55 + 0.9 * furia) + p[2] * 0.3 + _sem, 1.0); var ab = smoothstep(0.0, 0.75, f) * (1.0 - smoothstep(0.86, 0.92, f)); s.set_bone_pose_rotation(p[0], _r[p[0]] * Quaternion((p[1] as Vector3).normalized(), (0.10 + 0.55 * ab) * viva + 0.2 * (1 - viva)))

# ---------------------------------------------------------------- cuerpo sin vida: puntos unidos que chocan con el suelo y las paredes
const PUN := ["Hips", "Spine2", "Neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
const RAD := [0.12, 0.13, 0.08, 0.10, 0.09, 0.09, 0.055, 0.055, 0.05, 0.05, 0.11, 0.11, 0.07, 0.07, 0.06, 0.06]
const UNE := [[0, 1, 1.0], [1, 2, 1.0], [2, 3, 1.0], [4, 5, 1.0], [1, 4, 1.0], [1, 5, 1.0], [2, 4, 1.0], [2, 5, 1.0], [0, 10, 1.0], [0, 11, 1.0], [10, 11, 1.0], [4, 6, 1.0], [6, 8, 1.0], [5, 7, 1.0], [7, 9, 1.0], [10, 12, 1.0], [12, 14, 1.0], [11, 13, 1.0], [13, 15, 1.0], [1, 10, 0.5], [1, 11, 0.5], [4, 10, 0.16], [5, 11, 0.16], [4, 11, 0.16], [5, 10, 0.16], [1, 3, 0.35]]
const MIN := [[10, 14, 0.42], [11, 15, 0.42], [4, 8, 0.24], [5, 9, 0.24], [12, 13, 0.13], [14, 15, 0.13], [3, 4, 0.20], [3, 5, 0.20], [8, 0, 0.20], [9, 0, 0.20], [6, 0, 0.18], [7, 0, 0.18]]
var _pun: PackedVector3Array = []
var _pa: PackedVector3Array = []
var _lar := []
var _t_pun := 0.0
var _q := 0.0                # tiempo quieto
var espacio: PhysicsDirectSpaceState3D
func suelta(s: Skeleton3D, imp: Vector3, donde: Vector3, vel: Vector3) -> void:
	if not _pun.is_empty(): return
	var W = s.global_transform; espacio = s.get_world_3d().direct_space_state; _t_pun = 0; _sue.resize(PUN.size()); _sue.fill(suelo)
	for i in PUN.size(): _pun.append(W * s.get_bone_global_pose(hu[PUN[i]]).origin)
	for i in PUN.size(): var c = exp(-pow(_pun[i].distance_to(donde) / 0.38, 2.0)); _pa.append(_pun[i] - (vel + imp * (0.25 + 0.95 * c)) / 60.0)
	for u in UNE: _lar.append((W * s.get_bone_global_rest(hu[PUN[u[0]]]).origin).distance_to(W * s.get_bone_global_rest(hu[PUN[u[1]]]).origin) if u[2] == 1.0 else _pun[u[0]].distance_to(_pun[u[1]]))
var _res := 0.0
func _cae(s: Skeleton3D, dt: float) -> void:
	var W = s.global_transform; var I = W.affine_inverse(); var A: Array[Transform3D] = []
	for n in PUN: A.append(W * s.get_bone_global_pose(hu[n]))
	_lee(s); _t_pun += dt; var es = s.global_basis.get_scale().x
	if _q < 0.5:
		_res += dt; var n = 0
		while _res > 1.0 / 60.0 and n < 3: _res -= 1.0 / 60.0; n += 1; _paso(A, es)
		if n == 3: _res = 0
	# de los puntos a los huesos: el tronco entero gira y cada miembro se orienta desde ahí
	var B0 = _marco(A[0].origin, A[1].origin, A[10].origin - A[11].origin); var B1 = _marco(_pun[0], _pun[1], _pun[10] - _pun[11]); var C0 = _marco(A[0].origin, A[2].origin, A[4].origin - A[5].origin); var C1 = _marco(_pun[0], _pun[2], _pun[4] - _pun[5]); var Rc = B1 * B0.inverse(); var Rp = C1 * C0.inverse(); var Wb = W.basis.orthonormalized(); var Ib = Wb.inverse()
	_pon(s, hu.Hips, Ib * Rc * Wb, I * _pun[0]); _pon_giro(s, hu.Spine, Ib * Basis(Rc.get_rotation_quaternion().slerp(Rp.get_rotation_quaternion(), 0.35)) * Wb, hu.Hips); _pon_giro(s, hu.Spine1, Ib * Basis(Rc.get_rotation_quaternion().slerp(Rp.get_rotation_quaternion(), 0.7)) * Wb, hu.Hips); _pon(s, hu.Spine2, Ib * Rp * Wb, I * _pun[1])
	_tira(s, hu.Neck, Ib * Rp * Wb, I * _pun[2], I * _pun[3]); _pon(s, hu.Head, _ult, I * _pun[3])
	for k in 2:
		var L = ["Left", "Right"][k]; _pon_giro(s, hu[L + "Shoulder"], Ib * Rp * Wb, hu.Spine2); _tira(s, hu[L + "Arm"], Ib * Rp * Wb, I * _pun[4 + k], I * _pun[6 + k]); var r1 = _ult; _tira(s, hu[L + "ForeArm"], r1, I * _pun[6 + k], I * _pun[8 + k]); _pon(s, hu[L + "Hand"], _ult, I * _pun[8 + k])
		_tira(s, hu[L + "UpLeg"], Ib * Rc * Wb, I * _pun[10 + k], I * _pun[12 + k]); _tira(s, hu[L + "Leg"], _ult, I * _pun[12 + k], I * _pun[14 + k]); _pon(s, hu[L + "Foot"], _ult, I * _pun[14 + k])
var _ult: Basis
func _marco(a: Vector3, b: Vector3, lado: Vector3) -> Basis: var y = (b - a).normalized(); var x = (lado - y * lado.dot(y)).normalized(); return Basis(x, y, x.cross(y))
func _pon(s: Skeleton3D, b: int, R: Basis, p: Vector3) -> void: s.set_bone_global_pose(b, Transform3D(R * _base[b], p)); _ult = R
func _pon_giro(s: Skeleton3D, b: int, R: Basis, _de: int) -> void: s.set_bone_global_pose(b, Transform3D(R * _base[b], s.get_bone_global_pose(b).origin))
func _tira(s: Skeleton3D, b: int, R: Basis, p: Vector3, hasta: Vector3) -> void:
	var d0 = (R * (_dir[b] as Vector3)).normalized(); var d1 = (hasta - p).normalized(); var Q = Basis(Quaternion(d0, d1)) if d0.dot(d1) > -0.999 else Basis(); _pon(s, b, Q * R, p)
var _base := {}              # orientación de la postura grabada en este fotograma, antes de tocar nada
var _dir := {}
const CADENA := { "Neck": "Head", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot" }
const TODOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
func _lee(s: Skeleton3D) -> void:
	for n in TODOS: var T = s.get_bone_global_pose(hu[n]); _base[hu[n]] = T.basis
	for n in CADENA: _dir[hu[n]] = (s.get_bone_global_pose(hu[CADENA[n]]).origin - s.get_bone_global_pose(hu[n]).origin).normalized()
func _paso(A: Array[Transform3D], es: float) -> void:
	var mus = clampf(1.0 - _t_pun / 0.55, 0, 1); mus *= mus; var mov = 0.0
	for i in _pun.size():
		var p = _pun[i]; var v = (p - _pa[i]) * (0.985 if _t_pun < 2.0 else 0.93); v.y = minf(v.y, 0.012 if es < 1.15 else 0.0); _pa[i] = p; _pun[i] = p + v.limit_length(0.22) + Vector3(0, -9.8 / 3600.0 * (1.0 - 0.6 * mus), 0); _pun[i] = _pun[i].lerp(A[i].origin, mus * 0.16)
	for k in 6:
		for u in UNE.size(): var a: int = UNE[u][0]; var b: int = UNE[u][1]; var d = _pun[b] - _pun[a]; var l = maxf(d.length(), 0.001); var c = d * ((l - _lar[u]) / l * 0.5 * float(UNE[u][2])); _pun[a] += c; _pun[b] -= c
		for u in MIN: var d = _pun[u[1]] - _pun[u[0]]; var l = maxf(d.length(), 0.001); var m = float(u[2]) * es; if l < m: var c = d * ((m - l) / l * 0.5); _pun[u[0]] -= c; _pun[u[1]] += c
		# rodillas hacia delante, codos hacia atrás
		var fr = _marco(_pun[0], _pun[1], _pun[10] - _pun[11]).z
		for z in 2:
			var me = (_pun[10 + z] + _pun[14 + z]) * 0.5; var q = (_pun[12 + z] - me).dot(fr); if q < 0.015: var c = fr * (0.015 - q) * 0.5; _pun[12 + z] += c; _pun[14 + z] -= c * 0.5; _pun[10 + z] -= c * 0.5
		for i in _pun.size(): if _pun[i].y < _sue[i] + RAD[i] * es: _pun[i].y = _sue[i] + RAD[i] * es
	for i in _pun.size():   # suelo y paredes de verdad
		var a = _pa[i]; var b = _pun[i]; var r: float = RAD[i] * es; var d = b - a
		if d.length() > 0.004:
			var w = espacio.intersect_ray(PhysicsRayQueryParameters3D.create(a, b + d.normalized() * r, 1)) if absf(d.x) + absf(d.z) > 0.004 else {}
			if not w.is_empty() and w.normal.y < 0.6: b = w.position + w.normal * r; b.y = _pun[i].y; _pun[i] = b; _pa[i] = a.lerp(b, 0.8)
			if (Engine.get_physics_frames() + i) % 3 == 0 or _sue[i] < -90: var h = espacio.intersect_ray(PhysicsRayQueryParameters3D.create(b + Vector3(0, 0.35, 0), b - Vector3(0, 1.6, 0), 1)); _sue[i] = h.position.y if not h.is_empty() and h.normal.y > 0.5 else suelo
		if _pun[i].y <= _sue[i] + r + 0.004: var v = _pun[i] - _pa[i]; _pa[i] = _pun[i] - Vector3(v.x * 0.55, minf(v.y, 0.0) * -0.12, v.z * 0.55)
		mov = maxf(mov, (_pun[i] - _pa[i]).length())
	if _t_pun > 0.7:   # nada se queda tieso en el aire: lo que sobresale vence hacia fuera
		for q in [[14, 12], [15, 13], [8, 6], [9, 7], [6, 4], [7, 5], [12, 10], [13, 11]]:
			var i: int = q[0]; if _pun[i].y - _sue[i] < (0.26 if q[0] != 12 and q[0] != 13 else 0.40) * es: continue
			var f = _pun[i] - _pun[q[1]]; f.y = 0; if f.length() < 0.02: f = Vector3(sin(i * 2.4 + _sem), 0, cos(i * 2.4 + _sem))
			_pun[i] += f.normalized() * 0.0035; mov = 1.0
	if mov < 0.0035 and _t_pun > 0.9 or _t_pun > 6.0: _q += 1.0 / 60.0
	else: _q = 0.0
var _sue := []
func hunde(d: float) -> void:
	_q = 1.0
	for i in _pun.size(): _pun[i].y -= d
## la cola de un muerto se vence hacia el suelo, cada tramo un poco más que el anterior
func _cola_cae(s: Skeleton3D) -> void:
	var W = s.global_transform; var w = smoothstep(0.15, 0.9, _t_pun); var lado = Vector3(sin(_sem * 7.0), 0, cos(_sem * 7.0))
	for i in 3:
		var T = s.get_bone_global_pose(_cola[i]); var h = s.get_bone_global_pose(_cola[mini(i + 1, 2)]).origin if i < 2 else T * s.get_bone_rest(_cola[2]).origin
		var d = W.basis * (h - T.origin); var l = d.length(); if l < 0.005: continue
		var o = W * T.origin; var pl = Vector3(d.x, 0, d.z) / l; if pl.length() < 0.35: pl += lado * 0.5
		var baja = clampf((suelo + 0.05 - o.y) / l, -0.85, 0.85); var hacia = (pl.normalized() * sqrt(1.0 - baja * baja) + Vector3(0, baja, 0)).normalized()
		var a = (W.basis.inverse() * (d / l)).normalized(); var b = (W.basis.inverse() * hacia).normalized(); if a.dot(b) < -0.99: continue
		var Q = Quaternion().slerp(Quaternion(a, b), w * [0.6, 0.85, 1.0][i]); T.basis = Basis(Q) * T.basis; s.set_bone_global_pose(_cola[i], T)
