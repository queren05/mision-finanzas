extends Control
## Arranque: pone la introducción mientras el juego se carga por detrás. Se salta con cualquier botón en cuanto está listo.
const VIDEO := "res://assets/intro.ogv"
var _v: VideoStreamPlayer
var _pide: Array = []
var _tiene: Array = []        # se guardan para que no se descarguen
var _t := 0.0
var _salta := false
var _ya := false
var _aviso: Label
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	if OS.get_cmdline_user_args().size() > 0 or not ResourceLoader.exists(VIDEO): _entra.call_deferred(); return
	var n = ColorRect.new(); n.color = Color.BLACK; n.set_anchors_preset(PRESET_FULL_RECT); add_child(n)
	_v = VideoStreamPlayer.new(); _v.stream = load(VIDEO); _v.expand = true; _v.volume_db = linear_to_db(maxf(0.0001, Ajustes.v.musica + 0.3)); var a = AspectRatioContainer.new(); a.ratio = 16.0 / 9.0; a.set_anchors_preset(PRESET_FULL_RECT); add_child(a); a.add_child(_v); _v.play(); _v.finished.connect(func(): _salta = true)
	_aviso = Label.new(); _aviso.set_anchors_preset(PRESET_BOTTOM_RIGHT); _aviso.offset_left = -420; _aviso.offset_right = -64; _aviso.offset_top = -92; _aviso.offset_bottom = -52; _aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _aviso.add_theme_font_override("font", load("res://assets/fuentes/Oswald.ttf")); _aviso.add_theme_font_size_override("font_size", 22); _aviso.modulate.a = 0.0; add_child(_aviso)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN; Sonido.amb.stop(); _pide = lista("muelle") + ["res://escenas/juego.tscn", "res://assets/infectados/anims.res"]
	for m in Infectado.MODELOS.values(): _pide.append(m)
	for w in Arma.ORDEN: _pide.append("res://assets/armas/" + w + ".glb")
	for p in _pide: ResourceLoader.load_threaded_request(p)
static func lista(mapa: String) -> Array:
	var L = ["res://assets/mapa/" + mapa + ".glb"]; var D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mapa/" + mapa + ".json"))
	for z in D.zonas: L.append("res://assets/mapa/luz/" + z + ".png")
	return L
func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed(): _salta = true
func _process(dt: float) -> void:
	if _v == null or _ya: return
	_t += dt
	for i in range(_pide.size() - 1, -1, -1):
		var s = ResourceLoader.load_threaded_get_status(_pide[i])
		if s == ResourceLoader.THREAD_LOAD_LOADED: _tiene.append(ResourceLoader.load_threaded_get(_pide[i])); _pide.remove_at(i)
		elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS: _pide.remove_at(i)
	if _pide.is_empty():
		_aviso.text = "Pulsa para saltar"; _aviso.modulate.a = move_toward(_aviso.modulate.a, 0.5 if _t < 30 else 0.0, dt)
		if _salta: _ya = true; var t = create_tween().set_parallel(); t.tween_property(self, "modulate:a", 0.0, 0.5); t.tween_property(_v, "volume_db", -50.0, 0.5); t.chain().tween_callback(_entra)
	elif _salta: _aviso.text = "Cargando"; _aviso.modulate.a = move_toward(_aviso.modulate.a, 0.7, dt * 3)
func _entra() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; if not Sonido.amb.playing: Sonido.amb.play()
	Sonido.set_meta("guarda", _tiene); get_tree().change_scene_to_file("res://escenas/juego.tscn")
