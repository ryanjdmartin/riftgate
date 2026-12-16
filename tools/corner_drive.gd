extends SceneTree
## What a walker's legs are and what one of the map's cornering moves asks of them, for tools/corner_model.py
## (the model behind planned footfalls: the bible's cadence row): each upright leg's hip, knee, ankle and
## the middle of its sole's cycle in the body's own frame, its ankle's limits, its gait's stride and the
## share of a cycle each foot stands, and the move itself a frame at a time (speed, aim and turn as Map3D
## drives MechRig.drive): three steps north, then north-east and south-east, the hangar's Route's first
## move, on hexes fitted to the machine as the map fits them.
##   perl -e 'alarm 300; exec @ARGV' godot --headless --path . -s tools/corner_drive.gd -- polar_bear,clydesdale [--fit 1.2]
## Writes build/corner/<id>.json. --fit overrides the map's fit for the machine's class (Map3D.SIZE_FIT).

const MOVE := [90.0, 90.0, 90.0, 30.0, -30.0]   # degrees, 0 east and 90 north


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var fit_arg := -1.0
	for i in range(args.size()):
		if args[i] == "--fit" and i + 1 < args.size():
			fit_arg = float(args[i + 1])
	DirAccess.make_dir_recursive_absolute("res://build/corner")
	var chassis: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/chassis.json"))
	for id in (args[0] as String).split(","):
		var entry := _find(chassis, id)
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		var rig := MechRig.new()
		rig.setup(model, id, model, 2)
		var plan: Array = rig._square_plan("main")
		var inv := rig.body.transform.affine_inverse()
		var legs: Array = []
		for p in plan:
			var trio: Array = p["trio"]
			var at := func(jn: String) -> Array:
				var v: Vector3 = inv * rig._in_model(rig.joints[jn]).origin
				return [v.x, v.y, v.z]
			var mid: Vector3 = p["mid"]
			var downs: Array = p["downs"]
			var lim: Dictionary = (rig.meta[trio[2]] as Dictionary).get("limits", {})
			legs.append({"name": trio[2], "hip": at.call(trio[0]), "knee": at.call(trio[1]), "ankle": at.call(trio[2]),
				"mid": [mid.x, mid.y, mid.z], "upright": int(p["side"]) == 2, "duty": float(downs.count(true)) / float(downs.size()),
				"lift": float((p["lifts"] as Array)[0]) if not (p["lifts"] as Array).is_empty() else 0.0,
				"yaw": lim.get("yaw", [0.0, 0.0]), "roll": lim.get("roll", [0.0, 0.0])})
		var box := AABB()
		var first := true
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if m.mesh == null:
				continue
			var b: AABB = rig._in_model(m) * m.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var widest := maxf(box.size.x, box.size.z)
		var fit := fit_arg if fit_arg > 0.0 else Map3D.fit_for(str(entry.get("size", "heavy")))
		var step := sqrt(3.0) * widest / (2.0 * fit)
		var top := MechRig.map_speed(widest, int(entry.get("movespeed", 3)), fit)
		var centres: Array = [Vector2.ZERO]
		for deg in MOVE:
			centres.append((centres[-1] as Vector2) + Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg))) * step)
		var path := MovePath.build(centres, top, float(rig.move.get("accel", MovePath.ACCEL_DEFAULT)))
		var facing := PI * 0.0   # north: -z
		var vel := 0.0
		var frames: Array = []
		var t := 0.0
		var was := 0.0
		while t < path.duration:
			t += 1.0 / 60.0
			var a: Array = path.at(t)
			var tan: Vector2 = a[1]
			var heading := atan2(-tan.x, -tan.y) if tan.length() > 1e-6 else facing
			var turned := Map3D.turn_toward(facing, vel, heading, Map3D.SLIDE_RATE_SNAP, 1.0 / 60.0)
			facing = turned.x
			vel = turned.y
			var along := float(a[3])
			frames.append([(along - was) * 60.0, wrapf(heading - facing, -PI, PI), vel])
			was = along
		var out := {"id": id, "size": entry.get("size", ""), "movespeed": entry.get("movespeed", 0), "widest": widest, "fit": fit,
			"step": step, "top": top, "stride": float(rig.gait.get("stride", 40.0)), "legs": legs, "frames": frames}
		var f := FileAccess.open("res://build/corner/%s.json" % id, FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
		print("%s: %d legs, step %.1f, top %.1f, stride %.1f, %d frames" % [id, legs.size(), step, top, out["stride"], frames.size()])
		model.free()
	quit()


## The chassis entry of an id, wherever the file keeps it.
func _find(o: Variant, id: String) -> Dictionary:
	if o is Dictionary:
		if str((o as Dictionary).get("id", "")) == id and (o as Dictionary).has("movespeed"):
			return o
		for v in (o as Dictionary).values():
			var got := _find(v, id)
			if not got.is_empty():
				return got
	elif o is Array:
		for v in o:
			var got := _find(v, id)
			if not got.is_empty():
				return got
	return {}
