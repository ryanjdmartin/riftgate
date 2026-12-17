shader_type spatial;
render_mode unshaded, cull_disabled;

// The briefing table's projection: ground made of light. A surface's colour is its vertex colour
// and its UV says where on it a fragment lies: x runs from 0 at a cell's middle to 1 at its rim,
// which is drawn bright, and is 2 on a cell's side, where y runs from 0 at its foot to 1 at its
// top. Scan lines ride up the whole of it and it flickers a little, as a projection does.

uniform float gain = 1.0;
uniform float rim_gain = 1.7;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float side = step(1.5, UV.x);
	float rim = smoothstep(0.78, 0.96, UV.x) * (1.0 - side);
	float scan = 0.8 + 0.2 * sin(height * 240.0 - TIME * 2.6);
	float flicker = 0.965 + 0.035 * sin(TIME * 29.0);
	vec3 top = COLOR.rgb * (0.82 + rim * rim_gain);
	vec3 wall = COLOR.rgb * (0.22 + 0.5 * UV.y);
	ALBEDO = mix(top, wall, side) * scan * flicker * gain;
}
