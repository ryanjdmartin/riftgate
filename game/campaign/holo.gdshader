shader_type spatial;
render_mode unshaded, cull_disabled;

// The briefing table's projection: ground made of light. A surface's colour is its vertex colour,
// as written: the Compatibility renderer the game runs on shows a colour as it is given, so none is
// made linear first (one that is shows darker and its weaker channels gone). Its UV says where on
// it a fragment lies: x runs from 0 at a cell's middle to 1 at its rim, which a mark draws bright
// (rim_gain), and is 2 on a cell's side, where y runs from 0 at its foot to 1 at its top. The
// land's tops wear the battle's own ground tiles as a grain of light (grain, a layer a ground, by
// UV2.x; below 0 for none, as the rift's ground is flat). Scan lines ride up the whole of it and it
// flickers a little, as a projection does.

uniform float gain = 1.0;
uniform float rim_gain = 1.7;
uniform float grain_gain = 0.0;       // 1: a tile's own lightness over its mean, about the colour
uniform float grain_metres = 0.3;     // metres of the bed one tile covers
uniform sampler2DArray grain : filter_nearest_mipmap, repeat_enable;

varying float height;
varying vec2 ground;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = w.y;
	ground = w.xz;
}

void fragment() {
	float side = step(1.5, UV.x);
	float rim = smoothstep(0.78, 0.96, UV.x) * (1.0 - side);
	float scan = 0.8 + 0.2 * sin(height * 240.0 - TIME * 2.6);
	float flicker = 0.965 + 0.035 * sin(TIME * 29.0);
	float tex = 1.0;
	if (grain_gain > 0.0 && UV2.x >= 0.0) {
		tex = 1.0 + grain_gain * (texture(grain, vec3(ground / grain_metres, UV2.x)).r * 2.0 - 1.0);
	}
	vec3 top = COLOR.rgb * (0.82 + rim * rim_gain) * tex;
	vec3 wall = COLOR.rgb * (0.22 + 0.5 * UV.y);
	ALBEDO = mix(top, wall, side) * scan * flicker * gain;
}
