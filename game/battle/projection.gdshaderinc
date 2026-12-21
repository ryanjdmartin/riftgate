// The projection's light (MAP LOOK, a debug build's trial of the battlefield drawn as the briefing
// table draws its land: Settings.map_look): what the map is made of when it is made of light, one
// definition for the ground, the road, the falls and what stands on them. Colours as they show
// (the game's renderer writes them as given), the table's teal and its water's blue by eye.

// Land by how light its own picture is, 0 to 1: its dark stays near the bed's black, so the
// machines, the marks and the painting stand hot over it.
vec3 projection_land(float l) {
	return mix(vec3(0.015, 0.07, 0.085), vec3(0.15, 0.56, 0.5), clamp(l, 0.0, 1.0));
}

vec3 projection_water(float l) {
	return mix(vec3(0.02, 0.07, 0.30), vec3(0.16, 0.42, 0.95), clamp(l, 0.0, 1.0));
}

// The scan lines riding up the glass, as the table's ride up its land.
float projection_scan(vec2 frag) {
	return 0.84 + 0.16 * sin(frag.y * 1.7 - TIME * 3.0);
}

float projection_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}
