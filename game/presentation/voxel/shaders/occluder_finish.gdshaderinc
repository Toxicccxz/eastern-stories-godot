// Identical pigment and reflection on a crown and the leaves that part for a traveller.
uniform bool wash = false;

vec3 wash_verdure(vec3 colour) {
	float green = smoothstep(0.007, 0.16, colour.g - colour.r) * smoothstep(0.005, 0.145, colour.g - colour.b);
	return mix(colour, colour * vec3(0.75, 0.75, 0.99) + vec3(0.009, 0.021, 0.034), green);
}
