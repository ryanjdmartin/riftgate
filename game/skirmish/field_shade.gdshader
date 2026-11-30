shader_type canvas_item;

// The dark the White Rhino's field rides (EnforcerLayer's tether): a soft shade under the beam and its
// ring, so the light over it reads on the bright grounds (Palette.FIELD fails bare on the Waste's sand)
// as the light itself reads on the dark ones. The same shapes as field_glow.gdshader, mixed, never added.

uniform vec4 shade : source_color = vec4(0.03, 0.08, 0.1, 1.0);
uniform int mode = 0;
uniform float reach = 1.0;
uniform float fade = 1.0;
uniform float near_w = 0.3;
uniform float half_dir = 1.0;
uniform float pad = 1.35;
uniform float depth = 0.42;     // how dark at its middle

void fragment() {
	float a = 0.0;
	if (mode == 0) {
		float x = UV.x;
		float y = UV.y * 2.0 - 1.0;
		float w = mix(near_w, 1.0, x);
		float yy = y / w;
		float lit = 1.0 - smoothstep(reach - 0.03, reach + 0.001, x);
		a = exp(-yy * yy * 3.0) * lit;
	} else if (mode == 2) {
		vec2 q = (UV - 0.5) * 2.0;
		a = exp(-dot(q, q) * 2.5) * reach;
	} else {
		vec2 p = (UV - 0.5) * 2.0 * pad;
		float r = length(p);
		float d = abs(r - mix(0.72, 1.0, reach));
		a = exp(-d * d * 60.0) * smoothstep(-0.06, 0.06, p.y * half_dir) * reach;
	}
	COLOR = vec4(shade.rgb, clamp(a * depth * fade, 0.0, 1.0));
}
