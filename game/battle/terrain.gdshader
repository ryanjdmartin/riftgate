// A terrain column's material: a tile from art/terrain sampled by world position, so the
// battlefield wears the same kind of texture as the units and the walls (decided 21
// September). Lit, with shadows. Water ripples: the sample drifts and the tone breathes. A
// chasm's rock and floor darken with depth (fade_below), so its bottom is barely seen.
shader_type spatial;
render_mode cull_disabled;

#include "res://game/battle/projection.gdshaderinc"

uniform sampler2D tile : source_color, filter_nearest, repeat_enable;
uniform float tile_world = 40.0;   // world units one tile covers
uniform float ripple = 0.0;        // 1 on water
uniform float lift = 1.0;          // brightness, since the tiles were tuned unlit
uniform float by_uv = 0.0;         // 1: the tile covers the hex exactly by its UVs (roads)
uniform float fade_below = 0.0;    // below 0: the colour darkens down to this depth (a chasm's walls and floor)
uniform float fade_floor = 1.0;    // how dark it is there, a share of the lit tone
uniform float projected = 0.0;     // 1: made of the projection's light (MAP LOOK), by the tile's lightness, a face that stands darker than a top; 2: what stands on it wearing this tile (a crag, a tower, rubble), drawn as every prop is (projection_stands)

varying vec3 wpos;
varying vec3 side;      // the surface's own way up, for the projection's faces
varying float depth;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	depth = VERTEX.y;   // the map's own height, ground at 0
}

void fragment() {
	vec2 uv = mix(vec2(wpos.x, wpos.z) / tile_world, UV, by_uv);
	float breathe = 1.0;
	if (ripple > 0.0) {
		uv += vec2(sin(TIME * 1.3 + wpos.z * 0.12), cos(TIME * 1.1 + wpos.x * 0.10)) * 0.025 * ripple;
		breathe = 1.0 + 0.07 * ripple * sin(TIME * 2.0 + wpos.x * 0.25 + wpos.z * 0.2);
	}
	float fade = fade_below < 0.0 ? mix(1.0, fade_floor, clamp(depth / fade_below, 0.0, 1.0)) : 1.0;
	ALBEDO = min(texture(tile, uv).rgb * lift * breathe * fade, vec3(1.0));
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	if (projected > 0.5) {
		float l = projection_luma(texture(tile, uv).rgb);
		float shade = lift / 1.35;   // the scenery's step darker (Map3D.SCENERY_SHADE), kept
		vec3 c = ripple > 0.0 ? projection_water(l * 1.7) * breathe : projection_land(l * 1.25 * shade + (fade_below < 0.0 ? 0.22 : clamp((wpos.y + 12.0) / 70.0, 0.0, 1.0) * 0.3)) * (0.55 + 0.45 * shade);
		float face = 1.0 - smoothstep(0.45, 0.8, abs(normalize(side).y));
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		// A chasm is a gorge under the projection, its walls and floor seen to the bottom (Ryan, 22
		// December: "they should look like gorges still - it's the sprite world that has the black
		// chasm"), so its depth takes half the dark the lit ground's does.
		float deep = fade_below < 0.0 ? mix(1.0, 0.78, clamp(depth / fade_below, 0.0, 1.0)) : 1.0;
		EMISSION = c * mix(1.0, fade_below < 0.0 ? 0.6 : 0.42, face) * deep * projection_scan(FRAGCOORD.xy);
		if (projected > 1.5) {
			EMISSION = projection_stands(l, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, FRAGCOORD.xy);
		}
	}
}
