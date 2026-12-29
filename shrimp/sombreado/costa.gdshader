shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
void vertex() { }
void fragment() { vec4 c = texture(tex, UV); ALBEDO = c.rgb * 0.95; ALPHA = c.a * smoothstep(0.0, 0.03, UV.y); }
