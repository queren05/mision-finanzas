extends Node
## Ajustes guardados y mandos (teclado y ratón, mando). Autocarga «Ajustes».
signal cambia
signal dispositivo(mando: bool)
const RUTA := "user://ajustes.cfg"
var v := { "sens": 1.0, "sens_mando": 1.0, "fov": 78.0, "volumen": 0.8, "musica": 0.6, "calidad": -1, "completa": true, "fps": 0, "vsync": true, "invertir": false, "ayuda_mando": true, "record": 0, "balanceo": 1.0, "sens_toque": 1.0, "ayuda_toque": true, "tanda": 5 }
var mando := false
var pruebas := false
var tactil := false

const TECLAS := { "adelante": [KEY_W, KEY_UP], "atras": [KEY_S, KEY_DOWN], "izquierda": [KEY_A, KEY_LEFT], "derecha": [KEY_D, KEY_RIGHT], "saltar": [KEY_SPACE], "correr": [KEY_SHIFT], "agachar": [KEY_CTRL, KEY_C], "recargar": [KEY_R], "usar": [KEY_E, KEY_F], "golpe": [KEY_V], "granada": [KEY_G], "linterna": [KEY_L], "cambiar": [KEY_Q], "cambiar_a": [], "arma_1": [KEY_1], "arma_2": [KEY_2], "arma_3": [KEY_3], "arma_4": [KEY_4], "arma_5": [KEY_5], "arma_6": [KEY_6], "pausa": [KEY_ESCAPE, KEY_P] }
const BOTONES := { "saltar": JOY_BUTTON_A, "agachar": JOY_BUTTON_B, "recargar": JOY_BUTTON_X, "usar": JOY_BUTTON_X, "correr": JOY_BUTTON_LEFT_STICK, "golpe": JOY_BUTTON_RIGHT_STICK, "linterna": JOY_BUTTON_DPAD_UP, "granada": JOY_BUTTON_RIGHT_SHOULDER, "pausa": JOY_BUTTON_START, "cambiar": JOY_BUTTON_Y }

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; pruebas = OS.get_cmdline_user_args().size() > 0
	tactil = OS.has_feature("mobile") or "tactil" in OS.get_cmdline_user_args(); if tactil: v.fps = 60
	var c = ConfigFile.new()
	if not pruebas and c.load(RUTA) == OK: for k in v: v[k] = c.get_value("a", k, v[k])
	if not pruebas and c.get_value("a", "tanda", 0) < 5: v.calidad = -1; v.tanda = 5
	if v.calidad < 0: v.calidad = 1 if tactil or pruebas or RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else 3
	for q in OS.get_cmdline_user_args(): if q.begins_with("calidad="): v.calidad = int(q.get_slice("=", 1))
	for a in TECLAS:
		InputMap.add_action(a, 0.4)
		for k in TECLAS[a]: var e = InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if BOTONES.has(a): var b = InputEventJoypadButton.new(); b.button_index = BOTONES[a]; b.device = -1; InputMap.action_add_event(a, b)
	for q in [["disparar", MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT], ["apuntar", MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT]]:
		InputMap.add_action(q[0], 0.35); var r = InputEventMouseButton.new(); r.button_index = q[1]; r.device = -1; InputMap.action_add_event(q[0], r); var j = InputEventJoypadMotion.new(); j.axis = q[2]; j.axis_value = 1.0; j.device = -1; InputMap.action_add_event(q[0], j)
	for q in [["cambiar", MOUSE_BUTTON_WHEEL_DOWN], ["cambiar_a", MOUSE_BUTTON_WHEEL_UP]]: var r = InputEventMouseButton.new(); r.button_index = q[1]; r.device = -1; InputMap.action_add_event(q[0], r)
	aplica()

func _input(e: InputEvent) -> void:
	var m = mando
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5): m = true
	elif e is InputEventScreenTouch or e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3): m = false
	if m != mando: mando = m; dispositivo.emit(m)

## Ultra: luces, sombras y reflejos de verdad. Solo con el dibujado de PC
func ultra() -> bool: return v.calidad == 3 and RenderingServer.get_current_rendering_method() == "forward_plus"
func pon(k: String, x) -> void: v[k] = x; aplica(); guarda()
func guarda() -> void:
	if pruebas: return
	var c = ConfigFile.new()
	for k in v: c.set_value("a", k, v[k])
	c.save(RUTA)
func aplica() -> void:
	Engine.max_fps = int(v.fps); AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v.volumen, 0.0001)))
	if DisplayServer.get_name() != "headless" and not pruebas:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED); var w = DisplayServer.WINDOW_MODE_FULLSCREEN if v.completa else DisplayServer.WINDOW_MODE_WINDOWED
		if OS.has_feature("pc") and DisplayServer.window_get_mode() != w: DisplayServer.window_set_mode(w)
	var vp = get_viewport()
	if vp: vp.scaling_3d_scale = ([0.7, 0.9, 1.0, 1.0] if not tactil else [0.55, 0.72, 0.9, 0.9])[v.calidad]; vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][v.calidad]; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.mesh_lod_threshold = [2.5, 1.2, 1.0, 0.7][v.calidad]
	if vp and ultra():
		vp.positional_shadow_atlas_size = 8192; for i in 4: vp.set_positional_shadow_atlas_quadrant_subdiv(i, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	if vp: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if ultra() else Viewport.SCREEN_SPACE_AA_DISABLED
	cambia.emit()
func tecla(a: String) -> String:
	if mando: return { "usar": "X", "recargar": "X", "saltar": "A" }.get(a, "")
	return OS.get_keycode_string(TECLAS[a][0])
func palanca(x: int, y: int) -> Vector2:
	var p = Vector2(Input.get_joy_axis(0, x), Input.get_joy_axis(0, y)); var l = p.length(); if l < 0.16: return Vector2.ZERO
	return p / l * minf(1.0, (l - 0.16) / 0.80)
