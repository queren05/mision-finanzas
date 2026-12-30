extends Node3D
## Rueda la introducción con el propio juego: godot --path . --write-movie x.avi --fixed-fps 24 --resolution 1280x720 res://escenas/intro.tscn -- intro [prueba]
var juego; var c: Camera3D; var tx: Label; var ne: ColorRect; var t := 0.0; var pl := -1; var fr := FastNoiseLite.new(); var prueba := false; var ini := 0; var fin := 99; var at: CameraAttributesPractical; var hizo := false
## [segundos, mapa, cámara de, a, mira de, a, texto, qué pasa]
const PLANOS := [
	[3.2, "muelle", Vector3(0, 60, 0), Vector3(0, 60, 0), Vector3(0, 90, 0), Vector3(0, 90, 0), "Punta Roja. Noviembre.", "negro"],
	[5.0, "muelle", Vector3(20.5, 9.6, 14.5), Vector3(15.5, 8.4, 13.5), Vector3(-6, 3.0, -6), Vector3(-9, 2.6, -9), "Todo empezó con una caja de marisco.", ""],
	[4.4, "muelle", Vector3(-2.2, 0.55, -13.0), Vector3(-2.6, 0.95, -14.2), Vector3(-3.4, 1.0, -18), Vector3(-3.4, 1.35, -18), "Primero cayeron los que la descargaron.", "espalda"],
	[4.6, "muelle", Vector3(-0.62, 1.52, -12.75), Vector3(-0.30, 1.56, -13.05), Vector3(-0.10, 1.55, -14.0), Vector3(-0.02, 1.57, -14.0), "A los tres días ya no eran personas.", "cara:marinero"],
	[5.0, "muelle", Vector3(-3.4, 0.75, -9.2), Vector3(-3.4, 1.05, -8.4), Vector3(-3.0, 1.7, -20), Vector3(-3.0, 1.8, -20), "Eran otra cosa. Y tenían hambre.", "andan"],
	[4.8, "prision", Vector3(-6, 1.3, 25.0), Vector3(-4.0, 1.5, 22.5), Vector3(4, 3.6, 2), Vector3(2, 5.4, 2), "El único suero quedó encerrado en el Penal del Percebe.", ""],
	[4.8, "prision", Vector3(-1.2, 1.5, 0.2), Vector3(-0.9, 1.6, -2.2), Vector3(0.4, 1.7, -30), Vector3(0.2, 1.6, -30), "Nadie de los que entraron a buscarlo ha vuelto.", "celdas"],
	[1.7, "prision", Vector3(0.30, 1.42, -8.25), Vector3(0.16, 1.50, -8.60), Vector3(0, 1.52, -10), Vector3(0, 1.55, -10), "", "grito:recluso"],
	[1.0, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:escopeta"],
	[1.2, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:tambor"],
	[1.9, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "granada"],
	[2.0, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "bebe"],
	[3.0, "prision", Vector3(-5.05, 1.30, -34.7), Vector3(-4.90, 1.12, -35.5), Vector3(-4.6, 0.85, -37.7), Vector3(-4.6, 0.95, -37.7), "Allí dentro, todo se paga.", "caja"],
	[1.7, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:medusa"],
	[1.3, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "tiros:ametralladora:forja"],
	[1.9, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "recarga"],
	[1.3, "prision", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, "", "encima"],
	[5.4, "prision", Vector3(0, 60, 0), Vector3(0, 60, 0), Vector3(0, 90, 0), Vector3(0, 90, 0), "SHRIMP ZOMBIES", "titulo"],
]
const PRIMERA := ["tiros", "recarga", "encima", "granada", "bebe"]
const SITIO := { 8: -3.0, 9: -21.0, 10: -5.0, 11: -9.0, 13: -21.5, 14: -3.0, 15: -6.0, 16: -12.0 }
func _es1(q: String) -> bool: return q.split(":")[0] in PRIMERA
var _luces := []
func _luz(p: Vector3, col: Color, en: float, r := 5.0) -> void: var o = OmniLight3D.new(); o.position = p; o.light_color = col; o.light_energy = en; o.omni_range = r; o.shadow_enabled = false; add_child(o); _luces.append(o)
## se queda quieto en el sitio, vivo pero sin andar
func _posa(z: Infectado, giro_: float, an := "quieto_1") -> void: z.est = Infectado.TROPIEZA; z._dura = 999; z._t = 0; z._toca(an, 0.0, 0.8); z.rotation.y = giro_; z.vel = Vector3.ZERO
func _ready() -> void:
	seed(4); prueba = "prueba" in OS.get_cmdline_user_args(); juego = load("res://escenas/juego.tscn").instantiate(); add_child(juego); juego.ui.visible = false; Infectado.cine = true; get_viewport().msaa_3d = Viewport.MSAA_4X; get_viewport().scaling_3d_scale = 1.0; get_viewport().mesh_lod_threshold = 0.4; get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; juego.set_process(false); Ajustes.v.balanceo = 0.6
	c = Camera3D.new(); c.fov = 46; c.far = 700; c.near = 0.05; add_child(c); at = CameraAttributesPractical.new(); at.dof_blur_far_transition = 3.0; at.dof_blur_near_transition = 0.3; at.dof_blur_amount = 0.07; c.attributes = at
	var L = CanvasLayer.new(); L.layer = 20; add_child(L); var po = ColorRect.new(); po.set_anchors_preset(Control.PRESET_FULL_RECT); var pm = ShaderMaterial.new(); pm.shader = Shader.new(); pm.shader.code = "shader_type canvas_item;\nuniform sampler2D p : hint_screen_texture, filter_linear;\nfloat h(vec2 q){ return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5); }\nvoid fragment(){ vec2 u = SCREEN_UV; vec2 d = u - 0.5; float r = dot(d, d); vec3 c = vec3(textureLod(p, u + d * r * 0.010, 0.0).r, textureLod(p, u, 0.0).g, textureLod(p, u - d * r * 0.010, 0.0).b); float l = dot(c, vec3(0.3, 0.6, 0.1)); c = mix(c, c * mix(vec3(0.80, 0.98, 1.14), vec3(1.10, 1.0, 0.86), smoothstep(0.05, 0.55, l)), 0.75); c = mix(vec3(l), c, 1.06); c = c * c * (3.0 - 2.0 * c) * 0.35 + c * 0.65; c *= 1.0 - r * 0.95; c += (h(floor(FRAGCOORD.xy / 1.5) + fract(TIME) * 91.0) - 0.5) * 0.045; COLOR = vec4(c, 1.0); }"; po.material = pm; L.add_child(po)
	ne = ColorRect.new(); ne.color = Color.BLACK; ne.set_anchors_preset(Control.PRESET_FULL_RECT); L.add_child(ne)
	for a in [0, 1]: var b = ColorRect.new(); b.color = Color.BLACK; b.set_anchors_preset(Control.PRESET_TOP_WIDE if a == 0 else Control.PRESET_BOTTOM_WIDE); b.offset_top = 0 if a == 0 else -118; b.offset_bottom = 118 if a == 0 else 0; L.add_child(b)
	tx = Label.new(); tx.set_anchors_preset(Control.PRESET_FULL_RECT); tx.offset_bottom = -150; tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tx.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; tx.add_theme_font_override("font", load("res://assets/fuentes/Oswald.ttf")); tx.add_theme_font_size_override("font_size", 44); tx.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); tx.add_theme_constant_override("shadow_outline_size", 8); L.add_child(tx)
	var A = OS.get_cmdline_user_args(); if A.size() > 2: ini = int(A[1]); fin = int(A[2])
	_pon(ini)
func _z(p: Vector3, tipo: String, pie := true) -> Infectado: var z = Infectado.new(); z.juego = juego; z.tipo = tipo; z.vida = 9999; z.de_pie = pie; z.position = p; var q = juego.jugador.global_position - p; z.rumbo = atan2(q.x, q.z); juego.add_child(z); juego.vivos.append(z); return z
func _pon(n: int) -> void:
	seed(40 + n); pl = n; t = 0; if n >= mini(PLANOS.size(), fin): pl = 99; get_tree().quit(); return
	var P = PLANOS[n]; if juego.elegido != P[1] or juego.jugador == null or juego.mapa.cual != P[1]: juego.elegido = P[1]; juego.empieza()
	for z in juego.vivos: z.queue_free()
	for o in _luces: o.queue_free()
	_luces.clear(); hizo = false; at.dof_blur_far_enabled = false; at.dof_blur_near_enabled = false
	juego.vivos.clear(); var J: Jugador = juego.jugador; J.bot = { "x": true }; J.set_physics_process(false); J.set_process(false); J.arma.visible = false; J.salud = 1e9; J.global_position = P[3] * Vector3(1, 0, 1) + (P[3] - P[5]).normalized() * Vector3(3, 0, 3); c.current = true; tx.text = P[6]; tx.modulate.a = 0; tx.add_theme_font_size_override("font_size", 44); tx.offset_bottom = -150; tx.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; c.fov = 46
	if P[7] == "negro": tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; tx.offset_bottom = 0
	if P[7] == "titulo": tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; tx.offset_bottom = 0; tx.add_theme_font_size_override("font_size", 150)
	if P[7] == "espalda":
		_posa(_z(Vector3(-3.6, 0, -18.2), "pescador"), PI + 0.35); _posa(_z(Vector3(-1.9, 0, -19.6), "marinero"), PI - 0.4, "quieto_2"); _posa(_z(Vector3(-5.6, 0, -20.4), "pescador"), PI + 0.1, "quieto_2"); at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 7.0; _luz(Vector3(-3.4, 2.7, -21.5), Color(0.55, 0.78, 1), 5.0, 8); _luz(Vector3(-5.0, 1.8, -15.5), Color(1, 0.65, 0.35), 3.4, 7)
	if P[7].begins_with("cara") or P[7].begins_with("grito"):
		var pz = Vector3(0, 0, -14.0) if P[7].begins_with("cara") else Vector3(0, 0, -10.0); var z = _z(pz, P[7].split(":")[1]); _posa(z, atan2(P[2].x - pz.x, P[2].z - pz.z) * 0.5, "quieto_1"); z.scale = Vector3.ONE; c.fov = 40; at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 1.7; at.dof_blur_far_transition = 2.2; _luz(pz + Vector3(1.0, 1.75, 1.3), Color(1, 0.80, 0.60), 3.0, 4); _luz(pz + Vector3(-0.9, 1.3, 1.2), Color(0.6, 0.8, 1), 1.6, 4); _luz(pz + Vector3(-1.2, 2.0, -0.9), Color(0.4, 0.68, 1), 5.0, 4); J.global_position = P[3] * Vector3(1, 0, 1) + Vector3(0, 0, 1.2)
	if P[7] == "andan":
		for k in 8: _z(Vector3([-6.2, -4.8, -3.2, -1.7, -0.4, -4.0, -2.4, -3.1][k], 0, [-16.2, -14.6, -15.6, -14.2, -16.4, -18.4, -18.0, -17.2][k]), ["pescador", "marinero", "corredor", "marinero", "pescador", "corredor", "marinero", "bruto"][k])
		for z in juego.vivos: z.grito = true; if z.tipo == "corredor": z.paso_an = "anda_5"; z._toca("anda_5", 0.0, 1.0)
		_luz(Vector3(-3.0, 3.2, -21.0), Color(0.5, 0.75, 1), 7.0, 12); _luz(Vector3(0.5, 2.6, -9.5), Color(1, 0.78, 0.55), 6.0, 11); _luz(Vector3(-6.5, 1.6, -10.5), Color(1, 0.55, 0.3), 3.0, 9); J.global_position = Vector3(-3.2, 0, -4.5)
	if P[7] == "celdas":
		for q in [[-3.8, -4.4], [3.9, -8.4], [-3.6, -13.2], [1.2, -20.0], [-1.6, -22.5], [3.0, -24.6]]: var z = _z(Vector3(q[0], 0, q[1]), ["recluso", "recluso", "recluso", "marinero", "bruto", "recluso"][juego.vivos.size()]); z.grito = true
		J.global_position = Vector3(0, 0, 0.6); _luz(Vector3(0.6, 2.4, -1.5), Color(1, 0.8, 0.6), 1.2, 9)   # el pabellón ya tiene su propia luz
	juego.mapa.pon_ultra(true)
	if P[7] == "caja": juego.puntos = 99999; J.global_position = Vector3(4, 0, -30); juego.extras.cual_caja = 2; _luz(Vector3(-2.6, 2.6, -35.4), Color(1, 0.75, 0.5), 2.0, 6)
	if _es1(P[7]):
		var q = P[7].split(":")[0]; J.global_position = Vector3(0, 0.02, SITIO[n]); J.giro = Vector2(-0.02, 0); J.set_process(true); J.set_physics_process(true); J.reset_physics_interpolation(); J.cam.current = true; J.arma.visible = true
		var nue = Arma.nueva(P[7].split(":")[1] if q == "tiros" else { "granada": "asalto", "bebe": "buey", "recarga": "cachalote" }.get(q, "sg4")); nue.vista = true; J.arma.mochila = [nue]; J.arma.cual = 0; J.arma._monta(); J.arma.sacar = 0; J.arma._cad = 0.18; if P[7].ends_with(":forja"): J.arma.forja(0)
		if q == "bebe": J.arma.bebe(Extras.BEBIDAS.blindado[2])
		if q == "granada": var g = Granada.new(); g.juego = juego; g._t = 1.35; g.position = J.global_position + Vector3(-0.15, 1.6, -0.6); g.linear_velocity = Vector3(0.3, 2.0, -8.5); juego.mapa.add_child(g)
		if q == "recarga": J.arma.cargador = 0; J.arma.recarga()
		var L = { "tiros": [[-1.1, -3.6, "recluso"], [0.5, -4.4, "marinero"], [1.7, -3.4, "recluso"], [-0.2, -6.0, "pescador"], [1.0, -7.0, "corredor"]], "recarga": [[-1.2, -6.4, "recluso"], [0.4, -7.6, "recluso"], [1.4, -5.6, "marinero"], [-0.4, -9.4, "bruto"]], "bebe": [[-1.6, -7.4, "recluso"], [0.9, -8.6, "pescador"], [2.0, -7.0, "marinero"]], "granada": [[-1.1, -6.4, "recluso"], [0.5, -7.0, "marinero"], [1.6, -6.2, "recluso"], [-0.3, -8.2, "pescador"], [1.0, -8.8, "corredor"]], "encima": [[0.0, -2.1, "bruto"], [-1.2, -2.6, "recluso"], [1.3, -2.8, "recluso"]] }[q]
		for e in L: var z = _z(J.global_position + Vector3(e[0], 0, e[1]), e[2]); z.vida = 60 if q in ["tiros", "granada"] else 9999; z.grito = true
func _process(dt: float) -> void:
	if pl >= PLANOS.size(): return
	var P = PLANOS[pl]; t += dt; var k = t / P[0]; var e = lerpf(k, smoothstep(0.0, 1.0, k), 0.6); var h = Vector3(fr.get_noise_2d(t * 38, pl * 9), fr.get_noise_2d(t * 34, 50 + pl), 0)
	if P[7].begins_with("grito") and not hizo and t > 0.35: hizo = true; var z = juego.vivos[0]; z.est = Infectado.GRITA; z._t = 0; z._toca("grita_1", 0.2, 1.1)
	if P[7] == "caja" and not hizo and t > 0.25: hizo = true; juego.extras.hace({ "que": "caja", "i": 2 })
	if P[7].begins_with("cara") and not hizo and t > 2.4: hizo = true; juego.vivos[0]._gim = 1.1; juego.vivos[0]._esp_ya()
	if not _es1(P[7]): c.position = (P[2] as Vector3).lerp(P[3], e) + h * 0.05; c.look_at((P[4] as Vector3).lerp(P[5], e) + h * 0.35, Vector3.UP if P[7] != "negro" and P[7] != "titulo" else Vector3.RIGHT)
	var corto = P[0] < 2; ne.color.a = 1.0 if P[7] in ["negro", "titulo"] else 0.0 if corto else 1.0 - clampf(minf(t / 0.5, (P[0] - t) / 0.35), 0, 1); tx.modulate.a = clampf(minf((t - 0.5) / 0.6, (P[0] - 0.3 - t) / 0.4), 0, 1) if P[7] != "titulo" else clampf((t - 0.25) / 0.05, 0, 1) * clampf((P[0] - t) / 0.9, 0, 1)
	if P[7] == "titulo": tx.add_theme_font_size_override("font_size", 150 + int(t * 3))
	for z in juego.vivos.duplicate(): z.actualiza(dt)
	if P[7].begins_with("tiros"): juego.jugador.bot = { "disparar": true, "disparar!": t < 0.3, "mueve": Vector2(0, 0.25) }
	elif P[7] in ["recarga", "bebe", "granada"]: juego.jugador.bot = { "mueve": Vector2(0, 0.45) }
	if prueba and absf(k - 0.62) < dt / P[0] * 0.5001: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/claude-1000/s/525248042788/scratchpad/arma/int_%02d.jpg" % pl)
	if prueba: RenderingServer.render_loop_enabled = absf(k - 0.62) < 1.6 * dt / P[0]
	if t >= P[0]: _pon(pl + 1)
