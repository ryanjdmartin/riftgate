#!/usr/bin/env python3
"""The mount looks as a page Ryan hangs on a machine, turns and marks (24 December: "I'm particularly
interested in equipment looks, so that hardpoints don't necessarily need to look empty when a buff
face is slotted, say").

Reads tools/lowforge/looks/mount_looks.py (the thirty looks, the metal each is shown in and the
pieces it could suit), content and every machine's model and sidecar. Each look is a card with two
stills by the game's own 3D view, from the codex's angle and from a fight's, and its marks. Beside the
cards a machine stands live in the hangar's own 3D view (tools/hangar_motion.js), wearing its stock as
the game shows it today or with the looks in it, in the corner again at the size a fight shows it; a
tap hangs a look on a mount, by the fit that mount declares for the class the look borrows
(mount_shot.gd's rule). Nothing here is content.

    $BPY_PYTHON tools/pages/mount_looks_page.py                       # into build/mount_looks/
    $BPY_PYTHON tools/pages/mount_looks_page.py --project /tmp/copy   # the stills drawn in another copy of the project

Runs under the Python that holds bpy, as mount_sheet.py does, in about a minute. The page's link is in
docs/status.md, Pages. Publish every file under build/mount_looks/ at its own path, then declare
capabilities {"db": {}, "user": {}}. The marks live in the page's database, collection `marks`, a
document an item keyed by its id (a look's name in mount_looks.py, or `lean-<word>`): `title`,
`group`, `mark`, `note` and `at`. A session reads them back with the artifacts server's db_list."""

import argparse
import json
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "lowforge", "looks"))
import mount_sheet  # noqa: E402  (first: it brings bpy, which the others need)
import bl_low  # noqa: E402
import mount_looks  # noqa: E402
import sheet  # noqa: E402
from hangar_data import glb_to_json, model_pins  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.join(ROOT, "build", "mount_looks")
MODELS = os.path.join(ROOT, "art", "models")
STILL = 400   # a still's side in pixels, shown at half that
GROUPS = [("buff", "buffs", "Buffs"), ("debuff", "debuffs", "Debuffs"), ("weapon", "weapons", "Weapons")]
OPENS_ON = "musk_ox"

# Claude's leans behind the round, his to overrule: (id, title, the lean).
LEANS = [
    ("lean-outline", "A gun is a length, equipment a squat body", "The two part by outline before any colour: a gun runs down the mount’s line and equipment sits on it."),
    ("lean-facing", "A debuff turns something at the foe", "A lens, a mouth, a light, a pole, an aerial. A buff stands to itself or opens to the sky."),
    ("lean-light", "One light a look, and never violet", "The light is the one mark that says what it is. Violet is the enemy’s."),
    ("lean-behind", "What makes a look shows from behind and above", "That is where a fight looks from, so nothing that matters sits on the front alone."),
    ("lean-size", "Equipment stands a third larger than today’s dish", "At the dish’s own size a piece is about a dozen pixels in a fight on the phone. It still borrows the dish’s fit, so no machine changes. The size menu under the machine tries the dish’s size and a larger one."),
    ("lean-shared", "A look is a class, so pieces share one", "The horn serves the Proximity Klaxon and the Shift Whistle, the coil the Overcharge Coil and the Phase Inducer. Overrule it and each piece gets a look of its own."),
]


def equipment(piece):
    """A buff or a debuff any machine can slot (a tier is what a piece built into one lacks)."""
    kind = piece["face"]["kind"]
    return bool(piece.get("tier")) and piece.get("status") != "planned" and (kind == "buff" or kind == "attack" and not piece["face"].get("power"))


def listed(words):
    return words[0] if len(words) == 1 else ", ".join(words[:-1]) + " or " + words[-1]


def cards(pieces):
    out = []
    for kind, group, _ in GROUPS:
        for look in mount_looks.KINDS[kind]:
            maker, ids, other = mount_looks.CARDS[look]
            out.append({"id": look, "group": group, "title": look.capitalize(), "maker": maker,
                        "line": getattr(mount_looks, look).__doc__.strip(),
                        "suits": listed(["the " + pieces[i]["name"] for i in ids] + other)})
    return out


def fitted(side):
    """A sidecar with the looks' fits in it, as mount_shot.gd puts them there for the game's own view."""
    for pin in side.get("fits", {}).values():
        for look, cls in mount_looks.LIKE.items():
            how = pin.get(cls)
            if how:
                pin[look] = dict(how, shape=look + ("_port" if how.get("shape", cls) != cls else ""))
    return side


def mounted(entry, pieces, fold, shaped):
    """The loadout's pieces on the mounts in the die's order (MechView3D.pins_plan): a piece that is not
    `shaped` takes none, and each battery of a folded die (`fold` its mounts) fills its own."""
    loadout = entry["loadout"]
    if not fold:
        return [i for i in loadout if shaped(pieces[i])]
    out = []
    for some in (loadout[:fold], loadout[fold:2 * fold]):
        some = [i for i in some if shaped(pieces[i])]
        out += some + [""] * (fold - len(some))
    return out


def machine(entry, pieces, side, look_of):
    """What each mount wears today and in the looks: how ("stock" the part the model was built with, a
    "class", a "look" or "bare"), the piece, and the class or look with its metal."""
    passive = entry.get("passive") or {}
    fold = next((int(e["value"]) for e in passive.get("effects", []) if e.get("effect") == "fold_die"), 0)
    mounts = model_pins(entry["id"])
    has_class = lambda p: p.get("shape", "none") != "none"
    today = mounted(entry, pieces, fold, has_class)
    looks = mounted(entry, pieces, fold, lambda p: has_class(p) or p["id"] in look_of)
    def wears(got, with_looks):
        rows = {}
        for n in mounts:
            i = got[n - 1] if n <= len(got) else ""
            p = pieces.get(i, {})
            if not i:
                rows[n] = {"how": "bare"}
            elif with_looks and i in look_of:
                rows[n] = {"how": "look", "look": look_of[i], "piece": p["name"], "maker": p["maker"]}
            elif (side.get("pins") or {}).get("hp_%d" % n) == i:
                rows[n] = {"how": "stock", "piece": p["name"]}
            else:
                rows[n] = {"how": "class", "look": p["shape"], "piece": p["name"], "maker": p["maker"]}
        return rows
    return {"id": entry["id"], "name": entry["name"], "size": entry.get("size", "heavy"),
            "speed": entry.get("movespeed", 5), "flyer": "flyer" in entry["traits"], "hover": "hover" in entry["traits"],
            "mounts": mounts, "forms": [f for f in side.get("forms", {}) if not f.startswith("@")],
            "today": wears(today, False), "looks": wears(looks, True)}


def stills(looks, project, work):
    """Each look twice in one picture, from the codex's angle and a fight's, by the game's own view.
    Returns the folder of the looks' models, built for it."""
    cells = {}
    for look in looks:
        for view in ("codex", "skirmish"):
            _, yaw, pitch = sheet.VIEWS[view]
            cells[look["id"], view] = {"model": "shapes/%s_%s" % (look["id"], look["maker"]), "maker": look["maker"],
                                       "yaw": yaw, "pitch": pitch, "w": STILL, "h": STILL}
    built = mount_sheet.draw(project, list(cells.values()), work)
    folder = os.path.join(OUT, "stills")
    os.makedirs(folder)
    for look in looks:
        pair = Image.new("RGBA", (STILL * 2, STILL))
        for k, view in enumerate(("codex", "skirmish")):
            pair.paste(Image.open(cells[look["id"], view]["out"]).convert("RGBA"), (STILL * k, 0))
        pair.save(os.path.join(folder, look["id"] + ".webp"), quality=90, method=6)
    return built


def models(machines, sides, pieces, built):
    """The looks (`built` their folder), the machines and the classes they wear today as the hangar's 3D view loads them."""
    to = os.path.join(OUT, "hangar", "models")
    for maker in bl_low.MAKERS:
        glb_to_json(os.path.join(built, mount_sheet.MODEL + maker + ".glb"), os.path.join(to, mount_sheet.MODEL + maker + ".model.json"))
    burning = [i for i, p in pieces.items() if "burn" in p["face"].get("keywords", [])]
    classes = set()
    for m in machines:
        side = sides[m["id"]]
        variant = lambda n, cls: side.get("fits", {}).get("hp_%d" % n, {}).get(cls, {}).get("shape", cls)
        glb_to_json(os.path.join(MODELS, m["id"] + ".glb"), os.path.join(to, m["id"] + ".model.json"))
        with open(os.path.join(to, m["id"] + ".rig.json"), "w", encoding="utf-8") as f:
            json.dump(fitted(side), f, separators=(",", ":"))
        for rows in (m["today"], m["looks"]):
            classes |= {"%s_%s" % (variant(n, w["look"]), w["maker"]) for n, w in rows.items() if w["how"] == "class"}
        classes |= {"burn_" + variant(int(pin[3:]), cls) for pin, cls in side.get("stock_shapes", {}).items() if side["pins"].get(pin) in burning}
    for name in classes:
        glb_to_json(os.path.join(MODELS, "shapes", name + ".glb"), os.path.join(to, "shapes", name + ".model.json"))
    os.makedirs(os.path.join(OUT, "content"))
    with open(os.path.join(OUT, "content", "components.json"), "w", encoding="utf-8") as f:   # all the view reads of a piece: whether it burns
        json.dump({"entries": [{"id": i, "face": {"keywords": ["burn"]}} for i in burning]}, f)
    shutil.copy(os.path.join(ROOT, "tools", "hangar_motion.js"), os.path.join(OUT, "hangar", "motion.js"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", default=ROOT)
    a = ap.parse_args()
    chassis, pieces = mount_sheet.content("chassis"), mount_sheet.content("components")
    look_of = {i: look for look, (_, ids, _) in mount_looks.CARDS.items() for i in ids}
    looks = cards(pieces)
    kit = [p for p in pieces.values() if equipment(p)]
    classless = [p for p in kit if p["shape"] == "none"]
    dishes = [p for p in kit if p["shape"] == "dish"]
    lost = [p["name"] for p in kit if p["id"] not in look_of]
    if lost:
        raise SystemExit("mount_looks_page: no look could suit %s" % ", ".join(lost))
    machines, sides = [], {}
    for entry in chassis.values():
        path = os.path.join(MODELS, entry["id"] + ".rig.json")
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as f:
            side = json.load(f)
        if side.get("hidden_pins"):   # the Cottonmouth: its mounts are inside its drum, and nothing worn there shows
            continue
        sides[entry["id"]] = side
        machines.append(machine(entry, pieces, side, look_of))
    machines.sort(key=lambda m: m["name"])

    shutil.rmtree(OUT, ignore_errors=True)
    work = tempfile.mkdtemp(prefix="mountpage_")
    models(machines, sides, pieces, stills(looks, os.path.abspath(a.project), work))
    shutil.rmtree(work, ignore_errors=True)
    page = PAGE
    for key, value in (("__ALL__", len(looks)), ("__BUFFS__", len(mount_looks.KINDS["buff"])), ("__DEBUFFS__", len(mount_looks.KINDS["debuff"])),
                       ("__WEAPONS__", len(mount_looks.KINDS["weapon"])), ("__KIT__", len(kit)), ("__BARE__", len(classless)), ("__DISH__", len(dishes))):
        page = page.replace(key, str(value))
    items = looks + [{"id": i, "group": "leans", "title": t, "line": line} for i, t, line in LEANS]
    makers = {m["id"]: m["name"] for m in json.load(open(os.path.join(ROOT, "content", "chassis.json"), encoding="utf-8"))["makers"]}
    for key, value in (("__ITEMS__", items), ("__MACHINES__", machines), ("__MAKERS_JSON__", makers), ("__OPENS_ON__", OPENS_ON), ("__STAND__", mount_looks.STAND),
                       ("__GROUPS__", [[g, name] for _, g, name in GROUPS] + [["leans", "Leans"]])):
        page = page.replace(key, json.dumps(value, ensure_ascii=False).replace("<", "\\u003c"))
    with open(os.path.join(OUT, "index.html"), "w", encoding="utf-8") as f:
        f.write(page)
    files = [os.path.join(d, f) for d, _, names in os.walk(OUT) for f in names]
    print("mount_looks_page: %d looks, %d machines, %d files, %.1f MB in %s" % (len(looks), len(machines), len(files), sum(map(os.path.getsize, files)) / 1e6, os.path.relpath(OUT, ROOT)))


PAGE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Mount looks</title>
<meta name="claude:search" content="A configurator and marking sheet for a tactical game's machines. A low-poly machine stands live in 3D with numbered mounts; a tap hangs a new weapon or equipment shape on one, and a small second view shows it at the size a fight would. Each shape is a card with two stills, what it could suit, and Keep, Change, Cut and Ask marks with a note.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Barlow:wght@400;500;600&family=Barlow+Semi+Condensed:wght@600&family=Share+Tech+Mono&display=swap">
<style>
/* layout: on a desk the machine stands on the left while the cards run past it on the right; on a phone
   it sticks to the top and they run under it. The look is the other marks pages', so his marking pages
   read as one set. */
:root {
  --ground: #f2f4f6; --panel: #ffffff; --ink: #18202a; --ink-3: #8a96a3; --muted: #56626f; --rule: #cfd6dd; --sunk: #dfe5ea;
  --accent: #1d5fc4; --accent-ink: #ffffff; --tint: #e3ecf9;
  --body: "Barlow", "Segoe UI", system-ui, sans-serif;
  --head: "Barlow Semi Condensed", "Barlow", "Segoe UI", system-ui, sans-serif;
  --mono: "Share Tech Mono", ui-monospace, "SFMono-Regular", Menlo, Consolas, monospace;
  --view: clamp(270px, 34vh, 380px);
  color-scheme: light;
}
@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {
  --ground: #11161c; --panel: #19212a; --ink: #e6ebf0; --ink-3: #66727f; --muted: #9aa7b4; --rule: #33404d; --sunk: #232c36;
  --accent: #8ab8ff; --accent-ink: #0c1420; --tint: #1f2f45; color-scheme: dark } }
:root[data-theme="dark"] {
  --ground: #11161c; --panel: #19212a; --ink: #e6ebf0; --ink-3: #66727f; --muted: #9aa7b4; --rule: #33404d; --sunk: #232c36;
  --accent: #8ab8ff; --accent-ink: #0c1420; --tint: #1f2f45; color-scheme: dark }
* { box-sizing: border-box; min-width: 0; }
[hidden] { display: none !important; }
body { margin: 0; background: var(--ground); color: var(--ink); font: 400 16px/1.5 var(--body); overflow-x: clip; }
.wrap { max-width: 1320px; margin: 0 auto; padding: 20px max(16px, env(safe-area-inset-right, 0px)) 64px max(16px, env(safe-area-inset-left, 0px)); }
.top { margin-bottom: 8px; }
h1 { font: 600 36px/1.05 var(--head); margin: 0; text-wrap: balance; }
.lede { margin: 6px 0 0; max-width: 74ch; }
button, select { font: inherit; color: inherit; }
.btn, select { font: 13px var(--mono); letter-spacing: .04em; background: var(--panel); border: 1.5px solid var(--rule); padding: 6px 10px; min-height: 44px; cursor: pointer; }
select { font: 500 16px var(--body); letter-spacing: 0; text-overflow: ellipsis; }
.btn[aria-pressed="true"], .tab[aria-selected="true"] { background: var(--ink); color: var(--ground); border-color: var(--ink); }
:is(.btn, .tab, select, textarea):focus-visible { outline: 3px solid var(--accent); outline-offset: 2px; }
.seg { display: flex; }
.seg .btn { flex: 1 1 auto; }
.seg .btn + .btn { margin-left: -1.5px; }

.side { display: contents; }
.bay { position: sticky; top: 0; z-index: 5; background: var(--ground); display: flex; flex-direction: column; gap: 6px; padding-block: 8px; border-bottom: 2px solid var(--ink); }
.bar { display: flex; gap: 6px; }
.bar select { flex: 1 1 120px; }
.bar .seg { flex: 1 0 auto; }
.view { position: relative; container-type: inline-size; height: var(--view); background: var(--sunk); overflow: hidden; }
.stage, .stage canvas { position: absolute; inset: 0; width: 100%; height: 100%; display: block; touch-action: none; }
.stage-note { position: absolute; left: 10px; top: 8px; font: 14px var(--mono); }
.cams { position: absolute; left: 0; bottom: 0; }
.small-note { position: absolute; right: 8px; top: 8px; width: var(--small); height: var(--small); border: 1.5px solid var(--ink-3); pointer-events: none; }
.small-note span { position: absolute; left: 5px; top: 1px; font: 13px var(--mono); color: var(--muted); }
.tag { position: absolute; left: 0; top: 0; width: 26px; height: 26px; margin: -13px 0 0 -13px; border-radius: 50%; border: 2px solid var(--ink); background: var(--panel); font: 600 15px/22px var(--head); text-align: center; pointer-events: none; opacity: 0; transition: opacity .5s; }
.tag.on { opacity: 1; transition-duration: .1s; }
.tag.at { background: var(--ink); color: var(--ground); }
.mounts { display: flex; gap: 6px; overflow-x: auto; }
.mounts .btn { flex: 0 0 auto; font: 500 15px/1.15 var(--body); letter-spacing: 0; padding-block: 4px; display: flex; align-items: center; gap: 8px; text-align: left; }
.mounts b { font: 600 20px/1 var(--head); }
.mounts small { display: block; font-size: 13px; font-weight: 400; }
.more { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 8px; }
.more select { flex: 1 1 150px; }
main { padding-top: 14px; }

.tabs { display: flex; gap: 6px; overflow-x: auto; }
.tab { font: 600 17px/1.1 var(--head); background: var(--panel); border: 2px solid var(--rule); padding: 8px 12px; min-height: 44px; cursor: pointer; flex: 0 0 auto; display: inline-flex; align-items: center; gap: 7px; }
.tab span { font: 13px var(--mono); }
.foot { display: flex; flex-wrap: wrap; gap: 8px 14px; align-items: center; padding-top: 10px; }
.state { font: 14px/1.35 var(--mono); color: var(--muted); }
.state[data-kind="warn"] { color: var(--ink); font-weight: 600; }
.clip { width: 100%; font: 14px/1.4 var(--mono); }
.item { display: grid; grid-template-columns: minmax(0, 1fr); gap: 8px 20px; padding-block: 16px; border-bottom: 1px solid var(--rule); }
.item[data-mark]:not([data-mark=""]) { background: linear-gradient(90deg, var(--tint), transparent 70%); }
.item[data-mark="cut"] h2, .item[data-mark="overrule"] h2 { text-decoration: line-through; text-decoration-thickness: 2px; }
.still { display: grid; grid-template-columns: 1fr 1fr; width: 100%; padding: 0; border: 1.5px solid var(--rule); background: var(--panel); cursor: pointer; }
.still img { grid-column: 1 / -1; display: block; width: 100%; height: auto; }
.still span { padding-bottom: 5px; font: 13px var(--mono); color: var(--muted); }
.words { display: flex; flex-direction: column; gap: 6px; }
.words h2 { font: 600 24px/1.1 var(--head); margin: 0; }
.words p { margin: 0; max-width: 62ch; }
.suits { color: var(--muted); }
.act { display: flex; flex-direction: column; gap: 6px; }
.hang { border-color: var(--ink); font: 500 16px var(--body); letter-spacing: 0; }
.marks { display: grid; grid-template-columns: repeat(auto-fit, minmax(58px, 1fr)); gap: 4px; }
.mark { padding-inline: 4px; }
.mark[data-style="dashed"] { border-style: dashed; }
.mark[data-style="dotted"] { border-style: dotted; }
.mark[aria-pressed="true"] { background: var(--accent); color: var(--accent-ink); border-color: var(--accent); border-style: solid; }
textarea { font: 16px/1.35 var(--body); color: var(--ink); background: var(--panel); border: 1.5px solid var(--rule); padding: 8px; width: 100%; min-height: 44px; resize: vertical; }

@media (min-width: 560px) {
  .item { grid-template-columns: minmax(0, min(300px, 45%)) minmax(0, 1fr); }
  .item .act { grid-column: 2; }
  .item .still { grid-row: span 2; align-self: start; }
  .item.lean { grid-template-columns: minmax(0, 1fr); }
  .item.lean .act { grid-column: 1; }
}
@media (min-width: 1000px) {
  :root { --view: clamp(300px, 100vh - 330px, 680px); }
  .wrap { display: grid; grid-template-columns: minmax(0, 11fr) minmax(0, 10fr); gap: 0 28px; }
  .top { grid-column: 1 / -1; display: grid; grid-template-columns: subgrid; }
  .top h1 { grid-column: 1 / -1; }
  .side { display: block; position: sticky; top: 0; align-self: start; padding-top: 6px; }
  .bay { position: static; border: 0; }
}
@container (max-width: 499px) {   /* a phone's bay: Stage.frame() leaves the same column free */
  .cams { left: auto; right: 8px; bottom: 8px; width: var(--small); flex-direction: column; }
  .cams .btn { min-height: 40px; }
  .seg.cams .btn + .btn { margin: -1.5px 0 0; }
}
@media (max-width: 999px) {
  .item { scroll-margin-top: calc(var(--view) + 126px); }   /* clear of the bay */
  body:has(textarea:focus) .bay { position: static; }   /* the keyboard takes half the glass: the machine lets the note have the rest */
}
@media (max-height: 520px) { .bay { position: static; } }
@media (prefers-reduced-motion: reduce) { .tag { transition: none; } }
</style>
</head>
<body>
<div class="wrap">
  <header class="top">
    <h1>Looks for a mount</h1>
    <p class="lede">__ALL__ shapes a hardpoint could show: __BUFFS__ buffs, __DEBUFFS__ debuffs and __WEAPONS__ weapons. Of the __KIT__ pieces of equipment you can slot today, __BARE__ show nothing on the machine and __DISH__ share one dish. Nothing in the game wears these yet.</p>
    <p class="lede">Pick a mount, tap a look to hang it there, and drag to turn the machine. Then mark the look, with a note for Change or Ask. Marks save as you go and Claude reads them back.</p>
  </header>
  <div class="side">
    <section class="bay" aria-label="The machine">
      <div class="bar">
        <select id="machine" aria-label="Machine"></select>
        <div class="seg" role="group" aria-label="Its stock">
          <button class="btn" type="button" id="kit-today" aria-pressed="false">Today</button>
          <button class="btn" type="button" id="kit-looks" aria-pressed="false">With the looks</button>
        </div>
      </div>
      <div class="view" id="view">
        <div class="cams seg" role="group" aria-label="View">
          <button class="btn" type="button" id="cam-front">Front</button>
          <button class="btn" type="button" id="cam-behind">Behind</button>
          <button class="btn" type="button" id="cam-above">Above</button>
        </div>
        <div class="small-note" id="small" hidden><span>In a fight</span></div>
      </div>
      <div class="mounts" id="mounts" role="group" aria-label="Mounts"></div>
    </section>
    <div class="more">
      <button class="btn" type="button" id="move" aria-pressed="false">Moving</button>
      <span class="seg" id="forms" role="group" aria-label="Forms"></span>
      <select id="metal" aria-label="Metal of the looks"></select>
      <select id="stand" aria-label="Size of the equipment"></select>
    </div>
  </div>
  <main>
    <div class="tabs" id="tabs" role="tablist" aria-label="Kinds of look"></div>
    <div class="foot">
      <span class="state" id="count"></span>
      <button class="btn" type="button" id="copy">Copy for chat</button>
      <span class="state" id="state" role="status">Loading the marks.</span>
      <textarea class="clip" id="clip" rows="4" readonly hidden aria-label="Your marks as text"></textarea>
    </div>
    <div id="list"></div>
  </main>
</div>
<script src="hangar/motion.js"></script>
<script>
{
const ITEMS = __ITEMS__;
const GROUPS = __GROUPS__;
const MACHINES = __MACHINES__;
const MAKERS = __MAKERS_JSON__;
const LOOK_MARKS = [["keep", "Keep", "solid"], ["change", "Change", "dashed"], ["cut", "Cut", "dashed"], ["ask", "Ask", "dotted"]];
const LEAN_MARKS = [["agree", "Agree", "solid"], ["overrule", "Overrule", "dashed"], ["ask", "Ask", "dotted"]];
const KEY = "mountlooks-";
const $ = id => document.getElementById(id);
const recall = (k, or) => { try { return localStorage.getItem(KEY + k) || or; } catch (e) { return or; } };
const keepLocal = (k, v) => { try { localStorage.setItem(KEY + k, v); } catch (e) {} };
function el(tag, attrs, kids) {
  const n = document.createElement(tag);
  for (const k in attrs || {}) { if (k === "text") n.textContent = attrs[k]; else n.setAttribute(k, attrs[k]); }
  for (const c of kids || []) n.appendChild(c);
  return n;
}
const button = (cls, text, attrs, act) => { const b = el("button", {class: cls, type: "button", text, ...attrs}); b.addEventListener("click", act); return b; };

// ---------------------------------------------------------------- the machine
// What each mount should wear (`want`, by number) is the page's; dress() brings the 3D view to it, one
// change after another, so a quick run of taps ends on the last.
const LOOKS = Object.fromEntries(ITEMS.filter(it => it.maker).map(it => [it.id, it]));
const FIGHT_HEX = 101, SMALL = 124;   // a hex's width in a fight, and the corner view's side, in the phone's own pixels
const STAND = __STAND__;   // equipment's size beside the dish's, as its models are built (mount_looks.STAND)
let machine = MACHINES.find(m => m.id === recall("machine", __OPENS_ON__)) || MACHINES[0];
let want = {}, worn = {}, at = 0, kit = "looks", metal = "", stand = STAND, stage = null, turn = 0, line = Promise.resolve();

const Bay = window.HangarMotion && class extends HangarMotion.Stage {
  constructor() { super(); this.playing = false; this.packs = {}; this.stale = 0; this.on(() => this.wake()); }
  wake() { this.stale = 3; }
  paintTheme() { super.paintTheme(); this.wake(); }
  hangFlares() {}   // nothing fires here
  // Equipment at the size the page is trying (`stand`), on a mount that takes it whole: a port's form keeps the bore's.
  async fit(n, shape, maker) {
    await super.fit(n, shape, maker);
    this.restand();
  }
  restand() {
    for (const n in this.rig ? this.rig.hardpoints : {}) {
      const look = (this.fits[n] || "").split(":")[0], part = this.rig.hardpoints[n].children.find(c => c.userData.mounted);
      if (!part || !LOOKS[look] || LOOKS[look].group === "weapons") continue;
      const how = this.fitOf(Number(n), look);
      if (how.shape === look) part.scale.setScalar(how.scale * stand / STAND);
    }
    this.wake();
  }
  // The game's tiles are nearest with mipmaps (MechView3D.toon); without them the small view is noise.
  mip() {
    this.pivot.traverse(n => { for (const m of [].concat(n.material || [])) if (m.map && m.map.minFilter !== THREE.NearestMipmapLinearFilter) { m.map.minFilter = THREE.NearestMipmapLinearFilter; m.map.needsUpdate = true; } });
    this.wake();
  }
  // A look comes out of its maker's one model, every form in it a node; anything else as the hangar loads it.
  async loadModel(id) {
    const [, form, maker] = /^shapes\/(.+?)_(minerva|kestrel|wainwright_sutler|aphelion|arsenal)$/.exec(id) || [];
    if (!LOOKS[(form || "").replace(/_port$/, "")]) return super.loadModel(id);
    if (!this.packs[maker]) {
      this.note.textContent = "Loading the looks in " + MAKERS[maker] + " metal…";
      this.packs[maker] = super.loadModel("look_mounts_" + maker);
      this.packs[maker].then(() => { this.note.textContent = ""; }, () => { delete this.packs[maker]; });
    }
    return {scene: (await this.packs[maker]).scene.getObjectByName("look_" + form).clone(true)};
  }
  // The machine whole in the view; a new one from the codex's angle, the same one as it was turned.
  frame() {
    const c = this.camera, a = this.aspect || 1;
    if (!c || typeof this.size !== "number") return;
    const w = this.el.clientWidth, room = w < 500 ? w - SMALL - 12 : w;   // a phone's small view and buttons have a column of their own
    const half = Math.max(this.top * 0.87 + this.widest * 0.5, this.widest * 1.3 / (a * room / w)) * 0.53, unit = 2 * half * a / w;
    c.left = -room / 2 * unit; c.right = (w - room / 2) * unit; c.top = half; c.bottom = -half;
    c.updateProjectionMatrix();
    if (this.framed !== this.id) { this.framed = this.id; this.look(45, 30); }
    this.wake();
  }
  // From a yaw and a pitch as the game's stills name them: 0 is head on, 180 its tail.
  aim(camera, yaw, pitch) {
    const y = yaw * Math.PI / 180, p = pitch * Math.PI / 180, mid = (this.lift || 0) + this.top * 0.45;
    camera.position.set(Math.sin(y) * Math.cos(p) * 1200, mid + Math.sin(p) * 1200, -Math.cos(y) * Math.cos(p) * 1200);
    return new THREE.Vector3(0, mid, 0);
  }
  look(yaw, pitch) {
    this.controls.target.copy(this.aim(this.camera, yaw, pitch));
    this.camera.zoom = 1; this.camera.updateProjectionMatrix();
    this.controls.update(); this.wake();
  }
  // The view, then in its top corner the same machine from behind at the size a fight on the phone shows it.
  // Nothing is drawn again while nothing moves.
  draw() {
    const c = this.camera, seen = [...c.position.toArray(), ...this.controls.target.toArray(), c.zoom].map(v => v.toFixed(3)).join();
    if (!this.playing && seen === this.seen && this.stale <= 0) return;
    this.seen = seen; this.stale--;
    const r = this.renderer, w = this.el.clientWidth, h = this.el.clientHeight, corner = [w - SMALL - 8, h - SMALL - 8, SMALL, SMALL];
    r.setScissorTest(false); r.setViewport(0, 0, w, h);
    super.draw();
    if (typeof this.size === "number") {
      const half = SMALL / 2 / (this.fieldScale * FIGHT_HEX), s = this.small = this.small || new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 4000);
      s.left = s.bottom = -half; s.right = s.top = half; s.updateProjectionMatrix();
      s.lookAt(this.aim(s, 155, 48));
      r.setScissorTest(true); r.setScissor(...corner); r.setViewport(...corner);
      r.render(this.scene, s);
    }
    placeTags();
  }
};

const tags = {};
let tagsOut = 0;
// The mounts' numbers over the machine for a moment, the picked one filled in.
function pointOut() {
  for (const n in tags) { tags[n].classList.add("on"); tags[n].classList.toggle("at", !at || Number(n) === at); }
  clearTimeout(tagsOut);
  tagsOut = setTimeout(() => { for (const n in tags) tags[n].classList.remove("on"); }, 2200);
  if (stage) stage.wake();
}
function placeTags() {
  const v = new THREE.Vector3();
  for (const n in tags) {
    const pin = stage.rig && stage.rig.hardpoints[n];
    if (!pin) continue;
    pin.getWorldPosition(v).project(stage.camera);
    tags[n].style.transform = `translate(${(v.x + 1) / 2 * stage.el.clientWidth}px, ${(1 - v.y) / 2 * stage.el.clientHeight}px)`;
  }
}
const metalOf = w => metal || w.maker;
const wears = w => [w.how, w.look || "", w.how === "look" ? metalOf(w) : w.maker || ""].join(":");
function dress() {
  if (!stage) return;
  const mine = ++turn, m = machine;
  line = line.then(async () => {
    if (mine !== turn) return;
    if (stage.id !== m.id) {
      worn = {};
      stage.flyer = m.flyer; stage.hover = m.hover; stage.size = m.size; stage.movespeed = m.speed;
      await stage.show(m.id);
      stage.mip();
      $("small").hidden = false;
      pointOut();
    }
    for (const n of m.mounts) {
      const w = want[n];
      if (mine !== turn) return;
      if (worn[n] === wears(w)) continue;
      if (w.how === "stock") await stage.fit(n, null);
      else await stage.fit(n, w.look || "", w.how === "look" ? metalOf(w) : w.maker);
      stage.mip();
      worn[n] = wears(w);
    }
  }).catch(e => { console.error(e); stage.id = ""; stage.note.textContent = "The machine did not load. Tap With the looks to try again."; });
}
function pickMachine(id) {
  machine = MACHINES.find(m => m.id === id);
  keepLocal("machine", id);
  for (const n in tags) { tags[n].remove(); delete tags[n]; }
  for (const n of machine.mounts) { tags[n] = el("span", {class: "tag", "aria-hidden": "true", text: String(n)}); $("view").appendChild(tags[n]); }
  $("mounts").replaceChildren(...[...machine.mounts, 0].map(n => {
    const b = button("btn", "", {id: "mount-" + n}, () => { at = n; paintBay(); pointOut(); });
    b.append(...n ? [el("b", {text: String(n)}), el("span", {}, [el("span"), el("small")])] : [el("span", {text: "Every mount"})]);
    return b;
  }));
  $("forms").replaceChildren(...machine.forms.map(f => button("btn", f.replace(/_/g, " ").replace(/^./, c => c.toUpperCase()), {id: "form-" + f, "aria-pressed": "false"}, e => {
    if (!stage) return;
    const on = e.currentTarget.getAttribute("aria-pressed") !== "true";
    e.currentTarget.setAttribute("aria-pressed", String(on));
    if (on) setPlaying(true);
    stage.holdStatus(f, on);
  })));
  // The first mount its own equipment takes, so the first look tapped lands where one would.
  at = machine.mounts.find(n => { const l = LOOKS[machine.looks[n].look]; return l && l.group !== "weapons"; }) || machine.mounts[0];
  pickKit("looks");
}
function pickKit(name) { kit = name; want = {...machine[name]}; paintBay(); dress(); }
function hang(look) {
  const w = {how: "look", look: look.id, maker: look.maker};
  for (const n of at ? [at] : machine.mounts) want[n] = w;
  kit = "";
  paintBay(); dress();
}
function setPlaying(on) { stage.playing = on; $("move").setAttribute("aria-pressed", String(on)); }
function paintBay() {
  $("kit-today").setAttribute("aria-pressed", String(kit === "today"));
  $("kit-looks").setAttribute("aria-pressed", String(kit === "looks"));
  // What each mount wears, and under a look the piece it would be.
  for (const n of [...machine.mounts, 0]) {
    const b = $("mount-" + n), w = want[n];
    b.setAttribute("aria-pressed", String(at === n));
    if (!n) continue;
    b.querySelector("span span").textContent = w.how === "look" ? LOOKS[w.look].title : w.piece || "Bare";
    b.querySelector("small").textContent = w.how === "look" && w.piece || "";
  }
  const row = $("mounts"), b = $("mount-" + at);
  row.scrollLeft = Math.min(b.offsetLeft - row.offsetLeft, Math.max(row.scrollLeft, b.offsetLeft - row.offsetLeft + b.offsetWidth - row.clientWidth));
  for (const it of Object.values(LOOKS)) {
    const on = (at ? [at] : machine.mounts).every(n => want[n].look === it.id), b = $("hang-" + it.id);
    b.textContent = (on ? "On " : "Hang on ") + (at ? "mount " + at : "every mount");
    b.setAttribute("aria-pressed", String(on));
  }
}
function startBay() {
  $("machine").append(...MACHINES.map(m => el("option", {value: m.id, text: m.name})));
  $("machine").value = machine.id;
  $("machine").addEventListener("change", e => pickMachine(e.target.value));
  $("metal").append(el("option", {value: "", text: "Each look’s own metal"}), ...Object.entries(MAKERS).map(([id, name]) => el("option", {value: id, text: name})));
  $("metal").addEventListener("change", e => { metal = e.target.value; dress(); });
  $("stand").append(...[[1, "Equipment at the dish’s size"], [STAND, "Equipment a third larger"], [1.6, "Equipment three fifths larger"]].map(([k, text]) => el("option", {value: String(k), text})));
  $("stand").value = String(STAND);
  $("stand").addEventListener("change", e => { stand = Number(e.target.value); if (stage) stage.restand(); });
  for (const k of ["today", "looks"]) $("kit-" + k).addEventListener("click", () => pickKit(k));
  for (const [id, yaw, pitch] of [["front", 45, 30], ["behind", 155, 48], ["above", 180, 75]]) $("cam-" + id).addEventListener("click", () => stage && stage.look(yaw, pitch));
  $("move").addEventListener("click", () => stage && setPlaying(!stage.playing));
  $("view").style.setProperty("--small", SMALL + "px");
  if (Bay) { stage = new Bay(); $("view").prepend(stage.el); }
  else $("view").append(el("p", {class: "stage-note", text: "The 3D view did not load. The stills below are the game’s own."}));
  pickMachine(machine.id);
}

// ---------------------------------------------------------------- the cards and their marks
let marks = {};          // id -> {mark, note}
let db = null, local = false, readOnly = false, tab = GROUPS[0][0];
const queues = {}, timers = {};
const marksOf = it => it.maker ? LOOK_MARKS : LEAN_MARKS;
const of = id => marks[id] || {mark: "", note: ""};
const blank = m => !m.mark && !m.note;
function said(text, kind) { const s = $("state"); s.textContent = text; s.dataset.kind = kind || ""; }
function card(it) {
  const words = el("div", {class: "words"}, [el("h2", {text: it.title}), el("p", {text: it.line})]);
  const act = el("div", {class: "act"}), row = el("article", {class: "item" + (it.maker ? "" : " lean"), id: it.id, "data-mark": ""});
  if (it.maker) {
    words.append(el("p", {class: "suits", text: "Shown in " + MAKERS[it.maker] + " metal. Could suit " + it.suits + "."}));
    const still = button("still", "", {"aria-label": "Hang the " + it.title.toLowerCase() + " on the machine"}, () => hang(it));
    still.append(el("img", {src: "stills/" + it.id + ".webp", width: "800", height: "400", loading: "lazy", alt: it.title + ", from the front and from behind"}), el("span", {text: "Front"}), el("span", {text: "Behind"}));
    row.append(still);
    act.append(button("btn hang", "", {id: "hang-" + it.id, "aria-pressed": "false"}, () => hang(it)));
  }
  const bar = el("div", {class: "marks", role: "group", "aria-label": "Mark " + it.title});
  for (const [key, text, style] of marksOf(it)) bar.append(button("btn mark", text, {"data-style": style, "aria-pressed": "false", id: "m-" + it.id + "-" + key}, () => {
    const cur = of(it.id);
    if (!readOnly) put(it, {mark: cur.mark === key ? "" : key, note: cur.note});
  }));
  const note = el("textarea", {id: "n-" + it.id, rows: "1", placeholder: "Note", "aria-label": "Note on " + it.title});
  const keep = () => { clearTimeout(timers[it.id]); const cur = of(it.id), text = note.value.trim(); if (!readOnly && text !== cur.note) put(it, {mark: cur.mark, note: text}); };
  note.addEventListener("input", () => { clearTimeout(timers[it.id]); timers[it.id] = setTimeout(keep, 900); });
  note.addEventListener("blur", keep);
  act.append(bar, note);
  row.append(words, act);
  return row;
}
function build() {
  for (const [id, name] of GROUPS) {
    $("tabs").append(button("tab", name + " ", {role: "tab", id: "t-" + id, "aria-selected": "false", "aria-controls": "s-" + id}, () => { location.hash = id; }));
    $("t-" + id).append(el("span"));
    $("list").append(el("section", {id: "s-" + id, role: "tabpanel", "aria-labelledby": "t-" + id}, ITEMS.filter(it => it.group === id).map(card)));
  }
  $("s-leans").prepend(el("p", {class: "lede", text: "Claude’s leans behind the round, each yours to overrule. None is a rule."}));
  $("copy").addEventListener("click", copy);
}
function paint() {
  for (const it of ITEMS) {
    const m = of(it.id), note = $("n-" + it.id);
    $(it.id).dataset.mark = m.mark;
    for (const [key] of marksOf(it)) { const b = $("m-" + it.id + "-" + key); b.setAttribute("aria-pressed", String(m.mark === key)); b.disabled = readOnly; }
    note.readOnly = readOnly;
    if (document.activeElement !== note && note.value.trim() !== m.note) note.value = m.note;
  }
  for (const [id] of GROUPS) {
    const some = ITEMS.filter(it => it.group === id), t = $("t-" + id);
    $("s-" + id).hidden = id !== tab;
    t.setAttribute("aria-selected", String(id === tab));
    t.querySelector("span").textContent = some.filter(it => !blank(of(it.id))).length + "/" + some.length;
  }
  $("count").textContent = "Marked " + ITEMS.filter(it => !blank(of(it.id))).length + " of " + ITEMS.length;
}
function summary() {
  const out = [];
  for (const [id, name] of GROUPS) {
    const lines = [];
    for (const it of ITEMS.filter(x => x.group === id && !blank(of(x.id)))) {
      const m = of(it.id), mark = marksOf(it).find(x => x[0] === m.mark);
      lines.push("- " + it.title + ": " + (mark ? mark[1] : "note") + (m.note ? ": " + m.note : ""));
    }
    if (lines.length) out.push(name + "\n" + lines.join("\n"));
  }
  return out.join("\n\n") || "No marks yet.";
}
function copy() {
  const text = summary(), clip = $("clip");
  const byHand = () => { clip.hidden = false; clip.value = text; clip.focus(); clip.select(); said("Select the text below and copy it.", "warn"); };
  try { navigator.clipboard.writeText(text).then(() => { clip.hidden = true; said("Copied your marks as text, ready to paste in chat."); }, byHand); }
  catch (e) { byHand(); }
}
function put(it, next) {
  marks[it.id] = next;
  paint();
  if (local || !db) { keepLocal("marks", JSON.stringify(marks)); return; }
  said("Saving.");
  const ref = db.doc("marks/" + it.id);
  const body = {title: it.title, group: it.group, mark: next.mark, note: next.note, at: new Date().toISOString()};
  const write = () => (blank(next) ? ref.delete() : ref.set(body));
  const again = e => (e && e.code === "unavailable" ? new Promise(r => setTimeout(r, 400 + Math.random() * 800)).then(write) : Promise.reject(e));
  queues[it.id] = (queues[it.id] || Promise.resolve()).then(() => write().catch(again)).then(
    () => said("Saved."),
    e => {
      if (e && (e.code === "invalid_argument" || e.code === "transform_error" || e.code === "permission_denied")) { readOnly = true; paint(); said("This view reads only, so marks can't be saved here.", "warn"); }
      else if (e && e.code === "quota_exceeded") said("The page's store is full, so this mark did not save.", "warn");
      else said("A mark did not save. Tap it again in a moment.", "warn");
    });
}
function route() {
  const h = (location.hash || "").slice(1), item = ITEMS.find(it => it.id === h);
  if (GROUPS.some(g => g[0] === h)) tab = h; else if (item) tab = item.group;
  paint();
  if (item) $(item.id).scrollIntoView({block: "start"});
}
function startMarks() {
  const use = window.claude && window.claude.use ? window.claude.use.bind(window.claude) : null;
  const offline = () => {
    local = true;
    try { marks = JSON.parse(recall("marks", "{}")) || {}; } catch (e) { marks = {}; }
    said("Marks are kept on this device only: this view can't reach the page's store.", "warn");
    paint();
  };
  if (!use) return offline();
  use("user").then(u => {
    if (!u) return;
    u.can("data.write").then(ok => { if (ok === false) { readOnly = true; paint(); said("This view reads only, so marks can't be saved here."); } }, () => {});
  }, () => {});
  use("db").then(got => {
    if (!got) return offline();
    db = got;
    const slow = setTimeout(() => said("The marks can't be reached yet. Still trying.", "warn"), 10000);
    db.collection("marks").onSnapshot(snap => {
      const next = {};
      for (const d of snap.docs) { const b = d.data() || {}; next[d.id] = {mark: String(b.mark || ""), note: String(b.note || "")}; }
      marks = next;
      if (!snap.metadata.fromCache) {
        clearTimeout(slow);
        if (!readOnly && $("state").textContent !== "Saving.") said(snap.size ? "Saved." : "No marks yet. Tap one to begin.");
      }
      paint();
    }, () => { clearTimeout(slow); said("The marks can't be reached in this view.", "warn"); });
  }, offline);
}
build();
route();
window.addEventListener("hashchange", route);
startBay();
startMarks();
}
</script>
</body>
</html>
"""


if __name__ == "__main__":
    main()
