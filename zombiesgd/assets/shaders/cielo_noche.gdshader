shader_type sky;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 luna_dir = vec3(0.45, 0.42, 0.78);
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0);
	vec3 c = mix(vec3(0.060, 0.085, 0.120), vec3(0.008, 0.016, 0.036), pow(y, 0.45));
	c += vec3(0.16, 0.075, 0.03) * exp(-y * 9.0) * (0.35 + 0.65 * smoothstep(-0.2, 0.9, dot(normalize(d.xz + vec2(0.0001)), vec2(-0.6, 0.8))));   // la ciudad, al fondo
	vec3 l = normalize(luna_dir); float k = dot(d, l);
	vec2 u = d.xz / (d.y + 0.18);
	float n = textureLod(ruido, u * 0.10, 0.0).r * 0.6 + textureLod(ruido, u * 0.27 + 0.3, 0.0).r * 0.3 + textureLod(ruido, u * 0.8, 0.0).r * 0.1;
	float nube = smoothstep(0.36, 0.74, n) * smoothstep(0.0, 0.14, d.y);
	float disco = smoothstep(0.99935, 0.99955, k); vec3 lc = vec3(0.78, 0.88, 1.0);
	vec2 q = floor(d.xz / (d.y + 0.35) * 420.0); float est = step(0.9988, fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453)) * smoothstep(0.1, 0.4, d.y);
	c += est * 0.35 * (1.0 - nube);
	c += lc * disco * 1.7 * (1.0 - nube * 0.75) + lc * pow(max(k, 0.0), 260.0) * 0.16;
	c = mix(c, vec3(0.030, 0.042, 0.062) + lc * (0.02 + 0.20 * pow(max(k, 0.0), 14.0)) * (1.2 - n), nube * 0.85);
	COLOR = c;
}
