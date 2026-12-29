shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color;
uniform float fuerza = 0.1;
varying vec3 vn;
void vertex() { vn = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() { float borde = abs(dot(normalize(vn), VIEW)); float y = 1.0 - UV.y; float cerca = smoothstep(0.6, 2.5, -VERTEX.z); ALBEDO = color.rgb * fuerza * pow(borde, 2.0) * y * y * cerca; }
