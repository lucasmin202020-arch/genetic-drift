// How a jelly blob bends. Shared by its body and its eyes so they move as one.
// Everything is in blob units: 1 = the blob's radius, y is up from the dish floor.
//
// Every blob of one color is drawn in a single go (a MultiMesh), so what makes
// each one different travels with the instance. BlobView packs it, this unpacks:
//   COLOR.xy   squash: how much, times the cos and sin of twice its direction
//   COLOR.z    stretch upward
//   CUSTOM.xy  lean over the floor
vec3 jelly(vec3 p, vec4 bend, vec2 tip) {
	float amount = length(bend.xy);
	float dir = amount > 0.0005 ? 0.5 * atan(bend.y, bend.x) : 0.0;
	vec2 along = vec2(cos(dir), sin(dir));
	vec2 side = vec2(-along.y, along.x);
	float a = dot(p.xz, along) * (1.0 + amount);
	float b = dot(p.xz, side) * (1.0 - amount * 0.55);
	float puff = 1.0 - bend.z * 0.45;
	vec3 q;
	q.xz = (along * a + side * b) * puff;
	q.y = p.y * (1.0 + bend.z);
	q.xz += tip * p.y * p.y * 0.8;
	return q;
}
