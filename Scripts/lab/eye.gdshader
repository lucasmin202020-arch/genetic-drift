shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
// A wet eyeball. The mesh holds every eye of one blob: VERTEX is a point on a
// unit ball, CUSTOM0 says where on the blob that ball sits and how big it is.
//   COLOR.w    how far the eyelid is shut, plus 2 for every step of grey
//   CUSTOM.zw  where it looks
#include "jelly_deform.gdshaderinc"
uniform sampler2D ball : filter_linear_mipmap, repeat_disable;
uniform sampler2D iris : filter_linear_mipmap, repeat_disable;
uniform sampler2D shine : filter_linear_mipmap, repeat_disable;
uniform vec3 lid = vec3(0.8, 0.2, 0.2);
varying flat vec4 look;       // xy: where it looks, z: eyelid, w: grey

void vertex() {
	vec4 more = INSTANCE_CUSTOM;
	VERTEX = jelly(CUSTOM0.xyz, COLOR, more.xy) + VERTEX * CUSTOM0.w;
	float grey = floor(COLOR.w * 0.5 + 0.001);
	look = vec4(more.zw, clamp(COLOR.w - grey * 2.0, 0.0, 1.0), grey / 15.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 g = normalize(vec3(look.xy, 1.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), g));
	vec3 up = cross(g, side);
	vec2 q = vec2(dot(n, side), dot(n, up));
	float d = length(q);
	if (dot(n, g) < 0.0) { d = 2.0; }
	float soft = fwidth(d) + 0.01;
	vec3 c = texture(ball, n.xy * vec2(0.48, -0.48) + 0.5).rgb;
	c = mix(c, c * vec3(0.72, 0.70, 0.78), smoothstep(0.80, 1.0, 1.0 - n.z));
	float ir = 0.70;
	vec3 iris_c = texture(iris, clamp(q / ir * vec2(0.5, -0.5) + 0.5, 0.0, 1.0)).rgb;
	iris_c *= 0.75 + 0.55 * smoothstep(0.5, -0.6, q.y / ir);
	c = mix(iris_c, c, smoothstep(ir - soft, ir + soft, d));
	float pu = 0.40;
	c = mix(vec3(0.012, 0.012, 0.02), c, smoothstep(pu - soft, pu + soft, d));
	// eyelid slides down with the blob's own colour
	float cut = mix(1.15, -1.15, look.z);
	float shut = smoothstep(cut - 0.05, cut + 0.05, n.y + n.x * n.x * 0.15);
	c = mix(c, lid * (0.65 + 0.5 * n.y + 0.2 * n.z), shut);
	vec2 h = n.xy - vec2(-0.30, 0.40);
	c += (1.0 - shut) * (smoothstep(0.17, 0.13, length(h * vec2(1.0, 1.25))) + 0.55 * smoothstep(0.08, 0.05, length(n.xy - vec2(0.30, -0.34))));
	c += texture(shine, n.xy * vec2(0.47, -0.47) + 0.5).rgb * 0.35;
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(grey) * vec3(0.55, 0.6, 0.72), look.w);
	ALBEDO = c;
}
