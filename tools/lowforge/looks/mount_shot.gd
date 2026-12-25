extends SceneTree

## Mount looks (mount_looks.py) through the game's own 3D view, many cells in one run.
## mount_sheet.py beside this writes the jobs and runs it:
##   godot --path . -s tools/lowforge/looks/mount_shot.gd -- jobs.json
## The jobs: {"like": {look: the class whose fit it borrows}, "makers": [...], "cells": [...]}, a cell
## {"model", "maker", "yaw", "pitch", "w", "h", "out"}, its model "shapes/<look>_<maker>" for a look alone,
## or a machine, with what it "wears": a row a mount, [number, a look or a class ("" leaves it bare),
## its maker]. A mount in no row shows what the model was built with.
##
## No game code or model knows a look. Each maker's are built into one model, a node a form; here each
## form is packed where a class's own model would lie, and each machine's sidecar, as this run alone
## holds it, gains the looks' fits: the borrowed class's scale and sink, and the look's port form where
## that fit names a variant. The game's own MechView3D.wear() then hangs them as it hangs a class.

const LANES := 6    # cells drawn at once
const SETTLE := 6   # frames a cell stands before it is read

var _like: Dictionary = {}
var _cells: Array = []
var _live: Array = []       # [view, cell, frames stood]
var _forms: Array = []      # held for the run, or the resource cache lets them go
var _fitted: Dictionary = {}
var _saved := 0


func _init() -> void:
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	_like = jobs["like"]
	_cells = jobs["cells"]
	for maker in jobs["makers"]:
		_pack_forms(str(maker))
	process_frame.connect(_tick)


func _pack_forms(maker: String) -> void:
	var all: Node = (load("res://art/models/look_mounts_%s.glb" % maker) as PackedScene).instantiate()
	for form in all.get_children():
		all.remove_child(form)
		for part in form.find_children("*", "", true, false):
			part.owner = form
		var packed := PackedScene.new()
		packed.pack(form)
		packed.take_over_path("res://art/models/%s.glb" % MechView3D.shape_model(str(form.name).trim_prefix("look_"), maker))
		_forms.append(packed)
		form.free()
	all.free()


func _fit_looks(model: String) -> void:
	if _fitted.has(model):
		return
	_fitted[model] = true
	var side: Dictionary = MechRig.load_sidecar(model).duplicate(true)   # the cache's own is read-only
	for pin in (side.get("fits", {}) as Dictionary).values():
		for look in _like:
			var how: Dictionary = (pin as Dictionary).get(_like[look], {})
			if not how.is_empty():
				var varies := str(how.get("shape", _like[look])) != str(_like[look])
				pin[look] = how.merged({"shape": look + ("_port" if varies else "")}, true)
	MechRig._sidecars[model] = side


func _start(cell: Dictionary) -> void:
	var model := str(cell["model"])
	var plan: Array = []
	if cell.has("wears"):
		_fit_looks(model)
		for row in cell["wears"]:
			plan.append([int(row[0]), str(row[1]), str(row[1]), str(row[2])])
	var view := MechView3D.make(model, str(cell["maker"]), "clean", "", float(cell["yaw"]), Vector2i(int(cell["w"]), int(cell["h"])), false, {}, plan)
	view.pitch = float(cell["pitch"])
	root.add_child(view)
	_live.append([view, cell, 0])


func _tick() -> void:
	while _live.size() < LANES and not _cells.is_empty():
		_start(_cells.pop_front())
	for lane in _live.duplicate():
		lane[2] += 1
		if lane[2] < SETTLE:
			continue
		if (lane[0] as MechView3D).get_texture().get_image().save_png(str(lane[1]["out"])) == OK:
			_saved += 1
		(lane[0] as MechView3D).queue_free()
		_live.erase(lane)
	if _live.is_empty() and _cells.is_empty():
		print("mount_shot: %d cells" % _saved)
		quit(0)
