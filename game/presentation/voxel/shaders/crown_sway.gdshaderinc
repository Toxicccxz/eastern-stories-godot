// 树冠随风 (DECISIONS「风与落叶」): a tree's crown stirring on the map's wind (VoxelWind), in the vertex stage only,
// so nothing is moved for the renderer and the crown's shadow stirs with it. The trunk stays: a
// leaf is carried the further the higher it is over the root. The wind comes across the map in
// the same waves the meadow's grass bends to (meadow.gdshader: the same clock, direction and
// wave), so a gust is seen passing from tree to tree and through the grass between them.
// `sway` 0: this surface is no crown and stays as built.
uniform float sway = 0.0;
uniform float wind_clock = 0.0;
// 0 still air .. 1 a gale.
uniform float wind_strength = 0.0;
uniform vec2 wind_dir = vec2(0.8, 0.6);

vec3 crown_sway(mat4 model, vec3 vertex) {
	if (sway <= 0.0) {
		return vertex;
	}
	vec3 root = model[3].xyz;
	mat3 frame = mat3(model);
	// The leaf from the root, in the world's axes.
	vec3 leaf = frame * vertex;
	float reach = min(max(leaf.y, 0.0) / 3.0, 1.6);
	float lift = reach * sqrt(reach);
	float own = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2832;
	float wave = sin(wind_clock * 1.25 - dot(root.xz, wind_dir) * 0.6);
	float blow = wind_strength * (0.25 + 0.75 * smoothstep(-0.3, 1.0, wave));
	vec2 across = vec2(-wind_dir.y, wind_dir.x);
	// The lean under the wind and the tree's own rocking about it.
	float rock = sin(wind_clock * (0.9 + 0.2 * sin(own)) + own);
	float roll = sin(wind_clock * 0.7 + own * 1.7);
	vec2 push = wind_dir * (blow * 0.19 + rock * (0.014 + 0.046 * blow)) + across * roll * (0.006 + 0.02 * blow);
	vec3 moved = vec3(push.x, -blow * 0.03, push.y) * lift;
	// A gust changes the amplitude only. Multiplying elapsed time by the
	// changing wind would make the tufts jump further the longer we stay.
	float pace = wind_clock * 1.4;
	vec3 ripple = vec3(sin(dot(leaf, vec3(3.7, 2.1, 1.3)) + pace + own), sin(dot(leaf, vec3(1.9, 3.3, 2.7)) + pace * 1.3 + own), sin(dot(leaf, vec3(2.3, 1.1, 3.9)) + pace * 0.8 + own));
	moved += ripple * vec3(1.0, 0.55, 1.0) * (0.006 + 0.024 * blow) * min(reach * 1.4, 1.0);
	// Back into the crown's own frame (turned about the upright, scaled along its axes).
	return vertex + vec3(dot(frame[0], moved) / dot(frame[0], frame[0]), dot(frame[1], moved) / dot(frame[1], frame[1]), dot(frame[2], moved) / dot(frame[2], frame[2]));
}
