// What stands on the projection's ground, made of its light (MAP LOOK's projection: a rock, a
// tree, a tower, the wall, the gate, a cache): its own picture's lightness in the land's teal,
// its edges turned from the eye brighter, as a shape of light shows its rim.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://game/battle/projection.gdshaderinc"

uniform sampler2D tile : source_color, filter_nearest_mipmap, hint_default_white;
uniform vec3 tone : source_color = vec3(1.0);   // the material's own colour over its tile
uniform float lamp = 0.0;                       // 1: a light of its own (a window, a lamp), shown at the top of the ramp
uniform float rim = 0.55;

void fragment() {
	float l = max(projection_luma(texture(tile, UV).rgb * tone) * 1.6 + 0.3, lamp);
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = projection_land(l + edge * rim) * (1.0 + lamp * 0.6) * projection_scan(FRAGCOORD.xy);
}
