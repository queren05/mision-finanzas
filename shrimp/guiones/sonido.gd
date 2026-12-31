extends Node
## Sonidos con voces reutilizadas. Autocarga «Sonido».
var _p: Array[AudioStreamPlayer] = []
var _e: Array[AudioStreamPlayer3D] = []
var _pi: Array[AudioStreamPlayer3D] = []   # pisadas aparte: no le quitan la voz a nadie
var _l := 0
var _i := 0
var _j := 0
var _c := {}
const FONDOS := { "lluvia": [-9.0, -60.0], "viento": [-23.0, -34.0], "lluvia_dentro": [-60.0, -13.0], "sala": [-60.0, -25.0] }   # volumen fuera y dentro
var _f := {}
var _q: Array[AudioStreamPlayer] = []
var _k := 0
var _tomas := {}
var _trueno := 12.0
var _gota := 2.0
signal relampago
var dentro := 0.0
var mapa = null
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in ["mundo", "lluvia", "cola", "tapado"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var rv = AudioEffectReverb.new(); rv.room_size = 0.75; rv.damping = 0.6; rv.wet = 0.10; rv.dry = 1.0; rv.hipass = 0.2; AudioServer.add_bus_effect(AudioServer.get_bus_index("mundo"), rv)
	var fi = AudioEffectLowPassFilter.new(); fi.cutoff_hz = 1100; fi.resonance = 0.4; AudioServer.set_bus_send(AudioServer.get_bus_index("tapado"), "mundo"); AudioServer.add_bus_effect(AudioServer.get_bus_index("tapado"), fi)   # lo que suena detrás de una pared
	var li = AudioEffectHardLimiter.new(); li.ceiling_db = -0.6; li.pre_gain_db = 1.5; AudioServer.add_bus_effect(0, li)
	for i in 14: var a = AudioStreamPlayer.new(); a.bus = "mundo"; add_child(a); _p.append(a)
	for i in 26: var a = AudioStreamPlayer3D.new(); a.bus = "mundo"; a.unit_size = 5.0; a.max_distance = 60; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; a.attenuation_filter_cutoff_hz = 7000; add_child(a); _e.append(a)
	for i in 10: var a = AudioStreamPlayer3D.new(); a.bus = "mundo"; a.unit_size = 3.2; a.max_distance = 24; a.attenuation_filter_cutoff_hz = 5000; add_child(a); _pi.append(a)
	for n in FONDOS: var a = AudioStreamPlayer.new(); a.bus = "lluvia"; var s = load("res://assets/sonido/" + n + ".ogg"); s.loop = true; a.stream = s; a.volume_db = -60; add_child(a); a.play(randf() * s.get_length()); _f[n] = a
	for i in 3: var a = AudioStreamPlayer.new(); a.bus = "cola"; add_child(a); _q.append(a)
func _s(n: String) -> AudioStream:
	if not _c.has(n): _c[n] = load("res://assets/sonido/" + n + ".ogg")
	return _c[n]
func calla(si: bool) -> void: for n in _f: _f[n].stream_paused = si
func toca(n: String, db := 0.0, tono := 1.0, azar := 0.04) -> void:
	var a = _p[_i]; _i = (_i + 1) % _p.size(); a.stream = _s(n); a.volume_db = db; a.pitch_scale = tono * randf_range(1 - azar, 1 + azar); a.play()
func en(n: String, p: Vector3, db := 0.0, tono := 1.0, azar := 0.06) -> void:
	var a = _e[_j]; _j = (_j + 1) % _e.size(); _suena(a, n, p, db, tono, azar)
func pisa(n: String, p: Vector3, db := 0.0, tono := 1.0) -> void:
	var a = _pi[_l]; _l = (_l + 1) % _pi.size(); _suena(a, n, p, db, tono, 0.09)
func _suena(a: AudioStreamPlayer3D, n: String, p: Vector3, db: float, tono: float, azar: float) -> void:
	var t = _tapado(p); a.bus = "tapado" if t else "mundo"; a.stream = _s(n); a.volume_db = db - (3.0 if t else 0.0); a.pitch_scale = tono * randf_range(1 - azar, 1 + azar); a.global_position = p; a.play()
## hay pared entre el oído y el sonido
func _tapado(p: Vector3) -> bool:
	var c = get_viewport().get_camera_3d(); if c == null or mapa == null or not is_instance_valid(mapa) or not mapa.is_inside_tree(): return false
	var o = c.global_position; var q = p + Vector3(0, 0.3, 0); if o.distance_squared_to(q) < 4.0: return false
	return not mapa.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, q, 1)).is_empty()
## una toma distinta de la anterior: nada delata más a un juego que dos disparos iguales seguidos
func toma(n: String, cuantas: int, desde := 0) -> String:
	var u = _tomas.get(n, -1); var k = randi() % cuantas; if k == u: k = (k + 1) % cuantas
	_tomas[n] = k; return n + str(k + desde)
func tiro(n: String, db := -5.0) -> void:
	toca(toma("tiro_" + n + "_", 4, 1), db, 1.0, 0.015); _f.lluvia.volume_db -= 2.5
	var a = _q[_k]; for o in _q: if o.playing: create_tween().tween_property(o, "volume_db", -50.0, 0.18)
	_k = (_k + 1) % _q.size(); a = _q[_k]; a.stream = _s("cola_" + n + ("_d" if dentro > 0.5 else "_f")); a.volume_db = db - (4.0 if dentro > 0.5 else 8.0); a.pitch_scale = randf_range(0.97, 1.03); a.play()
func _process(dt: float) -> void:
	var c = get_viewport().get_camera_3d(); if c == null: return
	var p = c.global_position; var d = 1.0 if mapa and is_instance_valid(mapa) and mapa.dentro(p) else 0.0; dentro = move_toward(dentro, d, dt * 1.6)
	AudioServer.get_bus_effect(AudioServer.get_bus_index("mundo"), 0).wet = lerpf(0.05, 0.22, dentro)
	for n in FONDOS: var v = db_to_linear(FONDOS[n][0]) * cos(dentro * PI / 2) + db_to_linear(FONDOS[n][1]) * sin(dentro * PI / 2); _f[n].volume_db = lerpf(_f[n].volume_db, linear_to_db(maxf(v, 0.0005)), 1 - exp(-dt * 5))
	if mapa == null or not is_instance_valid(mapa): return
	_trueno -= dt; _gota -= dt
	if _trueno < 0: _trueno = randf_range(24, 58); relampago.emit(); get_tree().create_timer(randf_range(0.5, 2.6)).timeout.connect(func(): toca(toma("trueno_", 3, 1), lerpf(-7, -14, dentro), 1.0, 0.08))
	if _gota < 0 and dentro > 0.5: _gota = randf_range(0.7, 3.4); en(toma("gotera_", 4), p + Vector3(randf_range(-7, 7), randf_range(-1, 2), randf_range(-7, 7)), randf_range(-16, -8), 1.0, 0.12)
