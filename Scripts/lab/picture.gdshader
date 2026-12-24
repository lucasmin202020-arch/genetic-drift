shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// A flat Blender picture hung in the 3D lab, facing the camera.
uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform float fade = 1.0;
void fragment() {
	vec4 t = texture(art, UV);
	ALBEDO = t.rgb * t.a * fade;
	ALPHA = t.a * fade;
}
