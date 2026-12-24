shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// Flood water inside a round dish. The mesh is a flat square lying in the dish.
//   from   which way the water comes from, in floor directions
//   level  0 = dry, 1 = the whole dish
uniform vec2 from = vec2(-1.0, 0.0);
uniform float level = 0.0;
varying vec2 spot;            // -1 to 1 across the dish

void vertex() {
	spot = VERTEX.xz;
}

float ripple(vec2 p, float t) {
	float a = sin(p.x * 9.0 + p.y * 5.0 + t * 1.7);
	float b = sin(p.x * -6.0 + p.y * 11.0 - t * 1.3);
	float c = sin(p.x * 14.0 - p.y * 4.0 + t * 2.1);
	return (a + b + c) / 3.0;
}

void fragment() {
	if (length(spot) > 0.985) {
		discard;
	}
	vec2 side = vec2(-from.y, from.x);
	float along = dot(spot, side);
	float wave = sin(along * 13.0 + TIME * 3.4) * 0.018 + sin(along * 29.0 - TIME * 4.6) * 0.009;
	// how far this point is behind the water's front
	float behind = level * 2.0 - (1.0 - dot(spot, from)) + wave;
	if (behind < 0.0) {
		discard;
	}
	float r = ripple(spot * 1.6, TIME);
	vec3 deep = vec3(0.02, 0.20, 0.62);
	vec3 shallow = vec3(0.12, 0.60, 0.95);
	vec3 c = mix(shallow, deep, smoothstep(0.0, 0.7, behind));
	c += vec3(0.55, 0.85, 1.0) * smoothstep(0.55, 0.95, r) * 0.40;
	float foam = 1.0 - smoothstep(0.012, 0.05 + 0.02 * r, behind);
	float second = smoothstep(0.02, 0.0, abs(behind - 0.13 - 0.02 * r)) * 0.35;
	c = mix(c, vec3(0.95, 0.99, 1.0), clamp(foam + second, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = mix(0.62, 0.95, foam);
}
