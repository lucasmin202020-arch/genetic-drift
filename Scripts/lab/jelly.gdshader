shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
// The blob's body. "skin" is a path traced Blender picture of this exact mesh,
// projected back onto it. The highlights are live, so they slide when it wobbles.
//   COLOR.w   ripple strength
//   CUSTOM.z  how grey (dying) and how burnt, packed into one number
//   CUSTOM.w  brightness
#include "jelly_deform.gdshaderinc"
uniform sampler2D skin : filter_linear_mipmap, repeat_disable;
uniform sampler2D shine : filter_linear_mipmap, repeat_disable;
uniform vec3 deep = vec3(1.0);      // the color-blind switch: multiply
uniform vec4 pale = vec4(0.0);      // and wash toward a lighter color
varying vec3 body;
varying flat vec3 mood;       // brightness, grey, burnt

void vertex() {
	body = VERTEX;
	vec4 bend = COLOR;
	vec4 more = INSTANCE_CUSTOM;
	float phase = TIME * 14.0 + float(INSTANCE_ID) * 1.7;
	float wave = bend.w * sin(body.y * 5.0 + body.x * 3.0 - phase) * smoothstep(0.02, 0.5, body.y);
	VERTEX = jelly(VERTEX, bend, more.xy) + NORMAL * wave;
	vec3 n = NORMAL;
	n.y /= max(0.4, 1.0 + bend.z);
	n -= vec3(1.8, 3.0, 0.0) * bend.w * cos(body.y * 5.0 + body.x * 3.0 - phase);
	n.xz -= more.xy * n.y * 0.6;
	NORMAL = normalize(n);
	float packed = floor(more.z + 0.5);
	mood = vec3(more.w, floor(packed / 32.0) / 31.0, mod(packed, 32.0) / 31.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	n.xy += 0.055 * vec2(sin(body.x * 7.0 + body.y * 5.0), sin(body.y * 8.0 - body.z * 6.0));
	n = normalize(n);
	vec3 c = texture(skin, UV).rgb * mood.x * deep;
	c = mix(c, pale.rgb * (0.30 + 0.95 * dot(c, vec3(0.3, 0.59, 0.11))), pale.a);
	float edge = pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0);
	c += c * edge * 0.55;
	vec3 s = texture(shine, n.xy * vec2(0.47, -0.47) + 0.5).rgb;
	c += s * 0.92;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.26 + g * 0.72) * vec3(0.70, 0.78, 0.94), mood.y);
	c = mix(c, vec3(0.05, 0.03, 0.03) + s * 0.3, mood.z);
	ALBEDO = c;
}
