"""The mount looks' sheets in one command: every form of mount_looks.py built in each maker's metal,
drawn by the game's own 3D view alone and worn on machines (mount_shot.gd), laid out into docs/looks/,
and the built models deleted again, since a look test is never content.

    $BPY_PYTHON tools/lowforge/looks/mount_sheet.py                       # every sheet in mount_looks.SHEETS
    $BPY_PYTHON tools/lowforge/looks/mount_sheet.py --project /tmp/copy   # built, imported and drawn in another copy of the project

It runs as sheet.py beside this does, and shares its steps. A maker's looks are one model
(art/models/look_mounts_<maker>.glb), a node a form, so thirty looks in five metals, each with its
port form, are five files to import."""
import argparse
import contextlib
import io
import json
import os
import shutil
import sys
import tempfile

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import bl_low  # noqa: E402
import mount_looks  # noqa: E402
import sheet  # noqa: E402

MODEL = "look_mounts_"   # what this builds, and all it deletes


def build(folder, tiles):
    """Every form in each maker's metal: one model a maker, a form's parts under a node of its name."""
    for maker in bl_low.MAKERS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        b = bl_low.Build(MODEL + maker, bl_low.Tiles(tiles, maker))
        for form, recipe in mount_looks.FORMS.items():
            first = len(b.objects)
            recipe(b)
            node = bpy.data.objects.new("look_" + form, None)
            bpy.context.scene.collection.objects.link(node)
            for part in b.objects[first:]:
                part.parent = node
        with contextlib.redirect_stdout(io.StringIO()):
            bl_low._export(os.path.join(folder, MODEL + maker + ".glb"))


def content(name):
    with open(os.path.join(sheet.ROOT, "content", name + ".json"), encoding="utf-8") as f:
        return {e["id"]: e for e in json.load(f)["entries"]}


def cells_of(s, chassis, pieces):
    """A sheet's rows of (label, cell)."""
    _, yaw, pitch = sheet.VIEWS[s["view"]]
    def cell(model, maker, **more):
        return dict({"model": model, "maker": maker, "yaw": yaw, "pitch": pitch, "w": s["cell"], "h": s["cell"]}, **more)
    rows = []
    for i in range(0, len(s.get("looks", [])), s["cols"]):
        rows.append([])
        for look in s["looks"][i:i + s["cols"]]:
            maker, ids, other = mount_looks.CARDS[look]
            form = s.get("form", "")
            label = look.capitalize() if form else "%s: %s" % (look.capitalize(), pieces[ids[0]]["name"] if ids else other[0])
            rows[-1].append((label, cell("shapes/%s%s_%s" % (look, form, maker), maker)))
    for i in range(0, len(s.get("machines", [])), s["cols"]):
        some = [chassis[m] for m in s["machines"][i:i + s["cols"]]]
        rows.append([(c["name"] + ", bare", cell(c["id"], c["maker"], wears=[[n + 1, "", ""] for n in range(c["hardpoints"])])) for c in some])
        rows.append([("in the looks", cell(c["id"], c["maker"], wears=[[n + 1, look, mount_looks.CARDS[look][0]] for n, look in enumerate(mount_looks.WORN[c["id"]])])) for c in some])
    return rows


def draw(project, cells, work):
    """Every cell drawn in `project` by the game's own view into the folder `work`, its picture's path
    its "out"; the looks are built in `work`, lent to the project for the run and deleted from it again.
    Returns the folder that holds the built models."""
    for k, cell in enumerate(cells):
        cell["out"] = os.path.join(work, "%d.png" % k)
    jobs = os.path.join(work, "jobs.json")
    with open(jobs, "w", encoding="utf-8") as f:
        json.dump({"like": mount_looks.LIKE, "makers": list(bl_low.MAKERS), "cells": cells}, f)
    built = os.path.join(work, "models")
    os.makedirs(built)
    build(built, os.path.join(work, "tiles"))
    try:
        for maker in bl_low.MAKERS:
            shutil.copy(os.path.join(built, MODEL + maker + ".glb"), os.path.join(project, "art", "models"))
        sheet.import_models(project)
        ok, out = sheet.shoot(project, "mount_shot.gd", [jobs], seconds=600)
        if not ok or not all(os.path.exists(cell["out"]) for cell in cells):
            print(out[-3000:])
            sys.exit("mount_sheet: a cell did not render")
    finally:
        sheet.clear_models(project, [MODEL + maker for maker in bl_low.MAKERS])
    return built


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", default=sheet.ROOT)
    a = ap.parse_args()
    work = tempfile.mkdtemp(prefix="mountsheet_")
    chassis, pieces = content("chassis"), content("components")
    sheets = [(s, cells_of(s, chassis, pieces)) for s in mount_looks.SHEETS]
    draw(os.path.abspath(a.project), [cell for _, rows in sheets for row in rows for _, cell in row], work)
    for s, rows in sheets:
        W, H = sheet.lay_out(s["title"], [[(label, cell["out"]) for label, cell in row] for row in rows], s["out"])
        print("mount_sheet: %s (%dx%d)" % (s["out"], W, H))
    shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    main()
