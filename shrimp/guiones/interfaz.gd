extends CanvasLayer
## Interfaz de ordenador: texto, aire y casi nada en pantalla. Lo que no hace falta, se apaga solo.
const ROJO := Color(0.90, 0.17, 0.11)
const TXT := Color(0.93, 0.94, 0.95)
var juego
var f_n: FontVariation; var f_f: FontVariation; var f_l: FontVariation
var raiz: Control
var hoja: Control            # pantalla de menús
var hud: Control
var en_fin := false
var velo: ColorRect
var _amm: Label; var _res: Label; var _pts: Label; var _ole: Label; var _uso: Label
var _nom: Label; var _obj: Label; var visor: ColorRect; var _t_nom := 0.0; var _t_obj := 0.0; var _ult := ""
var _t_amm := 0.0; var _t_pts := 0.0; var _t_ole := 0.0; var _p_v := 0.0
var _hit := 0.0; var _hit_m := false; var _hit_c := false
var _dir: Array = []
var mira: Control
var dano: ColorRect
var gotas: ColorRect
var _vol: Callable
var tac: Control             # mandos de pantalla
var _uso_t := ""; var _uso_si := false
var M := false              # interfaz de móvil: grande y con cuerpo
var _mg := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; layer = 5; M = Ajustes.tactil; var o = load("res://assets/fuentes/Oswald.ttf")
	f_l = _f(o, 300, 0); f_n = _f(o, 400, 1); f_f = _f(o, 600, 1)
	raiz = Control.new(); raiz.set_anchors_preset(Control.PRESET_FULL_RECT); raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(raiz)
	gotas = _capa("shader_type canvas_item;\nuniform sampler2D pant : hint_screen_texture, filter_linear;\nuniform float f = 0.0;\nfloat h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }\nvoid fragment(){ vec2 a = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0); vec2 o = vec2(0.0); for (int k = 0; k < 2; k++) { vec2 p = SCREEN_UV * a * (k == 0 ? 7.0 : 12.0) + float(k) * 3.7; vec2 c = floor(p); float r = h(c); float t = TIME * 0.18 + r * 9.0; float e = floor(t); float v = fract(t); float hay = step(0.90, h(c + e * 1.7)); vec2 q = fract(p) - vec2(0.3 + 0.4 * h(c + e), 0.35 + 0.4 * h(c + e + 5.0) + v * v * 0.25); float d = length(q * vec2(1.0, 0.8)); float ra = 0.085 + 0.05 * r; o += q * smoothstep(ra, ra * 0.4, d) * hay * (1.0 - v) * 0.9; } vec2 u = SCREEN_UV + o * f / a * 0.35; COLOR = vec4(textureLod(pant, u, 0.0).rgb * (1.0 + clamp(-o.y * 1.6, 0.0, 0.12) * f), step(0.0004, length(o) * f)); }")
	dano = _capa("shader_type canvas_item;\nuniform float f = 0.0;\nuniform float pul = 0.0;\nvoid fragment(){ vec2 u = UV * 2.0 - 1.0; float r = dot(u * vec2(0.82, 0.95), u * vec2(0.82, 0.95)); float v = smoothstep(0.35, 1.75, r); float s = smoothstep(1.15 - 0.75 * f, 1.9 - 0.7 * f, r + 0.06 * sin(u.x * 9.0) * sin(u.y * 7.0)) * f * (0.75 + 0.25 * pul); COLOR = vec4(mix(vec3(0.0), vec3(0.34, 0.012, 0.008), step(0.01, s) * s), clamp(v * 0.42 + s * 0.85, 0.0, 0.95)); }")
	visor = _capa("shader_type canvas_item;\nuniform float a = 0.0;\nvoid fragment(){ vec2 r = 1.0 / SCREEN_PIXEL_SIZE; vec2 p = (UV - 0.5) * vec2(r.x / r.y, 1.0); float d = length(p); float px = 1.0 / r.y; float neg = smoothstep(0.440, 0.452, d); float som = smoothstep(0.30, 0.45, d) * 0.55; float hil = 0.0; vec2 q = abs(p); hil = max(hil, step(q.y, px * 0.8) * step(0.006, q.x)); hil = max(hil, step(q.x, px * 0.8) * step(0.006, q.y)); hil = max(hil, step(q.y, 0.0028) * step(0.15, q.x)); hil = max(hil, step(q.x, 0.0028) * step(0.15, q.y)); for (int i = 1; i < 6; i++) { float k = float(i) * 0.025; hil = max(hil, step(abs(q.x - k), px * 0.7) * step(q.y, 0.004)); hil = max(hil, step(abs(p.y - k), px * 0.7) * step(q.x, 0.004)); } float cen = smoothstep(0.0028, 0.0016, d); vec3 c = mix(vec3(0.0), vec3(1.0, 0.12, 0.06), cen); COLOR = vec4(c, max(max(neg, som), max(hil * 0.92 * (1.0 - neg), cen)) * a); }"); visor.visible = false
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(hud)
	mira = Control.new(); mira.set_anchors_preset(Control.PRESET_FULL_RECT); mira.mouse_filter = Control.MOUSE_FILTER_IGNORE; mira.draw.connect(_mira); hud.add_child(mira)
	_amm = _texto(hud, "30", 58, f_n, Control.PRESET_BOTTOM_RIGHT, Rect2(-250, -122, 130, 70), HORIZONTAL_ALIGNMENT_RIGHT); _res = _texto(hud, "210", 24, f_l, Control.PRESET_BOTTOM_RIGHT, Rect2(-110, -88, 60, 32), HORIZONTAL_ALIGNMENT_LEFT)
	_pts = _texto(hud, "0", 30, f_n, Control.PRESET_BOTTOM_LEFT, Rect2(64, -96, 300, 40), HORIZONTAL_ALIGNMENT_LEFT); _ole = _texto(hud, "", 40, f_l, Control.PRESET_CENTER_TOP, Rect2(-300, 150, 600, 60), HORIZONTAL_ALIGNMENT_CENTER); _uso = _texto(hud, "", 24, f_n, Control.PRESET_CENTER, Rect2(-300, 130, 600, 34), HORIZONTAL_ALIGNMENT_CENTER)
	_nom = _texto(hud, "", 24, f_l, Control.PRESET_BOTTOM_RIGHT, Rect2(-460, -160, 410, 34), HORIZONTAL_ALIGNMENT_RIGHT); _obj = _texto(hud, "", 25, f_n, Control.PRESET_TOP_LEFT, Rect2(64, 54, 900, 36), HORIZONTAL_ALIGNMENT_LEFT)
	if M:
		tac = load("res://guiones/tactil.gd").new(); tac.juego = juego; tac.ui = self; tac.f_n = f_n; tac.f_f = f_f; tac.f_l = f_l; hud.add_child(tac); _mg = tac._in.x
		if _obj: _obj.offset_left = _mg + 24; _obj.offset_top = 176; _obj.offset_bottom = 216
	velo = ColorRect.new(); velo.color = Color(0, 0, 0, 1); velo.set_anchors_preset(Control.PRESET_FULL_RECT); velo.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(velo)
	Ajustes.dispositivo.connect(func(m): if hoja and m and get_viewport().gui_get_focus_owner() == null: _primero(hoja)); menu()

func _f(o: Font, p: int, e: int) -> FontVariation: var v = FontVariation.new(); v.base_font = o; v.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): p }; v.spacing_glyph = e; return v
func _capa(c: String) -> ColorRect: var r = ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m = ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = c; r.material = m; raiz.add_child(r); return r
func _texto(p: Control, s: String, t: int, f: Font, an: int, r: Rect2, al: int) -> Label:
	var l = Label.new(); l.text = s; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", t); l.add_theme_color_override("font_color", TXT); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55)); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 5); l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(l); l.set_anchors_preset(an); l.offset_left = r.position.x; l.offset_top = r.position.y; l.offset_right = r.end.x; l.offset_bottom = r.end.y; return l

# ---------------------------------------------------------------- menús
func _limpia() -> void: if hoja: hoja.queue_free(); hoja = null
func _hoja(oscuro: float) -> VBoxContainer:
	_limpia(); hoja = Control.new(); hoja.set_anchors_preset(Control.PRESET_FULL_RECT); raiz.add_child(hoja); var g = GradientTexture2D.new(); var c = Gradient.new(); c.set_color(0, Color(0.008, 0.012, 0.018, minf(1, oscuro + 0.45))); c.set_color(1, Color(0.008, 0.012, 0.018, oscuro)); c.set_offset(1, 0.62); g.gradient = c; g.fill_to = Vector2(1, 0); var t = TextureRect.new(); t.texture = g; t.stretch_mode = TextureRect.STRETCH_SCALE; t.set_anchors_preset(Control.PRESET_FULL_RECT); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; hoja.add_child(t)
	var v = VBoxContainer.new(); v.add_theme_constant_override("separation", 6); hoja.add_child(v); v.set_anchors_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 132 if not M else _mg + 90; v.offset_right = 900 if not M else 1500; v.offset_top = 90 if not M else 30; v.offset_bottom = -96 if not M else -44; if M: v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_END; return v
func _primero(n: Node) -> void:
	for c in n.find_children("*", "Control", true, false): if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree(): c.grab_focus.call_deferred(); return
func _boton(p: Control, s: String, f: Callable, t := 38) -> Button:
	var b = Button.new(); b.text = s; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.focus_mode = Control.FOCUS_ALL; b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.add_theme_font_override("font", f_n); b.add_theme_font_size_override("font_size", t)
	for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]: var e = StyleBoxEmpty.new(); e.content_margin_left = 0; e.content_margin_right = 30; e.content_margin_top = 2; e.content_margin_bottom = 2; b.add_theme_stylebox_override(k, e)
	if M:
		b.custom_minimum_size = Vector2(560, 108); b.add_theme_font_size_override("font_size", 46); b.add_theme_font_override("font", f_f)
		for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]: var e = StyleBoxTexture.new(); e.texture = tac._tx["placa_on" if k in ["pressed", "hover_pressed"] else "placa"]; e.set_texture_margin_all(28); e.content_margin_left = 52; e.content_margin_right = 40; b.add_theme_stylebox_override(k, e)
	b.add_theme_color_override("font_color", Color(TXT, 0.58 if not M else 0.92)); for k in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Color.WHITE)
	var m = ColorRect.new(); m.color = ROJO; m.visible = not M; m.position = Vector2(-24, 0); m.size = Vector2(3, 0); m.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(m)
	b.focus_entered.connect(func(): var h = b.size.y * 0.52; m.position.y = b.size.y * 0.27; create_tween().tween_property(m, "size:y", h, 0.09).from(0.0); Sonido.toca("dryfire", -26, 2.2, 0)); b.focus_exited.connect(func(): m.size.y = 0); b.mouse_entered.connect(func(): b.grab_focus()); b.pressed.connect(func(): Sonido.toca("load1", -26, 1.5, 0); f.call()); p.add_child(b); return b
func _hueco(p: Control, h: int) -> void: var c = Control.new(); c.custom_minimum_size.y = h; p.add_child(c)
func _titulo(p: Control, s: String, t: int, col := Color.WHITE) -> Label: var l = Label.new(); l.text = s; l.add_theme_font_override("font", f_f); l.add_theme_font_size_override("font_size", t); l.add_theme_color_override("font_color", col); p.add_child(l); return l

func menu() -> void:
	en_fin = false; hud.visible = false; dano.material.set_shader_parameter("f", 0.0); gotas.material.set_shader_parameter("f", 0.0); var v = _hoja(0.0); var t = _titulo(v, "SHRIMP ZOMBIES", 84); t.add_theme_font_override("font", f_f); var m = _titulo(v, LUGAR[juego.mapa.cual], 26, Color(TXT, 0.6)); m.add_theme_font_override("font", f_l); _hueco(v, 44)
	_boton(v, "Jugar", mapas); _boton(v, "Ajustes", func(): ajustes(menu)); _boton(v, "Créditos", creditos); if not M: _boton(v, "Salir", func(): get_tree().quit())
	if Ajustes.v.record > 0: _texto(hoja, "Récord  %d" % Ajustes.v.record, 22, f_l, Control.PRESET_BOTTOM_RIGHT, Rect2(-420, -128, 320, 34), HORIZONTAL_ALIGNMENT_RIGHT)
	_primero(hoja)
const LUGAR := { "muelle": "Muelle 17", "prision": "Penal del Percebe" }
const QUE := { "muelle": "Aguanta todas las oleadas que puedas", "prision": "Entra, coge el suero y sal con vida" }
func mapas() -> void:
	var v = _hoja(0.0); _vol = menu; _titulo(v, "Dónde", 56); _hueco(v, 20)
	if M: _cartas(v); _hueco(v, 14); _boton(v, "Volver", menu); return
	for k in LUGAR:
		if not ResourceLoader.exists("res://assets/mapa/" + k + ".glb"): continue
		_boton(v, LUGAR[k], func(): juego.elegido = k; _jugar(), 40); var l = _titulo(v, QUE[k], 22, Color(TXT, 0.5)); l.add_theme_font_override("font", f_l); _hueco(v, 14)
	_hueco(v, 14); _boton(v, "Volver", menu); _primero(hoja)
## En el móvil los sitios se eligen por la foto
func _cartas(v: Control) -> void:
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 34); v.add_child(h)
	for k in LUGAR:
		if not ResourceLoader.exists("res://assets/mapa/" + k + ".glb"): continue
		var b = _boton(h, "", func(): juego.elegido = k; _jugar()); b.custom_minimum_size = Vector2(760, 560); var t = TextureRect.new(); t.texture = load("res://assets/ui/movil/mapa_" + k + ".jpg"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.position = Vector2(26, 26); t.size = Vector2(708, 398); t.clip_contents = true; b.add_child(t)
		_texto(b, LUGAR[k], 46, f_f, Control.PRESET_TOP_LEFT, Rect2(40, 428, 680, 60), HORIZONTAL_ALIGNMENT_LEFT); _texto(b, QUE[k], 27, f_l, Control.PRESET_TOP_LEFT, Rect2(40, 488, 680, 40), HORIZONTAL_ALIGNMENT_LEFT).modulate.a = 0.75
func _jugar() -> void: velo.color.a = 0; var t = create_tween(); t.tween_property(velo, "color:a", 1.0, 0.45); t.tween_callback(_carga)
func _carga() -> void:
	if juego.elegido != juego.mapa.cual:
		_limpia(); var l = _texto(raiz, LUGAR[juego.elegido], 44, f_l, Control.PRESET_BOTTOM_LEFT, Rect2(132, -190, 900, 60), HORIZONTAL_ALIGNMENT_LEFT); var c = _texto(raiz, "Cargando", 22, f_l, Control.PRESET_BOTTOM_LEFT, Rect2(134, -132, 400, 34), HORIZONTAL_ALIGNMENT_LEFT); c.modulate.a = 0.6; await juego.prepara(juego.elegido); juego.empieza(); await get_tree().process_frame; l.queue_free(); c.queue_free()
	else: juego.empieza()
	create_tween().tween_property(velo, "color:a", 0.0, 0.9)
func funde_menu(a: float) -> void: if hoja and juego.est == 0 and _fm: velo.color.a = 1.0 - a
var _fm := true
func partida() -> void: _limpia(); bebidas.call_deferred(); _ult = ""; _t_obj = 0; _obj.text = ""; visor.visible = false; _fm = true; en_fin = false; hud.visible = true; _p_v = 0; _dir.clear(); _t_ole = 0; _ole.text = ""; velo.color.a = 1
func pausa() -> void:
	hud.visible = false; var v = _hoja(0.35); _titulo(v, "Pausa", 56); visor.visible = false
	if juego.objetivo() != "": var o = _titulo(v, juego.objetivo(), 25, Color(TXT, 0.7)); o.add_theme_font_override("font", f_l)
	_hueco(v, 26); _boton(v, "Seguir", func(): juego.pausa(false)); _boton(v, "Ajustes", func(): ajustes(pausa)); _boton(v, "Volver al menú", func(): juego.menu()); _primero(hoja)
func _apaga() -> void: visor.visible = false
func sigue() -> void: _limpia(); hud.visible = true
func fin() -> void:
	en_fin = true; hud.visible = false; var v = _hoja(0.45); visor.visible = false; _titulo(v, "Has salido con el suero" if juego.ha_salido else "Has caído", 72); _hueco(v, 10); var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 56); g.add_theme_constant_override("v_separation", 2); v.add_child(g)
	for q in [["Oleada", str(juego.oleada)], ["Puntos", str(juego.puntos)], ["Bajas", str(juego.bajas)], ["A la cabeza", str(juego.cabezas)], ["Puntería", "%d %%" % roundi(100.0 * juego.dados / maxi(1, juego.tiros))]]:
		for i in 2: var l = Label.new(); l.text = q[i]; l.add_theme_font_override("font", [f_l, f_n][i]); l.add_theme_font_size_override("font_size", 28); l.add_theme_color_override("font_color", Color(TXT, [0.6, 1.0][i])); g.add_child(l)
	_hueco(v, 34); _boton(v, "Otra vez", _jugar); _boton(v, "Menú", func(): juego.menu()); _primero(hoja)
func creditos() -> void:
	var v = _hoja(0.6); _titulo(v, "Créditos", 56); _hueco(v, 14); var l = Label.new(); l.text = FileAccess.get_file_as_string("res://assets/creditos.txt"); l.add_theme_font_override("font", f_l); l.add_theme_font_size_override("font_size", 20); l.add_theme_color_override("font_color", Color(TXT, 0.8)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 1100; v.add_child(l); _hueco(v, 26); _boton(v, "Volver", menu); _vol = menu; _primero(hoja)

func ajustes(vuelve: Callable) -> void:
	var v = _hoja(0.45); _vol = vuelve; _titulo(v, "Ajustes", 56); _hueco(v, 18); var A = Ajustes.v
	if M:
		_barra(v, "Sensibilidad al mirar", "sens_toque", 0.3, 2.5, 0.05, "%.2f"); _barra(v, "Campo de visión", "fov", 60, 100, 1, "%d°"); _barra(v, "Balanceo al andar", "balanceo", 0, 1.5, 0.1, "", 100); _barra(v, "Volumen", "volumen", 0, 1, 0.05, "", 100)
		_elige(v, "Calidad", "calidad", [[0, "Rendimiento"], [1, "Equilibrada"], [2, "Alta"]]); _elige(v, "Imágenes por segundo", "fps", [[30, "30"], [60, "60"], [120, "120"]]); _elige(v, "Invertir vertical", "invertir", [[false, "No"], [true, "Sí"]]); _elige(v, "Ayuda al apuntar", "ayuda_toque", [[true, "Sí"], [false, "No"]]); _hueco(v, 8); _boton(v, "Volver", vuelve); return
	_barra(v, "Sensibilidad del ratón", "sens", 0.2, 3.0, 0.05, "%.2f"); _barra(v, "Sensibilidad del mando", "sens_mando", 0.3, 2.5, 0.05, "%.2f"); _barra(v, "Campo de visión", "fov", 60, 100, 1, "%d°"); _barra(v, "Balanceo al andar", "balanceo", 0, 1.5, 0.1, "", 100); _barra(v, "Volumen", "volumen", 0, 1, 0.05, "", 100)
	_elige(v, "Calidad", "calidad", [[0, "Rendimiento"], [1, "Equilibrada"], [2, "Alta"], [3, "Ultra"]]); _elige(v, "Límite de imágenes", "fps", [[0, "Sin límite"], [30, "30"], [60, "60"], [120, "120"], [144, "144"]]); _elige(v, "Sincronización vertical", "vsync", [[true, "Sí"], [false, "No"]]); _elige(v, "Pantalla completa", "completa", [[true, "Sí"], [false, "No"]]); _elige(v, "Invertir vertical", "invertir", [[false, "No"], [true, "Sí"]]); _elige(v, "Ayuda al apuntar con mando", "ayuda_mando", [[true, "Sí"], [false, "No"]])
	_hueco(v, 26); _boton(v, "Volver", vuelve); _primero(hoja)
func _fila(p: Control, s: String) -> Array:
	var b = _boton(p, "", func(): pass, 25); b.custom_minimum_size = Vector2(860, 44) if not M else Vector2(1240, 84); var T = 25 if not M else 34; var l = Label.new(); l.text = s; l.add_theme_font_override("font", f_l); l.add_theme_font_size_override("font_size", T); l.add_theme_color_override("font_color", Color(TXT, 0.75 if not M else 0.95)); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.offset_left = 0 if not M else 48; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l); var r = Label.new(); r.add_theme_font_override("font", f_n); r.add_theme_font_size_override("font_size", T); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.offset_right = 0 if not M else -48; r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(r); return [b, r]
func _barra(p: Control, s: String, k: String, a: float, z: float, paso: float, fmt: String, por := 1) -> void:
	var f = _fila(p, s); var b: Button = f[0]; var r: Label = f[1]; var X = 430.0 if not M else 520.0; var AN = 320.0 if not M else 500.0; var Y = 21.0 if not M else 37.0; var AL = 2.0 if not M else 10.0; var c = ColorRect.new(); c.color = Color(TXT, 0.22); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.position = Vector2(X, Y); c.size = Vector2(AN, AL); b.add_child(c); var d = ColorRect.new(); d.color = Color.WHITE; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.position = Vector2(X, Y); b.add_child(d)
	if M: d.color = Color(1, 0.62, 0.28)
	var pinta = func(): var x = float(Ajustes.v[k]); d.size = Vector2(AN * (x - a) / (z - a), AL); r.text = (fmt % x) if fmt != "" else "%d %%" % roundi(x * por)
	pinta.call(); b.gui_input.connect(func(e):
		var x = float(Ajustes.v[k]); var n = x
		if e.is_action_pressed("ui_left", true): n = x - paso; b.accept_event()
		elif e.is_action_pressed("ui_right", true): n = x + paso; b.accept_event()
		elif (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT): n = a + (z - a) * clampf((e.position.x - X) / AN, 0, 1)
		n = clampf(snappedf(n, paso), a, z); if n != x: Ajustes.pon(k, n); pinta.call())
func _elige(p: Control, s: String, k: String, op: Array) -> void:
	var f = _fila(p, s); var b: Button = f[0]; var r: Label = f[1]
	var pinta = func():
		for o in op: if o[0] == Ajustes.v[k]: r.text = o[1]
	pinta.call()
	var mueve = func(d: int):
		var j = 0
		for q in op.size(): if op[q][0] == Ajustes.v[k]: j = q
		Ajustes.pon(k, op[posmod(j + d, op.size())][0]); pinta.call()
	b.pressed.connect(func(): mueve.call(1)); b.gui_input.connect(func(e):
		if e.is_action_pressed("ui_left"): mueve.call(-1); b.accept_event()
		elif e.is_action_pressed("ui_right"): mueve.call(1); b.accept_event())

func _input(e: InputEvent) -> void:
	if hoja and (e.is_action_pressed("ui_cancel") or (e.is_action_pressed("pausa") and juego.est == 2)):
		get_viewport().set_input_as_handled()
		if _vol.is_valid(): var f = _vol; _vol = Callable(); f.call()
		elif juego.est == 2: juego.pausa(false)

# ---------------------------------------------------------------- durante la partida
func oleada(n: int) -> void:
	_ole.text = "Oleada %d" % n; _t_ole = 4.0; if juego.objetivo() != "": objetivo(juego.objetivo())
func aviso(s: String) -> void: _ole.text = s; _t_ole = 3.0
func destello(c: Color, a: float) -> void: var r = ColorRect.new(); r.color = Color(c, a); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(r); var t = r.create_tween(); t.tween_property(r, "color:a", 0.0, 0.9); t.tween_callback(r.queue_free)
## Bebidas que llevas puestas y potenciadores en marcha
var _fg: HBoxContainer; var _fb: HBoxContainer; var _fp: HBoxContainer; var _vp := {}
func _icono(p: Control, n: String, t: float) -> TextureRect: var r = TextureRect.new(); r.texture = load("res://assets/ui/ico_" + n + ".png"); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.custom_minimum_size = Vector2(t, t); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(r); return r
func bebidas() -> void:
	if _fb == null:
		_fb = HBoxContainer.new(); _fb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(_fb); _fb.add_theme_constant_override("separation", 10)
		if M: _fb.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT); _fb.position = Vector2(_mg + 24, 232)
		else: _fb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); _fb.offset_left = 64; _fb.offset_top = -156; _fb.offset_bottom = -112
		_fp = HBoxContainer.new(); _fp.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(_fp); _fp.alignment = BoxContainer.ALIGNMENT_CENTER; _fp.add_theme_constant_override("separation", 14); _fp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _fp.offset_left = -200; _fp.offset_right = 200; _fp.offset_top = -124 if not M else -270; _fp.offset_bottom = _fp.offset_top + 60
	if _fg == null and not M: _fg = HBoxContainer.new(); _fg.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(_fg); _fg.alignment = BoxContainer.ALIGNMENT_END; _fg.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); _fg.offset_left = -520; _fg.offset_right = -262; _fg.offset_top = -92; _fg.offset_bottom = -62; for i in 4: _icono(_fg, "erizo", 28)
	for c in _fb.get_children(): c.queue_free()
	if is_instance_valid(juego.jugador): for k in Extras.ORDEN: if juego.jugador.bebidas.has(k): _icono(_fb, k, 40 if not M else 64)
func _potes() -> void:
	if _fb == null: bebidas()
	var C = juego.extras.con; if _fg: for i in 4: _fg.get_child(i).visible = i < juego.jugador.granadas
	for k in _vp.keys(): if not C.has(k): _vp[k].queue_free(); _vp.erase(k)
	for k in C: if not _vp.has(k): _vp[k] = _icono(_fp, k, 52 if not M else 76)
	for k in _vp: _vp[k].modulate.a = 1.0 if C[k] > 8 or fmod(C[k], 0.6) > 0.25 else 0.15
func objetivo(s: String) -> void: _obj.text = s; _t_obj = 7.0
func usa(s: String, precio: int, si: bool) -> void:
	_uso_t = s if precio <= 0 else "%s   %d" % [s, precio]; _uso_si = si; _uso.visible = s != "" and not (tac and tac.visible); if s != "": var k = Ajustes.tecla("usar"); _uso.text = "%s   %s   %d" % [k, s, precio] if precio > 0 else "%s   %s" % [k, s] if si else s; _uso.modulate.a = 1.0 if si else 0.45
func acierto(m: bool, c: bool) -> void: _hit = 1.0; _hit_m = m; _hit_c = c; Sonido.toca("killmark" if m else "hitmark", -13 if m else -17, 1.0, 0.02)
func herido(de: Vector3) -> void: _dir.append([de, 1.4])
func _mira() -> void:
	var J: Jugador = juego.jugador; if not is_instance_valid(J) or not J.vivo: return
	var c = mira.size / 2; var a = (1.0 - J.arma.apunta * 1.6) * (1.0 - J.arma.sprint) * (0.0 if J.arma.golpe >= 0 or J.arma._guarda >= 0 else 1.0); var e = mira.size.y / 1080.0
	if a > 0.01:
		var r = (J.dispersion() / tan(deg_to_rad(J.cam.fov / 2)) * mira.size.y / 2) + 3 * e; var col = Color(1, 0.36, 0.28, 0.95 * a) if juego.apuntado_a else Color(1, 1, 1, 0.85 * a)
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]: mira.draw_line(c + d * r, c + d * (r + 9 * e), Color(0, 0, 0, 0.35 * a), 4 * e); mira.draw_line(c + d * r, c + d * (r + 9 * e), col, 2 * e)
	if _hit > 0:
		var col = Color(ROJO if _hit_m else Color.WHITE, minf(1, _hit * 1.6)); var r = (9 + 5 * (1 - _hit)) * e
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: var u = d.normalized(); mira.draw_line(c + u * r, c + u * (r + (13 if _hit_m or _hit_c else 9) * e), col, (3 if _hit_m else 2) * e, true)
	for q in _dir:
		var l = Basis(Vector3.UP, J.giro.y).inverse() * (q[0] - J.global_position); var an = atan2(l.x, -l.z); var R = 190 * e; mira.draw_arc(c, R, an - PI / 2 - 0.22, an - PI / 2 + 0.22, 14, Color(ROJO, minf(1, q[1]) * 0.85), 5 * e, true)
func _process(dt: float) -> void:
	var J: Jugador = juego.jugador; if not hud.visible or not is_instance_valid(J): return
	if tac: tac.visible = not Ajustes.mando; for l in [_amm, _res, _pts, _nom]: l.visible = not tac.visible
	_hit = maxf(0, _hit - dt * 4.2); for q in _dir: q[1] -= dt
	_dir = _dir.filter(func(q): return q[1] > 0); mira.queue_redraw(); var A = J.arma; _amm.text = str(A.cargador); _res.text = str(A.reserva); visor.visible = not A.visible and J.vivo; if visor.visible: visor.material.set_shader_parameter("a", 1.0)
	if A.nombre() != _ult: _ult = A.nombre(); _nom.text = A._d.nom; _t_nom = 2.4; _t_amm = 3.0
	_t_nom = maxf(0, _t_nom - dt); _nom.modulate.a = clampf(_t_nom * 2, 0, 0.85); _t_obj = maxf(0, _t_obj - dt); _obj.modulate.a = clampf(minf(_t_obj, (7.0 - _t_obj) * 2), 0, 1); if juego.mision == 3 and juego._t_mision > 0: _obj.text = "%s   %d" % [juego.objetivo(), ceili(juego._t_mision)]; _obj.modulate.a = 0.9
	_amm.modulate = Color(ROJO.lightened(0.15)) if A.cargador <= A._d.tam * 0.25 else Color.WHITE
	if A.cargador < A._d.tam or A.rec >= 0: _t_amm = 3.0
	_t_amm = maxf(0, _t_amm - dt); var a = clampf(_t_amm, 0.35, 1); _amm.modulate.a = a; _res.modulate.a = a * 0.75
	if roundi(_p_v) != juego.puntos: _t_pts = 3.0; _p_v = move_toward(_p_v, juego.puntos, dt * maxf(80, absf(juego.puntos - _p_v) * 7))
	_pts.text = str(roundi(_p_v)); _t_pts = maxf(0, _t_pts - dt); _pts.modulate.a = clampf(_t_pts, 0.35, 1); _t_ole = maxf(0, _t_ole - dt); _ole.modulate.a = clampf(minf(_t_ole, (4.0 - _t_ole) * 2), 0, 1)
	_potes(); var h = 1.0 - J.salud / J.tope; dano.material.set_shader_parameter("f", clampf(h * 1.15 + 0.35 * maxf(0, 0.4 - J.t_herida), 0, 1)); dano.material.set_shader_parameter("pul", 0.5 + 0.5 * sin(J.t * 7)); gotas.visible = Ajustes.v.calidad > 0; var d = 1.0 - Sonido.dentro; gotas.material.set_shader_parameter("f", d * clampf(0.55 + J.giro.x * 0.8, 0.12, 1.0))
