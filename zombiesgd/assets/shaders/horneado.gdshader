shader_type spatial;
// Escenario con la luz ya calculada (mapa de luz en UV2). Las luces en vivo solo suman (fogonazos, explosiones, fuego); el sol se ignora.
render_mode cull_back, diffuse_lambert, specular_schlick_ggx, shadows_disabled;
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform float luz_mult = 1.0;
uniform float relieve = 1.0;
uniform float mojado = 0.0;   // 0 seco, 1 charcos
uniform float brillo = 1.0;   // multiplica la rugosidad
varying vec3 pos_m;
varying float arriba;
void vertex() { pos_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; arriba = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y; }
void fragment() {
	vec3 c = texture(tex_c, UV).rgb * COLOR.rgb;
	vec3 orm = texture(tex_orm, UV).rgb;
	vec3 nt = texture(tex_n, UV).rgb; vec2 nx = nt.xy * 2.0 - 1.0;
	float roce = clamp(orm.g * brillo, 0.06, 1.0);
	float m = texture(manchas, pos_m.xz * 0.045 + pos_m.y * 0.03).r;
	c *= 0.8 + 0.4 * m;                                                   // variación grande: rompe la repetición
	float ch = 0.0;
	if (mojado > 0.0) {
		float h = texture(manchas, pos_m.xz * 0.11).r * 0.65 + m * 0.35;
		float junta = 1.0 - smoothstep(0.55, 0.98, nt.b * orm.r);   // el agua se queda antes en las juntas y los huecos
		ch = smoothstep(0.70, 0.78, h + junta * 0.07 + mojado * 0.12) * min(1.0, mojado * 1.6) * step(0.9, arriba);
		c *= mix(mix(1.0, 0.72, mojado), 0.42, ch); roce = mix(roce * mix(1.0, 0.7, mojado), 0.05, ch); nx *= 1.0 - ch * 0.95;
	}
	NORMAL_MAP = vec3(nx * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = relieve;
	vec3 l = texture(luz, UV2).rgb; l = pow(l, vec3(2.2)) * 4.0 * luz_mult;
	float sombra = clamp(1.0 + dot(nx, vec2(0.35, 0.55)) * relieve, 0.35, 1.7);   // relieve falso bajo la luz horneada
	ALBEDO = c; ROUGHNESS = roce; METALLIC = orm.b; SPECULAR = 0.5;
	IRRADIANCE = vec4(l * sombra * mix(1.0, orm.r, 0.8), 1.0);
	// los reflejos se apagan donde no llega luz
	float lum = dot(l, vec3(0.33)); SPECULAR = mix(0.5 * clamp(0.25 + lum * 2.0, 0.0, 1.0), 1.0, ch);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); ALBEDO = mix(ALBEDO, vec3(mix(0.07, 0.62, fr)), ch); METALLIC = mix(orm.b, 1.0, ch);   // charco: espejo oscuro
}
void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
		vec3 h = normalize(LIGHT + VIEW); float a = max(ROUGHNESS * ROUGHNESS, 0.02); float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float q = nh * nh * (a * a - 1.0) + 1.0;
		SPECULAR_LIGHT += min(a * a / (PI * q * q), 12.0) * 0.04 * d * ATTENUATION * LIGHT_COLOR;
	}
}
