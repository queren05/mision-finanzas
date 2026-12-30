shader_type spatial;
// Motas de polvo alrededor de la cámara: solo brillan donde les da una lámpara
render_mode cull_disabled, depth_draw_never, blend_add, shadows_disabled, ambient_light_disabled, fog_disabled, skip_vertex_transform;
uniform float caja = 9.0;
void vertex() {
	vec4 s = INSTANCE_CUSTOM; vec3 cam = CAMERA_POSITION_WORLD; vec3 b = s.xyz * caja + vec3(sin(TIME * 0.13 + s.w * 40.0), -TIME * 0.035 * (0.5 + s.w) + 0.3 * sin(TIME * 0.2 + s.x * 30.0), cos(TIME * 0.11 + s.y * 40.0)) * vec3(0.5, 1.0, 0.5); vec3 q = cam + mod(b - cam, caja) - caja * 0.5; float d = distance(q, cam);
	vec3 v = (VIEW_MATRIX * vec4(q, 1.0)).xyz; v.xy += VERTEX.xy * (0.0022 + 0.0035 * s.w * s.w + d * 0.0004); VERTEX = v; NORMAL = vec3(0.0, 0.0, 1.0); COLOR.a = smoothstep(caja * 0.5, caja * 0.3, d) * smoothstep(0.3, 0.8, d) * (0.4 + 0.6 * s.w);
}
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(0.9); ALPHA = COLOR.a * smoothstep(1.0, 0.2, r); }
void light() { DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.16; }
