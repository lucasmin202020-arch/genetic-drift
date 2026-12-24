shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// The soft shadow and colored glow under every blob, painted by Blender.
//   COLOR.w  how strong
uniform sampler2D art : filter_linear_mipmap, repeat_disable;
varying flat float strong;
void vertex() {
	strong = COLOR.w;
}
void fragment() {
	vec4 t = texture(art, UV);
	ALBEDO = t.rgb * t.a * strong;
	ALPHA = t.a * strong;
}
