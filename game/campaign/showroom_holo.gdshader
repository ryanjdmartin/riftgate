shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

// A thing for sale, projected: a body of light, bright where it turns away from the eye and
// thin where it faces it, scan lines riding up it and a projector's flicker.

uniform vec4 tint : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform float gain = 1.0;
uniform float lines = 90.0;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	float scan = 0.72 + 0.28 * sin(height * lines - TIME * 3.0);
	float flicker = 0.95 + 0.05 * sin(TIME * 31.0);
	ALBEDO = tint.rgb * (0.07 + edge * 0.6) * scan * flicker * gain;
}
