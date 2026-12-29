shader_type spatial;
render_mode shadows_disabled;
uniform sampler2D ondas : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(ondas, p.xz * 0.11 + vec2(TIME * 0.012, TIME * 0.018)).rg * 2.0 - 1.0; vec2 b = texture(ondas, p.xz * 0.043 - vec2(TIME * 0.010, TIME * -0.006)).rg * 2.0 - 1.0;
	vec3 n = normalize(vec3((a + b).x * 0.30, 1.0, (a + b).y * 0.30)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = vec3(0.006, 0.016, 0.022); ROUGHNESS = 0.07; METALLIC = 0.0; SPECULAR = 0.9;
}
