shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, depth_prepass_alpha;
uniform sampler2D tex_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
void fragment() { vec4 t = texture(tex_c, UV); ALBEDO = t.rgb * COLOR.rgb * pow(texture(luz, UV2).rgb, vec3(2.2)) * 4.0; ALPHA = clamp((t.a - 0.35) / max(fwidth(t.a), 0.001) + 0.5, 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.4; }
