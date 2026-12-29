shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
uniform float fuerza = 0.75;
void fragment() { float r = length(UV - 0.5) * 2.0; float a = smoothstep(1.0, 0.1, r); ALBEDO = vec3(1.0 - a * a * fuerza); }
