shader_type canvas_item;
render_mode blend_add, unshaded;

// The White Rhino's field, its light (EnforcerLayer's tether): mode 0 its beams (the two arms from the
// prongs and the one beam on from where they join to the Sprite), mode 1 the containment ring round the
// Sprite, a half at a time so the far half draws behind it, mode 2 the focus where the arms join.
// Added over what lies under it, as light is; field_shade.gdshader lays the dark under it so it reads
// on the bright grounds too. UV.x runs along the beam from the emitter, UV.y across it; on the
// ring, UV spans its quad, the ring at 1 of `pad`.

uniform vec4 tint : source_color = vec4(0.47, 0.957, 1.0, 1.0);
uniform int mode = 0;
uniform float reach = 1.0;      // the beam: the share of its length lit as it reaches; the ring: its snap, 0 to 1
uniform float fade = 1.0;
uniform float clock = 0.0;
uniform float span = 400.0;     // the beam's length in px, so its rings keep their spacing
uniform float near_w = 0.3;     // the beam's width at the emitter, a share of its width at the Sprite
uniform float half_dir = 1.0;   // the ring: +1 its near half, -1 its far half
uniform float pad = 1.35;       // the ring: the quad's half-size in radii

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float a = 0.0;
	float hot = 0.0;
	if (mode == 0) {
		float x = UV.x;
		float y = UV.y * 2.0 - 1.0;
		float w = mix(near_w, 1.0, x);
		float yy = y / w;
		float lit = 1.0 - smoothstep(reach - 0.03, reach + 0.001, x);
		float flick = 0.86 + 0.14 * noise(vec2(clock * 23.0, x * 3.0));
		// The core: thin and white-hot, its light a little unsteady.
		float core = exp(-yy * yy * 90.0) * (0.9 + 0.1 * noise(vec2(x * span * 0.06 - clock * 11.0, 1.7)));
		// The sheath: wider and turbulent, flowing out toward the Sprite.
		float flow = noise(vec2(x * span * 0.03 - clock * 3.0, yy * 1.7 + clock * 0.4));
		float sheath = exp(-yy * yy * 4.0) * (0.16 + 0.34 * flow);
		// Confinement rings running along it toward the Sprite, out of the emitter.
		float ph = fract(x * span / 52.0 - clock * 1.4);
		float ring = smoothstep(0.0, 0.05, ph) * (1.0 - smoothstep(0.05, 0.25, ph));
		ring *= exp(-yy * yy * 1.5) * 0.42 * smoothstep(0.0, 0.18, x);
		// The front, brighter while it reaches.
		float head = reach < 0.999 ? exp(-pow((x - reach) * span / 14.0, 2.0)) * exp(-yy * yy * 6.0) * 0.9 : 0.0;
		a = (core * 1.1 + sheath + ring + head) * lit * flick;
		hot = core;
	} else if (mode == 2) {
		// The focus: a white-hot knot where the arms join, unsteady as the core is.
		vec2 q = (UV - 0.5) * 2.0;
		float r = length(q);
		float knot = exp(-r * r * 16.0);
		float halo = exp(-r * r * 3.0) * 0.5;
		float flick = 0.82 + 0.18 * noise(vec2(clock * 17.0, 3.1));
		a = (knot * 1.3 + halo) * flick * reach;
		hot = knot;
	} else {
		vec2 p = (UV - 0.5) * 2.0 * pad;
		float r = length(p);
		float d = abs(r - mix(0.72, 1.0, reach));
		float line = exp(-d * d * 900.0);
		float glow = exp(-d * d * 40.0) * 0.35;
		float ang = atan(p.y, p.x);
		// Two highlights sweeping round it, and a shimmer along it.
		float sweep = pow(0.5 + 0.5 * cos(ang * 2.0 - clock * 2.4), 6.0) * 0.8;
		float shimmer = 0.85 + 0.15 * noise(vec2(ang * 4.0, clock * 6.0));
		float side = smoothstep(-0.06, 0.06, p.y * half_dir);
		a = (line + glow) * (1.0 + sweep) * shimmer * side * reach;
		hot = line;
	}
	a = clamp(a * fade, 0.0, 1.0);
	vec3 col = mix(tint.rgb, vec3(1.0), clamp(hot * 0.75, 0.0, 1.0));
	COLOR = vec4(col, a);
}
