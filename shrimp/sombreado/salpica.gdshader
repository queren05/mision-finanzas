shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;
uniform vec4 techo[6];
varying float al;
float h(float n) { return fract(sin(n * 91.17) * 4375.85); }
void vertex() {
	vec4 s = INSTANCE_CUSTOM; float t = TIME * (1.8 + s.w) + s.z * 7.0; float c = floor(t); float f = fract(t); vec3 cam = CAMERA_POSITION_WORLD; vec2 b = vec2(h(c + s.x * 113.0), h(c * 1.7 + s.y * 57.0)) * 18.0; vec2 q = cam.xz + mod(b - cam.xz, 18.0) - 9.0;
	vec3 dc = normalize(vec3(cam.x - q.x, 0.0, cam.z - q.y)); vec3 la = vec3(dc.z, 0.0, -dc.x); vec3 w = vec3(q.x, 0.012, q.y) + la * VERTEX.x * (0.02 + 0.055 * f) + vec3(0.0, (VERTEX.y + 0.5) * (0.015 + 0.035 * sin(f * 3.14159)), 0.0);
	al = (1.0 - f) * smoothstep(9.0, 6.0, distance(q, cam.xz)); for (int i = 0; i < 6; i++) if (q.x > techo[i].x && q.x < techo[i].z && q.y > techo[i].y && q.y < techo[i].w) al = 0.0;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { vec2 u = UV * 2.0 - 1.0; float a = smoothstep(0.35, 0.0, abs(u.y + 0.5 - u.x * u.x * 0.9)) + smoothstep(0.22, 0.0, length(u - vec2(0.5, -0.5))) + smoothstep(0.18, 0.0, length(u - vec2(-0.45, -0.7))); ALBEDO = vec3(0.5, 0.57, 0.66); ALPHA = min(a, 1.0) * max(al, 0.0) * 0.22; }
