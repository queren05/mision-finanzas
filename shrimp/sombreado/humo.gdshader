shader_type fog;
// Humo que se mueve despacio por dentro del edificio
uniform sampler3D ruido : repeat_enable, filter_linear;
uniform float densidad = 0.05;
void fog() {
	vec3 p = WORLD_POSITION * 0.075 + TIME * vec3(0.006, -0.003, 0.009); float n = texture(ruido, p).r * 0.62 + texture(ruido, p * 2.7 + TIME * 0.008).r * 0.38;
	float bajo = smoothstep(1.6, 0.0, WORLD_POSITION.y); DENSITY = densidad * (smoothstep(0.38, 0.72, n) * 1.3 + 0.25 + bajo * smoothstep(0.45, 0.7, n) * 0.9) * smoothstep(0.0, 0.12, min(min(UVW.x, 1.0 - UVW.x), min(UVW.z, 1.0 - UVW.z)));
	ALBEDO = vec3(0.80, 0.84, 0.88);
}
