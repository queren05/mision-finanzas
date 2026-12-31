shader_type spatial;
// Gotas en una caja que sigue a la cámara: todo en la tarjeta gráfica, sin partículas
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;
uniform float caja = 16.0;
uniform float fuerza = 1.0;
uniform vec4 techo[6];      // x0, z0, x1, z1 sin lluvia
varying float al;
void vertex() {
	vec3 s = INSTANCE_CUSTOM.xyz; vec3 v = vec3(1.6, -19.0, 0.9) * (0.85 + 0.3 * INSTANCE_CUSTOM.w); vec3 cam = CAMERA_POSITION_WORLD; vec3 b = s * caja + v * TIME; vec3 q = cam + mod(b - cam, caja) - caja * 0.5; vec3 d = normalize(v);
	vec3 la = normalize(cross(d, q - cam)); float dis = distance(q, cam); vec3 w = q + d * VERTEX.y * 0.42 + la * VERTEX.x * (0.0016 + dis * 0.00042);
	al = smoothstep(caja * 0.5, caja * 0.28, dis) * smoothstep(0.35, 1.4, dis) * (UV.y) * fuerza;
	if (w.y < 0.02) al = 0.0;
	for (int i = 0; i < 6; i++) if (w.x > techo[i].x && w.x < techo[i].z && w.z > techo[i].y && w.z < techo[i].w) al = 0.0;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { ALBEDO = vec3(0.62, 0.70, 0.80); ALPHA = clamp(al, 0.0, 1.0) * 0.30 * clamp(1.0 - abs(UV.x * 2.0 - 1.0), 0.0, 1.0); }   // sin acotar, el suavizado de bordes saca gotas negras
