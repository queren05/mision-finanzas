extends Control
## Mandos de pantalla para el móvil: palanca flotante, arrastrar para mirar y botones grandes que siguen al dedo.
const DIR := "res://assets/ui/movil/"
var juego
var ui
var mapa_dedos := {}         # dedo -> {q: "palanca"|"mira"|botón, p, ini}
var bot := []                # {n, ac, c, r, tex, ico, lado, on, k}
var _pal := Vector2.ZERO; var _pal_c := Vector2.ZERO; var _pal_on := 0.0
var _apunta := false
var _tx := {}
var _foto := {}
var _d_c := Vector2.ZERO     # tarjeta del arma
var _d_t := Vector2(430, 150)
var _in := Vector4.ZERO      # márgenes seguros
var f_n: Font; var f_f: Font; var f_l: Font
var _cam := 0.0
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; for n in ["aro", "aro_rojo", "aro_ambar", "base", "pomo", "placa", "placa_on"]: _tx[n] = load(DIR + n + ".png")
	for n in Arma.ORDEN: _foto[n] = load(DIR + "arma_" + n + ".png")
	# centro medido desde la esquina de su lado
	for q in [["disparar", "disparar", Vector2(-262, -318), 124, "aro_rojo", 1], ["disparar2", "disparar", Vector2(210, -640), 80, "aro_rojo", -1], ["apuntar", "apuntar", Vector2(-190, -575), 92, "aro", 1], ["recargar", "recargar", Vector2(-500, -196), 82, "aro_ambar", 1], ["saltar", "saltar", Vector2(-96, -128), 80, "aro", 1], ["agachar", "agachar", Vector2(-306, -102), 72, "aro", 1], ["golpe", "golpe", Vector2(-492, -412), 80, "aro", 1], ["granada", "granada", Vector2(-420, -640), 72, "aro", 1], ["linterna", "linterna", Vector2(-86, -770), 56, "aro", 1], ["usar", "usar", Vector2(-700, -330), 92, "aro_ambar", 1], ["pausa", "pausa", Vector2(-86, 84), 54, "aro", 2]]:
		bot.append({ "n": q[0], "ac": q[1], "o": q[2], "r": float(q[3]), "tex": _tx[q[4]], "ico": load(DIR + "i_" + q[1] + ".png"), "lado": q[5], "on": 0.0, "dedos": 0, "c": Vector2.ZERO })
	resized.connect(_coloca); _coloca()
func _coloca() -> void:
	var v = size; _in = Vector4(24, 0, 24, 0)
	if OS.has_feature("mobile"):
		var s = DisplayServer.get_display_safe_area(); var w = DisplayServer.window_get_size(); var e = v.x / maxf(1, w.x); _in = Vector4(maxf(24, s.position.x * e), 0, maxf(24, (w.x - s.end.x) * e), 0)
	for b in bot:
		match b.lado:
			1: b.c = v + b.o - Vector2(_in.z, 0)
			-1: b.c = Vector2(_in.x + b.o.x, v.y + b.o.y)
			2: b.c = Vector2(v.x - _in.z + b.o.x, b.o.y)
	_pal_c = Vector2(_in.x + 270, v.y - 280); _d_c = Vector2(v.x * 0.5 - 40, v.y - 98)
func activo() -> bool: return is_visible_in_tree() and juego.est == 1 and is_instance_valid(juego.jugador) and juego.jugador.vivo
func suelta_todo() -> void:
	mapa_dedos.clear(); _pal = Vector2.ZERO; _palanca(Vector2.ZERO)
	for b in bot: b.dedos = 0; Input.action_release(b.ac)
	_apunta = false
func _pulsa(b: Dictionary, si: bool) -> void:
	b.dedos += 1 if si else -1; b.dedos = maxi(0, b.dedos)
	if b.n == "apuntar":
		if si: _apunta = not _apunta; if _apunta: Input.action_press("apuntar")
		if not _apunta: Input.action_release("apuntar")
		return
	if b.n == "pausa":
		if si: suelta_todo(); juego.pausa(true)
		return
	if si:
		Input.action_press(b.ac); if b.ac != "disparar": Input.vibrate_handheld(12)
	else:
		for o in bot: if o != b and o.ac == b.ac and o.dedos > 0: return
		Input.action_release(b.ac)
func _palanca(v: Vector2) -> void:
	_pal = v; var f = v.limit_length(1.0)
	for q in [["derecha", f.x], ["izquierda", -f.x], ["atras", f.y], ["adelante", -f.y]]:
		if q[1] > 0.06: Input.action_press(q[0], q[1])
		else: Input.action_release(q[0])
	if v.length() > 1.22 and v.y < -0.75: Input.action_press("correr"); _apunta = false; Input.action_release("apuntar")
	else: Input.action_release("correr")

func _input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag) or not activo(): return
	get_viewport().set_input_as_handled(); var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * e.position if false else e.position
	if e is InputEventScreenTouch:
		if e.pressed:
			var me = null; var md = 1.22
			for b in bot:
				if b.n == "usar" and not juego.usa_cerca: continue
				var d = p.distance_to(b.c) / b.r; if d < md: md = d; me = b
			if me:
				_pulsa(me, true); if me.n != "pausa": mapa_dedos[e.index] = { "q": me, "p": p }
			elif (_dos() and _otra().grow(16).has_point(p)) or Rect2(_d_c - _d_t / 2, _d_t).grow(8).has_point(p): Input.action_press("cambiar"); _suelta.call_deferred("cambiar"); Input.vibrate_handheld(12)
			elif p.x < size.x * 0.42 and p.y > size.y * 0.25:
				_pal_c = Vector2(clampf(p.x, _in.x + 190, size.x * 0.36), clampf(p.y, size.y * 0.42, size.y - 190)); mapa_dedos[e.index] = { "q": "palanca", "p": p }; _palanca((p - _pal_c) / 128.0)
			else: mapa_dedos[e.index] = { "q": "mira", "p": p }
		elif mapa_dedos.has(e.index):
			var d = mapa_dedos[e.index]; mapa_dedos.erase(e.index)
			if d.q is Dictionary: _pulsa(d.q, false)
			elif d.q == "palanca": _palanca(Vector2.ZERO)
	elif mapa_dedos.has(e.index):
		var d = mapa_dedos[e.index]; var r = p - d.p; d.p = p
		if d.q is String and d.q == "palanca": _palanca((p - _pal_c) / 128.0)
		elif d.q is String or d.q.n in ["disparar", "apuntar", "disparar2"]: juego.jugador.toque += r * (1.0 + minf(1.1, r.length() * 0.016))      # despacio, precisión; rápido, media vuelta
func _dos() -> bool: return juego.jugador.arma.mochila.size() > 1
func _otra() -> Rect2: return Rect2(_d_c + Vector2(_d_t.x / 2 + 12, -_d_t.y / 2), Vector2(236, _d_t.y))   # la otra arma: se toca y cambia
func _suelta(a: String) -> void: await get_tree().physics_frame; await get_tree().process_frame; Input.action_release(a)

func _process(dt: float) -> void:
	_t += dt; if not is_visible_in_tree(): return
	if not activo(): if not mapa_dedos.is_empty(): suelta_todo()
	_pal_on = move_toward(_pal_on, 1.0 if _pal != Vector2.ZERO else 0.0, dt * 7)
	if _pal == Vector2.ZERO: _pal_c = _pal_c.lerp(Vector2(_in.x + 270, size.y - 280), 1 - exp(-dt * 6))
	for b in bot: b.on = move_toward(b.on, 1.0 if b.dedos > 0 or (b.n == "apuntar" and _apunta) or (b.n == "agachar" and activo() and juego.jugador._agacha) else 0.0, dt * 11)
	if _apunta and activo() and juego.jugador.arma.rec >= 0: _apunta = false; Input.action_release("apuntar")
	queue_redraw()
func _cen(t: Texture2D, c: Vector2, r: float, m: Color) -> void: draw_texture_rect(t, Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false, m)
static var _sb := {}
func placa(n: String, r: Rect2, a: float) -> void:
	if not _sb.has(n): var s = StyleBoxTexture.new(); s.texture = _tx[n]; s.set_texture_margin_all(28); _sb[n] = s
	_sb[n].modulate_color = Color(1, 1, 1, a); draw_style_box(_sb[n], r)
func _txt(f: Font, p: Vector2, s: String, t: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void: draw_string_outline(f, p, s, al, w, t, 8, Color(0, 0, 0, 0.55 * c.a)); draw_string(f, p, s, al, w, t, c)
func _draw() -> void:
	if not is_instance_valid(juego.jugador): return
	var J: Jugador = juego.jugador; var A = J.arma
	# palanca
	_cen(_tx.base, _pal_c, 178, Color(1, 1, 1, 0.62 + 0.38 * _pal_on)); var k = _pal.limit_length(1.25) * 104.0; _cen(_tx.pomo, _pal_c + k + Vector2(0, 8), 84, Color(0, 0, 0, 0.35)); _cen(_tx.pomo, _pal_c + k, 80, Color(1.5, 1.5, 1.55, 0.9))
	if J.correr: _cen(_ic("correr"), _pal_c + k, 50, Color(1, 0.62, 0.3))
	for b in bot:
		var a = 0.92
		if b.n == "usar":
			if not juego.usa_cerca: continue
			var pu = 0.5 + 0.5 * sin(_t * 5); draw_arc(b.c, b.r * (1.08 + 0.10 * pu), 0, TAU, 48, Color(1, 0.65, 0.2, 0.7 * (1 - pu)), 6, true)
		if b.n == "recargar" and A.cargador <= A._d.tam * 0.25 and A.reserva > 0 and A.rec < 0: var pu = 0.5 + 0.5 * sin(_t * 7); draw_arc(b.c, b.r * (1.06 + 0.12 * pu), 0, TAU, 48, Color(1, 0.3, 0.15, 0.8 * (1 - pu)), 7, true)
		var r = b.r * (1.0 - 0.07 * b.on); _cen(b.tex, b.c, r, Color(1 + 0.45 * b.on, 1 + 0.45 * b.on, 1 + 0.45 * b.on, a)); _cen(b.ico, b.c, r * 0.60, Color(1, 1, 1, 0.95).lerp(Color(1, 0.72, 0.42, 1), b.on))
		if b.n == "granada": _txt(f_f, b.c + Vector2(r * 0.42, r * 0.86), str(J.granadas), 40, Color(1, 0.86, 0.55) if J.granadas > 0 else Color(1, 0.3, 0.18))
		if b.n == "recargar" and A.rec >= 0: var fi = A._d.t_v if A.rec_vacio else A._d.t; draw_arc(b.c, r * 0.86, -PI / 2, -PI / 2 + TAU * clampf(A.rec / fi, 0, 1), 48, Color(1, 0.75, 0.3), 9, true)
	# tarjeta del arma: foto, balas de verdad y cifras
	var R = Rect2(_d_c - _d_t / 2, _d_t); placa("placa", R, 0.95); var fo: Texture2D = _foto[A.nombre()]; var ft = fo.get_size(); var an = 232.0; draw_texture_rect(fo, Rect2(R.position + Vector2(20, 72 - an * ft.y / ft.x / 2), Vector2(an, an * ft.y / ft.x)), false)
	var po = float(A.cargador) / A._d.tam; var col = Color(1, 0.30, 0.18) if po <= 0.25 else Color(0.96, 0.97, 0.98); _txt(f_f, R.position + Vector2(256, 84), str(A.cargador), 70, col, HORIZONTAL_ALIGNMENT_RIGHT, 92); _txt(f_n, R.position + Vector2(356, 82), str(A.reserva), 30, Color(0.8, 0.82, 0.84, 0.9))
	var nb = mini(int(A._d.tam), 32); var an_b = (_d_t.x - 44) / nb
	for i in nb: var ll = i < ceili(po * nb); draw_rect(Rect2(R.position + Vector2(22 + i * an_b, 112), Vector2(maxf(2.0, an_b - 3.0), 18)), Color(col.r, col.g * 0.85, col.b * 0.6, 0.95) if ll else Color(0, 0, 0, 0.45))
	if _dos(): var o = A.mochila[(A.cual + 1) % A.mochila.size()]; var r2 = _otra(); placa("placa", r2, 1.0); var f2: Texture2D = _foto[o.n]; var t2 = f2.get_size(); draw_texture_rect(f2, Rect2(r2.position + Vector2(20, 62 - 78 * t2.y / t2.x), Vector2(156, 156 * t2.y / t2.x)), false, Color(1, 1, 1, 0.9)); _cen(_ic("cambiar"), r2.position + Vector2(204, 118), 22, Color(1, 0.75, 0.35)); _txt(f_n, r2.position + Vector2(20, 134), str(o.car) + " / " + str(o.res), 26, Color(0.85, 0.87, 0.9))
	# vida, oleada y puntos
	var V = Rect2(Vector2(_in.x + 16, 26), Vector2(470, 132)); placa("placa", V, 0.95); _txt(f_l, V.position + Vector2(26, 44), "OLEADA", 22, Color(0.75, 0.78, 0.8)); _txt(f_f, V.position + Vector2(26, 104), str(maxi(1, juego.oleada)), 60, Color(0.95, 0.20, 0.12)); _txt(f_f, V.position + Vector2(150, 66), str(roundi(ui._p_v)), 46, Color(1, 0.86, 0.55)); _txt(f_l, V.position + Vector2(330, 62), "puntos", 24, Color(0.75, 0.78, 0.8))
	var s = clampf(J.salud / J.tope, 0, 1); var nt = 14; var w = 290.0 / nt
	for i in nt: var c = Color(0.92, 0.16, 0.10).lerp(Color(0.45, 0.80, 0.42), smoothstep(0.25, 0.8, s)); draw_rect(Rect2(V.position + Vector2(150 + i * w, 84), Vector2(w - 4, 22)), c if i < ceili(s * nt) else Color(0, 0, 0, 0.5))
	# aviso de lo que se puede usar
	if juego.usa_cerca and ui._uso_t != "": var an2 = f_n.get_string_size(ui._uso_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 70; var c2 = Vector2(size.x * 0.5, size.y * 0.70); placa("placa_on" if not ui._uso_si else "placa", Rect2(c2 - Vector2(an2 / 2, 36), Vector2(an2, 72)), 0.95); _txt(f_n, c2 + Vector2(-an2 / 2 + 35, 12), ui._uso_t, 32, Color.WHITE)
var _ics := {}
func _ic(n: String) -> Texture2D:
	if not _ics.has(n): _ics[n] = load(DIR + "i_" + n + ".png")
	return _ics[n]
