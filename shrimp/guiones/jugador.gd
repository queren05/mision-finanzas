class_name Jugador
extends CharacterBody3D
signal herido(de: Vector3)
signal muerto
const ANDA := 4.0
const ALTO := 1.62
var cam: Camera3D
var arma: Arma
var giro := Vector2.ZERO           # x: cabeceo, y: guiñada
var bebidas := {}            # las que llevas puestas
var granadas := 2
var caido := 0.0             # tumbado, a punto de levantarse con la segunda ola
var tope: float:
	get: return 220.0 if bebidas.has("blindado") else 100.0
var salud := 100.0
var vivo := true
var control := true
var fase := 0.0
var an := 0.0
var _seguro := Vector3(0, 0.1, 0)
var dist := 0.0
var correr := false
var agach := 0.0
var _agacha := false
var t_herida := 99.0
var _raton := Vector2.ZERO
var toque := Vector2.ZERO           # lo que arrastra el dedo
var _suelo := true
var _vy := 0.0
var caida := 0.0
var v_caida := 0.0
var sacude := 0.0
var ladeo := 0.0
var t := 0.0
var retro := Vector2.ZERO          # retroceso que empuja la mirada
var bot: Dictionary = {}           # órdenes de las pruebas automáticas
var objetivo_t := 0.0
var juego
var forma: CollisionShape3D

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 4 | 8; safe_margin = 0.02   # la capa 8 son los topes invisibles del mapa
	floor_max_angle = deg_to_rad(57); floor_snap_length = 0.2   # sube solo bordillos y palés
	forma = CollisionShape3D.new(); var c = CapsuleShape3D.new(); c.radius = 0.34; c.height = 1.72; forma.shape = c; forma.position.y = 0.87; add_child(forma)
	cam = Camera3D.new(); cam.near = 0.04; cam.far = 700; cam.top_level = true; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.current = true
	arma = Arma.new(); arma.j = self; cam.add_child(arma); arma.dispara.connect(_dispara)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and control and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _raton += e.relative

func ordena(a: String) -> bool: return bot.get(a, false) if not bot.is_empty() else (control and Input.is_action_pressed(a))
func recien(a: String) -> bool: return bot.get(a + "!", false) if not bot.is_empty() else (control and Input.is_action_just_pressed(a))

func _physics_process(dt: float) -> void:
	var m = Vector2.ZERO
	if not bot.is_empty(): m = bot.get("mueve", Vector2.ZERO)
	elif control: m = Vector2(Input.get_action_strength("derecha") - Input.get_action_strength("izquierda"), Input.get_action_strength("atras") - Input.get_action_strength("adelante")) + Ajustes.palanca(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	m = m.limit_length(1.0)
	if not vivo: m = Vector2.ZERO
	if recien("agachar"): _agacha = not _agacha
	if caido > 0: caido -= dt; _agacha = caido > 0; correr = false
	if recien("correr"): correr = true; _agacha = false
	if not Ajustes.mando and not ordena("correr"): correr = false
	if m.y > -0.4 or ordena("apuntar") or ordena("disparar"): correr = false
	elif ordena("correr"): correr = true
	var techo = _agacha == false and agach > 0.05 and test_move(global_transform, Vector3(0, 0.55, 0)); agach = move_toward(agach, 1.0 if _agacha or techo else 0.0, dt / 0.18)
	(forma.shape as CapsuleShape3D).height = lerpf(1.72, 1.15, agach); forma.position.y = lerpf(0.87, 0.585, agach)
	var v = ANDA * ((1.72 if bebidas.has("ligera") else 1.52) if correr else 1.0) * (1.06 if bebidas.has("ligera") else 1.0) * lerpf(1.0, 0.5, agach) * lerpf(1.0, 0.55, arma.apunta) * (0.86 if m.y > 0.3 else 1.0) * float(arma._d.agil); var b = Basis(Vector3.UP, giro.y); var q = b * Vector3(m.x, 0, m.y) * v; var h = Vector3(velocity.x, 0, velocity.z); h = h.lerp(q, 1 - exp(-dt * ((10.0 if q.length() > 0.1 else 13.0) if is_on_floor() else 2.2))); velocity.x = h.x; velocity.z = h.z
	if is_on_floor():
		if not _suelo: v_caida -= clampf(-_vy, 0, 9) * 0.16; if _vy < -1.5: arma.aterriza(-_vy)
		if not _suelo and _vy < -2.5: Sonido.toca("land", -10)
		if vivo and recien("saltar"):
			if _agacha: _agacha = false
			else: velocity.y = 4.6; arma.salta()
	else: velocity.y -= 13.5 * dt
	_solidos(); _suelo = is_on_floor(); _vy = velocity.y; var ant = global_position; move_and_slide()
	if is_on_floor() and global_position.y > -0.4 and Engine.get_physics_frames() % 20 == 0: _seguro = global_position
	if global_position.y < -2.2: global_position = _seguro; velocity = Vector3.ZERO; reset_physics_interpolation()
	var d = Vector2(global_position.x - ant.x, global_position.z - ant.z).length()
	if is_on_floor():
		var vr = d / maxf(dt, 0.001); an = lerpf(an, clampf(vr / ANDA, 0, 1.5), 1 - exp(-dt * 8))
		if vr > 0.4:   # cadencia de persona: 1,2 pasos por segundo despacio, 1,8 andando, 2,6 corriendo
			var f0 = floorf(fase / PI); fase += PI * dt * clampf(0.75 + vr * 0.29, 1.0, 2.65); dist += d
			if floorf(fase / PI) > f0: arma.paso(an * Ajustes.v.balanceo * (1.0 if correr else 0.62))
			if floorf(fase / PI) > f0 and agach < 0.5: Sonido.toca(Sonido.toma("paso_chapa_", 6) if juego and juego.mapa.chapa(global_position) else Sonido.toma("step_", 8), -10 if correr else -15, 1.0, 0.1); if juego and juego.mapa.moja(global_position): Sonido.toca(Sonido.toma("paso_agua_", 6), -13 if correr else -18, 1.0, 0.1)
	else: an = lerpf(an, 0.0, 1 - exp(-dt * 8))
	if vivo:
		t_herida += dt; if t_herida > 4.0 and salud < tope: salud = minf(tope, salud + 34 * dt)

func _process(dt: float) -> void:
	t += dt; var mir = Vector2.ZERO; var ap = arma.apunta; var s = lerpf(1.0, 0.62 if not arma._d.has("mira") else 0.26, ap)
	if control and bot.is_empty():
		mir = _raton * 0.0021 * Ajustes.v.sens * s; var p = Ajustes.palanca(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		if p != Vector2.ZERO:
			var c = p * pow(p.length(), 0.7); var fr = 1.0
			if Ajustes.v.ayuda_mando and juego and juego.apuntado_a: fr = 0.55
			mir += Vector2(c.x * 3.1, c.y * 2.1) * dt * Ajustes.v.sens_mando * s * fr
	if toque != Vector2.ZERO: mir += toque * 0.0040 * Ajustes.v.sens_toque * s * (0.62 if Ajustes.v.ayuda_toque and juego and juego.apuntado_a else 1.0); toque = Vector2.ZERO
	_raton = Vector2.ZERO
	if bot.has("mira"): mir = bot.mira * dt
	if vivo: giro.y = wrapf(giro.y - mir.x, -PI, PI); giro.x = clampf(giro.x - mir.y * (-1 if Ajustes.v.invertir else 1), -1.5, 1.5)
	if Ajustes.tactil and not Ajustes.mando and Ajustes.v.ayuda_toque and vivo and juego and (ordena("disparar") or ap > 0.1): _iman(dt)
	var rr = retro * minf(1.0, dt * 9.0); retro -= rr; giro.x = clampf(giro.x + rr.x, -1.5, 1.5); giro.y += rr.y
	v_caida += (-caida * 170.0 - v_caida * 19.0) * minf(dt, 0.02); caida += v_caida * minf(dt, 0.02); sacude = maxf(0, sacude - dt * 2.6)
	var g = get_global_transform_interpolated().origin; var vel = Vector2(velocity.x, velocity.z).length(); var bl = Ajustes.v.balanceo * an * (1 - ap * 0.75); var lat = Vector2(velocity.x, velocity.z).dot(Vector2(cos(giro.y), -sin(giro.y))); ladeo = lerpf(ladeo, -lat * 0.0022, 1 - exp(-dt * 7))
	var alto = lerpf(ALTO, 1.02, agach) + caida * 0.35 - cos(fase * 2.0) * lerpf(0.0085, 0.0170, clampf(an * 2.0 - 2.0, 0, 1)) * bl; var rot = Vector3(giro.x + caida * 0.12 + cos(fase * 2.0 - 0.6) * 0.0007 * bl, giro.y, ladeo + sin(fase) * 0.0012 * bl)
	if not vivo: _mt = minf(1, _mt + dt / 0.9); var k = _mt * _mt; alto = lerpf(alto, 0.24, k); rot.z += 1.15 * k; rot.x = lerpf(rot.x, 0.12, k)
	var sc = sacude * sacude * 0.03; rot += Vector3(sin(t * 53), sin(t * 47 + 1), sin(t * 61 + 2)) * sc + arma.cam_rot
	cam.global_transform = Transform3D(Basis.from_euler(rot), g + Vector3(0, alto, 0) + Basis(Vector3.UP, giro.y) * Vector3(sin(fase) * 0.0065 * bl, 0, 0)); cam.fov = lerpf(Ajustes.v.fov, Ajustes.v.fov * float(arma._d.zoom), Arma._s(0, 1, ap)) + 3.0 * Arma._s(0, 1, arma.sprint)
	arma.visible = vivo or _mt < 0.5
	if vivo:
		arma.tira(dt, ordena("disparar"), recien("disparar"))
		if recien("recargar") and not (juego and juego.usa_cerca and Ajustes.mando): arma.recarga()
		if recien("linterna"): arma.foco.visible = not arma.foco.visible; Sonido.toca("dryfire", -14, 1.6)
		if recien("golpe") and arma.culatazo(): Sonido.toca("knife", -7); objetivo_t = 0.11
		if recien("granada") and granadas > 0 and juego and arma.fuera <= 0 and arma.rec < 0 and arma.golpe < 0 and arma._guarda < 0: granadas -= 1; arma.fuera = 0.42; juego.lanza()
		if recien("cambiar"): arma.cambia((arma.cual + 1) % arma.mochila.size())
		elif recien("cambiar_a"): arma.cambia(posmod(arma.cual - 1, arma.mochila.size()))
		for i in 6: if recien("arma_" + str(i + 1)): arma.cambia(i)
		if objetivo_t > 0: objetivo_t -= dt; if objetivo_t <= 0 and juego: juego.culatazo()
	arma.anima(dt, mir, fase, an, Basis(Vector3.UP, giro.y).inverse() * velocity, t, ordena("apuntar"), correr and vel > 3.0, agach)
var _mt := 0.0
## los infectados son sólidos: no se les atraviesa corriendo
func _solidos() -> void:
	var L = juego.get("vivos") if juego else null
	if L == null or not vivo: return
	for z in L:
		if z.est == Infectado.MUERE or z.repta: continue
		var d = global_position - z.global_position; if absf(d.y) > 1.3: continue
		d.y = 0; var l = d.length(); var r = 0.74 * z.gordo; if l > r: continue
		var u = d / l if l > 0.01 else Vector3(sin(t), 0, cos(t)); var h = Vector3(velocity.x, 0, velocity.z); var c = h.dot(u); if c < 0: h -= u * c
		h += u * (r - l) * 9.0; velocity.x = h.x; velocity.z = h.z
## con el dedo cuesta afinar: si el infectado está casi en el centro, la mirada se le va un poco
func _iman(dt: float) -> void:
	var o = cam.global_position; var me = null; var ma = 0.095
	for z in juego.vivos:
		if z.est == Infectado.MUERE: continue
		var p = z.pos_hueso("Spine2"); var d = p - o; var l = d.length(); if l > 32 or l < 0.6: continue
		var a = Vector2(asin(clampf(d.y / l, -1, 1)) - giro.x, wrapf(atan2(-d.x, -d.z) - giro.y, -PI, PI)); if a.length() < ma: ma = a.length(); me = a
	if me != null and not juego.tapado(o, o + Basis.from_euler(Vector3(giro.x + me.x, giro.y + me.y, 0)) * Vector3(0, 0, -1.0)): var k = 1 - exp(-dt * 3.2); giro.y += me.y * k; giro.x += me.x * k * 0.6

func _dispara() -> void:
	Sonido.tiro(arma._d.son); retro += Vector2(randf_range(0.0085, 0.0125), randf_range(-0.0045, 0.0045)) * lerpf(1.0, 0.72, arma.apunta) * (1.25 if arma._seg > 4 else 1.0) * float(arma._d.ret); sacude = minf(0.7, sacude + 0.12 * float(arma._d.ret)); if Ajustes.mando: Input.start_joy_vibration(0, 0.15, 0.32, 0.06)
	if juego: juego.disparo()
func dispersion() -> float: return float(arma._d.disp) * lerpf(0.018 + 0.016 * clampf(Vector2(velocity.x, velocity.z).length() / ANDA, 0, 1.4) + 0.016 * arma.calor + (0.03 if not _suelo else 0.0), 0.0012 + 0.003 * arma.calor, arma.apunta) * lerpf(1.0, 0.75, agach)
func dano(n: float, de: Vector3) -> void:
	if not vivo or caido > 0: return
	salud -= n; t_herida = 0; sacude = 1.0; arma.duele(signf((Basis(Vector3.UP, giro.y).inverse() * (de - global_position)).x)); var l = Basis(Vector3.UP, giro.y).inverse() * (de - global_position); retro += Vector2(-0.03, 0.05 * signf(l.x)); Sonido.toca(["pain1", "pain2"].pick_random(), -8); if Ajustes.mando: Input.start_joy_vibration(0, 0.5, 0.8, 0.25)
	elif Ajustes.tactil: Input.vibrate_handheld(60)
	if salud <= 0 and bebidas.has("segunda") and juego: salud = 1; bebidas.clear(); caido = 3.4; juego.extras.cae()
	elif salud <= 0: salud = 0; vivo = false; muerto.emit()
	herido.emit(de)
