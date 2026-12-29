shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
void sky() {
	vec3 d = EYEDIR; vec3 c = mix(vec3(0.017, 0.028, 0.050), vec3(0.006, 0.010, 0.020), smoothstep(0.0, 0.7, d.y));
	if (d.y > 0.0) {
		vec2 p = d.xz / (d.y + 0.16); float n = texture(manchas, p * 0.045 + TIME * 0.0006).r * 0.6 + texture(manchas, p * 0.13 - TIME * 0.0011).r * 0.4; float nu = smoothstep(0.32, 0.72, n) * smoothstep(0.0, 0.16, d.y);
		vec3 calido = vec3(0.105, 0.062, 0.036) * exp(-d.y * 3.2); c = mix(c, vec3(0.016, 0.022, 0.034) + calido * 0.8 + 0.018 * smoothstep(0.55, 0.8, n), nu * 0.85); c += calido * 0.25;
	}
	COLOR = c;
}
