shader_type canvas_item;
// Darkens everything except one rounded window, with a glowing rim around it.
uniform vec2 area = vec2(1152.0, 648.0);
uniform vec4 hole = vec4(0.0);          // x, y, width, height in pixels
uniform float radius = 18.0;
uniform float dim = 0.72;
uniform float pulse = 0.0;
uniform vec4 rim : source_color = vec4(1.0, 0.76, 0.30, 1.0);

void fragment() {
	vec2 p = UV * area;
	vec2 half_size = hole.zw * 0.5;
	float r = min(radius, min(half_size.x, half_size.y));
	vec2 q = abs(p - hole.xy - half_size) - half_size + r;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	float on = step(1.0, hole.z);
	float dark = mix(1.0, smoothstep(-0.5, 1.0, d), on);
	float line = on * smoothstep(3.4, 2.2, abs(d - 1.5));
	float glow = on * step(0.0, d) * exp(-d / (9.0 + 7.0 * pulse)) * (0.35 + 0.30 * pulse);
	vec3 col = mix(vec3(0.004, 0.025, 0.075), rim.rgb, clamp(line + glow, 0.0, 1.0));
	COLOR = vec4(col, max(dark * dim, max(line, glow * 0.9)));
}
