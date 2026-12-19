shader_type spatial;

// The showroom's polished black floor: the room seen again in it. `mirror` is the hall drawn
// from under the floor (Showroom's second eye), read at the same place on the glass, upside
// down; it shows faintly straight down and strongly at a glancing look, as polish does.

uniform sampler2D mirror : source_color, filter_linear;
uniform vec3 base : source_color = vec3(0.012, 0.013, 0.016);
uniform float shine_down = 0.3;
uniform float shine_glance = 0.95;

void fragment() {
	float glance = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = base;
	ROUGHNESS = 0.6;
	SPECULAR = 0.0;
	EMISSION = texture(mirror, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y)).rgb * mix(shine_down, shine_glance, glance);
}
