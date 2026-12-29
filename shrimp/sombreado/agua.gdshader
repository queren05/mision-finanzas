shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D ondas : hint_normal, filter_linear_mipmap, repeat_enable;
uniform int n_luces = 0;
uniform vec4 lp[10];
uniform vec3 lc[10];
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(ondas, p.xz * 0.06 + TIME * vec2(0.012, 0.018)).xy + texture(ondas, p.xz * 0.17 - TIME * vec2(0.022, 0.010)).xy - 1.0; vec3 v = normalize(CAMERA_POSITION_WORLD - p); vec3 n = normalize(vec3(a.x * 0.5, 1.0, a.y * 0.5)); vec3 r = reflect(-v, n); vec3 c = mix(vec3(0.004, 0.008, 0.012), vec3(0.020, 0.032, 0.052), pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 3.0));
	for (int i = 0; i < n_luces; i++) { vec3 d = lp[i].xyz - p; float dd = length(d); d /= dd; float k = max(dot(r, d), 0.0); c += lc[i] * pow(k, 220.0) / (1.0 + dd * dd * 0.004); }
	ALBEDO = c;
}
