class_name Espejo
extends Node
## Reflejo de verdad en los charcos: una segunda cámara mira la escena desde debajo del suelo (y = 0) y el suelo enseña lo que ella ve.
const CARA := [0.0, 0.30, 0.45, 0.60]   # tamaño del reflejo respecto a la pantalla, por calidad
var sv: SubViewport
var cam: Camera3D
var amb: Environment
var mapa: Mapa
var _mats := []
var _tam := Vector2i.ZERO
func monta(m: Mapa, mats: Array) -> void:
	mapa = m; _mats = mats; process_priority = 1000; sv = SubViewport.new(); sv.use_hdr_2d = true; sv.positional_shadow_atlas_size = 2048; sv.msaa_3d = Viewport.MSAA_DISABLED; sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(sv)
	cam = Camera3D.new(); cam.cull_mask = 0xFFFFF & ~(Mapa.SUELO | 1 << 11 | 1 << 12); cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; sv.add_child(cam)
	amb = (m.get_meta("amb") as Environment).duplicate(); amb.tonemap_mode = Environment.TONE_MAPPER_LINEAR; amb.tonemap_exposure = 1.0; amb.adjustment_enabled = false; cam.environment = amb
	for q in _mats: q.set_shader_parameter("espejo", sv.get_texture())
	_pon()
func _pon() -> void:
	var si: bool = CARA[Ajustes.v.calidad] > 0
	for q in _mats: q.set_shader_parameter("con_espejo", 1.0 if si else 0.0)
	set_process(si); if not si: sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
func _ready() -> void: Ajustes.cambia.connect(_pon)
func _process(_d: float) -> void:
	var vp = get_viewport(); var c = vp.get_camera_3d(); if c == null: return
	var t = Vector2i(vp.get_visible_rect().size if vp.size.x == 0 else Vector2(vp.size)); t = Vector2i(Vector2(t) * CARA[Ajustes.v.calidad]).max(Vector2i(64, 64)); if t != _tam: _tam = t; sv.size = t
	var o = c.global_transform; if o.origin.y < 0.05: sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; return
	var b = o.basis; var f = func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	# reflejar cambia de mano el sistema de ejes: se le da la vuelta al eje vertical y el sombreador lee la imagen boca abajo
	cam.global_transform = Transform3D(Basis(f.call(b.x), -f.call(b.y), f.call(b.z)), f.call(o.origin)); cam.fov = c.fov; cam.near = c.near; cam.far = c.far; cam.keep_aspect = c.keep_aspect
	var e: Environment = mapa.get_meta("amb"); amb.background_energy_multiplier = e.background_energy_multiplier; amb.ambient_light_energy = e.ambient_light_energy
	amb.glow_enabled = false; amb.ssao_enabled = false; amb.ssil_enabled = false; amb.ssr_enabled = false; amb.volumetric_fog_enabled = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
