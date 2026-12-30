class_name Granada
extends RigidBody3D
## Erizo de mar con espoleta: rebota, rueda y revienta
var juego
var _t := 0.0
var _ult := 0.0
func _ready() -> void:
	collision_layer = 0; collision_mask = 1 | 4; mass = 0.4; continuous_cd = true; contact_monitor = true; max_contacts_reported = 1; linear_damp = 0.15; angular_damp = 1.2; var m = PhysicsMaterial.new(); m.bounce = 0.34; m.friction = 0.8; physics_material_override = m
	var s = CollisionShape3D.new(); var e = SphereShape3D.new(); e.radius = 0.055; s.shape = e; add_child(s); var n = juego.mapa.pieza("erizo", Vector3.ZERO, 0, self); n.scale = Vector3.ONE * 1.25; body_entered.connect(_bota); angular_velocity = Vector3(randf_range(-9, 9), randf_range(-4, 4), -12)
func _bota(_b) -> void: if _t - _ult > 0.12 and linear_velocity.length() > 1.0: _ult = _t; Sonido.en("load1", global_position, -14, 1.7)
func _physics_process(dt: float) -> void:
	_t += dt; if _t > 2.2 or global_position.y < -2.0: juego.explota(global_position + Vector3(0, 0.1, 0)); queue_free()
