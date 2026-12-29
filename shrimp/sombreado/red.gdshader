shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : filter_linear, repeat_disable;
void fragment() { vec4 c = texture(tex_c, UV); ALPHA = smoothstep(0.25, 0.6, c.a); ALPHA_SCISSOR_THRESHOLD = 0.4; ALBEDO = c.rgb * COLOR.rgb * (pow(texture(luz, UV2).rgb, vec3(2.2)) * 10.0 + 0.14); }
