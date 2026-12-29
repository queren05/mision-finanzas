shader_type spatial;
// Resplandor de las lámparas en la bruma: siempre de cara, se apaga si algo la tapa por delante
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float parpadeo;
uniform float tiembla = 0.0;
uniform vec3 color : source_color = vec3(1.0);
uniform float fuerza = 1.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); VERTEX *= length(MODEL_MATRIX[0].xyz); VERTEX.z += 0.4; }
void fragment() { float r = length(UV * 2.0 - 1.0); float a = pow(max(0.0, 1.0 - r), 3.0) * 0.5 + pow(max(0.0, 1.0 - r * 3.4), 2.0); ALBEDO = color * a * fuerza * mix(1.0, parpadeo, tiembla); ALPHA = 1.0; }
