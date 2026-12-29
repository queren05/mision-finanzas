extends Node3D
## Rueda la introducción con el propio juego: godot --path . --write-movie x.avi --fixed-fps 24 --resolution 1280x720 res://escenas/intro.tscn -- intro [prueba]
var juego; var c: Camera3D; var tx: Label; var ne: ColorRect; var t := 0.0; var pl := -1; var fr := FastNoiseLite.new(); var prueba := false; var ini := 0; var fin := 99
## [segundos, mapa, cámara de, a, mira de, a, texto, qué pasa]
const PLANOS := [
	[3.2, "muelle", Vector3(0, 60, 0), Vector3(0, 60, 0), Vector3(0, 90, 0), Vector3(0, 90, 0), "Punta Roja. Noviembre.", "negro"],
	[5.0, "muelle", Vector3(20.5, 9.6, 14.5), Vector3(15.5, 8.4, 13.5), Vector3(-6, 3.0, -6), Vector3(-9, 2.6, -9), "Todo empezó con una caja de marisco.", ""],
	[4.4, "muelle", Vector3(-3.0, 1.7, -20.8), Vector3(-3.2, 1.35, -22.6), Vector3(-6, 0.9, -34), Vector3(-7, 0.7, -34), "Primero cayeron los que la descargaron.", ""],
	[4.6, "muelle", Vector3(1.0, 0.42, -11.9), Vector3(1.25, 0.50, -12.5), Vector3(2.5, 0.35, -15), Vector3(2.5, 0.95, -15), "A los tres días ya no eran personas.", "sale"],
	[5.0, "muelle", Vector3(-3.4, 1.05, -9.6), Vector3(-3.4, 1.25, -8.6), Vector3(-3.0, 1.9, -20), Vector3(-3.0, 1.7, -20), "Eran otra cosa. Y tenían hambre.", "andan"],
	[4.8, "prision", Vector3(-6, 1.3, 25.0), Vector3(-4.0, 1.5, 22.5), Vector3(4, 3.6, 2), Vector3(2, 5.4, 2), "El único suero quedó encerrado en el Penal del Percebe.", ""],
	[4.8, "prision", Vector3(-1.2, 1.7, 0.2), Vector3(-0.9, 1.7, -2.6), Vector3(0.4, 1.9, -30), Vector3(0.2, 1.7, -30), "Nadie de los que entraron a buscarlo ha vuelto.", "celdas"],
	[1.0, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:escopeta"],
	[1.0, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:ametralladora"],
	[1.0, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:subfusil"],
	[1.2, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "encima"],
	[5.2, "prision", Vector3(0, 60, 0), Vector3(0, 60, 0), Vector3(0, 90, 0), Vector3(0, 90, 0), "SHRIMP ZOMBIES", "titulo"],
]
func _ready() -> void:
	seed(4); prueba = "prueba" in OS.get_cmdline_user_args(); juego = load("res://escenas/juego.tscn").instantiate(); add_child(juego); juego.ui.visible = false; juego.set_process(false); Ajustes.v.balanceo = 0.6
	c = Camera3D.new(); c.fov = 46; c.far = 700; c.near = 0.05; add_child(c); var L = CanvasLayer.new(); L.layer = 20; add_child(L); ne = ColorRect.new(); ne.color = Color.BLACK; ne.set_anchors_preset(Control.PRESET_FULL_RECT); L.add_child(ne)
	for a in [0, 1]: var b = ColorRect.new(); b.color = Color.BLACK; b.set_anchors_preset(Control.PRESET_TOP_WIDE if a == 0 else Control.PRESET_BOTTOM_WIDE); b.offset_top = 0 if a == 0 else -118; b.offset_bottom = 118 if a == 0 else 0; L.add_child(b)
	tx = Label.new(); tx.set_anchors_preset(Control.PRESET_FULL_RECT); tx.offset_bottom = -150; tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tx.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; tx.add_theme_font_override("font", load("res://assets/fuentes/Oswald.ttf")); tx.add_theme_font_size_override("font_size", 44); tx.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); tx.add_theme_constant_override("shadow_outline_size", 8); L.add_child(tx)
	var A = OS.get_cmdline_user_args(); if A.size() > 2: ini = int(A[1]); fin = int(A[2])
	_pon(ini)
func _z(p: Vector3, tipo: String, pie := true) -> Infectado: var z = Infectado.new(); z.juego = juego; z.tipo = tipo; z.vida = 9999; z.de_pie = pie; z.position = p; var q = juego.jugador.global_position - p; z.rumbo = atan2(q.x, q.z); juego.add_child(z); juego.vivos.append(z); return z
func _pon(n: int) -> void:
	pl = n; t = 0; if n >= mini(PLANOS.size(), fin): pl = 99; get_tree().quit(); return
	var P = PLANOS[n]; if juego.elegido != P[1] or juego.jugador == null or juego.mapa.cual != P[1]: juego.elegido = P[1]; juego.empieza()
	for z in juego.vivos: z.queue_free()
	juego.vivos.clear(); var J: Jugador = juego.jugador; J.bot = { "x": true }; J.set_physics_process(false); J.set_process(false); J.arma.visible = false; J.salud = 1e9; J.global_position = P[3] * Vector3(1, 0, 1) + (P[3] - P[5]).normalized() * Vector3(3, 0, 3); c.current = true; tx.text = P[6]; tx.modulate.a = 0; tx.add_theme_font_size_override("font_size", 44); tx.offset_bottom = -150; tx.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; c.fov = 46
	if P[7] == "negro": tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; tx.offset_bottom = 0
	if P[7] == "titulo": tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; tx.offset_bottom = 0; tx.add_theme_font_size_override("font_size", 150)
	if P[7] == "sale": _z(Vector3(2.5, 0, -15), "pescador", false)
	if P[7] == "andan": for k in 7: _z(Vector3([-6.2, -4.8, -3.2, -1.7, -0.4, -4.0, -2.4][k], 0, [-16.2, -14.6, -15.6, -14.2, -16.4, -18.4, -18.0][k]), ["pescador", "marinero", "corredor"][k % 3]).paso_an = "anda_borracho" if k % 2 else "anda_torcido"
	if P[7] == "celdas":
		for q in [[-3.8, -4.4], [3.9, -8.4], [-3.6, -13.2], [1.2, -20.0], [-1.6, -22.5], [3.0, -24.6]]: var z = _z(Vector3(q[0], 0, q[1]), ["marinero", "pescador"].pick_random()); z.paso_an = ["anda_torcido", "anda_borracho", "anda_brazos"].pick_random()
		J.global_position = Vector3(0, 0, 0.6)
	if P[7].begins_with("tiros") or P[7] == "encima":
		J.global_position = Vector3(0, 0.02, [-3.0, -21.0, -14.0, -4.0][n - 7]); J.giro = Vector2(-0.02, 0); J.set_process(true); J.set_physics_process(true); J.reset_physics_interpolation(); J.cam.current = true; J.arma.visible = true
		if P[7] != "encima": J.arma.mochila = [Arma.nueva(P[7].split(":")[1])]; J.arma._monta(); J.arma.sacar = 0; J.arma._cad = 0.18
		for k in (4 if P[7] != "encima" else 3): var z = _z(J.global_position + Vector3([-1.1, 0.5, 1.7, -0.2][k], 0, [-3.6, -4.4, -3.4, -6.0][k] * (1.0 if P[7] != "encima" else 0.36)), ["pescador", "marinero", "corredor"][k % 3]); z.vida = 60 if P[7] != "encima" else 9999
func _process(dt: float) -> void:
	if pl >= PLANOS.size(): return
	var P = PLANOS[pl]; t += dt; var k = t / P[0]; var e = lerpf(k, smoothstep(0.0, 1.0, k), 0.6); var h = Vector3(fr.get_noise_2d(t * 38, pl * 9), fr.get_noise_2d(t * 34, 50 + pl), 0)
	if not (P[7].begins_with("tiros") or P[7] == "encima"): c.position = (P[2] as Vector3).lerp(P[3], e) + h * 0.05; c.look_at((P[4] as Vector3).lerp(P[5], e) + h * 0.35, Vector3.UP if P[7] != "negro" and P[7] != "titulo" else Vector3.RIGHT)
	var corto = P[0] < 2; ne.color.a = 1.0 if P[7] in ["negro", "titulo"] else 0.0 if corto else 1.0 - clampf(minf(t / 0.5, (P[0] - t) / 0.35), 0, 1); tx.modulate.a = clampf(minf((t - 0.5) / 0.6, (P[0] - 0.3 - t) / 0.4), 0, 1) if P[7] != "titulo" else clampf((t - 0.25) / 0.05, 0, 1) * clampf((P[0] - t) / 0.9, 0, 1)
	if P[7] == "titulo": tx.add_theme_font_size_override("font_size", 150 + int(t * 3))
	for z in juego.vivos.duplicate(): z.actualiza(dt)
	if P[7].begins_with("tiros"): juego.jugador.bot = { "disparar": true, "disparar!": t < 0.3, "mueve": Vector2(0, 0.25) }
	if prueba and absf(k - 0.62) < dt / P[0] * 0.5001: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-1000/s/525248042788/scratchpad/arma/int_%02d.jpg" % pl)
	if prueba: RenderingServer.render_loop_enabled = absf(k - 0.62) < 0.06 or t < 0.1
	if t >= P[0]: _pon(pl + 1)
