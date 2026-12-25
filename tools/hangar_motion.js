/* The hangar page's Models tab (the Animation tab of 3 October, merged into it): a machine's idle
   acts, its gait and its cornering, played from the same sidecar the game reads (art/models/<id>.rig.json, written
   by tools/lowforge from models_low.py) on the same glTF (art/models/<id>.glb, published as
   JSON). Published beside the page as hangar/motion.js, the models and sidecars as
   hangar/models/<id>.model.json and <id>.rig.json (tools/hangar_data.py prints the map).

   The motion is a port of game/ui/mech_rig.gd (MechRig: curve, cycle_curve, the acts and
   their servos, the strikes, drive and its gait) and of Map3D._corner (the facing against the path). Keep the
   two in step: a change to the rig's maths lands here in the same commit. The look is this
   page's own (three.js, the models' tiles, flat light); the game is the judge of the look.

   Angles are authored in the machine's terms: pitch about the axle line (+ raises the
   forward end), yaw about up (+ turns left), roll about forward (+ drops the right side).
   The glTF's forward is -Z, so a roll of r is rotation.z = -r and a slide (dx right, dy
   forward, dz up) is (dx, dz, -dy), as in Godot. Euler order YXZ, Godot's. */
(function () {
"use strict";
const THREE_URLS = [
  "https://cdn.jsdelivr.net/npm/three@0.128.0/build/three.min.js",
  "https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js",
  "https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/controls/OrbitControls.js",
];

// ---------------------------------------------------------------- the rig (MechRig's numbers)
const RECOIL_SLIDE = 1.5;   // MechRig: world units a gun that only runs in and out of its port kicks back on a shot
const COUNT_RISE = 0.08, COUNT_FALL = 0.35, COUNT_DEBUG_PERIOD = 1.0;   // MechRig: a count display's part lighting and fading, and the beat it counts to with no fight to count (RIFTGATE_COUNT_DEBUG's)
const SPIN_HELD_EASE = 0.45;   // MechRig: seconds a status's spin takes to come up to speed and to run down
const PARK_TIME = 0.3;   // MechRig: seconds a locked spin takes to park on its next step ahead
const GAP_MIN = 6.0, GAP_MAX = 12.0, GAP_DEBUG = 0.4, WAIT_TICK_MAX = 0.1;   // MechRig: a long frame spends at most this much of the gap
const MOVE_REF_SPEED = 150.0, MOVE_BLEND_IN = 0.25, MOVE_BLEND_OUT = 0.35;
const ROCK_ACCEL = 200.0, BANK_TURN = 1.2, DRIFT_UNITS = 12.0;
const AIM_JUMP = 0.5, PATH_TURN_MOST = 6.0, PATH_SHARE = 2.0;   // MechRig: its aim's step as a move begins or ends, and the fastest its path's turn and its own are read
const STEER_EASE = 0.12;   // MechRig: seconds a steered joint takes to follow the turn, its servo
const PIVOT_STEP = 0.35, PIVOT_CAP = 0.75, PIVOT_FADE = 20.0, PIVOT_MIN = 0.15, BANK_SPEED = 37.5;   // MechRig: turning in place steps the legs round, never faster than PIVOT_CAP of its speed (the twenty-first notes; three quarters in the twenty-second); nothing banks standing (the twentieth)
const TAKEOFF_FADE = 0.4, LANDING_FADE = 0.25, LANDING_FINISH = 0.25, TURN_BLEND_OUT = 0.25, PIVOT_RISE = 0.7, PIVOT_SWING = 1 / 3, PIVOT_SLOPE = 1.5;   // MechRig: a gait's takeoff hands over to it from this share of its length, its landing takes over over its first share, one cut short finishes standing over that many seconds, and stepping round on the spot by a turn option gives way as it rolls, eased in and out (Ryan, 3 December: "Make it step into the dash"; 5 December: "Macaque takeoff could be a bit smoother")
const HEFT_DEFAULT = 0.12, DAMPING = 0.7, STEP = 1 / 60;   // the servos (MechRig._follow) and the longest step anything advances by
const SLIDE_RATE_SNAP = 12.0, SLIDE_RATE_FULL = 2.2, STRAFE_TURN_RATE = 6.0, REST_TURN_BASE = 0.5, REST_TURN_PER_HEX = 0.38, REST_TURN_ACCEL = 8.0;   // Map3D
const OVERSTEER_AHEAD = 0.4, OVERSTEER_GAIN = 1.4, OVERSTEER_MAX = 1.45, OVERSTEER_RATE = 7.0, OVERSTEER_WINDOW = 0.5;   // Map3D: the nose leads the path into a corner, from the heading a moment ahead
const DRIFT_AHEAD = 0.35, DRIFT_WINDOW = 1.4, DRIFT_RATE = 4.5, DRIFT_MAX = 1.55, DRIFT_GAIN = 2.0;   // Map3D: the same for a drifter, eased into its kick-out (Map3D.oversteer_ease)
const oversteerEase = (over) => clamp((over - 0.5) / 1.0, 0, 1);
const oversteerAhead = (over) => lerp(OVERSTEER_AHEAD, DRIFT_AHEAD, oversteerEase(over));
const oversteerWindow = (over) => lerp(OVERSTEER_WINDOW, DRIFT_WINDOW, oversteerEase(over));
const oversteerRate = (over) => lerp(OVERSTEER_RATE, DRIFT_RATE, oversteerEase(over));
const oversteerMax = (over) => lerp(OVERSTEER_MAX, DRIFT_MAX, oversteerEase(over));
const oversteerGain = (over) => lerp(OVERSTEER_GAIN, DRIFT_GAIN, oversteerEase(over));
// Map3D.oversteer_lead: eased toward the limit, never stopped at it hard.
const oversteerLead = (turnAhead, over) => oversteerMax(over) * Math.tanh(turnAhead * oversteerGain(over) * over / oversteerMax(over));
// Map3D.turn_toward: a critically damped spring turning the facing toward `want`, its natural
// frequency twice the first-order rate so it lags as long, so the turn rate eases in and out and
// a corner's start never jolts the nose. Returns [facing, turn rate].
const TURN_RATE_MAX = 5.0, TURN_ACCEL_MAX = 30.0;   // Map3D: the turn rate and its change, capped
const SETOFF_S = 0.5;   // Map3D: a move's set-off eases the aim from the facing it stood at onto the path (setoff_aim)
const SETOFF_EASE = 0.15;   // Map3D: it turns onto its way first, at the pace a standing machine turns (9 December), its move holding at its start until it faces it (11 December)
const setoffTurn = (angle, pace) => Math.abs(angle) / (pace * (1 - SETOFF_EASE));
const turnPace = (hexes) => REST_TURN_BASE + REST_TURN_PER_HEX * hexes;   // Map3D.turn_pace: the pace a standing machine turns at, by the hexes a second it moves at full speed
const setoffAim = (from, t, want, dur = SETOFF_S, first = null) => {
  const u = clamp(t / Math.max(0.05, dur), 0, 1), ramp = 2 * SETOFF_EASE * (1 - SETOFF_EASE);
  const s = u < SETOFF_EASE ? u * u / ramp : u > 1 - SETOFF_EASE ? 1 - (1 - u) * (1 - u) / ramp : (u - 0.5 * SETOFF_EASE) / (1 - SETOFF_EASE);
  let turn = wrapPi(want - from);
  if (first !== null && Math.abs(turn - first) > Math.PI) turn += Math.sign(first) * 2 * Math.PI;   // the way round it first went (Map3D.setoff_aim)
  return from + turn * s;
};
function turnToward(facing, vel, want, rate, dt) {
  const w = 2 * rate, n = Math.max(1, Math.ceil(dt * w / 0.25)), h = dt / n;
  for (let i = 0; i < n; i++) {
    const acc = clamp(wrapPi(want - facing) * w * w - 2 * w * vel, -TURN_ACCEL_MAX, TURN_ACCEL_MAX);
    vel = clamp(vel + acc * h, -TURN_RATE_MAX, TURN_RATE_MAX); facing += vel * h;
  }
  return [facing, vel];
}
// Map3D.turn_steady: a standing machine's turn to its facing, at one pace however far it has to go, eased in and out.
function turnSteady(facing, vel, want, pace, dt) {
  const n = Math.max(1, Math.ceil(dt / 0.01)), h = dt / n;
  for (let i = 0; i < n; i++) {
    const left = wrapPi(want - facing), go = Math.sign(left) * Math.min(pace, Math.sqrt(2 * REST_TURN_ACCEL * Math.abs(left)));
    vel = vel < go ? Math.min(go, vel + TURN_ACCEL_MAX * h) : Math.max(go, vel - TURN_ACCEL_MAX * h);
    if (Math.abs(left) < 1e-3 && Math.abs(vel) * h >= Math.abs(left)) { facing += left; vel = 0; } else facing += vel * h;
  }
  return [facing, vel];
}
const GLOW_PAGE = 1.8;   // a lit part's light at rest, the game's (MechView3D.toon), shown as the phone shows it (PHONE_GLOW)
// A lit part's colour as the phone shows it (Ryan, 29 October: the Polar Bear's new vent glow looked
// "the same" here). The game's renderer (gl_compatibility, the phone's and the desk's) lights in sRGB
// space: a lit tile shows as the tile as stored times its light, each channel clipped at one (measured
// from its renders), the light first eased by the power 1/2.2 so a flare holds its colour (MechRig.light;
// Ryan, 30 October: "white doesn't really sell" hot). This page lights in linear space and would decode
// the tile first, crushing a dark tile the game multiplies up to its colour (the vents' heat showed dull
// brown), so a lit part takes the game's colour and only then goes into this page's linear light.
const PHONE_GLOW = `#ifdef USE_EMISSIVEMAP
  totalEmissiveRadiance = sRGBToLinear(vec4(min(texture2D(emissiveMap, vUv).rgb * pow(totalEmissiveRadiance, vec3(1.0 / 2.2)), vec3(1.0)), 1.0)).rgb;
#endif`;
// A lit part's halo (MechRig's halos, on trial; halo.gdshader): a copy of the part grown out along
// its smoothed normals, in the part's colour at its light without its grey, held to its hue and
// squared to lean red (never white), whole from the part's edge and fading to nothing at the
// shell's rim, faded in as the light climbs over its rest, drawn a little toward the eye so a part
// in a slot glows out over its walls, and added to what it lies over as the game adds it (the
// colour times the alpha, the root of the strength in each); written as it is, not re-encoded,
// so it shows the game's colour.
const HALO_FULL = 8, HALO_REACH = 0.45, HALO_AHEAD = 3, HALO_SPREAD = 0.025;
const BEAM_SHOWS = 1.05, BEAM_GUTTER = 0.35;   // a part made of light shows once lit this far over its rest, and a lit one on a lost machine stutters out under this share (MechRig)
// A weapon's fire flaring as it fires (MechRig.flash_k): up to `peak` rests over its own in `up`
// seconds, held `hold`, gone in `down`, easing out.
const FLASH = {peak: 12, up: 0.05, hold: 0.15, down: 0.6};
function flashK(t) {
  if (t < FLASH.up) return FLASH.peak * t / FLASH.up;
  t -= FLASH.up;
  if (t < FLASH.hold) return FLASH.peak;
  const u = Math.min(1, Math.max(0, 1 - (t - FLASH.hold) / FLASH.down));
  return FLASH.peak * u * u;
}
const HALO_VERT = `uniform float grow; uniform float ahead; varying vec2 vUv; varying vec3 vN; varying vec3 vV;
void main() { vUv = uv; vec4 mv = modelViewMatrix * vec4(position + normal * grow, 1.0); vN = normalize(normalMatrix * normal); vV = normalize(-mv.xyz);
  mv.xyz += mix(normalize(-mv.xyz), vec3(0.0, 0.0, 1.0), projectionMatrix[3][3]) * ahead * length(modelViewMatrix[0].xyz); gl_Position = projectionMatrix * mv; }`;
const HALO_FRAG = `uniform sampler2D tile; uniform float light; uniform float presence; uniform float reach; varying vec2 vUv; varying vec3 vN; varying vec3 vV;
void main() { vec3 t = texture2D(tile, vUv).rgb; vec3 c = (t - min(t.r, min(t.g, t.b))) * light; c /= max(1.0, max(c.r, max(c.g, c.b))); c *= c;
  float f = abs(dot(normalize(vN), normalize(vV))); float a = sqrt(reach * presence * smoothstep(0.0, 0.6, f)); gl_FragColor = vec4(c * a, a); }`;
// A weapon's muzzle flare (MuzzleFlare; Ryan, 31 October: "If the flare colour of the weapons can
// follow their tags, that would be really cool"): a quad facing the eye at its gun's muzzle (a
// class's in hangar/models/shapes/muzzles.json, a stock gun's as its class's), a
// soft core with rays, its middle hot, a layer a tag (the delivery first, what it carries smaller
// and a beat behind), each on its look's beat, its colour laid over what is there
// (flare.gdshader). Colours as each kind of shot looks, free of the colourblind rules (Ryan, 2
// November). The same table as the game's.
const FLARES = {
  colours: {ballistic: [1.0, 0.71, 0.24], missile: [1.0, 0.48, 0.13], flame: [1.0, 0.29, 0.06], beam: [1.0, 0.13, 0.25], plasma: [0.4, 1.0, 0.33], arc: [0.54, 0.85, 1.0], blade: [1.0, 0.84, 0.35]},
  cores: {ballistic: 0.7, missile: 0.5, flame: 0.35, beam: 0.6, plasma: 0.55, arc: 0.75, blade: 0.8},
  order: ["ballistic", "missile", "beam", "blade", "melee", "flame", "plasma", "arc"],
  classLook: {barrel: "ballistic", twin_barrel: "ballistic", rack: "missile", dish: "arc"},
  layerDelay: 0.05, layerScale: 0.75,
  beats: {
    ballistic: {rays: 4, up: 0.03, hold: 0.04, down: 0.16, flicker: 0, scale: 1.0},
    missile: {rays: 0, up: 0.06, hold: 0.10, down: 0.45, flicker: 0, scale: 1.25},
    flame: {rays: 0, up: 0.06, hold: 0.28, down: 0.35, flicker: 14, scale: 1.15},
    beam: {rays: 2, up: 0.04, hold: 0.32, down: 0.18, flicker: 0, scale: 1.4},
    plasma: {rays: 6, up: 0.14, hold: 0.10, down: 0.30, flicker: 0, scale: 1.2},
    arc: {rays: 5, up: 0.02, hold: 0.30, down: 0.10, flicker: 22, scale: 1.0},
    blade: {rays: 8, up: 0.02, hold: 0.03, down: 0.12, flicker: 0, scale: 0.8},
  },
};
// MuzzleFlare.lunges: melee with nothing that sends its blow across the field (no tag of CROSSING,
// no firing class) lunges; the rest fire as guns, a shotgun tagged melee and ballistic among them
// (Ryan, 3 November, of the Bullion Fragmenter: "It's a shotgun, thematically").
const CROSSING = ["ballistic", "missile", "beam"], FIRING = ["barrel", "twin_barrel", "rack", "dish"];
function lunges(tags, shape) {
  tags = tags || [];
  return tags.includes("melee") && !FIRING.includes(shape) && !CROSSING.some(t => tags.includes(t));
}
function flareLooks(tags, shape) {   // MuzzleFlare.looks_for: every look its tags give it, in the order they layer; melee's sparks only on a weapon that lunges
  const out = [], edge = lunges(tags, shape);
  for (const t of FLARES.order) { if (t === "melee" && !edge) continue; const look = t === "melee" ? "blade" : t; if ((tags || []).includes(t) && !out.includes(look)) out.push(look); }
  return out.length ? out : [FLARES.classLook[shape] || "ballistic"];
}
function flareLasts(look) { const b = FLARES.beats[look] || FLARES.beats.ballistic; return b.up + b.hold + b.down; }
function flareStrength(look, t) {   // MuzzleFlare.strength
  const b = FLARES.beats[look] || FLARES.beats.ballistic;
  if (t < 0 || t >= b.up + b.hold + b.down) return 0;
  let k = 1;
  if (t < b.up) { const f = t / b.up; k = 1 - (1 - f) * (1 - f); }
  else if (t >= b.up + b.hold) { const g = (t - b.up - b.hold) / b.down; k = 1 - g * g * (3 - 2 * g); }
  if (b.flicker > 0) { const w = Math.sin(2 * Math.PI * b.flicker * t); k *= look === "arc" ? (w >= 0 ? 1 : 0.25) : 0.7 + 0.3 * w; }
  return k;
}
const FLARE_VERT = `uniform float ahead; varying vec2 vUv;
void main() { vUv = uv; vec4 c = modelViewMatrix * vec4(0.0, 0.0, 0.0, 1.0); float s = length(modelViewMatrix[0].xyz);
  c.xyz += mix(normalize(-c.xyz), vec3(0.0, 0.0, 1.0), projectionMatrix[3][3]) * ahead * s; gl_Position = projectionMatrix * (c + vec4(position.xy * s, 0.0, 0.0)); }`;
const FLARE_FRAG = `uniform vec3 colour; uniform float strength; uniform float rays; uniform float spin; uniform float core; varying vec2 vUv;
void main() { vec2 p = vUv * 2.0 - 1.0; float r = length(p); float bloom = 1.0 - smoothstep(0.15, 0.6, r); float star;
  if (rays > 0.5) { float a = atan(p.y, p.x) + spin; star = pow(abs(cos(a * rays * 0.5)), rays < 2.5 ? 16.0 : 6.0) * (1.0 - smoothstep(0.2, 1.0, r)); }
  else star = 0.7 * (1.0 - smoothstep(0.4, 1.0, r));
  gl_FragColor = vec4(mix(colour, vec3(1.0), core * (1.0 - smoothstep(0.0, 0.4, r))), clamp(bloom + star, 0.0, 1.0) * strength); }`;
// A booster's plume along its thrust (MechView3D.setup_plumes, plume.gdshader; Ryan, 31 October, of the
// Stingray's exhaust: "can it be directional?"): a flame out of its plume node's mouth down the node's
// -z, turned about that line to face the eye, stretching and brightening with its booster's light, in
// place of that booster's halo (the bible's booster row: Aphelion's burn as plumes, and a shape that wants one).
const PLUME_VERT = `uniform float strength; uniform float reach; uniform float breadth; varying vec2 vUv;
void main() { vUv = uv; vec4 origin = modelViewMatrix * vec4(0.0, 0.0, 0.0, 1.0);
  vec3 axis = normalize((modelViewMatrix * vec4(0.0, 0.0, -1.0, 0.0)).xyz); float s = length(modelViewMatrix[2].xyz);
  vec3 toEye = mix(normalize(-origin.xyz), vec3(0.0, 0.0, 1.0), projectionMatrix[3][3]);
  vec3 side = cross(axis, toEye); side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
  float along = uv.y; float halfW = 0.5 * breadth * s * (1.0 - 0.6 * along); float stretch = 0.4 + 0.6 * clamp(strength, 0.0, 1.0);
  vec3 p = origin.xyz + axis * (along * reach * stretch * s) + side * ((uv.x * 2.0 - 1.0) * halfW);
  gl_Position = projectionMatrix * vec4(p, 1.0); }`;
const PLUME_FRAG = `uniform float strength; uniform float ceiling; varying vec2 vUv;
void main() { float across = 1.0 - abs(vUv.x * 2.0 - 1.0); float along = 1.0 - vUv.y;
  vec3 c = mix(vec3(0.8, 0.08, 0.02), vec3(1.0, 0.42, 0.1), smoothstep(0.05, 0.55, across)); c = mix(c, vec3(1.0, 0.9, 0.7), smoothstep(0.55, 0.95, across * along));
  gl_FragColor = vec4(c, clamp(strength * pow(across, 0.9) * pow(along, 1.2) * 1.6, 0.0, 1.0) * ceiling); }`;
function plumeK(light, rest) { return rest > 0 ? clamp((light / rest - 1) / 7, 0, 1) : 0; }   // gone at rest (Ryan, 3 November: "It needs to dissapear when idle"); the page's light is not eased: eight rests over its own is full
const RECOIL_BODY = 1.2;   // MechRig: model units a machine kicks back along a gun's line when it fires from a mount on the body
const AIM_UP = 0.22, AIM_DOWN = 0.5;   // MechRig.aim: the turn onto a target, the blow waiting on it (Ryan, 2 November: "make sure that the turns or aims happen before the sound effects")
const AIM_HOLD = 0.35;   // SkirmishScreen: a machine that turned to fire holds its aim this long past its firing slice (Ryan, 3 November: the Buzzard's cannon "turns back before the hit is complete")
// A blow on the hull (MechRig.jolt, MechView3D.hit; the to-do's hit reaction, on Ryan's go of 3
// November): the machine shoved back a share of its longest side, its nose rocking up, its hull
// laid over in heat's red-orange for a beat (the game lays an overlay; the page tints the materials);
// a machine lost guttering its lit parts out (MechRig.kill).
const JOLT = {share: 0.045, pitch: 6, up: 0.05, down: 0.34};
const HIT = {peak: 0.8, up: 0.04, hold: 0.08, down: 0.3, colour: [1.0, 0.25, 0.0]};
const GUTTER = 0.9;
// And then a lost machine slumps (MechRig._collapse_wants; Ryan, 3 November: "they should slump or
// collapse after, limbs dropping, flyers and hovers landing, fans stopping, idle spins stopping"; the
// second notes the same day: its feet planted, sinking on its knees and ankles, a biped slumping only
// at the waist, an arm going slack at the elbow, nothing through the floor).
const COLLAPSE = {at: 0.3, heft: 0.3, sink: 0.28, waist: 16, passes: 2, touch: 0.02, spinStop: 1.4, land: 1.1};
const COLLAPSE_SKIP = ["hip", "knee", "ankle", "toe", "foot", "coxa", "wheel", "steer", "caster", "tread", "rotor", "fan", "drum", "louvre",
  "shutter", "vent", "valve", "run", "salvo", "top_mouth", "top_lamp", "cell", "recoil", "capacitor", "rudder", "waist", "yaw", "turret", "sensor", "eye"];
function hitK(t) { if (t < 0 || t >= HIT.up + HIT.hold + HIT.down) return 0; if (t < HIT.up) return t / HIT.up; if (t < HIT.up + HIT.hold) return 1; const g = (t - HIT.up - HIT.hold) / HIT.down; return (1 - g) * (1 - g); }
// The lowest point of the shown surfaces under a node, each mesh's matrix from `matrixOf`, read on
// every vertex it has (MechRig._lowest_under reads its hull's corners, the same lowest point; a
// box's corners stood a turned part off the floor, 16 November). A geometry's points are kept
// once, without repeats (MechRig._verts_of, where a sole is read: every vertex, not only the hull's).
const POINTS = new WeakMap();
function pointsOf(geo) {
  let pts = POINTS.get(geo);
  if (pts) return pts;
  const a = geo.attributes.position, seen = new Set(), out = [];
  for (let i = 0; i < a.count; i++) {
    const x = a.getX(i), y = a.getY(i), z = a.getZ(i), k = x.toFixed(5) + "," + y.toFixed(5) + "," + z.toFixed(5);
    if (!seen.has(k)) { seen.add(k); out.push(x, y, z); }
  }
  pts = new Float32Array(out);
  POINTS.set(geo, pts);
  return pts;
}
// A geometry's own vertex centroid and count, [Vector3, n], once a geometry (MechRig._centroid_of).
function centroidOf(geo) {
  if (!geo.userData.centroid) {
    const p = geo.attributes.position, c = new window.THREE.Vector3();
    for (let i = 0; i < p.count; i++) { c.x += p.getX(i); c.y += p.getY(i); c.z += p.getZ(i); }
    geo.userData.centroid = [c.multiplyScalar(1 / Math.max(1, p.count)), p.count];
  }
  return geo.userData.centroid;
}
// The convex hull of points on the floor (Godot's Geometry2D.convex_hull, the same walk): [x, z] pairs
// counter-clockwise, the first again at the end; collinear points and repeats dropped.
function hull2(pts) {
  const p = pts.slice().sort((a, b) => a[0] - b[0] || a[1] - b[1]), n = p.length, h = [];
  const cross = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]);
  for (let i = 0; i < n; i++) { while (h.length >= 2 && cross(h[h.length - 2], h[h.length - 1], p[i]) <= 0) h.pop(); h.push(p[i]); }
  for (let i = n - 2, t = h.length + 1; i >= 0; i--) { while (h.length >= t && cross(h[h.length - 2], h[h.length - 1], p[i]) <= 0) h.pop(); h.push(p[i]); }
  return h;
}
function inPolygon(q, poly) {   // Geometry2D.is_point_in_polygon
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [xi, zi] = poly[i], [xj, zj] = poly[j];
    if ((zi > q[1]) !== (zj > q[1]) && q[0] < (xj - xi) * (q[1] - zi) / (zj - zi) + xi) inside = !inside;
  }
  return inside;
}
function nearestOnSegment(q, a, b) {   // Geometry2D.get_closest_point_to_segment
  const dx = b[0] - a[0], dz = b[1] - a[1], l = dx * dx + dz * dz;
  const u = l > 0 ? clamp(((q[0] - a[0]) * dx + (q[1] - a[1]) * dz) / l, 0, 1) : 0;
  return [a[0] + dx * u, a[1] + dz * u];
}
function lowestOf(node, matrixOf) {
  let low = Infinity;
  const walk = (o) => {
    if (o.visible === false) return;
    if (o.isMesh && o.geometry && o.geometry.attributes.position && !o.userData.halo) {
      const e = matrixOf(o).elements, pts = pointsOf(o.geometry);
      for (let i = 0; i < pts.length; i += 3) {
        const y = e[1] * pts[i] + e[5] * pts[i + 1] + e[9] * pts[i + 2] + e[13];
        if (y < low) low = y;
      }
    }
    for (const c of o.children) walk(c);
  };
  walk(node);
  return low;
}
const DEAD_PAINT = 0.1;   // MechRig.DEAD_PAINT: a lit part's paint once its light is out, a dead booster dark
const FALL_HIT = 2.6, IMPACT_S = 0.3, IMPACT_HOP = 0.012, IMPACT_ROCK = 1.5, HANG_SCAN = 36;   // MechRig: a death's fall lands at speed, then a hop and a rock
const PLANT = {step: 0.025, sole: 0.02, pivot: 0.005};   // MechRig.PLANT_STEP, PLANT_SOLE, PLANT_PIVOT: a planted foot's samples and points
const TOPPLE = {steps: 6, touch: 0.005, hold: 0.01, beat: 15};   // MechRig.TOPPLE_*: the edges a death may tip over, a point this near the floor bearing on it, a middle this near the edge let stand (shares of its size), the degrees of a tip that lands again as it rests
// MechRig.SQUARE_*: a walker squares up as it stops (squareUp), its feet down held where they stand, each stepped back under it in
// its gait's order: the phases a cycle is read at, a foot this share of its rise over the floor down on it, a step's least and most
// seconds, its lift as a share of its way, never over or under these shares of its rise, a foot this near its mark (a share of the
// machine's size) left down, the shares of a step it peels up over, lands by and is up by before it comes down, the seconds a move
// cutting it short takes over, the most degrees a planted limb's root rolls, and a splayed one's (a spider's) yaws round, the most degrees
// a second that turn changes by, and the degrees its root is tried turned at either way to read it (squareRoll)
const SQUARE = {samples: 36, touch: 0.12, stepMin: 0.18, stepMax: 0.4, reach: 0.5, lift: 0.6, liftMin: 0.15, still: 0.005, peel: 0.2, land: 0.85, hold: 0.55, cut: 0.15, yaw: 40, sway: 360, trial: 60};
const ANKLE_LEAD = 0.5;   // MechRig.ANKLE_LEAD: the share of its swing a turning ankle's foot takes to turn to the way it lands
const ANKLE_LEAD_MOST = 0.75;   // MechRig.ANKLE_LEAD_MOST: and the share of its ankle's turn that is at the most
const RADIAL_LEAD_MOST = 90;   // MechRig.RADIAL_LEAD_MOST: the most degrees a radial limb's pad lands turned into the turn (headingLead)
const ANKLE_LEAD_EASE = 0.1;   // MechRig.ANKLE_LEAD_EASE: seconds that turn eases toward a change of turn over
const STOP_PLAN = 1.5;   // MechRig.STOP_PLAN: strides of travel left over which a walker brings its stride to a phase it stops at (drive)
const STOP_NEAR = 1.25;  // MechRig.STOP_NEAR: how near the nearest of all a phase's feet are to where they stand, at the most, for it to stop at
const GIMBAL_NEAR = [50, 75];  // MechRig.GIMBAL_NEAR: degrees off level a turning ankle's pitch, from the first to the second, slides its yaw and roll together to fit
const ANKLE_UPRIGHT = 40;      // MechRig.ANKLE_UPRIGHT: degrees a shin leans from upright before its foot off the floor takes less than its whole turn
const ANKLE_TURN_RATE = 300;   // MechRig.ANKLE_TURN_RATE: degrees a second a foot off the floor turns at the most
const ANKLE_FIT_STEPS = 6;   // MechRig.ANKLE_FIT_STEPS: halvings that find the share of its landing turn a foot in the air can be laid flat at
const LIMIT_SLACK = 0.5;   // MechRig.LIMIT_SLACK: degrees a planted limb's joint would be past its limit by the next frame, at the rate it turns now, before its foot steps
const ROUND_WAIT = 0.35, ROUND_DONE = 0.15, ROUND_SHARE = 0.6, ROUND_FIT_STEPS = 5, ROUND_ASIDE = 0.1, ROUND_ROOM = 0.85;   // MechRig.ROUND_WAIT, ROUND_DONE, ROUND_SHARE, ROUND_FIT_STEPS, ROUND_ASIDE, ROUND_ROOM
const ROUND_TIE = 0.004;   // MechRig.ROUND_TIE: feet this share of its size alike in how far they are a tie stepping round on the spot, the turn's side first
// MechRig.PLANT_*: a walker plants its feet as it walks (planting): the share of a let-go foot's swing it takes to come up to the height
// its gait lifts it, a foot this share of its rise over the floor or less down as it walks, the seconds a foot put down over the floor
// takes to come down onto it, a planted foot its limb leaves further than this share of the machine's size from where it stands
// stepping, and the share of a limb's full reach the planting ever asks of it
const PLAN = {samples: 5, margin: 0.02, fine: 0.25, near: 6, late: 0.08, early: 0.45, earlyAhead: 0.1, earlyTurn: 0.5, earlyMiss: 0.002, landEase: 0.08, peaks: 16, share: 0.85, clear: 1.0, clearLead: 0.1, round: 1.5, reachSteps: 10};   // and PLAN_LATE, PLAN_EARLY, PLAN_EARLY_MISS and PLAN_SHARE   // MechRig's PLAN_SAMPLES, PLAN_MARGIN and PLAN_FINE: a planned footfall held to its leg's reach
const PLANTING = {rise: 0.4, touch: 0.01, drop: 0.04, miss: 0.01, reach: 0.98, refine: 8, planRoll: 0.5, again: 2, near: 0.01};
// MechRig.RUN_CADENCE: a run sets off at its cadence (Ryan, 4 December, of the Cassowary: "kind of jumps before loping when going
// straight"): a gait that flies between its steps and names no gait to start in (runs) never steps slower than this share of its cadence
// at full speed, played slower its flight hanging as a hop, and below the speed that carries that its stride shortens with the speed, the
// gait's weight the share of it its travel carries, so a foot down sweeps back as fast as the ground goes by
const RUN_CADENCE = 0.75;
function impactHop(t) {   // MechRig.impact_hop: a share of the machine's size
  if (t < 0 || t >= IMPACT_S) return 0;
  const u = t / IMPACT_S;
  return u < 0.6 ? IMPACT_HOP * Math.sin(Math.PI * u / 0.6) : IMPACT_HOP * 0.3 * Math.sin(Math.PI * (u - 0.6) / 0.4);
}
function fallK(u) {   // MechRig.fall_k: a fall's one stretch, slow at first and arriving at FALL_HIT times its mean speed
  u = Math.min(1, Math.max(0, u));
  return (FALL_HIT - 2) * u * u * u + (3 - FALL_HIT) * u * u;
}
function impactRock(t) {   // MechRig.impact_rock: degrees about its pitch
  if (t < 0 || t >= IMPACT_S) return 0;
  const u = t / IMPACT_S;
  return IMPACT_ROCK * Math.sin(2 * Math.PI * 1.5 * u) * (1 - u);
}
function gutterK(t) { if (t >= GUTTER) return 0; const f = t / GUTTER; return (1 - f) * (1 - f) * ((t % 0.13) < 0.05 ? 0.35 : 1); }
// A lit material's light at rest, kept the first time it is asked (MechRig._rest_of), so a standing
// glow that raises it is never taken for its rest.
function restOf(m) { if (m.userData.restLight === undefined) m.userData.restLight = m.emissiveIntensity; return m.userData.restLight; }
// A mesh's halo shell (MechRig._halo_mesh): its own triangles and UVs, each corner's normal the sum
// of the faces meeting there, so the shell grows out closed round a flat-shaded part; at an edge
// one triangle alone uses, the corner leans outward in the face's own plane too, so a flat disc's
// shell spreads round its rim. Once a geometry.
function haloGeometry(geo) {
  if (geo.userData.halo) return geo.userData.halo;
  const T = window.THREE, pos = geo.attributes.position, nor = geo.attributes.normal, sums = new Map();
  const key = i => Math.round(pos.getX(i) * 64) + "," + Math.round(pos.getY(i) * 64) + "," + Math.round(pos.getZ(i) * 64);
  for (let i = 0; i < pos.count; i++) { const k = key(i), s = sums.get(k) || [0, 0, 0]; s[0] += nor.getX(i); s[1] += nor.getY(i); s[2] += nor.getZ(i); sums.set(k, s); }
  const idx = geo.index ? geo.index.array : null, corners = idx ? idx.length : pos.count, edges = new Map(), v = i => [pos.getX(i), pos.getY(i), pos.getZ(i)];
  const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], unit = a => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
  for (let f = 0; f + 2 < corners; f += 3) {
    const ix = [0, 1, 2].map(c => idx ? idx[f + c] : f + c), p = ix.map(v);
    const fn = cross(sub(p[1], p[0]), sub(p[2], p[0]));
    if (dot(fn, fn) < 1e-12) continue;
    const n = unit(fn);
    for (let e = 0; e < 3; e++) {
      const a = key(ix[e]), b = key(ix[(e + 1) % 3]), ek = a < b ? a + "|" + b : b + "|" + a;
      if (edges.has(ek)) { edges.get(ek)[0]++; continue; }
      let out = unit(cross(sub(p[(e + 1) % 3], p[e]), n));
      if (dot(out, sub(p[(e + 2) % 3], p[e])) > 0) out = out.map(x => -x);
      edges.set(ek, [1, out, a, b]);
    }
  }
  const rims = new Map();
  for (const [uses, out, a, b] of edges.values()) if (uses === 1) for (const k of [a, b]) { const r = rims.get(k) || [0, 0, 0]; rims.set(k, [r[0] + out[0], r[1] + out[1], r[2] + out[2]]); }
  const out = new Float32Array(pos.count * 3);
  for (let i = 0; i < pos.count; i++) {
    let n = unit(sums.get(key(i)));
    const r = rims.get(key(i));
    if (r && Math.hypot(r[0], r[1], r[2]) > 1e-4) { const u = unit(r); n = unit([n[0] + u[0], n[1] + u[1], n[2] + u[2]]); }
    out[i * 3] = n[0]; out[i * 3 + 1] = n[1]; out[i * 3 + 2] = n[2];
  }
  const g = new T.BufferGeometry();
  g.setAttribute("position", pos); g.setAttribute("normal", new T.BufferAttribute(out, 3));
  if (geo.attributes.uv) g.setAttribute("uv", geo.attributes.uv);
  if (geo.index) g.setIndex(geo.index);
  return geo.userData.halo = g;
}
const AXES = ["pitch", "yaw", "roll"];
const D2R = Math.PI / 180;

const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
const lerp = (a, b, t) => a + (b - a) * t;
const fposmod = (a, b) => ((a % b) + b) % b;
const wrapPi = (a) => fposmod(a + Math.PI, Math.PI * 2) - Math.PI;
const lerpAngle = (a, b, t) => a + wrapPi(b - a) * t;
const moveToward = (a, b, d) => Math.abs(b - a) <= d ? b : a + Math.sign(b - a) * d;
const v3 = (x = 0, y = 0, z = 0) => ({x, y, z});
const add3 = (a, b) => v3(a.x + b.x, a.y + b.y, a.z + b.z);
const mul3 = (a, k) => v3(a.x * k, a.y * k, a.z * k);
const sub3 = (a, b) => v3(a.x - b.x, a.y - b.y, a.z - b.z);
const limit3 = (a, n) => { const l = Math.hypot(a.x, a.y, a.z); return l > 0 && n < l ? mul3(a, n / l) : a; };   // Godot's Vector3.limit_length
const originOf = (m) => new window.THREE.Vector3().setFromMatrixPosition(m);   // where a frame's origin stands (Godot's Transform3D.origin)
const lerp3 = (a, b, t) => v3(lerp(a.x, b.x, t), lerp(a.y, b.y, t), lerp(a.z, b.z, t));

// An act's keys as a curve (MechRig.curve): [t, v1, v2...] rows, resting at 0 and at the act's
// end unless a key is authored there; "smooth" a monotone cubic through the keys, so a part
// keeps its speed through a key it passes and stops only to turn or hold; "linear" straight.
function curve(keys, duration, ease = "smooth") {
  let width = 1;
  for (const k of keys) width = Math.max(width, k.length);
  const zero = new Array(width).fill(0);
  const pts = [];
  if (!keys.length || keys[0][0] > 0) pts.push(zero.slice());
  for (const k of keys) { const r = k.slice(); while (r.length < width) r.push(0); pts.push(r); }
  if (pts[pts.length - 1][0] < duration) { const e = zero.slice(); e[0] = duration; pts.push(e); }
  return through(pts, ease);
}
// Cyclic keys over a phase of 0 to 1 (MechRig.cycle_curve): two keys of the cycle padded on each
// side, so the curve runs through the wrap without a stop.
function cycleCurve(keys, ease = "smooth") {
  if (!keys.length) return null;
  const rows = [], at = new Set(), snap = (t) => Math.round(t * 10000);
  for (const k of keys) if (k[0] < 1) { rows.push(k.slice()); at.add(snap(k[0])); }
  for (const k of keys) if (k[0] >= 1 && !at.has(snap(k[0] - 1))) { const r = k.slice(); r[0] -= 1; rows.push(r); }
  rows.sort((a, b) => a[0] - b[0]);
  let width = 1;
  for (const r of rows) width = Math.max(width, r.length);
  for (const r of rows) while (r.length < width) r.push(0);
  const n = rows.length, pts = [];
  for (let i = -2; i < n + 2; i++) { const r = rows[fposmod(i, n)].slice(); r[0] += Math.floor(i / n); pts.push(r); }
  return through(pts, ease);
}
// MechRig._once_curves: the stride a gait changes in, once through, never wrapping.
function onceCurves(g) {
  const out = {};
  for (const [name, tr] of Object.entries(g.tracks || {})) out[name] = curve(tr.keys || [], 1, "linear");
  if ((g.body || []).length) out["@body"] = curve(g.body, 1, "linear");
  return out;
}
// MechRig._stride: a stride played once over its length (a takeoff, a landing), its light an offset over the gait's glowing parts' rest; null for none.
function strideOf(s) {
  if (!s || !(s.length > 0)) return null;
  return {length: s.length, curves: onceCurves(s), glow: (s.glow || []).length ? curve(s.glow, 1, "linear") : null};
}
// MechRig._cycle_curves: the cyclic curves of a gait's tracks and its body.
function cycleCurves(g) {
  const out = {}, ease = g.ease || "smooth";
  for (const [name, tr] of Object.entries(g.tracks || {})) out[name] = cycleCurve(tr.keys || [], ease);
  if ((g.body || []).length) out["@body"] = cycleCurve(g.body, ease);
  return out;
}
const smoothstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };   // Godot's
// The slopes of a monotone cubic (MechRig._through): zero at a turn, a hold and the ends, the
// weighted harmonic mean of the neighbouring secants where the track runs on (Fritsch and Butland).
function through(pts, ease) {
  const n = pts.length, width = pts[0].length - 1, linear = ease === "linear";
  const t = pts.map(p => p[0]), v = pts.map(p => p.slice(1)), m = [];
  for (let i = 0; i < n; i++) {
    const row = new Array(width).fill(0);
    if (!linear && i > 0 && i < n - 1) {
      const h0 = t[i] - t[i - 1], h1 = t[i + 1] - t[i];
      if (h0 > 0 && h1 > 0) for (let j = 0; j < width; j++) {
        const d0 = (v[i][j] - v[i - 1][j]) / h0, d1 = (v[i + 1][j] - v[i][j]) / h1;
        if (d0 * d1 <= 0) continue;
        const w0 = 2 * h1 + h0, w1 = h1 + 2 * h0;
        row[j] = (w0 + w1) / (w0 / d0 + w1 / d1);
      }
    }
    m.push(row);
  }
  if (ease === "fall" && n >= 2 && t[n - 1] > t[n - 2]) {   // MechRig: a fall arrives at speed
    const h = t[n - 1] - t[n - 2];
    m[n - 1] = v[n - 1].map((x, j) => FALL_HIT * (x - v[n - 2][j]) / h);
  }
  return {t, v, m, linear, width};
}
// A curve's values at time t (MechRig.curve_at), held at its first and last keys outside them.
function curveAt(c, time) {
  if (!c) return [];
  const {t, v, m, width} = c, n = t.length;
  if (time <= t[0]) return v[0].slice();
  if (time >= t[n - 1]) return v[n - 1].slice();
  let i = 0, hi = n - 1;
  while (hi - i > 1) { const mid = (i + hi) >> 1; if (t[mid] <= time) i = mid; else hi = mid; }
  const h = t[i + 1] - t[i], u = h <= 0 ? 1 : (time - t[i]) / h, a = v[i], b = v[i + 1], out = [];
  if (c.linear) { for (let j = 0; j < width; j++) out.push(lerp(a[j], b[j], u)); return out; }
  const u2 = u * u, u3 = u2 * u;
  const h00 = 2 * u3 - 3 * u2 + 1, h10 = u3 - 2 * u2 + u, h01 = -2 * u3 + 3 * u2, h11 = u3 - u2;
  for (let j = 0; j < width; j++) out.push(h00 * a[j] + h10 * h * m[i][j] + h01 * b[j] + h11 * h * m[i + 1][j]);
  return out;
}
const sample = (keys, t, duration, ease = "smooth") => curveAt(curve(keys, duration, ease), t);
const sampleCycle = (keys, phase, ease = "smooth") => keys.length ? curveAt(cycleCurve(keys, ease), fposmod(phase, 1)) : [];
function clampDegrees(deg, limits) {
  const out = v3(deg.x, deg.y, deg.z), keys = ["x", "y", "z"];
  for (let i = 0; i < 3; i++) {
    const lim = (limits || {})[AXES[i]];
    if (Array.isArray(lim) && lim.length === 2) out[keys[i]] = clamp(out[keys[i]], lim[0], lim[1]);
  }
  return out;
}
const eulerOf = (deg) => v3(deg.x * D2R, deg.y * D2R, -deg.z * D2R);
// MechRig._slid: degrees with their yaw and roll slid together (roll by `way` for each of yaw) the least that brings both within their
// limits, or halfway across the gap where nothing does
const slid = (d, lim, way) => {
  const rlo = (lim.roll[0] - d.z) * way, rhi = (lim.roll[1] - d.z) * way;
  const lo = Math.max(lim.yaw[0] - d.y, Math.min(rlo, rhi)), hi = Math.min(lim.yaw[1] - d.y, Math.max(rlo, rhi));
  const t = lo <= hi ? clamp(0, lo, hi) : (lo + hi) * 0.5;
  return v3(d.x, d.y + t, d.z + t * way);
};
const offsetOf = (s) => v3(s.x, s.z, -s.y);
function axisFor(name) { return ["turret", "caster", "steer", "head", "sensor"].some(p => name.startsWith(p)) ? "yaw" : "pitch"; }
function parseTag(name) {
  if (name.startsWith("joint_") && name.length > 6) return ["joint", name.slice(6)];
  const m = /^hp_(\d+)/.exec(name); return m ? ["hp", Number(m[1])] : [];
}
// A lowforge label, or the label with the exporter's numbering (".001", or "001" once three.js
// strips the dot), never another label that starts the same ("tread_deck").
function labelled(name, part) {
  if (name === part) return true;
  if (!name.startsWith(part)) return false;
  return /^[._]?\d+$/.test(name.slice(part.length));
}

// A model's bounds over what it shows (Box3.setFromObject takes in hidden parts too): a part made of
// light, hidden at rest, stays out of the frame, as MechView3D's corners leave it out.
function shownBox(root) {
  const T = window.THREE, box = new T.Box3(), part = new T.Box3();
  root.updateWorldMatrix(true, true);
  root.traverseVisible(n => {
    if (!n.geometry) return;
    if (!n.geometry.boundingBox) n.geometry.computeBoundingBox();
    box.union(part.copy(n.geometry.boundingBox).applyMatrix4(n.matrixWorld));
  });
  return box;
}

class Rig {
  constructor(root, side, rngSeed = 1) {
    this.model = root; this.body = root; this.standing = new Map(); this.halos = new Map(); this.flashes = []; this.haloGrow = 0; this.flares = []; this.aimAt = null;
    this.joints = {}; this.hardpoints = {}; this.rest = {}; this.restPos = {};
    root.traverse(n => {
      const tag = parseTag(n.name || "");
      if (tag.length !== 2) return;
      // A joint's rest read in the rig's order, the same turn: setting the order alone would read the angles
      // three.js took in its own, which turns a joint resting past a quarter turn (a spider's hind leg) the other way.
      if (tag[0] === "joint") { this.joints[tag[1]] = n; n.rotation.reorder("YXZ"); this.rest[tag[1]] = v3(n.rotation.x, n.rotation.y, n.rotation.z); this.restPos[tag[1]] = n.position.clone(); }
      else this.hardpoints[tag[1]] = n;
    });
    const sm = side.joints || {};
    this.meta = {};
    for (const name of Object.keys(this.joints)) {
      const m = sm[name] || {};
      this.meta[name] = {axis: m.axis || axisFor(name), limits: m.limits || {}, swing: m.swing ?? name.startsWith("shoulder"), parent: m.parent || "",
        slide: Array.isArray(m.slide) && m.slide.length === 3 ? m.slide : null,   // a joint that only runs along its line (a gun in a port): that line
        radial: m.heading !== undefined};   // laid at a heading about up at rest: a radial limb's, its root sweeping it round
    }
    this.acts = (side.acts || []).filter(a => a && a.name);
    this.move = side.move || {};
    this.heft = this.move.heft ?? HEFT_DEFAULT;
    this.gaitOptions = side.gait_options || {};   // other ways it could move, to judge beside it (b.gait_option); the game moves by the gait alone
    this.spinners = {}; this.spun = {};   // joints turned without end (MechRig.spinners, b.spin: the Stingray's fans)
    for (const [name, r] of Object.entries(side.spin || {})) if (this.joints[name] && Array.isArray(r) && r.length >= 2) { this.spinners[name] = [Number(r[0]), Number(r[1])]; this.spun[name] = 0; }
    this.spinSteps = {}; this.locked = {};   // a spinner an act may lock, parked on its step (MechRig.spin_steps, _locked: the Cottonmouth's drum)
    for (const [name, step] of Object.entries(side.spin_step || {})) if (this.spinners[name] && Number(step) > 0) this.spinSteps[name] = Number(step);
    this.heldSpins = {}; this.heldOn = {}; this.heldSpeed = {};   // a status's spin (MechRig.held_spins, b.spin_held: the Cassowary's capacitor while Spun Up)
    for (const [status, js] of Object.entries(side.spin_held || {})) {
      const turned = {};
      for (const [jn, v] of Object.entries(js || {})) if (this.joints[jn]) { turned[jn] = Number(v); this.spun[jn] = this.spun[jn] || 0; this.heldSpeed[jn] = 0; }
      if (Object.keys(turned).length) { this.heldSpins[status] = turned; this.heldOn[status] = false; }
    }
    this.useGait(side.gait || {});
    this.fires = side.fires || {}; this.until = -1;   // a fixed weapon's firing slice (MechRig.fire_act), and where one playing now ends
    this.hiddenFire = side.hidden_fire || null;   // the slice a weapon on a hidden mount fires with (MechRig.fire_hidden: the Cottonmouth's drum)
    this.fireTurn = {}; this.collapse = -1; this.spinK = 1; this.airborne = false; this.collapseFloor = 0;   // each weapon's slices taking turns (MechRig.fire_slice); a lost machine's slump and its spins running down
    this.aims = side.aims || {}; this.pivots = !!side.pivots;   // a fixed weapon's aim joint; the whole machine turning on the spot (tracks, casters)
    root.rotation.reorder("YXZ");   // the same turn, read in the rig's order (as a joint's rest is)
    this.bodyRestPos = root.position.clone();
    this.bodyRestRot = v3(root.rotation.x, root.rotation.y, root.rotation.z);
    this.seed = rngSeed;
    this.debug = "1"; this.lastAct = ""; this.moving = false;
    this.wait = GAP_DEBUG;
    this.current = null; this.t = 0;
    this.actRot = {}; this.actSlide = {}; this.gaitRot = {}; this.gaitSlide = {};
    this.bodyActRot = v3(); this.bodyActSlide = v3(); this.bodyMoveRot = v3(); this.bodyMoveSlide = v3();
    this.curves = {}; this.wantRot = {}; this.wantSlide = {}; this.bodyWantRot = v3(); this.bodyWantSlide = v3(); this.servo = {};
    this.strikes = []; this.glow = []; this.glowCache = {};
    this.dist = 0; this.speed = 0; this.speedWas = 0; this.strideK = 1; this.cycleRate = 0; this.ahead = []; this.blend = 0; this.accel = 0; this.bank = 0; this.aimWas = 0; this.pathTurn = 0; this.turnEased = 0; this.tiltP = 0; this.tiltR = 0; this.drift = 0; this.steerVal = {};
    this.treadMats = []; this.moveGlow = [];
    for (const part of ((this.gait.treads || {}).parts || [])) root.traverse(n => {
      if (n.isMesh && labelled(n.name, part)) for (const m of [].concat(n.material)) if (m.map) this.treadMats.push([m, m.map.offset.x]);
    });
    for (const part of ((this.gait.glow || {}).parts || [])) for (const m of this.litMaterials(part)) this.moveGlow.push([m, restOf(m)]);
    this.setupForms(side.forms || {});
    this.ownDeath = null; this.formDeath = false;   // the model's own death, which a held form's own stands in for as it is lost (MechRig._own_death, _form_death)
    if (side.death && Object.keys(side.death).length) { this.ownDeath = this.formEntry(side.death); this.forms["@death"] = this.ownDeath; this.formOn["@death"] = false; this.formT["@death"] = 0; }   // MechRig.DEATH: its own death in place of the slump
    this.setupCounts(side.counts || []);
    this.setupHalos(side);
    this.setupBeams(side);
    this.setupStanding(side);
    this.setupPlumes(side);
    this.setupAjar(side.ajar || {});
    this.pose();   // the rest it stands in, ajar included, before anything moves (MechRig.setup)
  }
  // The pose a machine stands in while a form is not held (MechRig._setup_ajar: the Polar Bear's vents ajar while its shell
  // is open): each joint's offset from the rest it was built at, {joint: [pitch, yaw, roll(, x, y, z)]}, and how far the acts
  // swing each, which the offset gives way to.
  setupAjar(aj) {
    this.ajar = {}; this.ajarSpan = {}; this.ajarUnless = String(aj.unless || "");
    for (const [jn, v] of Object.entries(aj.joints || {})) {
      if (!this.joints[jn] || !Array.isArray(v) || v.length < 3) continue;
      this.ajar[jn] = [v3(+v[0], +v[1], +v[2]), v.length >= 6 ? v3(+v[3], +v[4], +v[5]) : v3()];
      const rot = [0, 0, 0], sl = [0, 0, 0];
      for (const a of this.acts) for (const row of ((a.tracks || {})[jn] || [])) for (let i = 0; i < 3; i++) {
        if (row.length > 1 + i && Math.abs(+row[1 + i]) > Math.abs(rot[i])) rot[i] = +row[1 + i];
        if (row.length > 4 + i && Math.abs(+row[4 + i]) > Math.abs(sl[i])) sl[i] = +row[4 + i];
      }
      this.ajarSpan[jn] = [v3(...rot), v3(...sl)];
    }
  }
  // The ajar offset `off` on a joint whose acts swing it `span` and swing it `now` (MechRig.ajar_share): whole at rest, nil
  // once an act has it at its furthest.
  static ajarShare(off, span, now) {
    const out = {...off};
    for (const k of ["x", "y", "z"]) if (span[k] !== 0) out[k] *= clamp(1 - now[k] / span[k], 0, 1);
    return out;
  }
  // How far the ajar pose stands in, 1 open to 0 shut (MechRig.ajar_open): the form it waits on, turned in, shuts it.
  ajarOpen() {
    if (!Object.keys(this.ajar).length) return 0;
    if (!this.ajarUnless || !this.forms[this.ajarUnless]) return 1;
    return 1 - clamp(this.formT[this.ajarUnless] / this.forms[this.ajarUnless].duration, 0, 1);
  }
  // Each booster's plume (MechView3D.setup_plumes): a flame at its plume node, lit with its part.
  setupPlumes(side) {
    const T = window.THREE;
    this.plumes = [];
    for (const pl of side.plumes || []) {
      const node = this.model.getObjectByName(pl.node), lit = this.litMaterials(pl.part);
      if (!node || !lit.length) continue;
      const mat = new T.ShaderMaterial({uniforms: {strength: {value: 0.3}, reach: {value: +pl.reach || 20}, breadth: {value: +pl.breadth || 8}, ceiling: {value: 0.9}},
        vertexShader: PLUME_VERT, fragmentShader: PLUME_FRAG, transparent: true, depthWrite: false, side: T.DoubleSide});
      const mesh = new T.Mesh(new T.PlaneGeometry(1, 1), mat);
      mesh.userData.halo = true; mesh.frustumCulled = false; mesh.renderOrder = 2;
      node.add(mesh);
      this.plumes.push([mat, lit[0], restOf(lit[0])]);
    }
  }
  stepPlumes() { for (const [mat, m, rest] of this.plumes || []) mat.uniforms.strength.value = plumeK(m.emissiveIntensity, rest); }
  // A lit material's light (MechRig._light_to): its rest times the multiple, and its halos with it,
  // their light eased as the game eases it (the page's own light eases in PHONE_GLOW).
  lightTo(m, base, k) {
    k = Math.max(k, this.standing.get(m) || 1);
    m.emissiveIntensity = base * Math.max(0, k);
    for (const n of (this.beams && this.beams.get(m)) || []) n.visible = k > BEAM_SHOWS;   // a part made of light is there only while it is lit (MechRig._light_to)
    for (const h of this.halos.get(m) || []) {
      h.uniforms.light.value = Math.pow(m.emissiveIntensity, 1 / 2.2);
      h.uniforms.presence.value = clamp((k - 1) / HALO_FULL, 0, 1);
    }
  }
  // The parts made of light a sidecar names (MechRig._setup_beams: the Macaque's blades and kites
  // of light): each hidden, unseen at its light at rest, and shown by lightTo while a glow lights it.
  setupBeams(side) {
    this.beams = new Map(); this.beamLit = new Map();
    for (const part of side.beams || []) this.model.traverse(n => {
      if (!n.isMesh || n.userData.halo || !labelled(n.name, part)) return;
      n.visible = false;
      for (const m of [].concat(n.material)) if (m.userData.lit) { if (!this.beams.has(m)) this.beams.set(m, []); this.beams.get(m).push(n); }
    });
  }
  // The halos (MechRig._setup_halos): round each lit surface of the hot parts a sidecar names
  // (`halo`), a soft shell standing out a share of the machine's size, a part named with a scale
  // ([part, 2]) that much larger and stronger.
  setupHalos(side) {
    this.halos = new Map();
    this.haloGrow = HALO_SPREAD * this.modelSize();
    const named = Array.isArray(side.halo) ? side.halo : [];
    const plumed = (side.plumes || []).map(pl => pl.part);   // a booster burning as a plume wears no ring (MechRig.halo_skip)
    for (const entry of named) {
      // A part, [part, scale] or [part, scale, ahead] (MechRig._setup_halos).
      const p = Array.isArray(entry) ? entry[0] : entry, scale = Array.isArray(entry) && entry.length > 1 ? +entry[1] : 1;
      if (plumed.includes(p)) continue;
      const ahead = Array.isArray(entry) && entry.length > 2 ? +entry[2] : HALO_AHEAD;
      const tag = parseTag(p);
      if (tag.length === 2) { const root = tag[0] === "joint" ? this.joints[tag[1]] : this.hardpoints[tag[1]]; if (root) this.wearHalo(root, scale, ahead); }
      else this.model.traverse(n => { if (n.isMesh && !n.userData.halo && labelled(n.name, p)) this.wearHalo(n, scale, ahead); });
    }
  }
  // A halo round each lit surface under a node (MechRig._halo_under); a hot part hung later, a burn
  // weapon's fire over its class, wears one too (MechRig.wear_hot).
  wearHalo(node, scale = 1, ahead = HALO_AHEAD) {
    const T = window.THREE, grow = this.haloGrow;
    node.traverse(n => {
      if (!n.isMesh || n.userData.halo || n.userData.haloWorn) return;
      n.userData.haloWorn = true;
      for (const m of [].concat(n.material)) {
        if (!m.userData.lit) continue;
        const mat = new T.ShaderMaterial({uniforms: {tile: {value: m.map}, light: {value: Math.pow(m.emissiveIntensity, 1 / 2.2)}, presence: {value: 0}, grow: {value: grow * scale}, ahead: {value: ahead}, reach: {value: Math.min(1, HALO_REACH * scale)}},
          vertexShader: HALO_VERT, fragmentShader: HALO_FRAG, transparent: true, depthWrite: false, blending: T.AdditiveBlending});
        const h = new T.Mesh(haloGeometry(n.geometry), mat);
        h.userData.halo = true; h.renderOrder = 1;
        n.add(h);
        if (!this.halos.has(m)) this.halos.set(m, []);
        this.halos.get(m).push(mat);
      }
    });
  }
  // Flare the lit parts under a node as a weapon fires (MechRig.flash_under): FLASH rests over their
  // own at the top, held, then easing back.
  flashUnder(node) {
    const mats = [];
    node.traverse(n => { if (n.isMesh && !n.userData.halo) for (const m of [].concat(n.material)) if (m.userData.lit && !mats.includes(m)) mats.push(m); });
    if (mats.length) this.flashes.push({mats, base: mats.map(restOf), t: 0});
  }
  stepFlashes(dt) {
    if (!this.flashes.length) return false;
    const end = FLASH.up + FLASH.hold + FLASH.down;
    for (const f of this.flashes) {
      f.t += dt;
      const k = f.t >= end ? 0 : flashK(f.t);
      f.mats.forEach((m, i) => this.lightTo(m, f.base[i], 1 + k));
    }
    this.flashes = this.flashes.filter(f => f.t < end);
    return true;
  }
  // The glows a sidecar holds always (MechRig._setup_standing): a lit part never falls under so
  // many rests over its own, an act's flare rising past it.
  setupStanding(side) {
    this.standing = new Map();
    for (const [part, k] of Object.entries(side.standing || {})) for (const m of this.litMaterials(part)) {
      const rest = restOf(m);
      this.standing.set(m, 1 + k);
      this.lightTo(m, rest, 1);
    }
  }
  // The longest side of the model's bounds at rest, in its own units (MechRig._model_size).
  modelSize() {
    const T = window.THREE, box = new T.Box3(), inv = new T.Matrix4();
    this.model.updateMatrixWorld(true); inv.copy(this.model.matrixWorld).invert();
    this.model.traverse(n => {
      if (!n.isMesh || !n.geometry || n.userData.halo) return;
      if (!n.geometry.boundingBox) n.geometry.computeBoundingBox();
      box.union(n.geometry.boundingBox.clone().applyMatrix4(new T.Matrix4().multiplyMatrices(inv, n.matrixWorld)));
    });
    const s = box.getSize(new T.Vector3());
    return Math.max(s.x, s.y, s.z);
  }
  // The forms a sidecar names (MechRig._setup_forms): poses held while the machine carries the
  // status of the same name (the Polar Bear's seal), their tracks and body as curves over their
  // turn, their lit parts with the light each has at rest, and the acts each plays while held.
  setupForms(fs) {
    this.forms = {}; this.formOn = {}; this.formT = {}; this.formRot = {}; this.formSlide = {};
    this.formBodyRot = v3(); this.formBodySlide = v3();
    for (const [name, f] of Object.entries(fs || {})) {
      this.forms[name] = this.formEntry(f);
      this.formOn[name] = false; this.formT[name] = 0;
    }
  }
  formEntry(f) {   // MechRig._form_entry
    const duration = Math.max(0.01, f.duration ?? 0.6), ease = f.ease || "smooth", curves = {}, glow = [], glowKeys = [];
    for (const [jn, keys] of Object.entries(f.tracks || {})) if (this.joints[jn]) curves[jn] = curve(keys, duration, ease);
    if ((f.body || []).length) curves["@body"] = curve(f.body, duration, ease);
    for (const g of f.glow || []) for (const part of g.parts || []) for (const m of this.litMaterials(part)) {
      if ((g.keys || []).length) glowKeys.push([m, restOf(m), curve(g.keys, duration, "smooth")]);   // keyed over the turn (the dying Polar Bear's vents)
      else glow.push([m, restOf(m), g.k ?? -1]);
    }
    const hang = (f.hang || []).filter(jn => this.joints[jn]);
    const plant = [];   // [joint, from, to]: a foot that stays where it stands over that stretch of a death (MechRig._form_entry)
    for (const p of f.plant || []) { const row = Array.isArray(p) ? p : [p]; if (row.length && this.joints[row[0]]) plant.push([String(row[0]), row.length > 1 ? +row[1] : 0, row.length > 2 ? +row[2] : duration]); }
    const entry = {duration, ease, curves, glow, glowKeys, hang, plant, shift: null, topple: null, baseDuration: duration, acts: (f.acts || []).filter(a => a && a.name), rawBody: JSON.parse(JSON.stringify(f.body || [])), releases: (f.releases || []).map(String), impact: Math.max(0, f.impact ?? 1), buried: !!f.buried};
    if (f.death && Object.keys(f.death).length) entry.death = this.formEntry(f.death);   // a death of the form's own (the Macaque's stances), played in place of the model's when lost holding it (MechRig._form_entry)
    return entry;
  }
  // Hold a form or let it go (MechRig.set_form): it turns in over its duration and back out the
  // same way, from wherever it is; while a form turns no act starts, and one playing stops. Held,
  // it lets go the forms it releases, as the statuses would end (the Mole's burrow docks its drill).
  setForm(name, on) {
    if (this.dead || name === "@death") return;   // MechRig.set_form: a lost machine's forms stay as they were; its death pose is kill()'s
    if (!this.forms[name] || this.formOn[name] === on) return;
    this.formOn[name] = on;
    if (on) for (const other of this.forms[name].releases || []) if (this.forms[other] && other !== "@death") this.formOn[other] = false;
    if (this.current) this.endAct();
  }
  formHeld(name) { return !!this.formOn[name]; }
  // A status's spin held or let go (MechRig.hold_spin); true when it changes.
  holdSpin(status, on) { if (!this.heldSpins[status] || this.heldOn[status] === on) return false; this.heldOn[status] = on; return true; }
  spinHeld(status) { return !!this.heldOn[status]; }
  // MechRig._spins_held_step: each held spin's joints ease toward what their held statuses ask, and turn.
  spinsHeldStep(delta) {
    let turning = false;
    for (const jn of Object.keys(this.heldSpeed)) {
      let want = 0;
      for (const [status, js] of Object.entries(this.heldSpins)) if (this.heldOn[status] && jn in js) want += js[jn];
      let v = want + (this.heldSpeed[jn] - want) * Math.exp(-delta / SPIN_HELD_EASE);
      if (Math.abs(v - want) < 3) v = want;   // the exponential's tail, a creep, cut off (MechRig)
      this.heldSpeed[jn] = v;
      if (v !== 0 && this.spinK > 0) { this.spun[jn] = ((((this.spun[jn] || 0) + v * delta * this.spinK) % 360) + 360) % 360; turning = true; }
    }
    return turning;
  }
  // The count displays (MechRig._setup_counts): each part's lit materials and its light at rest, every part dark.
  setupCounts(cs) {
    this.countDisplays = []; this.countDebugT = 0;
    for (const c of Array.isArray(cs) ? cs : []) {
      if (!c || !Array.isArray(c.parts) || !c.parts.length) continue;
      const off = c.off ?? -0.85;
      this.countDisplays.push({source: c.source || "", parts: c.parts.map(p => this.litMaterials(p).map(m => [m, m.emissiveIntensity])),
        on: c.on ?? 1.5, off, flare: c.flare ?? 0, ahead: c.ahead ?? 0, n: -1, k: c.parts.map(() => off)});
    }
    this.lightCounts();
  }
  // MechRig.show_counts: the first n parts lit and the display's `ahead` more (the Cassowary's capacitor's one, for the hit to
  // come), the rest dark; a number that falls flares them all and lets them go dark.
  showCounts(values) {
    let changed = false;
    for (const d of this.countDisplays) {
      if (!(d.source in values)) continue;
      const size = d.parts.length, n = clamp(Math.round(values[d.source]) + d.ahead, 0, size), was = d.n;
      if (n === was) continue;
      if (was < 0) d.k = d.k.map((_, i) => i < n ? d.on : d.off);
      else if (n < was && d.flare > 0) d.k = d.k.map(() => d.flare);
      d.n = n; changed = true;
    }
    if (changed) this.lightCounts();
    return changed;
  }
  // MechRig._counts_step: each part chases its light, quick to light and slower to fade.
  countsStep(delta) {
    let moving = false;
    for (const d of this.countDisplays) {
      const n = Math.max(0, d.n);
      d.k = d.k.map((k, i) => {
        const want = i < n ? d.on : d.off;
        if (k === want) return k;
        moving = true;
        const nk = want + (k - want) * Math.exp(-delta / (want > k ? COUNT_RISE : COUNT_FALL));
        return Math.abs(nk - want) < 0.05 ? want : nk;   // the fade's tail, past seeing, cut off (MechRig)
      });
    }
    if (moving) this.lightCounts();
    return moving;
  }
  lightCounts() { for (const d of this.countDisplays || []) d.parts.forEach((mats, i) => { for (const [m, base] of mats) m.emissiveIntensity = base * Math.max(0, 1 + d.k[i]); }); }
  static keysAny(a, held) { return Object.keys(a.tracks || {}).some(jn => held[jn]); }
  // The acts it may play now (MechRig.act_set): none while a form turns; a form held all the way
  // in plays its own when it has any (the sealed Polar Bear's, from its hunkered pose); else its
  // own, less any that moves a joint a held form keeps.
  actSet() {
    const held = {};
    for (const [name, f] of Object.entries(this.forms)) {
      const on = this.formOn[name], t = this.formT[name];
      if ((on && t < f.duration) || (!on && t > 0)) return [];
      if (on) {
        if (f.acts.length) return f.acts;
        for (const jn of Object.keys(f.curves)) held[jn] = true;
      }
    }
    return Object.keys(held).length ? this.acts.filter(a => !Rig.keysAny(a, held)) : this.acts;
  }
  // Turn every form toward held or let go (MechRig._forms_step), and what they add to each joint
  // and to their lit parts' light; true while one is turning.
  formsStep(delta) {
    let turning = false;
    for (const [name, f] of Object.entries(this.forms)) {
      const want = this.formOn[name] ? f.duration : 0, t = this.formT[name];
      if (t !== want) {
        this.formT[name] = t < want ? Math.min(want, t + delta) : Math.max(want, t - delta); turning = true;
        if (name === "@death" && this.dead && want > 0) {   // it lands: the landing's beat as a falling pose meets the floor (one that settles, its ease no fall, lands none, nor one in the ground, the burrowed Mole's), and again as a long tip past it rests (MechRig._forms_step)
          const now = this.formT[name], first = f.toppleFrom ?? want, falls = (f.ease || "fall") === "fall" && !f.buried;
          if ((falls && t < first && now >= first) || (now >= want && first < want && (f.toppleAngle || 0) >= TOPPLE.beat * Math.PI / 180)) { this.impact = 0; this.impactK = f.impact ?? 1; }
        }
      }
    }
    if (!turning) return false;
    if (this.formsApply()) this.wait = this.debug ? GAP_DEBUG : lerp(GAP_MIN, GAP_MAX, this.random());   // a pause before the new set's first act
    return true;
  }
  formsApply() {   // MechRig._forms_apply: what every form adds where its turn stands; true when all are settled
    this.formRot = {}; this.formSlide = {}; this.formBodyRot = v3(); this.formBodySlide = v3();
    let settled = true;
    for (const [name, f] of Object.entries(this.forms)) {
      const t = this.formT[name];
      if (t !== (this.formOn[name] ? f.duration : 0)) settled = false;
      for (const [jn, c] of Object.entries(f.curves)) {
        const v = curveAt(c, t);
        if (jn === "@body") {
          this.formBodySlide = add3(this.formBodySlide, v3(v[0], v[1], v[2]));
          if (v.length >= 6) this.formBodyRot = add3(this.formBodyRot, v3(v[4], v[3], v[5]));   // authored (yaw, pitch, roll)
          continue;
        }
        this.formRot[jn] = add3(this.formRot[jn] || v3(), v3(v[0], v[1], v[2]));
        if (v.length >= 6) this.formSlide[jn] = add3(this.formSlide[jn] || v3(), v3(v[3], v[4], v[5]));
      }
      const k = t / f.duration;
      if (!this.dead) for (const [m, base, gk] of f.glow) this.lightTo(m, base, 1 + gk * k);   // a lost machine's lights are its gutter's (MechRig._forms_apply)
      if (name === "@death") { if (t < f.duration) for (const [m, base, c] of f.glowKeys || []) this.lightTo(m, base, 1 + curveAt(c, t)[0]); }   // its keys while it turns; its gutter takes it once it lands
      else if (!this.dead) for (const [m, base, c] of f.glowKeys || []) this.lightTo(m, base, 1 + curveAt(c, t)[0]);   // a held form's light on its keys, held with it (the Macaque's armaments, lit late in their turn)
    }
    return settled;
  }
  // Move by this gait from now on: the sidecar's own, or one of its options.
  useGait(g) {
    this.gait = g || {};
    this.spin = new Set(Object.keys(this.gait.wheels || {}));   // an act turns a wheel directly, never through a servo
    this.gaitCurves = cycleCurves(this.gait);
    this.squarePlans = {}; this.squareStarts = {}; this.squareFlies = {}; this.squareStops = {}; this.plants = {}; this.square = null; this.unsquare = null; this.unsquareT = -1;   // MechRig.use_gait: the limbs it squares up on are read anew
    // MechRig.use_gait: a gait may start and stop in one of the options (the nineteenth notes)
    const st = this.gait.start, opt = st && this.gaitOptions[st.option];
    this.startGait = opt ? {gait: opt, curves: cycleCurves(opt), below: st.below ?? 0.3, full: st.full ?? 0.8} : null;
    // and set off in it at `from`, playing the stride it changes in once into its own at `to` (the twenty-second notes)
    const h = st && st.handoff;
    if (opt && h && h.length > 0) {
      const change = {stride: h.length, ease: "linear", tracks: h.tracks || {}, body: h.body || []};
      change.curves = onceCurves(change);
      Object.assign(this.startGait, {from: h.from || 0, to: h.to || 0, handoff: change});
    }
    this.startOffset = 0; this.mainOffset = 0; this.handing = false;
    // MechRig.use_gait: its takeoff and its landing, and the option it steps round in on the spot
    this.takeoff = strideOf(this.gait.takeoff); this.landing = strideOf(this.gait.landing);
    this.off = -1; this.offW = 1; this.landed = 1; this.turnBlend = 0; this.pivotHold = this.gait.pivot || {}; this.pivotUp = 0; this.pivotShare = {}; this.pivotSwing = {}; this.pivotJoints = null;
    const turn = this.gaitOptions[this.gait.turn || ""];
    this.turnGait = turn ? {gait: turn, curves: cycleCurves(turn)} : null;
  }
  random() { this.seed = (this.seed * 1103515245 + 12345) % 2147483648; return this.seed / 2147483648; }
  alive() { return this.acts.length > 0 || Object.keys(this.forms).length > 0 || this.strikes.length > 0 || this.flares.length > 0 || !!this.aimAt || !!this.current || Object.keys(this.servo).length > 0 || Object.keys(this.spinners).length > 0
    || Object.keys(this.heldSpins).length > 0 || this.countDisplays.length > 0; }
  litMaterials(part) {
    if (this.glowCache[part]) return this.glowCache[part];
    const out = [], tag = parseTag(part);
    const collect = (node) => node.traverse(n => { if (n.isMesh) for (const m of [].concat(n.material)) if (m.userData.lit && !out.includes(m)) out.push(m); });
    if (tag.length === 2) { const root = tag[0] === "joint" ? this.joints[tag[1]] : this.hardpoints[tag[1]]; if (root) collect(root); }
    else this.model.traverse(n => { if (n.isMesh && labelled(n.name, part)) collect(n); });
    return this.glowCache[part] = out;
  }
  jointOf(node) {
    let p = node.parent;
    while (p && p !== this.model) { const tag = parseTag(p.name || ""); if (tag[0] === "joint") return tag[1]; p = p.parent; }
    return "";
  }
  choose() {
    const here = this.actSet().filter(a => a.idle !== false);   // a weapon's firing alone never plays at rest (MechRig.choose)
    if (!here.length) return null;
    if (this.debug && this.debug !== "1") { const a = here.find(x => x.name === this.debug); if (a) return a; }
    if (here.length === 1) return here[0];
    const pool = here.filter(a => a.name !== this.lastAct);
    return pool[Math.floor(this.random() * pool.length) % pool.length];
  }
  // A named act now, among those it may play first, then its own and its forms'.
  play(name) {
    const every = [...this.actSet(), ...this.acts, ...Object.values(this.forms).flatMap(f => f.acts)];
    const a = every.find(x => x.name === name);
    if (!a) return false;
    this.endAct(true); this.start(a); this.evaluateAct(); this.pose(); return true;
  }
  // MechRig._lock_spins: park every spinner the act locks on its next step ahead, the way it turns.
  lockSpins(a) {
    for (const name of a.locks || []) {
      if (!this.spinners[name] || !this.spinSteps[name]) continue;
      const step = this.spinSteps[name], from = this.spun[name], r = this.spinners[name];
      const ahead = r[0] + (r[1] - r[0]) * this.blend >= 0;
      this.locked[name] = [from, (ahead ? Math.ceil(from / step - 0.0001) : Math.floor(from / step + 0.0001)) * step, 0];
    }
  }
  // MechRig._unlock_spins: the act's own turn on a locked spinner goes into its turn, so it never
  // unwinds, and its idle turn takes up again from where it stands.
  unlockSpins() {
    for (const name of Object.keys(this.locked)) {
      const k = ["x", "y", "z"][AXES.indexOf(this.meta[name].axis)];
      let turned = this.spun[name];
      const st = this.servo[name];
      if (st) { turned += st[0][k]; st[0] = {...st[0], [k]: 0}; st[1] = {...st[1], [k]: 0}; }
      if (this.actRot[name]) this.actRot[name] = {...this.actRot[name], [k]: 0};
      this.spun[name] = fposmod(turned, 360);
    }
    this.locked = {};
  }
  start(a) {
    this.unlockSpins();
    this.current = a; this.t = 0; this.lastAct = a.name; this.glow = []; this.until = -1;
    this.lockSpins(a);
    this.actHeft = a.heft ?? this.heft;   // an act may ask for its own heft (MechRig._act_heft): a blow sharper than the machine's weight
    const d = a.duration || 0, ease = a.ease || "smooth";
    this.curves = {};
    for (const [name, keys] of Object.entries(a.tracks || {})) if (this.joints[name]) this.curves[name] = curve(keys, d, ease);
    if ((a.body || []).length) this.curves["@body"] = curve(a.body, d, ease);
    for (const g of (a.glow || [])) {
      const mats = []; for (const p of g.parts || []) mats.push(...this.litMaterials(p));
      this.glow.push({curve: curve(g.keys || [], d, ease), mats, base: mats.map(restOf)});
    }
  }
  restoreGlow() { for (const g of this.glow) g.mats.forEach((m, i) => { this.lightTo(m, g.base[i], 1); }); this.glow = []; }
  // The act is over (MechRig._end_act): its asks go to nothing and the servos bring every part home.
  endAct(quiet) {
    this.unlockSpins();
    const wrap = (a) => fposmod(a + 180, 360) - 180;   // the short way round: a loop or a spin ends a whole turn on and never unwinds
    for (const st of Object.values(this.servo)) st[0] = v3(wrap(st[0].x), wrap(st[0].y), wrap(st[0].z));
    this.restoreGlow();
    this.current = null; this.curves = {}; this.wantRot = {}; this.wantSlide = {}; this.bodyWantRot = v3(); this.bodyWantSlide = v3(); this.until = -1;
    this.wait = this.debug ? GAP_DEBUG : lerp(GAP_MIN, GAP_MAX, this.random());
    if (!quiet) this.pose();
  }
  // A fixed weapon fires with its own act (MechRig.fire_act): the slice the sidecar names, from `lead`
  // before its start, snappier than an idle act; false when it has none or a held form keeps its joints.
  fireSlice(cid) {   // MechRig.fire_slice: one slice, or several taking turns
    const f = this.fires[cid], all = Array.isArray(f) ? f : (f ? [f] : []);
    return all.length ? all[(this.fireTurn[cid] || 0) % all.length] : null;
  }
  fireSpan(cid) { const f = this.fireSlice(cid); return f ? Math.max(0, f.to - f.from) : 0; }   // MechRig.fire_span: how long the next slice plays
  fireAct(cid, lead = 0) {
    const f = this.fireSlice(cid);
    if (!f || !this.playSlice(f, lead)) return false;
    this.fireTurn[cid] = (this.fireTurn[cid] || 0) + 1;
    return true;
  }
  // A weapon on a hidden mount fires as the model's one slice for them (MechRig.fire_hidden, 16
  // November: the Cottonmouth's drum turning two chambers on); false with none.
  fireHidden(lead = 0) { return !!this.hiddenFire && this.playSlice(this.hiddenFire, lead); }
  hiddenSpan() { const f = this.hiddenFire; return f ? Math.max(0, f.to - f.from) : 0; }   // MechRig.hidden_span
  playSlice(f, lead) {   // MechRig._play_slice: the act cut to its slice, snappier than an idle act
    const act = this.actSet().find(a => a.name === f.act);
    if (!act) return false;
    if (this.current) this.endAct(true);
    this.start(act);
    this.t = Math.max(0, f.from - lead); this.until = f.to;
    this.actHeft = Math.min(this.actHeft, 0.1);
    this.evaluateAct(); this.pose();
    return true;
  }
  // Every part home at once, no settling (a change of mode).
  settle() { this.servo = {}; this.actRot = {}; this.actSlide = {}; this.bodyActRot = v3(); this.bodyActSlide = v3(); }
  evaluateAct() {
    for (const [name, c] of Object.entries(this.curves)) {
      const v = curveAt(c, this.t);
      if (name === "@body") { this.bodyWantSlide = v3(v[0], v[1], v[2]); this.bodyWantRot = v.length >= 6 ? v3(v[4], v[3], v[5]) : v3(); continue; }   // authored (yaw, pitch, roll)
      this.wantRot[name] = v3(v[0], v[1], v[2]);
      this.wantSlide[name] = v.length >= 6 ? v3(v[3], v[4], v[5]) : v3();
    }
    for (const g of this.glow) {
      const k = curveAt(g.curve, this.t)[0] + 1;
      g.mats.forEach((m, i) => { this.lightTo(m, g.base[i], k); });
    }
  }
  // The servos (MechRig._follow): each part a mass on a damped spring chasing what the act asks,
  // the machine's heft its time constant; a part home and still drops out.
  follow(dt) {
    const w = 1 / Math.max(0.02, this.dead ? COLLAPSE.heft : (this.current ? (this.actHeft ?? this.heft) : this.heft)), len = (a) => Math.hypot(a.x, a.y, a.z);
    const names = new Set([...Object.keys(this.servo), ...Object.keys(this.wantRot)]);
    if (len(this.bodyWantRot) || len(this.bodyWantSlide)) names.add("@body");
    const chase = (x, v, want) => { const nv = add3(v, mul3(add3(mul3(add3(want, mul3(x, -1)), w * w), mul3(v, -2 * DAMPING * w)), dt)); return [add3(x, mul3(nv, dt)), nv]; };
    for (const name of names) {
      const body = name === "@body";
      const wr = body ? this.bodyWantRot : (this.wantRot[name] || v3()), ws = body ? this.bodyWantSlide : (this.wantSlide[name] || v3());
      let st;
      if (this.spin.has(name)) st = [wr, v3(), ws, v3()];
      else {
        const o = this.servo[name] || [v3(), v3(), v3(), v3()];
        const [r, vr] = chase(o[0], o[1], wr), [sl, vs] = chase(o[2], o[3], ws);
        st = [r, vr, sl, vs];
      }
      const home = !len(wr) && !len(ws) && len(st[0]) < 0.02 && len(st[1]) < 0.05 && len(st[2]) < 0.005 && len(st[3]) < 0.01;
      if (home) { delete this.servo[name]; st = [v3(), v3(), v3(), v3()]; } else this.servo[name] = st;
      if (body) { this.bodyActRot = st[0]; this.bodyActSlide = st[2]; }
      else if (home) { delete this.actRot[name]; delete this.actSlide[name]; }
      else { this.actRot[name] = st[0]; this.actSlide[name] = st[2]; }
    }
  }
  // The act playing at a time of the viewer's choosing (the scrubber): replayed from its start,
  // servos and all, without ending it.
  seek(t) {
    const a = this.current;
    if (!a) return;
    this.restoreGlow(); this.settle(); this.start(a);
    for (const [name, lk] of Object.entries(this.locked)) { lk[2] = PARK_TIME; this.spun[name] = lk[1]; }   // a scrubbed act stands parked
    let left = clamp(t, 0, a.duration || 0);
    while (left > 1e-9) { const dt = Math.min(left, STEP); left -= dt; this.t += dt; this.evaluateAct(); this.follow(dt); }
    this.pose();
  }
  // Advance (MechRig.tick): in steps no longer than STEP, so a slow frame lands where frames would.
  // A blow on the hull (MechRig.jolt): `away` in the body's own axes, shoved back a share of the
  // machine's longest side, the nose rocking up, settling back; `k` scales it (the armour's block at half).
  jolt(away, k = 1) {
    const T = window.THREE, size = this.size || (this.size = this.modelSize());
    const a = new T.Vector3(away.x, away.y, away.z).normalize().applyQuaternion(this.body.quaternion).multiply(this.body.scale).multiplyScalar(JOLT.share * size * k);
    this.strikes.push({joint: "@body", vec: v3(JOLT.pitch * k, 0, 0), recoil: {x: a.x, y: a.y, z: a.z}, up: JOLT.up, down: JOLT.down, t: 0});
    this.pose();
  }
  // The machine lost (MechRig.kill): its act stops, none starts, every lit part gutters out.
  kill() {
    if (this.dead) return;
    this.dead = true;
    if (this.current) this.endAct(true);
    this.square = null; this.unsquare = null; this.unsquareT = -1; this.plants = {};
    this.flashes = [];
    const mats = [];
    this.model.traverse(n => { if (n.isMesh && !n.userData.halo) for (const m of [].concat(n.material)) if (m.userData.lit && !mats.includes(m)) mats.push(m); });
    this.pickDeath();
    const death = this.forms["@death"], late = new Map();
    this.deathLift = 0; this.impact = -1;
    if (death) { this.size = this.size || this.modelSize(); this.settleDeath(); }   // its own death, worked out first: a death that tips past its pose lands later (MechRig.kill)
    if (death) for (const [m] of death.glowKeys || []) late.set(m, death.duration);   // a lit part its death keys: lit as it goes down, guttering once it lands
    this.gutter = {t: 0, end: GUTTER, mats: mats.map(m => [m, m.emissiveIntensity, m.color.clone(), late.get(m) || 0, false])};
    for (const g of this.gutter.mats) this.gutter.end = Math.max(this.gutter.end, g[3] + GUTTER);
    if (death) { this.formOn["@death"] = true; this.collapse = -1; this.collapseFloor = 0; }
    else this.collapse = 0;
  }
  // MechRig._pick_death: the death it falls with: the own death of a form it holds (a stance's, its tracks
  // added to the pose that form holds), else the model's own (put back where a held form's stood in for it
  // last time), or none and the slump.
  pickDeath() {
    let pick = null;
    for (const [name, f] of Object.entries(this.forms)) if (name !== "@death" && this.formOn[name] && f.death) pick = f.death;
    if (!pick && !this.formDeath) return;
    this.formDeath = !!pick;
    pick = pick || this.ownDeath;
    if (!pick) { delete this.forms["@death"]; delete this.formOn["@death"]; delete this.formT["@death"]; return; }
    this.forms["@death"] = pick; this.formOn["@death"] = false; this.formT["@death"] = 0;
  }
  // MechRig._settle_death: a death worked out as it starts, from the pose it stands in: its limp joints
  // where it will lie, the body's way along the floor over its planted feet; the floor itself is held
  // every frame.
  settleDeath() {
    const f = this.forms["@death"];
    f.shift = null; f.topple = null; f.toppleFrom = null; f.toppleAngle = 0; f.duration = f.baseDuration;
    // worked on the pose it will end in: what an act, a jolt, an aim or the walk's body still adds at the kill
    // eases out as it falls, so none of it is read, and a form still turning (a stance changing as it is
    // lost) goes on to the end of its turn, so it is read there (MechRig._settle_death)
    const turning = {};
    for (const [name, g] of Object.entries(this.forms)) {
      const want = this.formOn[name] ? g.duration : 0;
      if (name !== "@death" && this.formT[name] !== want) { turning[name] = this.formT[name]; this.formT[name] = want; }
    }
    this.formsApply();
    const kept = [this.actRot, this.actSlide, this.strikes, this.aimAt, this.bodyActRot, this.bodyActSlide, this.bodyMoveRot, this.bodyMoveSlide];
    this.actRot = {}; this.actSlide = {}; this.strikes = []; this.aimAt = null;
    this.bodyActRot = v3(); this.bodyActSlide = v3(); this.bodyMoveRot = v3(); this.bodyMoveSlide = v3();
    if ((f.hang || []).length) this.hangDeath(f);
    if ((f.plant || []).length) this.plantDeath(f);
    if (!f.buried) this.toppleDeath(f);   // the earth holds one in the ground where it lies (the burrowed Mole's)
    [this.actRot, this.actSlide, this.strikes, this.aimAt, this.bodyActRot, this.bodyActSlide, this.bodyMoveRot, this.bodyMoveSlide] = kept;
    for (const [name, t] of Object.entries(turning)) this.formT[name] = t;
    this.formsApply();
    this.pose();
  }
  // MechRig._topple_death: a death that ends where it cannot stand goes on falling, its pose as it ends
  // tipped over the edge of what bears on the floor nearest its middle until the next point meets the
  // floor, again until its middle lies inside what bears on it; the tips laid on after its turn
  // (toppleNow), the turn lengthened by them, a small settle quick and a long tip slower. A pose that
  // rests is left as it is.
  toppleDeath(f) {
    const T = window.THREE, d = f.duration, savedT = this.formT["@death"];
    this.formT["@death"] = d; this.formsApply(); this.pose();   // as it ends, unlifted (the lift is nought at the kill), no topple on yet
    this.body.updateMatrixWorld(true);
    const parentInv = new T.Matrix4().copy(this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()).invert();
    const pts = [], mid = new T.Vector3();
    let count = 0;
    const walk = (o) => {
      if (o.visible === false) return;
      if (o.isMesh && o.geometry && o.geometry.attributes.position && !o.userData.halo) {
        const m = new T.Matrix4().multiplyMatrices(parentInv, o.matrixWorld), p = pointsOf(o.geometry);
        for (let i = 0; i < p.length; i += 3) pts.push(new T.Vector3(p[i], p[i + 1], p[i + 2]).applyMatrix4(m));
        const [c, k] = centroidOf(o.geometry);
        mid.add(c.clone().applyMatrix4(m).multiplyScalar(k)); count += k;
      }
      for (const c of o.children) walk(c);
    };
    walk(this.model);
    this.formT["@death"] = savedT; this.formsApply(); this.pose(); this.body.updateMatrixWorld(true);
    if (!pts.length || !count) return;
    mid.multiplyScalar(1 / count);
    const size = Math.max(1, this.size || 1), steps = [];
    let total = 0;
    for (let i = 0; i < TOPPLE.steps; i++) {
      let lo = Infinity;
      for (const q of pts) if (q.y < lo) lo = q.y;
      const foot = [];
      for (const q of pts) if (q.y <= lo + TOPPLE.touch * size) foot.push([q.x, q.z]);
      const m2 = [mid.x, mid.z], hull = hull2(foot);
      if (hull.length >= 4 && inPolygon(m2, hull)) break;   // it rests
      let near = foot[0], best = Infinity;
      for (let k = 0; k < hull.length - 1; k++) {
        const q = nearestOnSegment(m2, hull[k], hull[k + 1]), dq = Math.hypot(q[0] - m2[0], q[1] - m2[1]);
        if (dq < best) { best = dq; near = q; }
      }
      const nx = m2[0] - near[0], nz = m2[1] - near[1], nl = Math.hypot(nx, nz);
      if (nl < TOPPLE.hold * size) break;
      const out = new T.Vector3(nx / nl, 0, nz / nl), a = new T.Vector3(near[0], lo, near[1]);
      const axis = new T.Vector3(0, 1, 0).cross(out).normalize();
      let theta = Math.PI / 2;
      for (const q of pts) {
        const rx = q.x - a.x, ry = q.y - a.y, rz = q.z - a.z, h = rx * out.x + rz * out.z;
        if (h > 0.001 * size && ry > 0.001 * size) theta = Math.min(theta, Math.atan2(ry, h));
      }
      if (theta < 0.001) break;
      const turn = new T.Matrix4().makeTranslation(a.x, a.y, a.z).multiply(new T.Matrix4().makeRotationAxis(axis, theta)).multiply(new T.Matrix4().makeTranslation(-a.x, -a.y, -a.z));
      for (const q of pts) q.applyMatrix4(turn);
      mid.applyMatrix4(turn);
      steps.push([a, axis, theta]);
      total += theta;
      if (total > 150 * Math.PI / 180) break;
    }
    if (!steps.length) return;
    f.topple = steps; f.toppleFrom = d; f.toppleAngle = total;
    f.duration = d + clamp(0.12 + 0.5 * Math.sqrt(total / (Math.PI / 2)), 0.12, 0.7);
  }
  // MechRig._topple_now: how far a dying machine has tipped past its pose's end, now; its tips in turn,
  // going on from its fall at half its mean pace and landing at half again. Null when it has none.
  toppleNow() {
    const f = this.forms["@death"], T = window.THREE;
    if (!this.dead || !f || !f.topple || !f.topple.length) return null;
    const t = this.formT["@death"], from = f.toppleFrom;
    if (t <= from) return null;
    const s = clamp((t - from) / Math.max(0.01, f.duration - from), 0, 1);
    let left = (s + s * s) * 0.5 * f.toppleAngle;
    const xf = new T.Matrix4();
    for (const [a, axis, theta] of f.topple) {
      const ang = Math.min(theta, left);
      if (ang <= 0) break;
      xf.premultiply(new T.Matrix4().makeTranslation(a.x, a.y, a.z).multiply(new T.Matrix4().makeRotationAxis(axis, ang)).multiply(new T.Matrix4().makeTranslation(-a.x, -a.y, -a.z)));
      left -= ang;
    }
    return xf;
  }
  // MechRig._plant_death: the body moved along the floor over the turn by what keeps the points each
  // planted foot stands on where they came down, the points it turns on never sliding, sampled as the
  // death's shift; a foot held where it stands as its stretch begins.
  plantDeath(f) {
    const T = window.THREE, dur = f.duration, n = Math.max(8, Math.ceil(dur / PLANT.step)), anchors = {}, keys = [], savedT = this.formT["@death"];
    const reach = {}, limbKeys = {};   // a planted joint's limb reaching for it, and that limb's joints' sampled tracks (MechRig._plant_death)
    if (f.plant.length > 1) for (const [jn] of f.plant) { const trio = this.limbOf(jn); if (trio.length) { reach[jn] = trio; for (const k of trio) limbKeys[k] = []; } }
    let shift = [0, 0];
    for (let k = 0; k <= n; k++) {
      const t = dur * k / n;
      this.formT["@death"] = t; this.formsApply(); this.pose();   // no shift on yet: f.shift is empty while this works
      this.body.updateMatrixWorld(true);
      const parentInv = new T.Matrix4().copy(this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()).invert();
      let sx = 0, sz = 0, feet = 0, hx = 0, hz = 0, hands = 0;
      for (let pi = 0; pi < f.plant.length; pi++) {
        const [jn, from, to] = f.plant[pi];
        if (t < from - 1e-4 || t > to + 1e-4) continue;
        if (!anchors[pi]) anchors[pi] = this.soleOf(this.joints[jn], shift, parentInv);   // a foot down twice, between steps, stands anew
        const [sole, at] = anchors[pi], mats = new Map(), now = [];
        let lo = Infinity;
        for (const [o, x, y, z] of sole) {
          if (!mats.has(o)) mats.set(o, new T.Matrix4().multiplyMatrices(parentInv, o.matrixWorld));
          const q = new T.Vector3(x, y, z).applyMatrix4(mats.get(o));
          now.push(q); if (q.y < lo) lo = q.y;
        }
        let ox = 0, oz = 0, m = 0;
        for (let i = 0; i < now.length; i++) if (now[i].y <= lo + PLANT.pivot * Math.max(1, this.size || 1)) { ox += at[i][0] - now[i].x; oz += at[i][1] - now[i].z; m++; }
        if (m) { if (jn.startsWith("wrist") || jn.startsWith("hand")) { hx += ox / m; hz += oz / m; hands++; } else { sx += ox / m; sz += oz / m; feet++; } }
      }
      if (feet) shift = [sx / feet, sz / feet];   // the body goes over its feet; a planted hand only catches it, its arm reaching
      else if (hands) shift = [hx / hands, hz / hands];
      keys.push([t, shift[0], shift[1]]);
      // each planted foot's own leg reaches the rest of the way, the body moved by what they share
      this.body.position.x += shift[0]; this.body.position.z += shift[1]; this.body.updateMatrixWorld(true);
      this.body.updateMatrix();
      this.modelInv = this.model.matrixWorld.clone().invert();
      const add = {};
      for (let pi = 0; pi < f.plant.length; pi++) {
        const [jn, from, to] = f.plant[pi];
        const trio = reach[jn];
        if (!trio || !anchors[pi] || t < from - 1e-4 || t > to + 1e-4) continue;
        const pinv = new T.Matrix4().copy(this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()).invert();
        const [sole, at] = anchors[pi], now = [];
        let lo = Infinity;
        for (const [o, x, y, z] of sole) { const q = new T.Vector3(x, y, z).applyMatrix4(new T.Matrix4().multiplyMatrices(pinv, o.matrixWorld)); now.push(q); if (q.y < lo) lo = q.y; }
        let ox = 0, oz = 0, m = 0;
        for (let i = 0; i < now.length; i++) if (now[i].y <= lo + PLANT.pivot * Math.max(1, this.size || 1)) { ox += at[i][0] - now[i].x; oz += at[i][1] - now[i].z; m++; }
        if (!m || Math.hypot(ox / m, oz / m) < 0.001) continue;
        ox /= m; oz /= m;
        const degNow = {};
        for (const k of trio) degNow[k] = add3(add3(this.actRot[k] || v3(), this.gaitRot[k] || v3()), this.formRot[k] || v3());
        const endBp = new T.Vector3().setFromMatrixPosition(this.joints[trio[2]].matrixWorld).applyMatrix4(pinv).add(new T.Vector3(ox, 0, oz));
        const target = endBp.applyMatrix4(new T.Matrix4().multiplyMatrices(this.modelInv, this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()));
        const turns = this.reachLimb(trio, target, degNow);
        if (turns) Object.assign(add, turns);
      }
      this.body.position.x -= shift[0]; this.body.position.z -= shift[1]; this.body.updateMatrixWorld(true);
      for (const [k, rows] of Object.entries(limbKeys)) {
        const own = f.curves[k] ? curveAt(f.curves[k], t) : [0, 0, 0], a = add[k] || v3();
        rows.push([t, own[0] + a.x, own[1] + a.y, own[2] + a.z]);
      }
    }
    f.shift = curve(keys, dur, "linear");
    for (const [k, rows] of Object.entries(limbKeys)) f.curves[k] = curve(rows, dur, "linear");
    this.formT["@death"] = savedT; this.formsApply(); this.pose(); this.body.updateMatrixWorld(true);
  }
  // MechRig._sole_of: what a planted foot stands on as it is held, the points of the surfaces its joint
  // carries within PLANT.sole of their lowest, each with where it stands along the floor.
  soleOf(node, shift, parentInv) {
    const T = window.THREE, pts = [];
    let lo = Infinity;
    const walk = (o) => {
      if (o.visible === false) return;
      if (o.isMesh && o.geometry && o.geometry.attributes.position && !o.userData.halo) {
        const mat = new T.Matrix4().multiplyMatrices(parentInv, o.matrixWorld), p = pointsOf(o.geometry);
        for (let i = 0; i < p.length; i += 3) { const q = new T.Vector3(p[i], p[i + 1], p[i + 2]).applyMatrix4(mat); pts.push([o, p[i], p[i + 1], p[i + 2], q]); if (q.y < lo) lo = q.y; }
      }
      for (const c of o.children) walk(c);
    };
    walk(node);
    const sole = [], at = [];
    for (const [o, x, y, z, q] of pts) if (q.y <= lo + PLANT.sole * Math.max(1, this.size || 1)) { sole.push([o, x, y, z]); at.push([q.x + shift[0], q.z + shift[1]]); }
    return [sole, at];
  }
  limbOf(jn) {   // MechRig._limb_of: the limb a planted joint ends
    let trio = [];
    if (jn.startsWith("ankle")) { const s = jn.slice(5); trio = ["hip" + s, "knee" + s, jn]; }
    else if (jn.startsWith("wrist") || jn.startsWith("hand")) { const s = jn.slice(jn.startsWith("wrist") ? 5 : 4); trio = ["shoulder" + s, "elbow" + s, jn]; }
    return trio.every(k => this.joints[k]) ? trio : [];
  }
  deathShift() {   // MechRig._death_shift: how far a dying machine's body has gone along the floor over its planted feet, now
    const f = this.forms["@death"];
    if (!this.dead || !f || !f.shift) return [0, 0];
    const v = curveAt(f.shift, this.formT["@death"]);
    return [v[0], v[1]];
  }
  // MechRig._hang_death: a death's limp joints (its `hang`) worked out where it will lie, the pose put on
  // for a moment as it ends, each turned where its weight takes it, the outermost first, never below the
  // floor the rest of the pose lies on.
  hangDeath(f) {
    const d = f.duration, saved = {};
    for (const [jn, j] of Object.entries(this.joints)) saved[jn] = j.rotation.clone();
    const savedPos = this.body.position.clone(), savedRot = this.body.rotation.clone();
    let slide = v3(), turn = v3();
    const deg = {};
    for (const jn of Object.keys(this.joints)) deg[jn] = {...(this.formRot[jn] || v3())};
    for (const [jn, c] of Object.entries(f.curves)) {
      const v = curveAt(c, d);
      if (jn === "@body") { slide = v3(v[0], v[1], v[2]); if (v.length >= 6) turn = v3(v[4], v[3], v[5]); continue; }
      deg[jn] = add3(deg[jn], v3(v[0], v[1], v[2]));
    }
    for (const jn of Object.keys(this.joints)) this.turnTo(jn, deg[jn], false);
    const bo = offsetOf(add3(slide, this.formBodySlide)), be = eulerOf(add3(turn, this.formBodyRot));
    this.body.position.set(this.bodyRestPos.x + bo.x, this.bodyRestPos.y + bo.y, this.bodyRestPos.z + bo.z);
    this.body.rotation.set(this.bodyRestRot.x + be.x, this.bodyRestRot.y + be.y, this.bodyRestRot.z + be.z, "YXZ");
    this.body.updateMatrixWorld(true);
    this.body.updateMatrix();
    this.modelInv = this.model.matrixWorld.clone().invert();   // the model's own frame, as the pose leaves it
    const frame = this.body.matrix.clone();
    const tops = f.hang.filter(jn => { for (let p = this.joints[jn].parent; p && p !== this.model; p = p.parent) if (f.hang.some(o => this.joints[o] === p)) return false; return true; });
    for (const jn of tops) this.joints[jn].visible = false;
    let floorY = lowestOf(this.model, o => frame.clone().multiply(this.inModel(o)));
    for (const jn of tops) this.joints[jn].visible = true;
    if (floorY === Infinity) floorY = lowestOf(this.model, o => frame.clone().multiply(this.inModel(o)));
    const order = [...f.hang].sort((a, b) => this.jointDepth(this.joints[b]) - this.jointDepth(this.joints[a]));
    for (let pass = 0; pass < COLLAPSE.passes; pass++) for (const jn of order) this.hang(jn, deg, floorY, frame);
    for (const jn of f.hang) {
      const own = add3(deg[jn], mul3(this.formRot[jn] || v3(), -1));   // the death's share, over what other forms hold
      f.curves[jn] = curve([[d, own.x, own.y, own.z]], d, f.ease || "smooth");
    }
    for (const [jn, j] of Object.entries(this.joints)) j.rotation.copy(saved[jn]);
    this.body.position.copy(savedPos); this.body.rotation.copy(savedRot); this.body.updateMatrixWorld(true);
  }
  // MechRig._hold_death_floor: a dying machine's lowest point held on its floor every frame of its
  // fall, and its landing's hop laid on top; one in the ground keeps to none (its buried, the burrowed Mole's).
  holdDeathFloor() {
    if (!this.dead || !this.forms["@death"] || this.forms["@death"].buried) return;
    const T = window.THREE;
    this.body.updateMatrixWorld(true);
    const parentInv = new T.Matrix4().copy(this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()).invert();
    const low = lowestOf(this.model, o => new T.Matrix4().multiplyMatrices(parentInv, o.matrixWorld));
    if (low === Infinity) return;
    const fix = this.bodyRestPos.y - low;
    this.deathLift += fix; this.body.position.y += fix;
    if (this.impact >= 0) this.body.position.y += impactHop(this.impact) * (this.impactK ?? 1) * Math.max(1, this.size || 1);
  }
  deathLandsAt() {   // MechRig.death_lands_at: seconds from the kill to its pose's landing; below nought for a slump
    const f = this.forms["@death"];
    return f ? (f.toppleFrom ?? f.duration) : -1;
  }
  floorGap() {   // MechRig.floor_gap: how far its lowest point stands off its floor as it is posed now
    const T = window.THREE;
    this.body.updateMatrixWorld(true);
    const parentInv = new T.Matrix4().copy(this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()).invert();
    const low = lowestOf(this.model, o => new T.Matrix4().multiplyMatrices(parentInv, o.matrixWorld));
    return low === Infinity ? 0 : low - this.bodyRestPos.y;
  }
  revive() {
    if (!this.dead) return;
    this.dead = false;
    for (const [m, , c] of (this.gutter || {mats: []}).mats) { this.lightTo(m, restOf(m), 1); m.color.copy(c); }   // its light and its paint as they were
    this.gutter = null; this.deathLift = 0; this.impact = -1; this.beamLit = new Map();
    this.collapse = -1; this.collapseFloor = 0; this.spinK = 1; this.wantRot = {}; this.bodyWantRot = v3(); this.bodyWantSlide = v3();
    if (this.forms["@death"]) { this.formOn["@death"] = false; this.formT["@death"] = 0; this.formsApply(); }   // stood up at once (MechRig.revive)
  }
  // The slump's clock (MechRig._step): the spins run down, and once the lights are going the
  // limbs fall; true while anything moves.
  stepCollapse(dt) {
    if (!this.dead) return false;
    let moving = false;
    if (this.spinK > 0) { this.spinK = Math.max(0, this.spinK - dt / COLLAPSE.spinStop); moving = true; }
    if (this.collapse >= 0 && this.collapse < COLLAPSE.at) {
      this.collapse += dt;
      if (this.collapse >= COLLAPSE.at) this.collapseWants();
      moving = true;
    }
    return moving;
  }
  // MechRig._collapse_wants: worked from the pose at rest (a held form's with it). A walker sinks on the
  // limbs it stands on, its feet planted; a biped slumps forward at the waist; every other loose joint
  // hangs what it carries where its weight takes it, the outermost first, within its limits and above
  // the floor; nothing tips the body, and an airborne machine lands on what hangs lowest (collapseFloor).
  collapseWants() {
    if (!(this.size > 0)) this.size = this.modelSize();
    this.model.updateMatrixWorld(true);
    this.modelInv = this.model.matrixWorld.clone().invert();
    const held = {}, deg = {};
    for (const [name, j] of Object.entries(this.joints)) { held[name] = j.rotation.clone(); deg[name] = {...(this.formRot[name] || v3())}; this.turnTo(name, deg[name], false); }
    this.model.updateMatrixWorld(true);
    this.collapseFloor = this.airborne ? this.lowestUnder(this.model) : 0;
    let sink = 0, limbs = [];
    if (!this.airborne) {
      limbs = this.plantedLimbs(COLLAPSE.touch * Math.max(1, this.size));
      const [d, turns] = this.sinkTurns(limbs, deg);
      sink = d;
      for (const [name, t] of Object.entries(turns)) { deg[name] = add3(deg[name], t); this.turnTo(name, deg[name]); }
    }
    const planted = new Set(limbs.flat());
    const hands = limbs.some(t => !t[0].startsWith("hip"));
    if (limbs.length && !hands) for (const name of Object.keys(this.joints)) if (name.startsWith("waist")) { deg[name] = add3(deg[name], v3(-COLLAPSE.waist, 0, 0)); this.turnTo(name, deg[name]); }
    const floorY = this.collapseFloor + sink, slack = [], floorOf = {};
    for (const [name, j] of Object.entries(this.joints)) {
      if (this.spinners[name] || (this.spin && this.spin.has(name)) || planted.has(name) || COLLAPSE_SKIP.some(w => name.startsWith(w))) continue;
      const low = this.lowestUnder(j);
      if (low === Infinity) continue;
      floorOf[name] = Math.min(floorY, low);
      slack.push([this.jointDepth(j), name]);
    }
    slack.sort((a, b) => b[0] - a[0]);
    for (let pass = 0; pass < COLLAPSE.passes; pass++) for (const [, name] of slack) this.hang(name, deg, floorOf[name]);
    if (this.airborne) this.collapseFloor = this.lowestUnder(this.model);   // it lands on what hangs lowest once it has slumped
    for (const [name, j] of Object.entries(this.joints)) {
      const f = this.formRot[name] || v3(), want = v3(deg[name].x - f.x, deg[name].y - f.y, deg[name].z - f.z);
      if (Math.hypot(want.x, want.y, want.z) > 0.01) this.wantRot[name] = want;
      j.rotation.copy(held[name]);
    }
    this.model.updateMatrixWorld(true);
    this.bodyWantSlide = v3(0, 0, -sink);   // authored: x right, y forward, z up (MechRig.offset_of)
    this.bodyWantRot = v3();
  }
  turnTo(name, deg, update = true) { const r = this.rest[name], e = eulerOf(deg), j = this.joints[name]; j.rotation.set(r.x + e.x, r.y + e.y, r.z + e.z, "YXZ"); if (update) j.updateMatrixWorld(true); }
  turnBy(name, by, sg = 1) { const e = eulerOf(by), j = this.joints[name]; j.rotation.set(j.rotation.x + sg * e.x, j.rotation.y + sg * e.y, j.rotation.z + sg * e.z, j.rotation.order); j.updateMatrixWorld(true); }   // a joint turned `by` degrees more than it stands (sg -1: turned back)
  inModel(node) { return new window.THREE.Matrix4().multiplyMatrices(this.modelInv, node.matrixWorld); }
  jointDepth(node) { let n = 0; const all = new Set(Object.values(this.joints)); for (let p = node.parent; p && p !== this.model; p = p.parent) if (all.has(p)) n++; return n; }
  // MechRig._lowest_under: the lowest point of the shown surfaces under a node, in the model's frame.
  lowestUnder(node) { return lowestOf(node, o => this.inModel(o)); }
  // MechRig._subtree_centre: the centroid of every shown vertex under a node, in the model's frame.
  subtreeCentre(node) {
    const T = window.THREE, sum = new T.Vector3(); let n = 0;
    const walk = (o) => {
      if (o.visible === false) return;
      if (o.isMesh && o.geometry && !o.userData.halo && o.geometry.attributes.position) {
        const [c, k] = centroidOf(o.geometry);
        sum.add(c.clone().applyMatrix4(this.inModel(o)).multiplyScalar(k)); n += k;
      }
      for (const c of o.children) walk(c);
    };
    walk(node);
    return n ? sum.multiplyScalar(1 / n) : null;
  }
  // MechRig._planted_limbs: a leg's hip, knee and ankle, and an arm's shoulder, elbow and wrist (or hand)
  // when its end is on the floor; none unless it stands on a leg.
  plantedLimbs(touch) {
    const out = [];
    for (const name of Object.keys(this.joints)) {
      let trio = null;
      if (name.startsWith("knee")) { const s = name.slice(4); trio = ["hip" + s, name, "ankle" + s]; }
      else if (name.startsWith("elbow")) { const s = name.slice(5); trio = ["shoulder" + s, name, this.joints["wrist" + s] ? "wrist" + s : "hand" + s]; }
      if (!trio || !this.joints[trio[0]] || !this.joints[trio[2]]) continue;
      if (this.lowestUnder(this.joints[trio[2]]) > touch) continue;
      out.push(trio);
    }
    return out.some(t => t[0].startsWith("hip")) ? out : [];
  }
  // MechRig._foot_joint: the joint a planted limb's foot turns at (planting): its end, or, under a leg's ankle, the joint its model names
  // for the foot itself, "foot" and the leg's own suffix (the Ammit's hock is a hinge with the foot's beam rigid under it, and its pad and
  // claws turn and tilt at the ball of the foot)
  footJoint(trio) { const end = trio[2], foot = "foot" + end.slice(5); return end.startsWith("ankle") && this.joints[foot] ? foot : end; }
  // MechRig._end_for: where a limb's end goes (the model's frame) for the joint its foot turns at to come to `target`: there, where that
  // joint is its end; else short of it by the way from its end to that joint as the limb lies now, which its reach keeps turned as it is
  endFor(trio, foot, target) { return foot === trio[2] ? target : target.clone().sub(originOf(this.inModel(this.joints[foot])).sub(originOf(this.inModel(this.joints[trio[2]])))); }
  // MechRig._end_lean: the degrees the hinge over a foot that turns under its limb's end (footJoint) adds so that the way down from it to
  // the foot's joint lies as it would but for a pivot stance that carries the body (this.lean): of that turn, the turn about the hinge's
  // own axle. Nothing for a foot that turns at its limb's end, or under no such stance.
  endLean(trio, foot) {
    if (foot === trio[2] || !this.lean) return null;
    const T = window.THREE, u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[trio[2]]))).normalize(), q = this.lean;
    return v3(wrapPi(2 * Math.atan2(q.x * u.x + q.y * u.y + q.z * u.z, q.w)) / D2R, 0, 0);
  }
  // MechRig._sink_turns: the most of COLLAPSE.sink every planted limb reaches, its belly clear of the floor.
  sinkTurns(limbs, deg) {
    if (!limbs.length) return [0, {}];
    const T = window.THREE, at = (n) => new T.Vector3().setFromMatrixPosition(this.inModel(this.joints[n]));
    let span = Infinity;
    for (const t of limbs) span = Math.min(span, at(t[0]).y - at(t[2]).y);
    const want = COLLAPSE.sink * Math.max(0, span), floorY = Math.min(0, this.lowestUnder(this.model));
    let best = [0, {}], lo = 0, hi = want;
    for (let step = 0; step < 12; step++) {
      const d = step === 0 ? hi : (lo + hi) / 2, turns = {};
      let ok = d > 0;
      for (const t of limbs) { if (!ok) break; const r = this.sinkLimb(t, d, deg); if (!r) ok = false; else Object.assign(turns, r); }
      if (ok) {
        for (const [n, v] of Object.entries(turns)) this.turnTo(n, add3(deg[n], v));
        ok = this.lowestUnder(this.model) - d >= floorY - 0.05;
        for (const n of Object.keys(turns)) this.turnTo(n, deg[n]);
      }
      if (ok) { best = [d, turns]; if (step === 0) break; lo = d; } else hi = d;
    }
    return best;
  }
  // MechRig._sink_limb: a two-link reach in the plane the middle joint turns in, the end kept where it
  // stands and as it stands while the machine sinks `d`.
  sinkLimb(trio, d, deg) {
    const T = window.THREE;
    return this.reachLimb(trio, new T.Vector3().setFromMatrixPosition(this.inModel(this.joints[trio[2]])).add(new T.Vector3(0, d, 0)), deg);
  }
  // MechRig._reach_limb: the two-link reach toward any point in the limb's plane (the model's frame), the
  // end keeping how it is turned; an end that yaws about its middle (a radial leg's ankle) turned back whole (endBack).
  reachLimb(trio, target, deg) {
    const T = window.THREE, axle = (n) => new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[n]))).normalize();
    const pos = (n) => new T.Vector3().setFromMatrixPosition(this.inModel(this.joints[n]));
    const u = axle(trio[1]), ur = axle(trio[0]), ue = axle(trio[2]);
    const whole = Math.abs(this.rest[trio[2]].y + eulerOf(deg[trio[2]]).y) > 1e-6;
    if (Math.abs(u.dot(ur)) < 0.95 || (Math.abs(u.dot(ue)) < 0.95 && !whole)) return null;
    const a = new T.Vector3(0, 1, 0), b = new T.Vector3().crossVectors(u, a);
    if (b.length() < 0.5) return null;
    b.normalize();
    const h = pos(trio[0]), km = pos(trio[1]).sub(h), em = pos(trio[2]).sub(h);
    const tm = target.clone().sub(h), k2 = [km.dot(a), km.dot(b)], e2 = [em.dot(a), em.dot(b)], t2 = [tm.dot(a), tm.dot(b)];
    const l1 = Math.hypot(k2[0], k2[1]), l2 = Math.hypot(e2[0] - k2[0], e2[1] - k2[1]), reach = Math.hypot(t2[0], t2[1]);
    if (l1 < 0.001 || l2 < 0.001 || reach >= l1 + l2 - 0.001 || reach <= Math.abs(l1 - l2) + 0.001) return null;
    const shin0 = [e2[0] - k2[0], e2[1] - k2[1]], bend = Math.sign(k2[0] * shin0[1] - k2[1] * shin0[0]);
    const aim = Math.atan2(t2[1], t2[0]), spread = Math.acos(clamp((l1 * l1 + reach * reach - l2 * l2) / (2 * l1 * reach), -1, 1));
    const wrap = (x) => { while (x > Math.PI) x -= 2 * Math.PI; while (x < -Math.PI) x += 2 * Math.PI; return x; };
    for (const sg of [1, -1]) {
      const a1 = aim + sg * spread, k = [Math.cos(a1) * l1, Math.sin(a1) * l1], shin = [t2[0] - k[0], t2[1] - k[1]];
      if (bend !== 0 && Math.sign(k[0] * shin[1] - k[1] * shin[0]) !== bend) continue;
      const dRoot = wrap(a1 - Math.atan2(k2[1], k2[0]));
      const dMid = wrap((Math.atan2(shin[1], shin[0]) - a1) - (Math.atan2(shin0[1], shin0[0]) - Math.atan2(k2[1], k2[0])));
      const dEnd = -(dRoot + dMid);
      const out = {[trio[0]]: v3(dRoot / D2R * Math.sign(u.dot(ur)), 0, 0), [trio[1]]: v3(dMid / D2R, 0, 0),
        [trio[2]]: whole ? this.endBack(trio[2], dEnd, deg[trio[2]]) : v3(dEnd / D2R * Math.sign(u.dot(ue)), 0, 0)};
      for (const [n, v] of Object.entries(out)) {
        const m = this.meta[n] || {};
        if ((m.axis || "pitch") !== "pitch") return null;
        const total = add3(deg[n], v), c = clampDegrees(total, m.limits);
        if ((n !== trio[2] || !this.ankleTurns(n)) && Math.hypot(c.x - total.x, c.y - total.y, c.z - total.z) > 0.5) return null;   // past a limit (a turning ankle only turns its foot, and stops at its own)
      }
      return out;
    }
    return null;
  }
  // MechRig._end_back: the degrees a limb's end adds to `now` so that it keeps how it is turned while its middle turns `by`
  // (radians) about its own axle: that turn undone in the middle's frame, whole (reachLimb).
  endBack(jn, by, now) {
    const T = window.THREE, rest = this.rest[jn], e = eulerOf(now);
    const q = new T.Quaternion().setFromAxisAngle(new T.Vector3(1, 0, 0), by).multiply(new T.Quaternion().setFromEuler(new T.Euler(rest.x + e.x, rest.y + e.y, rest.z + e.z, "YXZ")));
    return sub3(this.degreesNear(jn, new T.Euler().setFromQuaternion(q, "YXZ"), now), now);
  }
  // MechRig._degrees_near: the degrees a joint stands at so that it is turned as `e` (an Euler, YXZ) has it in its parent's
  // frame: of the two ways a turn reads in degrees, the one nearer `now`.
  degreesNear(jn, e, now) {
    const rest = this.rest[jn];
    let best = now, least = Infinity;
    for (const alt of [v3(e.x, e.y, e.z), v3(Math.PI - e.x, e.y + Math.PI, e.z + Math.PI)]) {
      const d = v3((alt.x - rest.x) / D2R, (alt.y - rest.y) / D2R, -(alt.z - rest.z) / D2R);
      for (const c of ["x", "y", "z"]) d[c] = now[c] + (fposmod(d[c] - now[c] + 180, 360) - 180);
      const far = (d.x - now.x) ** 2 + (d.y - now.y) ** 2 + (d.z - now.z) ** 2;
      if (far < least) { least = far; best = d; }
    }
    return best;
  }
  // MechRig._hang: the turn about a slack joint's own axle that brings the middle of what it carries
  // under it, within its limits, eased back so what it carries keeps above `floorY`.
  hang(name, deg, floorY, frame = null) {   // MechRig._hang; `frame` a death's tipped body (its own transform), down its down
    const T = window.THREE, j = this.joints[name], m = this.meta[name] || {}, axis = m.axis || axisFor(name), i = AXES.indexOf(axis);
    if (i < 0) return;
    const centre = this.subtreeCentre(j);
    if (!centre) return;
    const inFrame = (mx) => frame ? frame.clone().multiply(mx) : mx;
    if (frame) centre.applyMatrix4(frame);
    const xj = inFrame(this.inModel(j)), o = new T.Vector3().setFromMatrixPosition(xj);
    const u = new T.Vector3(...[[1, 0, 0], [0, 1, 0], [0, 0, -1]][i]).applyMatrix4(new T.Matrix4().extractRotation(xj)).normalize();
    const r = centre.clone().sub(o), g = new T.Vector3(0, -1, 0);
    const rp = r.clone().sub(u.clone().multiplyScalar(r.dot(u))), gp = g.clone().sub(u.clone().multiplyScalar(g.dot(u)));
    if (gp.length() < 0.3 || rp.length() < 0.05) return;
    let turn = Math.atan2(u.dot(new T.Vector3().crossVectors(rp, gp)), rp.dot(gp)) / D2R;
    const k = ["x", "y", "z"][i], now = {...deg[name]}, edges = (m.limits || {})[axis];
    if (Math.abs(turn) > 170 && Array.isArray(edges) && edges.length === 2) turn = Math.abs(turn) * (edges[1] - now[k] >= now[k] - edges[0] ? 1 : -1);   // balanced on top: the way its limits give it room
    let to = {...now}; to[k] = now[k] + turn;
    to = clampDegrees(to, m.limits);
    const mix = (f) => v3(now.x + (to.x - now.x) * f, now.y + (to.y - now.y) * f, now.z + (to.z - now.z) * f);
    const lowest = () => frame ? lowestOf(j, ob => frame.clone().multiply(this.inModel(ob))) : this.lowestUnder(j);
    this.turnTo(name, to);
    if (lowest() < floorY - 0.01) {
      this.turnTo(name, now);
      if (lowest() >= floorY - 0.01) {
        let lo = 0, hi = 1;
        for (let s = 0; s < 10; s++) { const f = (lo + hi) / 2; this.turnTo(name, mix(f)); if (lowest() < floorY - 0.01) hi = f; else lo = f; }
        to = mix(lo);
      } else {   // it starts through the floor: the turn within its limits nearest hanging that keeps it above, or the one that lifts it most (MechRig._hang)
        const [a0, a1] = Array.isArray(edges) && edges.length === 2 ? edges : [-180, 180];
        let best = null, far = Infinity, fallback = to, top = -Infinity;
        for (let s = 0; s <= HANG_SCAN; s++) {
          const tryv = {...to}; tryv[k] = a0 + (a1 - a0) * s / HANG_SCAN;
          this.turnTo(name, tryv);
          const low = lowest();
          if (low >= floorY - 0.01 && Math.abs(tryv[k] - to[k]) < far) { far = Math.abs(tryv[k] - to[k]); best = tryv; }
          if (low > top) { top = low; fallback = tryv; }
        }
        to = best || fallback;
      }
      this.turnTo(name, to);
    }
    deg[name] = to;
  }
  stepGutter(dt) {
    if (!this.gutter || this.gutter.t >= this.gutter.end) return false;
    this.gutter.t += dt;
    for (const g of this.gutter.mats) {
      const [m, , c, start] = g, local = this.gutter.t - start;   // a part its death keys gutters once it has landed
      if (local < 0) continue;
      if (!g[4]) { g[1] = m.emissiveIntensity; g[4] = true; if (this.beams.has(m)) this.beamLit.set(m, this.beams.get(m).some(n => n.visible)); }   // its light as its gutter starts
      const k = gutterK(local), paint = DEAD_PAINT + (1 - DEAD_PAINT) * k;   // the paint stutters out with the light (MechRig)
      for (const n of this.beams.get(m) || []) n.visible = !!this.beamLit.get(m) && k > BEAM_GUTTER;   // a beam lit as it was lost stutters out with its light
      m.emissiveIntensity = g[1] * k;
      m.color.copy(c).multiplyScalar(paint);
      for (const h of this.halos.get(m) || []) { h.uniforms.light.value = Math.pow(m.emissiveIntensity, 1 / 2.2); h.uniforms.presence.value = 0; }
    }
    return true;
  }
  tick(delta, acting = true) {
    let moved = this.stepFlashes(delta), left = delta;
    if (this.stepGutter(delta)) moved = true;
    if (this.impact >= 0) { this.impact += delta; if (this.impact >= IMPACT_S) this.impact = -1; moved = true; }   // a death's landing beat (MechRig._step)
    if (this.stepCollapse(delta)) moved = true;
    this.stepPlumes();
    acting = acting && !this.dead;
    if (this.stepFlares(delta)) moved = true;
    this.waitBudget = Math.min(delta, WAIT_TICK_MAX);
    while (left > 0) { const dt = Math.min(left, STEP); left -= dt; if (this.step(dt, acting)) moved = true; }
    if (this.formsStep(delta)) moved = true;   // the held forms turn on their own clock
    if (this.spinsHeldStep(delta)) moved = true;   // a status's spin, held on the page by its chip
    if (this.countDisplays.length) {   // no fight on this page: every display counts up a part a second until it falls, as RIFTGATE_COUNT_DEBUG has it in the game
      this.countDebugT += delta;
      if (this.countDebugT >= COUNT_DEBUG_PERIOD) {
        this.countDebugT -= COUNT_DEBUG_PERIOD;
        const up = {};
        for (const d of this.countDisplays) up[d.source] = (Math.max(0, d.n) + 1) % (d.parts.length + 1) - d.ahead;   // a part more lit, counted in parts
        this.showCounts(up);
      }
      this.countsStep(delta);
    }
    for (const [name, r] of Object.entries(this.spinners)) {
      const lk = this.locked[name];
      if (lk) {   // the act playing locks it: it eases onto its step and holds there
        lk[2] = Math.min(lk[2] + delta, PARK_TIME);
        const u = lk[2] / PARK_TIME;
        this.spun[name] = lerp(lk[0], lk[1], u * u * (3 - 2 * u));
      } else {
        const s = this.spun[name] + (r[0] + (r[1] - r[0]) * this.blend) * delta * this.spinK;
        this.spun[name] = ((s % 360) + 360) % 360;
      }
      moved = true;
    }
    if (moved) { this.pose(); this.holdDeathFloor(); }
  }
  step(dt, acting) {
    let moved = false;
    if (this.current) {
      this.t += dt; this.evaluateAct(); moved = true;
      if (this.t >= (this.until >= 0 ? this.until : (this.current.duration || 0))) this.endAct(true);
    } else if (acting && this.actSet().length && !this.moving && !this.square) {   // MechRig._step: a pilot on the move, or squaring up, has no hands free for an act
      const spent = Math.min(dt, this.waitBudget || 0); this.waitBudget -= spent; this.wait -= spent;
      if (this.wait <= 0) { const next = this.choose(); if (next) { this.start(next); this.evaluateAct(); moved = true; } }
    }
    const bw = this.bodyWantRot, bs = this.bodyWantSlide;
    if (Object.keys(this.servo).length || Object.keys(this.wantRot).length || bw.x || bw.y || bw.z || bs.x || bs.y || bs.z) { this.follow(dt); moved = true; }
    if (this.strikes.length) {
      for (const st of this.strikes) st.t += dt;
      this.strikes = this.strikes.filter(st => st.t < st.up + st.down);
      moved = true;
    }
    if (this.aimAt) { this.aimAt.t += dt; if (this.aimAt.t >= AIM_UP + this.aimAt.hold + AIM_DOWN) this.aimAt = null; moved = true; }
    return moved;
  }
  // The blows alone, for a paused stage: a blow always plays out (Ryan, 5 October: they only
  // played while an act was running, since a paused stage advanced nothing).
  tickStrikes(delta) {
    const turning = this.formsStep(delta);   // a form held or let go on a paused stage turns all the same
    const flaring = this.stepFlares(delta) || this.stepGutter(delta);
    const falling = this.stepCollapse(delta);
    this.stepPlumes();
    if (this.aimAt) { this.aimAt.t += delta; if (this.aimAt.t >= AIM_UP + this.aimAt.hold + AIM_DOWN) this.aimAt = null; }
    if (this.current && this.until >= 0) {   // a firing slice is a blow, and plays out on a paused stage too, in steps no longer than STEP
      let left = delta;
      while (left > 1e-9 && this.current) { const dt = Math.min(left, STEP); left -= dt; this.t += dt; this.evaluateAct(); this.follow(dt); if (this.t >= this.until) this.endAct(true); }
      for (const st of this.strikes) st.t += delta;
      this.strikes = this.strikes.filter(st => st.t < st.up + st.down);
      this.pose(); return;
    }
    // What a slice or a slump left raised comes home (or falls) on a paused stage too (Ryan, 3 November:
    // the Badger's claw "needs to come back down after attacking"; the slice ended, nothing ran its servos).
    const bw = this.bodyWantRot, bs = this.bodyWantSlide;
    const homing = Object.keys(this.servo).length || Object.keys(this.wantRot).length || bw.x || bw.y || bw.z || bs.x || bs.y || bs.z;
    if (homing) { let left = delta; while (left > 1e-9) { const dt = Math.min(left, STEP); left -= dt; this.follow(dt); } }
    if (!this.strikes.length && !this.aimAt) { if (turning || flaring || falling || homing) this.pose(); return; }
    for (const st of this.strikes) st.t += delta;
    this.strikes = this.strikes.filter(st => st.t < st.up + st.down);
    this.pose();
  }
  // A blow (MechRig.strike): `only` the joints of the weapon that fired, `recoil` (in the body's
  // parent's frame) a gun on the body kicking the whole machine back, `lead` the wait while it aims.
  strike(ranged, only = [], recoil = null, lead = 0) {
    if (recoil) this.strikes.push({joint: "@body", vec: v3(), recoil, up: 0.05, down: 0.22, t: -lead});
    const armed = {}, named = only.length > 0 || !!recoil;
    for (const hp of Object.values(this.hardpoints)) { const o = this.jointOf(hp); if (o) armed[o] = true; }
    for (const name of Object.keys(this.joints)) {
      if (named && !only.includes(name)) continue;
      const m = this.meta[name], axis = m.axis;
      let swing;
      if (ranged && (armed[name] || only.includes(name)) && m.slide) {   // a gun that only runs in and out of its port kicks back along its line (MechRig.strike)
        this.strikes.push({joint: name, vec: v3(), slide: v3(-m.slide[0] * RECOIL_SLIDE, -m.slide[1] * RECOIL_SLIDE, -m.slide[2] * RECOIL_SLIDE), up: 0.05, down: 0.2, t: -lead});
        continue;
      }
      if (ranged) { if (!armed[name] && !only.includes(name)) continue; swing = 5; }   // a joint named kicks though it carries no mount (a fixed gun on a wrist)
      else if (m.swing) swing = -29;
      else if (named) swing = -15;   // a melee piece on a joint that is not an arm's: a jab
      else continue;
      const lim = m.limits[axis];
      if (Array.isArray(lim) && lim.length === 2) {
        if (swing > 0 && lim[1] <= 0 && lim[0] < 0) swing = -swing;
        else if (swing < 0 && lim[0] >= 0 && lim[1] > 0) swing = -swing;
      }
      const vec = v3(); vec[["x", "y", "z"][AXES.indexOf(axis)]] = swing;
      this.strikes.push({joint: name, vec, up: ranged ? 0.05 : 0.10, down: ranged ? 0.2 : 0.28, t: -lead});
    }
    this.pose();
  }
  fireFlare(mesh, look, lead = 0) { mesh.material.uniforms.spin.value = Math.random() * Math.PI * 2; this.flares.push({mesh, look, t: -lead}); }
  stepFlares(dt) {
    if (!this.flares.length) return false;
    for (const f of this.flares) { f.t += dt; const k = flareStrength(f.look, f.t); f.mesh.material.uniforms.strength.value = k; f.mesh.visible = k > 0; }
    this.flares = this.flares.filter(f => { const live = f.t < flareLasts(f.look); if (!live) f.mesh.visible = false; return live; });
    return true;
  }
  // The turn onto a target (MechRig.aim): a yaw joint, or "@body" for a hover's or a flyer's pivot.
  aim(joint, deg, hold) { if (joint !== "@body" && !this.joints[joint]) return; this.aimAt = {joint, deg, hold: Math.max(0, hold), t: 0}; }
  aimEnvelope() {
    const a = this.aimAt; if (!a) return 0;
    if (a.t < AIM_UP) { const f = a.t / AIM_UP; return 1 - (1 - f) * (1 - f); }
    if (a.t < AIM_UP + a.hold) return 1;
    const g = clamp((a.t - AIM_UP - a.hold) / AIM_DOWN, 0, 1); return 1 - g * g * (3 - 2 * g);
  }
  aimJointOver(node) {   // MechRig.aim_joint_over: the nearest yaw joint above a pin, no spinner and no steering
    const steer = (this.gait || {}).steer || {};
    let p = node.parent;
    while (p && p !== this.model) {
      const tag = parseTag(p.name || "");
      if (tag[0] === "joint" && this.joints[tag[1]] && this.meta[tag[1]].axis === "yaw" && !(tag[1] in this.spinners) && !(tag[1] in steer)) return tag[1];
      p = p.parent;
    }
    return "";
  }
  static envelope(st) {
    if (st.t <= 0) return 0;
    if (st.t < st.up) { const f = st.t / st.up; return 1 - (1 - f) * (1 - f); }
    const g = clamp((st.t - st.up) / st.down, 0, 1);
    return 1 - g * g * (3 - 2 * g);
  }
  pose() {
    const openK = this.ajarOpen();
    for (const [name, j] of Object.entries(this.joints)) {
      let deg = add3(add3(this.actRot[name] || v3(), this.gaitRot[name] || v3()), this.formRot[name] || v3()), kick = v3(), ajarSlide = v3();
      if (openK > 0 && this.ajar[name]) {   // the ajar pose, giving way to an act's own swing (MechRig._pose)
        const span = this.ajarSpan[name];
        deg = add3(deg, Rig.ajarShare(mul3(this.ajar[name][0], openK), span[0], this.actRot[name] || v3()));
        ajarSlide = Rig.ajarShare(mul3(this.ajar[name][1], openK), span[1], this.actSlide[name] || v3());
      }
      for (const st of this.strikes) if (st.joint === name) { deg = add3(deg, mul3(st.vec, Rig.envelope(st))); if (st.slide) kick = add3(kick, mul3(st.slide, Rig.envelope(st))); }
      if (this.aimAt && this.aimAt.joint === name) deg = add3(deg, v3(0, this.aimAt.deg * this.aimEnvelope(), 0));
      deg = clampDegrees(deg, this.meta[name].limits);
      if (name in this.spun) { const k = ["x", "y", "z"][AXES.indexOf(this.meta[name].axis)]; deg = {...deg, [k]: deg[k] + this.spun[name]}; }
      const r = this.rest[name], e = eulerOf(deg);
      j.rotation.set(r.x + e.x, r.y + e.y, r.z + e.z, "YXZ");
      const o = offsetOf(add3(add3(add3(add3(this.actSlide[name] || v3(), this.gaitSlide[name] || v3()), this.formSlide[name] || v3()), kick), ajarSlide)), p = this.restPos[name];
      j.position.set(p.x + o.x, p.y + o.y, p.z + o.z);
    }
    const turn = this.aimAt && this.aimAt.joint === "@body" ? v3(0, this.aimAt.deg * this.aimEnvelope(), 0) : v3();
    let bo = offsetOf(add3(add3(this.bodyActSlide, this.bodyMoveSlide), this.formBodySlide));
    const be = eulerOf(add3(add3(add3(this.bodyActRot, this.bodyMoveRot), this.formBodyRot), turn));
    let rock = v3();
    for (const st of this.strikes) if (st.joint === "@body") { const k = Rig.envelope(st); bo = {x: bo.x + st.recoil.x * k, y: bo.y + st.recoil.y * k, z: bo.z + st.recoil.z * k}; rock = add3(rock, mul3(st.vec, k)); }
    const re = eulerOf(add3(rock, v3(impactRock(this.impact ?? -1) * (this.impactK ?? 1), 0, 0)));   // a jolt's nose rocking up, and a death's landing rocking it (MechRig._pose)
    const sh = this.deathShift();   // a death's way along the floor over its planted feet (MechRig._pose)
    this.body.position.set(this.bodyRestPos.x + bo.x + sh[0], this.bodyRestPos.y + bo.y, this.bodyRestPos.z + bo.z + sh[1]);
    this.body.rotation.set(this.bodyRestRot.x + be.x + re.x, this.bodyRestRot.y + be.y + re.y, this.bodyRestRot.z + be.z + re.z, "YXZ");
    const tipped = this.toppleNow();   // a death going on falling past its pose, over the edges it tips across (MechRig._pose)
    if (tipped) { this.body.updateMatrix(); tipped.multiply(this.body.matrix).decompose(this.body.position, this.body.quaternion, this.body.scale); }
    this.body.position.y += this.deathLift || 0;
  }
  // One frame of movement (MechRig.drive): speed in model units a second, aim the travel's
  // bearing against the facing (+ left), turn the facing's turning (+ left), radians; left the
  // model units still to travel before it stops, when the driver knows them (its landing lands on them); ahead the way ahead, for a
  // walker that plans its footfalls: [x, z, the turn made] at each moment on, AHEAD_STEP seconds apart, ending where it comes to rest.
  drive(speed, aim, turn, delta, left = Infinity, ahead = []) {
    if (delta <= 0) return;
    const prev = this.speed;
    this.speed = lerp(this.speed, Math.max(0, speed), 1 - Math.exp(-delta / 0.12));
    this.accel = lerp(this.accel, (this.speed - prev) / delta, 1 - Math.exp(-delta / 0.15));
    const spot = this.spotKey(), byTurn = !!this.turnGait && speed <= 0.5 && spot === "main";   // standing, a machine with a turn option steps round by it, at its stride, or on its feet (spotKey)
    const step = (this.turnGait && speed <= 0.5 ? this.turnGait.gait : this.gait).stride || 40;
    // MechRig.drive: a planned walker's stride counts the way its feet go round (planRound), so a foot stands through no more of the turn
    // than it does of a stride (Ryan, 8 December, of the Polar Bear's: "Pivot still needs fixing")
    const round = this.move.plan && !byTurn ? PLAN.round * this.planRound() : PIVOT_STEP * Math.max(1, step);
    // MechRig.drive: travelling in the gait it starts and stops in, its turn steps that gait round as often as it would its own (the
    // Clydesdale's trot round a sharp corner at two and a half steps a second; Ryan, 14 December: "Still hot steps really fast through the corner")
    const gaitShare = this.startGait && !byTurn ? 1 - this.startWeight() * (1 - Math.max(1, this.startGait.gait.stride || 40) / Math.max(1, this.gait.stride || 40)) : 1;
    // MechRig.drive: and, under way, the way its turning ankles let its feet stand (planStand): no foot through more of a turn than its ankle holds
    const stand = this.move.plan && !byTurn ? this.planStand() : 0;
    const pivot = this.pivotRate(turn, this.speed, round, gaitShare, stand);
    // the way ahead, with the stride each moment of it comes after: its travel and its stepping round, as here (MechRig._ahead)
    this.ahead = []; let gone = [0, 0, 0, 0];
    for (const to of ahead) {
      const pace = Math.hypot(to[0] - gone[0], to[1] - gone[1]) / AHEAD_STEP;
      gone = [to[0], to[1], to[2], gone[3] + pace * AHEAD_STEP + this.pivotRate((to[2] - gone[2]) / AHEAD_STEP, pace, round, gaitShare, stand) * AHEAD_STEP];
      this.ahead.push(gone);
    }
    this.moving = speed > 0.5 || pivot > 0;
    const turning = byTurn && pivot > 0;
    // MechRig.drive: a run turning on the spot never runs in place (Ryan, 5 December, of the Cassowary's: "some strange little hops"):
    // its gait stays down and it steps round a foot at a time (planting); so does a walker whose ankles turn (feetTurn), each foot landing turned
    const stance = Object.keys(this.pivotHold || {}).length > 0;
    this.pivotUp = moveToward(this.pivotUp || 0, stance && speed <= 0.5 && pivot > 0 ? 1 : 0, delta / PIVOT_RISE);   // MechRig: its pivot stance, standing by the limbs it leaves down
    // (each limb the stance lifts by its own share of it: the stance's, but walking out of it, when it comes down with its gait's swing)
    const walksOut = stance && speed > 0.5 && !this.startGait;
    if (stance && !walksOut) this.pivotShares(delta);
    this.rounding = !byTurn && speed <= 0.5 && pivot > 0 && (this.runs() || this.feetTurn());
    let target = this.moving && !turning && !this.rounding ? 1 : 0;
    const stood = this.blend < 0.05 || (!!this.landing && this.landed >= 1);   // nothing of the gait showing as this frame begins: standing, or landed
    const plants = this.plantsFeet() || spot === "turn";
    // MechRig.drive: the rate its stride goes at: the travel, and a step round on the spot; a run's never under RUN_CADENCE of its full
    // speed's, its weight the share of that the stride's own rate carries, which falls only as the speed does (a step round giving way
    // to the travel as it sets off shortens nothing)
    let cycle = Math.max(0, speed) + pivot;
    const was = this.speedWas || 0;
    this.speedWas = speed;
    const run = target > 0 && this.runs();
    if (run) {
      const least = RUN_CADENCE * Math.max(1, this.topSpeed || MOVE_REF_SPEED);
      target = speed < was ? Math.min(1, cycle / least) : Math.max(this.blend, Math.min(1, cycle / least));
      cycle = Math.max(cycle, least);
    }
    this.strideK = run ? target : 1;
    this.cycleRate = cycle;   // MechRig._cycle_rate: the rate its stride goes at, the travel and a step round on the spot
    const showing = this.blend > 0;   // some of the gait in as the frame begins (a run's comes down to a stop with its speed, to nothing as it stops)
    // MechRig.drive: a walker sets off with its cycle where its feet are nearest where they stand (squareStarts), so it steps off from
    // them rather than out from under them (as it sets off: a run's weight comes up with its speed, and down with it to a stop); with a
    // foot off the floor as it does, where its cycle has that foot up (startPhase). Squaring up after a walk, its stride still has its
    // feet where the walk left them and goes on from there; once it has stepped round on the spot its stride has them nowhere
    // (`rounded`), and it starts as from standing (the turn onto its way done a frame before it rolled, a squaring one frame old kept
    // the Ammit's stride where its step round had left it: its right foot in the last of a swing, dragged 7 units along the floor)
    if (this.rounding) this.rounded = true;
    if (target > 0 && was <= 0.5) {
      if (plants && this.blend < 0.05 && (!this.square || this.rounded) && !this.startGait && !this.dead && this.squarePlan("main").length) this.mainOffset = this.startPhase() * Math.max(1, this.gait.stride || 40) - this.dist;
      this.rounded = false;
    }
    this.blend = moveToward(this.blend, target, delta / (target > 0 ? MOVE_BLEND_IN : MOVE_BLEND_OUT));
    this.turnBlend = moveToward(this.turnBlend || 0, turning ? 1 : 0, delta / (turning ? MOVE_BLEND_IN : TURN_BLEND_OUT));
    // MechRig.drive: the stride counts the travel itself, never the smoothed speed: that trailed the body, so a foot down was
    // dragged along as it pulled away and shoved on as it stopped
    const strideMain = Math.max(1, this.gait.stride || 40), wasAt = (this.dist + (this.mainOffset || 0)) / strideMain;   // where its stride is, counted on from its start
    this.dist += (Math.max(0, speed) + pivot) * delta;
    if (run) this.mainOffset = (this.mainOffset || 0) + (cycle - Math.max(0, speed) - pivot) * delta;   // a run's stride kept at its least cadence, ahead of its travel
    // MechRig.drive: its last strides planned (Ryan, 6 December: "over or undershooting the steps and having to correct their stance"): over
    // its last STOP_PLAN strides of travel its stride goes at the rate that brings it to a phase it stops at (squareStops), the one nearest
    // where its own would, as its travel runs out, so it stops on its feet rather than stepping them square after; never a run's (of the
    // Cassowary's, so planned: "lost its loping gait and is hot stepping its legs fast"): its stride runs on ahead of its travel as it slows.
    // Nor while a turn steps its stride round faster than its travel does (pivot): that share of its stride is no travel, and its stop is
    // planned again once the turn is through (held to its travel through a sharp corner a stride and a half from its stop, the Ammit's
    // stride went at under half the rate its feet's landings were planned by, and each stood through three times the turn it had landed for)
    const stops = this.squareStops.main || [];
    if (plants && !run && !this.startGait && !this.dead && speed > 0.5 && !(pivot > 0) && left > 1e-3 && left < STOP_PLAN * strideMain && stops.length) {
      const nowAt = () => (this.dist + (this.mainOffset || 0)) / strideMain;
      if (this.stopAt == null) {
        const natural = nowAt() + left / strideMain;
        this.stopAt = Infinity;
        for (const st of stops) for (const k of [-1, 0, 1]) { const at = Math.floor(natural) + st + k; if (at > wasAt + 1e-4 && Math.abs(at - natural) < Math.abs(this.stopAt - natural)) this.stopAt = at; }
      }
      const want = wasAt + (this.stopAt - wasAt) * Math.min(1, Math.max(0, speed) * delta / left);
      this.mainOffset = (this.mainOffset || 0) + (want - nowAt()) * strideMain;
    } else this.stopAt = null;
    if (this.moving && this.square) this.cutSquare();
    else if (plants && !this.moving && !this.square && (showing || !!(this.plants && this.plants.limbs)) && !this.dead) this.squareUp();   // its gait showing as it stops, or its feet where a step round on the spot left them
    if (speed > 0.5 || this.speed > 0.5) {   // MechRig._travel: rolling since it last stood still
      if (!(this.travel > 0)) {   // a pilot on the move has no hands free for an act (MechRig): what it was at goes home as it sets off
        if (this.current) this.endAct(true);
        this.setOff(stood); this.off = stood && this.takeoff ? 0 : -1; this.offW = 1; this.landed = 0;
      }
      this.travel = (this.travel || 0) + this.speed * delta;
      if (this.off >= 0) {   // over the travel itself, so a foot the takeoff plants stays planted; a stop before it is through stands it down as the gait's blend goes
        this.off += Math.max(0, speed) * delta;
        this.offW = moveToward(this.offW, speed > 0.5 ? 1 : 0, delta / (speed > 0.5 ? MOVE_BLEND_IN : MOVE_BLEND_OUT));
        if (this.off >= this.takeoff.length || this.offW <= 0) this.off = -1;
      }
    } else { this.travel = 0; this.handing = false; this.off = -1; }
    if (this.landing) {   // its landing over the travel left, never back; a stop with some still to land finishes it where it stands, one with none begun has stood down by the gait's blend
      if (this.travel > 0 && left < this.landing.length) this.landed = Math.max(this.landed, 1 - Math.max(0, left) / this.landing.length);
      else if (!(this.travel > 0)) this.landed = this.landed > 0 ? moveToward(this.landed, 1, delta / LANDING_FINISH) : 1;
    }
    const mv = this.move;
    // MechRig.drive: it banks by the share of its turn its path makes, so never into the turn onto its way as it sets off
    const pathStep = wrapPi(aim - this.aimWas), ease = 1 - Math.exp(-delta / 0.3); this.aimWas = aim;
    this.pathTurn = lerp(this.pathTurn, clamp(turn + (Math.abs(pathStep) < AIM_JUMP ? pathStep / Math.max(delta, 1e-4) : 0), -PATH_TURN_MOST, PATH_TURN_MOST), ease);
    this.turnEased = lerp(this.turnEased, clamp(turn, -PATH_TURN_MOST, PATH_TURN_MOST), ease);
    const cornering = turn * (Math.abs(this.turnEased) > 1e-4 ? clamp(PATH_SHARE * this.pathTurn / this.turnEased, 0, 1) : 1);
    this.bank = lerp(this.bank, (mv.bank || 0) * clamp(-cornering / BANK_TURN, -1, 1) * clamp(this.speed / BANK_SPEED, 0, 1), ease);
    if (Array.isArray(mv.tilt) && mv.tilt.length >= 2) {
      // MechRig: a third number sheds that share of the nose-down at the whole bank's turn rate (it pulls into the corner)
      const share = clamp(this.speed / MOVE_REF_SPEED, 0, 1), f = 1 - Math.exp(-delta / 0.35), pull = mv.tilt.length >= 3 ? mv.tilt[2] * clamp(Math.abs(cornering) / BANK_TURN, 0, 1) : 0;
      this.tiltP = lerp(this.tiltP, -mv.tilt[0] * Math.cos(aim) * (1 - pull) * share, f);
      this.tiltR = lerp(this.tiltR, -mv.tilt[1] * Math.sin(aim) * share, f);
    }
    this.drift = lerp(this.drift, (mv.slide || 0) * DRIFT_UNITS * Math.sin(aim) * clamp(this.speed / MOVE_REF_SPEED, 0, 1), 1 - Math.exp(-delta / 0.3));
    // MechRig: steered joints follow the turn on a servo, eased toward their limits (the nineteenth notes)
    for (const [name, k] of Object.entries(this.gait.steer || {})) this.steerVal[name] = lerp(this.steerVal[name] || 0, this.steerSoft(name, turn * k), 1 - Math.exp(-delta / STEER_EASE));
    if (walksOut) this.pivotSwings();
    this.evaluateGait(aim, turn);
    if (this.square) this.squaring(delta);
    else if (this.unsquareT >= 0) this.unsquaring(delta);
    if (this.moving && plants && !(this.turnBlend > 0) && !this.square && !this.dead) this.planting(Math.max(0, speed), aim, turn, delta);   // MechRig._planting
    else { this.plants = {}; this.pose(); }
  }
  // MechRig._start_phase: the phase a walker's stride sets off at: where its feet are nearest where they stand (squareStarts); with a
  // foot off the floor as it sets off (a step round on the spot not yet down), the one of that and the phases it stops at (squareStops)
  // that has the most of its feet as they are, up or down, the first of them where they tie (setting off at its start regardless, the
  // Ammit's left foot lifted with its right still stepping round, neither down for eleven frames)
  startPhase() {
    const plan = this.squarePlan("main"), start = this.squareStarts.main || 0;
    this.squareFrames();
    const up = plan.map(p => this.soleLow(p.sole) - p.floor > SQUARE.touch * p.rise);
    if (!up.some(Boolean)) return start;
    let best = start, least = Infinity;
    for (const at of [start, ...(this.squareStops.main || [])]) {
      let off = 0;
      plan.forEach((p, i) => { if (this.downAt(p, at) === up[i]) off++; });
      if (off < least) { least = off; best = at; }
    }
    return best;
  }
  // MechRig._plants_feet: whether the rig keeps its gait's feet where they stand (planting, squareUp, squareStarts): not for a gait
  // that takes off or lands, whose own strides plant its feet, keyed to its travel and to the travel left
  plantsFeet() { return !this.takeoff && !this.landing; }
  // MechRig._pivot_rate: the rate a turn on the spot steps its stride round at: each foot going round a circle `round` units in radius,
  // never faster than PIVOT_CAP of its full speed, fading out as it gathers PIVOT_FADE of its own; a turn under PIVOT_MIN is a settle
  // and not a step; a planned walker's is what the turn asks over its travel, so its stride never goes slower than its turn steps it round,
  // and travelling it may go as fast as at its full speed, by `share` the stride showing over its own gait's where another shows (drive)
  pivotRate(turn, speed, round, share = 1, stand = 0) {
    if (Math.abs(turn) <= PIVOT_MIN) return 0;
    const top = this.topSpeed || MOVE_REF_SPEED;
    if (this.move.plan) return Math.max(0, Math.min(Math.abs(turn) * (speed > 0.5 ? Math.max(round, stand) : round), (speed > 0.5 ? 1 : PIVOT_CAP) * top) * (speed > 0.5 ? share : 1) - speed);
    return Math.min(Math.abs(turn) * round, PIVOT_CAP * top) * (1 - clamp(speed / PIVOT_FADE, 0, 1));
  }
  // MechRig._plan_stand: the circle a planned walker's stride steps round under way so that no foot on a turning ankle stands through more
  // of a turn than its ankle holds: twice what it may land leading the turn by (ANKLE_LEAD_MOST of its limit: it lands that far ahead of the
  // body and lifts no further behind it), over what its stance takes of its stride. The Nemesis, its feet 12 units from its middle, stepped a
  // slowed sharp corner round at its travel's rate alone, one stance through as much as 105 degrees of it at the worst of its stride, on an
  // ankle that holds 96: the foot lifted early with the other in the air
  planStand() {
    const stride = Math.max(1, this.gait.stride || 40);
    let far = 0;
    for (const p of this.squarePlan("main")) {
      const y = ((this.meta[p.foot] || {}).limits || {}).yaw;
      if (p.side !== 2 || !y) continue;
      const span = 2 * Math.min(Math.abs(y[0]), Math.abs(y[1])) * D2R * ANKLE_LEAD_MOST;
      if (span > 1e-3) far = Math.max(far, Rig.stanceShare(p) * stride / span);
    }
    return far;
  }
  // MechRig._plan_round: how far from the machine's middle the furthest of a planned walker's feet stands: the circle its stride steps round
  planRound() { let far = 1; for (const p of this.squarePlan("main")) far = Math.max(far, Math.hypot(p.mid.x, p.mid.z)); return far; }
  // MechRig._feet_turn: whether it stands on two feet on turning ankles (ankleTurns), which step round on the spot a foot at a time; a
  // walker on four or six walks its gait in place (stepping round one at a time, a foot waiting its turn let the turn run past its ankle)
  // MechRig.reads_ahead: whether its feet land by the way ahead (drive's ahead)
  readsAhead() { const plan = this.squarePlan(this.spotKey()); return !!this.move.plan || (plan.length === 2 && plan.every(p => this.ankleTurns(p.foot))); }
  // MechRig._spot_key: the gait whose feet it steps round on turning on the spot: its turn option's where that stands it on two turning ankles, else its own
  spotKey() { if (!this.turnGait) return "main"; const plan = this.squarePlan("turn"); return plan.length === 2 && plan.every(p => this.ankleTurns(p.foot)) ? "turn" : "main"; }
  feetTurn() { const key = this.spotKey(), plan = this.squarePlan(key); return (this.plantsFeet() || key === "turn") && !this.dead && plan.length === 2 && plan.every(p => this.ankleTurns(p.foot)); }
  // MechRig._runs: whether its gait is a run (RUN_CADENCE): a walker's that flies between its steps (squarePlan) and names no gait to
  // start in, which would carry it up to its speed
  runs() { return this.plantsFeet() && !this.startGait && !this.dead && this.squarePlan("main").length > 0 && !!(this.squareFlies || {}).main; }
  // MechRig._square_up: squaring up as it stops (the bible's walker row: a planted foot never slides): a foot down stays where it
  // stands while the body settles over it, and each foot steps back under the machine, in its gait's own order from where its cycle
  // stopped and at its walk's cadence, the first at once; a foot caught off the floor steps first, from where it hangs. A limb's own
  // joints hold the walk's pose they stopped in until its step and ease to rest across it, its two-link reach (reachLimb, the deaths'
  // own) keeping its foot where it stands, along its step and home at rest; the rest of the gait settles back as it always did.
  // Nothing for a gait that steps no limb (squarePlan).
  squareUp() {
    const T = window.THREE, key = (this.plants || {}).key === "turn" ? "turn" : (this.startWeight() >= 0.5 ? "start" : "main"), plan = this.squarePlan(key);
    if (!plan.length) return;
    const g = this.gaitOf(key), stride = Math.max(1, g.stride || 40);
    const phase = fposmod((this.dist + (key === "main" ? this.mainOffset || 0 : this.startOffset || 0)) / stride, 1);
    const cycle = stride / Math.max(1, this.topSpeed || MOVE_REF_SPEED);   // seconds its cycle takes at full speed
    this.squareFrames();
    const frozen = {}, limbs = [], soles = [];   // the middle of each foot's sole where it stands, and at rest
    for (const p of plan) {
      for (const jn of p.joints) frozen[jn] = [this.gaitRot[jn] || v3(), this.gaitSlide[jn] || v3()];
      // its step is its foot's joint's (footJoint), from where that stands to where it stands at rest
      limbs.push({trio: p.trio, foot: p.foot, joints: p.joints, high: p.high, side: p.side, lock: originOf(this.inParent(this.joints[p.foot])),
        swung: p.joints.some(jn => this.meta[jn].axis === "yaw" || this.meta[jn].radial),   // its root swings it round (squaring)
        radial: !!this.meta[p.foot].radial, head: Rig.headingOf(this.inParent(this.joints[p.foot])), pts: this.solePoints(p.sole)});   // a radial limb's end: its foot's heading as it stands, and its sole's points (below)
      soles.push([this.soleMid(p.sole)]);
    }
    const stood = this.body.quaternion.clone();
    // Where each foot stands at rest: the gait at nought and its body still, whatever else holds it (a form, an act) as it is.
    const saved = [this.gaitRot, this.gaitSlide, this.bodyMoveRot, this.bodyMoveSlide];
    this.gaitRot = {}; this.gaitSlide = {}; this.bodyMoveRot = v3(); this.bodyMoveSlide = v3();
    this.pose(); this.squareFrames();
    const rest = this.body.quaternion.clone();
    for (let i = 0; i < limbs.length; i++) {
      limbs[i].goal = originOf(this.inParent(this.joints[limbs[i].foot]));
      soles[i].push(this.soleMid(plan[i].sole));
      // its foot's heading and how it is turned at rest (the body's parent's frame), and the furthest any point of its sole goes to get there
      const lb = limbs[i], em = this.inParent(this.joints[lb.foot]), rp = this.solePoints(plan[i].sole);
      lb.headRest = Rig.headingOf(em); lb.flat = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(em));
      lb.turned = 0; lb.pts.forEach((q, k) => { lb.turned = Math.max(lb.turned, Math.hypot(rp[k].x - q.x, rp[k].z - q.z)); }); delete lb.pts;
    }
    [this.gaitRot, this.gaitSlide, this.bodyMoveRot, this.bodyMoveSlide] = saved;
    this.pose(); this.squareFrames();
    let first = Infinity;
    for (let i = 0; i < limbs.length; i++) {
      const lb = limbs[i], p = plan[i], lock = lb.lock, goal = lb.goal, rise = p.rise;
      const clear = this.soleLow(p.sole) - p.floor;   // how far its foot is off the floor
      const aloft = clear > SQUARE.touch * rise, soleWay = soles[i][1].clone().sub(soles[i][0]);
      // The way its foot goes: its joint's, or its sole's where that swings further about it (the Cassowary's toes, turning from
      // pushing off to standing); a radial limb's pad, which stands under its end, by the furthest any point of it goes: left turned
      // where it stood, neither its end nor its middle had anywhere to go, so it was not lifted and turned back square on the floor
      // (the Whip Scorpion's, 27 degrees in six frames as it stopped).
      const far = Math.max(Math.hypot(goal.x - lock.x, goal.z - lock.z), Math.hypot(soleWay.x, soleWay.z), lb.radial ? lb.turned : 0);
      const lift = far < SQUARE.still * this.size ? 0 : clamp(SQUARE.reach * far, SQUARE.liftMin * rise, SQUARE.lift * rise);
      lb.aloft = aloft;
      lb.top = Math.max(lock.y - goal.y, lift);   // one already higher holds its height
      lb.fold = clamp(lift / Math.max(0.001, SQUARE.lift * rise), 0, 1);
      lb.dur = clamp(p.swing * cycle, SQUARE.stepMin, SQUARE.stepMax);
      let wait = 0;   // of a cycle, until its next lift in the walk
      if (!aloft && p.lifts.length) { wait = 1; for (const at of p.lifts) wait = Math.min(wait, fposmod(at - phase, 1)); }
      lb.at = wait * cycle;
      first = Math.min(first, lb.at);
    }
    for (const lb of limbs) lb.at -= first;
    this.square = {t: 0, limbs, frozen, stood, rest};
    this.unsquare = null; this.unsquareT = -1;
  }
  // MechRig._square_plan: the limbs a walker squares up on and plants after the gait `key` names ("main", "start" for the gait it starts
  // and stops in, or "handoff" for the stride it changes from that into its own in), read once a gait (useGait clears them): each limb it
  // stands on at rest (plantedLimbs) that the gait's cycles turn, with the joints that go with it (above its root those no other limb
  // hangs from, a spider's coxa; all below its end, a toe), what its foot stands on (soleOf: a heel and a toe, or the Cassowary's toes
  // alone, whatever its end carries) and where that stands at rest, where its end stands at rest (`end`, the body's parent's frame),
  // which way its root turns it aside (`side`, squareRoll), and, its cycle read through at SQUARE.samples phases with the gait wholly in
  // and standing still, how high its sole rises off the floor and how high it is at each of them (`hs`), where it is down as it walks
  // (`downs`), its joints' pose where it is highest, where in the cycle it lifts, and the share of a cycle a step of it spends off the
  // floor; and the phase it sets off at (squareStarts), where its feet are all together nearest where they stand at rest.
  squarePlan(key) {
    if (key === "main" && this.stanceIn()) {   // in its pivot stance it stands on the limbs the stance leaves down, and on each it has let come down (pivotShares)
      const whole = this.wholePlan("main"), down = whole.filter(p => !this.pivotLifts(p) || !(this.pivotShare[p.trio[2]] > 0));
      if (down.length === whole.length) return whole;
      const of = down.map(p => whole.indexOf(p)).join(), plans = this.squarePlans.pivot || (this.squarePlans.pivot = {});
      return plans[of] || (plans[of] = down);
    }
    return this.wholePlan(key);
  }
  wholePlan(key) {
    if (this.squarePlans[key]) return this.squarePlans[key];
    const g = this.gaitOf(key), curves = key === "main" ? this.gaitCurves : key === "turn" ? this.turnGait.curves : (key === "handoff" ? this.startGait.handoff.curves : this.startGait.curves), tracks = g.tracks || {};
    const saved = [this.gaitRot, this.gaitSlide, this.bodyMoveRot, this.bodyMoveSlide, this.blend, this.dist];
    this.gaitRot = {}; this.gaitSlide = {}; this.bodyMoveRot = v3(); this.bodyMoveSlide = v3();
    this.pose(); this.squareFrames();
    if (!(this.size > 0)) this.size = this.modelSize();
    const names = new Map(Object.entries(this.joints).map(([jn, n]) => [n, jn]));   // a joint's node -> its name
    const plan = [], roots = {};   // every joint some limb hangs from -> how many limbs do
    for (const trio of this.plantedLimbs(COLLAPSE.touch * this.size)) {
      if (!trio.every(jn => tracks[jn])) continue;
      const above = [];
      for (let n = this.joints[trio[0]].parent; n && n !== this.model; n = n.parent) if (names.has(n)) { above.push(names.get(n)); roots[names.get(n)] = (roots[names.get(n)] || 0) + 1; }
      const own = [...trio], end = this.joints[trio[2]];
      end.traverse(n => { if (n !== end && names.has(n)) own.push(names.get(n)); });
      const foot = this.footJoint(trio), sole = this.soleOf(this.joints[foot], [0, 0], this.parentInv)[0];
      // which way its root turns it aside (squareRoll): a roll swings an upright leg out, a yaw a splayed one (a spider's) round,
      // whichever moves its foot across its plane the more
      const side = this.sideLever(trio, v3(0, 1, 0)) > this.sideLever(trio, v3(0, 0, 1)) ? 1 : 2;
      plan.push({trio, foot, joints: own, above, sole, floor: this.soleLow(sole), ys: [], high: {}, mid: v3(), end: originOf(this.inParent(end)), ends: [], side});
    }
    for (const p of plan) { for (const jn of p.above) if (roots[jn] === 1) p.joints.push(jn); delete p.above; }
    const stride = Math.max(1, g.stride || 40), hold = this.gait.hold || {}, bh = this.gait.body_hold || [];
    const poseAt = (at) => {   // the gait alone at `at` of its cycle
      this.gaitRot = {}; this.gaitSlide = {}; this.blend = 1; this.dist = stride * at;
      const cyc = [v3(), v3()];
      this.addCycles(g, curves, 1, 0, cyc);
      for (const [name, h] of Object.entries(hold)) if (this.joints[name]) this.gaitRot[name] = add3(this.gaitRot[name] || v3(), v3(h[0], h[1], h[2]));
      if (bh.length >= 6) { cyc[0] = add3(cyc[0], v3(bh[0], bh[1], bh[2])); cyc[1] = add3(cyc[1], v3(bh[4], bh[3], bh[5])); }
      this.bodyMoveSlide = cyc[0]; this.bodyMoveRot = cyc[1];
      this.pose(); this.squareFrames();
    };
    for (let i = 0; i < (plan.length ? SQUARE.samples : 0); i++) {
      poseAt(i / SQUARE.samples);
      for (const p of plan) {
        const y = this.soleLow(p.sole);
        if (!p.ys.length || y > Math.max(...p.ys)) for (const jn of p.joints) p.high[jn] = this.gaitRot[jn] || v3();
        p.ys.push(y);
        p.ends.push(originOf(this.inParent(this.joints[p.trio[2]])));
        const m = this.soleMid(p.sole).clone().applyMatrix4(this.body.matrix.clone().invert()); p.mid.x += m.x / SQUARE.samples; p.mid.y += m.y / SQUARE.samples; p.mid.z += m.z / SQUARE.samples;   // the middle of its cycle, in the body's own frame
        const bi = this.body.matrix.clone().invert(), hp = originOf(this.inParent(this.joints[p.trio[0]])).applyMatrix4(bi), an = originOf(this.inParent(this.joints[p.trio[2]])).applyMatrix4(bi);
        p.hip = p.hip || v3(); p.hip.x += hp.x / SQUARE.samples; p.hip.y += hp.y / SQUARE.samples; p.hip.z += hp.z / SQUARE.samples; p.low = Math.min(p.low ?? Infinity, an.y);   // MechRig._square_plan's hip and low
        p.long = p.long || [0, 0]; for (const q of this.solePoints(p.sole)) { const at = q.clone().applyMatrix4(bi); p.long = [Math.max(p.long[0], m.z - at.z), Math.max(p.long[1], at.z - m.z)]; p.wide = Math.max(p.wide || 0, Math.abs(at.x - m.x)); }   // how far its sole reaches ahead of its middle and behind it along the body, and to either side of it across, its foot flat
        const fj = p.foot === p.trio[2] ? an : originOf(this.inParent(this.joints[p.foot])).applyMatrix4(bi);
        (p.offs = p.offs || []).push([m.x - fj.x, m.z - fj.z]);   // the middle of its sole against the joint its foot turns at
        if (p.side === 1) { (p.bs = p.bs || []).push(Math.atan2(m.x - hp.x, m.z - hp.z)); (p.rs = p.rs || []).push(Math.hypot(m.x - hp.x, m.z - hp.z)); }   // a splayed leg's sole about its hip, across the floor
      }
    }
    // MechRig._square_plan: a splayed leg's own reach about its hip: the bearings its gait gives the middle of its sole, against the middle
    // of its cycle's (bmid), and how far out
    for (const p of plan) if (p.side === 1) {
      p.bmid = Math.atan2(p.mid.x - p.hip.x, p.mid.z - p.hip.z);
      const rel = p.bs.map(b => wrapPi(b - p.bmid));
      p.bear = [Math.min(...rel), Math.max(...rel)]; p.rad = [Math.min(...p.rs), Math.max(...p.rs)];
      delete p.bs; delete p.rs;
    }
    for (const p of plan) {
      const ys = p.ys, lo = Math.min(...ys), rise = Math.max(...ys) - lo, lifts = [];
      let off = 0;
      for (let i = 0; i < ys.length; i++) {
        const down = ys[i] <= lo + SQUARE.touch * rise;
        if (!down) off++;
        if (down && ys[(i + 1) % ys.length] > lo + SQUARE.touch * rise) lifts.push((i + 1) / SQUARE.samples);
      }
      p.rise = rise; p.lifts = lifts; p.swing = off / SQUARE.samples / Math.max(1, lifts.length);
      p.hs = ys.map(y => y - lo);
      // down as it walks (planting): between two samples both on its floor, so where in between it lifted or landed it counts as up,
      // and the walk, which carries it forward from the moment it lifts and until it lands, is never held back
      p.downs = ys.map((y, i) => y - lo <= PLANTING.touch * rise && ys[(i + 1) % ys.length] - lo <= PLANTING.touch * rise);
      // where the middle of its sole lies from the joint its foot turns at, its foot down: across the body and along it (reachOver)
      const on = p.offs.filter((_, i) => p.downs[i]);
      p.lies = on.length ? [on.reduce((t, o) => t + o[0], 0) / on.length, on.reduce((t, o) => t + o[1], 0) / on.length] : [0, 0];
      delete p.offs;
      p.lo = lo; p.land = {}; p.lift = {};
      delete p.ys;
    }
    // MechRig._square_plan: where in the sample it lands, or lifts in, a foot stands, read over PLANTING.refine steps of it
    const need = new Map();   // a sample -> the limbs that land or lift in it
    for (const p of plan) {
      const n = p.downs.length;
      for (let i = 0; i < n; i++) if (!p.downs[i] && (p.downs[(i + 1) % n] || p.downs[(i + n - 1) % n])) {
        if (!need.has(i)) need.set(i, []);
        need.get(i).push(p);
      }
    }
    for (const [i, ps] of need) {
      const hs = ps.map(() => [0]);
      for (let s = 1; s < PLANTING.refine; s++) {
        poseAt((i + s / PLANTING.refine) / SQUARE.samples);
        ps.forEach((p, k) => hs[k].push(this.soleLow(p.sole) - p.lo));
      }
      ps.forEach((p, k) => {
        const h = hs[k], touch = PLANTING.touch * p.rise, n = p.downs.length, R = PLANTING.refine;
        if (p.downs[(i + 1) % n]) { let f = R; while (f > 1 && h[f - 1] <= touch) f--; p.land[i] = f / R; }   // down from here to the sample's end
        else { let f = 0; while (f < R - 1 && h[f + 1] <= touch) f++; p.lift[i] = f / R; }   // down from the sample's start to here
      });
    }
    // MechRig._square_plan: an upright leg's own reach along the body (legSpan): how far ahead and how far behind, in the body's own frame,
    // its bones and its joints' limits let it stand the middle of its sole, its foot straight; read where its gait lands it and where it lifts
    // it, its end stepped along the body from there until its reach gives out (the Ammit's hip is at its limit as its stride lifts its foot,
    // and a stance planned to run on 12 units past that left it with no foot down in every corner)
    for (const p of plan) if (p.side === 2) {
      const n = p.downs.length; p.env = [null, null];
      for (const [k, sg] of [[0, -1], [1, 1]]) {
        let at = -1;
        for (let i = 0; i < n && at < 0; i++) if (p.downs[i] && !p.downs[(i + (sg < 0 ? n - 1 : 1)) % n]) at = sg < 0 ? i : i + 1;   // the first sample it is down at, and the last
        if (at < 0) continue;
        poseAt((at % n) / n);
        const deg = {}; for (const jn of p.trio) deg[jn] = add3(add3(this.actRot[jn] || v3(), this.gaitRot[jn] || v3()), this.formRot[jn] || v3());
        const end = originOf(this.inModel(this.joints[p.trio[2]])), mz = this.soleMid(p.sole).applyMatrix4(this.body.matrix.clone().invert()).z;
        const goes = (d) => {
          const to = end.clone(); to.z += sg * d;
          if (this.reachIn(p.trio, to, PLANTING.reach).distanceToSquared(to) > 1e-6) return false;   // past its bones
          const turns = this.reachLimb(p.trio, to, deg);
          if (!turns) return false;   // past a limit of its root's or its middle's
          const jn = p.trio[2], total = add3(deg[jn], turns[jn] || v3()), fit = clampDegrees(total, (this.meta[jn] || {}).limits);
          return Math.hypot(fit.x - total.x, fit.y - total.y, fit.z - total.z) <= LIMIT_SLACK;   // or of its end's, laying its foot flat
        };
        let lo = 0, hi = this.size;
        for (let s = 0; s < PLAN.reachSteps; s++) { const mid = (lo + hi) * 0.5; if (goes(mid)) lo = mid; else hi = mid; }
        p.env[k] = mz + sg * lo;
      }
    }
    // whether it flies between its steps: a phase with no foot down (runs)
    let flies = false;
    for (let i = 0; i < (plan.length ? SQUARE.samples : 0); i++) if (plan.every(p => !p.downs[i])) flies = true;
    this.squareFlies[key] = flies;
    // the phase it sets off at: where its feet, down or up, are all together nearest where they stand
    let best = 0, least = Infinity;
    const gaps = [];
    for (let i = 0; i < (plan.length ? SQUARE.samples : 0); i++) {
      let gap = 0;
      for (const p of plan) gap += Math.hypot(p.ends[i].x - p.end.x, p.ends[i].z - p.end.z);
      gaps.push(gap);
      if (gap < least - 1e-6) { least = gap; best = i; }
    }
    // the phases it stops at: each nearest of its neighbours, and near the nearest of all (a biped's either foot forward)
    this.squareStops[key] = gaps.flatMap((g, i) => g <= least * STOP_NEAR + 1e-6 && g <= gaps[(i - 1 + gaps.length) % gaps.length] && g <= gaps[(i + 1) % gaps.length] ? [i / SQUARE.samples] : []);
    for (const p of plan) delete p.ends;
    this.squareStarts[key] = best / SQUARE.samples;
    this.squarePlans[key] = plan;
    [this.gaitRot, this.gaitSlide, this.bodyMoveRot, this.bodyMoveSlide, this.blend, this.dist] = saved;
    this.pose(); this.squareFrames();
    return plan;
  }
  // MechRig._squaring: a frame squaring up (drive, after the gait): each limb's own joints at the walk's pose they stopped in until its
  // foot has peeled off the floor, then eased to rest across its step, folding on the way through its walk's own swing pose as far as
  // the step lifts, and its foot reached to where it stands, along its step (squareArc) or home at rest, or as far toward it as the limb
  // goes; done, and let go, once every foot is home and the gait has settled back.
  squaring(delta) {
    const T = window.THREE, sq = this.square, t = sq.t + delta;
    sq.t = t;
    let home = this.blend <= 0 && !this.stanceIn();   // MechRig._squaring: with its pivot stance eased out too, which has its body over the feet it holds
    for (const lb of sq.limbs) {
      const u = clamp((t - lb.at) / lb.dur, 0, 1), go = lb.aloft ? 0 : SQUARE.peel;
      const w = 1 - smoothstep(go, SQUARE.land, u);
      const fold = Rig.squareBump((u - go) / (SQUARE.land - go)) * lb.fold;   // through its walk's own swing, as far as the step lifts
      home = home && u >= 1;
      for (const jn of lb.joints) {
        // In a limb its root swings round (a spider's yaw, which sweeps its stride), only the bend folds through the walk's
        // swing: the sweep goes home with the step, and with it the turns that keep its foot square against it (its end's yaw
        // and roll). Through the swing, its reach only turned the sweep back again (squareRoll), and its foot turned aside without it.
        const r = mul3(sq.frozen[jn][0], w), hi = lb.high[jn] || v3();
        this.gaitRot[jn] = lb.swung ? v3(lerp(r.x, hi.x, fold), r.y, r.z) : v3(lerp(r.x, hi.x, fold), lerp(r.y, hi.y, fold), lerp(r.z, hi.z, fold));
        this.gaitSlide[jn] = mul3(sq.frozen[jn][1], w * (1 - fold));
      }
    }
    if (home) { this.square = null; return; }
    this.pose(); this.squareFrames();
    const inv = this.body.matrix.clone().invert();
    for (const lb of sq.limbs) {
      const trio = lb.trio, foot = lb.foot, u = (t - lb.at) / lb.dur;   // `foot`, the joint its foot turns at, which its step carries (footJoint)
      const where = u <= 0 ? lb.lock : (u >= 1 ? lb.goal : Rig.squareArc(lb.lock, lb.goal, lb.top, u, lb.aloft));
      const target = where.clone().applyMatrix4(inv), deg = {};
      for (const jn of (foot === trio[2] ? trio : [...trio, foot])) deg[jn] = add3(add3(this.actRot[jn] || v3(), this.gaitRot[jn] || v3()), this.formRot[jn] || v3());
      const stood = this.inModel(this.joints[foot]);   // how its foot is turned before its root rolls
      // Its root rolls it into the plane it folds in, down and across its step alike: let go as it lifted, the roll the body's settling
      // had asked of it swung its foot aside (the Nemesis's, across the floor where a step went nowhere).
      const upright = lb.side === 2;
      let roll = this.squareRoll(trio, foot, target, lb.side, lb.turn ? (upright ? lb.turn.z : lb.turn.y) : 0, upright ? deg[trio[0]].z : 0, upright ? this.ankleTilt(foot) : 0);
      if (lb.turn) roll = add3(lb.turn, limit3(sub3(roll, lb.turn), SQUARE.sway * delta));
      lb.turn = roll;
      this.turnRoot(trio, roll, deg);
      const turns = this.reachNear(trio, this.endFor(trio, foot, target), deg);
      if ((roll.x || roll.y || roll.z) && lb.side === 2) turns[foot] = sub3(this.footKept(trio, foot, stood, deg, turns), deg[foot]);   // its foot as it was turned, flat where it stands
      // Its foot keeps the way it stood on the floor as the body settles over it, and turns across its step to the way it stands at
      // rest: the reach keeps its end square to the body, which carried a toe far under its ankle (the Cassowary's) along the floor as
      // the walk's lean let go.
      const m = this.meta[foot] || {};
      if (lb.radial) {
        // A radial limb's foot stands as it does at rest, flat on the floor, turned about the floor's up from the heading it stood
        // at to the one it rests at across its step (MechRig._squaring): eased with its joints' degrees each on its own, its end's
        // yaw, pitch and roll went home out of step and tipped its pad (the Funnel-web's, 4 degrees off the floor mid-step)
        const s = smoothstep(lb.aloft ? 0 : SQUARE.peel, SQUARE.land, clamp(u, 0, 1));
        const qb = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(this.body.matrix));
        const set = qb.invert().multiply(new T.Quaternion().setFromAxisAngle(new T.Vector3(0, 1, 0), wrapPi(lb.head - lb.headRest) * (1 - s))).multiply(lb.flat);
        turns[foot] = sub3(this.footKept(trio, foot, new T.Matrix4().makeRotationFromQuaternion(set), deg, turns), deg[foot]);
      }
      else if ((m.axis || "pitch") === "pitch") {
        const s = smoothstep(lb.aloft ? 0 : SQUARE.peel, SQUARE.land, clamp(u, 0, 1));
        const d = this.body.quaternion.clone().invert().multiply(sq.stood.clone().slerp(sq.rest, s));
        const v = new T.Vector3(d.x, d.y, d.z).multiplyScalar(Math.sign(d.w));   // the turn the body still owes, the short way round
        const ue = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[foot]))).normalize();
        const tip = 2 * Math.atan2(v.length(), Math.abs(d.w)) / D2R * v.clone().normalize().dot(ue);
        const end = add3(deg[foot], turns[foot] || v3());
        turns[foot] = add3(clampDegrees(add3(end, v3(tip, 0, 0)), m.limits), mul3(deg[foot], -1));
      }
      for (const [jn, v] of Object.entries(turns)) this.gaitRot[jn] = add3(this.gaitRot[jn] || v3(), v);
    }
  }
  // MechRig._square_roll: the turn a limb's root takes so that `target` (the model's frame) lies in the plane the limb folds in, which is
  // all its two-link reach can keep a foot to (reachLimb): a roll for an upright leg, so a body that swayed and turned over a planted
  // foot (the Nemesis's swagger) settles back square over it without dragging it aside, or a yaw for a splayed one, so a spider turning
  // on the spot keeps its feet (`side`, 2 or 1, as its plan has it). Degrees on the joint's own axes. The root turns its limb rigidly
  // about one axis, so how far off the plane the target lies at a turn of th is k + p cos th + q sin th, read from the limb as it stands
  // and turned SQUARE.trial either way, and solved: of the two turns that bring the target into the plane, the one nearer `near`, the
  // turn it had, so a limb keeps to one as its target moves (a step along the slope at nought swung from one end of its range to the
  // other where the slope passed nought, and the spiders' legs jittered as they turned); where neither does, the turn that brings it
  // nearest. None where the target is in the plane and the limb had no turn, or where no turn moves the plane; a splayed leg's yaw never past `most` either way (SQUARE.yaw where none is given), and
  // an upright leg's roll with `base`, the roll its pose has of its own (the Nemesis's swagger), never past `most` (its turning ankle's tilt) beyond where the
  // pose alone has it: its end rolls its foot back flat by all of it (footKept), so with the turn's roll alone held to it the Nemesis's
  // ankle bent 19 degrees across in its corners (Ryan, 5 December: "weird unnatural looking things with their ankles and knees"). Where
  // the target lies near the axis the root turns about, the turn it asks still swings far as the target passes it (the Cassowary's leg
  // lifting as it corners): its callers swing the limb to it at SQUARE.sway, never throw it. It is read for the joint its foot turns at
  // alone (`foot`, footJoint: its end, or a joint under that which lies in its plane): a foot keeps its own heading whatever its root
  // turns (a turning ankle's, a radial limb's pad), so its sole never swings round with its limb.
  squareRoll(trio, foot, target, side, near = 0, base = 0, most = 0) {
    const T = window.THREE, j0 = this.joints[trio[0]];
    const off = () => {
      const hip = originOf(this.inModel(j0));
      const u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[trio[1]]))).normalize();
      const at = originOf(this.inModel(this.joints[foot]));
      return target.clone().sub(hip).dot(u) - at.sub(hip).dot(u);
    };
    const f0 = off();
    if (Math.abs(f0) < 0.05 && Math.abs(near) < 0.5) return v3();
    const one = side === 1 ? v3(0, 1, 0) : v3(0, 0, 1), keep = j0.rotation.clone();
    const tried = (deg) => { const e = eulerOf(mul3(one, deg)); j0.rotation.set(keep.x + e.x, keep.y + e.y, keep.z + e.z, keep.order); j0.updateMatrixWorld(true); return off(); };
    const fp = tried(SQUARE.trial), fm = tried(-SQUARE.trial);
    j0.rotation.copy(keep); j0.updateMatrixWorld(true);
    const c = Math.cos(SQUARE.trial * D2R), sn = Math.sin(SQUARE.trial * D2R);
    const q = (fp - fm) / (2 * sn), p = (f0 - (fp + fm) / 2) / (1 - c), k = f0 - p, r = Math.hypot(p, q);
    if (r < 0.01) return v3();
    const psi = Math.atan2(q, p) / D2R, x = -k / r;
    const wrap = (d) => fposmod(d + 180, 360) - 180;
    let best;
    if (Math.abs(x) >= 1) best = x > 0 ? psi : psi + 180;   // nowhere in the plane: the turn that brings it nearest
    else {
      const a = Math.acos(x) / D2R, r1 = psi + a, r2 = psi - a;
      best = Math.abs(wrap(r1 - near)) <= Math.abs(wrap(r2 - near)) ? r1 : r2;   // of the two, the one nearer the turn it had
    }
    best = near + wrap(best - near);
    if (side === 1) { const lim = most > 0 ? most : SQUARE.yaw; return mul3(one, clamp(best, -lim, lim)); }
    return mul3(one, clamp(best, Math.min(0, -most - base), Math.max(0, most - base)));
  }
  // A turn of a limb's root (squareRoll's) put on it as it stands and on its gait's pose, and into `deg`, its reach's (MechRig: the
  // squaring's and the planting's own lines)
  turnRoot(trio, roll, deg) {
    if (!roll.x && !roll.y && !roll.z) return;
    const j0 = this.joints[trio[0]], e = eulerOf(roll);
    j0.rotation.set(j0.rotation.x + e.x, j0.rotation.y + e.y, j0.rotation.z + e.z, j0.rotation.order); j0.updateMatrixWorld(true);
    deg[trio[0]] = add3(deg[trio[0]], roll);
    this.gaitRot[trio[0]] = add3(this.gaitRot[trio[0]] || v3(), roll);
  }
  // MechRig._foot_kept: the degrees the joint a limb's foot turns at (`foot`, footJoint) stands at so that it is turned in the model's
  // frame as `stood` has it (its frame there before its root rolled, squareRoll), the joints above it at `deg` with `turns` on them as the
  // pose clamps them: an upright leg's hip, rolled to keep its foot in the plane its limb folds in, tipped the foot onto its edge with it,
  // and that joint turns it back. Of the two ways a turn reads in degrees, the one nearer where it stands.
  footKept(trio, foot, stood, deg, turns) {
    const T = window.THREE, held = this.footFrame(trio, foot, deg, turns);
    const want = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(stood));
    return this.degreesKept(foot, held.invert().multiply(want), add3(deg[foot], turns[foot] || v3()));
  }
  // MechRig._foot_frame: how the parent of the joint a limb's foot turns at is turned in the model's frame, the limb's joints above that
  // one (its root and middle, and its end where its foot turns under it) at `deg` with `turns` on them as the pose clamps them (a
  // quaternion)
  footFrame(trio, foot, deg, turns) {
    const T = window.THREE, keep = [], above = foot === trio[2] ? 2 : 3;
    for (let k = 0; k < above; k++) {
      const jn = trio[k], m = this.meta[jn] || {};
      keep.push(this.joints[jn].rotation.clone());
      this.turnTo(jn, clampDegrees(add3(deg[jn], turns[jn] || v3()), m.limits), false);
    }
    this.joints[trio[0]].updateMatrixWorld(true);
    const held = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(this.inModel(this.joints[foot].parent)));
    for (let k = 0; k < above; k++) this.joints[trio[k]].rotation.copy(keep[k]);
    this.joints[trio[0]].updateMatrixWorld(true);
    return held;
  }
  // MechRig._degrees_kept: the degrees a joint that turns and tilts stands at so that it is turned as `want` (a quaternion) has it in its
  // parent's frame: the reading nearer `now`, and, past its yaw or its roll as its pitch nears square, slid with the two together until
  // they fit, by as much as its pitch is near square (between GIMBAL_NEAR's two), the way that turns it nearer once clamped (clamped apart
  // there they threw the Polar Bear's lifting paw from one corner of its range to the other)
  degreesKept(jn, want, now) {
    const T = window.THREE, d = this.degreesNear(jn, new T.Euler().setFromQuaternion(want, "YXZ"), now), lim = (this.meta[jn] || {}).limits || {};
    const dc = clampDegrees(d, lim);
    if (!(Array.isArray(lim.yaw) && Array.isArray(lim.roll)) || Math.hypot(d.x - dc.x, d.y - dc.y, d.z - dc.z) < 1e-3) return d;
    const rest = this.rest[jn];
    const near = smoothstep(Math.sin(GIMBAL_NEAR[0] * D2R), Math.sin(GIMBAL_NEAR[1] * D2R), Math.abs(Math.sin(rest.x + d.x * D2R)));
    if (near <= 0) return d;
    let best = d, least = Infinity;
    for (const way of [1, -1]) {
      const c = slid(d, lim, way), ce = eulerOf(clampDegrees(c, lim));
      const miss = new T.Quaternion().setFromEuler(new T.Euler(rest.x + ce.x, rest.y + ce.y, rest.z + ce.z, "YXZ")).angleTo(want);
      if (miss < least) { least = miss; best = c; }
    }
    return v3(d.x + (best.x - d.x) * near, d.y + (best.y - d.y) * near, d.z + (best.z - d.z) * near);
  }
  // MechRig._side_lever: how far a degree's turn of a limb's root (`turn`, degrees on its own axes) carries its end across the plane it
  // folds in, as it stands: which way to turn it aside (squarePlan)
  sideLever(trio, turn) {
    const T = window.THREE, j0 = this.joints[trio[0]], end = originOf(this.inModel(this.joints[trio[2]]));
    const keep = j0.rotation.clone(), e = eulerOf(turn);
    j0.rotation.set(keep.x + e.x, keep.y + e.y, keep.z + e.z, keep.order); j0.updateMatrixWorld(true);
    const u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[trio[1]]))).normalize();
    const lever = Math.abs(end.sub(originOf(this.inModel(this.joints[trio[2]]))).dot(u));
    j0.rotation.copy(keep); j0.updateMatrixWorld(true);
    return lever;
  }
  // MechRig._reach_in: `target` (the model's frame) brought within `most` of a limb's full reach of its root, or as far as it reaches as
  // it stands where that is further, in the plane it folds in (reachLimb's), so a foot asked past where its limb goes is held at the end
  // of it, the limb never quite straight: there its joints turn fastest for the least move, and a reach that fell short there snapped them.
  // Never shorter than `least` either: how far it reached as the frame began (reachOf, the planting's), so a limb standing straighter than
  // `most` keeps the place it stands at while its gait's own pose folds (the Ammit's arm stands 99.8% straight: as its walk came in its
  // reach was drawn in to 98%, its hand left the place it stood at by half a unit in three frames and let go, 57 frames in the air)
  reachIn(trio, target, most, least = 0) {
    const T = window.THREE, up = new T.Vector3(0, 1, 0), h = originOf(this.inModel(this.joints[trio[0]])), xm = this.inModel(this.joints[trio[1]]);
    const u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(xm)).normalize(), b = new T.Vector3().crossVectors(u, up);
    if (b.length() < 0.5) return target;
    b.normalize();
    const km = originOf(xm).sub(h), e = originOf(this.inModel(this.joints[trio[2]])).sub(h), t = target.clone().sub(h);
    const k2 = [km.dot(up), km.dot(b)], e2 = [e.dot(up), e.dot(b)], t2 = [t.dot(up), t.dot(b)], len = Math.hypot(t2[0], t2[1]);
    const lim = Math.max(most * (Math.hypot(k2[0], k2[1]) + Math.hypot(e2[0] - k2[0], e2[1] - k2[1])), Math.hypot(e2[0], e2[1]), least);   // never shorter than the limb stands now (a horse stands near straight), or stood as the frame began
    if (len <= lim) return target;
    return target.clone().add(up.multiplyScalar(t2[0] / len * lim - t2[0])).add(b.multiplyScalar(t2[1] / len * lim - t2[1]));
  }
  // MechRig._reach_of: how far a limb's end stands from its root as it stands now, in the plane it folds in (reachIn's measure)
  reachOf(trio) {
    const T = window.THREE, up = new T.Vector3(0, 1, 0), h = originOf(this.inModel(this.joints[trio[0]]));
    const u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[trio[1]]))).normalize(), b = new T.Vector3().crossVectors(u, up);
    if (b.length() < 0.5) return 0;
    b.normalize();
    const e = originOf(this.inModel(this.joints[trio[2]])).sub(h);
    return Math.hypot(e.dot(up), e.dot(b));
  }
  // MechRig._reach_near: the degrees a limb's root, middle and end add so that its end comes to `target` (the model's frame), reachLimb's,
  // or as far toward it as it goes where it cannot (out of its reach, past a limit); none where it is there
  reachNear(trio, target, deg) {
    const now = originOf(this.inModel(this.joints[trio[2]]));
    if (now.distanceToSquared(target) < 0.0001) return {};
    let turns = this.reachLimb(trio, target, deg);
    if (!turns) {
      turns = {};
      let lo = 0, hi = 1;
      for (let i = 0; i < 6; i++) {
        const f = (lo + hi) / 2, part = this.reachLimb(trio, now.clone().lerp(target, f), deg);
        if (!part) hi = f;
        else { lo = f; turns = part; }
      }
    }
    return turns;
  }
  // The frames squaring up reads, the pose as it stands now: the model's own (inModel) and its body's parent's (inParent: MechRig's
  // body.transform times _in_model).
  squareFrames() {
    const T = window.THREE;
    this.body.updateMatrixWorld(true);
    this.modelInv = this.model.matrixWorld.clone().invert();
    this.parentInv = new T.Matrix4().copy(this.body.parent ? this.body.parent.matrixWorld : new T.Matrix4()).invert();
  }
  inParent(node) { return new window.THREE.Matrix4().multiplyMatrices(this.parentInv, node.matrixWorld); }
  // MechRig._sole_points: a foot's sole points (soleOf) in the body's parent's frame, as it stands now
  solePoints(sole) {
    const T = window.THREE, frames = new Map(), out = [];   // a mesh -> its frame, read once
    for (const [o, x, y, z] of sole) {
      if (!frames.has(o)) frames.set(o, this.inParent(o));
      out.push(new T.Vector3(x, y, z).applyMatrix4(frames.get(o)));
    }
    return out;
  }
  soleLow(sole) { let lo = Infinity; for (const q of this.solePoints(sole)) lo = Math.min(lo, q.y); return lo; }   // MechRig._sole_low: the lowest of them
  soleMid(sole) {   // MechRig._sole_mid: the middle of them
    const pts = this.solePoints(sole), sum = new window.THREE.Vector3();
    for (const q of pts) sum.add(q);
    return sum.multiplyScalar(1 / Math.max(1, pts.length));
  }
  // MechRig.square_arc: where a step squaring up has its foot `u` of the way through it: from `from` to `to` along the floor, eased, the
  // foot first peeling straight up off it to SQUARE.peel (unless `aloft`, already off), rising briskly from where it is to `top` over its
  // mark, held, and coming down gathering speed onto it at SQUARE.land, where it stays as its weight comes on.
  static squareArc(from, to, top, u, aloft) {
    const p = from.clone().lerp(to, smoothstep(aloft ? 0 : SQUARE.peel, SQUARE.land, u)), q = u / SQUARE.land;
    p.y = to.y + (q < SQUARE.hold ? lerp(from.y - to.y, top, Rig.squareBump(q)) : top * Rig.squareBump(q));
    return p;
  }
  // MechRig.square_bump: a step's rise over `q` from nought to one: up briskly, held, and down from SQUARE.hold gathering speed
  static squareBump(q) {
    q = clamp(q, 0, 1);
    return q < 0.35 ? 1 - Math.pow(1 - q / 0.35, 2) : (q < SQUARE.hold ? 1 : 1 - Math.pow((q - SQUARE.hold) / (1 - SQUARE.hold), 2));
  }
  // MechRig._cut_square: a move before it has squared up: what the squaring had each limb at gives way to the gait over SQUARE.cut
  // (unsquaring), so nothing jumps.
  cutSquare() {
    this.unsquare = {};
    for (const jn of Object.keys(this.square.frozen)) this.unsquare[jn] = [this.gaitRot[jn] || v3(), this.gaitSlide[jn] || v3()];
    this.unsquareT = 0;
    this.square = null;
  }
  // MechRig._unsquaring
  unsquaring(delta) {
    this.unsquareT += delta;
    const e = smoothstep(0, SQUARE.cut, this.unsquareT);
    for (const [jn, [r, sl]] of Object.entries(this.unsquare)) {
      const gr = this.gaitRot[jn] || v3(), gs = this.gaitSlide[jn] || v3();
      this.gaitRot[jn] = v3(lerp(r.x, gr.x, e), lerp(r.y, gr.y, e), lerp(r.z, gr.z, e));
      this.gaitSlide[jn] = v3(lerp(sl.x, gs.x, e), lerp(sl.y, gs.y, e), lerp(sl.z, gs.z, e));
    }
    if (this.unsquareT >= SQUARE.cut) { this.unsquare = null; this.unsquareT = -1; }
  }
  // MechRig._planting: planting as it walks (the bible's walker row: a planted foot never slides): a foot its gait has down (squarePlan's
  // downs) stays where it stands, carried with the ground through the machine's own travel and turn, its limb reaching for it (reachNear,
  // its root turning it into its plane, squareRoll); let go as its gait lifts it, the gap to where the gait has it closes over its swing,
  // up to the height its gait lifts it over PLANTING.rise of it and across the floor over the whole of it, so it lands where its gait puts
  // it. Each foot keeps that gap, its correction to the gait, from frame to frame, so the gait's own motion always comes through whole (a
  // walk under way corrects nothing) and a change of gait under it moves nothing; a foot put down over the floor that way comes down onto
  // it over PLANTING.drop. Setting off from standing, the gait still coming in, a foot it has off the floor swings from where it stands
  // on it, never dragged by the gait's own sweep coming in (a move that cuts a squaring short takes the squaring's pose back as ever). One
  // its limb cannot keep where it stands (out of reach, past a limit, or turned further aside than its root turns: a machine turning on
  // the spot), or whose root's turn would pass its most by the next frame, steps from where it got to, held in the body's own axes, to
  // where its gait has it as the step goes, as a step squaring up does (squareArc). What stands is the middle of its sole (soleMid), and
  // a splayed limb's end is aimed so that its sole's middle, swung round with its root's yaw, comes where it goes; its end goes where the
  // gait has it, moved by the gap. The plan is the
  // gait the pose is most of: the one it starts in, the stride it changes gait in, or its own. Nothing for a gait that steps no limb (what
  // it had each limb at gives way over SQUARE.cut). Poses it.
  // MechRig._path_way: the way a foot whose middle stands at `n` goes over the ground, against the body: the travel along `aim` and the turn
  pathWay(n, speed, aim, turn) { const s = Math.max(0, speed); return v3(-Math.sin(aim) * s + turn * n.z, 0, -Math.cos(aim) * s - turn * n.x); }
  // MechRig._ahead_at: where the machine will be once its stride has gone `dphi` of a cycle further, against where it is now ([x, z, the
  // turn made, the stride gone]): by the way ahead its driver gave it (drive's `ahead`), which ends where it comes to rest; with none, by
  // its speed, aim and turn held
  aheadAt(dphi, stride, speed, aim, turn) {
    const far = dphi * stride;
    if (!this.ahead.length) {
      if (this.cycleRate < 1e-3) return [0, 0, 0, 0];
      const t = far / this.cycleRate, yaw = turn * t, d = Math.max(0, speed) * t * (Math.abs(yaw) > 1e-4 ? Math.sin(yaw * 0.5) / (yaw * 0.5) : 1), a = aim + yaw * 0.5;
      return [-Math.sin(a) * d, -Math.cos(a) * d, yaw, far];
    }
    let was = [0, 0, 0, 0];
    for (const now of this.ahead) {
      if (now[3] >= far) { const k = (far - was[3]) / Math.max(1e-4, now[3] - was[3]); return was.map((v, i) => lerp(v, now[i], k)); }
      was = now;
    }
    return [was[0], was[1], was[2], far];
  }
  // MechRig._leg_reach: how far an upright leg keeps a planted foot, in the body's own frame: x how far from under its hip its bones span
  // (PLAN.share of it), y and z how far in and out to its side its hip's roll takes it; never less than its gait's own stance going
  // straight takes of it, `stride` long, and PLAN.margin more
  legReach(p, stride) {
    const bi = this.body.matrix.clone().invert(), at = (jn) => originOf(this.inParent(this.joints[jn])).applyMatrix4(bi), h = at(p.trio[0]), k = at(p.trio[1]), e = at(p.trio[2]);
    const span = (h.distanceTo(k) + k.distanceTo(e)) * PLANTING.reach, drop = Math.max(1, p.hip.y - p.low), out = Math.sign(p.hip.x) * (p.mid.x - p.hip.x);
    const margin = PLAN.margin * this.size / Math.max(0.001, this.body.scale.x);
    // a splayed leg (a spider's) keeps a foot as far out from its hip as its bones span (PLAN.share of it) and as near in as its gait brings
    // it, each never short of its gait's own and PLAN.margin more; how far round, its bearings (bear) say
    if (p.side === 1) return v3(Math.max(Math.sqrt(Math.max(1, span * span - drop * drop)) * PLAN.share, p.rad[1] + margin), Math.max(0, p.rad[0] - margin), 0);
    const own = Math.atan2(out, drop), tilt = this.ankleTilt(p.foot) * D2R * PLAN.share;
    const half = Rig.stanceShare(p) * stride * 0.5;
    const walks = Math.max(Math.hypot(out, p.mid.z - half - p.hip.z), Math.hypot(out, p.mid.z + half - p.hip.z)) + margin;
    return v3(Math.max(Math.sqrt(Math.max(1, span * span - drop * drop)) * PLAN.share, walks), Math.min(drop * Math.tan(own - tilt), out - margin), Math.max(drop * Math.tan(Math.min(own + tilt, 1.4)), out + margin));
  }
  // MechRig._leg_span: how far ahead and how far behind an upright leg stands the middle of its sole, its foot straight, in the body's
  // own frame: as far as its bones and its joints' limits take it (its plan's env), never short of its gait's own stance going straight,
  // `stride` long, and PLAN.margin more; none for a splayed leg, whose bearings say
  legSpan(p, stride) {
    if (p.side === 1) return null;
    const half = Rig.stanceShare(p) * stride * 0.5, margin = PLAN.margin * this.size / Math.max(0.001, this.body.scale.x), env = p.env || [null, null];
    return [Math.min(env[0] ?? -Infinity, p.mid.z - half - margin), Math.max(env[1] ?? Infinity, p.mid.z + half + margin)];
  }
  // MechRig._reach_over: how far past its leg's reach a foot whose sole's middle is at (x, z), in the body's own frame, stands; an upright
  // leg's turned `yaw` from straight about the floor's up about the joint it turns at, whose reach is its end's: its sole's middle read as it
  // would lie from where that joint is with its foot straight (the Cassowary's ankle stands 14 units behind the middle of its sole)
  reachOver(p, x, z, yaw = 0) {
    if (p.side === 1) {   // a splayed leg: out and in from its hip, and round it past the bearings its gait gives it and PLAN.share of SQUARE.yaw (along the arc)
      const dx = x - p.hip.x, dz = z - p.hip.z, r = Math.hypot(dx, dz), b = wrapPi(Math.atan2(dx, dz) - p.bmid), more = SQUARE.yaw * D2R * PLAN.share;
      return Math.max(r - p.reach.x, p.reach.y - r, (b - p.bear[1] - more) * r, (p.bear[0] - more - b) * r);
    }
    if (yaw && p.lies) { const c = Math.cos(yaw), n = Math.sin(yaw); x += p.lies[0] - (p.lies[0] * c + p.lies[1] * n); z += p.lies[1] - (-p.lies[0] * n + p.lies[1] * c); }
    const out = Math.sign(p.hip.x) * (x - p.hip.x);
    let over = Math.max(Math.hypot(x - p.hip.x, z - p.hip.z) - p.reach.x, out - p.reach.z, p.reach.y - out);
    if (p.span) over = Math.max(over, z - p.span[1], p.span[0] - z);
    return over;
  }
  // MechRig._plan_land: a planned footfall (a sidecar's move.plan): how far from where its gait lands it a foot comes down, in the body's own
  // axes as it lands, `dphi` of a cycle from now (x and z), and in y the turn the body makes while it stands: where its stance, half
  // through, has its end under where the middle of its cycle has it (the gait's own landing going straight; through a turn its sole goes
  // round the arc the ground does, which the middle of the two ends lay inside by as much as the arc bows), and where the stance to come
  // would still carry it nearer the end of its leg's reach than PLAN.margin, as near that landing as keeps it within. Then it lands clear
  // of each foot standing on its side where it comes down (`keep`: [x, z, that foot's limb], in the body's frame now): along the body, on
  // its own side of that foot, by as much as their soles overlap, across and along (a sole's corners rounded), whatever of its reach that
  // costs it (Ryan, 8 December: "the toes from the outer rear foot clip through the heel of the front"; 9 December: "We can try 2")
  // MechRig._pivot_lifts: whether its pivot stance lifts a planted limb off the floor (pivotHold: the Ammit's hands), which so carries none of it
  pivotLifts(p) { return p.trio.some(jn => jn in (this.pivotHold || {})); }
  // MechRig._stance_in: whether any of its pivot stance shows: the stance itself, or a limb it has let go not yet down
  stanceIn() { if (this.pivotUp > 0) return true; for (const k in this.pivotShare) if (this.pivotShare[k] > 0) return true; return false; }
  // MechRig._pivot_of: each joint of a planted limb its pivot stance lifts -> that limb's end, which its share of the stance goes by
  pivotOf() {
    if (!this.pivotJoints) { this.pivotJoints = {}; for (const p of this.wholePlan("main")) if (this.pivotLifts(p)) for (const jn of p.trio) if (jn in this.pivotHold) this.pivotJoints[jn] = p.trio[2]; }
    return this.pivotJoints;
  }
  // MechRig._pivot_shares: the share of its pivot stance's pose each planted limb the stance lifts has (pivotShare, by its end): the stance's
  // own, eased in and out (pivotUp), until it walks out of it (pivotSwings); standing again, or its stance coming back, it goes to the
  // stance's own no faster than that eases at its fastest (PIVOT_SLOPE)
  pivotShares(delta) {
    const up = smoothstep(0, 1, this.pivotUp);
    for (const p of this.wholePlan("main")) if (this.pivotLifts(p)) { const name = p.trio[2]; delete this.pivotSwing[name]; this.pivotShare[name] = moveToward(this.pivotShare[name] || 0, up, PIVOT_SLOPE * delta / PIVOT_RISE); }
  }
  // MechRig._pivot_swings: a limb its pivot stance lets go as it walks comes down with a swing of its own gait: with the one its gait has it
  // in, where PIVOT_SWING of that is still to go, else with its next, in the stance's pose until its gait lifts it. Let go over PIVOT_RISE
  // whatever its gait had it at, a hand its gait had standing came down onto a place going back with the ground, went 3 units along the
  // floor within a unit of it (the Ammit's; the Baboon's 5) and lifted again as it got there.
  pivotSwings() {
    const stride = Math.max(1, this.gait.stride || 40), phase = fposmod((this.dist + (this.mainOffset || 0)) / stride, 1);
    for (const p of this.wholePlan("main")) {
      const name = p.trio[2];
      if (!this.pivotLifts(p) || !(this.pivotShare[name] > 0)) continue;
      let sw = this.pivotSwing[name];
      if (!sw && !this.downAt(p, phase)) {
        const lands = fposmod(this.cycleLands(p, phase) - phase, 1);
        if (lands >= PIVOT_SWING * p.swing) sw = this.pivotSwing[name] = {from: phase, to: phase + lands, share: this.pivotShare[name]};
      }
      if (!sw) continue;   // its gait has it down, or too near its landing: it waits for its next swing
      const u = clamp((fposmod(phase - sw.from + 0.5, 1) - 0.5) / Math.max(1e-4, sw.to - sw.from), 0, 1);
      this.pivotShare[name] = u >= 1 ? 0 : sw.share * (1 - smoothstep(0, 1, u));
      if (u >= 1) delete this.pivotSwing[name];
    }
  }
  // MechRig._stance_share: the share of a cycle a planted limb's foot stands each time it comes down: its plan's downs, over as many
  // stances as it lifts (the Ammit's feet step twice a cycle, its hands three times)
  static stanceShare(p) { return p.downs.filter(Boolean).length / Math.max(1, p.downs.length) / Math.max(1, (p.lifts || []).length); }
  planLand(p, dphi, stride, speed, aim, turn, keep = []) {
    if (!p.reach) { p.reach = this.legReach(p, stride); p.span = this.legSpan(p, stride); }
    const duty = Rig.stanceShare(p);
    const a = this.aheadAt(dphi, stride, speed, aim, turn), b = this.aheadAt(dphi + duty, stride, speed, aim, turn);
    const rot = (x, z, q) => { const c = Math.cos(q), n = Math.sin(q); return [x * c + z * n, -x * n + z * c]; };   // Basis(UP, q) * (x, 0, z)
    // the turn its foot lands with (headingLead's): what the body turns while it stands, as far as its ankle leads
    const yl = p.side === 2 ? ((this.meta[p.foot] || {}).limits || {}).yaw : null, leads = yl ? Math.min(Math.abs(yl[0]), Math.abs(yl[1])) * D2R * ANKLE_LEAD_MOST : 0;
    const lead = clamp(b[2] - a[2], -leads, leads);
    const c = this.aheadAt(dphi + duty * 0.5, stride, speed, aim, turn), yc = lead + a[2] - c[2], ft = p.side === 2 && p.lies ? p.lies : [0, 0];
    const fc = rot(ft[0], ft[1], yc), lc = rot(p.mid.x + fc[0] - ft[0], p.mid.z + fc[1] - ft[1], c[2]);   // the middle of its sole as its stance is half through, the joint its foot turns at under the middle of its cycle
    const gait = [p.mid.x, p.mid.z - (b[3] - a[3]) * 0.5];
    let foot = rot(lc[0] + c[0] - a[0], lc[1] + c[1] - a[1], -a[2]);
    const turns = [], goes = [];
    for (let k = 0; k < PLAN.samples; k++) {
      const q = this.aheadAt(dphi + duty * k / (PLAN.samples - 1), stride, speed, aim, turn);
      turns.push(a[2] - q[2]); goes.push(rot(q[0] - a[0], q[1] - a[1], -a[2]));
    }
    const worst = (f) => { let w = -Infinity; for (let k = 0; k < PLAN.samples; k++) { const l = rot(f[0] - goes[k][0], f[1] - goes[k][1], turns[k]); w = Math.max(w, this.reachOver(p, l[0], l[1], lead + turns[k])); } return w; };
    const most = -PLAN.margin * this.size / Math.max(0.001, this.body.scale.x);
    const from = foot;
    let best = worst(foot);
    if (best > most + 0.01) {   // the landing that keeps it furthest within, and of the way there only as much as brings it within
      let step = p.reach.x * 0.25;
      while (step > PLAN.fine) {
        let moved = false;
        for (let k = 0; k < 8; k++) {
          const trial = [foot[0] + Math.cos(k * Math.PI / 4) * step, foot[1] + Math.sin(k * Math.PI / 4) * step], w = worst(trial);
          if (w < best - 1e-4) { best = w; foot = trial; moved = true; }
        }
        if (!moved) step *= 0.5;
      }
      if (best < most) {
        let lo = 0, hi = 1;
        for (let k = 0; k < PLAN.near; k++) { const m = (lo + hi) * 0.5; if (worst([lerp(from[0], foot[0], m), lerp(from[1], foot[1], m)]) <= most) hi = m; else lo = m; }
        foot = [lerp(from[0], foot[0], hi), lerp(from[1], foot[1], hi)];
      }
    }
    for (const k of keep) {
      const o = k[2], st = rot(k[0] - a[0], k[1] - a[1], -a[2]), dx = foot[0] - st[0], dz = foot[1] - st[1];   // where that foot will be as this one lands
      const wide = PLAN.clear * (p.wide + o.wide);
      if (Math.abs(dx) >= wide) continue;   // their soles side by side
      const round = Math.sqrt(1 - dx * dx / (wide * wide)), behind = PLAN.clear * round * (p.long[0] + o.long[1]), ahead = PLAN.clear * round * (p.long[1] + o.long[0]);
      if (dz >= behind || dz <= -ahead) continue;   // clear of it already, behind it or ahead
      foot = [foot[0], st[1] + (p.mid.z > o.mid.z ? behind : -ahead)];   // along the body, on its own side of that foot
    }
    return v3(foot[0] - gait[0], b[2] - a[2], foot[1] - gait[1]);
  }
  planting(speed, aim, turn, delta) {
    const T = window.THREE, UP = new T.Vector3(0, 1, 0);
    const key = this.rounding && this.spotKey() === "turn" ? "turn" : (this.startWeight() >= 0.5 ? "start" : (this.changing() ? "handoff" : "main")), plan = this.squarePlan(key);
    if (!plan.length) {
      if (this.plants && this.plants.rot) {
        this.unsquare = {};
        for (const jn of Object.keys(this.plants.rot)) this.unsquare[jn] = [this.plants.rot[jn], this.gaitSlide[jn] || v3()];
        this.unsquareT = 0;
        this.unsquaring(0);
      }
      this.plants = {};
      this.pose();
      return;
    }
    // (a plan that gains or loses limbs keeps what it had of each it still has: the Ammit's pivot stance, eased out a second into its
    // walk, gave it back its hands, and its feet, begun again, lost the headings they stood at)
    if (!this.plants || !this.plants.limbs || this.plants.limbs.length !== plan.length) {
      const had = this.plants || {}, kept = had.limbs && had.of ? plan.map(p => { const k = had.of.indexOf(p); return k >= 0 ? had.limbs[k] : null; }) : [];
      this.plants = kept.some(Boolean) ? Object.assign({}, had, {limbs: kept.map(st => st || {})}) : {limbs: plan.map(() => ({}))};
    }
    else if (this.plants.key !== key) for (const st of this.plants.limbs) for (const k of ["off", "from", "to", "fromAt", "lift", "early", "peak"]) delete st[k];   // a foot in the air steps on from where it is, in the new gait's swing (one lifted early too: the phase it would have lifted at is its old gait's, and the Clydesdale's hind foot, slowing into its trot, read the trot's height by it: 5 units up and back in a frame)
    this.plants.key = key; this.plants.of = plan;
    // how fast the turn grows, eased, so a foot landing as a corner begins leads the turn it will stand through
    this.plants.grow = lerp(this.plants.grow || 0, (turn - (this.plants.turn ?? turn)) / Math.max(delta, 1e-4), 1 - Math.exp(-delta / ANKLE_LEAD_EASE));
    this.plants.turn = turn;
    const g = this.gaitOf(key), stride = Math.max(1, g.stride || 40);
    const phase = fposmod((this.dist + (key === "main" ? this.mainOffset || 0 : (key === "handoff" ? -this.handoffAt : this.startOffset || 0))) / stride, 1);
    // The ground's move under the machine this frame, along the way it faces halfway through the frame's turn, and where each sole stood
    // as it began (the pose is still the last frame's), carried with it: a foot's first frame corrects the whole gap to there.
    const way = new T.Vector3(0, 0, -speed * this.body.scale.x * delta).applyAxisAngle(UP, aim + turn * delta / 2), spin = -turn * delta;
    const carry = (q) => q.clone().sub(way).applyAxisAngle(UP, spin);
    const ramp = this.blend < 1;   // the gait not wholly in: setting off (and a run's stride shortening to a stop)
    this.squareFrames();
    const was = plan.map((p, i) => { const st = this.plants.limbs[i]; return !st.corr || st.short || ramp || this.rounding ? carry(this.soleMid(p.sole)) : null; });
    const aloft = plan.map(p => this.soleLow(p.sole) - p.floor > SQUARE.touch * p.rise);   // MechRig._planting: the soles off the floor as the frame began (the gait's own measure of down: wholePlan's lifts)
    const reached = plan.map(p => this.reachOf(p.trio));   // MechRig._planting: how far each limb reached as the frame began, which it keeps (reachIn)
    // MechRig._planting: a pivot stance that carries its body (the Ammit's, up off its hands) lifts it over its feet, never its feet with it: they
    // stand, step and land where its gait has them under its body as it would stand but for the stance
    const pb = this.gait.pivot_body || [];
    let bare = null, own = 1;   // from where its gait has a sole to where it would but for the stance, and the share of that carry to take off: the pose a
    // squaring cut short left (unsquaring) held its feet under the stance's body already. Its feet lie as they would too (tipped with the stance's
    // body, a sole stood half a unit into the floor at its toe): flat, the turn that takes off a foot, in the body's parent's frame
    let flat = null;
    this.lean = null;   // MechRig._lean: that turn in the body's own frame
    if (this.pivotUp > 0 && pb.length === 6) {
      const up = smoothstep(0, 1, this.pivotUp), slid = this.bodyMoveSlide, turned = this.bodyMoveRot;
      this.bodyMoveSlide = sub3(slid, mul3(v3(pb[0], pb[1], pb[2]), up)); this.bodyMoveRot = sub3(turned, mul3(v3(pb[4], pb[3], pb[5]), up));
      this.pose(); this.squareFrames(); bare = this.body.matrix.clone();
      this.bodyMoveSlide = slid; this.bodyMoveRot = turned;
    }
    this.pose(); this.squareFrames();
    const inv = this.body.matrix.clone().invert(), basis = new T.Matrix3().setFromMatrix4(this.body.matrix), invB = new T.Matrix3().setFromMatrix4(inv), rot = {};
    if (bare) {
      bare.multiply(inv); if (this.unsquareT >= 0) own = smoothstep(0, SQUARE.cut, this.unsquareT);
      flat = new T.Quaternion().slerp(new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(bare)), own);
      const qb = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(this.body.matrix));
      this.lean = qb.clone().invert().multiply(flat).multiply(qb);
    }
    const unborne = (q) => bare ? q.clone().lerp(q.clone().applyMatrix4(bare), own) : q;   // where a sole its gait has stands by, its pivot stance's carry taken off
    // MechRig._planting: turning on the spot, a run or a walker on turning ankles steps round a foot at a time (drive's rounding): each foot down while another steps,
    // and the one furthest from where it would come down steps next, ahead round the turn by half what the body turns while it stands
    // (roundLead), so the turn carries it through its place at rest. Feet alike in how far they are (ROUND_TIE: a biped's two, as it
    // starts) go the turn's side first, never by a rounding error
    let stepping = false, next = -1;
    if (this.rounding) {
      stepping = this.plants.limbs.some(st => !!st.step);
      let best = -Infinity;
      for (let i = 0; i < (stepping ? 0 : plan.length); i++) {
        const st = this.plants.limbs[i];
        if (!st.lock) continue;
        const lk = carry(st.lock), mid = unborne(this.soleMid(plan[i].sole)), to =mid.clone().applyAxisAngle(UP, this.roundLead(plan[i], plan.length, stride, turn) * (st.fit ?? 1));
        const far = Math.hypot(lk.x - to.x, lk.z - to.z);
        const score = far - ROUND_TIE * this.size * Math.sign(turn * mid.x);   // a left turn (positive) favours the left foot (x negative)
        const turned = (j) => { const sp = this.roundSpan(plan[j]) * (this.plants.limbs[j].fit ?? 1); return sp > 0 ? (this.plants.limbs[j].yaw || 0) * Math.sign(turn) / sp : 0; };   // MechRig._round_turned
        if (far > SQUARE.still * this.size && score > best && turned(i) <= ROUND_DONE && plan.every((_, j) => j === i || turned(j) <= ROUND_WAIT)) { best = score; next = i; }   // its feet step in turn, evenly, each landing ahead of the body
      }
    }
    for (let i = 0; i < plan.length; i++) {
      const p = plan[i], st = this.plants.limbs[i], trio = p.trio, posed = this.soleMid(p.sole), here = unborne(posed);   // where its gait has its sole, and where it stands by
      // MechRig._planting: how high the middle of its sole stands set down on the floor as its pose has it turned: a foot down stands there, and a step
      // lands there (its pose had it off the floor, a step squaring up cut short by a turn on the spot, and it stood in the air where it was put down)
      let low = Infinity;
      for (const q of this.solePoints(p.sole)) low = Math.min(low, unborne(q).y);
      const ground = here.y - (low - p.floor);
      if (st.fromAt) st.fromAt = carry(st.fromAt);   // carried with the ground
      if (st.left) { if (st.lock || st.step) delete st.left; else st.left = carry(st.left); }   // where it stood as it lifted, carried with the ground until it is down again
      if (!st.corr) st.corr = was[i].clone().sub(here).applyMatrix3(invB);   // in the body's own axes, so it turns with it
      if (this.rounding && (i === next || st.off)) st.short = true;   // its turn to step round, or in its gait's swing as the step round began
      let want;   // where its sole goes
      // MechRig._planting: a planned foot its limb can keep no longer, its gait's lift no more than PLAN.early of a cycle off, lifts into
      // that swing now, the one swing so much the longer, rather than step and lift again
      if (st.early !== undefined && (this.rounding || speed <= 0.5 || (st.off && fposmod(phase - st.from, 1) >= st.to - st.from))) delete st.early;
      if (st.short && st.lock && st.early === undefined && !this.rounding && this.move.plan && speed > 0.5 && this.downAt(p, phase)) {
        const till = Math.min(...p.lifts.map(l => fposmod(l - phase, 1)));
        if (till * p.lifts.length <= PLAN.early) st.early = phase + till;   // of its own step's cycle (a foot that steps twice a cycle has half of one); the phase its gait lifts it at
      }
      if (this.rounding || (this.downAt(p, phase) && st.early === undefined)) {
        if (st.short && (!this.rounding || !stepping || !st.lock)) {
          // its limb could not keep it where it stood: it steps from where it got to, held in the body's own axes so that it never trails
          // behind a hip still turning, to where its gait has it as the step goes, over its swing at the rate its stride goes now (a turn
          // on the spot's slow one too) and as high as its gait lifts it at the most (a step round as high as a squaring's step: the
          // Cassowary's lope had flung its inner thigh up to its chest) (MechRig._planting)
          const from = was[i], rise = p.rise;
          let lead = new T.Vector3();   // where it comes down from where its gait has it, in the body's own axes
          if (this.rounding) {
            // as far round as its limb sets it down (roundFit): the share of the step, and of the turn it lands with, its reach takes
            const round = this.roundLead(p, plan.length, stride, turn);
            st.fit = this.roundFit(p, here, ground, flat, inv, round, this.headingLead(p, plan.length, stride, turn, this.plants.grow, speed, aim), st.turn ? st.turn.z : 0);
            lead = here.clone().applyAxisAngle(UP, round * st.fit).sub(here).applyMatrix3(invB); stepping = true;
          }
          const to = here.clone().add(lead.clone().applyMatrix3(basis)), far = Math.hypot(to.x - from.x, to.z - from.z);
          st.step = {off: from.clone().sub(here).applyMatrix3(invB), t: 0, dur: this.stepTime(p, stride), lead, yaw: st.yaw || 0, top: clamp(SQUARE.reach * far, SQUARE.liftMin * rise, (this.rounding ? SQUARE.lift : 1) * rise)};
          for (const k of ["short", "lock", "drop", "off", "from", "to", "fromAt", "lift", "head", "twist", "land"]) delete st[k];
        }
        if (st.step) {
          const sp = st.step, to = here.clone().add(sp.lead.clone().applyMatrix3(basis));
          to.y = Math.min(to.y, ground);
          sp.t += delta;
          if (sp.t >= sp.dur * SQUARE.land) { st.lock = to; st.drop = 0; delete st.step; }   // down where its gait has it, it stands (MechRig._planting: it skidded as it landed)
          else want = Rig.squareArc(here.clone().add(sp.off.clone().applyMatrix3(basis)), to, sp.top, sp.t / sp.dur, false);
        }
        if (!st.step) {
          if (st.lock) { st.lock = carry(st.lock); st.drop *= Math.exp(-delta / PLANTING.drop); }
          else {
            const put = here.clone().add(st.corr.clone().applyMatrix3(basis));   // where it comes down: where the gait puts it, as corrected
            st.lock = new T.Vector3(put.x, Math.min(put.y, ground), put.z);
            st.drop = put.y - lerp(Math.min(put.y, ground), ground, this.blend);   // how far over the floor that leaves it
            for (const k of ["off", "from", "to", "fromAt", "lift"]) delete st[k];
          }
          want = new T.Vector3(st.lock.x, lerp(st.lock.y, ground, this.blend) + st.drop, st.lock.z);
        }
      } else {
        if (!st.off) {
          // it lifts from where its limb left it: its correction, and what its reach fell short of that by (a hind leg pinned at its limit
          // as a tight turn drew its foot out held still, then threw itself after a swing that had started from where it could not reach)
          st.off = st.miss ? st.corr.clone().add(st.miss) : st.corr.clone(); st.yaw0 = st.yaw || 0; st.roll0 = st.turn || v3(); st.from = phase; st.to = phase + fposmod(this.cycleLands(p, phase) - phase, 1);
          if (st.early !== undefined) { let top = -1; for (let k = 0; k <= PLAN.peaks; k++) { const at = lerp(st.early, st.to, k / PLAN.peaks), h = this.cycleHeight(p, at); if (h > top) { top = h; st.peak = at; } } }   // the phase its gait has it highest at
          if (st.lock) { st.left = st.lock.clone(); st.liftedAt = phase; }   // where it stood, which still counts for a footfall on its side for PLAN.clearLead after
          delete st.lock; delete st.drop; delete st.short; delete st.step; delete st.head; delete st.twist; delete st.land;
          // the gait still coming in as it sets off from standing: its foot swings from its place on the floor, never from where the coming
          // gait has it, whose sweep in would drag it along the floor (the Clydesdale's hind foot); a foot on the floor as a squaring is
          // cut short too (its pose given back to the gait dragged the Ammit's foot the same way). One the squaring had in the air
          // mid-step goes back to the walk as it always did, carried with the body: swung from a place on the ground it never stood
          // at, it trailed the body and caught up late (the Polar Bear's hind ankle at 9.7 degrees a frame, its walk's own most 9.1)
          if (ramp && (this.unsquareT < 0 || !aloft[i])) { st.fromAt = was[i].clone(); st.lift = was[i].y - here.y; }
        }
        // lifted early, it holds where it lifted from, against the body, until its gait lifts it too: its gait has it going back with the
        // ground until then, which took its mark on out of the reach it had just run out of (MechRig._planting: the Ammit's foot, its hip
        // pinned at its limit, dragged 7 units along the floor and 2 under it)
        // (from the frame it lifts: a frame late, its mark went back a unit with its gait first, past what its pinned hip reached, and its foot was pushed a unit under the floor)
        if (st.early !== undefined && st.hereWas && fposmod(phase - st.from, 1) < st.early - st.from) { const hb = here.clone().applyMatrix4(inv); st.off.x += st.hereWas.x - hb.x; st.off.z += st.hereWas.z - hb.z; }
        const u = clamp(fposmod(phase - st.from, 1) / Math.max(1e-4, st.to - st.from), 0, 1);
        const across = 1 - smoothstep(0, 1, u), up = 1 - smoothstep(0, PLANTING.rise, u);
        if (st.fromAt) want = new T.Vector3(lerp(here.x, st.fromAt.x, across), here.y + st.lift * up, lerp(here.z, st.fromAt.z, across));
        else want = here.clone().add(new T.Vector3(st.off.x * across, st.off.y * up, st.off.z * across).applyMatrix3(basis));
        // it comes down where the stance to come wants it (planLand), the gap to there opening across its swing: travelling, and stepping round on the spot
        if (this.move.plan && (key === "main" || speed <= 0.5 || (key === "start" && this.startSettled()))) {   // under way, in a gait's own stride alone: one that sets it off or changes its gait is worked out foot by foot already
          const lands = (1 - u) * (st.to - st.from), keep = [];   // the share of a cycle until it lands; the feet standing on its side as it does, and how near it may land to each
          // (MechRig._planting: or lifted from there within PLAN.clearLead of the landing, which still counts: let go as it lifted, the landing it had held back was thrown forward);
          // a limb its pivot stance stands on gives way to none the stance lifts (pivotLifts: the Ammit's feet carry it, and a foot held back
          // off its hand's place stood 3 units from where it had lifted and stepped again, neither foot down)
          plan.forEach((o, j) => { const by = this.plants.limbs[j], stood = by.lock && !by.step ? by.lock : (by.left && fposmod(phase + lands - by.liftedAt, 1) <= PLAN.clearLead ? by.left : null); if (j !== i && stood && o.mid.x * p.mid.x > 0 && this.downAt(o, phase + lands - PLAN.clearLead) && !(this.pivotLifts(o) && !this.pivotLifts(p))) { const at = stood.clone().applyMatrix4(inv); keep.push([at.x, at.z, o]); } });
          // eased, so a foot that lands in its way mid-swing swings its landing over, never throws it (MechRig._planting: the Baboon's kick)
          const planned = this.planLand(p, lands, stride, speed, aim, turn, keep), land = st.land = lerp3(st.land || planned, planned, 1 - Math.exp(-delta / PLAN.landEase));
          want.add(new T.Vector3(land.x * (1 - across), 0, land.z * (1 - across)).applyMatrix3(basis));
          st.twist = land.y;
        } else { delete st.twist; delete st.land; }
        // lifted early, it rises as its gait lifts it, from now, and stays as high as its gait has it at the most until its gait is past that
        // (from the sample its gait has it down in last: its lift's own phase is the first it is up in, 5 units high already for the Ammit)
        let high = phase, rise = up;
        // (the frame it lifts it rises a frame's worth, as its gait's own lift does: held against the body from that frame, it went a frame over the floor at no height)
        if (st.early !== undefined) { const gone = fposmod(phase - st.from, 1) + (this.cycleRate || 0) * delta / stride, lifts = st.early - 1 / p.hs.length; high = lifts + gone < st.peak ? lifts + gone : Math.max(st.peak, st.from + gone); rise = 0; if (key === "handoff") high = Math.min(high, 1 - 1 / p.hs.length); }   // as fast as its gait lifts it: eased in besides, it lay on the floor five to ten frames, going with the body (a stride that changes its gait ends where its own takes over, and reads no height past its last sample: its first is another moment's)
        // (and over the floor as its pose has its sole lying: lifted early its gait has it rolling onto its toes still, and they dipped a unit and a half under)
        want.y = Math.max(want.y, (st.early !== undefined ? ground : p.floor) + this.cycleHeight(p, high) * (1 - rise) * (this.strideK ?? 1));   // as high as its gait lifts it: a gait not yet wholly in lifts it less (a run's shortened stride as little as it carries)
      }
      st.corr = want.clone().sub(here).applyMatrix3(invB);
      st.want = want.clone();
      st.hereWas = here.clone().applyMatrix4(inv);   // where its gait had its sole, in the body's own frame (an early lift's hold)
      const foot = p.foot, chain = foot === trio[2] ? trio : [...trio, foot];   // the joint its foot turns at: its end, or a joint under it (footJoint); and the joints it sets
      const stood = this.inModel(this.joints[foot]);   // how its gait turns its foot
      const footAt = originOf(this.inParent(this.joints[foot])), swivel = p.side === 2, turning = swivel || !!this.meta[foot].radial;   // an upright leg stands on a turning ankle (ankleTurns: the rig tests hold every one to it), and a radial limb's end turns every way (lowforge's _radial_angles keys it so): either holds its foot's heading
      let yaw = 0;   // radians its ankle turns its foot about the floor's up from where its gait has it
      let held = false, yawFrom = 0, still = 1, lead = 0;   // a foot down, holding its heading; off the floor, the turn it lifted with, the share of it left and the turn it lands with
      const yawWas = st.yaw || 0;   // the turn its foot was set to last frame
      if (turning) {
        // MechRig._planting: a turning ankle (the bible's walker row): a foot down keeps the heading it landed at, carried with the
        // ground, whatever the body turns over it; off the floor, it turns from the heading it lifted with, early in its swing or over its
        // step, to the way the body will face as it lifts again, so the foot leads the turn (headingLead). A radial limb's pad too
        // (Ryan, 14 December, of the spiders: "really weird rotations with their ankles during sharp turns and pivots"): carried round
        // with its leg, a pad down turned on the floor up to 11 degrees a frame in a corner. It leads the turn as a foot does
        // (headingLead): landed square to the body, it stood behind the turn by all the body turned over it
        const gh = Rig.headingOf(flat ? new T.Matrix4().makeRotationFromQuaternion(flat).multiply(this.inParent(this.joints[foot])) : this.inParent(this.joints[foot]));   // as it would turn it but for its pivot stance
        held = !!st.lock && !st.step;
        if (held) {
          if (st.head == null) st.head = gh + (st.yaw || 0) * (st.took ?? 1);   // the turn it came down with: the share of it its shin let it take
          st.head -= turn * delta;
          yaw = fposmod(st.head - gh + Math.PI, 2 * Math.PI) - Math.PI;
          delete st.most;
        } else if (st.step) { yawFrom = st.step.yaw || 0; still = 1 - smoothstep(0, SQUARE.land, st.step.t / st.step.dur); }
        else if (st.off) {
          const u = clamp(fposmod(phase - st.from, 1) / Math.max(1e-4, st.to - st.from), 0, 1);
          yawFrom = st.yaw0 || 0; still = 1 - smoothstep(0, ANKLE_LEAD, u);
        }
        // eased onto, so a turn begun at once turns no foot in a frame; never past the turn its ankle could lay it flat at last frame (below)
        if (!held) { const most = st.most ?? Infinity; lead = st.lead = lerp(st.lead || 0, clamp(this.headingLead(p, plan.length, stride, turn, this.plants.grow, speed, aim, st.twist ?? NaN) * (this.rounding ? st.fit ?? 1 : 1), -most, most), 1 - Math.exp(-delta / ANKLE_LEAD_EASE)); yaw = yawFrom * still + lead * (1 - still); delete st.kept; }
        st.yaw = yaw;
      }
      // the joint its foot turns at, moved by the gap, in the model's frame: a turned foot swings its sole about that joint, by the turn the
      // foot takes: off the floor, as far toward the turn it goes to as a frame turns it, and the share of that its shin's lean lets it take
      // (below, as it stood last frame). MechRig._planting: by the whole turn it went to, a sole that lies far ahead of that joint under a
      // shin leaning back as it lands (the Ammit's turned at its hock then, 19 units behind its sole's middle) came down 3 units to the
      // side of where it had been aimed and was thrown there as it landed
      const takes = held || !turning ? yaw : (yawWas + clamp(yaw - yawWas, -ANKLE_TURN_RATE * D2R * delta, ANKLE_TURN_RATE * D2R * delta)) * (st.took ?? 1);
      const tm = turning ? want.clone().sub((flat ? posed.clone().sub(footAt).applyQuaternion(flat) : posed.clone().sub(footAt)).applyAxisAngle(UP, takes)).applyMatrix4(inv) : footAt.clone().add(want).sub(posed).applyMatrix4(inv);
      const deg = {};
      for (const jn of chain) deg[jn] = add3(add3(this.actRot[jn] || v3(), this.gaitRot[jn] || v3()), this.formRot[jn] || v3());
      // MechRig._planting: under a hinge, the way down to its foot's joint lies as it would but for its pivot stance too (endLean): on the
      // hinge as it stands, on its gait's pose and into `deg`, its reach's
      const leant = this.endLean(trio, foot);
      if (leant) { this.turnBy(trio[2], leant); deg[trio[2]] = add3(deg[trio[2]], leant); this.gaitRot[trio[2]] = add3(this.gaitRot[trio[2]] || v3(), leant); }
      const base = p.side === 1 ? 0 : deg[trio[0]].z;   // the roll its pose has of its own
      // a splayed leg's root turns it as far round as the bearings its gait gives it and SQUARE.yaw beyond either way, from wherever its gait has it
      // (onto its end's mark, as an upright leg's: its foot holds its own heading, so its sole no longer swings round with its limb)
      let roll = p.side === 1 ? this.squareRoll(trio, foot, tm, 1, st.turn ? st.turn.y : 0, 0, SQUARE.yaw * 2 + (p.bear[1] - p.bear[0]) / D2R) : this.squareRoll(trio, foot, tm, 2, st.turn ? st.turn.z : 0, base, this.ankleTilt(foot));
      // a splayed foot down that would lie past those bearings by the next frame, at the rate the body turns it round its hip now, steps
      // from where it stands before its limb lets it slide: against its gait's own bearings, never against where its gait has it now (its
      // walk rows the leg round, which on the spot turned the inside feet further than their root could follow; Ryan, 14 December: "Funnel
      // pivot has some really strange leg extensions")
      const had = st.turn;
      let sway = SQUARE.sway * delta;   // how far its root may swing this frame (below)
      if (p.side === 1) {   // (an upright leg's once its roll is read again, below)
        const wb = want.clone().applyMatrix4(inv), b = wrapPi(Math.atan2(wb.x - p.hip.x, wb.z - p.hip.z) - p.bmid), will = 2 * b - (st.bw ?? b);
        if (st.lock && (will > p.bear[1] + SQUARE.yaw * D2R || will < p.bear[0] - SQUARE.yaw * D2R)) st.short = true;
        const swung = st.bw !== undefined ? Math.abs(wrapPi(b - st.bw)) / D2R : 0;   // how far its mark swung round its hip this frame
        st.bw = b;
        // its root's turn swings as far again as its gait swung its sole round its hip this frame: what the eye sees swing is the leg, never
        // a turn that only takes back its gait's own (on the spot an inside foot's walking swing and its landing go opposite ways, and its
        // root at SQUARE.sway set the Whip Scorpion's middle foot down 13 units short); or as far as its mark swung round its hip, where
        // that is further: a foot down is where it stands and one in the air goes where it lands, so its leg follows it, and SQUARE.sway
        // is for what is left (in a sharp corner the Funnel-web's inside foot stood as its hip went by and its root, 0.3 degrees behind,
        // let it slip a quarter of a unit and lift early; coming down it was 117 degrees of root from where it lifted, and behind by
        // 9 units a frame before it landed)
        const hb = here.clone().applyMatrix4(inv), gb = Math.atan2(hb.x - p.hip.x, hb.z - p.hip.z);
        if (st.gb !== undefined) sway += Math.max(Math.abs(wrapPi(gb - st.gb)) / D2R, swung);
        st.gb = gb;
      }
      if (swivel && st.off) {
        // off the floor in its swing, its foot holds to no plane: the roll it lifted with gives way (MechRig._planting); a planned foot's hip
        // rolls it over where it lands as it comes down, from PLANTING.planRoll of its swing
        const asked = roll;
        roll = mul3(st.roll0, still);
        if (this.move.plan) { const k = smoothstep(PLANTING.planRoll, 1, clamp(fposmod(phase - st.from, 1) / Math.max(1e-4, st.to - st.from), 0, 1)); roll = add3(roll, mul3(sub3(asked, roll), k)); if (had) roll = add3(had, limit3(sub3(roll, had), SQUARE.sway * delta)); }   // swung to, never thrown
      }
      else if (st.turn) roll = add3(st.turn, limit3(sub3(roll, st.turn), sway));   // swung to, never thrown
      st.turn = roll;
      this.turnRoot(trio, roll, deg);
      // its end reaches for where that puts its foot's joint (endFor)
      const goalFor = () => this.reachIn(trio, this.endFor(trio, foot, tm), PLANTING.reach, reached[i]);
      let turns = this.reachNear(trio, goalFor(), deg);
      const fold = (sg) => { for (const jn of [trio[0], trio[1]]) if (turns[jn]) { const e = eulerOf(turns[jn]), j = this.joints[jn]; j.rotation.set(j.rotation.x + sg * e.x, j.rotation.y + sg * e.y, j.rotation.z + sg * e.z, j.rotation.order); } this.joints[trio[0]].updateMatrixWorld(true); };   // its limb folded as `turns` has it, and back
      if (p.side === 2 && st.lock && roll.z && Object.keys(turns).length) {
        // MechRig._planting: a planted upright leg's roll read again with its limb folded to its mark: the fold turns its hip about an axle
        // the roll has not tipped, so it swings the foot back out of the plane the roll brought its mark into
        fold(1);
        let more = this.squareRoll(trio, foot, tm, 2, 0, base + roll.z, this.ankleTilt(foot));
        fold(-1);
        if (had) more = sub3(add3(had, limit3(sub3(add3(roll, more), had), SQUARE.sway * delta)), roll);   // swung to, never thrown
        if (more.z) { this.turnRoot(trio, more, deg); roll = add3(roll, more); st.turn = roll; turns = this.reachNear(trio, goalFor(), deg); }
      }
      if (p.side === 2 && roll.z && Object.keys(turns).length) {
        // MechRig._planting: and its reach read again from where that answer folds it, its roll with it, while its end is off its mark:
        // a rolled hip still folds about the axle its roll has not tipped, which the reach takes for the one it has, so one answer left the
        // Ammit's outside foot 0.2 units short of where it stood by the end of a corner's stance, its hip rolled 23°, and it lifted early
        // with its other foot still in the air
        let goal = goalFor();
        for (let again = 0; again < PLANTING.again; again++) {
          fold(1);
          if (foot !== trio[2]) {
            // a foot that turns under its end: its end's mark read again as that answer lays the way from its end to its foot's joint,
            // which a rolled hip's fold tips a little with the leg
            this.turnBy(trio[2], turns[trio[2]] || v3());
            goal = goalFor();
            this.turnBy(trio[2], turns[trio[2]] || v3(), -1);
          }
          let more = null;
          if (originOf(this.inModel(this.joints[trio[2]])).distanceTo(goal) > PLANTING.near) {
            if (st.lock) {
              let tip = this.squareRoll(trio, foot, tm, 2, 0, base + roll.z, this.ankleTilt(foot));
              if (had) tip = sub3(add3(had, limit3(sub3(add3(roll, tip), had), SQUARE.sway * delta)), roll);   // swung to, never thrown
              if (tip.z) { this.turnRoot(trio, tip, deg); roll = add3(roll, tip); st.turn = roll; }
            }
            const folded = {}; for (const jn of trio) folded[jn] = add3(deg[jn], turns[jn] || v3());
            more = this.reachLimb(trio, goal, folded);
          }
          fold(-1);
          if (!more) break;
          for (const jn of trio) turns[jn] = add3(turns[jn] || v3(), more[jn] || v3());
        }
      }
      if (p.side === 2 && st.lock && had) {
        const will = base + 2 * roll.z - had.z;
        if (Math.abs(will) >= this.ankleTilt(foot) && Math.abs(will) > Math.abs(base)) st.short = true;
      }
      if (turning) {
        // the joint its foot turns at (its ankle, or under a hock the joint at the ball of its foot) sets its foot flat and to its heading
        // from wherever the leg above it ends; a foot down steps before its limb's joints get past a
        // limit: where they would be by the next frame, at the rate they turn now (a foot rolling onto its toes reads its held heading as a
        // tilt, fast; the Ammit's hip pinned at its pitch let its foot slide until it fell short). Off the floor, the turn it lifted with gives
        // way to the one it lands with, about the floor's up
        const qb = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(this.body.matrix));
        const qs = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().extractRotation(stood));
        if (this.lean) qs.premultiply(this.lean);   // as it would turn it but for its pivot stance
        // off the floor, turned the less as its shin lies back from upright (about the floor's up, a foot whose shin lies back asks its yaw and
        // its roll together past their limits): whole within ANKLE_UPRIGHT of upright, where every foot lifts and lands
        // (a share that comes in as the turn it lifted with gives way: whole as it lifts, as it was down; the Ammit's hand, its forearm never
        // upright, lost four tenths of its turn the frame it lifted, 11° of its wrist's yaw and 10° of its roll at once)
        const lean = smoothstep(0, Math.cos(ANKLE_UPRIGHT * D2R), UP.clone().applyQuaternion(qb.clone().invert()).applyQuaternion(this.footFrame(trio, foot, deg, turns).invert()).y);
        const upright = held ? 1 : lerp(lean, 1, still);
        st.took = upright;   // the share it takes, for where its end is aimed next frame (above) and the heading it lands with
        const turned = (a) => new T.Matrix4().makeRotationFromQuaternion(qb.clone().invert().multiply(new T.Quaternion().setFromAxisAngle(UP, a * upright)).multiply(qb).multiply(qs));
        // off the floor, its foot set to the turn easing from the one it lifted with to the one it lands with (yaw), as its reach aims its
        // sole for (carried as a gap in the ankle's own degrees, the shin moving under it pitched the Polar Bear's paw into the floor)
        let kept = this.footKept(trio, foot, turned(yaw), deg, turns);
        if (!held) {
          // turned only as far as its ankle can lay it flat (a steep ankle's turn about the floor's up asks its tilt too): the largest share
          // of the turn that fits, and it lands turned no further; judged by its yaw and roll alone (its pitch is its gait's: a wrist its gait
          // pitched past its limit found no turn that fit and snapped to straight and back)
          const lim = this.meta[foot].limits, fits = (k) => { const c = clampDegrees(k, lim); return Math.hypot(k.y - c.y, k.z - c.z) < 1e-3; };
          st.most = Infinity;
          let go = yaw;   // the turn it fits
          if (!fits(kept)) {
            let lo = 0, hi = 1;
            for (let k = 0; k < ANKLE_FIT_STEPS; k++) { const mid = (lo + hi) * 0.5; if (fits(this.footKept(trio, foot, turned(yaw * mid), deg, turns))) lo = mid; else hi = mid; }
            go = yaw * lo;
            st.most = Math.abs(go);
          }
          // swung there, never thrown: a share that jumps turns its foot no faster than ANKLE_TURN_RATE, and every step lasts long enough to
          // get there as it lands
          const setTo = yawWas + clamp(go - yawWas, -ANKLE_TURN_RATE * D2R * delta, ANKLE_TURN_RATE * D2R * delta);
          if (setTo !== yaw) kept = this.footKept(trio, foot, turned(setTo), deg, turns);
          st.yaw = setTo;
        }
        if (held && swivel) {   // (an upright leg's: a splayed leg's foot steps by its bearings, above)
          const at = chain.map(jn => jn === foot ? kept : add3(deg[jn], turns[jn] || v3())), hadAt = st.kept || at;
          // one that would lift early (within PLAN.early of its gait's lift) reads its knee PLAN.earlyAhead on in a turn, and lifts
          // before it gets there (MechRig._planting: the Polar Bear's knee ran to its limit and was thrown back as the foot lifted)
          let ahead = 1;
          if (this.move.plan && speed > 0.5 && !this.rounding && delta > 0 && Math.abs(turn) > PLAN.earlyTurn) {
            const till = Math.min(...p.lifts.map(l => fposmod(l - phase, 1))) * p.lifts.length;
            if (till > PLAN.late && till <= PLAN.early) ahead = Math.max(1, PLAN.earlyAhead / delta);
          }
          for (let k = 0; k < chain.length; k++) {
            const will = add3(at[k], mul3(sub3(at[k], hadAt[k]), chain[k] === trio[1] ? ahead : 1)), fit = clampDegrees(will, this.meta[chain[k]].limits);
            if (Math.max(Math.abs(will.x - fit.x), Math.abs(will.y - fit.y), Math.abs(will.z - fit.z)) > LIMIT_SLACK) st.short = true;
          }
          st.kept = at;
        }
        turns[foot] = sub3(kept, deg[foot]);
      }
      for (const jn of chain) { this.gaitRot[jn] = add3(this.gaitRot[jn] || v3(), turns[jn] || v3()); rot[jn] = this.gaitRot[jn]; }
    }
    this.plants.rot = rot;   // what it has each limb at, for a stride that changes gait to take over from
    this.pose(); this.squareFrames();
    // what each limb fell short of putting its sole where it went by, in its own plane (what its reach could not take up, not what its
    // root's turn has yet to swing it through) and the body's own axes, and a planted foot its limb left short of where it stands steps
    // next frame
    for (let i = 0; i < plan.length; i++) {
      const st = this.plants.limbs[i];
      const real = this.soleMid(plan[i].sole);
      const u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inParent(this.joints[plan[i].trio[1]]))).normalize();
      const gap = real.clone().sub(st.want);
      st.miss = gap.sub(u.multiplyScalar(gap.dot(u))).applyMatrix3(invB);
      // a planned foot about to lift (within PLAN.late of it) goes short the frames left rather than step, and one that would lift early
      // (within PLAN.early) does so at PLAN.earlyMiss, before the eye has it sliding
      const till = this.move.plan && speed > 0.5 ? Math.min(...plan[i].lifts.map(l => fposmod(l - phase, 1))) * plan[i].lifts.length : Infinity;   // of its own step's cycle
      if (st.lock && till > PLAN.late && Math.hypot(real.x - st.lock.x, real.z - st.lock.z) > (till <= PLAN.early ? PLAN.earlyMiss : PLANTING.miss) * this.size) st.short = true;
    }
  }
  // MechRig._ankle_turns: whether a limb's end is a turning ankle (the bible's walker row): one its sidecar limits about the floor's up as
  // well as bending, which keeps a planted foot's heading (planting)
  ankleTurns(jn) { return !!((this.meta[jn] || {}).limits || {}).yaw; }
  // MechRig._ankle_tilt: how far a turning ankle tilts its foot either way, in degrees: an upright leg's hip rolls no further than its
  // ankle can lay the foot back flat (planting)
  ankleTilt(jn) { const r = ((this.meta[jn] || {}).limits || {}).roll || [0, 0]; return Math.min(Math.abs(r[0]), Math.abs(r[1])); }
  // MechRig.heading_of: a frame's heading about the floor's up, in radians: the way its own pitch axis lies across the floor, which a
  // bend about that axis leaves as it is
  static headingOf(m) { const e = m.elements; return Math.atan2(-e[2], e[0]); }
  // MechRig._step_time: seconds a planted limb's step takes (planting), its swing at the rate its stride goes now, held between a squaring's
  // step's least and most
  stepTime(p, stride) { return clamp(p.swing * stride / Math.max(1, this.cycleRate || 0), SQUARE.stepMin, SQUARE.stepMax); }
  // MechRig._round_lead: how far round the turn a run stepping round on the spot puts a foot down ahead of where its gait has it (planting),
  // in radians: half what the body turns while it stands, through the steps of the other n - 1 each in its turn
  // MechRig._round_span: the turn a foot on a turning ankle stands through stepping round on the spot, either side of straight; 0 without one
  roundSpan(p) { const y = ((this.meta[p.foot] || {}).limits || {}).yaw; return y ? Math.min(Math.abs(y[0]), Math.abs(y[1])) * D2R * ANKLE_LEAD_MOST * ROUND_SHARE : 0; }
  roundLead(p, n, stride, turn) { const span = this.roundSpan(p); return span > 0 ? Math.sign(turn) * span * 0.5 : turn * (n - 1) * SQUARE.land * this.stepTime(p, stride) * 0.5; }
  // MechRig._round_fit: the share of a step round on the spot an upright leg on a turning ankle takes (planting): of `lead`, how far round the
  // body's middle it puts its foot down from where its gait has it (`here`, the body's parent's frame), and of `head`, the turn its foot
  // lands with (radians): all of it where its limb sets the middle of its sole down there on the floor, its root rolled to it (squareRoll,
  // from `near`) within the tilt its ankle takes back and its limb folded to it within its bones and its joints' limits (reachIn,
  // reachLimb), and a step 1 / ROUND_ROOM as far besides, so it lands short of the end of its reach; else ROUND_ROOM of the most that does,
  // read over ROUND_FIT_STEPS halvings. Whole too where none does: its reach says nothing there
  // (a turning foot swings the joint it turns at about the middle of its sole: the Ammit's turned at its hock then, 19 units behind, and a
  // step landing its outside foot turned 20 degrees asked its hock 6 units out, past what its knee straightens to in its pivot stance; the
  // foot came down half a unit over the floor and a unit off, and stepped again)
  roundFit(p, here, ground, flat, inv, lead, head, near) {
    if (p.side !== 2 || !(this.roundSpan(p) > 0)) return 1;
    const T = window.THREE, UP = new T.Vector3(0, 1, 0), trio = p.trio, j0 = this.joints[trio[0]], keep = j0.rotation.clone();
    const deg = {};
    for (const jn of trio) deg[jn] = add3(add3(this.actRot[jn] || v3(), this.gaitRot[jn] || v3()), this.formRot[jn] || v3());
    const foot = p.foot, base = deg[trio[0]].z, tilt = this.ankleTilt(foot), footAt = originOf(this.inParent(this.joints[foot])), posed = this.soleMid(p.sole);
    const arm = flat ? posed.clone().sub(footAt).applyQuaternion(flat) : posed.clone().sub(footAt);   // from the joint its foot turns at to the middle of its sole, its foot flat
    const leant = this.endLean(trio, foot);   // under a hinge, the way down to its foot's joint as it would lie but for its pivot stance, as its planting lays it
    if (leant) { this.turnBy(trio[2], leant); deg[trio[2]] = add3(deg[trio[2]], leant); }
    const fits = (k) => {
      const to = here.clone().applyAxisAngle(UP, lead * k); to.y = Math.min(to.y, ground);
      const tm = to.sub(arm.clone().applyAxisAngle(UP, head * k)).applyMatrix4(inv);   // where that joint goes, in the model's frame
      const roll = this.squareRoll(trio, foot, tm, 2, near, base, tilt), e = eulerOf(roll), at = Object.assign({}, deg, {[trio[0]]: add3(deg[trio[0]], roll)});
      j0.rotation.set(keep.x + e.x, keep.y + e.y, keep.z + e.z, keep.order); j0.updateMatrixWorld(true);
      const hip = originOf(this.inModel(j0)), u = new T.Vector3(1, 0, 0).applyMatrix4(new T.Matrix4().extractRotation(this.inModel(this.joints[trio[1]]))).normalize();
      const aside = tm.clone().sub(hip).dot(u) - originOf(this.inModel(this.joints[foot])).sub(hip).dot(u);   // what its roll left it out of its plane by
      const te = this.endFor(trio, foot, tm);   // and where its end goes for it
      const ok = Math.abs(aside) <= ROUND_ASIDE && this.reachIn(trio, te, PLANTING.reach).distanceToSquared(te) <= 1e-6 && !!this.reachLimb(trio, te, at);
      j0.rotation.copy(keep); j0.updateMatrixWorld(true);
      return ok;
    };
    let fit = 1;
    if (!fits(1 / ROUND_ROOM)) {
      let lo = 0, hi = 1 / ROUND_ROOM;
      for (let s = 0; s < ROUND_FIT_STEPS; s++) { const mid = (lo + hi) * 0.5; if (fits(mid)) lo = mid; else hi = mid; }
      if (lo > 0) fit = lo * ROUND_ROOM;
    }
    if (leant) this.turnBy(trio[2], leant, -1);
    return fit;
  }
  // MechRig._heading_lead: the turn about the floor's up a turning ankle lands its foot with (planting), in radians: what the body turns
  // while it stands, the turn carried on as it is growing (`grow`) and never past its end, so the body turns into it; stepping round on the spot, twice as far round as the step puts it down (roundLead). Never
  // past ANKLE_LEAD_MOST of its ankle's limit; a run's too. A radial limb's pad leads by the whole turn its stance stands through
  // (Ryan, 15 December: "land it into the turn"), never past RADIAL_LEAD_MOST
  headingLead(p, n, stride, turn, grow, speed = 0, aim = 0, twist = NaN) {
    const jn = p.foot;   // the joint its foot turns at
    const radial = !!(this.meta[jn] || {}).radial;   // a pad its ankle turns every way: its sidecar limits no turn about the floor's up
    const y = ((this.meta[jn] || {}).limits || {}).yaw || [0, 0], most = radial ? RADIAL_LEAD_MOST * D2R : Math.min(Math.abs(y[0]), Math.abs(y[1])) * D2R * ANKLE_LEAD_MOST;
    if (this.rounding) {   // never past the turn still to come, where its driver says (MechRig._heading_lead)
      let round = 2 * this.roundLead(p, n, stride, turn);
      if (this.ahead.length) { const come = this.ahead[this.ahead.length - 1][2]; round = clamp(round, Math.min(0, come), Math.max(0, come)); }
      return clamp(round, -most, most);
    }
    const stands = Rig.stanceShare(p) * stride / Math.max(1, this.cycleRate || 0);   // seconds it stands
    const end = turn + grow * stands;
    let lead = turn * end < 0 ? (Math.abs(grow) > 1e-4 ? turn * turn / -grow * 0.5 : 0) : (turn + end) * 0.5 * stands;   // short of its end where the turn ends before the foot lifts
    if (this.move.plan && !Number.isNaN(twist)) lead = twist;   // a planned footfall knows the turn it stands through (planLand)
    else if (this.ahead.length) {   // never past the turn it will stand through, where its driver says (MechRig._heading_lead)
      const come = this.ahead[clamp(Math.round(stands / AHEAD_STEP) - 1, 0, this.ahead.length - 1)][2];
      lead = clamp(lead, Math.min(0, come), Math.max(0, come));
    }
    if (this.move.plan && speed > 0.5 && !radial) {   // MechRig._heading_lead: a planned foot faces the way the ground under it goes where that is further into the turn; a pad faces no way
      const way = this.pathWay(p.mid, speed, aim, turn), along = Math.atan2(-way.x, -way.z);
      if (along * turn > 0 && Math.abs(along) > Math.abs(lead)) lead = along;
    }
    return clamp(lead, -most, most);
  }
  // MechRig._gait_of: the gait a plan's key names (squarePlan): its own ("main"), the one it starts and stops in ("start"), or the stride
  // it changes from that into its own in ("handoff")
  gaitOf(key) { return key === "main" ? this.gait : key === "turn" ? this.turnGait.gait : (key === "handoff" ? this.startGait.handoff : this.startGait.gait); }
  // MechRig._cycle_height: how high a planted limb's sole is off the floor at `phase` of its gait's cycle, the plan's samples read straight across
  cycleHeight(p, phase) {
    const hs = p.hs, x = fposmod(phase, 1) * hs.length, i = Math.min(Math.floor(x), hs.length - 1);
    return lerp(hs[i], hs[(i + 1) % hs.length], x - i);
  }
  // MechRig._cycle_down: whether its gait has a planted limb's foot down at `phase` (its plan's downs, and where in the sample it
  // lands or lifts in it stands)
  downAt(p, phase) {
    const downs = p.downs, n = downs.length, x = fposmod(phase, 1) * n, i = Math.min(Math.floor(x), n - 1);
    if (downs[i]) return true;
    if (p.land && p.land[i] != null) return x - i >= p.land[i];
    return !!(p.lift && p.lift[i] != null) && x - i < p.lift[i];
  }
  // MechRig._cycle_lands: the phase at which a planted limb's foot next comes down as it walks (its plan's downs, where in the sample it
  // lands in) after `phase`; `phase` itself where it never does
  cycleLands(p, phase) {
    const downs = p.downs, n = downs.length, i = Math.min(Math.floor(fposmod(phase, 1) * n), n - 1);
    for (let step = 1; step <= n; step++) if (downs[(i + step) % n] && !downs[(i + step - 1) % n]) return fposmod((i + step - 1 + ((p.land || {})[(i + step - 1) % n] ?? 1)) / n, 1);
    return fposmod(phase, 1);
  }
  // MechRig._set_off: the start gait set to its handoff's moment when not yet showing (else the change counts from that moment nearest now), the gait's own to meet its end
  setOff(stood) {
    const st = this.startGait;
    if (!st || !st.handoff) return;
    const s = Math.max(1, st.gait.stride || 40);
    if (stood) { this.startOffset = st.from * s - this.dist; this.handoffAt = this.dist; }
    else this.handoffAt = this.dist - (fposmod((this.dist + this.startOffset) / s - st.from + 0.5, 1) - 0.5) * s;
    this.mainOffset = st.to * Math.max(1, this.gait.stride || 40) - this.handoffAt;
    this.handing = true;
  }
  // MechRig.start_weight: by its share of its speed; wholly the start gait standing and until the change begins
  startWeight() {
    const st = this.startGait;
    if (!st) return 0;
    if (st.handoff && (!this.handing || this.dist < this.handoffAt)) return 1;
    return 1 - smoothstep(st.below, st.full, this.speed / Math.max(1, this.topSpeed || MOVE_REF_SPEED));
  }
  // MechRig._start_settled: the gait it starts and stops in showing past its setting off (its trot slowed into a sharp corner, planned)
  startSettled() { const st = this.startGait; return !!st && (!st.handoff || (this.handing && this.dist - this.handoffAt >= st.handoff.stride)); }
  // MechRig.changing: the stride it changes gait in is playing
  changing() {
    const st = this.startGait;
    return !!(this.handing && st && st.handoff && this.dist >= this.handoffAt && this.dist - this.handoffAt < st.handoff.stride);
  }
  // MechRig.steer_soft: eased toward the joint's limit on its axis, never stopped at it hard
  steerSoft(name, raw) {
    const m = this.meta[name] || {}, lim = (m.limits || {})[m.axis || "yaw"];
    if (!Array.isArray(lim) || lim.length !== 2) return raw;
    const edge = Math.abs(raw > 0 ? lim[1] : lim[0]);
    return edge > 0 ? edge * Math.tanh(raw / edge) : raw;
  }
  // MechRig._add_cycles: a gait's tracks and body bob at `k`, each at its own stride's phase (`offset` units on), into the gait's
  // pose and `body` (its slide and turn)
  addCycles(gg, curves, k, offset, body) {
    if (k <= 0) return;
    const phase = fposmod((this.dist + offset) / Math.max(1, gg.stride || 40), 1);
    for (const [name, tr] of Object.entries(gg.tracks || {})) {
      if (!this.joints[name] || !curves[name]) continue;
      const v = curveAt(curves[name], fposmod(phase + (tr.phase || 0), 1));
      if (v.length >= 3) this.gaitRot[name] = add3(this.gaitRot[name] || v3(), mul3(v3(v[0], v[1], v[2]), k));
      if (v.length >= 6) this.gaitSlide[name] = add3(this.gaitSlide[name] || v3(), mul3(v3(v[3], v[4], v[5]), k));
    }
    if (curves["@body"]) {
      const v = curveAt(curves["@body"], phase);
      if (v.length >= 6) { body[0] = add3(body[0], mul3(v3(v[0], v[1], v[2]), k)); body[1] = add3(body[1], mul3(v3(v[4], v[3], v[5]), k)); }
    }
  }
  evaluateGait(aim, turn) {
    const g = this.gait, b = this.blend;
    this.gaitRot = {}; this.gaitSlide = {};
    const addRot = (name, v) => { this.gaitRot[name] = add3(this.gaitRot[name] || v3(), v); };
    // MechRig: off the mark, the stride it changes gait in plays in place of its own
    const st = this.startGait, startW = this.startWeight(), body = [v3(), v3()];
    if (this.changing()) this.addCycles(st.handoff, st.handoff.curves, b * (1 - startW), -this.handoffAt, body);
    else this.addCycles(g, this.gaitCurves, b * (1 - startW), this.mainOffset || 0, body);
    if (st && startW > 0) this.addCycles(st.gait, st.curves, b * startW, this.startOffset || 0, body);
    let slide = body[0], rot = body[1];
    for (const [name, h] of Object.entries(g.hold || {})) if (this.joints[name]) addRot(name, mul3(v3(h[0], h[1], h[2]), b));
    const bh = g.body_hold || [];
    if (bh.length >= 6) { slide = add3(slide, mul3(v3(bh[0], bh[1], bh[2]), b)); rot = add3(rot, mul3(v3(bh[4], bh[3], bh[5]), b)); }
    if (g.rock) rot.x += g.rock * clamp(this.accel / ROCK_ACCEL, -1, 1);
    // MechRig._cross_stride: taking off and landing, the stride's pose of the whole machine takes the gait's place, its light too
    let glow = ((g.glow || {}).k ?? 1) * b;
    const cross = (s, w, at) => {
      if (w <= 0) return;
      const want = {}, wantS = {};
      for (const [name, c] of Object.entries(s.curves)) {
        if (name === "@body" || !this.joints[name]) continue;
        const v = curveAt(c, at);
        want[name] = v.length >= 3 ? v3(v[0], v[1], v[2]) : v3();
        if (v.length >= 6) wantS[name] = v3(v[3], v[4], v[5]);
      }
      for (const name of new Set([...Object.keys(this.gaitRot), ...Object.keys(want)])) this.gaitRot[name] = lerp3(this.gaitRot[name] || v3(), want[name] || v3(), w);
      for (const name of new Set([...Object.keys(this.gaitSlide), ...Object.keys(wantS)])) this.gaitSlide[name] = lerp3(this.gaitSlide[name] || v3(), wantS[name] || v3(), w);
      const bv = s.curves["@body"] ? curveAt(s.curves["@body"], at) : [];
      slide = lerp3(slide, bv.length >= 6 ? v3(bv[0], bv[1], bv[2]) : v3(), w);
      rot = lerp3(rot, bv.length >= 6 ? v3(bv[4], bv[3], bv[5]) : v3(), w);   // authored (yaw, pitch, roll)
      glow = lerp(glow, s.glow ? curveAt(s.glow, at)[0] : 0, w);
    };
    if (this.off >= 0) { const at = this.off / this.takeoff.length; cross(this.takeoff, this.offW * (1 - smoothstep(TAKEOFF_FADE, 1, at)), at); }
    if (this.landing) cross(this.landing, smoothstep(0, LANDING_FADE, this.landed), this.landed);
    for (const [name, r] of Object.entries(g.wheels || {})) if (this.joints[name]) addRot(name, v3(-fposmod(this.dist / Math.max(0.1, r) / D2R, 360), 0, 0));
    // MechRig: steering about each joint's own axis (a knuckle yaws, the Buzzard's nacelles pitch: the eighteenth notes)
    for (const name of Object.keys(g.steer || {})) if (this.joints[name]) { const a = (this.steerVal[name] || 0) * b, ax = Math.max(0, AXES.indexOf((this.meta[name] || {}).axis || "yaw")); addRot(name, v3(ax === 0 ? a : 0, ax === 1 ? a : 0, ax === 2 ? a : 0)); }
    for (const [name, k] of Object.entries(g.aim || {})) if (this.joints[name]) addRot(name, v3(0, aim / D2R * k * b, 0));
    // MechRig: stepping round on the spot by its turn option, its own held offsets with it, coming in and going eased at both ends
    if (this.turnBlend > 0) {
      const tg = this.turnGait.gait, tb = [slide, rot], tw = smoothstep(0, 1, this.turnBlend);
      this.addCycles(tg, this.turnGait.curves, tw, 0, tb);
      slide = tb[0]; rot = tb[1];
      for (const [name, h] of Object.entries(tg.hold || {})) if (this.joints[name]) addRot(name, mul3(v3(h[0], h[1], h[2]), tw));
    }
    // MechRig: its pivot stance, eased in and out: on the joints it holds its pose takes the gait's place, as a crossing stride's does, so a limb it
    // lets go comes down on one path into its walk
    // (a limb it holds off the floor by the share that limb has of it still: pivotShares)
    if (this.stanceIn()) { const up = smoothstep(0, 1, this.pivotUp), of = this.pivotOf(); for (const [name, h] of Object.entries(this.pivotHold)) if (this.joints[name]) this.gaitRot[name] = lerp3(this.gaitRot[name] || v3(), v3(h[0], h[1], h[2]), name in of ? this.pivotShare[of[name]] || 0 : up); }
    if (this.pivotUp > 0 && (g.pivot_body || []).length === 6) {   // MechRig: its pivot stance carries its body too, as an act's body key (dx, dy, dz, yaw, pitch, roll)
      const pb = g.pivot_body, up = smoothstep(0, 1, this.pivotUp);
      slide.x += pb[0] * up; slide.y += pb[1] * up; slide.z += pb[2] * up; rot.x += pb[4] * up; rot.y += pb[3] * up; rot.z += pb[5] * up;
    }
    rot.z += this.bank + this.tiltR;
    rot.x += this.tiltP;
    slide.x += this.drift;
    this.bodyMoveRot = rot; this.bodyMoveSlide = slide;
    if (this.treadMats.length) {
      const scroll = ((g.treads || {}).scroll ?? 1) * this.dist / 14;
      for (const [m, base] of this.treadMats) m.map.offset.x = base + fposmod(scroll, 1);
    }
    if (this.moveGlow.length) for (const [m, base] of this.moveGlow) this.lightTo(m, base, 1 + glow);
  }
}

// ---------------------------------------------------------------- the move (MovePath)
// A port of game/battle/move_path.gd (Ryan, 4 October: too fast, no acceleration, hard
// corners): the hex centres become one smooth curve, each interior corner cut by a quintic
// whose curvature eases in from the straight and out again (the seventh notes); along it the speed starts at rest, accelerates at the machine's rate, holds full speed
// through a corner of a sixth of a turn or less (the third pass: no braking for them), slows through a sharper one so it turns no faster
// there than through a sixth (9 December), or than its own `turn` (14 December, of the Clydesdale's: "Still hot steps really fast through
// the corner"), and comes to rest at the end.
// Points are {x, z} on the ground plane, in model units.
const MP_CUT = 0.42, MP_ARC_STEPS = 24, MP_FINE = 24, MP_ACCEL = 0.6, MP_CORNER_FULL = Math.PI / 3, MP_CORNER_IN = [0.4, 0.8], MP_CORNER_IN_SHARP = [0.3, 0.55];
const pAdd = (a, b, k = 1) => ({x: a.x + b.x * k, z: a.z + b.z * k});
const pSub = (a, b) => ({x: a.x - b.x, z: a.z - b.z});
const pLerp = (a, b, t) => ({x: a.x + (b.x - a.x) * t, z: a.z + (b.z - a.z) * t});
const pLen = (a) => Math.hypot(a.x, a.z);
const pNorm = (a) => { const l = pLen(a) || 1; return {x: a.x / l, z: a.z / l}; };
// A quintic Bezier through six control points (MovePath.quintic).
function quintic(c, t) {
  const s = 1 - t, w = [s ** 5, 5 * t * s ** 4, 10 * t * t * s ** 3, 10 * t ** 3 * s * s, 5 * t ** 4 * s, t ** 5];
  let x = 0, z = 0;
  for (let i = 0; i < 6; i++) { x += c[i].x * w[i]; z += c[i].z * w[i]; }
  return {x, z};
}
// MovePath._corner: the six control points of the corner at p on the way from a to b; a corner sharper than MP_CORNER_FULL is rounded
// out, its inner control points held back from the corner
function cornerCtrl(a, p, b) {
  const p1 = pLerp(p, a, MP_CUT), p2 = pLerp(p, b, MP_CUT), ux = p.x - a.x, uy = p.z - a.z, wx = b.x - p.x, wy = b.z - p.z;
  const sharp = clamp((Math.abs(Math.atan2(ux * wy - uy * wx, ux * wx + uy * wy)) - MP_CORNER_FULL) / MP_CORNER_FULL, 0, 1);
  const s1 = lerp(MP_CORNER_IN[0], MP_CORNER_IN_SHARP[0], sharp), s2 = lerp(MP_CORNER_IN[1], MP_CORNER_IN_SHARP[1], sharp);
  return [p1, pLerp(p1, p, s1), pLerp(p1, p, s2), pLerp(p2, p, s2), pLerp(p2, p, s1), p2];
}
// MovePath._bends: a corner's samples, each [point, how sharply the curve bends there, across its two neighbours].
function cornerBends(ctrl) {
  const at = [];
  for (let k = 0; k <= MP_ARC_STEPS; k++) at.push(quintic(ctrl, k / MP_ARC_STEPS));
  return at.map((q, k) => {
    if (k === 0 || k === MP_ARC_STEPS) return [q, 0];
    const u = pSub(q, at[k - 1]), w = pSub(at[k + 1], q);
    return [q, Math.abs(Math.atan2(u.x * w.z - u.z * w.x, u.x * w.x + u.z * w.z)) / Math.max(0.001, 0.5 * (pLen(u) + pLen(w)))];
  });
}
class MovePath {
  static build(centres, top, accelS = MP_ACCEL, decelS = accelS, turnMost = 0) {
    const mp = new MovePath();
    // The curve: corners cut by arcs, each sample carrying its corner's turn and the share of full speed held there (MovePath.smooth).
    const coarse = [centres[0]], cturn = [0], cpace = [1];
    for (let i = 1; i < centres.length - 1; i++) {
      const a = centres[i - 1], p = centres[i], b = centres[i + 1];
      const din = pNorm(pSub(p, a)), dout = pNorm(pSub(b, p));
      const signed = Math.atan2(din.x * dout.z - din.z * dout.x, din.x * dout.x + din.z * dout.z), turn = Math.abs(signed);
      if (turn < 0.01) { coarse.push(p); cturn.push(0); cpace.push(1); continue; }
      const leg = pLen(pSub(b, p));
      let full = 0;
      if (turn > MP_CORNER_FULL + 0.01) {
        const r = Math.sign(signed) * MP_CORNER_FULL, c = Math.cos(r), n = Math.sin(r);
        for (const bend of cornerBends(cornerCtrl(a, p, pAdd(p, {x: din.x * c - din.z * n, z: din.x * n + din.z * c}, leg)))) full = Math.max(full, bend[1]);
        if (turnMost > 0 && top > 0) full = Math.min(full, turnMost / top);   // MovePath.smooth's most_bend: no faster than its own turn either
      }
      for (const bend of cornerBends(cornerCtrl(a, p, pAdd(p, dout, leg)))) { coarse.push(bend[0]); cturn.push(turn); cpace.push(full > 0 && bend[1] > full ? Math.min(1, full / bend[1]) : 1); }
    }
    coarse.push(centres[centres.length - 1]); cturn.push(0); cpace.push(1);
    const pts = [], turns = [], held = [];
    for (let i = 0; i < coarse.length; i++) {
      if (i > 0 && cturn[i] === 0 && cturn[i - 1] === 0) for (let k = 1; k < MP_FINE; k++) { pts.push(pLerp(coarse[i - 1], coarse[i], k / MP_FINE)); turns.push(0); held.push(1); }
      if (!pts.length || pLen(pSub(coarse[i], pts[pts.length - 1])) > 0.001) { pts.push(coarse[i]); turns.push(cturn[i]); held.push(cpace[i]); }
    }
    const n = pts.length;
    mp.points = pts; mp.arc = [0]; mp.speed = []; mp.time = [0];
    for (let i = 1; i < n; i++) mp.arc.push(mp.arc[i - 1] + pLen(pSub(pts[i], pts[i - 1])));
    const a = top / Math.max(0.05, accelS), brake = top / Math.max(0.05, decelS > 0 ? decelS : accelS);   // MovePath.build: its own braking time where it has one
    const v = held.map(h => top * h);
    v[0] = 0; v[n - 1] = 0;
    for (let i = 1; i < n; i++) v[i] = Math.min(v[i], Math.sqrt(v[i - 1] * v[i - 1] + 2 * a * (mp.arc[i] - mp.arc[i - 1])));
    for (let i = n - 2; i >= 0; i--) v[i] = Math.min(v[i], Math.sqrt(v[i + 1] * v[i + 1] + 2 * brake * (mp.arc[i + 1] - mp.arc[i])));
    mp.speed = v;
    for (let i = 1; i < n; i++) mp.time.push(mp.time[i - 1] + (mp.arc[i] - mp.arc[i - 1]) / Math.max(0.5 * (v[i - 1] + v[i]), top * 0.02));
    mp.duration = n > 1 ? mp.time[n - 1] : 0;
    return mp;
  }
  tangent(i) { i = clamp(i, 0, this.points.length - 2); return pNorm(pSub(this.points[i + 1], this.points[i])); }
  // The heading turning evenly along a span between its samples' tangents, each sample's the
  // direction across its two neighbours (MovePath._tangent_at: no stepping round an arc).
  sampleTangent(k) {
    const n = this.points.length;
    if (k <= 0 || k >= n - 1) return this.tangent(k <= 0 ? 0 : n - 2);
    const t = pSub(this.points[k + 1], this.points[k - 1]);
    return pLen(t) > 1e-4 ? pNorm(t) : this.tangent(k);
  }
  tangentAt(i, f) { const t = pLerp(this.sampleTangent(i), this.sampleTangent(i + 1), f); return pLen(t) > 1e-4 ? pNorm(t) : this.tangent(i); }
  // [position, unit tangent, speed, distance along it] at time t
  // MovePath.chord: the direction from the curve at t0 to the curve at t1, the heading averaged
  // over that stretch; null when it has no length.
  chord(t0, t1) {
    const a = this.at(t0)[0], b = this.at(t1)[0], dx = b.x - a.x, dz = b.z - a.z, l = Math.hypot(dx, dz);
    return l > 0.001 ? {x: dx / l, z: dz / l} : null;
  }
  // MovePath.chord_tapered: the heading averaged about t, half either side, the middle counting
  // most (the fourteenth notes): the whole stretch's chord and two nested ones weighted by taper.
  chordTapered(t, half, taper) {
    let x = 0, z = 0;
    for (let j = 1; j <= 3; j++) { const q = this.chord(t - half * j / 3, t + half * j / 3), k = j === 3 ? 1 : taper; if (q) { x += q.x * k; z += q.z * k; } }
    const l = Math.hypot(x, z);
    return l > 1e-6 ? {x: x / l, z: z / l} : null;
  }
  // MovePath.hold_start: it holds at its start that long, turning onto its way, before it sets off
  holdStart(seconds) { this.lead = Math.max(0, seconds); this.duration = (this.time.length ? this.time[this.time.length - 1] : 0) + this.lead; }
  at(t) {
    t -= this.lead || 0;
    const n = this.points.length;
    if (t <= 0) return [this.points[0], this.tangent(0), 0, 0];
    if (t >= this.time[n - 1]) return [this.points[n - 1], this.tangent(n - 2), 0, this.arc[n - 1]];
    let i = 0; while (i < n - 2 && this.time[i + 1] < t) i++;
    const dt = this.time[i + 1] - this.time[i], u = dt <= 0 ? 0 : (t - this.time[i]) / dt;
    const ds = this.arc[i + 1] - this.arc[i];
    const d = (this.speed[i] * u + 0.5 * (this.speed[i + 1] - this.speed[i]) * u * u) * dt;
    const f = ds <= 0 ? 0 : clamp(d / ds, 0, 1);
    return [pLerp(this.points[i], this.points[i + 1], f), this.tangentAt(i, f), lerp(this.speed[i], this.speed[i + 1], u), this.arc[i] + d];
  }
}

// ---------------------------------------------------------------- the route (Map3D._corner)
// Flat-topped hexes, the map's: neighbours at 90, 30, -30, -90, -150 and 150 degrees, a
// step of sqrt(3) circumradii. Two long moves that close a loop (Ryan, 4 October: a longer
// run to judge, fewer stops; 9 December: "Something that shows sharper turns and shallower
// turns"): north, a sixth of a turn right, one left and a third right; then south, two sixths
// right, a third left and straight on home. Each move runs along its MovePath curve; between
// moves the machine turns to the facing the simulation records, its last step's
// (Map3D.turn_steady). The hex is sized to the machine as the map fits it
// (Map3D.SIZE_FIT: its widest extent is so many hex widths by its class by mass) and a step
// takes the map's time for its move (BattleMapView.MECH_PACE: seconds a hex by its move in
// hexes, straight between the keys), so the pace here is the pace on the map (MechRig.map_speed).
const AHEAD_STEPS = 24, AHEAD_STEP = 0.05;   // Map3D.AHEAD_STEPS, MechRig.AHEAD_STEP: the moments of the way ahead and the seconds between them
const SIZE_FIT = {light: 0.72, medium: 0.8, heavy: 0.88, assault: 0.96};
// The skirmish's stand-off (SkirmishScreen.FLYER_LIFT and HOVER_LIFT, in hexes, at MechView3D's scale on
// its floor: MECH_FILL and SIZE_FILL), so a flyer or a hover stands off the grid as it does in a fight
// and a lost one comes down onto what hangs lowest (MechView3D.lose).
const SKIRMISH = {fill: 0.96, sizeFill: {light: 0.7, medium: 0.82, heavy: 0.92, assault: 1.0}, flyer: 0.4, hover: 0.06, dropFull: 0.33};   // MechView3D.MECH_FILL, SIZE_FILL, DROP_FULL; SkirmishScreen.FLYER_LIFT, HOVER_LIFT
const fitFor = (size) => SIZE_FIT[size] || SIZE_FIT.heavy;
const MECH_PACE = [[1, 2.8], [2, 1.9], [3, 1.25], [4, 0.55], [5, 0.42], [6, 0.36]];
function mechSecondsPerHex(move) {
  if (move <= MECH_PACE[0][0]) return MECH_PACE[0][1];
  for (let i = 1; i < MECH_PACE.length; i++) {
    const [b, vb] = MECH_PACE[i], [a, va] = MECH_PACE[i - 1];
    if (move <= b) return lerp(va, vb, (move - a) / (b - a));
  }
  return MECH_PACE[MECH_PACE.length - 1][1];
}
const DIRS = {N: 90, NE: 30, SE: -30, S: -90, SW: -150, NW: 150};
// Each leg of its slalom is two hexes, so a fast craft is seen to travel between its corners (Ryan, 10 December: "there isn't enough travel in the slolom section").
const ROUTE = [["N", "N", "NE", "NE", "N", "N", "SE", "SE"], ["S", "SW", "SW", "NW", "NW", "S", "S", "S"]];
const PAUSE = 1.2;
// At rest after each move it turns to face another way, as a machine on the map turns to the facing the simulation records (at the map's
// own pace for its move, turnPace), FACE_AT seconds after it stops, and stands FACE_HOLD once it has before it sets off (Ryan, 9 December:
// "show more types of turns"). At the far corner it turns half round to face back the way it came, so it sets off through a third of a
// turn left into a corner to the right (10 December: "a counter clockwise turn into a right corner, the toe goes the wrong way"); home, it
// turns a third and sets off through a sixth.
const FACE = [150, 30], FACE_AT = 0.6, FACE_HOLD = 0.8;
// A direction in degrees (0 east, 90 north) to the ground plane: x east, -z north.
const dirVec = (deg) => ({x: Math.cos(deg * D2R), z: -Math.sin(deg * D2R)});
const yawOf = (d) => Math.atan2(-d.x, -d.z);

class Route {
  constructor(hexR = 60) { this.R = hexR; this.STEP = hexR * Math.sqrt(3); this.reset(); }
  reset() { this.move = 0; this.t = 0; this.curve = null; this.pause = 0.6; this.pos = {x: 0, z: 0}; this.facing = yawOf(dirVec(DIRS.N)); this.rest = this.facing; this.turnVel = 0; this.faceTo = null; this.rested = 0; }
  points() {
    const pts = [{x: 0, z: 0}]; let p = {x: 0, z: 0};
    for (const mv of ROUTE) for (const d of mv) { p = pAdd(p, dirVec(DIRS[d]), this.STEP); pts.push(p); }
    return pts;
  }
  // Advance by dt; `top` is full speed in model units a second, `reads` whether its rig lands its feet by the way ahead (Rig.readsAhead), `move` the machine's motion
  // numbers. Returns what the rig is told, and sets this.pos and this.facing.
  advance(dt, top, move, reads = !!move.plan) {
    const mv = ROUTE[this.move], pace = turnPace(top / this.STEP);
    if (!this.curve) {
      // At rest between moves: ease to the recorded facing, then set off.
      this.rested += dt;
      if (this.faceTo !== null && this.rested >= FACE_AT) { this.rest = this.faceTo; this.faceTo = null; }
      [this.facing, this.turnVel] = turnSteady(this.facing, this.turnVel, this.rest, pace, dt);
      this.pause -= dt;
      if (this.pause <= 0) {
        const centres = [this.pos]; let p = this.pos;
        for (const d of mv) { p = pAdd(p, dirVec(DIRS[d]), this.STEP); centres.push(p); }
        this.curve = MovePath.build(centres, top, move.accel ?? MP_ACCEL, move.decel ?? move.accel ?? MP_ACCEL, move.turn || 0);
        this.t = 0; this.base = null; this.ahead = null; this.from = this.facing; this.first = null;
        // Map3D.setoff_seconds: it turns onto its way first, the move holding at its start until it has
        this.setoffTurn = (move.strafe || 0) > 0 ? SETOFF_S : Math.max(SETOFF_S, setoffTurn(wrapPi(yawOf(pSub(centres[1], centres[0])) - this.facing), pace));
        if (!((move.strafe || 0) > 0)) this.curve.holdStart(setoffTurn(wrapPi(yawOf(pSub(centres[1], centres[0])) - this.facing), pace));
      }
      return {speed: 0, aim: 0, turn: this.turnVel, ahead: this.turnAhead(reads, pace)};
    }
    this.t += dt;
    if (this.t >= this.curve.duration) {
      this.pos = this.curve.points[this.curve.points.length - 1];
      this.rest = yawOf(dirVec(DIRS[mv[mv.length - 1]]));
      this.faceTo = yawOf(dirVec(FACE[this.move])); this.rested = 0;
      this.move = (this.move + 1) % ROUTE.length; this.curve = null; this.pause = PAUSE + FACE_AT + Math.abs(wrapPi(this.faceTo - this.rest)) / pace + FACE_HOLD;
      if (this.move === 0) this.pos = {x: 0, z: 0};
      // The frame the move ends still turns, toward the facing it now rests on, as the map's
      // standing machine does at once (a nose still easing out of a drift froze a frame here).
      [this.facing, this.turnVel] = turnSteady(this.facing, this.turnVel, this.rest, pace, dt);
      return {speed: 0, aim: 0, turn: this.turnVel, ahead: this.turnAhead(reads, pace)};
    }
    const [here, tan, sp, along] = this.curve.at(this.t);
    this.here = here;
    const left = this.curve.arc[this.curve.arc.length - 1] - along;   // the travel still to go (MechRig.drive's left: its landing lands on it)
    const heading = yawOf(tan);
    const slide = clamp(move.slide || 0, 0, 1), strafe = clamp(move.strafe || 0, 0, 1), over = Math.max(0, move.oversteer || 0);
    let rate = lerp(SLIDE_RATE_SNAP, SLIDE_RATE_FULL, slide), want = heading;
    if (over > 0) {
      // The headings averaged about now and a moment ahead, a drifter's tapered to their middle
      // (Map3D: MovePath.chord_tapered), held when the stretch runs off the curve's end.
      const w = oversteerWindow(over) / 2, ah = oversteerAhead(over), tp = oversteerEase(over), cb = this.curve.chordTapered(this.t, w, tp), ca = this.curve.chordTapered(this.t + ah, w, tp);
      if (cb) this.base = yawOf(cb);
      if (ca) this.ahead = yawOf(ca);
      const base = this.base ?? heading, ahead = this.ahead ?? base;
      want = base + oversteerLead(wrapPi(ahead - base), over) * Math.sqrt(clamp(sp / Math.max(1, top), 0, 1));   // less of it the slower it goes (Map3D._corner)
      rate = lerp(rate, oversteerRate(over), Math.min(over, 1));
    }
    if (strafe > 0) { want = lerpAngle(heading, yawOf(dirVec(DIRS[mv[mv.length - 1]])), strafe); rate = lerp(rate, STRAFE_TURN_RATE, strafe); }
    if (this.first === null) this.first = wrapPi(want - this.from);
    want = setoffAim(this.from, this.t, want, this.setoffTurn, this.first);
    [this.facing, this.turnVel] = turnToward(this.facing, this.turnVel, want, rate, dt);
    // Map3D._way_ahead: the way ahead, for a rig that plans its footfalls (MechRig.drive's ahead): where it will be at each of AHEAD_STEPS
    // moments on, in its own frame as it faces now, and the turn it will have made by then, its facing chasing its path's heading from its
    // set-off as here (a machine that oversteers or strafes turns otherwise, and plans no footfall)
    const ahead = [], c = Math.cos(this.facing), n = Math.sin(this.facing);
    let hd = heading, f = this.facing, v = this.turnVel;
    if (reads) for (let i = 1; i <= AHEAD_STEPS; i++) {
      const [at, tn] = this.curve.at(this.t + i * AHEAD_STEP), dx = at.x - here.x, dz = at.z - here.z;
      if (tn.x * tn.x + tn.z * tn.z > 1e-6) hd = yawOf(tn);
      [f, v] = turnToward(f, v, setoffAim(this.from, this.t + i * AHEAD_STEP, hd, this.setoffTurn, this.first), rate, AHEAD_STEP);
      ahead.push([dx * c - dz * n, dx * n + dz * c, f - this.facing]);
    }
    return {speed: sp, aim: wrapPi(heading - this.facing), turn: this.turnVel, left, ahead};
  }
  // Map3D._turn_ahead: a standing machine's turn ahead, for a rig that plans its footfalls: the turn it will have made at each of AHEAD_STEPS
  // moments on, settling to the facing it rests at
  turnAhead(reads, pace) {
    const ahead = [];
    if (!reads || Math.abs(this.turnVel) <= 1e-3) return ahead;
    let f = this.facing, v = this.turnVel;
    for (let i = 0; i < AHEAD_STEPS; i++) { [f, v] = turnSteady(f, v, this.rest, pace, AHEAD_STEP); ahead.push([0, 0, f - this.facing]); }
    return ahead;
  }
  where() { return this.curve && this.here ? this.here : this.pos; }
}

// ---------------------------------------------------------------- launches
// A launch's flight from its sidecar row (MechView3D.flight_row): how far along its own line it
// goes and how it gathers there ("in" gathering speed, "out" slowing, "line" at one speed), how far
// gravity pulls it down by the flight's end, the degrees it turns end over end, how long it hangs
// where the flight ends and how far it sinks meanwhile, the last seconds its light dies over, and
// the light it burns at (MechView3D.LAUNCH_LIGHT, 14, unless it names its own).
function flightRow(node, l) {
  return {node, rest: node.position.clone(), restQ: node.quaternion.clone(), delay: +l.delay || 0,
          seconds: Math.max(0.05, +l.seconds || 0.6), reach: l.reach == null ? 100 : +l.reach, ease: l.ease || "in",
          drop: +l.drop || 0, spin: +l.spin || 0, hang: Math.max(0, +l.hang || 0), sink: +l.sink || 0,
          fade: Math.max(0, +l.fade || 0), light: l.light == null ? 14 : +l.light};
}
// The moment a launch leaves (MechView3D._leave): the frame it flies in (its parent's, as it stands
// now), the world's down in that frame, and its line (its own -z, its reach long), or the way to
// where it lands as that stands now.
function leaveFlight(f) {
  const T = window.THREE, parent = f.node.parent;
  f.frame = new T.Matrix4();
  if (parent) { parent.updateWorldMatrix(true, false); f.frame.copy(parent.matrixWorld); }
  const p = new T.Vector3(), q = new T.Quaternion(), sc = new T.Vector3();
  f.frame.decompose(p, q, sc);
  f.down = new T.Vector3(0, -1, 0).applyQuaternion(q.invert());
  f.line = new T.Vector3(0, 0, -1).applyQuaternion(f.restQ).multiplyScalar(f.reach);
  if (f.lands) {
    f.lands.updateWorldMatrix(true, false);
    const there = new T.Vector3().setFromMatrixPosition(f.lands.matrixWorld).applyMatrix4(f.frame.clone().invert());
    f.line = there.sub(f.rest).addScaledVector(f.down, -f.drop);
  }
}
// Where a launch is t seconds after it left (MechView3D.flight_at), in that frame: carried along its
// line by its ease, pulled `drop` along `down` by the square of the flight's share, turned `spin`
// degrees about its own x; then held where the flight ended while it hangs, sinking.
function flightAt(f, t) {
  const T = window.THREE;
  const u = Math.min(1, Math.max(0, t / f.seconds));
  const e = f.ease === "out" ? u * (2 - u) : (f.ease === "line" ? u : u * u);
  const position = f.rest.clone().addScaledVector(f.line, e).addScaledVector(f.down, f.drop * u * u);
  if (f.hang > 0 && t > f.seconds) position.addScaledVector(f.down, f.sink * Math.min(1, (t - f.seconds) / f.hang));
  const quaternion = f.restQ.clone();
  if (f.spin) quaternion.multiply(new T.Quaternion().setFromAxisAngle(new T.Vector3(1, 0, 0), f.spin * u * Math.PI / 180));
  return {position, quaternion};
}
// The light a launch burns at t (MechView3D.flight_light): its own the whole way, dying to nothing
// over its last `fade` seconds.
function flightLight(f, t) {
  const left = f.seconds + f.hang - t;
  return f.fade > 0 && left < f.fade ? f.light * Math.min(1, Math.max(0, left / f.fade)) : f.light;
}

// ---------------------------------------------------------------- the stage
// The models' own tiles, nearest sampled on flat facets; the amber role lights, as the game's
// toon pass makes it (MechView3D.toon), in the phone's colours (PHONE_GLOW), each material its
// own so a glow is per instance.
function prepareMaterials(root) {
  const T = window.THREE;
  root.traverse(n => {
    if (!n.isMesh || n.userData.halo) return;
    n.material = [].concat(n.material).map(src => {
      const m = src.clone();
      m.flatShading = true; m.side = T.DoubleSide; m.roughness = 0.85; m.metalness = 0.1;
      if (m.map) { m.map = m.map.clone(); m.map.needsUpdate = true; m.map.magFilter = T.NearestFilter; m.map.minFilter = T.NearestFilter; m.map.wrapS = m.map.wrapT = T.RepeatWrapping; }
      if ((src.name || "").startsWith("amber")) {
        m.emissive = new T.Color(1, 1, 1); m.emissiveMap = m.map; m.emissiveIntensity = GLOW_PAGE; m.userData.lit = true;
        m.onBeforeCompile = sh => { sh.fragmentShader = sh.fragmentShader.replace("#include <emissivemap_fragment>", PHONE_GLOW); };
      }
      return m;
    });
    if (n.material.length === 1) n.material = n.material[0];
  });
}
let THREE_READY = null;
function loadScript(src) {
  return new Promise((ok, bad) => { const s = document.createElement("script"); s.src = src; s.async = false; s.onload = ok; s.onerror = () => bad(new Error("could not load " + src)); document.head.append(s); });
}
function three() {
  if (!THREE_READY) THREE_READY = THREE_URLS.reduce((p, u) => p.then(() => loadScript(u)), Promise.resolve());
  return THREE_READY;
}
const cssVar = (name) => getComputedStyle(document.documentElement).getPropertyValue(name).trim() || "#888";

// A hovercraft's idle (HoverBalance, game/ui/hover_balance.gd: keep the two in step; the
// random numbers differ, the motion does not): its attitude a mass on a spring a little
// under critical damping, pushed toward a lean by slow currents wandering every way and
// knocked now and then by a gust, so it tips, catches itself and settles with a touch of
// overshoot; a heave with a slow swell and a dip at each gust (Ryan, 5 October: a platform
// on the water, trying to stay level). Stepped at a fixed rate.
const HB = {OMEGA: 3.2, ZETA: 0.3, CURRENT: 0.05, GUST: 0.22, GUST_GAP: [1.3, 3.4], HEAVE_OMEGA: 2.6, HEAVE_ZETA: 0.4, SWELL: 0.8, HEAVE_GUST: 3.0, STEP: 1 / 120,
            GUST_TIME: 0.5, QUIET: 0.35, QUIET_RATE: 1.5};   // a gust a push over half a second; quiet in an act
class HoverBalance {
  constructor(seed = 1) {
    this.seed = seed;
    this.pitch = 0; this.roll = 0; this.heave = 0; this.quiet = false;
    this.p = 0; this.r = 0; this.h = 0; this.k = 1; this.push = [0, 0, 0]; this.pushT = HB.GUST_TIME;
    this.rate = [0, 0]; this.heaveRate = 0; this.t = 0; this.acc = 0;
    this.phase = [0, 1, 2, 3, 4].map(() => this.random() * Math.PI * 2);
    this.nextGust = 0.4 + this.random() * (HB.GUST_GAP[1] - 0.4);
  }
  random() { this.seed = (this.seed * 1103515245 + 12345) % 2147483648; return this.seed / 2147483648; }
  current(t) {
    const p = this.phase;
    return [(Math.sin(t * 0.53 + p[0]) * 0.6 + Math.sin(t * 1.27 + p[1]) * 0.4) * HB.CURRENT,
            (Math.sin(t * 0.71 + p[2]) * 0.6 + Math.sin(t * 1.53 + p[3]) * 0.4) * HB.CURRENT];
  }
  step(dt) {
    this.acc += Math.min(dt, 0.25);
    const w = HB.OMEGA, d = 2 * HB.ZETA * HB.OMEGA, hw = HB.HEAVE_OMEGA, hd = 2 * HB.HEAVE_ZETA * HB.HEAVE_OMEGA;
    while (this.acc >= HB.STEP) {
      this.acc -= HB.STEP; this.t += HB.STEP;
      const kWant = this.quiet ? HB.QUIET : 1, kStep = HB.QUIET_RATE * HB.STEP;
      this.k += Math.max(-kStep, Math.min(kStep, kWant - this.k));
      if (this.t >= this.nextGust) {
        if (!this.quiet) {
          const a = this.random() * Math.PI * 2, k = 0.6 + this.random() * 0.4;
          this.push = [Math.cos(a) * HB.GUST * k, Math.sin(a) * HB.GUST * k, -HB.HEAVE_GUST * k]; this.pushT = 0;
        }
        this.nextGust = this.t + HB.GUST_GAP[0] + this.random() * (HB.GUST_GAP[1] - HB.GUST_GAP[0]);
      }
      let shove = [0, 0, 0];
      if (this.pushT < HB.GUST_TIME) {
        const f = Math.sin(Math.PI * this.pushT / HB.GUST_TIME) * Math.PI / (2 * HB.GUST_TIME);
        shove = this.push.map(v => v * f); this.pushT += HB.STEP;
      }
      const c = this.current(this.t);
      this.rate[0] += ((c[0] - this.p) * w * w - this.rate[0] * d + shove[0]) * HB.STEP;
      this.rate[1] += ((c[1] - this.r) * w * w - this.rate[1] * d + shove[1]) * HB.STEP;
      this.p += this.rate[0] * HB.STEP; this.r += this.rate[1] * HB.STEP;
      const swell = Math.sin(this.t * 0.9 + this.phase[4]) * HB.SWELL;
      this.heaveRate += ((swell - this.h) * hw * hw - this.heaveRate * hd + shove[2]) * HB.STEP;
      this.h += this.heaveRate * HB.STEP;
      this.pitch = this.p * this.k; this.roll = this.r * this.k; this.heave = this.h * this.k;
    }
  }
}

class Stage {
  constructor() {
    this.el = document.createElement("div");
    this.el.className = "stage";
    this.canvas = document.createElement("canvas");
    this.canvas.setAttribute("aria-label", "The machine, animated");
    this.note = document.createElement("div");
    this.note.className = "stage-note";
    this.note.textContent = "Loading the 3D view…";
    this.el.append(this.canvas, this.note);
    this.mode = "acts"; this.speedK = 1; this.playing = true;
    this.loop = ""; this.listeners = new Set();
    this.models = {}; this.id = ""; this.rig = null;
    this.route = new Route();
    this.raf = 0; this.last = 0;
  }
  on(fn) { this.listeners.add(fn); }
  emit() { for (const fn of this.listeners) fn(this); }
  async init() {
    if (this.renderer) return;
    await three();
    const T = window.THREE;
    this.renderer = new T.WebGLRenderer({canvas: this.canvas, antialias: true, alpha: false});
    this.renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
    this.renderer.outputEncoding = T.sRGBEncoding;
    this.scene = new T.Scene();
    this.camera = new T.OrthographicCamera(-1, 1, 1, -1, 1, 4000);
    this.controls = new T.OrbitControls(this.camera, this.canvas);
    this.controls.enableDamping = true;
    this.controls.screenSpacePanning = true;
    this.scene.add(new T.HemisphereLight(0xdfe8f2, 0x3a3d42, 0.9));
    const sun = new T.DirectionalLight(0xffffff, 1.25); sun.position.set(-260, 420, 300); this.scene.add(sun);
    this.pivot = new T.Group(); this.scene.add(this.pivot);   // turns to the facing and carries the model
    this.ground = new T.Group(); this.scene.add(this.ground);
    this.trail = null;
    this.paintTheme();
    const mq = window.matchMedia ? window.matchMedia("(prefers-color-scheme: dark)") : null;
    if (mq && mq.addEventListener) mq.addEventListener("change", () => this.paintTheme());
    new MutationObserver(() => this.paintTheme()).observe(document.documentElement, {attributes: true, attributeFilter: ["data-theme"]});
    new ResizeObserver(() => this.resize()).observe(this.el);
    this.note.textContent = "";
  }
  paintTheme() {
    if (!this.scene) return;
    const T = window.THREE;
    this.scene.background = new T.Color(cssVar("--sunk"));
    this.buildGround();
  }
  buildGround() {
    const T = window.THREE;
    while (this.ground.children.length) { const c = this.ground.children.pop(); c.geometry && c.geometry.dispose(); }
    const pts = [], R = this.route.R, STEP = this.route.STEP;
    for (let q = -5; q <= 9; q++) for (let r = -5; r <= 10; r++) {
      const cx = q * R * 1.5, cz = -(r * STEP + (q & 1 ? STEP / 2 : 0)) + STEP * 2;
      for (let i = 0; i < 6; i++) {
        const a = i * 60 * D2R, b = (i + 1) * 60 * D2R;
        pts.push(new T.Vector3(cx + R * Math.cos(a), 0, cz + R * Math.sin(a)), new T.Vector3(cx + R * Math.cos(b), 0, cz + R * Math.sin(b)));
      }
    }
    const grid = new T.LineSegments(new T.BufferGeometry().setFromPoints(pts), new T.LineBasicMaterial({color: new T.Color(cssVar("--ink-3")), transparent: true, opacity: 0.45}));
    this.ground.add(grid);
    const route = this.route.points().map(p => new T.Vector3(p.x, 0.5, p.z));
    const line = new T.Line(new T.BufferGeometry().setFromPoints(route), new T.LineDashedMaterial({color: new T.Color(cssVar("--ink")), dashSize: R * 0.16, gapSize: R * 0.1}));
    line.computeLineDistances();
    this.routeLine = line; this.ground.add(line);
    this.routeLine.visible = this.mode === "route";
    // The hexes sit on the route's points: the loop starts at (0, 0) on a hex centre.
    this.ground.position.set(0, 0, 0);
  }
  resize() {
    if (!this.renderer) return;
    const w = this.el.clientWidth || 300, h = this.el.clientHeight || 300;
    this.renderer.setSize(w, h, false);
    this.aspect = w / h;
    this.frame();
  }
  // An orthographic view on the map's pitch, from the front-left, fitted to the machine or to
  // the whole route. Picking an act leaves the view as it is (Ryan, 6 October, the tenth notes:
  // fitting the view to each act's travel, and turning it back with it, was a nuisance; he
  // zooms out for a flight himself).
  frame(keepDir) {
    if (!this.camera || !this.size) return;
    const STEP = this.route.STEP;
    const up = this.mode === "route" ? 0 : (this.lift || 0), span = up > 0 ? up + (this.top || 0) : 0;   // a flyer standing off the grid: the grid and the machine both in view, the machine as large as ever
    const half = this.mode === "route" ? STEP * 3.1 + this.size * 0.3 : Math.max(this.size * 0.75, span * 0.6);
    const a = this.aspect || 1;
    this.camera.left = -half * a; this.camera.right = half * a; this.camera.top = half; this.camera.bottom = -half;
    this.camera.updateProjectionMatrix();
    if (!keepDir) {
      const target = this.mode === "route" ? new window.THREE.Vector3(STEP * 1.732, 0, -STEP * 2.5) : new window.THREE.Vector3(0, up > 0 ? span * 0.5 : this.size * 0.3, 0);
      const pitch = 42 * D2R, yaw = (this.mode === "route" ? 20 : 35) * D2R;
      this.camera.position.set(target.x - Math.sin(yaw) * Math.cos(pitch) * 1200, target.y + Math.sin(pitch) * 1200, target.z + Math.cos(yaw) * Math.cos(pitch) * 1200);
      this.camera.zoom = 1; this.camera.updateProjectionMatrix();
      this.controls.target.copy(target);
      this.controls.update();
    }
  }
  // A machine by its chassis id, with its rig sidecar; or, with `shape` set, one silhouette
  // class alone in a maker's metal (shapes/<class>_<maker>), which has no rig and only turns.
  async show(id, shape = false) {
    await this.init();
    if (this.id === id && this.rig) return;
    this.id = id;
    this.isShape = shape;
    this.fits = {};
    this.note.textContent = "Loading " + id.replace("shapes/", "").replace(/_/g, " ") + "…";
    const side = shape ? Promise.resolve({}) : fetch("hangar/models/" + id + ".rig.json?v=" + Date.now(), {cache: "no-store"}).then(r => {
      if (!r.ok) throw new Error("hangar/models/" + id + ".rig.json: " + r.status);
      return r.json();
    });
    const [gltf, sidecar] = await Promise.all([this.loadModel(id), side]);
    if (this.id !== id) return;
    const T = window.THREE;
    if (this.seat) this.pivot.remove(this.seat);
    const root = gltf.scene;   // a fresh parse each time, so materials are never shared between visits
    prepareMaterials(root);
    // A part made of light is out at rest, and the bounds never take it in (MechView3D.hide_beams).
    for (const part of sidecar.beams || []) root.traverse(n => { if (n.isMesh && labelled(n.name, part)) n.visible = false; });
    // Hang the model off the pivot centred by its bounds, the ground at its own y = 0 (a class
    // sits on the ground by its lowest point, since it has no ground of its own).
    // The model itself sits where the map seats it (Map3D._machine_model: across by the middle of its
    // bounds, every part's, and halfway there along, so a long reach ahead leans over its hex's front
    // edge), which is the point its rig turns it about; the seat over it moves it to the middle of what
    // it shows for every mode but the route, where the skirmish stands it (placeSeat).
    const box = shownBox(root), c = box.getCenter(new T.Vector3()), s = box.getSize(new T.Vector3());
    const all = new T.Box3().setFromObject(root).getCenter(new T.Vector3());
    if (shape) root.position.set(-c.x, -box.min.y, -c.z);
    else root.position.set(-all.x, 0, -all.z * 0.5);
    this.seatOff = shape ? [0, 0] : [all.x - c.x, all.z * 0.5 - c.z];
    this.seat = new T.Group(); this.seat.add(root);
    this.sizeClass = typeof this.size === "string" ? this.size : (this.sizeClass || "heavy");   // the page sets its class by mass as size; the numbers take the name below
    this.size = Math.max(s.x, s.y, s.z);
    this.widest = Math.max(s.x, s.z);
    const scale = SKIRMISH.fill * (SKIRMISH.sizeFill[this.sizeClass] || 1) / Math.max(0.001, Math.max(this.widest, (box.max.y - Math.min(box.min.y, 0)) * 0.8));
    this.lift = shape ? 0 : (this.flyer ? SKIRMISH.flyer : this.hover ? SKIRMISH.hover : 0) / scale;   // model units off the grid
    this.fieldScale = scale;   // hexes a model unit
    this.top = box.max.y;
    this.landT = -1; this.landK = 0; this.swayK = 1; this.landAt = -1;
    this.modelRoot = root;
    this.pivot.add(this.seat);
    this.placeSeat();
    this.rig = new Rig(root, sidecar, 7);
    this.burns = []; this.flares = []; this.shot = 0; this.aimSide = 1;
    // What a fixed weapon fires out of the machine (MechView3D.launches_of: the Lammergeier's drones,
    // the Swallowtail's flares, the Musk Ox's rockets, shell and casing), hidden until it flies.
    this.launches = {}; this.flights = [];
    for (const [cid, rows] of Object.entries(sidecar.launches || {})) {
      this.launches[cid] = [];
      for (const l of rows || []) {
        const node = root.getObjectByName(l.node);
        if (!node) continue;
        node.visible = false;
        const row = flightRow(node, l);
        if (l.lands) row.lands = root.getObjectByName(l.lands) || null;
        this.launches[cid].push(row);
      }
    }
    if (!shape) this.wearBurns(sidecar, id);
    this.gaitName = "";
    this.rig.debug = this.loop || "1";
    this.side = sidecar;
    if (shape && this.mode !== "acts") this.mode = "acts";
    this.route = new Route(this.widest / (2 * fitFor(this.sizeClass)));
    this.buildGround();
    this.pivot.position.set(0, 0, 0); this.pivot.rotation.set(0, this.route.facing, 0);
    this.balance = this.hover ? new HoverBalance(3) : null;
    this.note.textContent = "";
    this.frame();
    this.emit();
    this.start();
  }
  // How a class sits at a mount (MechView3D.fit_of): the variant and the scale on the pin's own
  // the sidecar's `fits` declare for it there, else the class itself at the pin's scale.
  fitOf(n, shape) {
    const how = ((((this.side || {}).fits || {})["hp_" + n]) || {})[shape] || {};
    return {shape: how.shape || shape, scale: Number(how.scale) || 1, sink: Number(how.sink) || 0};   // sink: back along the pin's line, its +z in the glTF (MechView3D.sink_offset)
  }
  // Fit a mount as the game does (MechView3D.wear): the stock part under hp_<n> hides and a
  // silhouette class in a maker's metal hangs under the pin, in the variant and at the scale the
  // mount declares for it, wearing the pin's frame, so it swings and recoils with whatever joint
  // carries the pin. `shape` "" bares the mount; null puts the stock part back. A hidden mount
  // (the sidecar's hidden_pins: the Cottonmouth's guns inside its drum) wears nothing, as in the game.
  async fit(n, shape, maker) {
    const rig = this.rig, pin = rig && rig.hardpoints[n];
    if (!pin) return;
    const id = this.id;
    let part = null;
    if (shape && !this.hidden(n)) {
      const how = this.fitOf(n, shape);
      const gltf = await this.loadModel("shapes/" + how.shape + "_" + maker);
      if (this.id !== id) return;
      part = gltf.scene;
      part.scale.setScalar(how.scale);
      part.position.set(0, 0, how.sink);
      prepareMaterials(part);
      part.userData.mounted = true;
    }
    for (const c of pin.children.slice()) {
      if (c.userData.mounted) pin.remove(c);
      else c.visible = shape === null;
    }
    if (part) pin.add(part);
    for (const f of this.flares.filter(f => f.pin === n)) pin.remove(f.mesh);
    this.flares = this.flares.filter(f => f.pin !== n);
    if (shape === null) {   // the stock part back: its class's flares (a stock gun is its class, 11 November)
      const side = this.side || {}, cls = (side.stock_shapes || {})["hp_" + n];
      this.hangFlares(n, cls, (side.pins || {})["hp_" + n]);
    }
    else if (shape) this.hangFlares(n, shape, "");
    rig.glowCache = {};   // a fitted part's lights now answer the mount's glow
    if (shape === null) delete this.fits[n]; else this.fits[n] = shape ? shape + ":" + maker : "bare";
    this.emit();
  }
  resetFits() { for (const n of Object.keys(this.fits)) this.fit(Number(n), null); }
  // A mount the model hides (the sidecar's hidden_pins: the Cottonmouth's guns inside its drum)
  // wears nothing and flares nothing, so no part or effect shows through what hides it.
  hidden(n) { return typeof n === "number" && (((this.side || {}).hidden_pins) || []).includes("hp_" + n); }
  // A blow on the hull (MechView3D.hit): the machine shoved back from it and its hull laid over in
  // heat's red-orange for a beat, the armour's block at half; each press the next of a hull hit from
  // the left and a block from the right. The page tints each material toward heat's colour where the
  // game lays an overlay over it.
  hit() {
    const rig = this.rig;
    if (!rig || rig.dead) return;
    const kinds = [["hull", -1], ["block", 1]], [kind, side] = kinds[(this.hits = (this.hits || 0) + 1) % 2];
    this.hitK = kind === "block" ? 0.5 : 1;
    rig.jolt({x: -side * 0.5, y: 0, z: 1}, this.hitK);
    if (!(this.hitT >= 0)) {
      const T = window.THREE;
      this.hitMats = [];
      rig.model.traverse(n => { if (n.isMesh && !n.userData.halo) for (const m of [].concat(n.material)) if (m.color && !this.hitMats.some(h => h[0] === m)) this.hitMats.push([m, m.color.clone(), m.emissive ? m.emissive.clone() : null]); });
      this.heat = new T.Color(HIT.colour[0], HIT.colour[1], HIT.colour[2]);
    }
    this.hitT = 0;
  }
  // Each launch in the air flies its flight (MechView3D._fly, flightAt), lit as it leaves, its light
  // dying over its fade, and is hidden at home once its time is up.
  fly(dt) {
    const T = window.THREE;
    for (const f of this.flights) {
      const was = f.t; f.t += dt;
      if (f.t < 0) continue;
      if (f.t >= f.seconds + f.hang) { f.node.visible = false; f.node.position.copy(f.rest); f.node.quaternion.copy(f.restQ); f.node.scale.set(1, 1, 1); f.done = true; this.burn(f.node, 1); continue; }
      if (was < 0) { leaveFlight(f); f.node.visible = true; this.burn(f.node, f.light); }
      else if (f.fade > 0) this.burn(f.node, flightLight(f, f.t));
      // The world's once it leaves (MechView3D._fly): placed in its parent's frame as that stood then.
      const at = flightAt(f, f.t), parent = f.node.parent;
      const world = f.frame.clone().multiply(new T.Matrix4().compose(at.position, at.quaternion, new T.Vector3(1, 1, 1)));
      if (parent) { parent.updateWorldMatrix(true, false); world.premultiply(parent.matrixWorld.clone().invert()); }
      world.decompose(f.node.position, f.node.quaternion, f.node.scale);
    }
    this.flights = this.flights.filter(f => !f.done);
  }
  burn(node, k) {   // MechView3D._burn: every lit part under a launch at k rests over its own
    if (!this.rig) return;
    node.traverse(n => { if (n.isMesh && !n.userData.halo) for (const m of [].concat(n.material)) if (m.userData.lit) this.rig.lightTo(m, restOf(m), k); });
  }
  stepHit(dt) {
    this.hitT += dt;
    const k = HIT.peak * this.hitK * hitK(this.hitT), done = this.hitT >= HIT.up + HIT.hold + HIT.down;
    for (const [m, c, e] of this.hitMats || []) {
      m.color.copy(c).lerp(this.heat, done ? 0 : k);
      if (e && !m.userData.lit) m.emissive.copy(e).lerp(this.heat, done ? 0 : k * 0.6);
    }
    if (done) { this.hitT = -1; this.hitMats = []; }
  }
  // The machine lost (MechView3D.lose): its lit parts gutter out; again lights it.
  lose() {
    const rig = this.rig;
    if (!rig) return;
    if (rig.dead) { rig.revive(); this.landT = -1; this.landK = 0; this.swayK = 1; this.landAt = -1; }
    else {
      rig.airborne = !!(this.hover || this.flyer); rig.kill(); this.landT = 0; this.landK = 0;
      this.landAt = rig.deathLandsAt(); this.landGap = this.landAt > 0 ? rig.floorGap() : 0;   // its own death falls from where its lowest point stood (MechView3D.lose)
      const drop = (this.mode === "route" ? 0 : (this.lift || 0)) + this.landGap;   // model units; a hover's short fall drops late (MechView3D.DROP_FULL)
      this.landDrop = this.landAt * clamp(Math.sqrt(Math.max(0, drop * (this.fieldScale || 1)) / SKIRMISH.dropFull), 0.2, 1);
    }
    this.emit();
  }
  // The glTF as JSON with its binary embedded: an artifact does not serve .glb (tools/hangar_data.py).
  // The page fetches it itself, as it fetches the content files, and three.js only parses it.
  // Its textures sit in the embedded binary, and r128 decodes those by fetch() on a blob:
  // address wherever createImageBitmap exists (Chrome, Safari); the artifact viewer's content
  // policy refuses that fetch ("Failed to fetch", 3 October). The plugin hands the parser an
  // image-element loader instead, which the policy allows for blob: images.
  async loadModel(id) {
    const r = await fetch("hangar/models/" + id + ".model.json?v=" + Date.now(), {cache: "no-store"});   // past any cache between, as the page's fetchJson
    if (!r.ok) throw new Error("hangar/models/" + id + ".model.json: " + r.status);
    const text = await r.text();
    const T = window.THREE;
    const loader = new T.GLTFLoader();
    loader.register(parser => { parser.textureLoader = new T.TextureLoader(parser.options.manager); return {name: "riftgate_image_element_textures"}; });
    return new Promise((ok, bad) => loader.parse(text, "", ok, bad));
  }
  // Where the model stands on its pivot: on the map's seat along the route, which the map draws, and
  // on the middle of what it shows everywhere else, as the skirmish stands it.
  placeSeat() {
    if (!this.seat) return;
    const route = this.mode === "route", off = this.seatOff || [0, 0];
    this.seat.position.set(route ? 0 : off[0], 0, route ? 0 : off[1]);
  }
  setMode(mode) {
    if (this.isShape) mode = "acts";
    this.mode = mode;
    this.placeSeat();
    if (this.rig) { this.rig.endAct(true); this.rig.settle(); this.rig.strikes = []; this.rig.drive(0, 0, 0, 10); this.rig.pose(); }
    this.route.reset();
    if (this.pivot) { this.pivot.position.set(0, 0, 0); this.pivot.rotation.set(0, this.route.facing, 0); }
    if (this.routeLine) this.routeLine.visible = mode === "route";
    this.frame();
    this.emit();
  }
  // Walk by one of the sidecar's gait options, or by its own gait ("").
  setGait(name) {
    if (!this.rig) return;
    this.gaitName = name && this.rig.gaitOptions[name] ? name : "";
    this.rig.useGait(this.gaitName ? this.rig.gaitOptions[this.gaitName] : (this.side.gait || {}));
    this.emit();
  }
  // Hold what a status holds or let it go, as the machine carrying it would in the game
  // (MechView3D.hold_statuses): its form, its spin.
  holdStatus(name, on) {
    if (!this.rig) return;
    if (this.rig.forms[name]) this.setForm(name, on);
    if (this.rig.heldSpins[name]) { this.rig.holdSpin(name, on); this.emit(); }
  }
  // Hold one of the sidecar's forms or let it go, as the status of its name would in the game.
  setForm(name, on) {
    if (!this.rig) return;
    this.rig.setForm(name, on);
    this.emit();
    // and again once it has turned, so the panel shows the acts it plays now
    const f = this.rig.forms[name], rig = this.rig;
    if (f) setTimeout(() => { if (this.rig === rig) this.emit(); }, (f.duration / Math.max(0.05, this.speedK || 1) + 0.1) * 1000);
  }
  setLoop(name) {
    this.loop = name;
    if (!this.rig) return;
    this.rig.debug = name || "1";
    if (name) this.rig.play(name); else this.rig.endAct();
    this.emit();
  }
  start() {
    if (this.raf) return;
    this.last = performance.now();
    const step = (now) => {
      this.raf = 0;
      if (!this.el.isConnected) return;   // the tab closed: stop until it shows again
      const dt = Math.min(0.05, (now - this.last) / 1000); this.last = now;
      if (this.playing && this.rig) this.advance(dt * this.speedK);
      else if (this.rig) this.rig.tickStrikes(dt * this.speedK);
      if (this.hitT >= 0) this.stepHit(dt * this.speedK);
      this.stand(dt * this.speedK);
      if (this.flights && this.flights.length) this.fly(dt * this.speedK);
      this.controls.update();
      this.draw();
      this.raf = requestAnimationFrame(step);
    };
    this.raf = requestAnimationFrame(step);
  }
  draw() { this.renderer.render(this.scene, this.camera); }   // the mount looks' page draws its own (tools/pages/mount_looks_page.py)
  advance(dt) {
    const rig = this.rig;
    if (this.isShape) { this.pivot.rotation.y += 0.5 * dt; return; }   // a class alone turns on its stand
    rig.topSpeed = this.topSpeed();   // MechRig.top_speed: a gait's start crossfades by the share of it
    if (this.mode === "acts") rig.tick(dt, true);
    else if (this.mode === "walk") { rig.tick(dt, false); rig.drive(this.topSpeed(), 0, 0, dt); }
    else {
      rig.tick(dt, false);
      const d = this.route.advance(dt, this.topSpeed(), rig.move, rig.readsAhead());
      rig.drive(d.speed, d.aim, d.turn, dt, d.left ?? Infinity, d.ahead || []);
      const p = this.route.where();
      this.pivot.position.set(p.x, 0, p.z);
      this.pivot.rotation.set(0, this.route.facing, 0);
    }
    if (this.balance) {   // a hovercraft balancing on its cushion, as the map and the skirmish draw it
      this.balance.quiet = !!rig.current;
      this.balance.step(dt);
    }
    if (rig.current) this.emitTick();
  }
  // Where the machine stands, playing or paused: a flyer or a hover off the grid by the skirmish's lift
  // (none on the route, which the map draws), a hover's balance on top. Lost with a death of its own,
  // it falls with its pose from where its lowest point stood, meeting the grid at speed as the pose
  // lands, its drift gone by then; a slump's lift and drift ease out together after its lights have
  // begun to go, until what hangs lowest rests on the grid (MechView3D.lose: MechRig.collapse_floor).
  stand(dt) {
    if (!this.rig || this.isShape) return;
    const own = (this.landAt ?? -1) > 0 && this.rig.dead;
    if (this.landT >= 0) {
      this.landT += dt;
      const g = own ? clamp(this.landT / this.landAt, 0, 1) : clamp((this.landT - COLLAPSE.at) / COLLAPSE.land, 0, 1);
      this.landK = own ? fallK((this.landT - this.landAt + this.landDrop) / this.landDrop) : g * g * (3 - 2 * g); this.swayK = 1 - g * g * (3 - 2 * g);
      if (g >= 1) this.landT = -1;
    }
    const k = this.swayK ?? 1, route = this.mode === "route", lift = route ? 0 : (this.lift || 0);
    const land = this.rig.airborne && !route ? -this.rig.collapseFloor : lift;
    let y = own ? Math.max(0, lift + (this.landGap || 0)) * (1 - (this.landK || 0)) : lift + (land - lift) * (this.landK || 0);   // never rising as it dies (MechView3D.lose)
    if (this.balance) {
      this.pivot.rotation.order = "YXZ";
      this.pivot.rotation.x = this.balance.pitch * k;
      this.pivot.rotation.z = this.balance.roll * k;
      y += this.balance.heave * k;
    }
    this.pivot.position.y = y;
  }
  // The machine's full speed on the map in its own model units a second (MechRig.map_speed):
  // the route's step, which the map fits to it, at the map's time for its move.
  topSpeed() { return this.route.STEP / mechSecondsPerHex(this.movespeed || 5); }
  emitTick() { const now = performance.now(); if (!this.lastTick || now - this.lastTick > 90) { this.lastTick = now; this.emit(); } }
  // A blow (MechView3D.strike): Fire fires the machine's weapons one press at a time, mount by
  // mount and then each fixed weapon with its own act, each turning onto a target first where it
  // can (a turret, a waist, a hover's pivot; here a bearing to one side and then the other) and
  // only it moving and flaring, a gun kicking and a melee piece that lunges jabbing (MuzzleFlare.lunges),
  // as the game does. A burn weapon's fire flares with its mount. (Melee, the old swing every
  // machine made before its weapons fired, is gone: no weapon strikes that way now.)
  strike(ranged = true) {
    if (!this.rig) return;
    const rig = this.rig, mounts = [...new Set(this.flares.map(f => f.pin).filter(p => typeof p === "number"))].sort((a, b) => a - b);
    const marked = Object.keys((this.side || {}).fx || {}).map(c => "fx:" + c);   // fixed weapons with a business end marked: they kick their joint and flare (MechView3D.strike)
    const fixed = Object.keys(rig.fires || {}), shots = [...mounts, ...marked, ...fixed, ...(rig.hiddenFire ? ["@hidden"] : [])];
    if (!ranged || !shots.length) {
      rig.strike(ranged);
      for (const part of this.burns || []) if (part.visible !== false && part.parent && part.parent.visible !== false) rig.flashUnder(part);
      return;
    }
    const next = shots[this.shot++ % shots.length];
    if (next === "@hidden") {   // the hidden mounts' slice (MechView3D.strike): the Cottonmouth's drum turns two chambers on and flashes its top chamber, no kick or flare at a mount
      let lead = 0;
      if (this.hover || this.flyer || rig.pivots) { this.aimSide = -this.aimSide; rig.aim("@body", 22 * this.aimSide, Math.max(0.8, rig.hiddenSpan() + AIM_HOLD)); lead = AIM_UP; }
      if (!rig.fireHidden(lead)) rig.strike(true, [], null, lead);
      return;
    }
    if (typeof next === "string" && next.startsWith("fx:")) {   // a fixed weapon with its business end marked: its aim joint or the waist or the pivot turns, its own joint kicks, it flares
      const cid = next.slice(3), node = rig.model.getObjectByName("fx_" + cid);
      let joint = rig.joints[rig.aims[cid]] ? rig.aims[cid] : (rig.joints.waist && rig.meta.waist.axis === "yaw" ? "waist" : ((this.hover || this.flyer || rig.pivots) ? "@body" : ""));
      let lead = 0;
      if (joint) { this.aimSide = -this.aimSide; rig.aim(joint, 22 * this.aimSide, 0.8); lead = AIM_UP; }
      const owner = node ? rig.jointOf(node) : "";
      rig.strike(true, owner ? [owner] : [], null, lead);
      for (const f of this.flares) if (f.pin === next) rig.fireFlare(f.mesh, f.look, lead + f.delay);
      return;
    }
    if (typeof next === "string") {   // a fixed weapon: the waist or a hover's pivot turns, then its own act fires (MechView3D.strike)
      let joint = rig.joints[rig.aims[next]] ? rig.aims[next] : (rig.joints.waist && rig.meta.waist.axis === "yaw" ? "waist" : ((this.hover || this.flyer || rig.pivots) ? "@body" : ""));
      let lead = 0;
      // held through its slice and a beat past it, as the game holds it (SkirmishScreen._aim_before)
      if (joint) { this.aimSide = -this.aimSide; rig.aim(joint, 22 * this.aimSide, Math.max(0.8, rig.fireSpan(next) + AIM_HOLD)); lead = AIM_UP; }
      if (!rig.fireAct(next, lead)) rig.strike(true, [], null, lead);
      for (const l of this.launches[next] || []) this.flights.push({...l, t: -l.delay - lead});   // and what it fires out flies (MechView3D.launch)
      return;
    }
    const n = next, pin = rig.hardpoints[n];
    let lead = 0, joint = rig.aimJointOver(pin);
    if (!joint && (this.hover || this.flyer || rig.pivots)) joint = "@body";   // a hover's, a flyer's, a tank's or a castered chassis's pivot (MechView3D.aim_joint_for)
    if (joint) { this.aimSide = -this.aimSide; rig.aim(joint, 22 * this.aimSide, 0.6); lead = AIM_UP; }
    const owner = rig.jointOf(pin), T = window.THREE;
    let recoil = null;
    if (!owner) {   // a gun on the body kicks the whole machine back along its line
      const q = new T.Quaternion(), qb = new T.Quaternion();
      pin.getWorldQuaternion(q); rig.body.getWorldQuaternion(qb);
      const fwd = new T.Vector3(0, 0, -1).applyQuaternion(q).applyQuaternion(qb.invert()).normalize();
      const back = fwd.multiplyScalar(-RECOIL_BODY).applyQuaternion(rig.body.quaternion).multiply(rig.body.scale);
      recoil = {x: back.x, y: back.y, z: back.z};
    }
    const jab = this.flares.some(f => f.pin === n && f.lunges);   // a melee piece fitted to a mount jabs, as the game strikes it
    rig.strike(!jab, owner ? [owner] : [], jab ? null : recoil, lead);
    for (const f of this.flares) if (f.pin === n) rig.fireFlare(f.mesh, f.look, lead + f.delay);
    for (const part of this.burns || []) if (part.parent === pin && part.visible !== false) rig.flashUnder(part);
  }
  // A weapon's muzzle flares on its mount (MechView3D.wear_flares): at its class's places (the
  // mount's variant's, at its scale there), in the look its tags give it (a fitted class alone,
  // its class's). A component that is no weapon takes none.
  async hangFlares(n, shape, cid, own = null) {   // `own`: a hand-built gun's places from its sidecar, in place of a class's; `n` "fx:<component>" a fixed weapon's marked business end
    const rig = this.rig, pin = rig && (typeof n === "string" && n.startsWith("fx:") ? rig.model.getObjectByName("fx_" + n.slice(3)) : rig.hardpoints[n]);
    if (!pin || (!shape && !own) || this.hidden(n)) return;
    if (!this.muzzles) this.muzzles = fetch("hangar/models/shapes/muzzles.json?v=" + Date.now(), {cache: "no-store"}).then(r => r.json()).catch(() => ({}));
    if (!this.kitOf) this.kitOf = fetch("content/components.json?v=" + Date.now(), {cache: "no-store"}).then(r => r.json()).then(j => {
      const out = {};
      for (const c of j.entries || []) out[c.id] = c;
      return out;
    }).catch(() => ({}));
    const [places, kit] = await Promise.all([this.muzzles, this.kitOf]);
    if (this.rig !== rig) return;
    const c = cid ? kit[cid] : null;
    if (c && (c.face || {}).kind !== "attack") return;
    const looks = flareLooks(c ? c.tags : [], shape), T = window.THREE, how = this.fitOf(n, shape);
    const worn = own || (places[how.shape] || []).map(([p, size]) => [[p[0] * how.scale, p[1] * how.scale, p[2] * how.scale + how.sink], size * how.scale]);
    for (const [at, size] of worn) looks.forEach((look, k) => {
      const b = FLARES.beats[look], w = size * b.scale * Math.pow(FLARES.layerScale, k), col = FLARES.colours[look];
      const mat = new T.ShaderMaterial({uniforms: {colour: {value: new T.Vector3(col[0], col[1], col[2])}, strength: {value: 0}, rays: {value: b.rays}, spin: {value: 0}, ahead: {value: 4}, core: {value: FLARES.cores[look]}},
        vertexShader: FLARE_VERT, fragmentShader: FLARE_FRAG, transparent: true, depthWrite: false, side: T.DoubleSide});   // laid over, as the game lays it (flare.gdshader)
      const mesh = new T.Mesh(new T.PlaneGeometry(w, w), mat);
      mesh.position.set(at[0], at[1], at[2]); mesh.visible = false; mesh.userData.halo = true; mesh.renderOrder = 2 + k; mesh.frustumCulled = false;
      pin.add(mesh);
      this.flares.push({pin: n, mesh, look, delay: FLARES.layerDelay * k, lunges: lunges(c ? c.tags : [], shape)});
    });
  }
  // A burn weapon's fire over its class on each stock mount whose component burns (MechView3D.burn_rows):
  // the sidecar names each stock class (`stock_shapes`) and what each pin carries (`pins`); content
  // says what burns (its entry's keywords hold "burn"). It flares on a strike, here on either button.
  async wearBurns(side, id) {
    const shapes = side.stock_shapes || {}, pins = side.pins || {};
    // A fixed weapon's business end (MechView3D.wear_fx_flares): its flares at the fx_ node riding its joint.
    for (const [cid, size] of Object.entries(side.fx || {})) this.hangFlares("fx:" + cid, "", cid, [[[0, 0, 0], size]]);
    if (!Object.keys(shapes).length) return;
    for (const [pin, shape] of Object.entries(shapes)) this.hangFlares(Number(pin.slice(3)), shape, pins[pin] || "");
    if (!this.burnsOf) this.burnsOf = fetch("content/components.json?v=" + Date.now(), {cache: "no-store"}).then(r => r.json()).then(j => {
      const out = new Set();
      for (const c of j.entries || []) if (((c.face || {}).keywords || []).includes("burn")) out.add(c.id);
      return out;
    }).catch(() => new Set());
    const rig = this.rig, burning = await this.burnsOf;
    for (const [pin, shape] of Object.entries(shapes)) {
      const cid = pins[pin], n = Number(pin.slice(3));
      if (!cid || !burning.has(cid) || this.rig !== rig || this.hidden(n)) continue;
      let gltf;
      const how = this.fitOf(n, shape);
      try { gltf = await this.loadModel("shapes/burn_" + how.shape); } catch (e) { continue; }
      const node = rig && rig.hardpoints[n];
      if (this.rig !== rig || !node) return;   // a later visit replaced this rig
      const part = gltf.scene;
      part.scale.setScalar(how.scale);
      part.position.set(0, 0, how.sink);
      prepareMaterials(part);
      part.userData.burn = cid;
      node.add(part);
      rig.wearHalo(part);
      this.burns.push(part);
    }
  }
  seek(t) { if (this.rig && this.rig.current) { this.rig.seek(t); this.renderer && this.draw(); this.emit(); } }
}

window.HangarMotion = {Rig, Route, Stage, MovePath, HoverBalance, curve, cycleCurve, curveAt, sample, sampleCycle, clampDegrees, labelled, MOVE_REF_SPEED};
})();
