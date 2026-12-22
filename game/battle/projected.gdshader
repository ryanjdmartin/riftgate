// What stands on the projection's ground, made of its light (MAP LOOK's projection: a rock, a
// tree, a tower, the wall, the gate, a cache): projection_stands, the one
// definition of it.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://game/battle/projection.gdshaderinc"

uniform sampler2D tile : source_color, filter_nearest_mipmap, hint_default_white;
uniform vec3 tone : source_color = vec3(1.0);   // the material's own colour over its tile
uniform float lamp = 0.0;                       // 1: a light of its own (a window, a lamp), shown at the top of the ramp

void fragment() {
	float l = projection_luma(texture(tile, UV).rgb * tone);
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = projection_stands(l, edge, lamp, FRAGCOORD.xy);
}
