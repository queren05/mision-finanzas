extends Node
## Sonidos con voces reutilizadas. Autocarga «Sonido».
var _p: Array[AudioStreamPlayer] = []
var _e: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _c := {}
var amb: AudioStreamPlayer
var dentro := 0.0
var mapa = null
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in ["mundo", "lluvia"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var lp = AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20000; AudioServer.add_bus_effect(AudioServer.get_bus_index("lluvia"), lp)
	var rv = AudioEffectReverb.new(); rv.room_size = 0.75; rv.damping = 0.6; rv.wet = 0.10; rv.dry = 1.0; rv.hipass = 0.2; AudioServer.add_bus_effect(AudioServer.get_bus_index("mundo"), rv)
	for i in 14: var a = AudioStreamPlayer.new(); a.bus = "mundo"; add_child(a); _p.append(a)
	for i in 26: var a = AudioStreamPlayer3D.new(); a.bus = "mundo"; a.unit_size = 5.0; a.max_distance = 60; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; a.attenuation_filter_cutoff_hz = 7000; add_child(a); _e.append(a)
	amb = AudioStreamPlayer.new(); amb.bus = "lluvia"; add_child(amb); var s = load("res://assets/sonido/lluvia.ogg"); if s: s.loop = true; amb.stream = s; amb.volume_db = -13; amb.play()
func _s(n: String) -> AudioStream:
	if not _c.has(n): _c[n] = load("res://assets/sonido/" + n + ".ogg")
	return _c[n]
func toca(n: String, db := 0.0, tono := 1.0, azar := 0.04) -> void:
	var a = _p[_i]; _i = (_i + 1) % _p.size(); a.stream = _s(n); a.volume_db = db; a.pitch_scale = tono * randf_range(1 - azar, 1 + azar); a.play()
func en(n: String, p: Vector3, db := 0.0, tono := 1.0, azar := 0.06) -> void:
	var a = _e[_j]; _j = (_j + 1) % _e.size(); a.stream = _s(n); a.volume_db = db; a.pitch_scale = tono * randf_range(1 - azar, 1 + azar); a.global_position = p; a.play()
func _process(dt: float) -> void:
	var c = get_viewport().get_camera_3d(); if c == null: return
	var p = c.global_position; var d = 1.0 if mapa and is_instance_valid(mapa) and mapa.dentro(p) else 0.0; dentro = move_toward(dentro, d, dt * 1.6)
	AudioServer.get_bus_effect(AudioServer.get_bus_index("lluvia"), 0).cutoff_hz = lerpf(16000, 900, dentro); AudioServer.get_bus_effect(AudioServer.get_bus_index("mundo"), 0).wet = lerpf(0.10, 0.26, dentro); amb.volume_db = lerpf(-13, -10, dentro)
