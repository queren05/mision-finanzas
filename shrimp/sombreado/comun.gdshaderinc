// Escenario con la luz ya calculada (UV2). Mojado, con reflejos de las lámparas estirados sobre el suelo.
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
uniform sampler2D grano : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform float luz_mult = 1.72;
uniform float relieve = 1.0;
uniform float mojado = 0.0;
uniform float brillo = 1.0;
global uniform float parpadeo;
#ifdef SUELO
#define MAXL 10
uniform sampler2D espejo : filter_linear, repeat_disable;   // lo que se ve reflejado, de verdad (espejo.gd)
uniform float con_espejo = 0.0;
uniform int n_luces = 0;
uniform vec4 lp[MAXL];   // posición, alcance
uniform vec3 lc[MAXL];   // color por fuerza
uniform vec4 charcos[8];   // agua bajo las goteras de dentro: x, z, radio, gotea
uniform int n_charcos = 0;
#endif
varying vec3 pos_m;
varying vec3 nor_m;
void vertex() { pos_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nor_m = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
vec2 azar(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
#ifdef SUELO
vec2 gotas(vec2 p, float t) {   // ondas de las gotas en los charcos
	vec2 s = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 3.1 : 4.7) + float(k) * 7.3; vec2 c = floor(q); vec2 h = azar(c + float(k) * 19.0); float f = fract(t * (0.9 + h.x * 0.5) + h.y); vec2 d = fract(q) - 0.25 - 0.5 * azar(c + floor(t * (0.9 + h.x * 0.5) + h.y)); float r = length(d);
		s += normalize(d + 1e-4) * sin((r - f * 0.42) * 62.0) * smoothstep(0.075, 0.0, abs(r - f * 0.42)) * (1.0 - f);
	}
	return s;
}
#endif
// mugre a varias escalas, proyectada por el lado que más mira
float mugre(float e) { vec3 a = abs(nor_m); vec2 q = a.y > a.x && a.y > a.z ? pos_m.xz : a.x > a.z ? pos_m.zy : pos_m.xy; return texture(manchas, q * e).r; }
vec3 grano_de(float e) { vec3 a = abs(nor_m); vec2 q = a.y > a.x && a.y > a.z ? pos_m.xz : a.x > a.z ? pos_m.zy : pos_m.xy; return texture(grano, q * e).rgb; }
void fragment() {
	vec3 c = texture(tex_c, UV).rgb * COLOR.rgb; vec3 orm = texture(tex_orm, UV).rgb; vec3 nt = texture(tex_n, UV).rgb; vec2 nx = nt.xy * 2.0 - 1.0;
	float roce = clamp(orm.g * brillo, 0.08, 1.0); float m = texture(manchas, pos_m.xz * 0.045 + pos_m.y * 0.03).r; c *= 0.8 + 0.4 * m; float ch = 0.0;
	{	// la pintura nueva y chillona parece de juguete: se apaga, se ensucia y se oxida
		float mx = max(c.r, max(c.g, c.b)); float sat = (mx - min(c.r, min(c.g, c.b))) / (mx + 0.02); float gr = dot(c, vec3(0.30, 0.55, 0.15)); float viva = smoothstep(0.35, 0.85, sat) * smoothstep(0.03, 0.16, mx);
		float g1 = mugre(0.31), g2 = mugre(1.9); float ce = smoothstep(9.0, 1.5, distance(CAMERA_POSITION_WORLD, pos_m)); vec3 gn = ce > 0.0 ? mix(vec3(0.5), grano_de(1.37), ce) : vec3(0.5); float g3 = gn.b;
		c = mix(c, vec3(gr) * vec3(1.02, 1.0, 0.95), 0.20 + 0.32 * viva); c *= mix(1.0, 0.72, viva);
		float bajo = smoothstep(1.1, 0.0, pos_m.y) * step(abs(nor_m.y), 0.6); float su = clamp((g1 * 0.6 + g2 * 0.55 - 0.42) * 1.9 + bajo * 0.45, 0.0, 1.0);
		c = mix(c, c * vec3(0.50, 0.45, 0.39) + vec3(0.006, 0.005, 0.003), su * 0.6);
		float ox = viva * smoothstep(0.60, 0.74, g2 * 0.55 + g1 * 0.45 + bajo * 0.10); c = mix(c, vec3(0.105, 0.042, 0.018) * (0.6 + 0.9 * g3), ox * 0.85);
		c *= 0.78 + 0.44 * g3; roce = clamp(roce + (su - 0.3) * 0.22 + (g3 - 0.5) * 0.25 * ce + ox * 0.3, 0.06, 1.0);
		nx += (gn.xy - 0.5) * 0.55;
	}
#ifdef ULTRA
	const vec3 base = vec3(0.055, 0.072, 0.105);
#else
	const vec3 base = vec3(0.080, 0.100, 0.138);   // sin luz rebotada en vivo hace falta algo más de fondo
#endif
	vec3 l = texture(luz, UV2).rgb; l = pow(l, vec3(2.2)) * 4.0 * luz_mult; l = l + base * (0.72 + 0.28 * nor_m.y) * mix(1.0, 0.8, m); float lum = dot(l, vec3(0.33));
	float mj = mojado; float gotea = 1.0;
#ifdef SUELO
	if (n_charcos > 0) { gotea = 0.0; float ir = (texture(manchas, pos_m.xz * 0.21).r - 0.5) * 1.7; for (int i = 0; i < n_charcos; i++) { float d = distance(pos_m.xz, charcos[i].xy) + ir; float k = smoothstep(charcos[i].z, charcos[i].z * 0.62, d); mj = max(mj, k * 1.4); gotea = max(gotea, k * charcos[i].w); } }
#endif
	if (mj > 0.0) {
#ifdef SUELO
		float h = texture(manchas, pos_m.xz * 0.085).r * 0.65 + m * 0.35;
		ch = smoothstep(0.57, 0.71, h + (1.0 - nt.b * orm.r) * 0.10 + mj * 0.06 + max(mj - 0.85, 0.0) * 0.42) * step(0.9, nor_m.y);
		if (n_charcos > 0) ch = smoothstep(0.66, 0.76, h + (1.0 - nt.b * orm.r) * 0.10 + mj * 0.06 + max(mj - 0.85, 0.0) * 0.36) * step(0.9, nor_m.y);   // dentro, charcos sueltos y no una lámina entera
		c *= mix(mix(1.0, 0.62, min(mj, 1.0)), 0.35, ch); roce = mix(roce * mix(1.0, 0.50, min(mj, 1.0)), 0.05, ch); nx *= 1.0 - ch * 0.96;
#else
		float reg = texture(manchas, vec2(pos_m.x + pos_m.z, pos_m.y * 0.06) * 0.35).r;   // regueros por las paredes
		c *= mix(1.0, 0.92 - 0.16 * reg, mojado); roce = mix(roce, roce * (0.42 + 0.35 * reg), mojado * step(-0.5, nor_m.y));
#endif
	}
	float sombra = clamp(1.0 + dot(nx, vec2(0.35, 0.55)) * relieve, 0.35, 1.7);
	NORMAL_MAP = vec3(nx * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = relieve; ALBEDO = c; ROUGHNESS = roce; METALLIC = orm.b * 0.8; IRRADIANCE = vec4(l * sombra * mix(1.0, orm.r, 0.8), 1.0);
	SPECULAR = mix(0.5 * clamp(0.2 + lum * 2.0, 0.0, 1.0), 0.9, ch);
#ifdef SUELO
	vec3 v = normalize(CAMERA_POSITION_WORLD - pos_m); vec2 on = vec2(0.0);
	if (mj > 0.0) { float cerca = smoothstep(14.0, 4.0, distance(CAMERA_POSITION_WORLD, pos_m)); if (ch * cerca > 0.02) on = gotas(pos_m.xz, TIME) * 0.10 * ch * cerca * gotea; }
	float fr = pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0); vec3 n2 = normalize(vec3(nx.x * 0.16 * (1.0 - ch) + on.x, 1.0, nx.y * 0.16 * (1.0 - ch) + on.y)); vec3 r = reflect(-v, n2); vec3 bri = vec3(0.0);
	float ras = con_espejo * smoothstep(0.35, 0.10, pos_m.y);   // solo vale en el suelo de abajo
	if (ras > 0.0) {
		float dc = distance(CAMERA_POSITION_WORLD, pos_m); vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec2 mv = n2.xz * vec2(0.55, 0.9) / (1.0 + dc * 0.12);
		vec3 ag = texture(espejo, uv + mv * 0.35).rgb; vec3 as = vec3(0.0); float ro = (azar(floor(FRAGCOORD.xy)).x - 0.5) * 0.02;   // el charco lo clava; el asfalto húmedo lo estira
		if (ch < 0.98) { for (int k = 0; k < 6; k++) { float w = float(k) - 2.5; as += min(texture(espejo, uv + mv + vec2(ro * 0.5, w * 0.022 + ro)).rgb, vec3(3.0)); } as /= 6.0; }
		vec3 es_ = mix(as * (0.03 + 0.34 * fr) * min(mj, 1.0) * mix(1.0, 0.6, roce), min(ag, vec3(8.0)) * (0.09 + 0.86 * fr), ch); bri = es_;
	} else if (con_espejo < 0.5 || pos_m.y > 0.35) { bri = vec3(0.0); }
	float an = mix(0.016, 0.0030, ch); float al = mix(0.16, 0.020, ch);   // el asfalto estira el reflejo; el charco lo clava
	if (ras <= 0.0) for (int i = 0; i < n_luces; i++) {
		vec3 d = lp[i].xyz - pos_m; float dd = length(d); d /= dd; vec2 rh = normalize(r.xz + 1e-5); vec2 dh = normalize(d.xz + 1e-5); float az = rh.x * dh.y - rh.y * dh.x; az *= min(length(r.xz), length(d.xz)) ; float el = r.y - d.y; float de = step(0.0, dot(rh, dh));
		bri += lc[i] * exp(-az * az / an - el * el / al) * de / (1.0 + dd * dd * 0.006) * smoothstep(lp[i].w, lp[i].w * 0.5, dd);
	}
	float fza = mix(0.05 + 0.42 * fr, 0.5 + 0.5 * fr, ch) * max(min(mj, 1.0), 0.18) * mix(1.0, 0.75, roce) * clamp(lum * 2.2 + 0.05, 0.0, 1.0) * (1.0 - ch);   // sin reflejo de verdad, los charcos no pintan farolas: atravesaban paredes
#ifdef ULTRA
	EMISSION = ras > 0.0 ? bri : bri * fza * 0.25; if (length(on) > 0.0) { NORMAL = normalize((VIEW_MATRIX * vec4(n2, 0.0)).xyz); NORMAL_MAP_DEPTH = 0.0; }
	if (ch > 0.0) { ALBEDO = mix(c, vec3(0.80, 0.86, 0.92) * (0.045 + 0.80 * fr), ch); METALLIC = mix(METALLIC, 0.72 + 0.28 * fr, ch); ROUGHNESS = mix(ROUGHNESS, 0.03, ch); SPECULAR = mix(SPECULAR, 0.75, ch); }   // el agua hace de espejo, más cuanto más de lado
#else
	EMISSION = ras > 0.0 ? bri : bri * fza;
	if (ch > 0.0) { float es = n_charcos > 0 ? ch * (0.45 + 0.4 * fr) : ch; ALBEDO = mix(c, vec3(mix(0.05, 0.55, fr)), es); METALLIC = mix(METALLIC, 1.0, es); }
#endif
	if (ras > 0.0) { ALBEDO = mix(ALBEDO, c * 0.6, ch); METALLIC *= 1.0 - ch; SPECULAR = mix(SPECULAR * 0.4, 0.0, ch); }
#endif
}
void light() {   // luces en vivo: fogonazos, linterna y, en Ultra, las lámparas principales
#ifdef ULTRA
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0); DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float a = max(ROUGHNESS * ROUGHNESS, 0.006); float a2 = a * a; float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float lh = clamp(dot(LIGHT, h), 0.0, 1.0); float q = nh * nh * (a2 - 1.0) + 1.0; vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC); vec3 F = f0 + (1.0 - f0) * pow(1.0 - lh, 5.0);
	SPECULAR_LIGHT += F * min(a2 / (PI * q * q) * 0.25 / max(0.1, lh * lh * (ROUGHNESS + 0.5)), 24.0) * d * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
#else
	if (!LIGHT_IS_DIRECTIONAL) {
		float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0); DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
		vec3 h = normalize(LIGHT + VIEW); float a = max(ROUGHNESS * ROUGHNESS, 0.02); float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float q = nh * nh * (a * a - 1.0) + 1.0; SPECULAR_LIGHT += min(a * a / (PI * q * q), 10.0) * 0.04 * d * ATTENUATION * LIGHT_COLOR;
	}
#endif
}
