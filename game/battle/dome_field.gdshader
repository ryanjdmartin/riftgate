shader_type canvas_item;
render_mode blend_disabled;   // the picture keeps its own alpha, and the map mixes it over the field

// The rift's shell as a field of pixels (ShellLooks' dome; Ryan, 24 December: "more of a pixelated
// energy field that shreds out at the top as it curves over, so it doesn't actually cover the rift
// visually"): squares laid on the dome's own surface, so their rows run round it and their files up its
// ribs. The sheet of them climbs from its foot, whole low down; as it curves over it loses them, in
// strips and then one by one, each flaring as it comes loose and dimming as it is carried on.
//
// The mesh is drawn into a picture a texel a design pixel, on the map's own grid. UV is where a texel
// lies on the sheet, in map pixels: along its foot, and up from it (below nothing, the ground its foot
// lights); COLOR's red is how far its rib is on its way over, nothing at the foot and one at its end,
// or sooner in front of what stands inside, which is seen over it.

uniform float t = 0.0;        // seconds, in the field's own steps (ShellLooks.DOME_TICK)
uniform float ends[8];        // where along the foot each of the seven's stretches starts, and the last one ends; past them it stands behind the rift, no hex's
uniform float gone[7];        // seconds since a Fracture took a stretch, below nothing while it stands
uniform float flare = 0.24;   // of them, the flare before it gives (ShellLooks.FLARE_S)
uniform float fall = 0.7;     // and the whole change (ShellLooks.FALL_S)
uniform float worn = 0.0;     // how much of the way to the Rupture its Fractures have brought it, 0 to 1: all of it thins
uniform float burst = -1.0;   // how far through the Rupture, 0 to 1, below nothing while the seal stands
uniform vec4 inks[6];         // the rift's own, dark to white

const float TILE = 11.0;      // map pixels from one square to the next, along the foot and up it
const float CLIMB = 16.0;     // map pixels a second the sheet climbs

varying float over;
varying vec2 at;

void vertex() {
	over = COLOR.r;
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(mod(p, 512.0), vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Bayer 4x4 threshold, 0..1 (bleed.gdshader's).
float bayer(vec2 p) {
	ivec2 c = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[c.y * 4 + c.x]) + 0.5) / 16.0;
}

// Seconds since a Fracture took the stretch a square stands on, or below nothing while it stands.
float taken(float u) {
	if (u < ends[0]) {
		return -1.0;
	}
	for (int i = 0; i < 7; i++) {
		if (u < ends[i + 1]) {
			return gone[i];
		}
	}
	return -1.0;
}

void fragment() {
	float grain = bayer(floor(at));
	float up = max(UV.y, 0.0);
	vec2 q = vec2(UV.x, up - t * CLIMB) / TILE;
	vec2 cell = floor(q);
	vec2 off = abs(fract(q) - 0.5) * 2.0;
	// Where the sheet is seen edge on its squares are slivers under a texel: they run together there.
	float thin = max(length(vec2(dFdx(UV.x), dFdy(UV.x))), length(vec2(dFdx(UV.y), dFdy(UV.y)))) / TILE;
	float edge_on = smoothstep(0.45, 0.8, thin);
	float own = hash(cell);
	// Read at the square's middle, so it goes whole; a stretch ends ragged, a square either way.
	float mid = (cell.y + 0.5) * TILE + t * CLIMB;
	float high = clamp(over * mid / max(up, 2.0), 0.0, 1.0);
	float age = taken((cell.x + 0.5) * TILE + (hash(cell + 21.0) - 0.5) * 26.0);
	float lit = age >= 0.0 ? 1.0 - smoothstep(flare * 0.5, flare * 1.5, age) : 0.0;
	float lost = age >= 0.0 ? smoothstep(flare + own * 0.25, fall + own * 0.25, age) : 0.0;
	float blown = max(burst, 0.0);
	if (burst >= 0.0) {
		lit = max(lit, 1.0 - smoothstep(0.1, 0.4, blown));
	}
	if (UV.y < 0.0) {
		// The light its foot throws on the ground before it.
		if ((0.6 + UV.y / 24.0) * (1.0 - 0.6 * lost) * (1.0 - smoothstep(0.0, 0.3, blown)) < grain) {
			discard;
		}
		COLOR = vec4(inks[2].rgb, 0.55);
	} else {
		// How much of the sheet is left at this square. Of a stretch a Fracture took, embers along the foot.
		float left = 0.42 * noise(vec2(cell.x * 0.6, cell.y * 0.14)) + 0.22 * noise(vec2(cell.x * 0.13 + 9.0, t * 0.35)) + 0.36 * own;
		left -= 0.5 * smoothstep(0.36, 0.7, high) + 0.42 * smoothstep(0.66, 1.0, high);
		left -= worn * (0.12 + 0.7 * high) + lost * 0.022 * mid + smoothstep(0.12, 0.9, blown) * (0.75 + 0.5 * own);
		if (left <= 0.0) {
			discard;
		}
		// Each square brightens and dims in its own time, some of them out; rings of light climb through
		// them all from the foot, a sharp crest and a long fall behind.
		float beat = 0.5 + 0.5 * sin(t * (1.6 + 2.6 * hash(cell + 3.0)) + 40.0 * own);
		beat = mix(beat, 0.25 + 0.5 * grain, edge_on);
		float ring = pow(fract(up / 66.0 - t * 0.6 + 0.4 * noise(vec2(UV.x / 70.0, t * 0.2))), 7.0);
		float glow = 0.1 + 0.42 * beat + 0.8 * exp(-up / 7.0) + 0.62 * ring;
		glow += (left < 0.13 && high > 0.36 ? 0.34 : 0.0) - 0.3 * smoothstep(0.7, 1.0, high);
		glow = mix(glow, 0.2 + 0.42 * beat + 0.4 * step(0.93, hash(cell + floor(t * 5.0))), lost) + 0.9 * lit;
		float size = 0.8 - 0.36 * max(smoothstep(0.42, 0.95, high), lost * 0.25) + edge_on;
		if (max(off.x, off.y) < size && glow > 0.18) {
			float level = clamp(floor(glow * 5.0 + 0.45), 1.0, 5.0);
			COLOR = vec4(inks[int(level)].rgb, level < 1.5 ? 0.85 : 1.0);
		} else if ((1.0 - smoothstep(0.12, 0.6, high)) * (1.0 - 0.6 * worn) * (1.0 - lost) * (1.0 - smoothstep(0.1, 0.4, blown)) > grain) {
			// Between them, and where one is out, the field's own dark charge.
			COLOR = vec4(inks[0].rgb, 0.6);
		} else {
			discard;
		}
	}
}
