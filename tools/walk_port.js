#!/usr/bin/env node
/* The hangar's port of the rig (tools/hangar_motion.js) walked by the game's own drive, and where the two part.

   tools/walk_floor.gd --log writes build/walk/<id>.json: a walker's Route as the game's rig walked it (MechRig),
   every frame's drive and where it left every joint, its body and each sole. This drives the port's Rig by the
   same numbers, on the same glTF and sidecar seated the same, a frame at a time, and reads the same things: each
   joint's turn and place, the body's, each sole's middle and what the planting has the foot at. It plays the
   port's own Route beside the log's drive too, so the Route the tool walks is the one the page shows. A line a
   walker, and a non-zero exit when one parts by more than the tolerances below or has no log.

     perl -e 'alarm 900; exec @ARGV' godot --headless --path . -s tools/walk_floor.gd -- --log
     node tools/walk_port.js [ids...] [--list N]

   With no ids, every log in build/walk. --list N names the first N frames a walker parts on. Needs node, and
   three at the page's own version (read from the port's URLs): fetched once with npm into build/walk (git
   ignores it), or THREE_DIR names a copy. It runs with no browser: three's UMD build and its legacy GLTFLoader
   load in plain node, and a model's pictures, nothing to its motion, are never decoded. */
"use strict";
const fs = require("fs"), path = require("path"), { spawnSync } = require("child_process");
const ROOT = path.resolve(__dirname, ".."), WALK = path.join(ROOT, "build", "walk");
// How far the port may stand from the rig. The two are worked in different arithmetic (the rig's vectors and frames
// are single precision, the port's double) and a log is rounded to a hundred-thousandth, so they never agree to the
// last place. Beside each bound is the most the nine walkers read when it was set (16 December); a difference in the
// port's working reads in whole degrees and units (a pose it lacked read 25 to 30 degrees on fourteen joints).
const TURN_MOST = 0.25;    // degrees, a joint's turn or the body's (0.07)
const PLACE_MOST = 0.02;   // model units, a joint's place or the body's (0.0002)
const SOLE_MOST = 0.2;     // model units, a sole's middle (0.05, through the stride after a foot let go a frame apart)
const STATE_RUN = 2;       // frames running a foot may be at another state: a limit one rig crosses a frame before the other
// The port's Route against the log's. The game lays a move's path in single precision, so a corner's pace and a
// path's length part by a few parts in ten thousand, and the two come back together where the move ends.
const ROUTE_SPEED = 0.002;   // of its top speed (0.0006)
const ROUTE_PLACE = 0.0025;  // of its size: its place, the way left and each moment of the way ahead (0.0007)
const ROUTE_ANGLE = 0.005;   // radians: its aim, its facing and the way ahead's turn (0.0007)
const ROUTE_TURN = 0.02;     // radians a second (0.004)

function threeDir() {
  const version = (fs.readFileSync(path.join(ROOT, "tools", "hangar_motion.js"), "utf8").match(/three@(\d+\.\d+\.\d+)/) || [])[1];
  if (!version) throw new Error("tools/hangar_motion.js names no version of three");
  const given = process.env.THREE_DIR, dir = given || path.join(WALK, "node_modules", "three");
  const there = () => fs.existsSync(path.join(dir, "build", "three.js")) && JSON.parse(fs.readFileSync(path.join(dir, "package.json"), "utf8")).version === version;
  if (!there() && !given) {
    console.error(`fetching three@${version} into build/walk (once)`);
    fs.mkdirSync(WALK, {recursive: true});
    spawnSync("npm", ["install", "--prefix", WALK, "--no-save", "--no-audit", "--no-fund", `three@${version}`], {stdio: ["ignore", "ignore", "inherit"], shell: process.platform === "win32"});
  }
  if (!there()) {
    console.error(`three@${version} is not at ${dir}: run npm install --prefix build/walk --no-save three@${version}, or set THREE_DIR to a copy`);
    process.exit(2);
  }
  return dir;
}

function loadPort() {
  const dir = threeDir();
  global.window = global; global.self = global;
  const THREE = require(path.join(dir, "build", "three.js"));
  global.THREE = THREE;
  require(path.join(dir, "examples", "js", "loaders", "GLTFLoader.js"));
  // A model's pictures are nothing to its motion: every texture is an empty one (node has nothing to decode one with).
  THREE.TextureLoader.prototype.load = function (url, onLoad) { const t = new THREE.Texture(); if (onLoad) setTimeout(() => onLoad(t), 0); return t; };
  if (THREE.ImageBitmapLoader) THREE.ImageBitmapLoader.prototype.load = function (url, onLoad) { if (onLoad) setTimeout(() => onLoad({width: 1, height: 1}), 0); };
  require(path.join(ROOT, "tools", "hangar_motion.js"));
  return THREE;
}

// The largest of a kind seen, with what and when: [how much, what, the frame].
const most = (worst, by, what, frame) => { if (by > worst[0]) { worst[0] = by; worst[1] = what; worst[2] = frame; } };
const wrapPi = (a) => a - 2 * Math.PI * Math.round(a / (2 * Math.PI));
// The degrees between two turns, as quaternions (four numbers of `b` from `at`): exact for a small one, where an arc cosine is not.
function turnApart(q, b, at) {
  const sign = q.x * b[at] + q.y * b[at + 1] + q.z * b[at + 2] + q.w * b[at + 3] < 0 ? -1 : 1;
  const d = Math.hypot(q.x - sign * b[at], q.y - sign * b[at + 1], q.z - sign * b[at + 2], q.w - sign * b[at + 3]);
  return 4 * Math.asin(Math.min(1, d / 2)) * 180 / Math.PI;
}
const has = (v) => v !== undefined && v !== null;

async function walk(THREE, id, listed) {
  const { Rig, Route, labelled } = window.HangarMotion;
  const log = JSON.parse(fs.readFileSync(path.join(WALK, id + ".json"), "utf8"));
  const sidecar = JSON.parse(fs.readFileSync(path.join(ROOT, "art", "models", id + ".rig.json"), "utf8"));
  const glb = fs.readFileSync(path.join(ROOT, "art", "models", id + ".glb"));
  const gltf = await new Promise((ok, bad) => new THREE.GLTFLoader().parse(glb.buffer.slice(glb.byteOffset, glb.byteOffset + glb.byteLength), "", ok, bad));
  const scene = new THREE.Scene(), pivot = new THREE.Group(), root = gltf.scene;
  // As the page stands a model: its parts of light out, seated on its pivot (here where the log's was), then its rig made.
  for (const part of sidecar.beams || []) root.traverse(n => { if (n.isMesh && labelled(n.name, part)) n.visible = false; });
  root.position.set(log.seat[1], 0, log.seat[2]);
  scene.add(pivot); pivot.add(root);
  root.updateMatrixWorld(true);
  const box = new THREE.Box3(), part = new THREE.Box3();   // its shown parts' box, as the page measures it for its pace
  root.traverseVisible(n => {
    if (!n.geometry) return;
    if (!n.geometry.boundingBox) n.geometry.computeBoundingBox();
    box.union(part.copy(n.geometry.boundingBox).applyMatrix4(n.matrixWorld));
  });
  const size = box.getSize(new THREE.Vector3());
  const rig = new Rig(root, sidecar, 7);
  rig.topSpeed = log.top;
  const own = rig.wholePlan("main"), plan = own.length ? own : rig.wholePlan(rig.spotKey());
  const route = new Route(log.step / Math.sqrt(3));
  const turn = [0, "", -1], place = [0, "", -1], sole = [0, "", -1], parted = [];
  const way = {speed: [0, "", -1], place: [0, "", -1], angle: [0, "", -1], turn: [0, "", -1]};   // each as a share of its bound's unit
  const bound = {speed: ROUTE_SPEED, place: ROUTE_PLACE, angle: ROUTE_ANGLE, turn: ROUTE_TURN}, unit = {speed: log.top, place: log.size, angle: 1, turn: 1};
  const apart = plan.map(() => 0);   // the frames running each foot's state has been another
  let states = 0, longest = 0, wrong = "";
  if (plan.map(p => p.foot).join() !== log.limbs.join()) wrong = `its limbs are ${plan.map(p => p.foot).join()} where the rig's are ${log.limbs.join()}`;
  const missing = log.joints.filter(jn => !rig.joints[jn]);
  if (missing.length) wrong = `it has no ${missing.join(", ")}`;
  for (let f = 0; f < log.drive.length && !wrong; f++) {
    const d = log.drive[f], notes = [];
    // The port's own Route beside the drive the game's made.
    const o = route.advance(1 / 60, log.top, rig.move, rig.readsAhead()), here = route.where(), flat = [];
    for (const a of o.ahead || []) flat.push(a[0], a[1], a[2]);
    const told = [["speed", "speed", o.speed - d[0]], ["angle", "aim", wrapPi(o.aim - d[1])], ["turn", "turn", o.turn - d[2]],
      ["place", "way left", (has(o.left) && o.left !== Infinity ? o.left : -1) - d[3]], ["place", "place", Math.hypot(here.x - d[4], here.z - d[5])], ["angle", "facing", wrapPi(route.facing - d[6])]];
    if (flat.length !== d[7].length) notes.push(`its Route sees ${flat.length / 3} moments ahead where the rig's sees ${d[7].length / 3}`);
    else for (let k = 0; k + 2 < flat.length; k += 3) told.push(["place", "way ahead", Math.hypot(flat[k] - d[7][k], flat[k + 1] - d[7][k + 1])], ["angle", "way ahead's turn", wrapPi(flat[k + 2] - d[7][k + 2])]);
    for (const [kind, what, by] of told) {
      const share = Math.abs(by) / unit[kind];
      most(way[kind], share, what, f);
      if (share > bound[kind]) notes.push(`its Route's ${what} by ${Math.abs(by).toFixed(5)}`);
    }
    // The rig's own drive, to the port's rig: the way ahead in single precision, as the rig's vectors hold it.
    const ahead = [];
    for (let k = 0; k + 2 < d[7].length; k += 3) ahead.push([Math.fround(d[7][k]), Math.fround(d[7][k + 1]), Math.fround(d[7][k + 2])]);
    rig.drive(d[0], d[1], d[2], 1 / 60, d[3] < 0 ? Infinity : d[3], ahead);
    rig.squareFrames();   // the frames as posed (a squaring poses again after it last read them)
    const pose = log.pose[f];
    const read = (node, name, at) => {
      const t = turnApart(node.quaternion, pose, at), p = Math.hypot(node.position.x - pose[at + 4], node.position.y - pose[at + 5], node.position.z - pose[at + 6]);
      most(turn, t, name, f); most(place, p, name, f);
      if (t > TURN_MOST) notes.push(`${name} turned ${t.toFixed(3)} degrees apart`);
      if (p > PLACE_MOST) notes.push(`${name} ${p.toFixed(4)} apart`);
    };
    log.joints.forEach((jn, k) => read(rig.joints[jn], jn, 7 * k));
    read(rig.body, "its body", 7 * log.joints.length);
    const feet = log.feet[f], of = (rig.plants || {}).of || [], limbs = (rig.plants || {}).limbs || [];
    plan.forEach((p, i) => {
      const k = of.indexOf(p), st = (k >= 0 ? limbs[k] : null) || {}, m = rig.soleMid(p.sole);
      const at = (has(st.step) ? "s" : has(st.off) ? "o" : has(st.lock) ? "d" : "-") + (has(st.early) ? "e" : "") + (has(st.short) ? "h" : "");
      const by = Math.hypot(m.x - feet[4 * i + 1], m.y - feet[4 * i + 2], m.z - feet[4 * i + 3]);
      most(sole, by, p.foot, f);
      if (by > SOLE_MOST) notes.push(`${p.foot}'s sole ${by.toFixed(4)} apart`);
      apart[i] = at === feet[4 * i] ? 0 : apart[i] + 1;
      if (apart[i]) { states++; longest = Math.max(longest, apart[i]); }
      if (apart[i] > STATE_RUN) notes.push(`${p.foot} is at "${at}" where the rig has it at "${feet[4 * i]}", ${apart[i]} frames running`);
    });
    if (notes.length) parted.push([f, notes]);
  }
  const widest = Math.max(size.x, size.z);
  if (!wrong && Math.abs(widest - log.widest) > PLACE_MOST) wrong = `it is ${widest.toFixed(3)} at its widest where the rig measures ${log.widest.toFixed(3)}`;
  const ok = !wrong && !parted.length;
  const share = (k) => `${way[k][0].toFixed(5)} (${way[k][1]})`;
  const line = wrong ? `${id}: PARTS: ${wrong}`
    : `${id}: ${log.drive.length} frames, seated ${log.seat[0]}: ${ok ? "agrees" : `PARTS on ${parted.length} frames`}; joints to ${turn[0].toFixed(3)} degrees (${turn[1]}) and ${place[0].toFixed(5)} (${place[1]}), `
      + `soles to ${sole[0].toFixed(4)} (${sole[1]}), ${states ? `a state apart on ${states} frames, ${longest} running at most` : "every state the same"}; `
      + `its Route's speed to ${share("speed")} of its top, places to ${share("place")} of its size, angles to ${share("angle")}, turn to ${share("turn")}`;
  console.log(line);
  for (const [f, notes] of parted.slice(0, listed)) console.log(`    frame ${f}: ${notes.slice(0, 6).join("; ")}${notes.length > 6 ? `; and ${notes.length - 6} more` : ""}`);
  return ok;
}

(async () => {
  const args = process.argv.slice(2), ids = [];
  let listed = 0;
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--list") listed = parseInt(args[++i], 10) || 0;
    else ids.push(...args[i].split(",").filter(s => s));
  }
  if (!ids.length && fs.existsSync(WALK)) for (const name of fs.readdirSync(WALK).sort()) if (name.endsWith(".json") && !name.startsWith("package")) ids.push(name.slice(0, -5));
  if (!ids.length) { console.error("no log in build/walk: write them with tools/walk_floor.gd --log"); process.exit(2); }
  const THREE = loadPort();
  let all = true;
  for (const id of ids) {
    if (!fs.existsSync(path.join(WALK, id + ".json"))) { console.log(`${id}: no log (tools/walk_floor.gd -- ${id} --log)`); all = false; continue; }
    all = (await walk(THREE, id, listed)) && all;
  }
  process.exit(all ? 0 : 1);
})().catch(e => { console.error(e); process.exit(1); });
