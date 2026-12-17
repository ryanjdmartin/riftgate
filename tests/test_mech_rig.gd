extends TestCase

## The rig (MechRig): a machine's joints read from its model and its sidecar, the idle acts
## picked and played, the limits, the strikes. Headless: the models instantiate without a
## renderer, so the joints' nesting and the sidecars are checked against the real files;
## only the drawing needs a window.

## Every machine these tests walk: content's own, each whose model is built (TestCase.built_machines).
var _machines: Array = built_machines()


func _rig_for(model_id: String, seed_value: int = 1) -> Array:
	var scene: PackedScene = load("res://art/models/%s.glb" % model_id)
	var model: Node3D = scene.instantiate()
	var rig := MechRig.new()
	rig.setup(model, model_id, model, seed_value)
	return [rig, model]


func test_authored_axes_become_the_nodes_euler() -> void:
	assert_eq(MechRig.axis_for("turret_l"), "yaw", "a turret traverses about up")
	assert_eq(MechRig.axis_for("caster_fl"), "yaw", "a caster swings about up")
	assert_eq(MechRig.axis_for("steer_fr"), "yaw", "a steering knuckle too")
	assert_eq(MechRig.axis_for("head"), "yaw", "a head turns")
	assert_eq(MechRig.axis_for("shoulder_l"), "pitch", "a limb swings about the axle line")
	assert_eq(MechRig.axis_for("wheel_rl"), "pitch", "a wheel spins about the axle line")
	assert_eq(MechRig.axis_vector("pitch"), Vector3(1, 0, 0), "pitch is the node's x")
	assert_eq(MechRig.axis_vector("yaw"), Vector3(0, 1, 0), "yaw is the node's y")
	assert_eq(MechRig.axis_vector("roll"), Vector3(0, 0, -1), "roll is about forward, which came through as -z")
	var e := MechRig.euler_of(Vector3(90.0, 0.0, 10.0))
	assert_true(is_equal_approx(e.x, PI / 2.0) and is_equal_approx(e.z, -deg_to_rad(10.0)), "degrees to radians, roll flipped")
	assert_eq(MechRig.offset_of(Vector3(1.0, 2.0, 3.0)), Vector3(1.0, 3.0, -2.0), "a slide: right stays, up becomes y, forward becomes -z")


func test_limits_clamp_only_the_axes_they_name() -> void:
	var lim := {"yaw": [0.0, 110.0]}
	assert_eq(MechRig.clamp_degrees(Vector3(5.0, -40.0, 3.0), lim), Vector3(5.0, 0.0, 3.0), "an outward-only turret never turns in")
	assert_eq(MechRig.clamp_degrees(Vector3(5.0, 200.0, 3.0), lim), Vector3(5.0, 110.0, 3.0), "and stops at its stop")
	assert_eq(MechRig.clamp_degrees(Vector3(99.0, 0.0, 0.0), {}), Vector3(99.0, 0.0, 0.0), "no limits, no clamp")


func test_sampling_rests_at_both_ends_and_eases_between_keys() -> void:
	var keys := [[1.0, 10.0], [2.0, 10.0]]
	assert_eq(MechRig.sample(keys, 0.0, 3.0), [0.0], "rest at the start")
	assert_eq(MechRig.sample(keys, 1.0, 3.0), [10.0], "the first key")
	assert_eq(MechRig.sample(keys, 1.5, 3.0), [10.0], "held between equal keys")
	assert_eq(MechRig.sample(keys, 3.0, 3.0), [0.0], "rest again at the end")
	assert_eq(MechRig.sample(keys, 9.0, 3.0), [0.0], "and after it")
	var mid: float = MechRig.sample(keys, 0.5, 3.0)[0]
	assert_true(is_equal_approx(mid, 5.0), "halfway up the ramp: 5")
	var quarter: float = MechRig.sample(keys, 0.25, 3.0)[0]
	assert_true(quarter < 2.5, "smooth: slow off the mark (%f)" % quarter)
	var lin: float = MechRig.sample(keys, 0.25, 3.0, "linear")[0]
	assert_true(is_equal_approx(lin, 2.5), "linear: a straight ramp")
	# A wheel's last key at the act's end never unwinds: the end is that key, not rest.
	var spin := [[0.3, 0.0], [2.6, -360.0]]
	assert_eq(MechRig.sample(spin, 2.6, 2.6), [-360.0], "a whole turn at the end stays a whole turn")
	var wide := [[1.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0]]
	assert_eq(MechRig.sample(wide, 1.0, 2.0), [1.0, 2.0, 3.0, 4.0, 5.0, 6.0], "seven-wide keys sample six values")
	assert_eq(MechRig.sample([[1.0, 4.0]], 1.0, 2.0).size(), 1, "a two-wide key samples one")


func test_every_sidecar_names_joints_the_model_has_and_several_acts() -> void:
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		assert_true(not side.is_empty(), "%s has a rig sidecar" % id)
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		var side_joints: Dictionary = side.get("joints", {})
		for name in side_joints.keys():
			assert_true(rig.joints.has(name), "%s: the sidecar's joint %s is in the model" % [id, name])
			var parent := str(side_joints[name].get("parent", ""))
			if not parent.is_empty():
				assert_eq(rig.joint_of(rig.joints[name]), parent, "%s: %s nests under %s" % [id, name, parent])
			assert_true(str(side_joints[name].get("axis", "")) in ["pitch", "yaw", "roll"], "%s: %s has an axis" % [id, name])
		for name in rig.joints.keys():
			assert_true(side_joints.has(name), "%s: the model's joint %s is in the sidecar" % [id, name])
		var acts: Array = side.get("acts", [])
		assert_true(acts.size() >= 2, "%s has several acts (Ryan, 2 October: a requirement), got %d" % [id, acts.size()])
		var names := {}
		for a in acts:
			assert_true(float(a.get("duration", 0.0)) > 0.0, "%s: act %s lasts" % [id, a.get("name", "?")])
			assert_false(names.has(a["name"]), "%s: act names are unique (%s)" % [id, a["name"]])
			names[a["name"]] = true
			for jn in a.get("tracks", {}).keys():
				assert_true(rig.joints.has(jn), "%s: act %s keys joint %s, which the model has" % [id, a["name"], jn])
				for key in a["tracks"][jn]:
					assert_true((key as Array).size() == 7, "%s: a track key is seven wide" % id)
					var deg := Vector3(float(key[1]), float(key[2]), float(key[3]))
					var lim: Dictionary = side_joints[jn].get("limits", {})
					assert_eq(MechRig.clamp_degrees(deg, lim), deg, "%s: act %s keeps %s inside its limits at t=%s" % [id, a["name"], jn, key[0]])
		assert_true(rig.alive(), "%s: a rig with acts is alive" % id)
		pair[1].free()


func test_the_glow_parts_name_lit_meshes_in_every_model() -> void:
	# Headless, the materials are not applied, so the lit surfaces cannot be found by their
	# emission; the names at least must be meshes in the model, or sockets and joints.
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		for part in side.get("glow_parts", []):
			var tag := MechRig.parse_tag(str(part))
			if tag.size() == 2:
				assert_true((rig.joints.has(tag[1]) if tag[0] == "joint" else rig.hardpoints.has(tag[1])), "%s: glow group %s exists" % [id, part])
			else:
				var found := false
				for mi in model.find_children("*", "MeshInstance3D", true, false):
					if MechRig.labelled(str(mi.name), str(part)):
						found = true
						break
				assert_true(found, "%s: a mesh labelled %s carries the glow (the label whole, never a prefix)" % [id, part])
		model.free()


func test_a_standing_glow_holds_its_light_and_a_flare_rises_past_it() -> void:
	var rig := MechRig.new()
	var lit := StandardMaterial3D.new()
	lit.emission_energy_multiplier = 2.0
	rig._standing[lit] = 5.0
	rig._light_to(lit, MechRig._rest_of(lit), 1.0)
	assert_true(absf(lit.emission_energy_multiplier - 2.0 * MechRig.light(5.0)) < 0.0001, "at rest it holds its standing glow")
	rig._light_to(lit, MechRig._rest_of(lit), 9.0)
	assert_true(absf(lit.emission_energy_multiplier - 2.0 * MechRig.light(9.0)) < 0.0001, "an act's flare rises past it")
	assert_true(absf(MechRig._rest_of(lit) - 2.0) < 0.0001, "its rest is kept under the raised light")


func test_a_halo_names_only_parts_a_glow_lights() -> void:
	# A part a glow lights, or a lit part a launch carries, which its flight lights (the Swallowtail's
	# flare stars: lowforge's launch()).
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var halo = side.get("halo", [])
		assert_true(halo is Array, "%s: the halo is a list of parts" % id)
		var flown := []
		if not (side.get("launches", {}) as Dictionary).is_empty():
			var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
			for rows in (side["launches"] as Dictionary).values():
				for l in rows:
					var n := model.find_child(str(l.get("node", "")), true, false)
					for mi in (n.find_children("*", "MeshInstance3D", true, false) if n != null else []):
						flown.append(str(mi.name))
			model.free()
		for entry in (halo if halo is Array else []):
			var p = entry[0] if entry is Array else entry
			var lit := (side.get("glow_parts", []) as Array).has(p)
			var carried := flown.any(func(f): return MechRig.labelled(f, str(p)))
			assert_true(lit or carried, "%s: the halo's %s is a part a glow lights or a launch carries" % [id, p])


func test_a_halo_closes_round_a_flat_part_and_shows_only_as_its_light_climbs() -> void:
	# Each corner of the shell takes the sum of the faces meeting there, so a flat-shaded box's
	# shell grows out along its diagonals, closed, never split open along its edges.
	var box := ArrayMesh.new()
	box.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	var shell := MechRig._halo_mesh(box, 0).surface_get_arrays(0)
	var verts: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = shell[Mesh.ARRAY_NORMAL]
	var out := 0
	for i in range(verts.size()):
		if normals[i].dot(verts[i].normalized()) > 0.999:
			out += 1
	assert_true(verts.size() >= 24, "a box's shell keeps its faces' corners")
	assert_eq(out, verts.size(), "every corner of a box's shell points straight out from its middle")
	# A flat part's shell spreads round its rim, never floating off its face: a quad's corners lean
	# outward in its plane as well as off it.
	var quad := ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, QuadMesh.new().get_mesh_arrays())
	var flat := MechRig._halo_mesh(quad, 0).surface_get_arrays(0)
	var fv: PackedVector3Array = flat[Mesh.ARRAY_VERTEX]
	var fn: PackedVector3Array = flat[Mesh.ARRAY_NORMAL]
	var leaning := 0
	for i in range(fv.size()):
		if fn[i].dot(Vector3(fv[i].x, fv[i].y, 0.0).normalized()) > 0.5 and absf(fn[i].z) > 0.3:
			leaning += 1
	assert_eq(leaning, fv.size(), "every corner of a flat quad's shell leans out round its rim")
	# At rest a lit part wears no halo; it fades in as the part's light climbs over its rest,
	# whole at HALO_FULL rests over, burning at the part's own light.
	var rig := MechRig.new()
	var lit := StandardMaterial3D.new()
	var halo := ShaderMaterial.new()
	halo.shader = MechRig.HALO_SHADER
	rig._halos[lit] = [halo]
	rig._light_to(lit, 2.0, 1.0)
	assert_eq(halo.get_shader_parameter("presence"), 0.0, "no halo at rest")
	rig._light_to(lit, 2.0, 1.0 + MechRig.HALO_FULL / 2.0)
	assert_true(absf(float(halo.get_shader_parameter("presence")) - 0.5) < 0.001, "half a halo halfway to full")
	rig._light_to(lit, 2.0, 1.0 + MechRig.HALO_FULL * 3.0)
	assert_eq(halo.get_shader_parameter("presence"), 1.0, "a whole halo past full")
	assert_true(absf(float(halo.get_shader_parameter("light")) - lit.emission_energy_multiplier) < 0.0001, "the halo burns at its part's light")


func test_a_halo_is_drawn_toward_the_eye_unless_its_part_names_its_own_distance() -> void:
	# A part in a slot glows out over its walls; a part standing proud of a thin plate names nought,
	# so its halo never shows through the plate when it faces away.
	var rig := MechRig.new()
	rig.model = Node3D.new()
	var shells := {}
	for part in ["slot", "puck"]:
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = BoxMesh.new()
		var lit := StandardMaterial3D.new()
		lit.emission_enabled = true
		mi.set_surface_override_material(0, lit)
		rig.model.add_child(mi)
		shells[part] = mi
	rig._setup_halos({"halo": ["slot", ["puck", 1.0, 0.0]]})
	for part in shells.keys():
		var worn: Array = (shells[part] as Node).find_children("halo", "MeshInstance3D", false, false)
		assert_eq(worn.size(), 1, "the %s wears one halo" % part)
		if worn.size() == 1:
			var ahead := float(((worn[0] as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("ahead"))
			assert_eq(ahead, MechRig.HALO_AHEAD if part == "slot" else 0.0, "the %s's halo is drawn its distance toward the eye" % part)
	rig.model.free()   # the rig is RefCounted and goes with its last reference


func test_only_the_weapon_that_fired_kicks_after_its_aim() -> void:
	# The Prairie Dog's twin autoguns ride its turret; its other mounts sit on the chassis.
	var pair := _rig_for("prairie_dog")
	var rig: MechRig = pair[0]
	rig.strike(true, ["turret"], Vector3.ZERO, 0.1)
	for st in rig._strikes:
		assert_eq(str(st["joint"]), "turret", "only the joint carrying the weapon that fired kicks")
	assert_false(rig._strikes.is_empty(), "and it does kick")
	assert_eq(MechRig._strike_envelope(rig._strikes[0]), 0.0, "held while the machine turns onto its target")
	rig._step(0.15)
	assert_true(MechRig._strike_envelope(rig._strikes[0]) > 0.0, "then the blow")
	assert_eq(rig.aim_joint_over(rig.hardpoints[1]), "turret", "the turret aims the gun on it")
	assert_eq(rig.aim_joint_over(rig.hardpoints[2]), "", "a gun on the chassis aims by nothing")
	pair[1].free()
	# A fixed gun whose business end rides a joint carrying no mount (the Badger's fragmenter on its
	# wrist) still kicks when it fires, since the strike names that joint; an unnamed shot leaves it.
	var checked := 0
	for f in DirAccess.get_files_at("res://art/models"):
		if not f.ends_with(".rig.json"):
			continue
		var model_id := f.trim_suffix(".rig.json")
		var side := MechRig.load_sidecar(model_id)
		var fx = side.get("fx", {})
		if not (fx is Dictionary) or (fx as Dictionary).is_empty():
			continue
		pair = _rig_for(model_id)
		rig = pair[0]
		var nodes := MechView3D.fx_of(pair[1], side)
		for cid in nodes.keys():
			var owner := rig.joint_of(nodes[cid])
			var carries := owner.is_empty()
			for n in rig.hardpoints.keys():
				if rig.joint_of(rig.hardpoints[n]) == owner:
					carries = true
			if carries:
				continue
			rig._strikes.clear()
			rig.strike(true)
			assert_true(rig._strikes.filter(func(st) -> bool: return str(st["joint"]) == owner).is_empty(), "%s: a shot naming no joint kicks only those carrying mounts, never %s" % [model_id, owner])
			rig._strikes.clear()
			rig.strike(true, [owner])
			assert_eq(rig._strikes.filter(func(st) -> bool: return str(st["joint"]) == owner).size(), 1, "%s: its %s kicks the %s carrying it, mount or none" % [model_id, cid, owner])
			checked += 1
		pair[1].free()
	assert_true(checked > 0, "some fixed gun rides a joint carrying no mount")
	pair = _rig_for("polar_bear")
	rig = pair[0]
	assert_eq(rig.aim_joint_over(rig.hardpoints[1]), "", "a quad's port guns never turn to aim (Ryan: don't bother)")
	pair[1].free()
	pair = _rig_for("nemesis")
	rig = pair[0]
	assert_eq(rig.aim_joint_over(rig.hardpoints[2]), "waist", "past the shoulder's elevation, the waist")
	rig.aim("waist", 20.0, 1.0)
	rig._step(MechRig.AIM_UP + 0.05)
	rig._pose()
	var turned := rad_to_deg(rig.joints["waist"].rotation.y - rig._rest["waist"].y)
	assert_true(absf(turned - 20.0) < 1.0, "the waist turns its aim to the left (%.1f)" % turned)
	rig._step(1.0 + MechRig.AIM_DOWN)
	assert_true(rig._aim.is_empty(), "and lets it go once the blow has landed")
	pair[1].free()


func test_a_fixed_weapon_fires_with_a_slice_of_its_own_act() -> void:
	# Every firing a sidecar names is one of its chassis's fixed components, on an act it has, so a
	# renamed component or act fails here until the model follows.
	var db := ContentDB.load_default()
	var named := 0
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var fires = side.get("fires", {})
		var fixed: Array = db.chassis.get(id, {}).get("fixed", [])
		var acts := {}
		for a in side.get("acts", []):
			acts[str(a["name"])] = float(a.get("duration", 0.0))
		for cid in (fires as Dictionary).keys():
			named += 1
			assert_true(fixed.has(cid), "%s: %s fires with an act, and is one of its fixed weapons" % [id, cid])
			var slices: Array = fires[cid] if fires[cid] is Array else [fires[cid]]
			for f in slices:
				assert_true(acts.has(str(f["act"])), "%s: %s's act %s is one of its own" % [id, cid, f["act"]])
				assert_true(float(f["from"]) < float(f["to"]) and float(f["to"]) <= float(acts.get(str(f["act"]), 0.0)), "%s: %s's slice lies inside its act" % [id, cid])
				if f.has("blow"):
					assert_true(float(f["from"]) <= float(f["blow"]) and float(f["blow"]) <= float(f["to"]), "%s: %s's blow lies inside its slice" % [id, cid])
	assert_true(named >= 10, "the cheapest locked weapons fire with their acts (%d)" % named)
	# The slice plays from its start and ends at its end, cutting the act short.
	var pair := _rig_for("nemesis")
	var rig: MechRig = pair[0]
	var cid := str((rig.fires as Dictionary).keys()[0])
	var f: Dictionary = rig.fire_slice(cid)
	assert_true(rig.fire_act(cid), "the fixed weapon fires with its act")
	assert_eq(str(rig._current["name"]), str(f["act"]), "the act it names plays")
	assert_true(absf(rig._t - float(f["from"])) < 0.001, "from the slice's start")
	rig._step(float(f["to"]) - float(f["from"]) - 0.05)
	assert_false(rig._current.is_empty(), "through the slice")
	rig._step(0.1)
	assert_true(rig._current.is_empty(), "and no further than its end")
	assert_false(rig.fire_act("no_such_weapon"), "a weapon with no firing act strikes as before")
	pair[1].free()


func test_no_stock_gun_is_built_by_hand_and_every_aim_joint_turns() -> void:
	# Every stock component a mount carries wears its class, as a fitted one does (Ryan, 11
	# November: "There's no reason to keep hand build guns anywhere"), the class content gives
	# it, so it flares at its class's muzzles; a hidden mount shows nothing (the Cottonmouth's
	# guns inside its drum). A fixed weapon's named aim joint turns about its up axis.
	var db := ContentDB.load_default()
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var pins: Dictionary = side.get("pins", {})
		var shapes: Dictionary = side.get("stock_shapes", {})
		var hidden = side.get("hidden_pins", [])
		assert_false(side.has("muzzles"), "%s: no stock gun of its carries muzzles of its own" % id)
		for pin in pins.keys():
			var cid := str(pins[pin])
			if cid.is_empty() or (hidden is Array and (hidden as Array).has(pin)):
				continue
			var shape := str(db.components.get(cid, {}).get("shape", ContentDB.SHAPE_NONE))
			if shape.is_empty() or shape == ContentDB.SHAPE_NONE:
				continue
			assert_eq(str(shapes.get(pin, "")), shape, "%s: the stock %s on %s wears its class, never a part built by hand" % [id, cid, pin])
		var joints: Dictionary = side.get("joints", {})
		var aims: Dictionary = side.get("aims", {})
		for cid in aims.keys():
			assert_eq(str(joints.get(str(aims[cid]), {}).get("axis", "")), "yaw", "%s: %s aims with a joint that turns about its up axis" % [id, cid])


func test_the_nested_joints_the_bible_asked_for_are_in_the_models() -> void:
	var want := {
		"badger": [["elbow_l", "shoulder_l"], ["wrist_l", "elbow_l"], ["jaw_upper", "wrist_l"], ["jaw_lower", "wrist_l"], ["elbow_r", "shoulder_r"], ["wrist_r", "elbow_r"]],
		"clydesdale": [["head", ""], ["knee_fl", "hip_fl"], ["knee_hr", "hip_hr"], ["ankle_fl", "knee_fl"], ["ankle_hr", "knee_hr"], ["turret_1", "lift_1"], ["elev_1", "turret_1"], ["turret_5", "lift_5"], ["elev_5", "turret_5"]],
		"baboon": [["waist", ""], ["shoulder_l", "waist"], ["elbow_l", "shoulder_l"], ["wrist_l", "elbow_l"], ["ankle_l", "knee_l"], ["knee_l", "hip_l"], ["elev_r", "waist"]],
		"polar_bear": [["knee_fl", "hip_fl"], ["ankle_fl", "knee_fl"], ["ankle_hl", "knee_hl"], ["run_l", ""], ["run_r", ""], ["run_fl", ""], ["run_rack", ""], ["shutter_rl", ""], ["louvre_l1", ""], ["louvre_r3", ""], ["louvre_cl1", ""], ["louvre_cr4", ""], ["vent_pop_l", ""]],
		"wild_boar": [["elev", "turret"], ["plow", ""], ["elev_pod", ""]],
		"prairie_dog": [["wheel_fl", "steer_fl"], ["wheel_rl", ""], ["sensor", "chassis"], ["turret", "chassis"]],
		"dingo": [["wheel_fl", "caster_fl"], ["harpoon", "chassis"], ["turret_rack", "chassis"], ["elev_rack", "turret_rack"]],
		"buzzard": [["nacelle_l", ""], ["nacelle_r", ""]],
		"nemesis": [["waist", ""], ["shoulder_r", "waist"], ["elbow_r", "shoulder_r"], ["knee_l", "hip_l"], ["ankle_l", "knee_l"], ["ankle_r", "knee_r"], ["elev_shoulder", "waist"]],
		"ammit": [["waist", ""], ["shoulder_l", "waist"], ["hand_l", "elbow_l"], ["talon_l_out", "hand_l"], ["talon_r_mid", "hand_r"], ["talon_r_in", "hand_r"], ["elbow_l", "shoulder_l"], ["ankle_r", "knee_r"],
			["shoulder_low_r", ""], ["elbow_low_r", "shoulder_low_r"], ["hand_low_r", "elbow_low_r"], ["elev_l", "waist"]],
	}
	for id in want.keys():
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		for row in want[id]:
			assert_true(rig.joints.has(row[0]), "%s has joint %s" % [id, row[0]])
			if rig.joints.has(row[0]):
				assert_eq(rig.joint_of(rig.joints[row[0]]), row[1], "%s: %s hangs under '%s'" % [id, row[0], row[1]])
		pair[1].free()
	# The Clydesdale's batteries (Ryan, 11 November): each gun on its elevation, in its turret, on
	# the lift that sinks it, the first battery's and the second's alike.
	var pair := _rig_for("clydesdale")
	var rig: MechRig = pair[0]
	assert_eq(rig.joint_of(rig.hardpoints[1]), "elev_1", "a first-battery gun is on its elevation")
	assert_eq(rig.joint_of(rig.hardpoints[5]), "elev_5", "and a second-battery gun on its own")
	assert_eq(rig.joint_of(rig.joints["elev_1"]), "turret_1", "which nests in the turret")
	assert_eq(rig.joint_of(rig.joints["turret_1"]), "lift_1", "which rides the lift")
	pair[1].free()
	# The Dingo's launcher rides its roof gimbal (Ryan, 29 October): the socket on the elevation, in the yoke that turns.
	pair = _rig_for("dingo")
	rig = pair[0]
	assert_eq(rig.joint_of(rig.hardpoints[1]), "elev_rack", "the Dingo's launcher elevates on its gimbal")
	pair[1].free()
	# The lower pair of the Ammit's arms never swing on a blow; the upper pair do.
	pair = _rig_for("ammit")
	rig = pair[0]
	assert_true(bool(rig.meta["shoulder_l"]["swing"]), "the Ammit's upper arm swings")
	assert_false(bool(rig.meta["shoulder_low_l"]["swing"]), "its planted lower arm does not")
	pair[1].free()


func test_a_form_is_held_while_set_and_let_go_after() -> void:
	# A pose a model holds while its machine carries the status of the same name (the
	# Polar Bear's seal: its guns sink and its irises shut): it turns in when set, no act
	# starts while it turns, held it plays its own acts if it has any and otherwise none that
	# moves a joint it holds, and letting it go brings them home.
	var with_form := ""
	for id in _machines:
		if not (MechRig.load_sidecar(id).get("forms", {}) as Dictionary).is_empty():
			with_form = id
			break
	assert_false(with_form.is_empty(), "a model holds a form")
	var pair := _rig_for(with_form)
	var rig: MechRig = pair[0]
	var name := str(rig.forms.keys()[0])
	var held: Dictionary = rig.forms[name]["curves"]
	assert_false(held.is_empty(), "%s: the form holds joints" % with_form)
	var rest := {}
	for jn in held.keys():
		if jn != MechRig.BODY:
			rest[jn] = [(rig.joints[jn] as Node3D).position, (rig.joints[jn] as Node3D).rotation]
	rig.set_form(name, true)
	assert_true(rig.form_held(name), "set, it is held")
	rig.tick(0.1)
	assert_true(rig.choose().is_empty(), "%s: no act starts while the form turns" % with_form)
	rig.tick(float(rig.forms[name]["duration"]) + 0.5)
	for jn in held.keys():
		if jn == MechRig.BODY:
			continue
		var j: Node3D = rig.joints[jn]
		assert_true(j.position.distance_to(rest[jn][0]) > 0.5 or j.rotation.distance_to(rest[jn][1]) > 0.01, "%s: %s has turned to its held pose" % [with_form, jn])
	var own := {}
	for a in rig.forms[name]["acts"]:
		own[str(a["name"])] = true
	for i in range(30):
		var a := rig.choose()
		assert_false(a.is_empty(), "%s: held, it still plays" % with_form)
		if not own.is_empty():
			assert_true(own.has(str(a.get("name", ""))), "%s: held, it plays only the form's own acts (%s)" % [with_form, a.get("name", "?")])
		else:
			for jn in (a.get("tracks", {}) as Dictionary).keys():
				assert_false(held.has(jn), "%s: no act that moves a held joint is chosen (%s keys %s)" % [with_form, a.get("name", "?"), jn])
		rig.last_act = str(a.get("name", ""))
	rig.set_form(name, false)
	assert_false(rig.form_held(name), "let go, it is not held")
	rig.tick(float(rig.forms[name]["duration"]) + 0.3)
	for jn in held.keys():
		if jn == MechRig.BODY:
			continue
		assert_true((rig.joints[jn] as Node3D).position.distance_to(rest[jn][0]) < 0.05, "%s: %s is home once the form is let go" % [with_form, jn])
	var mine := {}
	for a in rig.acts:
		mine[str(a["name"])] = true
	for i in range(20):
		var a := rig.choose()
		assert_true(mine.has(str(a.get("name", ""))), "%s: let go, the machine's own acts are back (%s)" % [with_form, a.get("name", "?")])
		rig.last_act = str(a.get("name", ""))
	pair[1].free()


func test_an_offhands_armament_holds_its_slots_form_and_its_lunge_plays_over_it() -> void:
	# A model's forms named for an offhand's slot (offhand_<slot>: the Macaque's armament, 19
	# November) are held while its machine's offhand holds a form in that slot, whichever form a
	# branch has put there; each is a stance of the whole body (2 December) with acts of its own, the
	# Aile Booster's dash, its firing, among them.
	var u := Unit.mech(0, "Test", Vector2i.ZERO)
	var form := {"id": "test_blade", "slot": "sword", "name": "Test Blade", "description": "", "riders": [{"trigger": "static", "effect": "strike_again", "value": 50}]}
	Effects.hold_form(u, form)
	assert_eq(Effects.held_slot(u), "sword", "the slot of the form up")
	assert_true(MechRig.holds_form(u, "offhand_sword"), "its slot's form is held")
	assert_false(MechRig.holds_form(u, "offhand_rifle"), "and no other slot's")
	assert_false(MechRig.holds_form(Unit.mech(1, "Plain", Vector2i.ZERO), "offhand_sword"), "a machine with no offhand holds none")
	var side := MechRig.load_sidecar("macaque")
	var forms: Dictionary = side.get("forms", {})
	for slot in ["rifle", "sword", "shield"]:
		assert_true(forms.has("offhand_" + slot), "the Macaque holds its %s" % slot)
	var beams: Array = side.get("beams", [])
	for slot in ["sword", "shield"]:
		var lit: Array = []
		for g in forms["offhand_" + slot].get("glow", []):
			lit.append_array(g["parts"])
		assert_true(lit.any(func(p) -> bool: return beams.has(p)), "its %s's form lights a part made of light: %s" % [slot, str(lit)])
	var pair := _rig_for("macaque")
	var rig: MechRig = pair[0]
	rig.set_form("offhand_shield", true)
	rig.tick(float(rig.forms["offhand_shield"]["duration"]) + 0.3)
	assert_true(rig.act_set().any(func(a: Dictionary) -> bool: return str(a["name"]) == "dash"), "the dash plays over the held armament")
	assert_true(rig.fire_act("aile_booster"), "and is the booster's firing")
	pair[1].free()
	# A form's light holds a part made of light up while it is held, and lets it go with the form.
	var r := _boxed_rig()
	var boxed: MechRig = r[0]
	var kite := _lit_part(r, "kite")
	boxed._setup_beams({"beams": ["kite"]})
	boxed._setup_forms({"guard": {"duration": 0.4, "tracks": {}, "glow": [{"parts": ["kite"], "k": 14.0}]}})
	assert_false(kite.visible, "out at rest")
	boxed.set_form("guard", true)
	boxed.tick(0.7)
	assert_true(kite.visible, "up while its form is held")
	boxed.set_form("guard", false)
	boxed.tick(0.7)
	assert_false(kite.visible, "out once the form lets it go")
	(r[1] as Node).free()


func test_a_changed_armament_is_put_away_before_the_next_comes_out() -> void:
	# Ryan, 2 December: "when it switches offhands, make sure it fully retracts the current one before
	# putting out the next". The Macaque's stances turn together as one is held and the last let go, so
	# each stows its armament first as it turns out and puts it out last as it turns in: the rifle is run
	# back in before the blade lights, and the blade is out before the kite of light shows.
	var view := MechView3D.make("macaque", "aphelion", "clean", "", MechView3D.YAW_FRONT, Vector2i(64, 64), false, {}, [])
	var rig: MechRig = view.rig
	var lit := func(part: String) -> bool:
		for m in rig._lit_materials(part):
			for n in rig._beams.get(m, []):
				if (n as Node3D).visible:
					return true
		return false
	var rifle_out := func() -> bool:
		return (rig.joints["rifle_l"] as Node3D).position.distance_to(rig._rest_pos["rifle_l"]) > 0.2
	rig.set_form("offhand_rifle", true)
	rig.tick(float(rig.forms["offhand_rifle"]["duration"]) + 0.2)
	assert_true(rifle_out.call(), "held, the rifle is out")
	for change in [["offhand_sword", rifle_out, "blade_l", "the rifle", "the blade"], ["offhand_shield", lit.bind("blade_l"), "shield_l", "the blade", "the kite"]]:
		rig.set_form(str(change[0]), true)
		var gone_at := -1.0
		var shown_at := -1.0
		var t := 0.0
		while t < float(rig.forms[change[0]]["duration"]) + 0.2:
			rig.tick(1.0 / 60.0)
			t += 1.0 / 60.0
			if gone_at < 0.0 and not (change[1] as Callable).call():
				gone_at = t
			if shown_at < 0.0 and lit.call(str(change[2])):
				shown_at = t
		assert_true(gone_at > 0.0 and shown_at > gone_at, "%s is away (%.2f s) before %s shows (%.2f s)" % [change[3], gone_at, change[4], shown_at])
	view.free()


func test_a_held_forms_own_death_goes_in_place_of_the_models_and_rests() -> void:
	# A form may carry a death of its own (the Macaque's stances: it takes a knee from whichever it
	# stands in, Ryan, 2 December), played in place of the model's when the machine is lost holding it,
	# its tracks added to the pose the form holds; lost holding none, the model's own. Each lies on the
	# floor and rests on what touches it, the knee and the main hand's fist among it.
	var forms: Dictionary = MechRig.load_sidecar("macaque").get("forms", {})
	for name in ["", "offhand_rifle", "offhand_sword", "offhand_shield"]:
		var pair := _rig_for("macaque")
		var rig: MechRig = pair[0]
		if not name.is_empty():
			assert_true((forms[name] as Dictionary).has("death"), "%s carries a death of its own" % name)
			rig.set_form(name, true)
			rig.tick(float(rig.forms[name]["duration"]) + 0.2)
		rig.kill()
		var want: Dictionary = rig.forms[name]["death"] if not name.is_empty() else rig._own_death
		assert_true(is_same(rig.forms[MechRig.DEATH], want), "lost holding %s, it falls with %s" % [name if not name.is_empty() else "nothing", "that form's own death" if not name.is_empty() else "the model's own"])
		rig.tick(float(rig.forms[MechRig.DEATH]["duration"]) + 1.0)
		var r := rig.rest_of()
		var held: String = name if not name.is_empty() else "rest"
		assert_true(absf(float(r["low"])) < 0.005, "from %s it lies on the floor (%+.1f%%)" % [held, 100.0 * float(r["low"])])
		assert_true(float(r["margin"]) > 0.0, "from %s it rests on what touches (%s; %+.1f%%)" % [held, ", ".join(r["touching"]), 100.0 * float(r["margin"])])
		assert_true((r["touching"] as Array).has("elbow_r"), "from %s its main hand is down (%s)" % [held, ", ".join(r["touching"])])
		assert_true((r["touching"] as Array).has("knee_l") or (r["touching"] as Array).has("knee_r"), "from %s it is on a knee (%s)" % [held, ", ".join(r["touching"])])
		rig.revive()
		pair[1].free()


func test_the_macaques_dash_skims_the_floor_on_its_toes_under_its_boosters_plumes() -> void:
	# Ryan, 2 December, of the Macaque's movement: "a bit more of an aggressive stance, feet a bit more off
	# the ground (toes can skim it) and bigger booster flares from back and ankles". Under way its feet are
	# clear of the floor but for the toes skimming it, and its pack's boosters and its calves' burn as plumes.
	var plumed := {}
	for pl in MechRig.load_sidecar("macaque").get("plumes", []):
		plumed[str(pl["part"])] = true
	assert_true(plumed.has("booster_floor") and plumed.has("calf_booster_floor"), "the pack's boosters and the calves' burn as plumes (%s)" % ", ".join(plumed.keys()))
	var pair := _rig_for("macaque")
	var rig: MechRig = pair[0]
	var t := 0.0
	while t < 2.0:
		rig.drive(rig.top_speed, 0.0, 0.0, 1.0 / 60.0)
		t += 1.0 / 60.0
	var r := rig.rest_of(0.01)
	assert_true(float(r["low"]) > -0.004 and float(r["low"]) < 0.01, "under way its lowest point skims the floor (%+.2f%%)" % (100.0 * float(r["low"])))
	for jn in r["touching"]:
		assert_true(str(jn).begins_with("ankle_"), "only a foot comes near the floor (%s)" % ", ".join(r["touching"]))
	pair[1].free()


func test_off_the_field_the_macaques_idle_keeps_its_armaments_stowed() -> void:
	# Ryan, 3 December, of its stances off the field: "they all stay retracted on the map (meaning we don't
	# need to account for them in run animation)". With no stance held (the map, the hangar), none of its
	# own acts moves or lights an armament. Its armament is what its stances light, and the joints only some
	# of them move (the rifle and the fist that draws back for it).
	var side := MechRig.load_sidecar("macaque")
	var forms: Dictionary = side.get("forms", {})
	var stances := forms.keys().filter(func(n): return str(n).begins_with(MechRig.OFFHAND_FORM))
	var armament := {}
	var moved_by := {}
	for n in stances:
		for jn in (forms[n]["tracks"] as Dictionary).keys():
			moved_by[jn] = int(moved_by.get(jn, 0)) + 1
		for g in forms[n].get("glow", []):
			for part in g["parts"]:
				armament[str(part)] = true
	for jn in moved_by.keys():
		if int(moved_by[jn]) < stances.size():
			armament[str(jn)] = true
	assert_true(stances.size() == 3 and armament.size() >= 4, "its three stances hold its armaments (%s)" % ", ".join(armament.keys()))
	var acts: Array = side.get("acts", [])
	assert_true(not acts.is_empty(), "it idles off the field")
	for act in acts:
		for jn in (act.get("tracks", {}) as Dictionary).keys():
			assert_false(armament.has(str(jn)), "its %s moves no armament (%s)" % [act["name"], jn])
		for g in act.get("glow", []):
			for part in g["parts"]:
				assert_false(armament.has(str(part)), "its %s lights no armament (%s)" % [act["name"], part])


func test_a_held_form_lets_go_the_forms_it_releases() -> void:
	# A form may end others as it is held, as its status ends theirs (the Mole's burrow takes its
	# drill back: Burrowed lets Drill Out go, so the drill docks as it digs), and letting it go
	# holds none of them again.
	var id := ""
	var name := ""
	for m in _machines:
		var forms: Dictionary = MechRig.load_sidecar(m).get("forms", {})
		for f in forms.keys():
			if not (forms[f].get("releases", []) as Array).is_empty():
				id = m
				name = str(f)
				break
		if not id.is_empty():
			break
	assert_false(id.is_empty(), "a model's form releases another")
	var pair := _rig_for(id)
	var rig: MechRig = pair[0]
	var other := str(rig.forms[name]["releases"][0])
	assert_true(rig.forms.has(other), "%s: %s releases a form it has (%s)" % [id, name, other])
	rig.set_form(other, true)
	rig.tick(float(rig.forms[other]["duration"]) + 0.3)
	assert_true(rig.form_held(other), "%s: %s is held" % [id, other])
	rig.set_form(name, true)
	assert_true(rig.form_held(name), "%s: %s is held" % [id, name])
	assert_false(rig.form_held(other), "%s: holding %s lets %s go" % [id, name, other])
	rig.set_form(name, false)
	assert_false(rig.form_held(other), "%s: letting %s go holds nothing it released" % [id, name])
	pair[1].free()


func test_a_held_form_may_move_the_body_and_its_own_acts_play_over_it() -> void:
	# The sealed Polar Bear hunkers (Ryan, 29 October: "its base pose should be hunkered down
	# in a defensive position"): a form may carry the whole machine with it, and an act of
	# its own plays as an offset over that pose and ends back on it, never on the rest.
	var id := ""
	var name := ""
	for m in _machines:
		var forms: Dictionary = MechRig.load_sidecar(m).get("forms", {})
		for f in forms.keys():
			if not (forms[f].get("body", []) as Array).is_empty() and not (forms[f].get("acts", []) as Array).is_empty():
				id = m
				name = str(f)
	assert_false(id.is_empty(), "a model's form moves the body and carries acts of its own")
	var pair := _rig_for(id, 3)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	var base := model.position
	var base_rot := model.rotation
	rig.set_form(name, true)
	rig.tick(float(rig.forms[name]["duration"]) + 0.5)
	var held := model.position
	assert_true(held.distance_to(base) > 1.0 or model.rotation.distance_to(base_rot) > 0.01, "%s: held, the form moves the body (%s)" % [id, held])
	var a: Dictionary = rig.forms[name]["acts"][0]
	assert_true(rig.play(str(a["name"])), "%s: its own act plays" % id)
	assert_true(rig.in_act(), "and is playing")
	rig.tick(float(a["duration"]) + 2.5)
	assert_false(rig.in_act(), "%s: the act is over" % id)
	assert_true(model.position.distance_to(held) < 0.05, "%s: the act ends back on the held pose (%s, held %s)" % [id, model.position, held])
	rig.set_form(name, false)
	rig.tick(float(rig.forms[name]["duration"]) + 0.5)
	assert_true(model.position.distance_to(base) < 0.05 and model.rotation.distance_to(base_rot) < 0.001, "%s: let go, the body is home" % id)
	pair[1].free()


func test_a_gun_that_runs_in_its_port_kicks_back_along_its_line_and_never_turns() -> void:
	# Ryan, 29 October (the Polar Bear's weapons: "they should only move along their axis of
	# firing, in and out"): a joint given a line runs along it alone; every turn is held to
	# nothing, and a shot kicks it back along the line instead of pitching it.
	var checked := 0
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var lines := {}
		for jn in (side.get("joints", {}) as Dictionary).keys():
			if (side["joints"][jn].get("slide", []) as Array).size() == 3:
				lines[jn] = side["joints"][jn]["slide"]
		if lines.is_empty():
			continue
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var armed := {}
		for n in rig.hardpoints.keys():
			armed[rig.joint_of(rig.hardpoints[n])] = true
		rig.strike(true)
		rig.tick(0.05)
		for jn in lines.keys():
			var j: Node3D = rig.joints[jn]
			assert_true(j.rotation.is_equal_approx(rig._rest[jn]), "%s: %s never turns, a shot or not" % [id, jn])
			if not armed.has(jn):
				continue
			var line := MechRig.offset_of(Vector3(float(lines[jn][0]), float(lines[jn][1]), float(lines[jn][2])))
			var moved: Vector3 = j.position - rig._rest_pos[jn]
			assert_true(moved.length() > 0.3 and moved.normalized().dot(-line.normalized()) > 0.99, "%s: a shot kicks %s back along its line (%s against %s)" % [id, jn, moved, line])
			checked += 1
		rig.tick(1.0)
		for jn in lines.keys():
			assert_true((rig.joints[jn] as Node3D).position.distance_to(rig.home_position(jn)) < 0.01, "%s: %s runs home after the kick (ajar, where it stands ajar)" % [id, jn])
		pair[1].free()
	assert_true(checked > 0, "a gun that runs in its port is checked")


func test_acts_are_picked_at_random_and_never_twice_running() -> void:
	var pair := _rig_for("clydesdale", 5)
	var rig: MechRig = pair[0]
	var seen := {}
	var last := ""
	for i in range(60):
		var a := rig.choose()
		assert_ne(str(a["name"]), last, "never the same act twice running")
		last = str(a["name"])
		rig.last_act = last
		seen[last] = true
	assert_true(seen.size() >= 3, "the pilot gets round to several acts in sixty picks")
	# Two rigs of one machine on different seeds do not open with the same wait.
	var other := _rig_for("clydesdale", 99)
	assert_ne(rig._wait, (other[0] as MechRig)._wait, "out of step from the first act")
	pair[1].free()
	other[1].free()


func test_an_act_moves_its_joints_and_returns_them_to_rest() -> void:
	var pair := _rig_for("badger", 3)
	var rig: MechRig = pair[0]
	var jaw: Node3D = rig.joints["jaw_upper"]
	var rest := jaw.rotation
	assert_true(rig.play("test_claw"), "the Badger tests its claw")
	var duration := float(rig._current["duration"])
	var open_at := 0.0   # the act's first wide-open key, whatever the content says
	for key in rig._current["tracks"]["jaw_upper"]:
		if float(key[1]) > 30.0:
			open_at = float(key[0])
			break
	rig.tick(open_at + 0.25)   # the servo a moment behind the key
	assert_true(jaw.rotation.x > rest.x + deg_to_rad(30.0), "the fingers lift about the pin to open (%f)" % rad_to_deg(jaw.rotation.x - rest.x))
	assert_true((rig.joints["jaw_lower"] as Node3D).rotation.x < rest.x - deg_to_rad(30.0), "the tines drop")
	assert_true((rig.joints["shoulder_l"] as Node3D).rotation.x > deg_to_rad(10.0), "the boom lifts the claw")
	assert_true(is_zero_approx((rig.joints["shoulder_r"] as Node3D).rotation.x), "the other boom stands")
	rig.tick(duration - open_at + 2.0)   # past the end, and time for the servos to bring it home
	assert_true(jaw.rotation.is_equal_approx(rest), "back at rest after the act ends")
	assert_true(rig._servo.is_empty(), "every part home and still")
	assert_eq(rig.last_act, "test_claw", "remembered, so the next pick differs")
	pair[1].free()


func test_the_curve_runs_on_through_a_key_and_stops_only_to_turn_or_hold() -> void:
	# Ryan, 4 October, the third pass: a bank, a hard stop, a bank, a hard stop.
	var keys := [[1.0, 10.0], [2.0, 20.0], [3.0, 20.0], [4.0, -10.0]]
	var c := MechRig.curve(keys, 5.0)
	var speed := func(t: float) -> float: return (float(MechRig.curve_at(c, t + 0.001)[0]) - float(MechRig.curve_at(c, t - 0.001)[0])) / 0.002
	assert_true(float(speed.call(1.0)) > 5.0, "on its way up through 10 it keeps moving (%f a second)" % float(speed.call(1.0)))
	assert_true(absf(float(speed.call(2.0))) < 0.1, "it stops where it holds")
	assert_true(absf(float(speed.call(4.0))) < 0.1, "and where it turns back")
	var lo := 1e9
	var hi := -1e9
	var t := 0.0
	while t <= 5.0:
		var v := float(MechRig.curve_at(c, t)[0])
		lo = minf(lo, v)
		hi = maxf(hi, v)
		t += 0.01
	assert_true(hi <= 20.0 + 0.001 and lo >= -10.0 - 0.001, "and never runs past a key (%f to %f)" % [lo, hi])
	var cyc := MechRig.cycle_curve([[0.0, 0.0], [0.25, 10.0], [0.5, 20.0], [0.75, 10.0]])
	var across := (float(MechRig.curve_at(cyc, 0.26)[0]) - float(MechRig.curve_at(cyc, 0.24)[0])) / 0.02
	assert_true(across > 5.0, "a cycle runs on through a key too (%f)" % across)
	assert_true(is_equal_approx(float(MechRig.curve_at(cyc, 0.0)[0]), float(MechRig.curve_at(cyc, 0.9999)[0])) or absf(float(MechRig.curve_at(cyc, 0.0)[0]) - float(MechRig.curve_at(cyc, 0.9999)[0])) < 0.05, "and closes on itself")


func test_a_part_carries_its_weight_toward_what_the_act_asks() -> void:
	# The servos: a part lags its key, gives a touch past it, settles, and a heavier machine
	# lags more.
	var lags := []
	for heft in [0.08, 0.26]:
		var pair := _rig_for("clydesdale", 3)
		var rig: MechRig = pair[0]
		rig.heft = heft
		rig.acts = [{"name": "probe", "duration": 3.0, "ease": "smooth", "tracks": {"turret_1": [[0.6, 0.0, 30.0, 0.0, 0.0, 0.0, 0.0], [2.0, 0.0, 30.0, 0.0, 0.0, 0.0, 0.0]]}, "body": [], "glow": []}]
		var tr: Node3D = rig.joints["turret_1"]
		assert_true(rig.play("probe"), "a probe act")
		rig.tick(0.3)
		var wanted := float(MechRig.sample(rig.acts[0]["tracks"]["turret_1"], 0.3, 3.0)[1])
		var got := rad_to_deg(tr.rotation.y)
		assert_true(got < wanted and got > 0.0, "halfway up the ramp it is on its way but behind (%f of %f)" % [got, wanted])
		lags.append(wanted - got)
		var most := 0.0
		for i in range(90):
			rig.tick(1.0 / 60.0)
			most = maxf(most, rad_to_deg(tr.rotation.y))
		assert_true(most > 30.0 and most < 31.5, "it gives a touch past its mark and no more (%f)" % most)
		rig.tick(4.0)
		assert_true(is_zero_approx(tr.rotation.y), "and settles home once the act is over")
		pair[1].free()
	assert_true(float(lags[1]) > float(lags[0]) * 1.5, "a heavy machine lags its pilot more than a light one (%f against %f)" % [lags[1], lags[0]])


func test_every_turret_turns_slowly_not_far_and_pauses_before_turning_back() -> void:
	# Ryan, 4 October, the third pass: turret swivels too fast and wild. The builder refuses
	# an act that breaks the rule; this reads the sidecars to be sure none slipped through. A
	# turret whose model names a wider reach (the sidecar's `reach`: the Giant Petrel's quarters
	# swing to dead astern; Ryan, 14 November) is held to that, its slew and pause still the rule's.
	var slew := 35.0
	var pause := 0.6
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		for a in side.get("acts", []):
			for jn in a.get("tracks", {}).keys():
				if not str(jn).begins_with("turret"):
					continue
				var axis := ["pitch", "yaw", "roll"].find(str(side["joints"][jn]["axis"]))
				var reach := float(side["joints"][jn].get("reach", 70.0))
				assert_true(reach <= 180.0, "%s: %s's reach is at most a half turn" % [id, jn])
				var pts: Array = []
				if float(a["tracks"][jn][0][0]) > 0.0:
					pts.append([0.0, 0.0])
				for key in a["tracks"][jn]:
					pts.append([float(key[0]), float(key[1 + axis])])
				if float(pts[pts.size() - 1][0]) < float(a["duration"]):
					pts.append([float(a["duration"]), 0.0])
				var last_dir := 0
				var last_end := 0.0
				for i in range(pts.size()):
					assert_true(absf(float(pts[i][1])) <= reach + 0.001, "%s %s: %s within %s degrees" % [id, a["name"], jn, reach])
					if i == 0 or float(pts[i][1]) == float(pts[i - 1][1]):
						continue
					var dt := float(pts[i][0]) - float(pts[i - 1][0])
					var rate := absf(float(pts[i][1]) - float(pts[i - 1][1])) / dt
					assert_true(rate <= slew + 0.001, "%s %s: %s at %s degrees a second" % [id, a["name"], jn, rate])
					var dir := 1 if float(pts[i][1]) > float(pts[i - 1][1]) else -1
					if last_dir != 0 and dir != last_dir:
						assert_true(float(pts[i - 1][0]) - last_end >= pause - 0.001, "%s %s: %s pauses before turning back" % [id, a["name"], jn])
					last_dir = dir
					last_end = float(pts[i][0])


func test_a_body_track_moves_the_model_and_a_wheel_never_unwinds() -> void:
	var pair := _rig_for("prairie_dog", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	var base := model.position
	assert_true(rig.play("rev"), "the Prairie Dog revs")
	rig.tick(1.0)
	assert_true(model.position.z < base.z - 2.0, "it rolls forward (toward -z) a few units")
	var wheel: Node3D = rig.joints["wheel_fl"]
	assert_true(wheel.rotation.x < -1.0, "the wheels spin forward")
	var chassis: Node3D = rig.joints["chassis"]
	assert_true(chassis.position.y < rig._rest_pos["chassis"].y, "the body squats on its wheels")
	rig.tick(1.5)
	assert_true(wheel.rotation.x < -5.0 or is_equal_approx(fmod(wheel.rotation.x, TAU), 0.0), "at the end the wheel sits a whole turn on, not unwound")
	rig.tick(float(rig._current.get("duration", 0.0)) if not rig._current.is_empty() else 1.0)
	assert_true(model.position.is_equal_approx(base), "and the car is back on its hex")
	pair[1].free()


func test_a_whole_turn_in_an_act_comes_home_without_unwinding() -> void:
	# Ryan, 5 October: a loop, a barrel roll and a spin on the spot end a whole turn on, which
	# is the pose they started in; the rig takes every angle the short way home at the act's
	# end, so nothing spins back round.
	var pair := _rig_for("dingo", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	rig.acts = [{"name": "probe", "duration": 2.0, "ease": "smooth", "tracks": {}, "body": [[1.5, 0.0, 0.0, 0.0, 360.0, 0.0, 0.0], [2.0, 0.0, 0.0, 0.0, 360.0, 0.0, 0.0]], "glow": []}]
	assert_true(rig.play("probe"), "a whole turn")
	rig.tick(1.0)
	assert_true(rad_to_deg(model.rotation.y) > 90.0, "it is on its way round (%f)" % rad_to_deg(model.rotation.y))
	rig.tick(1.0)
	var most := 0.0
	for i in range(120):
		rig.tick(1.0 / 60.0)
		most = maxf(most, absf(rad_to_deg(model.rotation.y)))
	assert_true(most < 20.0, "and from the act's end it settles where it began, never turning back (%f)" % most)
	assert_true(is_zero_approx(model.rotation.y), "home")
	pair[1].free()


func test_an_act_may_be_for_one_place_and_may_carry_its_own_heft() -> void:
	# Ryan, 5 October: the Kite's loop and circle are for the map; a blow wants to be
	# sharper than a heavy machine's weight allows.
	var pair := _rig_for("clydesdale", 4)
	var rig: MechRig = pair[0]
	rig.acts = [{"name": "map_only", "duration": 1.0, "tracks": {}, "body": [], "glow": [], "places": ["map"]},
				{"name": "anywhere", "duration": 1.0, "tracks": {}, "body": [], "glow": []}]
	rig.place = "skirmish"
	for i in range(12):
		rig.last_act = ""
		assert_eq(str(rig.choose().get("name", "")), "anywhere", "the skirmish never picks a map-only act")
	rig.place = "map"
	var seen := {}
	for i in range(40):
		rig.last_act = ""
		seen[str(rig.choose().get("name", ""))] = true
	assert_true(seen.has("map_only") and seen.has("anywhere"), "the map picks either")
	var lags := []
	for h in [-1.0, 0.05]:
		rig.acts = [{"name": "probe", "duration": 3.0, "ease": "smooth", "tracks": {"turret_1": [[0.6, 0.0, 30.0, 0.0, 0.0, 0.0, 0.0], [2.0, 0.0, 30.0, 0.0, 0.0, 0.0, 0.0]]}, "body": [], "glow": []}]
		if h > 0.0:
			rig.acts[0]["heft"] = h
		rig.tick(5.0)
		assert_true(rig.play("probe"), "a probe")
		rig.tick(0.4)
		lags.append(30.0 * 0.4 / 0.6 - rad_to_deg((rig.joints["turret_1"] as Node3D).rotation.y))
		rig.tick(3.0)
	assert_true(float(lags[1]) < float(lags[0]) * 0.5, "an act with its own light heft follows its keys more closely (%f against %f)" % [lags[1], lags[0]])
	pair[1].free()


func test_limits_hold_a_one_way_mount_and_the_strike_kicks_the_way_it_may() -> void:
	var pair := _rig_for("clydesdale", 4)
	var rig: MechRig = pair[0]
	# A shot kicks the joint carrying its gun (the Clydesdale's elevations since its batteries, 11
	# November), toward the side its limits allow; no model's mount turns one way alone since its
	# outward-only turrets went, so two elevations are held to one side here.
	rig.meta["elev_1"]["limits"] = {"pitch": [0.0, 110.0]}
	rig.meta["elev_2"]["limits"] = {"pitch": [-110.0, 0.0]}
	var tr: Node3D = rig.joints["elev_2"]
	rig.strike(true)
	rig.tick(0.05)
	assert_true(tr.rotation.x < 0.0, "a mount that turns only down kicks down on a shot (%f)" % tr.rotation.x)
	var tl: Node3D = rig.joints["elev_1"]
	assert_true(tl.rotation.x > 0.0, "and one that turns only up, up")
	assert_true((rig.joints["elev_3"] as Node3D).rotation.x != 0.0, "a gun's elevation kicks")
	assert_true(is_zero_approx((rig.joints["hip_fl"] as Node3D).rotation.x), "a leg does not")
	rig.tick(1.0)
	assert_true(is_zero_approx(tr.rotation.x), "settled")
	rig.strike(false)
	rig.tick(0.1)
	assert_true(is_zero_approx(tr.rotation.x), "a melee blow leaves a gun's mount alone")
	assert_true(is_zero_approx((rig.joints["knee_fl"] as Node3D).rotation.x), "and the legs")
	pair[1].free()
	pair = _rig_for("badger", 4)
	rig = pair[0]
	rig.strike(false)
	rig.tick(0.1)
	assert_true((rig.joints["shoulder_l"] as Node3D).rotation.x < -deg_to_rad(10.0), "the Badger's booms slam on a blow")
	assert_true(is_zero_approx((rig.joints["elbow_l"] as Node3D).rotation.x), "from the shoulder; the elbow holds")
	pair[1].free()


func test_a_model_without_a_sidecar_has_no_acts_and_stands_still() -> void:
	var pair := _rig_for("shapes/barrel_minerva")
	var rig: MechRig = pair[0]
	assert_true(rig.acts.is_empty(), "a shape has no acts")
	assert_false(rig.alive(), "nothing to tick")
	rig.tick(1.0)
	pair[1].free()
	assert_eq(MechRig.load_sidecar("no_such_model"), {}, "no file, no sidecar")


func test_the_debug_switch_names_one_act() -> void:
	var pair := _rig_for("nemesis", 7)
	var rig: MechRig = pair[0]
	var named := str(rig.acts[rig.acts.size() - 1]["name"])   # whichever act the model lists last
	rig.debug = named
	for i in range(5):
		assert_eq(str(rig.choose()["name"]), named, "the named act, every time")
	rig.debug = "1"
	rig.last_act = named
	assert_ne(str(rig.choose()["name"]), named, "'1' is every act, back to back, still never twice running")
	pair[1].free()


func _drive(rig: MechRig, speed: float, seconds: float, aim: float = 0.0, turn: float = 0.0, step: float = 1.0 / 60.0) -> void:
	var t := 0.0
	while t < seconds:
		rig.drive(speed, aim, turn, step)
		t += step


func test_cycle_sampling_wraps() -> void:
	var keys := [[0.0, 14.0], [0.5, -14.0], [1.0, 14.0]]
	assert_eq(MechRig.sample_cycle(keys, 0.0), [14.0], "the start")
	assert_eq(MechRig.sample_cycle(keys, 0.5), [-14.0], "half way")
	assert_eq(MechRig.sample_cycle(keys, 1.0), [14.0], "a whole stride is the start again")
	assert_eq(MechRig.sample_cycle(keys, 1.5), [-14.0], "and it wraps")
	var partial := [[0.5, 0.0], [0.7, -30.0], [1.0, 0.0]]
	assert_eq(MechRig.sample_cycle(partial, 0.2), [0.0], "before the first key the track holds the last")
	var mid: float = MechRig.sample_cycle(partial, 0.6)[0]
	assert_true(mid < -5.0 and mid > -30.0, "between keys (%f)" % mid)


func test_a_long_frame_never_runs_every_wait_out_at_once() -> void:
	# A hitch (a screen opening) spends a frame's worth of the gap, not the whole of it, so
	# machines waiting different times still start at different times (Ryan, 7 October).
	var a := _rig_for("clydesdale", 3)
	var b := _rig_for("clydesdale", 4)
	var act := {"name": "nod", "duration": 0.5, "tracks": {}, "body": [], "glow": []}
	for r in [a[0], b[0]]:
		(r as MechRig).debug = ""
		(r as MechRig).acts = [act]
	(a[0] as MechRig)._wait = 1.0
	(b[0] as MechRig)._wait = 3.0
	(a[0] as MechRig).tick(5.0)
	(b[0] as MechRig).tick(5.0)
	assert_false((a[0] as MechRig).in_act() or (b[0] as MechRig).in_act(), "a five-second frame starts neither")
	for i in range(66):
		(a[0] as MechRig).tick(1.0 / 60.0)
		(b[0] as MechRig).tick(1.0 / 60.0)
	assert_true((a[0] as MechRig).in_act(), "the shorter wait runs out in ordinary frames")
	assert_false((b[0] as MechRig).in_act(), "and the longer one is still waiting")
	a[1].free()
	b[1].free()


func test_machines_set_up_together_open_one_after_another() -> void:
	# A screen's machines open in turn, OPEN_GAP apart at least, not at random over the first
	# gap (Ryan, 7 October). A place of the test's own; the debug switch off.
	MechRig._opening.erase("open_test")
	var waits := []
	var opens := []
	var models := []
	for i in range(4):
		var model: Node3D = (load("res://art/models/clydesdale.glb") as PackedScene).instantiate()
		var rig := MechRig.new()
		rig.place = "open_test"
		rig.setup(model, "clydesdale", model, i)
		models.append(model)
		if not rig.debug.is_empty():
			break
		waits.append(rig._wait)
		opens.append(Time.get_ticks_msec() / 1000.0 + rig._wait)   # when it opens, on the clock the spacing keeps
	for i in range(1, opens.size()):
		assert_true(float(opens[i]) >= float(opens[i - 1]) + MechRig.OPEN_GAP - 0.01, "each opens after the last (%s)" % str(opens))
	if not waits.is_empty():
		assert_true(float(waits[0]) <= MechRig.OPEN_FIRST, "and the first soon after the screen loads")
	MechRig._opening.erase("open_test")
	for m in models:
		m.free()


## A node's place in the model's own frame (the model root's parent), composed by hand: the
## models are never in a tree here.
func _in_model(node: Node3D, model: Node3D) -> Transform3D:
	var xf := node.transform
	var p := node.get_parent()
	while p != null and p != model.get_parent():
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


func test_a_walker_steps_and_settles() -> void:
	var pair := _rig_for("clydesdale", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	assert_true(not rig.gait.is_empty(), "the Clydesdale has a gait")
	var fl: Node3D = rig.joints["hip_fl"]
	var fr: Node3D = rig.joints["hip_fr"]
	_drive(rig, rig.top_speed, 0.6)
	assert_true(rig.moving, "under way")
	var widest := 0.0
	var left_leads := false
	var right_leads := false
	for i in range(60):
		rig.drive(rig.top_speed, 0.0, 0.0, 1.0 / 60.0)
		widest = maxf(widest, absf(fl.rotation.x))
		# Each side's hip swings ahead of the other's in turn (a hip need not swing either side
		# of its rest: the Clydesdale's, under forward knees, stays mostly ahead of it).
		left_leads = left_leads or fl.rotation.x - fr.rotation.x > deg_to_rad(10.0)
		right_leads = right_leads or fr.rotation.x - fl.rotation.x > deg_to_rad(10.0)
	assert_true(widest > deg_to_rad(10.0), "the hips swing (%f at the widest)" % rad_to_deg(widest))
	assert_true(left_leads and right_leads, "the other pair is half a stride behind")
	_drive(rig, 0.0, 1.0)
	assert_false(rig.moving, "stopped")
	assert_true(is_zero_approx(fl.rotation.x) and is_zero_approx(fr.rotation.x), "the legs settle to rest")
	assert_true(model.position.is_equal_approx(rig._body_rest_pos), "and the body")
	pair[1].free()


## The ends of a walker's planted limbs and what hangs below them (a toe), as the squaring keeps them.
func _square_feet(rig: MechRig) -> Array:
	var out: Array = []
	for p in rig._square_plan("main"):
		for jn in p["joints"]:
			var key := str(jn)
			if key == str(p["trio"][2]) or ((p["trio"] as Array).find(jn) < 0 and not key.begins_with("coxa") and not key.begins_with("yaw")):
				out.append(rig.joints[jn])
	return out


func test_a_walker_squares_up_as_it_stops() -> void:
	# The bible's walker row: a planted foot never slides. Off a move of the map's own (pulling away
	# and slowing to rest, MovePath), a foot down as the walker stops stays where it stands until it
	# lifts, none sinks into the floor, and each steps home under it, so it stands at rest a moment
	# later. The gait let go of slack had dragged its feet up to most of a stride, and into the floor.
	var walkers := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		var feet := _square_feet(rig)
		if feet.is_empty():
			model.free()
			continue
		walkers += 1
		rig.top_speed = 80.0
		var stride := float(rig.gait["stride"])
		for phase in [0.0, 0.37]:
			_drive(rig, 0.0, 2.0)
			rig._dist = phase * stride
			var rest := {}
			for f in feet:
				rest[f] = _in_model(f, model).origin
			var path := MovePath.build([Vector2.ZERO, Vector2(0.0, -80.0), Vector2(0.0, -160.0), Vector2(0.0, -240.0)], 80.0)
			var rows: Array = []   # [t, {foot: [height over rest, along the floor, across it]}]
			var t := 0.0
			var s_was := 0.0
			while t < path.duration + 2.0:
				t += 1.0 / 60.0
				var s := float(path.at(t)[3])
				rig.drive((s - s_was) * 60.0, 0.0, 0.0, 1.0 / 60.0)
				s_was = s
				var at := {}
				for f in feet:
					var p := _in_model(f, model).origin
					at[f] = [p.y - (rest[f] as Vector3).y, p.z - s, p.x]   # forward is -z: the ground runs back under it
				rows.append([t, at])
			for f in feet:
				var rise := 0.0
				for r in rows:
					rise = maxf(rise, float(r[1][f][0]))
				var touch := maxf(0.5, 0.12 * rise)
				var held: Variant = null   # where it stood as the walker stopped, while it stays down
				var dip := 0.0
				var slid := 0.0
				for r in rows:
					if float(r[0]) < path.duration:
						continue
					var h: Array = r[1][f]
					dip = minf(dip, float(h[0]))
					if float(h[0]) > touch:
						held = false
					elif held == null:
						held = Vector2(float(h[1]), float(h[2]))
					elif held is Vector2:
						slid = maxf(slid, (held as Vector2).distance_to(Vector2(float(h[1]), float(h[2]))))
				assert_true(slid < 0.5, "%s %s: a foot down as it stops stays put until it lifts (moved %.2f; start at %.2f of the stride)" % [id, f.name, slid, phase])
				assert_true(dip > -0.3, "%s %s: and never sinks into the floor (%.2f)" % [id, f.name, dip])
			assert_true(rig._square.is_empty(), "%s: squared up within two seconds of stopping" % id)
			for p in rig._square_plan("main"):
				for jn in p["joints"]:
					assert_true((rig.joints[jn] as Node3D).rotation.is_equal_approx(rig._rest[jn]), "%s: %s back at rest" % [id, jn])
		model.free()
	assert_true(walkers >= 8, "every walker squares up (%d)" % walkers)


func test_a_move_cut_short_squaring_up_takes_the_walk_back_smoothly() -> void:
	# Set off again before every foot is home: the squaring's pose gives way to the walk over
	# SQUARE_CUT, no joint turning in a frame more than the walk itself turns it.
	var pair := _rig_for("polar_bear", 2)
	var rig: MechRig = pair[0]
	rig.top_speed = 63.0
	_drive(rig, 63.0, 1.0)
	var walking := 0.0
	var was := {}
	for i in range(120):
		rig.drive(63.0, 0.0, 0.0, 1.0 / 60.0)
		for name in rig._gait_rot.keys():
			if was.has(name):
				walking = maxf(walking, ((rig._gait_rot[name] as Vector3) - (was[name] as Vector3)).length())
			was[name] = rig._gait_rot[name]
	_drive(rig, 0.0, 0.2)
	assert_false(rig._square.is_empty(), "squaring up a fifth of a second after it stopped")
	var cut := 0.0
	was = rig._gait_rot.duplicate()
	for i in range(30):
		rig.drive(63.0 * minf(1.0, float(i + 1) / 30.0), 0.0, 0.0, 1.0 / 60.0)
		if i == 0:
			assert_true(rig._square.is_empty() and rig._unsquare_t >= 0.0, "a move cuts it short, its pose giving way")
		for name in rig._gait_rot.keys():
			cut = maxf(cut, ((rig._gait_rot[name] as Vector3) - (was.get(name, Vector3.ZERO) as Vector3)).length())
			was[name] = rig._gait_rot[name]
	assert_true(cut <= walking, "no joint jumps as the walk takes back over (%.1f degrees a frame, the walk %.1f)" % [cut, walking])
	assert_true(rig._unsquare.is_empty(), "and the squaring's pose is gone")
	pair[1].free()


## Each planted limb's worst slide along the ground while it is down, over `seconds` from standing: the
## middle of what it stands on (_square_plan's soles), its place on the ground composed by hand as the
## map moves the machine. "set" sets off along a straight move of the map's own (MovePath), "spot" turns
## on the spot, and "corner" corners a stride and a half across at pace, a second after reaching it.
## Whether the rig stands on a limb of its gait's now: not on one its pivot stance holds off the floor.
func _stands_on(rig: MechRig, p: Dictionary) -> bool:
	return rig._square_plan("main").any(func(q: Dictionary) -> bool: return q["trio"] == p["trio"])


## What the rig's planting has a limb of its gait's at, nothing for one it does not stand on.
func _limb_state(rig: MechRig, p: Dictionary) -> Dictionary:
	var now: Array = rig._square_plan("main")
	for i in range(now.size()):
		if now[i]["trio"] == p["trio"] and rig._plants.has("limbs") and i < (rig._plants["limbs"] as Array).size():
			return rig._plants["limbs"][i]
	return {}


func _sole_slides(rig: MechRig, mode: String, seconds: float) -> Array:
	var plan: Array = rig._square_plan("main")
	rig.top_speed = 80.0
	_drive(rig, 0.0, 1.0)
	var rest: Array = plan.map(func(p: Dictionary) -> float: return rig._sole_low(p["sole"]))
	if mode == "corner":
		_drive(rig, 80.0, 1.0)
	var path := MovePath.build([Vector2.ZERO, Vector2(0.0, -80.0), Vector2(0.0, -160.0), Vector2(0.0, -240.0)], 80.0)
	var bend := 80.0 / (1.5 * float(rig.gait["stride"]))
	var ground := Transform3D()   # the machine's own frame on the ground: a point it carries is `ground *` it
	var rows: Array = []   # a frame: each limb's [height over where it stands at rest, place on the ground]
	var s_was := 0.0
	var t := 0.0
	while t < seconds:
		t += 1.0 / 60.0
		if mode == "set":
			var s := float(path.at(t)[3])
			rig.drive((s - s_was) * 60.0, 0.0, 0.0, 1.0 / 60.0)
			ground = ground * Transform3D(Basis(), Vector3(0.0, 0.0, s_was - s))   # forward is -z
			s_was = s
		elif mode == "spot":
			rig.drive(0.0, 0.0, 1.2, 1.0 / 60.0)
			ground = ground * Transform3D(Basis(Vector3.UP, 1.2 / 60.0), Vector3.ZERO)
		else:
			rig.drive(80.0, 0.0, bend, 1.0 / 60.0)
			ground = ground * Transform3D(Basis(Vector3.UP, bend / 60.0), Vector3(0.0, 0.0, -80.0 / 60.0))
		var row: Array = []
		for i in range(plan.size()):
			var mid := ground * rig._sole_mid(plan[i]["sole"])
			row.append([rig._sole_low(plan[i]["sole"]) - float(rest[i]) if _stands_on(rig, plan[i]) else INF, Vector2(mid.x, mid.z)])   # a limb its pivot stance holds stands on nothing
		rows.append(row)
	var out: Array = []
	for i in range(plan.size()):
		var rise := 0.0
		for r in rows:
			rise = maxf(rise, float(r[i][0]) if is_finite(float(r[i][0])) else 0.0)
		var touch := maxf(0.5, MechRig.SQUARE_TOUCH * rise)
		var held: Variant = null   # where it stood as it came down, while it stays down
		var slid := 0.0
		for r in rows:
			if float(r[i][0]) > touch:
				held = null
			elif held == null:
				held = r[i][1]
			else:
				slid = maxf(slid, (held as Vector2).distance_to(r[i][1]))
		out.append(slid)
	return out


func test_a_walker_sets_off_from_where_its_feet_stand() -> void:
	# Ryan, 3 December: "The feet sliding on takeoff from standstill is still pretty noticeable". A
	# walker sets off at the moment of its walk where its feet are nearest where they stand, wherever
	# its stride last stopped; as the walk comes in, a foot it has down stays where it stands and one it
	# lifts swings up from its place on the floor. The walk coming in had dragged them along the floor
	# by a twelfth to a quarter of the machine's size.
	var walkers := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if _square_feet(rig).is_empty():
			model.free()
			continue
		walkers += 1
		rig.top_speed = 80.0
		var stride := float(rig.gait["stride"])
		if rig._start_gait.is_empty():
			var starts: Array = []
			for at in [0.0, 0.37]:
				_drive(rig, 0.0, 2.0)
				rig._dist = at * stride
				rig.drive(40.0, 0.0, 0.0, 1.0 / 60.0)
				starts.append(fposmod((rig._dist + rig._main_offset) / stride, 1.0))
			assert_true(absf(float(starts[0]) - float(starts[1])) < 0.001, "%s: it sets off at the same moment of its walk wherever its stride stopped (%s)" % [id, str(starts)])
			_drive(rig, 0.0, 2.0)
		var slid := _sole_slides(rig, "set", 1.0)
		var plan: Array = rig._square_plan("main")
		for i in range(plan.size()):
			assert_true(float(slid[i]) < 0.05 * rig._size, "%s %s: a foot down as it sets off stays where it stands (moved %.2f, its size %.0f)" % [id, plan[i]["trio"][2], slid[i], rig._size])
		model.free()
	assert_true(walkers >= 8, "every walker sets off (%d)" % walkers)


func test_a_run_keeps_its_cadence_setting_off_and_stopping() -> void:
	# Ryan, 4 December, of the Cassowary: "kind of jumps before loping when going straight". A gait that
	# flies between its steps never steps slower than RUN_CADENCE of its cadence at full speed, its stride
	# shortening with the speed below that, so a move from rest to rest plays no flight slowed to a hop.
	# Played by its travel alone, it crouched over its first step and sprang from it, and stopping it hung
	# in the air with its feet up and floated down onto them.
	var runs := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if _square_feet(rig).is_empty() or not rig._runs():
			model.free()
			continue
		runs += 1
		rig.top_speed = 80.0
		var stride := float(rig.gait["stride"])
		var least := MechRig.RUN_CADENCE * rig.top_speed
		var plan: Array = rig._square_plan("main")
		_drive(rig, 0.0, 1.0)
		var rest: Array = plan.map(func(p: Dictionary) -> float: return rig._sole_low(p["sole"]))
		var path := MovePath.build([Vector2.ZERO, Vector2(0.0, -240.0)], rig.top_speed, float(rig.move.get("accel", MovePath.ACCEL_DEFAULT)), true, float(rig.move.get("decel", -1.0)))
		var s_was := 0.0
		var t := 0.0
		var was := -1.0   # its stride's count the last frame it moved
		var slowest := INF
		var off := 0.0
		while t < path.duration:
			t += 1.0 / 60.0
			var s := float(path.at(t)[3])
			var v := (s - s_was) * 60.0
			s_was = s
			rig.drive(v, 0.0, 0.0, 1.0 / 60.0, path.length() - s)
			var count := (rig._dist + rig._main_offset) / stride
			if v > 0.5:
				if was >= 0.0:
					slowest = minf(slowest, (count - was) * stride * 60.0)
				was = count
				off = maxf(off, absf(rig._blend - minf(1.0, v / least)))
		assert_true(slowest >= least - 0.01, "%s: it never steps slower than its least cadence (%.1f a second, at least %.1f)" % [id, slowest, least])
		assert_true(off < 0.02, "%s: its weight is the share of its stride its travel carries (off by %.3f)" % [id, off])
		var high := 0.0
		for i in range(plan.size()):
			high = maxf(high, rig._sole_low(plan[i]["sole"]) - float(rest[i]))
		assert_true(high < 0.02 * rig._size, "%s: it comes to a stop on its feet (one %.2f up, its size %.0f)" % [id, high, rig._size])
		# Setting off from a step round on the spot (its gait still down, test_a_run_steps_round_on_the_spot_a_foot_at_a_time),
		# its weight never falls as it comes up with the travel.
		_drive(rig, 0.0, 2.0)
		_drive(rig, 0.0, 0.5, 0.0, 1.2)
		var held := rig._blend
		var fell := 0.0
		s_was = 0.0
		t = 0.0
		while t < 0.4:
			t += 1.0 / 60.0
			var s := float(path.at(t)[3])
			rig.drive((s - s_was) * 60.0, 0.0, 0.0, 1.0 / 60.0, path.length() - s)
			s_was = s
			fell = maxf(fell, held - rig._blend)
			held = maxf(held, rig._blend)
		assert_true(fell < 0.001, "%s: setting off from a step round shortens nothing (fell %.3f)" % [id, fell])
		model.free()
	assert_true(runs >= 1, "the Cassowary runs (%d)" % runs)


func test_a_walker_turning_keeps_its_feet_or_steps_them() -> void:
	# Ryan, 3 December: "Is there any way to improve the cornering animations? Or the initial rotation
	# to the movement facing?" Turning on the spot and cornering at pace, a foot down stays where it
	# stands, carried with the ground, and one its limb cannot keep there steps on to where its walk
	# has it. The walk had dragged every foot round with the body: a third of the machine's size to
	# more than its whole size turning on the spot, up to a third of it cornering.
	var walkers := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if _square_feet(rig).is_empty():
			model.free()
			continue
		walkers += 1
		var plan: Array = rig._square_plan("main")
		for turn in [["spot", 0.15], ["corner", 0.08]]:
			var slid := _sole_slides(rig, turn[0], 1.5)
			for i in range(plan.size()):
				assert_true(float(slid[i]) < float(turn[1]) * rig._size, "%s %s, %s: a foot down keeps its place or steps (moved %.2f, its size %.0f)" % [id, plan[i]["trio"][2], turn[0], slid[i], rig._size])
			_drive(rig, 0.0, 2.0)
		model.free()
	assert_true(walkers >= 8, "every walker turns (%d)" % walkers)


func test_a_turn_on_the_spot_steps_at_its_strides_pace_and_stands_where_it_lands() -> void:
	# Ryan, 5 December, of the Whip Scorpion turning on the spot: "the rear inner legs jump into place". A
	# foot its limb cannot keep where it stands steps over its swing at the rate its stride goes now, as
	# its walk's own swings do: a turn on the spot's goes slowly, and the step had gone at full speed's,
	# the hind feet flicking round in a sixth of a second while its other legs stepped at a third of its
	# pace. And down where its gait has it, it stands: the step's last share had held it where its gait
	# has it, which the turn carries round, so it skidded as it landed.
	var walkers := 0
	var steps := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if _square_feet(rig).is_empty():
			model.free()
			continue
		walkers += 1
		rig.top_speed = 80.0
		var plan: Array = rig._square_plan("main")
		var stride := maxf(1.0, float(rig.gait["stride"]))
		_drive(rig, 0.0, 1.0)
		var rest: Array = plan.map(func(p: Dictionary) -> float: return rig._sole_low(p["sole"]))
		var ground := Transform3D()
		var stepping := {}   # a limb -> the frames it has been stepping
		var stood := {}   # a limb that stepped -> where it came down on the ground, while it stands
		var was := {}   # a limb -> where it was on the ground last frame
		for f in range(150):
			rig.drive(0.0, 0.0, 1.2, 1.0 / 60.0)
			ground = ground * Transform3D(Basis(Vector3.UP, 1.2 / 60.0), Vector3.ZERO)
			for i in range(plan.size()):
				var st: Dictionary = _limb_state(rig, plan[i])
				var mid := ground * rig._sole_mid(plan[i]["sole"])
				var at := Vector2(mid.x, mid.z)
				var down := rig._sole_low(plan[i]["sole"]) - float(rest[i]) <= 0.05   # on the floor: a step's last share held it there as it skidded
				if st.has("step"):
					if stepping.has(i) and down and was.has(i):
						assert_true((was[i] as Vector2).distance_to(at) < 0.25, "%s %s: a step never drags its foot along the floor (%.2f in a frame)" % [id, plan[i]["trio"][2], (was[i] as Vector2).distance_to(at)])
					stepping[i] = int(stepping.get(i, 0)) + 1
					stood.erase(i)
				elif stepping.has(i):
					if st.has("lock"):
						# Its swing at the rate its stride goes now, held between a squaring's step's least and
						# most, to the moment it comes down (SQUARE_LAND of it).
						var swing := clampf(float(plan[i]["swing"]) * stride / maxf(1.0, rig._cycle_rate), MechRig.SQUARE_STEP_MIN, MechRig.SQUARE_STEP_MAX)
						var frames := MechRig.SQUARE_LAND * swing * 60.0
						assert_true(float(stepping[i]) >= frames - 1.0, "%s %s: a step on the spot goes at its stride's pace (%d frames, its swing's %.1f)" % [id, plan[i]["trio"][2], stepping[i], frames])
						stood[i] = at
						steps += 1
					stepping.erase(i)
				elif stood.has(i):
					if st.has("lock") and not st.has("short"):
						assert_true((stood[i] as Vector2).distance_to(at) < MechRig.PLANT_MISS * rig._size, "%s %s: down from its step, it stands (moved %.2f)" % [id, plan[i]["trio"][2], (stood[i] as Vector2).distance_to(at)])
					else:
						stood.erase(i)
				was[i] = at
		model.free()
	assert_true(walkers >= 8, "every walker turns (%d)" % walkers)
	assert_true(steps >= 8, "and some step on the spot (%d)" % steps)


func test_a_pivot_stance_stands_on_the_limbs_it_leaves_down() -> void:
	# Ryan, 10 December, of the Baboon: "It can pick its hands up when it pivots and go full biped for that".
	# A walker whose gait has a pivot stance takes it to turn on the spot: the limbs the stance holds come off
	# the floor and stand on nothing, it steps round on the rest a foot at a time, and standing again it comes
	# back down onto every limb.
	var stances := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if rig._pivot_hold.is_empty():
			model.free()
			continue
		stances += 1
		rig.top_speed = 80.0
		_drive(rig, 0.0, 0.5)
		var whole: Array = rig._square_plan("main")
		var held: Array = whole.filter(func(p: Dictionary) -> bool: return rig._pivot_hold.has(str(p["trio"][2])))
		assert_true(not held.is_empty() and held.size() < whole.size(), "%s: its pivot stance holds some of its limbs and leaves some down" % id)
		var rest: Array = held.map(func(p: Dictionary) -> float: return rig._sole_low(p["sole"]))
		for f in range(90):
			rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
		assert_true(absf(rig._pivot_up - 1.0) < 1e-6 and rig._rounding, "%s: turning on the spot it is in its stance, stepping round" % id)
		assert_eq(rig._square_plan("main").size(), whole.size() - held.size(), "%s: it stands on the limbs the stance leaves down" % id)
		for i in range(held.size()):
			assert_true(rig._sole_low(held[i]["sole"]) > float(rest[i]) + 0.02 * rig._size, "%s %s: a limb it holds is off the floor" % [id, held[i]["trio"][2]])
		_drive(rig, 0.0, 2.0)
		assert_true(rig._pivot_up <= 0.0 and rig._square_plan("main").size() == whole.size(), "%s: standing again it stands on every limb" % id)
		for i in range(held.size()):
			assert_true(absf(rig._sole_low(held[i]["sole"]) - float(rest[i])) < 0.01 * rig._size, "%s %s: and the limb is back on the floor" % [id, held[i]["trio"][2]])
		model.free()
	assert_true(stances > 0, "a machine has a pivot stance")


func test_a_pivot_stance_that_carries_its_body_lifts_it_over_its_feet() -> void:
	# Ryan, 14 December, of the Ammit: "some really weird slides and jitters". A pivot stance that carries its body
	# (the Ammit's, up off its hands) lifts it over its feet, never its feet with it: through its turn on the spot
	# they stand on the floor, flat as its gait would have them but for the stance (their own test), where they had
	# stood as high as the stance lifts it, and a foot that stepped landed there. A foot put down off the floor (a
	# step squaring up, cut short by the turn) comes down onto it at once, where it had stood half a second in the
	# air. And standing again, it stays on its feet as the stance eases out: let go sooner, they rose with the
	# body, both at once.
	var stances := 0
	for id in _machines:
		var probe := _rig_for(id, 2)
		var carries := (probe[0] as MechRig)._pivot_body.size() == 6
		(probe[1] as Node3D).free()
		if not carries:
			continue
		stances += 1
		for cut in [false, true]:
			var pair := _rig_for(id, 2)
			var rig: MechRig = pair[0]
			rig.top_speed = 61.0
			_drive(rig, 0.0, 0.5)
			if cut:
				_drive(rig, 61.0, 2.0)
				for f in range(30):
					rig.drive(61.0 * (1.0 - float(f + 1) / 30.0), 0.0, 0.0, 1.0 / 60.0)
				_drive(rig, 0.0, 3.0 / 60.0)
			var from := "squaring up" if cut else "standing"
			var high := 0.0
			for f in range(90):
				rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
				var down: Array = rig._square_plan("main")
				var limbs: Array = rig._plants.get("limbs", [])
				for i in range(mini(down.size(), limbs.size())):
					var st: Dictionary = limbs[i]
					if f >= 15 and st.has("lock") and not st.has("step"):
						high = maxf(high, absf(rig._sole_low(down[i]["sole"]) - float(down[i]["floor"])))
			assert_true(rig._pivot_up >= 1.0, "%s: turning on the spot from %s, it is in its stance" % [id, from])
			assert_true(high < 0.01 * rig._size, "%s: turning on the spot from %s, a foot down stands on the floor (%.2f off it)" % [id, from, high])
			var rise := 0.0
			var was := INF
			for f in range(120):
				rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
				var low := INF   # the lowest of its feet: it steps one at a time
				for p in rig._square_plan("main"):
					low = minf(low, rig._sole_low(p["sole"]) - float(p["floor"]))
				if is_finite(was):
					rise = maxf(rise, low - was)
				was = low
			assert_true(rise < 0.01 * rig._size and absf(was) < 0.01 * rig._size, "%s: standing again from %s as its stance eases out, it stays on its feet (rose %.2f in a frame)" % [id, from, rise])
			(pair[1] as Node3D).free()
	assert_true(stances > 0, "a machine's pivot stance carries its body")


func test_a_run_steps_round_on_the_spot_a_foot_at_a_time() -> void:
	# Ryan, 5 December, of the Cassowary: "really really weird movements and with the thigh on the inner
	# leg during pivots, and some strange little hops". A run turning on the spot never runs in place: its
	# gait stays down, a foot down while the other steps, each step as high as a squaring's at the most, and
	# down from it, it stands; let go standing, it squares up from where its feet stand. Its lope had played
	# on the spot at its least cadence, both feet off the floor over half the turn, the body bobbing, and a
	# foot its limb could not keep stepped as high as the lope lifts it, the thigh flung to its chest.
	var runs := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if _square_feet(rig).is_empty() or not rig._runs():
			model.free()
			continue
		runs += 1
		rig.top_speed = 80.0
		var plan: Array = rig._square_plan("main")
		_drive(rig, 0.0, 1.0)
		var rest: Array = plan.map(func(p: Dictionary) -> float: return rig._sole_low(p["sole"]))
		var home: Array = plan.map(func(p: Dictionary) -> Vector3: return rig._sole_mid(p["sole"]))
		var ground := Transform3D()
		var steps := 0
		var stood := {}   # a limb down from its step -> where it came down on the ground
		var stepping := {}
		for f in range(120):
			rig.drive(0.0, 0.0, 1.2, 1.0 / 60.0)
			ground = ground * Transform3D(Basis(Vector3.UP, 1.2 / 60.0), Vector3.ZERO)
			assert_true(rig._blend < 0.01, "%s: turning on the spot, its gait never comes in (%.3f)" % [id, rig._blend])
			var up := 0
			var held := 0
			for i in range(plan.size()):
				var st: Dictionary = rig._plants["limbs"][i]
				var mid := ground * rig._sole_mid(plan[i]["sole"])
				var at := Vector2(mid.x, mid.z)
				var high := rig._sole_low(plan[i]["sole"]) - float(rest[i])
				if st.has("step"):
					up += 1
					stepping[i] = true
					stood.erase(i)
					assert_true(high <= MechRig.SQUARE_LIFT * float(plan[i]["rise"]) + 0.05, "%s %s: a step round lifts no higher than a squaring's (%.2f, its walk's rise %.2f)" % [id, plan[i]["trio"][2], high, plan[i]["rise"]])
				elif st.has("lock"):
					held += 1
					if stepping.has(i):
						stepping.erase(i)
						stood[i] = at
						steps += 1
					elif stood.has(i):
						assert_true((stood[i] as Vector2).distance_to(at) < MechRig.PLANT_MISS * rig._size, "%s %s: down from its step, it stands (moved %.2f)" % [id, plan[i]["trio"][2], (stood[i] as Vector2).distance_to(at)])
			assert_true(up <= 1 and held >= plan.size() - 1, "%s: a foot steps round at a time, the rest down (%d stepping, %d down)" % [id, up, held])
		assert_true(steps >= 3, "%s: it steps round as it turns (%d steps in two seconds)" % [id, steps])
		_drive(rig, 0.0, 3.0)   # each foot in its gait's order, at this slow pace's cadence
		assert_true(rig._plants.is_empty() and rig._square.is_empty(), "%s: let go standing, it squares up and is done" % id)
		for i in range(plan.size()):
			var mid := rig._sole_mid(plan[i]["sole"])
			assert_true(Vector2(mid.x - home[i].x, mid.z - home[i].z).length() < 0.02 * rig._size and absf(rig._sole_low(plan[i]["sole"]) - float(rest[i])) < 0.02 * rig._size,
				"%s %s: and stands where it stood at rest (%.2f off)" % [id, plan[i]["trio"][2], Vector2(mid.x - home[i].x, mid.z - home[i].z).length()])
		model.free()
	assert_true(runs >= 1, "the Cassowary runs (%d)" % runs)


func test_a_turn_option_on_turning_ankles_steps_round_on_its_feet() -> void:
	# Ryan, 10 December, of the Macaque: "I assume the pivot will share the nemesis code?". A machine whose
	# own gait steps no foot and whose turn option stands it on two turning ankles steps round on them on
	# the spot, a foot at a time and each down where it stands, in place of the option played where it
	# stands; let go, it squares up.
	var stepped := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if rig._spot_key() != "turn":
			model.free()
			continue
		stepped += 1
		rig.top_speed = 300.0
		_drive(rig, 0.0, 0.5)
		var plan: Array = rig._square_plan("turn")
		var home: Array = plan.map(func(p: Dictionary) -> Vector3: return rig._sole_mid(p["sole"]))
		var ground := Transform3D()
		var stood := {}
		var steps := 0
		for f in range(200):
			rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
			ground = ground * Transform3D(Basis(Vector3.UP, 0.8 / 60.0), Vector3.ZERO)
			assert_true(rig._turn_blend <= 0.0 and rig._blend < 0.01, "%s: neither its turn option nor its gait plays as it steps round" % id)
			var up := 0
			for i in range(plan.size()):
				var st: Dictionary = rig._plants["limbs"][i]
				var mid := ground * rig._sole_mid(plan[i]["sole"])
				if st.has("step"):
					up += 1
					if stood.has(i):
						steps += 1
					stood.erase(i)
				elif st.has("lock"):
					if stood.has(i):
						assert_true(Vector2(mid.x - (stood[i] as Vector3).x, mid.z - (stood[i] as Vector3).z).length() < MechRig.PLANT_MISS * rig._size, "%s %s: a foot down stands where it stands" % [id, plan[i]["trio"][2]])
					stood[i] = mid
			assert_true(up <= 1, "%s: a foot steps round at a time (%d stepping)" % [id, up])
		assert_true(steps >= 3, "%s: it steps round as it turns (%d steps)" % [id, steps])
		_drive(rig, 0.0, 3.0)
		assert_true(rig._plants.is_empty() and rig._square.is_empty(), "%s: let go, it squares up and is done" % id)
		for i in range(plan.size()):
			var mid := rig._sole_mid(plan[i]["sole"])
			assert_true(Vector2(mid.x - home[i].x, mid.z - home[i].z).length() < 0.02 * rig._size, "%s %s: and stands where it stood at rest" % [id, plan[i]["trio"][2]])
		model.free()
	assert_true(stepped >= 1, "the Macaque steps round on its feet (%d)" % stepped)


func test_a_plan_has_a_foot_down_from_where_its_gait_lands_it_to_where_it_lifts_it() -> void:
	# A turn on the spot's stride goes so slowly that the sample a foot lands in lasts several frames, and
	# its walk swept it back along the floor the while (the Funnel-web's by two units a frame), so the
	# plan reads that sample, and the one it lifts in, over PLANT_REFINE steps: down from the first step
	# its gait has it on its floor from, and up from the first it has it off it.
	var refined := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		var plan: Array = rig._square_plan("main")
		if _square_feet(rig).is_empty():
			model.free()
			continue
		var stride := maxf(1.0, float(rig.gait["stride"]))
		var n := MechRig.SQUARE_SAMPLES
		var heights := func(p: Dictionary, at: float) -> float:
			rig._plan_pose(rig.gait, rig._gait_curves, stride, at)
			return rig._sole_low(p["sole"]) - float(p["lo"])
		for p in plan:
			var touch := MechRig.PLANT_TOUCH * float(p["rise"])
			var downs: Array = p["downs"]
			for i in range(n):
				if downs[i]:
					assert_true(rig._cycle_down(p, (float(i) + 0.5) / n), "%s %s: down wherever its plan's samples have it down" % [id, p["trio"][2]])
			for i in (p["land"] as Dictionary).keys():
				var f := float(p["land"][i])
				assert_true(heights.call(p, (float(i) + f) / n) <= touch, "%s %s: down where it lands in its sample (%.3f)" % [id, p["trio"][2], f])
				if f > 1.0 / MechRig.PLANT_REFINE:
					assert_true(heights.call(p, (float(i) + f - 1.0 / MechRig.PLANT_REFINE) / n) > touch, "%s %s: and up the step before" % [id, p["trio"][2]])
				assert_true(not rig._cycle_down(p, (float(i) + f - 0.5 / MechRig.PLANT_REFINE) / n) and rig._cycle_down(p, (float(i) + f + 0.5 / MechRig.PLANT_REFINE) / n), "%s %s: down from there" % [id, p["trio"][2]])
				if f < 1.0:
					refined += 1
			for i in (p["lift"] as Dictionary).keys():
				var f := float(p["lift"][i])
				if f > 0.0:
					refined += 1
				assert_true(heights.call(p, (float(i) + f) / n) <= touch, "%s %s: down until it lifts in its sample (%.3f)" % [id, p["trio"][2], f])
				if f < 1.0 - 1.0 / MechRig.PLANT_REFINE:
					assert_true(heights.call(p, (float(i) + f + 1.0 / MechRig.PLANT_REFINE) / n) > touch, "%s %s: and up the step after" % [id, p["trio"][2]])
		model.free()
	assert_true(refined >= 4, "and a foot lands or lifts partway through a sample often enough to matter (%d)" % refined)


func test_every_upright_walking_leg_stands_on_a_turning_ankle() -> void:
	# The turning ankle (the bible's walker row; Ryan, 5 December: "give the walkers ankle pivots, then
	# unwind a lot of this walk complexity"; of its rollout, 7 December: "Go ahead"): an upright planted
	# leg's foot keeps its heading and lies flat by its ankle's turn and tilt, so the planting has no other
	# way to hold one. A splayed leg's (a spider's) root yaws round to keep its tip, and its end is a radial
	# limb's, keyed about every axis, which holds its pad's heading as a turning ankle does (_planting): the
	# planting has no other way to hold one of those either, since its root's turn is read for its end alone
	# (_square_roll).
	var legs := 0
	var splayed := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		for p in rig._square_plan("main"):
			if int(p["side"]) == 2:
				legs += 1
				var lim: Dictionary = (rig.meta[p["foot"]] as Dictionary).get("limits", {})
				assert_true(lim.has("yaw") and lim.has("roll"), "%s %s: an upright walking leg's foot turns and tilts (%s)" % [id, p["foot"], lim])
			else:
				splayed += 1
				assert_true(bool((rig.meta[p["trio"][2]] as Dictionary)["radial"]), "%s %s: a splayed walking leg's end is a radial limb's" % [id, p["trio"][2]])
		(pair[1] as Node3D).free()
	assert_true(legs >= 14, "and the upright walkers' legs were read (%d)" % legs)
	assert_true(splayed >= 10, "and the splayed walkers' (%d)" % splayed)


## A rig that keeps how each limb's foot was turned (the joint it turns at, by its end's name) as its gait had it,
## before its planting turned anything of the limb this frame (_end_lean is its first reading of one).
class _Stood extends MechRig:
	var stood := {}

	func _end_lean(trio: Array, foot: String) -> Vector3:
		if not stood.has(trio[2]):   # its first reading of a frame: a step round on the spot reads it again (_round_fit), its limb as its gait has it still
			stood[trio[2]] = _in_model(joints[foot]).basis
		return super(trio, foot)


func test_a_walker_turning_keeps_its_feet_flat_and_swings_its_limbs() -> void:
	# Ryan, 3 December: "the weird ankle tilt is a little off-putting on the ones with bigger feet". An
	# upright leg's hip rolls to keep its foot in the plane the leg folds in as the machine turns over
	# it, and its turning ankle holds the foot to its heading and flat on what it stands on; it had tipped
	# onto its edge by as much as the hip rolled, twelve degrees. And a limb's
	# root turn changes no faster than SQUARE_SWAY: where its foot passes the axis it turns about, the
	# turn its reading asks jumps from one end of its range to the other, and had thrown the knee across
	# in a frame (the Cassowary's, lifting as it corners). A splayed leg's as far again as its gait swung
	# its sole round its hip that frame, a turn that only takes back its gait's own, which the eye never
	# sees swing (Ryan, 14 December: "Funnel pivot has some really strange leg extensions"), or as far as
	# its mark swung round its hip where that is further: a foot down is where it stands and one in the air
	# goes where it lands, so its leg follows it. A radial limb's pad lies as flat as an upright leg's foot.
	var walkers := 0
	for id in _machines:
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		var rig := _Stood.new()
		rig.setup(model, id, model, 2)
		var plan: Array = rig._square_plan("main")
		if _square_feet(rig).is_empty():
			model.free()
			continue
		walkers += 1
		rig.top_speed = 80.0
		for turn in [["spot", 0.0, 1.2], ["corner", 80.0, 80.0 / (1.5 * float(rig.gait["stride"]))]]:
			_drive(rig, 0.0, 1.0)
			var rest: Array = plan.map(func(p: Dictionary) -> float: return rig._sole_low(p["sole"]))
			if turn[0] == "corner":
				_drive(rig, 80.0, 1.0)
			var tipped := {}
			var swung := {}
			var was := {}
			var gb_was := {}
			var bw_was := {}
			for k in range(90):
				rig.stood = {}
				rig.drive(float(turn[1]), 0.0, float(turn[2]), 1.0 / 60.0)
				for i in range(plan.size()):
					var p: Dictionary = plan[i]
					var en = p["trio"][2]
					var st: Dictionary = _limb_state(rig, plan[i])
					if st.has("turn"):
						if was.has(en):
							var own := rad_to_deg(absf(wrapf(float(st["gb"]) - float(gb_was[en]), -PI, PI))) if st.has("gb") and gb_was.has(en) else 0.0
							var mark := rad_to_deg(absf(wrapf(float(st["bw"]) - float(bw_was[en]), -PI, PI))) if st.has("bw") and bw_was.has(en) else 0.0
							swung[en] = maxf(float(swung.get(en, 0.0)), ((st["turn"] as Vector3) - (was[en] as Vector3)).length() - maxf(own, mark))
						was[en] = st["turn"]
					if st.has("gb"):
						gb_was[en] = st["gb"]
					if st.has("bw"):
						bw_was[en] = st["bw"]
					var rise := float(p["rise"])
					if (int(p["side"]) == 2 or bool((rig.meta[p["foot"]] as Dictionary)["radial"])) and rig.stood.has(en) and rig._sole_low(p["sole"]) - float(rest[i]) < maxf(0.5, MechRig.SQUARE_TOUCH * rise):
						var up_was := (rig.stood[en] as Basis).orthonormalized().y
						# Its turning ankle holds a foot down to its heading, turned about the floor's up: flat as its gait
						# has it, so turned, or it steps: a foot its ankle can hold no further lifts the frame after it
						# reaches its limit. Lifting, the turn gives way in the ankle's own degrees, as far as they go. In a
						# pivot stance that carries its body (the Ammit's), as its gait would have it but for the stance.
						if not st.has("lock") or st.has("step") or st.has("short"):
							continue
						var q := rig.body.transform.basis.get_rotation_quaternion()
						up_was = q.inverse() * (Quaternion(Vector3.UP, float(st.get("yaw", 0.0))) * (q * (rig._lean * up_was)))
						var up_now := rig._in_model(rig.joints[p["foot"]]).basis.orthonormalized().y
						tipped[en] = maxf(float(tipped.get(en, 0.0)), rad_to_deg(up_was.angle_to(up_now)))
			for en in tipped.keys():
				assert_true(float(tipped[en]) < 1.0, "%s %s, %s: a foot down stays as flat as its gait has it (tipped %.1f degrees)" % [id, en, turn[0], tipped[en]])
			for en in swung.keys():
				assert_true(float(swung[en]) <= MechRig.SQUARE_SWAY / 60.0 + 0.001, "%s %s, %s: its root turn swings, never thrown (%.1f degrees in a frame)" % [id, en, turn[0], swung[en]])
		model.free()
	assert_true(walkers >= 8, "every walker turns (%d)" % walkers)


func test_a_foot_that_turns_under_a_hinge_leaves_the_leg_above_it_untwisted() -> void:
	# Ryan, 15 December, of the Ammit: "it doesn't appear to have ankle pivots, does it? It uses rotation at the
	# hips and knees to turn? That's part of why it looks weird still, since the whole leg twists into the turn."
	# Its ankle is a hock a third of the way up its leg, and its whole foot turned there, the beam from the hock
	# down to the ball of the foot with it, so the leg above followed the foot round: 44 degrees of yaw at the hock
	# and 35 of roll in a sharp corner. Where a model names a joint for the foot under a leg's ankle (_foot_joint)
	# the ankle is a hinge and the foot turns and tilts at that joint: down, it keeps the heading it landed with
	# there, and the hinge's axle stays square to the plane the leg folds in. A pivot stance that carries the body
	# lifts it over the hinge as over the foot: the way down from the hinge to the foot's joint lies as it would
	# but for the stance (_end_lean), so the hinge stands as high over the floor as it does at rest (tipped with
	# the stance's body, the Ammit's hock stood eight tenths of a unit lower under a hip the stance carries up, and
	# its knee, as straight as it goes, let each foot go a dozen frames before its stance on the spot ended).
	var read := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		var feet: Array = rig._square_plan("main").filter(func(p: Dictionary) -> bool: return str(p["foot"]) != str(p["trio"][2]))
		if feet.is_empty():
			model.free()
			continue
		for p in feet:
			var end := str(p["trio"][2])
			var lim: Dictionary = (rig.meta[end] as Dictionary).get("limits", {})
			assert_true(lim.has("pitch") and not lim.has("yaw") and not lim.has("roll"), "%s %s: the ankle over a foot's own joint is a hinge (%s)" % [id, end, lim])
			assert_true((rig.joints[p["foot"]] as Node3D).get_parent() == rig.joints[end], "%s %s: and the foot's joint hangs from it" % [id, p["foot"]])
		rig.top_speed = 80.0
		for mode in [["spot", 0.0, 1.2], ["corner", 80.0, 80.0 / (1.5 * float(rig.gait["stride"]))]]:
			_drive(rig, 0.0, 1.0)
			var high := {}   # how high each hinge stands over the floor at rest
			for p in feet:
				high[p["trio"][2]] = (rig.body.transform * rig._in_model(rig.joints[p["trio"][2]]).origin).y
			if mode[0] == "corner":
				_drive(rig, 80.0, 1.0)
			var head := {}   # the heading each foot down landed with, carried with the ground
			var stood := {}   # the frames each stood through, down
			var askew := {}   # the most each hinge's axle lay off its knee's
			var turned := {}   # the most each foot's heading left the one it landed with
			var sunk := {}   # the furthest each hinge stood from its height at rest, its pivot stance whole
			for k in range(180):
				rig.drive(float(mode[1]), 0.0, float(mode[2]), 1.0 / 60.0)
				for p in feet:
					var end := str(p["trio"][2])
					var st: Dictionary = _limb_state(rig, p)
					var axle := (rig._in_model(rig.joints[end]).basis * MechRig.axis_vector("pitch")).normalized()
					var knee := (rig._in_model(rig.joints[p["trio"][1]]).basis * MechRig.axis_vector("pitch")).normalized()
					askew[end] = maxf(float(askew.get(end, 0.0)), rad_to_deg(acos(clampf(absf(axle.dot(knee)), 0.0, 1.0))))
					if not st.has("lock") or st.has("step") or st.has("short"):
						head.erase(end)
						continue
					stood[end] = int(stood.get(end, 0)) + 1
					var h := MechRig.heading_of(rig.body.transform.basis * rig._in_model(rig.joints[p["foot"]]).basis)
					head[end] = float(head[end]) - float(mode[2]) / 60.0 if head.has(end) else h
					turned[end] = maxf(float(turned.get(end, 0.0)), rad_to_deg(absf(wrapf(h - float(head[end]), -PI, PI))))
					if mode[0] == "spot" and rig._pivot_up >= 1.0:
						sunk[end] = maxf(float(sunk.get(end, 0.0)), absf((rig.body.transform * rig._in_model(rig.joints[end]).origin).y - float(high[end])))
			for p in feet:
				var end := str(p["trio"][2])
				read += 1
				assert_true(int(stood.get(end, 0)) >= 30, "%s %s, %s: its foot stood through the turn (%d frames)" % [id, end, mode[0], int(stood.get(end, 0))])
				assert_true(float(askew.get(end, 0.0)) < 0.1, "%s %s, %s: the hinge's axle stays square to the leg's plane (%.2f degrees off)" % [id, end, mode[0], float(askew.get(end, 0.0))])
				assert_true(float(turned.get(end, 0.0)) < 1.0, "%s %s, %s: a foot down keeps the heading it landed with at its own joint (%.1f degrees)" % [id, p["foot"], mode[0], float(turned.get(end, 0.0))])
				if sunk.has(end):
					assert_true(float(sunk[end]) < 0.004 * rig._size, "%s %s: its pivot stance carries the body over the hinge, which stands as high as at rest (%.2f units off)" % [id, end, float(sunk[end])])
				elif mode[0] == "spot" and rig._pivot_body.size() == 6:
					assert_true(false, "%s %s: its pivot stance came whole with its foot down" % [id, end])
		model.free()
	assert_true(read >= 4, "a walker's feet turn under a hinge (%d readings)" % read)


func test_a_hinge_over_a_foot_of_its_own_is_keyed_on_its_axle_alone() -> void:
	# Ryan, 16 December: "Go ahead on the circle act at the ball". Where a model names a joint for the foot under a
	# leg's ankle the ankle is a hinge (the test above), and whatever a pose asks between the leg and the floor is the
	# foot's own joint's to take: no act, gait, death or form keys the hinge off its axle. Its limits name its pitch
	# alone, so the rig would play such a key as it stands: solved before its feet had their joint, the Ammit's circle
	# act tilted each hock 30 degrees to lay its foot flat, and turned each hip 9 about up to hold its heading.
	var read := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var hinges: Array = []
		for p in rig._square_plan("main"):
			if str(p["foot"]) != str(p["trio"][2]):
				hinges.append(str(p["trio"][2]))
		(pair[1] as Node3D).free()
		if hinges.is_empty():
			continue
		var side: Dictionary = MechRig.load_sidecar(id)
		var sets: Array = []   # [what it is, {joint: its keys}]
		for a in side.get("acts", []):
			sets.append(["its act %s" % a["name"], a.get("tracks", {})])
		var gaits := {"its gait": side.get("gait", {})}
		for k in (side.get("gait", {}) as Dictionary).keys():
			if side["gait"][k] is Dictionary and (side["gait"][k] as Dictionary).has("tracks"):
				gaits["its gait's %s" % k] = side["gait"][k]   # a takeoff, a landing or a turn of its own
		for what in gaits.keys():
			var walk := {}
			var keyed: Dictionary = (gaits[what] as Dictionary).get("tracks", {})
			for jn in keyed.keys():
				walk[jn] = (keyed[jn] as Dictionary).get("keys", [])
			sets.append([what, walk])
		sets.append(["its death", (side.get("death", {}) as Dictionary).get("tracks", {})])
		var forms: Dictionary = side.get("forms", {})
		for form in forms.keys():
			sets.append(["its form %s" % form, (forms[form] as Dictionary).get("tracks", {})])
			for a in (forms[form] as Dictionary).get("acts", []):
				sets.append(["its form %s's act %s" % [form, a["name"]], a.get("tracks", {})])
		for s in sets:
			for jn in hinges:
				var off := 0.0
				for row in (s[1] as Dictionary).get(jn, []):
					off = maxf(off, maxf(absf(float(row[2])), absf(float(row[3]))))
				read += 1
				assert_true(off < 1e-6, "%s %s, %s: a hinge is keyed on its axle alone (%.1f degrees off it)" % [id, jn, s[0], off])
	assert_true(read >= 8, "a walker's hinges over feet of their own are read (%d tracks)" % read)

func test_a_radial_limbs_pad_keeps_the_heading_it_lands_with_and_is_picked_up_to_turn_as_it_stops() -> void:
	# Ryan, 14 December, of the spiders: "they are doing really weird rotations with their ankles during sharp
	# turns and pivots". A radial limb's end is keyed about every axis (lowforge's _radial_angles: "flat and
	# square to the body"), so its pad went round with its leg: down, it turned on the floor as the body turned
	# over it and its leg swept, 3 degrees a frame on the spot. A pad down keeps the heading it landed with,
	# carried with the ground, whatever the body turns over it. And as the machine stops, a pad left turned
	# where it stands is picked up to turn square, flat all the way: neither its end nor the middle of its sole
	# had anywhere to go, so it was not lifted and turned back on the floor (the Whip Scorpion's, 13 degrees),
	# and its joints eased home each on its own tipped it off the floor (the Funnel-web's, 18 degrees).
	var read := 0
	for id in _machines:
		for mode in [["spot", 0.0, 1.2], ["corner", 80.0, 1.0]]:
			for turns_for in [44, 68, 92, 116]:   # frames it turns before it stops, its feet caught at other places in their stride
				var pair := _rig_for(id, 2)
				var rig: MechRig = pair[0]
				var model: Node3D = pair[1]
				var pads: Array = rig._square_plan("main").filter(func(p: Dictionary) -> bool: return bool((rig.meta[p["trio"][2]] as Dictionary)["radial"]))
				if pads.is_empty():
					model.free()
					break
				read += 1
				rig.top_speed = 80.0
				_drive(rig, 0.0, 1.0)
				var up := {}   # what of each pad points up as it stands at rest
				for p in pads:
					up[p["trio"][2]] = (rig.body.transform.basis * rig._in_model(rig.joints[p["trio"][2]]).basis).orthonormalized().inverse() * Vector3.UP
				var was := {}
				var turned := 0.0
				for k in range(int(turns_for)):
					rig.drive(float(mode[1]), 0.0, float(mode[2]), 1.0 / 60.0)
					for p in pads:
						var en = p["trio"][2]
						var st: Dictionary = _limb_state(rig, p)
						var h := MechRig.heading_of(rig.body.transform.basis * rig._in_model(rig.joints[en]).basis)
						if st.has("lock") and not st.has("step"):
							if was.has(en):   # the ground turns back under it as the machine turns
								turned = maxf(turned, rad_to_deg(absf(wrapf(h - float(was[en]) + float(mode[2]) / 60.0, -PI, PI))))
							was[en] = h
						else:
							was.erase(en)
				assert_true(turned < 0.1, "%s, %s: a pad down keeps the heading it landed with (turned %.2f degrees in a frame)" % [id, mode[0], turned])
				var stood := {}   # a pad down since it stopped: its sole's points then, and its heading
				var gone := {}
				var slid := 0.0
				var swung := 0.0
				var tipped := 0.0
				for k in range(150):
					rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
					if rig._square.is_empty():
						break
					for p in pads:
						var en = p["trio"][2]
						var b := rig.body.transform.basis * rig._in_model(rig.joints[en]).basis
						tipped = maxf(tipped, rad_to_deg((b.orthonormalized() * (up[en] as Vector3)).angle_to(Vector3.UP)))
						if gone.has(en):
							continue
						if rig._sole_low(p["sole"]) - float(p["floor"]) >= maxf(0.5, MechRig.SQUARE_TOUCH * float(p["rise"])):
							gone[en] = true
							continue
						var pts: Array = rig._sole_points(p["sole"])
						if not stood.has(en):
							stood[en] = [pts, MechRig.heading_of(b)]
							continue
						for q in range(pts.size()):
							var way: Vector3 = (pts[q] as Vector3) - (stood[en][0][q] as Vector3)
							slid = maxf(slid, Vector2(way.x, way.z).length())
						swung = maxf(swung, rad_to_deg(absf(wrapf(MechRig.heading_of(b) - float(stood[en][1]), -PI, PI))))
				# No point of a pad it leaves down goes further than a foot that near its mark eases onto it
				# (SQUARE_STILL) and the half unit a planted foot gives.
				assert_true(slid < MechRig.SQUARE_STILL * rig._size + 0.5, "%s, %s for %d frames: no point of a pad down as it stops moves before it lifts (%.2f)" % [id, mode[0], turns_for, slid])
				assert_true(swung < 2.0, "%s, %s for %d frames: nor does its pad turn on the floor (%.1f degrees)" % [id, mode[0], turns_for, swung])
				assert_true(tipped < 0.5, "%s, %s for %d frames: and a pad stays flat as it squares up (tipped %.1f degrees)" % [id, mode[0], turns_for, tipped])
				assert_true(rig._square.is_empty(), "%s, %s for %d frames: squared up" % [id, mode[0], turns_for])
				model.free()
	assert_true(read >= 16, "the walkers on radial limbs were read (%d)" % read)


func test_a_radial_limbs_pad_lands_turned_into_the_turn_and_lifts_square_to_the_body() -> void:
	# Ryan, 15 December, of a pad that landed square to the body and stood behind the turn by all the body
	# turned over it: "Turns in the air aren't noticeable, turns on the ground are. So I say land it into the
	# turn". A radial limb's pad lands turned into the turn by what the body turns while it stands, as a foot on
	# a turning ankle does, so the body turns onto it and it lifts square to the body: in a steady turn, on the
	# spot and under way, once its swing has had the turn to lead (a pad down as the turn began stands behind
	# it). Never past RADIAL_LEAD_MOST, in a turn three times as fast, where its stance spans more.
	var read := 0
	for id in _machines:
		for mode in [["on the spot", 0.0, 1.2, true], ["on the spot the other way", 0.0, -1.2, true], ["in a corner", 80.0, 1.0, true], ["in a corner three times as tight", 80.0, 3.0, false]]:
			var pair := _rig_for(id, 2)
			var rig: MechRig = pair[0]
			var model: Node3D = pair[1]
			var pads: Array = rig._square_plan("main").filter(func(p: Dictionary) -> bool: return bool((rig.meta[p["trio"][2]] as Dictionary)["radial"]))
			if pads.is_empty():
				model.free()
				break
			read += 1
			rig.top_speed = 80.0
			_drive(rig, 0.0, 1.0)
			var rest := {}   # each pad's heading as it stands at rest, in the machine's own frame
			for p in pads:
				rest[p["trio"][2]] = MechRig.heading_of(rig.body.transform.basis * rig._in_model(rig.joints[p["trio"][2]]).basis)
			var down := {}   # a pad down: [the frame it landed, its turn from square to the body then, and now]
			var stances := 0
			var most := 0.0
			for f in range(240):
				rig.drive(float(mode[1]), 0.0, float(mode[2]), 1.0 / 60.0)
				for p in pads:
					var en = p["trio"][2]
					var st: Dictionary = _limb_state(rig, p)
					# Its turn from square to the body, the way the body turns.
					var led := rad_to_deg(wrapf(MechRig.heading_of(rig.body.transform.basis * rig._in_model(rig.joints[en]).basis) - float(rest[en]), -PI, PI)) * signf(float(mode[2]))
					if st.has("lock") and not st.has("step"):
						if not down.has(en):
							down[en] = [f, led, led]
							most = maxf(most, led)
						down[en][2] = led
					elif down.has(en):
						var at: Array = down[en]
						down.erase(en)
						if not bool(mode[3]) or int(at[0]) < 60:
							continue   # landed before its swing had the turn to lead
						stances += 1
						var turned := rad_to_deg(absf(float(mode[2]))) * float(f - int(at[0])) / 60.0   # what the body turned over it
						assert_true(float(at[1]) > 0.5 * turned, "%s %s, %s: its pad lands turned into the turn (%.1f degrees, the body turning %.1f over it)" % [id, en, mode[0], at[1], turned])
						assert_true(absf(float(at[2])) < 5.0, "%s %s, %s: and lifts square to the body (%.1f degrees off)" % [id, en, mode[0], at[2]])
			if bool(mode[3]):
				assert_true(stances >= pads.size(), "%s, %s: every pad's stance was read (%d)" % [id, mode[0], stances])
			else:
				assert_true(most > 0.75 * MechRig.RADIAL_LEAD_MOST, "%s, %s: a turn its pads lead as far as they may (%.1f degrees)" % [id, mode[0], most])
				assert_true(most <= MechRig.RADIAL_LEAD_MOST + 0.5, "%s, %s: a pad lands turned no further than its most (%.1f degrees)" % [id, mode[0], most])
			model.free()
	assert_true(read >= 8, "the walkers on radial limbs were read (%d)" % read)


func test_a_walker_turning_rolls_a_hip_no_further_than_its_most_with_its_walks_own_roll() -> void:
	# Ryan, 5 December: "weird unnatural looking things with their ankles and knees". An upright leg's
	# hip rolls to keep its foot in the plane its leg folds in as the machine turns over it, and its ankle
	# rolls the foot back flat by as much, so the roll its walk has of its own (the Nemesis's swagger) and
	# the turn's together never pass its turning ankle's own tilt (_ankle_tilt), beyond where
	# its walk alone has it: the turn's alone held to it, the Nemesis's hip had rolled 16 degrees in its
	# corners and its ankle bent 19 across.
	var rolled := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		var plan: Array = rig._square_plan("main")
		if _square_feet(rig).is_empty():
			model.free()
			continue
		rig.top_speed = 80.0
		var own := 0.0   # the most its walk rolls a hip of its own
		for turn in [["spot", 0.0, 1.2], ["corner", 80.0, 80.0 / (1.5 * float(rig.gait["stride"]))], ["tight", 80.0, 1.6], ["slow", 40.0, 2.0]]:
			_drive(rig, 0.0, 1.0)
			if turn[0] != "spot":
				_drive(rig, float(turn[1]), 1.0)
			for k in range(150):
				rig.drive(float(turn[1]), 0.0, float(turn[2]), 1.0 / 60.0)
				for i in range(plan.size()):
					var p: Dictionary = plan[i]
					var st: Dictionary = _limb_state(rig, plan[i])
					if int(p["side"]) != 2 or not st.has("turn"):
						continue
					var jn = p["trio"][0]
					var whole := ((rig._act_rot.get(jn, Vector3.ZERO) as Vector3) + (rig._gait_rot.get(jn, Vector3.ZERO) as Vector3) + (rig._form_rot.get(jn, Vector3.ZERO) as Vector3)).z
					var base := whole - (st["turn"] as Vector3).z
					own = maxf(own, absf(base))
					# The turn swings to where it goes (SQUARE_SWAY), so it is past its most by no more than the
					# walk's own roll moved in a frame.
					assert_true(absf(whole) <= maxf(rig._ankle_tilt(str(p["foot"])), absf(base)) + 1.0,
						"%s %s, %s: its hip rolls %.1f degrees with its walk's own %.1f, past its most" % [id, jn, turn[0], whole, base])
		if own > 1.0:
			rolled += 1
		model.free()
	assert_true(rolled >= 1, "a walk that rolls its hips of its own turns: the Nemesis's swagger (%d)" % rolled)


func test_a_walker_plants_its_feet_and_only_the_nemesis_rolls() -> void:
	# Ryan, 4 October, the third pass: stomp and plod; the weight believable, no weight shift
	# side to side. A foot down on the ground stays where it was put while the body travels
	# over it, and the body never rolls; save the Nemesis's (2 December: "a brutish swagger with
	# perhaps some shoulder movement"), which rolls and sways over each planted foot, so a foot
	# down stays put sideways too.
	for id in ["clydesdale", "polar_bear", "nemesis", "baboon", "ammit"]:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		var rolled := 0.0
		for key in rig.gait.get("body", []):
			rolled = maxf(rolled, absf(float(key[6])))
		if id == "nemesis":
			assert_true(rolled > 2.0, "the Nemesis swaggers, rolling down onto each foot (%.1f degrees)" % rolled)
		else:
			assert_true(is_zero_approx(rolled), "%s: the walk's body never rolls" % id)
		var foot: Node3D = rig.joints["ankle_l" if rig.joints.has("ankle_l") else "ankle_fl"]
		var rest_h := _in_model(foot, model).origin.y
		_drive(rig, rig.top_speed, 1.0)   # up to speed and the gait fully in
		var lowest := 1e9
		var samples: Array = []
		var stride := float(rig.gait["stride"])
		var t := 0.0
		while t < stride / rig.top_speed:
			rig.drive(rig.top_speed, 0.0, 0.0, 1.0 / 240.0)
			var at := _in_model(foot, model).origin
			samples.append([at.y, at.z - rig._dist, at.x])   # forward is -z: the ground under it runs back as the model travels
			lowest = minf(lowest, at.y)
			t += 1.0 / 240.0
		# Each run of samples with the foot down is one stance (a stride's window can catch the
		# end of one and the start of the next, a stride apart).
		var runs: Array = [[]]
		for sm in samples:
			if float(sm[0]) < lowest + 0.3:
				(runs[runs.size() - 1] as Array).append(sm)
			elif not (runs[runs.size() - 1] as Array).is_empty():
				runs.append([])
		# Its share down over the gait's whole cycle, however many steps it takes in it (the
		# Ammit's legs take two to a cycle, its hands three: Ryan, 5 October, the sixth notes).
		var down := 0
		for run in runs:
			down += (run as Array).size()
			if (run as Array).size() >= 5:
				var along: Array = (run as Array).map(func(sm): return float(sm[1]))
				var across: Array = (run as Array).map(func(sm): return float(sm[2]))
				var slide: float = along.max() - along.min()
				var drift: float = across.max() - across.min()
				assert_true(slide < 0.8, "%s: a planted foot stays put while the body passes over it (%f units)" % [id, slide])
				assert_true(drift < 0.8, "%s: and never slides sideways under it (%f units)" % [id, drift])
		assert_true(down > samples.size() / 3, "%s: the foot is down for a good share of the stride (%d of %d)" % [id, down, samples.size()])
		assert_true(absf(lowest - rest_h) < 0.6, "%s: down on the ground where it stands at rest (%f against %f)" % [id, lowest, rest_h])
		pair[1].free()


func test_the_debug_walk_runs_at_the_machine_s_own_pace_on_the_map() -> void:
	# The hangar's Walk and RIFTGATE_MOVE_DEBUG ran every machine at one pace, two or three
	# times a walker's on the map. A machine's full speed is its step on the map over the
	# map's time for its move.
	var fit := Map3D.fit_for("heavy")
	var expect := sqrt(3.0) * 100.0 / (2.0 * fit) / BattleMapView.mech_seconds_per_hex(2.0)
	assert_true(is_equal_approx(MechRig.map_speed(100.0, 2, fit), expect), "a slow walker's pace")
	assert_true(MechRig.map_speed(100.0, 5, fit) > MechRig.map_speed(100.0, 2, fit) * 4.0, "a 5 runs four and a half times a 2")
	# Ryan, 5 October: the moves of 2 and 3 slower than the third pass's pace, 4 and 5 faster
	# (keyed by hexes since 28 October, every machine at the pace it had).
	assert_true(BattleMapView.mech_seconds_per_hex(2.0) > 1.38 and BattleMapView.mech_seconds_per_hex(3.0) > 0.92, "the 2s and 3s plod slower")
	assert_true(BattleMapView.mech_seconds_per_hex(4.0) < 0.69 and BattleMapView.mech_seconds_per_hex(5.0) < 0.55, "the 4s and 5s run faster")
	assert_true(is_equal_approx(BattleMapView.mech_seconds_per_hex(3.5), lerpf(BattleMapView.mech_seconds_per_hex(3.0), BattleMapView.mech_seconds_per_hex(4.0), 0.5)), "straight between the keys")
	assert_true(MechRig.map_speed(100.0, 5, Map3D.fit_for("light")) > MechRig.map_speed(100.0, 5, Map3D.fit_for("assault")), "a light machine is drawn smaller, so a hex is more of itself")
	var pair := _rig_for("polar_bear", 2)
	var rig: MechRig = pair[0]
	rig.top_speed = 64.0
	rig.debug_move = true
	rig.tick(0.5)
	assert_true(absf(rig._speed - 64.0) < 1.0, "the debug drive runs at the machine's own pace (%f)" % rig._speed)
	pair[1].free()


func test_wheels_spin_by_radius_and_casters_aim_along_the_travel() -> void:
	var pair := _rig_for("dingo", 2)
	var rig: MechRig = pair[0]
	var wheel: Node3D = rig.joints["wheel_fl"]
	var caster: Node3D = rig.joints["caster_fl"]
	_drive(rig, 100.0, 2.0, deg_to_rad(80.0))   # strafing left
	var r := float(rig.gait["wheels"]["wheel_fl"])
	var turns := rig._dist / (TAU * r)
	assert_true(turns > 2.0, "a couple of turns in two seconds at that radius (%f)" % turns)
	var expect := -fposmod(rig._dist / r, TAU)
	assert_true(absf(wrapf(wheel.rotation.x - expect, -PI, PI)) < 0.01, "the wheel's angle is the distance over its radius, forward negative")
	assert_true(absf(caster.rotation.y - deg_to_rad(80.0)) < deg_to_rad(2.0), "the casters point along the travel (%f)" % rad_to_deg(caster.rotation.y))
	_drive(rig, 100.0, 1.0, deg_to_rad(120.0))
	assert_true(absf(caster.rotation.y - deg_to_rad(85.0)) < deg_to_rad(1.0), "and stop at their limit")
	pair[1].free()
	pair = _rig_for("prairie_dog", 2)
	rig = pair[0]
	var steer: Node3D = rig.joints["steer_fl"]
	_drive(rig, 200.0, 1.0, 0.0, 1.0)   # turning left at a radian a second
	assert_true(steer.rotation.y > deg_to_rad(5.0), "the fronts steer into the turn (%f)" % rad_to_deg(steer.rotation.y))
	assert_true(is_zero_approx((rig.joints["wheel_rl"] as Node3D).rotation.y), "the rears do not steer")
	pair[1].free()


func test_held_offsets_rock_and_bank() -> void:
	var pair := _rig_for("badger", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	var sh: Node3D = rig.joints["shoulder_l"]
	_drive(rig, MechRig.MOVE_REF_SPEED, 0.1)
	assert_true(model.rotation.x > deg_to_rad(1.5), "pulling away rocks the nose up (%f)" % rad_to_deg(model.rotation.x))
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.0)
	var held := float(rig.gait["hold"]["shoulder_l"][0])
	assert_true(absf(sh.rotation.x - deg_to_rad(held)) < deg_to_rad(0.5), "the boom holds the claw clear while driving (%s degrees)" % held)
	assert_true(absf(model.rotation.x) < deg_to_rad(1.0), "level once up to speed")
	_drive(rig, 0.0, 0.1)
	assert_true(model.rotation.x < -deg_to_rad(1.5), "stopping dips it")
	_drive(rig, 0.0, 1.5)
	assert_true(is_zero_approx(sh.rotation.x) and absf(model.rotation.x) < 0.001, "settled")
	pair[1].free()
	pair = _rig_for("buzzard", 2)
	rig = pair[0]
	model = pair[1]
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.5, 0.0, 1.0)   # a left turn
	assert_true(model.rotation.z > deg_to_rad(5.0), "a flyer banks into a left turn, the left wing down (%f)" % rad_to_deg(model.rotation.z))
	assert_true((rig.joints["nacelle_l"] as Node3D).rotation.x < -deg_to_rad(5.0), "the nacelles tilt forward under way")
	pair[1].free()
	pair = _rig_for("clydesdale", 2)
	rig = pair[0]
	assert_eq(float(rig.move.get("bank", 0.0)), 0.0, "a walker never banks")
	var sway := 0.0
	for key in rig.gait.get("body", []):
		sway = maxf(sway, absf(float(key[6])))
	var widest := 0.0
	for i in range(90):
		rig.drive(MechRig.MOVE_REF_SPEED, 0.0, 1.0, 1.0 / 60.0)
		widest = maxf(widest, absf(pair[1].rotation.z))
	assert_true(widest <= deg_to_rad(sway) + 0.001, "through a hard turn it only rolls its own sway (%f, sway %f)" % [rad_to_deg(widest), sway])
	pair[1].free()


func test_every_gait_names_joints_and_parts_the_model_has() -> void:
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var g: Dictionary = side.get("gait", {})
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		for d in ["tracks", "wheels", "steer", "aim", "hold"]:
			for jn in g.get(d, {}).keys():
				assert_true(rig.joints.has(jn), "%s: the gait's %s names joint %s" % [id, d, jn])
		for tracks in [g.get("tracks", {}), g.get("takeoff", {}).get("tracks", {}), g.get("landing", {}).get("tracks", {})]:
			for jn in (tracks as Dictionary).keys():
				assert_true(rig.joints.has(jn), "%s: the gait's takeoff or landing names joint %s" % [id, jn])
				var lim: Dictionary = side["joints"][jn].get("limits", {}) if side["joints"].has(jn) else {}
				for key in tracks[jn]["keys"]:
					var deg := Vector3(float(key[1]), float(key[2]), float(key[3]))
					assert_eq(MechRig.clamp_degrees(deg, lim), deg, "%s: the stride keeps %s inside its limits" % [id, jn])
		if g.has("turn"):
			assert_true(side.get("gait_options", {}).has(str(g["turn"])), "%s: it turns on the spot by an option it has (%s)" % [id, g["turn"]])
		for part in g.get("treads", {}).get("parts", []):
			var found := false
			for mi in pair[1].find_children("*", "MeshInstance3D", true, false):
				if MechRig.labelled(str(mi.name), str(part)):
					found = true
			assert_true(found, "%s: a tread mesh named %s" % [id, part])
		pair[1].free()
	assert_true(MechRig.labelled("tread_001", "tread"), "the importer's numbering is the same label")
	assert_false(MechRig.labelled("tread_deck", "tread"), "another label is not")


func test_a_pilot_on_the_move_starts_no_act() -> void:
	var pair := _rig_for("nemesis", 3)
	var rig: MechRig = pair[0]
	rig.debug = "1"
	for i in range(120):
		rig.drive(MechRig.MOVE_REF_SPEED, 0.0, 0.0, 1.0 / 60.0)
		rig.tick(1.0 / 60.0)
	assert_eq(rig.last_act, "", "two seconds under way with the debug switch on and no act began")
	rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
	assert_false(rig._square.is_empty(), "stopped, it squares up")
	while not rig._square.is_empty():
		rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
		rig.tick(1.0 / 60.0)
		assert_eq(rig.last_act, "", "and starts no act while it does")
	_drive(rig, 0.0, 1.0)
	for i in range(8 * 60):   # longer than the longest gap between acts
		rig.tick(1.0 / 60.0)
	assert_ne(rig.last_act, "", "standing again, the acts resume")
	pair[1].free()


func test_a_turret_turns_with_the_hull_on_the_move() -> void:
	# Ryan, 4 October, the third pass: holding the aim was not worth the complexity.
	for id in ["wild_boar", "prairie_dog"]:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		assert_false(rig.gait.has("hold_aim"), "%s: no held aim in the sidecar" % id)
		_drive(rig, MechRig.MOVE_REF_SPEED, 0.5, 0.0, 1.0)   # half a second turning left at a radian a second
		assert_true(is_zero_approx((rig.joints["turret"] as Node3D).rotation.y), "%s: the turret stays with the hull through a turn" % id)
		pair[1].free()


func test_a_slide_drifts_the_body_off_its_path() -> void:
	var pair := _rig_for("dingo", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	var slide := float(rig.move.get("slide", 0.0))
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.0, deg_to_rad(90.0))   # a step square to the left of its facing
	assert_true(model.position.x > 0.8 * slide * MechRig.DRIFT_UNITS, "the body sits off the path on the outside, to the right (%f)" % model.position.x)
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.5, 0.0)
	assert_true(absf(model.position.x) < 0.3, "back over its path once the travel is straight ahead")
	pair[1].free()
	pair = _rig_for("clydesdale", 2)
	rig = pair[0]
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.0, deg_to_rad(90.0))
	assert_true(is_zero_approx(pair[1].position.x), "a machine with no slide never drifts")
	pair[1].free()


func test_steering_eases_in_and_a_gait_starts_in_another() -> void:
	# Ryan, 7 October, the nineteenth notes: the Prairie Dog's front wheels jumped from straight to
	# full lock (the gain was read per degree a second); the Clydesdale took off straight into
	# its gallop. A knuckle now comes round on a servo, eased toward its limit, and a gait can
	# name an option it starts and stops in.
	var pair := _rig_for("prairie_dog", 2)
	var rig: MechRig = pair[0]
	var steer: Node3D = rig.joints["steer_fl"]
	var last := steer.rotation_degrees.y
	var worst := 0.0
	for i in range(30):
		rig.drive(200.0, 0.0, 3.0, 1.0 / 60.0)   # a hard left turn, all at once
		worst = maxf(worst, absf(steer.rotation_degrees.y - last))
		last = steer.rotation_degrees.y
	assert_true(worst < 6.0, "no jump to full lock: at most %f degrees a frame" % worst)
	assert_true(last > 20.0 and last < 32.0, "and it comes round toward full lock (%f)" % last)
	pair[1].free()
	pair = _rig_for("clydesdale", 2)
	rig = pair[0]
	rig.top_speed = 66.0
	for i in range(60):
		rig.drive(6.0, 0.0, 0.0, 1.0 / 60.0)
	assert_true(rig.start_weight() > 0.99, "barely moving, it trots (%f of it)" % rig.start_weight())
	for i in range(30):
		rig.drive(66.0, 0.0, 0.0, 1.0 / 60.0)
	assert_true(rig.changing(), "at full speed off the mark it plays the stride it changes gait in (the twenty-second notes)")
	for i in range(150):
		rig.drive(66.0, 0.0, 0.0, 1.0 / 60.0)
	assert_true(not rig.changing() and rig.start_weight() < 0.01, "then it gallops (%f trot)" % rig.start_weight())
	pair[1].free()


## The most each leg joint turns in a frame over `frames` sixtieths of a second of a run from a
## standstill to 66 units a second over 1.4 s (after the first `after`), read four steps a frame: a
## frame's own difference averages a sharp key away (the trot's turns read a third slower at sixty
## steps a second than they are).
func _leg_turns(rig: MechRig, frames: int, after: int) -> Dictionary:
	rig.top_speed = 66.0
	var out := {}
	var last := {}
	for i in range(frames * 4):
		var f := float(i) / 4.0
		rig.drive(minf(66.0, 66.0 * f / 60.0 / 1.4), 0.0, 0.0, 1.0 / 240.0)
		for l in ["fl", "fr", "hl", "hr"]:
			for j in ["hip_", "knee_", "ankle_"]:
				var v := (rig._gait_rot.get(j + l, Vector3.ZERO) as Vector3).x
				if f > after and last.has(j + l):
					out[j + l] = maxf(float(out.get(j + l, 0.0)), absf(v - float(last[j + l])) * 4.0)
				last[j + l] = v
	return out


func test_changing_gait_never_flicks_a_leg() -> void:
	# Ryan, 7 October, the twenty-second notes: off the mark the Clydesdale's trot crossfaded into
	# its gallop wherever each leg was, and a hoof's third step came out fast and short. Its
	# change of gait is now a stride worked out foot by foot, so no leg joint turns faster in a
	# frame than the faster of its two gaits run steadily at that pace.
	var pair := _rig_for("clydesdale", 2)
	var start := _leg_turns(pair[0], 240, 0)
	pair[1].free()
	pair = _rig_for("clydesdale", 2)
	var gallop := _leg_turns(pair[0], 360, 240)
	pair[1].free()
	pair = _rig_for("clydesdale", 2)
	(pair[0] as MechRig).use_gait((pair[0] as MechRig).gait_options["trot"])
	var trot := _leg_turns(pair[0], 360, 120)
	pair[1].free()
	for name in start.keys():
		var most := maxf(float(gallop[name]), float(trot[name]))
		assert_true(float(start[name]) <= most * 1.05, "%s turns at most %.1f degrees a frame setting off (%.1f; the gaits %.1f and %.1f)" % [name, most, start[name], gallop[name], trot[name]])


func test_turning_in_place_steps_the_legs_round_and_nothing_banks_standing() -> void:
	# Ryan, 7 October, the twentieth notes: a machine turns onto its way before it sets off, so a
	# walker turning on the spot steps round rather than sliding on its feet, and a flyer yawing
	# in place keeps level.
	var pair := _rig_for("clydesdale", 2)
	var rig: MechRig = pair[0]
	var d0 := rig._dist
	for i in range(60):
		rig.drive(0.0, 0.0, 1.5, 1.0 / 60.0)
	assert_true(rig.moving and rig._dist - d0 > 10.0, "it steps as it turns (%f units of stride)" % (rig._dist - d0))
	assert_true(rig._dist - d0 <= MechRig.PIVOT_CAP * rig.top_speed + 0.01, "never faster than it walks, well under (%f in a second)" % (rig._dist - d0))
	for i in range(120):
		rig.drive(0.0, 0.0, 0.05, 1.0 / 60.0)
	assert_true(not rig.moving, "a slow settle is not a step")
	pair[1].free()
	pair = _rig_for("buzzard", 2)
	rig = pair[0]
	for i in range(60):
		rig.drive(0.0, 0.0, 1.5, 1.0 / 60.0)
	assert_true(absf(rig._bank) < 0.5, "a flyer yawing in place does not bank (%f)" % rig._bank)
	for i in range(60):
		rig.drive(150.0, 0.0, 1.5, 1.0 / 60.0)
	assert_true(absf(rig._bank) > 20.0, "and banks at speed (%f)" % rig._bank)
	pair[1].free()


## A gait over one of a model's joints, no entry's own: 30 degrees held on `jn` under way; a takeoff
## over 20 units that dips it to -40 halfway and meets the hold, and a landing over 20 that bows it
## to -20 halfway and rests (MechRig.use_gait reads both, each played once over its travel).
func _strided_gait(jn: String, takeoff: bool, landing: bool) -> Dictionary:
	var g := {"stride": 40.0, "ease": "smooth", "tracks": {}, "body": [], "hold": {jn: [30.0, 0.0, 0.0]}}
	if takeoff:
		g["takeoff"] = {"length": 20.0, "tracks": {jn: {"keys": [[0.0, 0.0, 0.0, 0.0], [0.5, -40.0, 0.0, 0.0], [1.0, 30.0, 0.0, 0.0]]}}, "body": []}
	if landing:
		g["landing"] = {"length": 20.0, "tracks": {jn: {"keys": [[0.0, 30.0, 0.0, 0.0], [0.5, -20.0, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0]]}}, "body": []}
	return g


func _gait_x(rig: MechRig, jn: String) -> float:
	return (rig._gait_rot.get(jn, Vector3.ZERO) as Vector3).x


func test_a_takeoff_plays_from_standing_over_its_travel_and_gives_way_to_the_gait() -> void:
	# Ryan, 3 December, of the Macaque's dash: "Make it step into the dash?" A takeoff is a stride of the
	# whole machine played once over the first of its travel from standing, keyed to the travel itself (a
	# foot it plants stays planted however the map gathers speed), in place of all the gait does, and it
	# gives way to the gait over its last stretch (MechRig.TAKEOFF_FADE), toward the gait's hold of 30.
	var pair := _rig_for("nemesis", 2)
	var rig: MechRig = pair[0]
	rig.use_gait(_strided_gait("hip_l", true, false))
	var handing := func(at: float, own: float) -> float: return lerpf(own, 30.0, smoothstep(MechRig.TAKEOFF_FADE, 1.0, at))
	_drive(rig, 10.0, 1.0)   # ten units of its twenty
	assert_true(absf(_gait_x(rig, "hip_l") - handing.call(0.5, -40.0)) < 1.5, "halfway through its travel it is the takeoff's own pose as it hands over, whatever the gait's blend (%f)" % _gait_x(rig, "hip_l"))
	_drive(rig, 2.0, 1.0)   # slower: two more units, and it goes by the travel, not the time
	assert_true(absf(_gait_x(rig, "hip_l") - handing.call(0.6, -26.0)) < 2.0, "at twelve units it is where the stride is at twelve (%f)" % _gait_x(rig, "hip_l"))
	_drive(rig, 10.0, 1.0)
	assert_true(rig._off < 0.0 and absf(_gait_x(rig, "hip_l") - 30.0) < 0.5, "through it, the gait holds (%f)" % _gait_x(rig, "hip_l"))
	# Slowing to a crawl and on again is no new start; standing still and off again is.
	_drive(rig, 1.0, 0.5)
	_drive(rig, 10.0, 0.5)
	assert_true(rig._off < 0.0, "never stopped, it plays no takeoff")
	_drive(rig, 0.0, 2.0)
	assert_false(rig.moving, "stood still")
	_drive(rig, 10.0, 0.5)
	assert_true(rig._off > 4.0 and rig._off < 6.0, "off again from standing, it takes off again (%f units in)" % rig._off)
	# Let go before it is through, it stands down as the gait's blend does, from where it stood.
	var worst := 0.0
	var last := _gait_x(rig, "hip_l")
	for i in range(90):
		rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
		worst = maxf(worst, absf(_gait_x(rig, "hip_l") - last))
		last = _gait_x(rig, "hip_l")
	assert_true(worst < 4.0 and absf(last) < 0.01, "and comes home without a jump (%f degrees a frame at most, %f at the end)" % [worst, last])
	pair[1].free()


func test_a_landing_plays_over_the_travel_left_and_finishes_standing() -> void:
	# The landing is the takeoff's other end, over the last of the travel, keyed to what is left of it (the
	# driver tells the rig: MovePath on the map, the hangar's route), never back, and finished where it
	# stands once stopped. A run with no travel left known (the hangar's walk, let go) never lands; its gait
	# stands down by its own blend.
	var pair := _rig_for("nemesis", 2)
	var rig: MechRig = pair[0]
	rig.use_gait(_strided_gait("hip_l", false, true))
	_drive(rig, 10.0, 1.0)
	assert_true(absf(_gait_x(rig, "hip_l") - 30.0) < 0.5, "under way, nothing left to tell, the gait alone (%f)" % _gait_x(rig, "hip_l"))
	var left := 40.0
	while left > 10.0:
		rig.drive(10.0, 0.0, 0.0, 1.0 / 60.0, left)
		left -= 10.0 / 60.0
	assert_true(absf(_gait_x(rig, "hip_l") + 20.0) < 1.5, "ten units from the stop it is halfway down its landing (%f)" % _gait_x(rig, "hip_l"))
	rig.drive(10.0, 0.0, 0.0, 1.0 / 60.0, 30.0)
	assert_true(absf(_gait_x(rig, "hip_l") + 20.0) < 1.5, "and never back up it (%f)" % _gait_x(rig, "hip_l"))
	_drive(rig, 0.0, 1.5)
	assert_true(rig._landed >= 1.0 and absf(_gait_x(rig, "hip_l")) < 0.01, "stopped short, it lands where it stands (%f)" % _gait_x(rig, "hip_l"))
	pair[1].free()
	pair = _rig_for("nemesis", 2)
	rig = pair[0]
	rig.use_gait(_strided_gait("hip_l", false, true))
	_drive(rig, 10.0, 1.0)
	var lands := false
	for i in range(120):
		rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
		lands = lands or (rig._landed > 0.0 and rig._landed < 1.0)
	assert_false(lands, "with no travel left told, no landing plays")
	assert_true(absf(_gait_x(rig, "hip_l")) < 0.01, "and it stands down all the same")
	pair[1].free()


func test_a_turn_option_steps_round_on_the_spot_and_the_gait_comes_up_only_as_it_travels() -> void:
	# The twentieth notes: a walker turning on the spot steps round rather than sliding on its feet. A gait
	# may name an option to step round in (the Macaque, which moves by a dash, turns on the spot by its
	# walk), so the gait itself comes up only as the machine travels.
	var pair := _rig_for("nemesis", 2)
	var rig: MechRig = pair[0]
	rig.gait_options["round"] = {"stride": 30.0, "ease": "smooth", "body": [], "hold": {"knee_l": [-15.0, 0.0, 0.0]},
		"tracks": {"hip_l": {"keys": [[0.0, 20.0, 0.0, 0.0], [0.5, -20.0, 0.0, 0.0], [1.0, 20.0, 0.0, 0.0]], "phase": 0.0}}}
	var g := _strided_gait("hip_r", false, false)
	g["turn"] = "round"
	rig.use_gait(g)
	var lo := INF
	var hi := -INF
	for i in range(90):
		rig.drive(0.0, 0.0, 1.5, 1.0 / 60.0)
		lo = minf(lo, _gait_x(rig, "hip_l"))
		hi = maxf(hi, _gait_x(rig, "hip_l"))
	assert_true(rig.moving and hi - lo > 20.0, "turning on the spot it steps round in its option (the hip from %f to %f)" % [lo, hi])
	assert_true(absf(_gait_x(rig, "knee_l") + 15.0) < 0.5, "the option's own hold with it (%f)" % _gait_x(rig, "knee_l"))
	assert_true(rig._blend < 0.01 and absf(_gait_x(rig, "hip_r")) < 0.01, "and nothing of the gait comes up (%f)" % rig._blend)
	_drive(rig, 10.0, 1.0)
	assert_true(absf(_gait_x(rig, "hip_r") - 30.0) < 0.5 and absf(_gait_x(rig, "knee_l")) < 0.01, "travelling, the gait and not the option (%f, %f)" % [_gait_x(rig, "hip_r"), _gait_x(rig, "knee_l")])
	_drive(rig, 0.0, 1.5)
	assert_false(rig.moving, "and it stands")
	pair[1].free()


func test_the_stop_and_go_debug_drive_runs_from_rest_to_rest() -> void:
	# RIFTGATE_MOVE_DEBUG=stop: moves of the map's own from standing to standing (MovePath), at the
	# machine's own pace and pull away with a stand between, so each shows a walker pulling away and
	# squaring up and a takeoff and a landing, the travel left counted down to each stop.
	var pair := _rig_for("nemesis", 2)
	var rig: MechRig = pair[0]
	rig.top_speed = 60.0
	rig.debug_stop = true
	var dt := 1.0 / 600.0
	var r: Array = rig.debug_drive(dt)
	var whole: float = rig._debug_path.length()
	assert_true(float(r[0]) < 1.0 and absf(float(r[1]) - whole) < 0.5, "it sets off from standing with the whole move ahead (%s against %f)" % [str(r), whole])
	var top := float(r[0])
	var gone := float(r[0]) * dt
	var last := float(r[1])
	var shrinks := true
	var stand := 0.0
	var longest := 0.0
	var t := dt
	while t < rig._debug_path.duration + MechRig.STOP_DEBUG_REST - 2.0 * dt:
		r = rig.debug_drive(dt)
		t += dt
		if float(r[0]) > 0.0:
			top = maxf(top, float(r[0]))
			gone += float(r[0]) * dt
			shrinks = shrinks and float(r[1]) <= last + 0.001
			last = float(r[1])
		else:
			assert_true(is_inf(float(r[1])), "standing, it has no travel left to tell (%s)" % str(r))
			stand += dt
			longest = maxf(longest, stand)
	assert_true(absf(top - 60.0) < 0.5, "it cruises at the machine's full pace (%f)" % top)
	assert_true(shrinks and last < 0.5, "the travel it tells counts down to the stop (%f at the last)" % last)
	assert_true(absf(gone - whole) < 0.5, "and comes to what it covers (%f against %f)" % [gone, whole])
	assert_true(longest > MechRig.STOP_DEBUG_REST - 0.05 and longest <= MechRig.STOP_DEBUG_REST + 0.01, "then it stands its stand (%f)" % longest)
	rig.debug_move = true
	var moved := false
	var stood := false
	for i in range(int((rig._debug_path.duration + MechRig.STOP_DEBUG_REST) * 60.0) + 60):
		rig.tick(1.0 / 60.0)
		moved = moved or rig.moving
		stood = stood or (moved and not rig.moving)
	assert_true(moved and stood, "the switch runs it and stands it")
	pair[1].free()


func test_a_foot_a_takeoff_or_a_landing_plants_stays_where_it_stands() -> void:
	# Every takeoff and landing the recipes write keeps a foot it puts down where it stands while the
	# machine travels over it (the twentieth notes' sliding feet, the takeoff's and the landing's own: they
	# are keyed to the travel for it), over a run from standing to standing.
	var read := 0
	for id in _machines:
		var g: Dictionary = MechRig.load_sidecar(id).get("gait", {})
		if not g.has("takeoff") and not g.has("landing"):
			continue
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		var feet: Array = rig.joints.keys().filter(func(jn): return str(jn).begins_with("ankle"))
		var rest := {}
		var runs := {}
		for f in feet:
			rest[f] = _in_model(rig.joints[f], model).origin.y
			runs[f] = [[]]
		rig.debug_stop = true   # the stop-and-go debug drive's move, then half a second of its stand
		var travel := 0.0
		var t := 0.0
		var end := INF
		while t < end:
			var run: Array = rig.debug_drive(1.0 / 240.0)
			end = rig._debug_path.duration + 0.5
			travel += float(run[0]) / 240.0
			rig.drive(float(run[0]), 0.0, 0.0, 1.0 / 240.0, float(run[1]))
			for f in feet:
				var at := _in_model(rig.joints[f], model).origin
				var cur: Array = runs[f][(runs[f] as Array).size() - 1]
				if at.y < float(rest[f]) + 0.3:
					cur.append([at.z - travel, at.x])   # forward is -z: the floor under it runs back as it travels
				elif not cur.is_empty():
					(runs[f] as Array).append([])
			t += 1.0 / 240.0
		for f in feet:
			for run in runs[f]:
				if (run as Array).size() < 5:
					continue
				var along: Array = (run as Array).map(func(sm): return float(sm[0]))
				var across: Array = (run as Array).map(func(sm): return float(sm[1]))
				assert_true(along.max() - along.min() < 0.8, "%s: %s stays put along its way while it is down (%f units)" % [id, f, along.max() - along.min()])
				assert_true(across.max() - across.min() < 0.8, "%s: and across it (%f units)" % [f, across.max() - across.min()])
		read += 1
		pair[1].free()
	assert_true(read >= 1, "the strides read (%d)" % read)


func test_the_hovercraft_have_acts_and_cornering_numbers() -> void:
	for id in ["stingray", "puffin"]:
		var side := MechRig.load_sidecar(id)
		assert_true(side.get("acts", []).size() >= 3, "%s has several acts" % id)
	# Ryan, 5 October: both oversteer through corners, like the Dingo; the Stingray faces its
	# heading (no longer a helicopter holding its final facing) and noses down into its travel.
	# Ryan, 3 November: the Puffin, "more speedboat-ey now", banks a little in its turns (the fifth
	# notes had kept it flat), far less than the jets.
	var puffin: Dictionary = MechRig.load_sidecar("puffin")["move"]
	assert_true(float(puffin.get("bank", 0.0)) > 0.0 and float(puffin.get("bank", 0.0)) < 20.0 and float(puffin.get("oversteer", 0.0)) > 0.0, "the Puffin oversteers and banks a little")
	var stingray: Dictionary = MechRig.load_sidecar("stingray")["move"]
	assert_true(float(stingray.get("oversteer", 0.0)) > 0.0 and is_zero_approx(float(stingray.get("strafe", 0.0))), "the Stingray oversteers and faces its heading")
	assert_true(stingray.has("tilt") and float(stingray["tilt"][0]) > 20.0, "and noses down hard into its travel, its fans its propulsion")
	assert_true(float(MechRig.load_sidecar("dingo")["move"].get("oversteer", 0.0)) >= 1.0, "the Dingo oversteers most")


func test_the_stingray_noses_into_its_travel() -> void:
	# The tilt (a helicopter's, 3 October): it leans into its travel by its speed. Ryan, 5
	# October: the Stingray keeps it, harder forward, since its fans are its propulsion.
	var pair := _rig_for("stingray", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.5)   # straight ahead
	assert_true(model.rotation.x < -deg_to_rad(15.0), "forward: the nose drops hard (%f)" % rad_to_deg(model.rotation.x))
	assert_true(absf(model.rotation.z) < deg_to_rad(0.5), "level across")
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.5, PI)   # backing
	assert_true(model.rotation.x > deg_to_rad(8.0), "backward: the nose comes up (%f)" % rad_to_deg(model.rotation.x))
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.5, deg_to_rad(90.0))   # slipping left
	# The node's z points backward, so a positive turn about it drops the left side (the same
	# sign the Buzzard's bank into a left turn reads).
	assert_true(model.rotation.z > deg_to_rad(4.0), "left: the left side drops (%f)" % rad_to_deg(model.rotation.z))
	_drive(rig, 0.0, 3.0)
	assert_true((model.rotation - rig._body_rest_rot).length() < deg_to_rad(0.3), "level again on station")
	pair[1].free()
	pair = _rig_for("puffin", 2)
	rig = pair[0]
	assert_true(is_zero_approx(float(rig.move.get("strafe", 0.0))), "the Puffin faces its heading")
	_drive(rig, MechRig.MOVE_REF_SPEED, 1.5, 0.0, 1.0)
	assert_true(pair[1].rotation.z > deg_to_rad(2.0) and pair[1].rotation.z < deg_to_rad(15.0), "and leans a little into a left turn (%f)" % rad_to_deg(pair[1].rotation.z))
	pair[1].free()


func test_an_oversteering_nose_leads_into_the_corner() -> void:
	# Ryan, 5 October: the Dingo lagged through its turns where it should drift into them, and
	# the hovercraft the same: oversteer, not understeer. The nose aims past where the path
	# will head a moment on, into the turn and before it, within a limit; none without
	# oversteer.
	assert_true(Map3D.oversteer_lead(1.0, 1.0) > 0.2, "a path turning left puts the nose further left")
	assert_true(Map3D.oversteer_lead(-1.0, 1.0) < -0.2, "and right, right")
	assert_true(is_equal_approx(Map3D.oversteer_lead(50.0, 1.0), Map3D.oversteer_max(1.0)), "within a limit")
	assert_true(is_equal_approx(Map3D.oversteer_max(0.35), Map3D.OVERSTEER_MAX) and is_equal_approx(Map3D.oversteer_ahead(0.35), Map3D.OVERSTEER_AHEAD) and is_equal_approx(Map3D.oversteer_gain(0.35), Map3D.OVERSTEER_GAIN), "a jet's as it was")
	assert_true(Map3D.oversteer_window(2.0) > Map3D.OVERSTEER_WINDOW and Map3D.oversteer_rate(2.0) < Map3D.OVERSTEER_RATE, "a drifter averages a longer stretch and turns in on a softer spring")
	assert_true(is_zero_approx(Map3D.oversteer_lead(1.0, 0.0)), "nothing without oversteer")
	assert_true(Map3D.oversteer_lead(1.0, 0.5) < Map3D.oversteer_lead(1.0, 1.0), "less for less")


func test_the_map_turns_a_strafing_machine_to_its_final_facing() -> void:
	var heading := 1.0
	var final := -2.0
	assert_true(is_equal_approx(Map3D.facing_target(heading, final, 0.0), heading), "no strafe: the nose follows the heading")
	assert_true(is_equal_approx(Map3D.facing_target(heading, final, 1.0), final), "a full strafe: the nose goes where the move ends facing")
	var yaw_north := Map3D.facing_yaw(1)
	var yaw_south := Map3D.facing_yaw(4)
	assert_true(absf(wrapf(yaw_north - yaw_south, -PI, PI)) > PI - 0.01, "the six facings are yaws, opposite ones half a turn apart")


func test_a_hovercraft_balances_on_its_cushion() -> void:
	# Ryan, 5 October: a hovercraft's idle is not the flyers' bob but a platform on the water,
	# its attitude adjusting every way as the currents change, trying to stay level.
	var a := HoverBalance.new(3)
	var b := HoverBalance.new(3)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var moved := 0.0
	var last := Vector3.ZERO
	for i in range(60 * 30):
		a.step(1.0 / 60.0)
		b.step(1.0 / 30.0 if i % 2 == 0 else 0.0)
		var now := Vector3(a.pitch, a.roll, a.heave)
		lo = lo.min(now)
		hi = hi.max(now)
		moved += (now - last).length()
		last = now
	assert_true(is_equal_approx(a.pitch, b.pitch) and is_equal_approx(a.roll, b.roll), "the same seed balances the same whatever the frame rate")
	assert_true(lo.x < -0.02 and hi.x > 0.02 and lo.y < -0.02 and hi.y > 0.02, "it tips every way: nose and tail, either side (%s to %s)" % [lo, hi])
	assert_true(maxf(absf(lo.x), hi.x) < 0.2 and maxf(absf(lo.y), hi.y) < 0.2, "and catches itself near level")
	assert_true(hi.z - lo.z > 0.5, "it rides up and down too")
	assert_true(moved > 1.0, "never still")
	var c := HoverBalance.new(4)
	for i in range(600):
		c.step(1.0 / 60.0)
	assert_false(is_equal_approx(c.pitch, a.pitch), "another seed, another beat")


func test_a_machine_is_drawn_as_big_as_its_class() -> void:
	# Ryan, 5 October: the machines' scale. Every chassis has a class by mass; the map draws
	# a heavier class wider and the skirmish fills more of a slot with it, lightest first.
	var db := ContentDB.load_default()
	var last_fit := 0.0
	var last_fill := 0.0
	for size in ContentDB.SIZES:
		assert_true(Map3D.SIZE_FIT.has(size) and MechView3D.SIZE_FILL.has(size), "%s has a width on the map and a fill in the skirmish" % size)
		assert_true(Map3D.fit_for(size) > last_fit and float(MechView3D.SIZE_FILL[size]) > last_fill, "%s is drawn bigger than the class below it" % size)
		last_fit = Map3D.fit_for(size)
		last_fill = float(MechView3D.SIZE_FILL[size])
	assert_true(is_equal_approx(Map3D.fit_for("no such class"), Map3D.fit_for("heavy")), "an unknown class is drawn as a heavy")
	for id in db.chassis.keys():
		assert_true(ContentDB.SIZES.has(str(db.chassis[id].get("size", ""))), "%s has a class by mass" % id)
	var extent := Vector2(80.0, 96.0)
	var shown := MechView3D.view_height(extent, 160.0 / 192.0, float(MechView3D.SIZE_FILL["light"]))
	assert_true(is_equal_approx(extent.y / shown, MechView3D.FILL * float(MechView3D.SIZE_FILL["light"])), "a light machine fills that share of its slot's height in the skirmish")
	assert_true(is_equal_approx(MechView3D.view_height(extent, 160.0 / 192.0), extent.y / MechView3D.FILL), "and the codex frames it whole")


func test_a_hovercraft_eases_down_and_takes_no_gust_through_an_act() -> void:
	# Ryan, 5 October, the sixth notes: a gust jerked the Stingray in the middle of its scan. A
	# gust is a push over half a second, never a knock in a frame, and through an act none comes
	# and the balance eases down to a share of itself.
	var free := HoverBalance.new(9)
	var calm := HoverBalance.new(9)
	calm.quiet = true
	var dt := 1.0 / 60.0
	var widest_free := 0.0
	var widest_calm := 0.0
	var worst_jolt := 0.0
	var last := Vector2.ZERO
	var last_rate := Vector2.ZERO
	for i in range(60 * 20):
		free.step(dt)
		calm.step(dt)
		if i > 120:
			widest_free = maxf(widest_free, Vector2(free.pitch, free.roll).length())
			widest_calm = maxf(widest_calm, Vector2(calm.pitch, calm.roll).length())
		var now := Vector2(free.pitch, free.roll)
		var rate := (now - last) / dt
		if i > 2:
			worst_jolt = maxf(worst_jolt, (rate - last_rate).length())
		last = now
		last_rate = rate
	assert_true(widest_calm < widest_free * 0.5, "an act's balance is a share of the free one (%f against %f)" % [widest_calm, widest_free])
	assert_true(worst_jolt < 0.02, "and a gust never changes the attitude's rate at a stroke (%f radians a second in a frame)" % worst_jolt)


## A heat glow carries its machine's heat (Ryan, 20 November: "Could the Puffin glow change colours
## based on its heat?"): the Puffin's shield-lit parts wear the shield's blue with its heat at nothing
## and the furnace's red-orange at its maximum, a blend between, their light climbing as it fills and
## beating past the maximum, so the load reads by light and beat as well as hue; their halos wear the
## same tile. A machine with none shows nothing.
func test_a_heat_glow_carries_its_machines_heat_in_its_colour_and_its_light() -> void:
	var side := MechRig.load_sidecar("puffin")
	var hg: Dictionary = side.get("heat_glow", {})
	assert_true((hg.get("parts", []) as Array).has("projector_core"), "the Puffin's projector carries its heat")
	for p in hg.get("parts", []):
		assert_true((side.get("glow_parts", []) as Array).has(p), "%s is a lit part" % p)
	var cold := Color(float(hg["cold"][0]), float(hg["cold"][1]), float(hg["cold"][2]))
	var hot := Color(float(hg["hot"][0]), float(hg["hot"][1]), float(hg["hot"][2]))
	assert_true(hot.b == 0.0 and hot.r > hot.g, "heat's end is red and green alone, red leading")
	var view := MechView3D.make("puffin", "kestrel", "clean", "", MechView3D.YAW_FRONT, Vector2i(64, 64), false, {}, [])
	var rig: MechRig = view.rig
	var mats: Array = rig.heat_glow.get("mats", [])
	assert_true(mats.size() > 0, "its shield-lit parts are lit materials")
	var m: StandardMaterial3D = mats[0][0]
	assert_eq(m.emission_texture, rig.heat_glow["tile"], "its lit parts wear the glow's own tile")
	var shown := func() -> Color: return (rig.heat_glow["image"] as Image).get_pixel(0, 0)   # the tile's image, as it was last filled (a headless texture reads nothing back)
	var near := func(a: Color, b: Color) -> bool: return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01
	var rest := MechRig._rest_of(m)
	rig.settle_heat(0.0)
	assert_true(near.call(shown.call(), cold), "cold, it wears the shield's blue (%s)" % shown.call())
	assert_true(absf(m.emission_energy_multiplier - rest) < 0.001, "at its rest light")
	rig.settle_heat(0.5)
	assert_true(near.call(shown.call(), cold.lerp(hot, 0.5)), "half full, the blend (%s)" % shown.call())
	rig.settle_heat(1.0)
	assert_true(near.call(shown.call(), hot), "at its maximum, the furnace's red-orange (%s)" % shown.call())
	assert_true(absf(m.emission_energy_multiplier - rest * MechRig.light(MechRig.HEAT_GLOW_FULL)) < 0.001, "burning HEAT_GLOW_FULL rests over its own")
	for h in rig._halos.get(m, []):
		assert_eq((h as ShaderMaterial).get_shader_parameter("tile"), m.emission_texture, "its halo wears the same tile")
	# It follows a new heat over a moment, and past the maximum it beats.
	rig.settle_heat(0.0)
	assert_true(rig.show_heat(1.0), "a new heat")
	assert_false(rig.show_heat(1.0), "the same heat changes nothing")
	rig.tick(0.05)
	assert_true(rig.heat_shown() > 0.0 and rig.heat_shown() < 1.0, "warming over a moment (%f)" % rig.heat_shown())
	rig.tick(2.0)
	assert_true(absf(rig.heat_shown() - 1.0) < 0.01, "and there")
	rig.settle_heat(1.5)
	var lights: Array = []
	for i in range(40):
		rig.tick(1.0 / 40.0)
		lights.append(rig.heat_light())
	assert_true(lights.min() >= MechRig.HEAT_GLOW_FULL - 0.01 and lights.max() > lights.min() + MechRig.HEAT_GLOW_BEAT * 0.5, "past the maximum it beats above its full light (%f to %f)" % [lights.min(), lights.max()])
	# RIFTGATE_HEAT_GLOW_DEBUG runs it from nothing to past the maximum and back, to judge it running.
	rig.heat_glow_debug = true
	rig._heat_debug_t = 0.0
	rig.tick(MechRig.HEAT_GLOW_DEBUG_PERIOD * 0.5)
	assert_true(rig._heat_want > 1.0, "the switch takes it past the maximum at its middle (%f)" % rig._heat_want)
	assert_false(rig.show_heat(0.0), "and the screen's heat waits on it")
	view.free()
	var plain := MechView3D.make("kite", "kestrel", "clean", "", MechView3D.YAW_FRONT, Vector2i(64, 64), false, {}, [])
	assert_true(plain.rig.heat_glow.is_empty() and not plain.rig.show_heat(1.0), "a machine with no heat glow shows nothing")
	plain.free()


func test_a_count_display_lights_its_first_parts_and_a_fall_flares_them() -> void:
	# The Cassowary's capacitor (Ryan, 2 November: "charging up for the sixth hit of its passive"):
	# a cell lights for each stack of Sustained Recoil and one more for the hit to come (Ryan, 26
	# November: "either only 5, or that it has +1 to the current count"), so all six are lit when
	# its Syntropy Cylinder doubles the next hit, and that hit discharges them, all six flaring, the
	# first lighting again. Headless the cells have no lit surfaces, so their light is read off the
	# display itself.
	var pair := _rig_for("cassowary", 2)
	var rig: MechRig = pair[0]
	assert_eq(rig.count_displays.size(), 1, "one count display")
	var d: Dictionary = rig.count_displays[0]
	assert_eq(str(d["source"]), "sustained_recoil", "showing its Sustained Recoil")
	assert_eq((d["parts"] as Array).size(), 6, "on six cells")
	assert_eq(int(d["ahead"]), 1, "a cell lit ahead, for the hit to come")
	var on := float(d["on"])
	var off := float(d["off"])
	var flare := float(d["flare"])
	assert_true(flare > on and on > off, "a flare brighter than a charged cell, a charged one brighter than a spent one")
	var lit := func(i: int) -> float: return rig.count_light("sustained_recoil", i)
	var settle := func(seconds: float) -> void:
		var t := 0.0
		while t < seconds:
			rig.tick(1.0 / 60.0)
			t += 1.0 / 60.0
	for i in range(6):
		assert_eq(lit.call(i), off, "dark before the fight shows it (cell %d)" % (i + 1))
	assert_true(rig.show_counts({"sustained_recoil": 2}), "the first look")
	assert_eq([lit.call(0), lit.call(1), lit.call(2), lit.call(3)], [on, on, on, off], "two stacks and the hit to come: three lit")
	assert_false(rig.show_counts({"sustained_recoil": 2}), "the same number changes nothing")
	assert_false(rig.show_counts({"ammo": 9}), "nor a number it does not show")
	assert_true(rig.show_counts({"sustained_recoil": 5}), "three hits more")
	settle.call(0.05)
	assert_true(lit.call(3) > off and lit.call(3) < on, "a cell lights over a moment (%f)" % lit.call(3))
	settle.call(0.6)
	assert_eq(rig.count_shown("sustained_recoil"), 6, "five stacks: all six lit, the next hit the one that doubles")
	assert_eq(lit.call(5), on, "the sixth lit")
	assert_true(rig.show_counts({"sustained_recoil": 0}), "the hit that doubles, its stacks spent")
	for i in range(6):
		assert_eq(lit.call(i), flare, "flares every cell (%d)" % (i + 1))
	settle.call(0.3)
	assert_true(lit.call(1) > off and lit.call(1) < flare, "and fades (%f)" % lit.call(1))
	settle.call(2.0)
	assert_eq(lit.call(0), on, "the first lit again: the next hit is the first")
	for i in range(1, 6):
		assert_eq(lit.call(i), off, "the rest dark again (cell %d)" % (i + 1))
	assert_true(rig.show_counts({"sustained_recoil": 9}) and rig.count_shown("sustained_recoil") == 6, "a number past its cells lights them all")
	# RIFTGATE_COUNT_DEBUG counts it up a cell a second until it falls, to judge it running, in
	# cells, its cell ahead among them.
	rig.count_debug = true
	settle.call(1.05)
	assert_eq(rig.count_shown("sustained_recoil"), 0, "past its last cell it falls, every cell dark")
	settle.call(1.0)
	assert_eq(rig.count_shown("sustained_recoil"), 1, "then the switch counts a cell a second")
	settle.call(5.0)
	assert_eq(rig.count_shown("sustained_recoil"), 6, "up to all six")
	pair[1].free()
	var plain := _rig_for("clydesdale", 2)
	assert_false((plain[0] as MechRig).show_counts({"sustained_recoil": 3, "ammo": 3}), "a model with no display shows nothing")
	plain[1].free()


func test_a_spin_is_held_while_the_machine_carries_its_status() -> void:
	# The Cassowary's capacitor turns while it is Spun Up, the status its Negentropy Spinner grants (Ryan, 2
	# November: "It could spin for the spin up component"): up to speed as the status lands, run
	# down and still once it is spent.
	var pair := _rig_for("cassowary", 2)
	var rig: MechRig = pair[0]
	assert_true(rig.held_spins.has("spun_up") and (rig.held_spins["spun_up"] as Dictionary).has("capacitor"), "the capacitor spins while Spun Up")
	rig.acts = []   # an act turns the capacitor too: the held spin alone here
	var cap: Node3D = rig.joints["capacitor"]
	var speed := float(rig.held_spins["spun_up"]["capacitor"])
	var turned := func(seconds: float) -> float:
		var total := 0.0
		var t := 0.0
		while t < seconds:
			var before := cap.rotation.z
			rig.tick(1.0 / 60.0)
			total += absf(wrapf(cap.rotation.z - before, -PI, PI))
			t += 1.0 / 60.0
		return rad_to_deg(total) / seconds
	assert_true(turned.call(0.5) < 0.01, "still while nothing holds it")
	assert_true(rig.hold_spin("spun_up", true), "Spun Up lands")
	assert_false(rig.hold_spin("spun_up", true), "held once")
	assert_true(rig.spin_held("spun_up") and rig.alive(), "held, and the rig keeps ticking")
	turned.call(1.5)
	var fast: float = turned.call(1.0)
	assert_true(absf(fast - speed) < speed * 0.05, "up to its speed (%f a second)" % fast)
	assert_true(rig.hold_spin("spun_up", false), "the spin is spent")
	var slowing: float = turned.call(0.4)
	assert_true(slowing > 30.0 and slowing < fast, "it runs down rather than stopping dead (%f a second)" % slowing)
	turned.call(3.0)
	assert_true(turned.call(0.5) < 0.01, "and stands still")
	# RIFTGATE_SPIN_DEBUG holds it and lets it go in turn, to judge it running.
	rig.spin_debug = true
	turned.call(MechRig.SPIN_DEBUG_PERIOD + 1.5)
	assert_true(rig.spin_held("spun_up") and turned.call(0.5) > speed * 0.8, "the switch holds it after a period")
	turned.call(MechRig.SPIN_DEBUG_PERIOD)
	assert_false(rig.spin_held("spun_up"), "and lets it go after another")
	pair[1].free()
	var plain := _rig_for("clydesdale", 2)
	assert_false((plain[0] as MechRig).hold_spin("spun_up", true), "a model with no held spin holds none")
	plain[1].free()


func test_every_count_display_and_held_spin_names_what_the_game_passes() -> void:
	# A count display shows a number the skirmish passes (MechRig.COUNT_SOURCES, as
	# MechView3D.count_values reads them) and a held spin lasts while a status in sim/effects.gd
	# does, so a renamed source or status fails here rather than leaving a capacitor dark or still.
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		for c in side.get("counts", []):
			assert_true(MechRig.COUNT_SOURCES.has(str(c.get("source", ""))), "%s: its count display shows %s, a number the game passes" % [id, c.get("source", "")])
		for status in (side.get("spin_held", {}) as Dictionary).keys():
			assert_true(Effects.STATUS.has(str(status)), "%s: its spin is held by %s, a status the game lays" % [id, status])
	var u := Unit.mech(0, "A", Vector2i.ZERO)
	u.grant_passive({"id": "test_charge", "name": "Charge", "description": "", "effects": [{"trigger": "static", "effect": "hit_charge", "value": "sustained_recoil", "cap": 5, "times": 2}]})
	Effects.stack(u, Effects.STATUS["sustained_recoil"], Effects.SKIRMISH, "charge", 4, Effects.DECAY_NONE)
	var ms := Skirmish.MechState.new()
	ms.unit = u
	ms.ammo = 3
	var values := MechView3D.count_values(ms)
	assert_eq(values.keys(), MechRig.COUNT_SOURCES, "every source the displays may show, and no other")
	assert_eq(values, {"sustained_recoil": 4, "ammo": 3}, "the Sustained Recoil its weapon hits have stacked, the magazine")


func test_the_cassowary_plants_its_toes_and_rolls_onto_them() -> void:
	# Its stride (31 October): each foot's toes planted flat while the body passes over them, the
	# heel lifting into the push-off before they leave the ground, the body never rolling.
	var pair := _rig_for("cassowary", 2)
	var rig: MechRig = pair[0]
	var model: Node3D = pair[1]
	for key in rig.gait.get("body", []):
		assert_true(is_zero_approx(float(key[6])), "the walk's body never rolls")
	var ball: Node3D = rig.joints["toe_l"]
	var hock: Node3D = rig.joints["ankle_l"]
	var rest_h := _in_model(ball, model).origin.y
	_drive(rig, rig.top_speed, 1.0)
	var samples: Array = []
	var lowest := 1e9
	var t := 0.0
	while t < 2.0 * float(rig.gait["stride"]) / rig.top_speed:
		rig.drive(rig.top_speed, 0.0, 0.0, 1.0 / 240.0)
		var at := _in_model(ball, model).origin
		samples.append([at.y, at.z - rig._dist, _in_model(hock, model).origin.y])
		lowest = minf(lowest, at.y)
		t += 1.0 / 240.0
	var runs: Array = [[]]
	for sm in samples:
		if float(sm[0]) < lowest + 0.3:
			(runs[runs.size() - 1] as Array).append(sm)
		elif not (runs[runs.size() - 1] as Array).is_empty():
			runs.append([])
	var whole := 0
	for run in runs:
		if (run as Array).size() < 5 or run == runs[0] or run == runs[runs.size() - 1]:
			continue   # a stance the window cut into
		whole += 1
		var ys: Array = (run as Array).map(func(sm): return float(sm[1]))
		assert_true(float(ys.max()) - float(ys.min()) < 0.8, "the toes stay put while the body passes over them (%f units)" % (float(ys.max()) - float(ys.min())))
		var heights: Array = (run as Array).map(func(sm): return float(sm[2]))
		assert_true(float(heights[heights.size() - 1]) - float(heights.min()) > 1.5, "the heel lifts before they leave the ground (%f)" % (float(heights[heights.size() - 1]) - float(heights.min())))
	assert_true(whole >= 1, "a whole stance in two strides")
	assert_true(absf(lowest - rest_h) < 0.6, "down on the ground where it stands at rest (%f against %f)" % [lowest, rest_h])
	pair[1].free()


func test_a_spinner_turns_without_end_and_faster_under_way() -> void:
	# Ryan, 6 October, the seventh notes: the Stingray's lift fans turn. A spinner (b.spin) turns
	# on its own axis whatever the machine does, at its idle rate standing and its moving rate
	# once under way, wrapped rather than clamped; the two fans counter-rotate.
	var pair := _rig_for("stingray", 3)
	var rig: MechRig = pair[0]
	assert_true(rig.spinners.has("fan_l") and rig.spinners.has("fan_r"), "the fans are spinners")
	var fan_l: Node3D = rig.joints["fan_l"]
	var fan_r: Node3D = rig.joints["fan_r"]
	var turned := func(node: Node3D, seconds: float, moving: bool) -> float:
		var total := 0.0
		var dt := 1.0 / 60.0
		var t := 0.0
		while t < seconds:
			var before := node.rotation.y
			if moving:
				rig.drive(rig.top_speed if rig.top_speed > 0.0 else 60.0, 0.0, 0.0, dt)
			rig.tick(dt)
			total += wrapf(node.rotation.y - before, -PI, PI)
			t += dt
		return rad_to_deg(total) / seconds
	var idle: float = turned.call(fan_r, 1.0, false)
	assert_true(absf(idle - float(rig.spinners["fan_r"][0])) < 20.0, "standing, a fan turns at its idle rate (%f a second)" % idle)
	assert_true(signf(turned.call(fan_l, 0.5, false)) != signf(idle), "and its twin the other way")
	turned.call(fan_r, 2.0, true)   # under way, the move blended in
	var under_way: float = turned.call(fan_r, 1.0, true)
	assert_true(absf(under_way - float(rig.spinners["fan_r"][1])) < 40.0, "under way it turns at its moving rate (%f a second)" % under_way)
	pair[1].free()


## A machine stood down between operations (a campaign's place) plays none of its own acts and
## its fans stand still once they have run down; set back, both return.
func test_a_machine_stood_down_plays_no_act_and_its_fans_run_down() -> void:
	var pair := _rig_for("stingray", 3)
	var rig: MechRig = pair[0]
	assert_false(rig.act_set().is_empty(), "it has acts to play")
	var fan: Node3D = rig.joints["fan_r"]
	var dt := 1.0 / 30.0
	var run := func(seconds: float) -> Array:   # [whether an act played, how far the fan turned]
		var acted := false
		var total := 0.0
		var t := 0.0
		while t < seconds:
			var before := fan.rotation.y
			rig.tick(dt)
			acted = acted or rig.in_act()
			total += absf(wrapf(fan.rotation.y - before, -PI, PI))
			t += dt
		return [acted, total]
	rig.idles = false
	rig.running = false
	run.call(MechRig.SPIN_STOP + 0.2)
	var down: Array = run.call(40.0)
	assert_false(down[0], "stood down, no act starts")
	assert_true(float(down[1]) < 0.001, "and its fans stand still (%f)" % float(down[1]))
	rig.idles = true
	rig.running = true
	var up: Array = run.call(40.0)
	assert_true(up[0], "set back, it plays its acts again")
	assert_true(float(up[1]) > 1.0, "and its fans turn")
	pair[1].free()


## The Polar Bear's vents stand ajar while its shell is open (Ryan, 2 November: "When unsealed, the
## vents should be open, and then more open during the vent animation"): at rest each louvre stands
## its ajar share open, the seal turning in shuts it, and a vent act's swing takes the share's place
## so the act still peaks where it was authored to.
func test_the_vents_stand_ajar_while_open_and_shut_with_the_seal() -> void:
	var with_ajar := ""
	for id in _machines:
		if not (MechRig.load_sidecar(id).get("ajar", {}) as Dictionary).is_empty():
			with_ajar = id
			break
	assert_false(with_ajar.is_empty(), "a model stands ajar")
	var pair := _rig_for(with_ajar)
	var rig: MechRig = pair[0]
	assert_false(rig.ajar.is_empty(), "%s: its ajar joints read" % with_ajar)
	assert_eq(rig.ajar_open(), 1.0, "open at rest")
	var jn := str(rig.ajar.keys()[0])
	var off: Vector3 = rig.ajar[jn][0]
	var j: Node3D = rig.joints[jn]
	var built: Vector3 = rig._rest[jn]
	if off != Vector3.ZERO:
		assert_true(j.rotation.distance_to(built) > 0.1, "%s: %s stands open past its built rest" % [with_ajar, jn])
	rig.set_form(rig.ajar_unless, true)
	rig.tick(float(rig.forms[rig.ajar_unless]["duration"]) + 0.5)
	assert_eq(rig.ajar_open(), 0.0, "sealed, the ajar pose is gone")
	var span: Vector3 = rig._ajar_span[jn][0]
	assert_eq(MechRig.ajar_share(off, span, Vector3.ZERO), off, "the whole share at rest")
	assert_eq(MechRig.ajar_share(off, span, span), Vector3.ZERO, "none once an act has it at its furthest")
	for k in range(3):
		if span[k] != 0.0:
			assert_true(absf(off[k]) < absf(span[k]) and signf(off[k]) == signf(span[k]), "%s: the share opens the way the act does, and less far" % jn)
	pair[1].free()


func _boxed_rig(lit: bool = false) -> Array:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(10.0, 10.0, 10.0)
	mi.mesh = box
	if lit:
		var m := StandardMaterial3D.new()
		m.emission_enabled = true
		m.emission_energy_multiplier = 2.0
		mi.set_surface_override_material(0, m)
	body.add_child(mi)
	var rig := MechRig.new()
	rig.model = root
	rig.body = body
	return [rig, root, body, mi]


## A lit part on the boxed rig, its own material at rest light 2, named `name` and hung on its body.
func _lit_part(r: Array, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission_energy_multiplier = 2.0
	mi.set_surface_override_material(0, m)
	(r[2] as Node).add_child(mi)
	return mi


func test_a_part_made_of_light_is_unseen_until_a_glow_lights_it() -> void:
	# lowforge's b.beams (Ryan, 16 November, of the Macaque: "beam blades mounted on its forearms,
	# that can turn on and off", "a shield made of light"): a part made of light is hidden at its
	# light at rest, shown while an act lights it over that, and gone again as the act lets it go; a
	# lit part not made of light shows throughout, whatever its light.
	var r := _boxed_rig()
	var rig: MechRig = r[0]
	var blade := _lit_part(r, "blade")
	var lamp := _lit_part(r, "lamp")
	rig._setup_beams({"beams": ["blade"]})
	assert_false(blade.visible, "made of light, it is out at rest")
	assert_false(rig.beam_shown("blade"), "and the rig says so")
	assert_true(lamp.visible, "a lit part not made of light stands as it is")
	rig.acts = [{"name": "ignite", "duration": 2.0, "tracks": {}, "body": [],
		"glow": [{"parts": ["blade", "lamp"], "keys": [[0.4, 0.0], [0.6, 6.0], [1.4, 6.0], [1.6, 0.0]]}]}]
	assert_true(rig.play("ignite"), "an act that lights it")
	rig.tick(0.2)
	assert_false(blade.visible, "still out before its light rises")
	rig.tick(0.6)
	assert_true(blade.visible and rig.beam_shown("blade"), "seen while it is lit")
	rig.tick(1.5)
	assert_false(blade.visible, "out again once the act lets it go")
	assert_true(lamp.visible, "the lamp showing all the while")
	(r[1] as Node).free()


func test_a_lit_beam_goes_out_with_a_lost_machine_and_stays_out() -> void:
	# A beam lit as its machine is lost stutters out with its lights (the gutter) and stays out, and
	# a machine stood up again stands with its beams out, as at rest.
	var r := _boxed_rig()
	var rig: MechRig = r[0]
	var blade := _lit_part(r, "blade")
	rig._setup_beams({"beams": ["blade"]})
	rig.acts = [{"name": "ignite", "duration": 4.0, "tracks": {}, "body": [], "glow": [{"parts": ["blade"], "keys": [[0.3, 0.0], [0.5, 6.0], [3.5, 6.0]]}]}]
	rig.play("ignite")
	rig.tick(1.0)
	assert_true(blade.visible, "lit as the blow lands")
	rig.kill()
	rig.tick(MechRig.GUTTER + 0.2)
	assert_false(blade.visible, "out with its lights once the gutter is done")
	rig.tick(5.0)
	assert_false(blade.visible, "and out for good")
	rig.revive()
	assert_false(blade.visible, "a machine stood up again stands with its beams out")
	(r[1] as Node).free()


func test_every_beam_names_lit_parts_a_glow_lights_and_is_out_as_its_model_loads() -> void:
	# The sidecar's beams are parts its acts light (lowforge refuses one no glow lights, or one whose
	# parts are not all light), and MechView3D.hide_beams has them out as the model loads, before it
	# is measured, framed or welded.
	var found := 0
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var beams: Array = side.get("beams", [])
		if beams.is_empty():
			continue
		found += 1
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		MechView3D.hide_beams(model, side)
		for part in beams:
			assert_true((side.get("glow_parts", []) as Array).has(part), "%s: the beam %s is lit by a glow" % [id, part])
			var meshes := model.find_children("*", "MeshInstance3D", true, false).filter(func(n): return MechRig.labelled(str(n.name), str(part)))
			assert_false(meshes.is_empty(), "%s: the beam %s labels parts of the model" % [id, part])
			for n in meshes:
				assert_false((n as Node3D).visible, "%s: %s is out as the model loads" % [id, n.name])
		model.free()
	assert_true(found > 0, "some model has parts made of light (the Macaque's blades and shields)")


func test_a_blow_on_the_hull_shoves_the_machine_back_and_settles() -> void:
	# The to-do's hit reaction (Ryan's go of 3 November): the body shoved back a share of
	# its longest side, its nose rocking up, on its servo, settling back to rest.
	var r := _boxed_rig()
	var rig: MechRig = r[0]
	var body: Node3D = r[2]
	rig.jolt(Vector3(0.0, 0.0, 1.0), 1.0)
	rig.tick(MechRig.JOLT_UP)
	assert_true(absf(body.position.z - MechRig.JOLT_SHARE * 10.0) < 0.05, "shoved back its share of its size at the top")
	assert_true(body.rotation.x > 0.0, "its nose rocks up")
	rig.tick(MechRig.JOLT_DOWN + 0.05)
	assert_true(body.position.length() < 0.001 and absf(body.rotation.x) < 0.001, "and settles back to rest")
	rig.jolt(Vector3(0.0, 0.0, 1.0), 0.5)
	rig.tick(MechRig.JOLT_UP)
	assert_true(absf(body.position.z - MechRig.JOLT_SHARE * 5.0) < 0.05, "a blow the armour turned shoves at half")
	(r[1] as Node).free()


func test_a_machine_lost_guts_its_lit_parts_and_stops_its_acts() -> void:
	var r := _boxed_rig(true)
	var rig: MechRig = r[0]
	var m: StandardMaterial3D = (r[3] as MeshInstance3D).get_surface_override_material(0)
	rig.acts = [{"name": "wave", "duration": 1.0, "tracks": {}, "body": [], "glow": []}]
	rig.kill()
	assert_true(rig.dead, "it is lost")
	rig.tick(MechRig.GUTTER * 0.25)
	assert_true(m.emission_energy_multiplier < 2.0, "its light gutters as it goes")
	rig.tick(MechRig.GUTTER)
	assert_eq(m.emission_energy_multiplier, 0.0, "and is out once the beat is done")
	rig.tick(5.0)
	assert_true(rig._current.is_empty(), "a lost machine starts no act")
	rig.revive()
	assert_false(rig.dead, "lit again")
	assert_true(absf(m.emission_energy_multiplier - 2.0) < 0.001, "its light back at its rest")
	assert_eq(MechRig.gutter_k(MechRig.GUTTER), 0.0, "nothing left at the beat's end")
	assert_true(MechRig.gutter_k(0.0) > 0.0, "and all of it at its start")
	(r[1] as Node).free()


func test_a_locked_spin_parks_on_a_step_ahead_and_runs_on_from_there() -> void:
	# Ryan, 2 November, of the Cottonmouth's drum: "Keep the idle turn ... Quickly spin it forward a
	# fixed number of barrels when it fires", and "only ever light the top barrel mouth", so a
	# barrel must stand on top when a shot fires. A spinner with a step (b.spin's step, the
	# sidecar's spin_step) that an act locks (its `locks`) parks on its next step ahead as the act
	# starts, never turning back, and holds there while the act plays, the act's own turn adding
	# whole steps; when the act ends the idle turn takes up again from where it stands, nothing
	# unwound. An act that locks nothing leaves the spin turning.
	var id := ""
	var act := ""
	var jn := ""
	var free := ""
	for m in _machines:
		var side := MechRig.load_sidecar(m)
		for a in side.get("acts", []):
			for j in a.get("locks", []):
				if id.is_empty() and (side.get("spin_step", {}) as Dictionary).has(j) and (side.get("spin", {}) as Dictionary).has(j) and (a.get("tracks", {}) as Dictionary).has(j):
					id = m
					act = str(a["name"])
					jn = str(j)
	assert_false(id.is_empty(), "a model locks a stepped spin in an act")
	if id.is_empty():
		return
	for a in MechRig.load_sidecar(id).get("acts", []):
		if free.is_empty() and not (a.get("locks", []) as Array).has(jn) and not (a.get("tracks", {}) as Dictionary).has(jn):
			free = str(a["name"])
	var pair := _rig_for(id, 5)
	var rig: MechRig = pair[0]
	rig._wait = 1.0e9   # no act of its own choosing: only those played here
	var step := float(rig.spin_steps.get(jn, 0.0))
	assert_true(step > 0.0, "%s: %s has its step" % [id, jn])
	var ax := ["pitch", "yaw", "roll"].find(str(rig.meta[jn]["axis"]))
	var rate := float(rig.spinners[jn][0])
	var total := func() -> float: return float(rig._spun[jn]) + (rig._act_rot.get(jn, Vector3.ZERO) as Vector3)[ax]
	var dt := 1.0 / 60.0
	# Idle, mid-step.
	var t := 0.0
	while t < 0.4 or absf(fposmod(float(rig._spun[jn]), step)) < 2.0 or absf(fposmod(float(rig._spun[jn]), step) - step) < 2.0:
		rig.tick(dt)
		t += dt
	var s0 := float(rig._spun[jn])
	var parked := (ceilf(s0 / step) if rate >= 0.0 else floorf(s0 / step)) * step
	assert_true(rig.play(act), "%s plays %s" % [id, act])
	assert_true(rig.spin_locked(jn), "%s: %s locks %s" % [id, act, jn])
	var last := s0
	var backwards := false
	t = 0.0
	while t < MechRig.PARK_TIME + 0.1:
		rig.tick(dt)
		t += dt
		var now := float(rig._spun[jn])
		if (now - last) * signf(rate) < -0.001:
			backwards = true
		last = now
	assert_false(backwards, "%s: the park never turns back" % id)
	assert_true(absf(float(rig._spun[jn]) - parked) < 0.01, "%s: parked on the next step ahead (%f from %f, want %f)" % [id, float(rig._spun[jn]), s0, parked])
	var held := float(rig._spun[jn])
	var duration := 0.0
	for a in rig.acts:
		if str(a["name"]) == act:
			duration = float(a["duration"])
	while t < duration - 0.05:
		rig.tick(dt)
		t += dt
	assert_true(absf(float(rig._spun[jn]) - held) < 0.001, "%s: the idle turn holds still while the act plays" % id)
	var before: float = total.call()
	assert_true(absf(fposmod(before, step)) < 0.5 or absf(fposmod(before, step) - step) < 0.5, "%s: the act's own turn ends on whole steps (%f)" % [id, before])
	while rig.in_act():
		rig.tick(dt)
	assert_false(rig.spin_locked(jn), "%s: the lock goes with the act" % id)
	var after: float = total.call()
	assert_true(absf(wrapf(after - before, -180.0, 180.0)) < 2.0, "%s: nothing jumps or unwinds as the act ends (%f to %f)" % [id, before, after])
	var from := float(rig._spun[jn])
	for i in range(30):
		rig.tick(dt)
	assert_true(absf(wrapf(float(rig._spun[jn]) - from, -180.0, 180.0) - rate * 0.5) < 2.0, "%s: the idle turn takes up again from where it stands" % id)
	if not free.is_empty():
		assert_true(rig.play(free), "%s plays %s" % [id, free])
		assert_false(rig.spin_locked(jn), "%s: %s locks nothing" % [id, free])
		var s1 := float(rig._spun[jn])
		for i in range(30):
			rig.tick(dt)
		assert_true(absf(wrapf(float(rig._spun[jn]) - s1, -180.0, 180.0) - rate * 0.5) < 2.0, "%s: an act that locks nothing leaves the spin turning" % id)
	pair[1].free()


func test_a_weapons_slices_take_turns_and_wind_up_to_their_blow() -> void:
	# Ryan, 3 November: the Ammit "can also afford two different Claw animations", and a weapon fired
	# seldom is "worth a little longer time". Synthetic acts and slices.
	var r := _boxed_rig()
	var rig: MechRig = r[0]
	rig.acts = [{"name": "a", "duration": 2.0, "tracks": {}, "body": [], "glow": []}, {"name": "b", "duration": 2.0, "tracks": {}, "body": [], "glow": [], "idle": false}]
	rig.fires = {"claws": [{"act": "a", "from": 0.2, "to": 1.2, "blow": 0.6}, {"act": "b", "from": 0.4, "to": 1.0}]}
	assert_eq(str(rig.fire_slice("claws")["act"]), "a", "the first slice first")
	assert_true(absf(rig.fire_wind("claws") - 0.4) < 0.001, "it winds up from its start to its blow")
	assert_true(absf(rig.fire_span("claws") - 1.0) < 0.001, "and plays its whole span")
	assert_true(rig.fire_act("claws"), "fired")
	assert_eq(str(rig._current["name"]), "a", "playing its act")
	assert_eq(str(rig.fire_slice("claws")["act"]), "b", "the other next")
	assert_eq(rig.fire_wind("claws"), 0.0, "a slice naming no blow starts on it")
	assert_true(rig.fire_act("claws"), "fired again")
	assert_eq(str(rig._current["name"]), "b", "the other plays")
	assert_eq(str(rig.fire_slice("claws")["act"]), "a", "then round again")
	rig.fires = {"gun": {"act": "a", "from": 0.2, "to": 1.2}}
	assert_eq(rig.fire_slices("gun").size(), 1, "one slice as before")
	assert_true(rig.fire_slices("none").is_empty() and rig.fire_wind("none") == 0.0, "a weapon with none has none")
	# An act that is a weapon's firing alone never plays at rest.
	rig._end_act()
	var chosen := {}
	for k in range(12):
		chosen[str(rig.choose().get("name", ""))] = true
	assert_eq(chosen.keys(), ["a"], "an act marked idle false is never an idle")
	(r[1] as Node).free()


func test_a_lost_machine_slumps_and_its_spins_run_down() -> void:
	# Ryan, 3 November: after the lights go, "they should slump or collapse after, limbs dropping,
	# flyers and hovers landing, fans stopping, idle spins stopping"; the second notes the same day:
	# "don't fall through the floor, and don't do weird impossible leans ... it can keep its feet
	# planted and just sink using its ankles and knees. Same with the bipeds, sink using knees and
	# ankles and only slump forward at the waist. The bipeds also swing their arms behind them when
	# they should just go slack at the elbows".
	# The baseline every model goes through that has no death pose of its own (16 November: the
	# machines here have one, so it is taken off to read the slump beneath it).
	var pair := _rig_for("nemesis")
	var rig: MechRig = pair[0]
	rig.forms.erase(MechRig.DEATH)
	var feet := {}
	for side in ["l", "r"]:
		feet[side] = rig._in_model(rig.joints["ankle_" + side])
	rig.kill()
	rig.tick(MechRig.COLLAPSE_AT + 3.0)
	assert_true(rig.body.position.y < -3.0, "a walker sinks (%.2f)" % rig.body.position.y)
	assert_true(rig.body.rotation.length() < 0.001, "straight down: nothing tips it")
	for side in ["l", "r"]:
		var now: Transform3D = rig._in_model(rig.joints["ankle_" + side])
		var moved: float = (now.origin + rig.body.position).distance_to((feet[side] as Transform3D).origin)
		var turned := rad_to_deg(now.basis.get_rotation_quaternion().angle_to((feet[side] as Transform3D).basis.get_rotation_quaternion()))
		assert_true(moved < 0.3 and turned < 1.0, "each foot stays where it stands and as it stands (%s: %.2f, %.1f degrees)" % [side, moved, turned])
	assert_true(float(rig._want_rot.get("waist", Vector3.ZERO).x) < -10.0, "a biped slumps forward at the waist")
	for side in ["l", "r"]:
		assert_true(absf(float(rig._want_rot.get("shoulder_" + side, Vector3.ZERO).x)) < 15.0, "its arm hangs where it is, never swung back (%s)" % side)
		assert_true(absf(float(rig._want_rot.get("elbow_" + side, Vector3.ZERO).x)) > 20.0, "it goes slack at the elbow (%s)" % side)
	assert_true(rig._lowest_under(rig.model) + rig.body.position.y > -0.5, "and nothing goes through the floor")
	rig.revive()
	rig.tick(2.0)
	assert_true(rig._want_rot.is_empty() and absf(rig.body.position.y) < 0.05, "and stands again, revived")
	pair[1].free()
	# A tracked machine sinks nowhere; what it carries hangs, kept above the floor.
	pair = _rig_for("badger")
	rig = pair[0]
	rig.forms.erase(MechRig.DEATH)
	var low := rig._lowest_under(rig.model)
	rig.kill()
	rig.tick(MechRig.COLLAPSE_AT + 3.0)
	assert_true(absf(rig.body.position.y) < 0.01, "a machine on tracks stays on them")
	assert_true(rig._lowest_under(rig.model) > minf(0.0, low) - 0.3, "and its claw rests on the floor, never through it")
	pair[1].free()
	# A flyer comes down onto what hangs lowest once it has slumped (MechView3D lands it there).
	pair = _rig_for("buzzard")
	rig = pair[0]
	rig.forms.erase(MechRig.DEATH)
	rig.airborne = true
	rig.kill()
	rig.tick(MechRig.COLLAPSE_AT + 3.0)
	assert_true(absf(rig.body.position.y) < 0.01, "an airborne machine does not sink on itself")
	assert_true(absf(rig.collapse_floor - rig._lowest_under(rig.model)) < 0.5, "it lands on its lowest point (%.2f, %.2f)" % [rig.collapse_floor, rig._lowest_under(rig.model)])
	pair[1].free()
	pair = _rig_for("stingray")
	rig = pair[0]
	var turned := func(seconds: float) -> float:
		var a := float(rig._spun["fan_r"])
		rig.tick(seconds)
		return absf(fposmod(float(rig._spun["fan_r"]) - a + 180.0, 360.0) - 180.0)
	assert_true(turned.call(0.05) > 1.0, "its fans turn while it stands")
	rig.kill()
	rig.tick(MechRig.SPIN_STOP + 0.1)
	assert_true(turned.call(0.05) < 0.001, "and stop once it is lost")
	pair[1].free()




## The lowest point of what a rig's body carries, where the body stands (in its parent's frame),
## read on every vertex of every shown mesh: the parts themselves, never their boxes.
func _lowest_standing(rig: MechRig) -> float:
	var low := INF
	for mi in rig.model.find_children("*", "MeshInstance3D", true, false):
		var shown := true
		var n: Node = mi
		while n != null and n != rig.model:
			shown = shown and (not (n is Node3D) or (n as Node3D).visible)   # a hidden subtree shows nothing (a launch, a hidden pin's part)
			n = n.get_parent()
		if not shown or (mi as MeshInstance3D).mesh == null or mi.has_meta("halo") or mi.has_meta("plume") or mi.has_meta("is_trace"):
			continue
		var xf := rig.body.transform * rig._in_model(mi)
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for si in range(mesh.get_surface_count()):
			var verts = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			if verts is PackedVector3Array:
				for v in verts:
					low = minf(low, (xf * v).y)
	return low


func test_the_floor_is_read_on_a_part_never_its_box() -> void:
	# 16 November: a turned part's box reached below the part, so a death set down on box corners
	# rested on air, up to a twentieth of the machine's size off the floor.
	var rig := MechRig.new()
	var model := Node3D.new()
	var mi := MeshInstance3D.new()
	var tube := SphereMesh.new()   # a ball's box stands out past it at every corner
	tube.radius = 1.0
	tube.height = 2.0
	mi.mesh = tube
	mi.rotation = Vector3(0.0, 0.0, deg_to_rad(45.0))
	mi.position = Vector3(0.0, 5.0, 0.0)
	model.add_child(mi)
	rig.model = model
	var truth := INF
	for v in (tube.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		truth = minf(truth, (mi.transform * v).y)
	var box := INF
	var bb := tube.get_aabb()
	for k in range(8):
		box = minf(box, (mi.transform * bb.get_endpoint(k)).y)
	assert_true(box < truth - 0.2, "the ball's box reaches below the ball (%.2f against %.2f)" % [box, truth])
	assert_true(absf(rig._lowest_under(model) - truth) < 0.01, "the floor reads the ball itself (%.2f against %.2f)" % [rig._lowest_under(model), truth])
	model.free()


func test_every_death_rests_on_what_touches_the_floor() -> void:
	# Ryan, 16 November: "some of these look like they aren't touching the ground. Like the badger
	# seems like it raises up on its arms, baboon lifts its legs with fists on the ground": a death
	# lies on the floor, its lowest point on it, and rests on what touches it, its middle inside the
	# outline of what lies there (MechRig.rest_of), never propped on a limb's tip.
	var read := 0
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		if (side.get("death", {}) as Dictionary).is_empty():
			continue
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		rig.kill()
		rig.tick(float(rig.forms[MechRig.DEATH]["duration"]) + 1.0)
		var r := rig.rest_of()
		assert_true(absf(float(r["low"])) < 0.005, "%s lies on the floor (%+.1f%% of its size)" % [id, 100.0 * float(r["low"])])
		assert_true(float(r["margin"]) > 0.0, "%s rests on what touches (%s), its middle inside it (%+.1f%%; it would tip %s)" % [id, ", ".join(r["touching"]), 100.0 * float(r["margin"]), r["tips"]])
		read += 1
		pair[1].free()
	assert_true(read >= 20, "the roster's deaths read (%d)" % read)


func test_a_deaths_seconds_end_as_it_has_played() -> void:
	# The fight moves on as a machine's death has played, never waiting on Jenny's line (2 December,
	# the to-do): what the skirmish waits (death_seconds) is when its fall, any tip past it, the
	# landing's beat and the gutter are all done, to the frame (a landing's beat starts on the first
	# frame past its landing, so it may end a frame after), and for a death of its own no later than
	# the last of them; a slump's when it has come to rest, near enough.
	var dt := 1.0 / 60.0
	var read := 0
	for id in _machines:
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		assert_eq(rig.death_seconds(), 0.0, "%s: standing, no death to play" % id)
		rig.kill()
		var span := rig.death_seconds()
		assert_true(span >= MechRig.GUTTER, "%s: never under the gutter (%.2f)" % [id, span])
		var own := rig.forms.has(MechRig.DEATH)
		var t := 0.0
		var busy_at := -1.0   # the last tick anything of its death still ran
		while t < span + dt - 0.0001:
			var busy := rig._gutter >= 0.0 or rig._impact >= 0.0 or (own and float(rig._form_t[MechRig.DEATH]) < float(rig.forms[MechRig.DEATH]["duration"]))
			if busy:
				busy_at = t
			rig.tick(dt)
			t += dt
		assert_true(rig._gutter < 0.0, "%s: its lights have guttered out by a frame past %.2f" % [id, span])
		assert_true(rig._impact < 0.0, "%s: its landing's beat is done by a frame past %.2f" % [id, span])
		if own:
			assert_true(float(rig._form_t[MechRig.DEATH]) >= float(rig.forms[MechRig.DEATH]["duration"]) - 0.0001, "%s: its death's pose has landed by %.2f" % [id, span])
			assert_true(busy_at >= span - 2.0 * dt, "%s: and the fight waits no longer than that (busy to %.2f of %.2f)" % [id, busy_at, span])
		else:
			assert_true(rig._collapse >= MechRig.COLLAPSE_AT, "%s: its slump has gone" % id)
		read += 1
		pair[1].free()
	assert_true(read >= 20, "the roster's deaths read (%d)" % read)


func test_a_death_pose_goes_in_place_of_the_slump_and_rests_on_the_floor() -> void:
	# Ryan, 16 November: "The slump was supposed to be a general guideline so that everything got an
	# adequate baseline death animation and pose. There's nothing to say that they can't be improved on
	# a case by case basis, like the Clydesdale falling onto its face like the AT-AT that influenced
	# it": a model's death pose (lowforge's b.death, the sidecar's death) turns in as it is lost, in
	# place of the slump, held, set down on its own lowest point; a revive stands it up at once.
	for id in ["clydesdale", "funnel_web", "kite", "polar_bear"]:
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		assert_true(rig.forms.has(MechRig.DEATH), "%s has a death of its own" % id)
		rig.airborne = id == "kite"
		rig.kill()
		rig.tick(float(rig.forms[MechRig.DEATH]["duration"]) + 1.0)
		assert_true(rig.form_held(MechRig.DEATH), "%s: its death pose held" % id)
		assert_true(rig._want_rot.is_empty() and rig._collapse < 0.0, "%s: no slump beside it" % id)
		assert_eq(rig.collapse_floor, 0.0, "%s: nothing for the view to land but onto the floor" % id)
		var low := _lowest_standing(rig)
		assert_true(absf(low - rig._body_rest_pos.y) < 0.6, "%s: it rests on the floor, neither through it nor floating (%.2f against %.2f)" % [id, low, rig._body_rest_pos.y])
		rig.set_form(MechRig.DEATH, false)
		assert_true(rig.form_held(MechRig.DEATH), "%s: no status lets it go" % id)
		rig.revive()
		rig.tick(0.05)
		assert_false(rig.form_held(MechRig.DEATH), "%s: revived, it stands again" % id)
		pair[1].free()
	var pair := _rig_for("clydesdale")
	var rig: MechRig = pair[0]
	rig.kill()
	rig.tick(1.8)   # its fore knees given, before its rear comes down after them (17 November)
	assert_true(rig.body.rotation.x < -0.15, "the Clydesdale goes down on its face (%.2f)" % rig.body.rotation.x)
	pair[1].free()


func test_a_fall_starts_slow_and_lands_at_speed() -> void:
	# Ryan, 16 November, the fourth notes: the Clydesdale "topples too smoothly. It should start slower
	# and hit harder": a death falls, its last stretch arriving at speed, never past its key.
	var fall := MechRig.curve([[1.0, 10.0]], 1.0, "fall")
	var smooth := MechRig.curve([[1.0, 10.0]], 1.0, "smooth")
	assert_true(float(MechRig.curve_at(fall, 0.25)[0]) < float(MechRig.curve_at(smooth, 0.25)[0]), "it starts slower")
	var end_fall := (float(MechRig.curve_at(fall, 1.0)[0]) - float(MechRig.curve_at(fall, 0.97)[0])) / 0.03
	var end_smooth := (float(MechRig.curve_at(smooth, 1.0)[0]) - float(MechRig.curve_at(smooth, 0.97)[0])) / 0.03
	assert_true(end_fall > 2.0 * 10.0 and end_smooth < 2.0, "and lands at speed where a form eases in (%.1f against %.1f)" % [end_fall, end_smooth])
	var was := -INF
	for k in range(21):
		var v := float(MechRig.curve_at(fall, k / 20.0)[0])
		assert_true(v >= was - 0.0001 and v <= 10.0001, "never back and never past its key (%.2f at %.2f)" % [v, k / 20.0])
		was = v
	assert_eq(MechRig.impact_hop(-0.1), 0.0, "no landing before it lands")
	assert_true(MechRig.impact_hop(MechRig.IMPACT_S * 0.3) > 0.0, "a hop as it lands")
	assert_eq(MechRig.impact_hop(MechRig.IMPACT_S), 0.0, "and none once the beat is done")


func test_a_death_keeps_to_its_floor_all_the_way_down() -> void:
	# The fourth notes: "The animation as a whole is a little janky": a death's lowest point is held on
	# its floor every frame of its fall (MechRig._hold_death_floor), never through it and never
	# floating but for its landing's hop, none for a death that settles rather than falls (its ease no fall).
	for id in ["clydesdale", "cassowary", "nemesis", "baboon", "funnel_web", "ammit", "whip_scorpion"]:
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		rig.kill()
		var d := float(rig.forms[MechRig.DEATH]["duration"])
		var hop := MechRig.IMPACT_HOP * float(rig.forms[MechRig.DEATH].get("impact", 1.0))   # its landing's hop, by how hard it hits
		var t := 0.0
		var hopped := false
		while t < d + MechRig.IMPACT_S + 0.2:
			rig.tick(1.0 / 30.0)
			t += 1.0 / 30.0
			var r := rig.rest_of()
			assert_true(float(r["low"]) > -0.003, "%s never goes through the floor (%+.2f%% at %.2f s)" % [id, 100.0 * float(r["low"]), t])
			assert_true(float(r["low"]) < hop + 0.003, "%s never floats off it (%+.2f%% at %.2f s)" % [id, 100.0 * float(r["low"]), t])
			hopped = hopped or float(r["low"]) > 0.002
		if str(rig.forms[MechRig.DEATH].get("ease", "fall")) == "fall":
			assert_true(hopped, "%s lands with a hop" % id)
		else:
			assert_false(hopped, "%s settles: no hop" % id)
		assert_true(absf(float(rig.rest_of()["low"])) < 0.002, "%s lies on the floor once it has landed" % id)
		pair[1].free()


func test_a_death_in_the_ground_stays_in_it() -> void:
	# Ryan, 2 December, of the Mole: "It needs a burrowed death animation so it doesnt pop out": a
	# death in the ground (lowforge's `buried`, the burrowed form's own death) keeps to no floor, so
	# nothing lifts it out of its hole as it dies; it settles deeper, tips over no edge and lands no
	# hop. Held to the floor as every other death is, the same death would come up out of the ground.
	for buried in [true, false]:
		var pair := _rig_for("mole")
		var rig: MechRig = pair[0]
		rig.set_form("burrowed", true)
		rig.tick(float(rig.forms["burrowed"]["duration"]) + 0.3)
		var stood := float(rig.rest_of()["low"])
		assert_true(stood < -0.05, "burrowed, it stands in the ground (%+.1f%% of its size)" % (100.0 * stood))
		var own: Dictionary = rig.forms["burrowed"]["death"]
		own["buried"] = buried
		rig.kill()
		assert_true(is_same(rig.forms[MechRig.DEATH], own), "lost burrowed, it dies with the burrow's own death")
		var d := float(rig.forms[MechRig.DEATH]["duration"])
		var highest := -INF
		var t := 0.0
		while t < d + MechRig.IMPACT_S + 0.3:
			rig.tick(1.0 / 30.0)
			t += 1.0 / 30.0
			highest = maxf(highest, float(rig.rest_of()["low"]))
			if buried:
				assert_true(rig._impact < 0.0, "meeting no floor, it lands no hop (at %.2f s)" % t)
		var lies := float(rig.rest_of()["low"])
		if buried:
			assert_true(highest < stood + 0.003, "it never comes up out of the ground (at most %+.1f%% against %+.1f%% as it stood)" % [100.0 * highest, 100.0 * stood])
			assert_true(lies < stood - 0.02, "it settles deeper into its hole (%+.1f%% against %+.1f%%)" % [100.0 * lies, 100.0 * stood])
			assert_true((rig.forms[MechRig.DEATH]["topple"] as Array).is_empty(), "the earth holds it: it tips over no edge")
		else:
			assert_true(absf(lies) < 0.005, "held to the floor, it would lie on top of the ground (%+.1f%%)" % (100.0 * lies))
		pair[1].free()


func test_a_hard_landing_hops_and_rocks_by_its_impact() -> void:
	# Ryan, 2 December: eleven machines "don't impact enough when they hit the ground": a death's
	# `impact` (lowforge's b.death) scales its landing's hop and rock, the rig's own at 1. The impact is
	# set here on one model's death, never read off an entry.
	var peaks := {}
	for impact in [1.0, 3.0]:
		var pair := _rig_for("cassowary")
		var rig: MechRig = pair[0]
		rig.forms[MechRig.DEATH]["impact"] = impact
		rig.kill()
		var lands := rig.death_lands_at()
		assert_true(lands > 0.0, "its pose lands at a time (%.2f)" % lands)
		var peak := 0.0
		var t := 0.0
		while t < lands + MechRig.IMPACT_S + 0.2:
			rig.tick(1.0 / 60.0)
			t += 1.0 / 60.0
			peak = maxf(peak, float(rig.rest_of()["low"]))
		assert_eq(rig._impact_k, impact, "the beat carries its impact")
		peaks[impact] = peak
		pair[1].free()
	assert_true(peaks[1.0] > 0.002, "a landing at the rig's own impact hops (%.2f%%)" % (100.0 * peaks[1.0]))
	assert_true(peaks[3.0] > 2.5 * peaks[1.0], "three times the impact, three times the hop (%.2f%% against %.2f%%)" % [100.0 * peaks[3.0], 100.0 * peaks[1.0]])
	assert_eq(MechRig.fall_k(0.0), 0.0, "a fall starts where it stood")
	assert_true(absf(MechRig.fall_k(1.0) - 1.0) < 0.0001, "and ends on the floor")
	var end_speed := (MechRig.fall_k(1.0) - MechRig.fall_k(0.99)) / 0.01
	assert_true(absf(end_speed - MechRig.FALL_HIT) < 0.05, "arriving at FALL_HIT times its mean speed (%.2f)" % end_speed)


func test_a_slide_joint_never_turns_as_it_slumps() -> void:
	# Ryan, 2 December, of the Mole: "does some WIERD STUFF with all its bits. Hinges I don't even know
	# why it has": a part that runs along a line (lowforge's slide joint, the Mole's shutter and its
	# risers) has no hinge, so the slump every model shares leaves it unturned. Each model with one
	# slumps here with its own death taken off.
	var read := 0
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var slides: Array = []
		for jn in (side.get("joints", {}) as Dictionary).keys():
			if not (side["joints"][jn].get("slide", []) as Array).is_empty():
				slides.append(jn)
		if slides.is_empty():
			continue
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		rig.forms.erase(MechRig.DEATH)
		rig.kill()
		rig.tick(MechRig.COLLAPSE_AT + 3.0)
		for jn in slides:
			var turned: Vector3 = (rig.joints[jn] as Node3D).rotation - (rig._rest[jn] as Vector3)
			assert_true(turned.length() < 0.001, "%s's %s runs along its line and never turns (%.3f rad)" % [id, jn, turned.length()])
		read += 1
		pair[1].free()
	assert_true(read >= 1, "models with slide joints read (%d)" % read)


func test_a_limp_joint_hangs_where_its_weight_takes_it() -> void:
	# The fourth notes: the Baboon's "Arms that clearly had to have moved back under their own power";
	# the Nemesis's "arms slumped down by the elbows": a death's `hang` joints are turned where their
	# weight takes them once the rest of the pose lies where it ends, above the floor, resting on it
	# where they reach it.
	var read := 0
	for id in _machines:
		var side := MechRig.load_sidecar(id)
		var hang: Array = (side.get("death", {}) as Dictionary).get("hang", [])
		if hang.is_empty():
			continue
		var pair := _rig_for(id)
		var rig: MechRig = pair[0]
		rig.kill()
		rig.tick(float(rig.forms[MechRig.DEATH]["duration"]) + 1.0)
		var frame := rig.body.transform
		var size := float(rig.rest_of()["size"])
		for jn in hang:
			var j: Node3D = rig.joints[jn]
			var low := rig._lowest_under(j, frame) - rig._body_rest_pos.y
			assert_true(low > -0.01 * size, "%s's %s keeps above the floor (%.2f)" % [id, jn, low])
			var c = rig._subtree_centre(j)
			if c == null:
				continue
			var hangs_below: bool = (frame * (c as Vector3)).y < (frame * rig._in_model(j)).origin.y + 0.02 * size
			assert_true(hangs_below or low < 0.03 * size, "%s's %s hangs below its joint or rests on the floor" % [id, jn])
		read += 1
		pair[1].free()
	assert_true(read >= 2, "deaths with limp joints read (%d)" % read)


func test_every_death_pose_names_what_its_model_has() -> void:
	var named := 0
	for f in DirAccess.get_files_at("res://art/models"):
		if not f.ends_with(".rig.json"):
			continue
		var id := f.trim_suffix(".rig.json")
		var side := MechRig.load_sidecar(id)
		var d = side.get("death", {})
		if not (d is Dictionary) or (d as Dictionary).is_empty():
			continue
		named += 1
		assert_true(float(d.get("duration", 0.0)) > 0.0, "%s: its death takes time" % id)
		for jn in (d.get("tracks", {}) as Dictionary).keys():
			assert_true((side.get("joints", {}) as Dictionary).has(jn), "%s: its death moves its own %s" % [id, jn])
	assert_true(named >= 20, "the roster goes down its own ways (%d)" % named)


const DeathFloor = preload("res://tools/death_floor.gd")


## How far a death moves each foot along the floor while it touches it, by the joint that carries it
## (tools/death_floor.gd --slide), a share of the machine's size: {joint: share}.
func _slides_of(rig: MechRig, seconds: float) -> Dictionary:
	var meshes := DeathFloor._meshes_of(rig)
	var floor_y := float(rig.get("_body_rest_pos").y)
	var size := rig._model_size()
	var feet := DeathFloor._feet_at_rest(rig, meshes, floor_y, size)
	rig.kill()
	var t := 0.0
	while t < seconds:
		rig.tick(1.0 / 60.0)
		t += 1.0 / 60.0
		DeathFloor._follow_feet(rig, feet, floor_y, size)
	var out := {}
	for owner in feet.keys():
		out[owner] = float(feet[owner]["max"]) / size
	return out


func test_a_planted_foot_stays_where_it_stands() -> void:
	# Ryan, 16 November, the fifth notes: "the physics of a biped, it can't just kick it's legs out in
	# front like that": a death's planted feet stay where they stand, the body carried along the floor
	# over them (MechRig._plant_death), so a lean pivots on the feet.
	var lean := {"duration": 1.0, "ease": "fall", "body": [[1.0, 0.0, 0.0, 0.0, 0.0, 30.0, 0.0]],
		"tracks": {"hip_l": [[1.0, 20.0, 0.0, 0.0]], "hip_r": [[1.0, 20.0, 0.0, 0.0]], "knee_l": [[1.0, -20.0, 0.0, 0.0]], "knee_r": [[1.0, -20.0, 0.0, 0.0]]}}
	var free_pair := _rig_for("nemesis")
	(free_pair[0] as MechRig).forms[MechRig.DEATH] = (free_pair[0] as MechRig)._form_entry(lean)
	var loose := _slides_of(free_pair[0], 2.0)
	free_pair[1].free()
	var planted := lean.duplicate(true)
	planted["plant"] = ["ankle_l", "ankle_r"]
	var pair := _rig_for("nemesis")
	(pair[0] as MechRig).forms[MechRig.DEATH] = (pair[0] as MechRig)._form_entry(planted)
	var held := _slides_of(pair[0], 2.0)
	pair[1].free()
	assert_true(float(loose.get("ankle_l", 0.0)) > 0.03, "the lean alone drags its feet (%.1f%%)" % (100.0 * float(loose.get("ankle_l", 0.0))))
	for jn in ["ankle_l", "ankle_r"]:
		assert_true(float(held.get(jn, 1.0)) < 0.01, "planted, %s stays where it stands (%.1f%%)" % [jn, 100.0 * float(held.get(jn, 1.0))])


func test_feet_down_apart_each_keep_their_place() -> void:
	# A stride's two feet down at once: the body goes by what they share and each leg reaches the rest
	# of the way (MechRig._reach_limb), so neither slides though they move unlike each other.
	var split := {"duration": 1.0, "ease": "fall", "body": [[1.0, 0.0, 0.0, 0.0, 0.0, 15.0, 0.0]], "plant": ["ankle_l", "ankle_r"],
		"tracks": {"hip_l": [[1.0, 25.0, 0.0, 0.0]], "knee_l": [[1.0, -30.0, 0.0, 0.0]], "hip_r": [[1.0, 5.0, 0.0, 0.0]], "knee_r": [[1.0, -10.0, 0.0, 0.0]]}}
	var pair := _rig_for("nemesis")
	(pair[0] as MechRig).forms[MechRig.DEATH] = (pair[0] as MechRig)._form_entry(split)
	var held := _slides_of(pair[0], 2.0)
	pair[1].free()
	for jn in ["ankle_l", "ankle_r"]:
		assert_true(float(held.get(jn, 1.0)) < 0.01, "%s keeps its place (%.1f%%)" % [jn, 100.0 * float(held.get(jn, 1.0))])


func test_every_planted_death_keeps_its_feet() -> void:
	# Every death the recipes plant keeps those feet where they stand while they carry it (the
	# fifth notes; the next day, "pivot or slide in correct, plausible places": a foot let go as the body
	# lands may slide then, and a foot stepping is in the air), each read over its own stretches.
	var read := 0
	for id in _machines:
		var death: Dictionary = MechRig.load_sidecar(id).get("death", {})
		var rows: Array = []
		for p in death.get("plant", []):
			var row: Array = p if p is Array else [p]
			rows.append([str(row[0]), float(row[1]) if row.size() > 1 else 0.0, float(row[2]) if row.size() > 2 else float(death.get("duration", 1.0))])
		if rows.is_empty():
			continue
		var pair := _rig_for(id)
		var held := _held_slides(pair[0], rows)
		for jn in held.keys():
			# within a fiftieth of its size: a long foot turning on its toes leaves the leg's two-link reach a sliver
			assert_true(float(held[jn]) < 0.02, "%s's %s stays where it stands (%.1f%%)" % [id, jn, 100.0 * float(held[jn])])
		read += 1
		pair[1].free()
	assert_true(read >= 3, "the planted deaths read (%d)" % read)


## How far each planted foot of a death slides while it is held (rows of [joint, from, to]), a share of
## the machine's size: each stretch read from where the foot stands as the stretch begins.
func _held_slides(rig: MechRig, rows: Array) -> Dictionary:
	var meshes := DeathFloor._meshes_of(rig)
	var floor_y := float(rig.get("_body_rest_pos").y)
	var size := rig._model_size()
	var feet := DeathFloor._feet_at_rest(rig, meshes, floor_y, size)
	rig.kill()
	var end := 0.0
	for r in rows:
		end = maxf(end, float(r[2]))
	var out := {}
	var stretch := {}   # row -> that foot followed from the stretch's start
	var t := 0.0
	while t < end - 0.0001:
		rig.tick(1.0 / 60.0)
		t += 1.0 / 60.0
		for i in range(rows.size()):
			var jn := str(rows[i][0])
			if not feet.has(jn) or t < float(rows[i][1]) or t > float(rows[i][2]):
				continue
			if not stretch.has(i):
				stretch[i] = {jn: {"pts": feet[jn]["pts"], "anchor": PackedVector2Array(), "down": false, "max": 0.0, "steps": 0}}
			DeathFloor._follow_feet(rig, stretch[i], floor_y, size)
			out[jn] = maxf(float(out.get(jn, 0.0)), float(stretch[i][jn]["max"]) / size)
	return out


func test_a_death_that_cannot_stand_tips_until_it_rests() -> void:
	# Ryan, 17 November, judging by the hangar: "Some end up on the ground, some don't. Go ahead and fix
	# the others": a death whose pose ends where it cannot stand goes on falling, tipped over the edge
	# nearest its middle until it rests (MechRig._topple_death), never through the floor on the way,
	# its landing's beat as its pose meets the floor; a pose that stands is left as it is.
	var lean := {"duration": 1.0, "ease": "fall", "body": [[1.0, 0.0, 0.0, 0.0, 0.0, -50.0, 0.0]]}
	var pair := _rig_for("nemesis")
	var rig: MechRig = pair[0]
	rig.forms[MechRig.DEATH] = rig._form_entry(lean)
	rig.kill()
	var f: Dictionary = rig.forms[MechRig.DEATH]
	assert_false((f["topple"] as Array).is_empty(), "a lean past its feet tips on")
	assert_true(float(f["duration"]) > 1.0, "the tip lengthens its turn (%.2f s)" % float(f["duration"]))
	var lowest := INF
	var hopped_at := -1.0
	var t := 0.0
	while t < float(f["duration"]) + MechRig.IMPACT_S + 0.2:
		rig.tick(1.0 / 60.0)
		t += 1.0 / 60.0
		var low := float(rig.rest_of()["low"])
		lowest = minf(lowest, low)
		if hopped_at < 0.0 and low > 0.002:
			hopped_at = t
	var r := rig.rest_of()
	assert_true(float(r["margin"]) > 0.0, "once tipped it rests on what touches (%s; %+.1f%%)" % [", ".join(r["touching"]), 100.0 * float(r["margin"])])
	assert_true(lowest > -0.003, "never through the floor on the way (%+.2f%%)" % (100.0 * lowest))
	assert_true(hopped_at > 0.0 and hopped_at < 1.0 + 0.1, "its landing's beat as its pose meets the floor (%.2f s)" % hopped_at)
	pair[1].free()
	var stand := {"duration": 1.0, "ease": "fall", "tracks": {"waist": [[1.0, -4.0, 0.0, 0.0]]}}
	var pair2 := _rig_for("nemesis")
	var rig2: MechRig = pair2[0]
	rig2.forms[MechRig.DEATH] = rig2._form_entry(stand)
	rig2.kill()
	assert_true((rig2.forms[MechRig.DEATH]["topple"] as Array).is_empty(), "a pose that stands is left standing")
	assert_true(absf(float(rig2.forms[MechRig.DEATH]["duration"]) - 1.0) < 0.0001, "and keeps its turn")
	pair2[1].free()


func test_a_planned_footfall_is_its_gaits_own_going_straight_and_turns_with_the_way_ahead() -> void:
	# Planned footfalls (the bible's cadence row; Ryan, 8 December: "go ahead with the build"): a machine
	# whose sidecar plans its footfalls (move.plan) lands each foot for the stance to come. Going straight
	# that is where its gait lands it; through a turn it knows the turn its body makes while the foot
	# stands, by the way ahead its driver gave it or, with none, by the turn it has; and the stance it lands
	# for stays within its leg's reach.
	var planned := 0
	for id in _machines:
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		var rig := MechRig.new()
		rig.setup(model, id, model, 2)
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		rig.top_speed = 80.0
		_drive(rig, 0.0, 0.5)
		_drive(rig, 80.0, 1.5)
		var stride := float(rig.gait["stride"])
		for p in rig._square_plan("main"):
			var stands := MechRig._stance_share(p) * stride / 80.0
			var straight := rig._plan_land(p, 0.2, stride, 80.0, 0.0, 0.0)
			assert_true(Vector2(straight.x, straight.z).length() < 0.05 and absf(straight.y) < 1e-4, "%s %s: going straight it lands where its gait lands it (off by %s)" % [id, p["trio"][2], straight])
			var held := rig._plan_land(p, 0.2, stride, 80.0, 0.0, 0.6)
			assert_true(absf(held.y - 0.6 * stands) < 1e-3, "%s %s: with no way ahead, the turn it stands through is the turn it has, held" % [id, p["trio"][2]])
			# A way ahead that turns twice as fast as the machine does now, as long as its longest stride stands: the landing goes by it.
			var ahead: Array = []
			for k in range(1, 61):
				var t := k * MechRig.AHEAD_STEP
				var yaw := 1.2 * t
				var v := Basis(Vector3.UP, yaw * 0.5) * Vector3(0.0, 0.0, -80.0 * t * sin(yaw * 0.5) / (yaw * 0.5))
				ahead.append(Vector3(v.x, v.z, yaw))
			rig.drive(80.0, 0.0, 0.6, 1.0 / 60.0, INF, ahead)
			var known := rig._plan_land(p, 0.2, stride, 80.0, 0.0, 0.6)
			assert_true(absf(known.y - 1.2 * stands) < 0.02, "%s %s: with the way ahead, the turn it stands through is the way's" % [id, p["trio"][2]])
			var foot := Vector3((p["mid"] as Vector3).x, 0.0, (p["mid"] as Vector3).z - stride * stands * 80.0 / stride * 0.5) + Vector3(known.x, 0.0, known.z)
			# Within its reach, or, where a long stride's stance through the turn is longer than its leg (the Clydesdale's
			# outer hind), as near as the stance comes, inside PLAN_MARGIN of it: that foot lifts early (its own test).
			# Its foot turned as it lands: what the body turns while it stands, as far as its ankle leads.
			var yl: Array = ((rig.meta.get(p["foot"], {}) as Dictionary).get("limits", {}) as Dictionary).get("yaw", [])
			var leads := deg_to_rad(minf(absf(float(yl[0])), absf(float(yl[1])))) * MechRig.ANKLE_LEAD_MOST if int(p["side"]) == 2 and yl.size() == 2 else 0.0
			var lands_turned := clampf(known.y, -leads, leads)
			assert_true(MechRig._reach_over(p, foot, lands_turned) < MechRig.PLAN_MARGIN * rig._size, "%s %s: it lands within its leg's reach (%.1f past it)" % [id, p["trio"][2], MechRig._reach_over(p, foot, lands_turned)])
			# A foot standing on its side where it would come down (Ryan, 9 December, of landing short of it: "We can
			# try 2 and see how it looks"): it lands clear of that foot along the body, on its own side of it, by as
			# much as their soles overlap; beside it, it lands where it would.
			var gait_lands := Vector3((p["mid"] as Vector3).x, 0.0, (p["mid"] as Vector3).z - stride * stands * 80.0 / stride * 0.5)
			var ahead_of := rig._ahead_at(0.2, stride, 80.0, 0.0, 0.6)
			var in_way := Basis(Vector3.UP, ahead_of.z) * (gait_lands + Vector3(known.x, 0.0, known.z)) + Vector3(ahead_of.x, 0.0, ahead_of.y)   # where it would land, in the body's frame now
			var ahead_of_it := in_way + Basis(Vector3.UP, ahead_of.z) * Vector3(0.0, 0.0, -3.0)   # 3 units ahead of it along the body as it lands
			var other := {"wide": 5.0, "long": Vector2(4.0, 6.0), "mid": (p["mid"] as Vector3) + Vector3(0.0, 0.0, -50.0)}   # a foot whose cycle stands ahead of this one's
			var apart := (p["long"] as Vector2).x + 6.0   # this sole's toe to that one's heel, their middles apart
			var clear := rig._plan_land(p, 0.2, stride, 80.0, 0.0, 0.6, [[ahead_of_it.x, ahead_of_it.z, other]])
			assert_true(absf(clear.z - known.z - (apart - 3.0)) < 0.05 and absf(clear.x - known.x) < 1e-3, "%s %s: it lands clear of a foot standing ahead of where it would, back along the body (%s against %s, %.1f apart)" % [id, p["trio"][2], clear, known, apart])
			var across := float(p["wide"]) + 5.0   # their soles' half widths, side by side
			var beside := in_way + Basis(Vector3.UP, ahead_of.z) * Vector3(across + 0.5, 0.0, -3.0)
			var free := rig._plan_land(p, 0.2, stride, 80.0, 0.0, 0.6, [[beside.x, beside.z, other]])
			assert_true(Vector2(free.x - known.x, free.z - known.z).length() < 1e-3, "%s %s: beside a standing foot it lands where it would (%s against %s)" % [id, p["trio"][2], free, known])
			var behind_it := {"wide": 5.0, "long": Vector2(4.0, 6.0), "mid": (p["mid"] as Vector3) + Vector3(0.0, 0.0, 50.0)}   # and one whose cycle stands behind this one's
			var fore := rig._plan_land(p, 0.2, stride, 80.0, 0.0, 0.6, [[ahead_of_it.x, ahead_of_it.z, behind_it]])
			assert_true(absf(fore.z - known.z + ((p["long"] as Vector2).y + 4.0 + 3.0)) < 0.05, "%s %s: and ahead of one whose place is behind its own (%s against %s)" % [id, p["trio"][2], fore, known])
			rig.drive(80.0, 0.0, 0.0, 1.0 / 60.0)
		model.free()
	assert_true(planned > 0, "a machine plans its footfalls")


func test_a_planned_foot_that_cannot_stay_lifts_early_into_its_swing() -> void:
	# Ryan, 11 December, of the Nemesis, the Baboon and the Polar Bear in a corner: "the skipping". A planned
	# foot its limb can keep no longer, with its gait's lift no more than PLAN_EARLY of a cycle off, lifts into
	# that swing there and then and comes down where its gait lands it, never stepping on the way; one whose
	# lift is further off than that steps, as before.
	var planned := 0
	for id in _machines:
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		var rig := MechRig.new()
		rig.setup(model, id, model, 2)
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		rig.top_speed = 80.0
		var stride := float(rig.gait["stride"])
		for early in [true, false]:
			_drive(rig, 0.0, 0.5)
			_drive(rig, 80.0, 2.0)
			var plan: Array = rig._square_plan("main")
			var lifts: Array = plan[0]["lifts"]
			var st: Dictionary = {}
			var till := 0.0
			var found := false
			for f in range(480):
				rig.drive(80.0, 0.0, 0.0, 1.0 / 60.0)
				st = rig._plants["limbs"][0]
				till = INF   # to the nearest of its lifts
				for l in lifts:
					till = minf(till, fposmod(float(l) - fposmod((rig._dist + rig._main_offset) / stride, 1.0), 1.0))
				till *= lifts.size()   # of its own step's cycle
				if st.has("lock") and not st.has("step") and (till < MechRig.PLAN_EARLY - 0.1 and till > 0.1 if early else till > MechRig.PLAN_EARLY + 0.05 and till < 0.9):
					found = true
					break
			if not found and not early:
				continue   # a foot that stands no longer than PLAN_EARLY of a cycle is never further from its lift
			assert_true(found, "%s: its first foot stands, %.2f of a cycle before it lifts" % [id, till])
			st["short"] = true
			rig.drive(80.0, 0.0, 0.0, 1.0 / 60.0)
			st = rig._plants["limbs"][0]
			if not early:
				assert_true(st.has("step") and not st.has("early"), "%s: further from its lift than that, it steps" % id)
				continue
			assert_true(st.has("off") and st.has("early") and not st.has("step"), "%s: it lifts into its swing, with no step" % id)
			# It rises from the frame it lifts, as its gait's own lift does and no faster, and over the floor as its
			# sole lies all the way: held a frame at no height it went that frame along the floor with the body, and
			# its gait rolling it onto its toes still, they dipped a unit and a half under.
			var over := rig._sole_low(plan[0]["sole"]) - float(plan[0]["floor"])
			assert_true(over > 0.0 and over < 0.5 * float(plan[0]["rise"]), "%s: it is off the floor from the frame it lifts, by a frame of its gait's lift (%.2f, its rise %.2f)" % [id, over, plan[0]["rise"]])
			var stepped := false
			var landed := false
			for f in range(120):
				rig.drive(80.0, 0.0, 0.0, 1.0 / 60.0)
				st = rig._plants["limbs"][0]
				stepped = stepped or st.has("step")
				if st.has("lock"):
					landed = true
					break
				over = minf(over, rig._sole_low(plan[0]["sole"]) - float(plan[0]["floor"]))
			assert_true(landed and not stepped and not st.has("early"), "%s: and comes down as its gait lands it, never stepping" % id)
			assert_true(over > -0.005 * rig._size, "%s: never under the floor on the way (%.2f)" % [id, over])
			var mid := rig._sole_mid(plan[0]["sole"])
			assert_true(absf(mid.y - float(plan[0]["floor"])) < 0.02 * rig._size, "%s: on the floor (%.2f over it)" % [id, mid.y - float(plan[0]["floor"])])
		model.free()
	assert_true(planned > 0, "a machine plans its footfalls")


func test_a_planned_landing_is_never_thrown_as_a_foot_beside_it_lifts() -> void:
	# Ryan, 14 December, of the Ammit: "some really weird slides and jitters". A planned footfall lands clear of a
	# foot standing on its side (Ryan, 9 December: "We can try 2 and see how it looks"), and a foot its gait lifts
	# within PLAN_CLEAR_LEAD of the landing still counts: let go as it lifted, a few frames before the landing, the
	# landing it had held back was thrown forward, the Ammit's hind foot five units in a frame circling right at its
	# pace. Circling either way at pace with its way ahead, a walker that plans its footfalls moves a landing no more
	# than a fiftieth of its size in a frame over the last third of its swing.
	var planned := 0
	for id in _machines:
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		var rig := MechRig.new()
		rig.setup(model, id, model, 2)
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		rig.top_speed = 61.0
		var stride := float(rig.gait["stride"])
		for rate in [-0.4, 0.4]:
			_drive(rig, 0.0, 1.0)
			var last := {}
			var most := 0.0
			for f in range(540):
				var v := minf(61.0, 61.0 * float(f) / 60.0)
				var turn := float(rate) * minf(1.0, float(f) / 60.0)
				var ahead: Array = []
				for k in range(1, 25):
					var t := k * MechRig.AHEAD_STEP
					var yaw := turn * t
					var at := Vector3(0.0, 0.0, -v * t) if absf(yaw) < 1e-6 else Basis(Vector3.UP, yaw * 0.5) * Vector3(0.0, 0.0, -v * t * sin(yaw * 0.5) / (yaw * 0.5))
					ahead.append(Vector3(at.x, at.z, yaw))
				rig.drive(v, 0.0, turn, 1.0 / 60.0, INF, ahead)
				var limbs: Array = rig._plants.get("limbs", [])
				for i in range(limbs.size()):
					var st: Dictionary = limbs[i]
					if not (st.has("land") and st.has("off")):
						last.erase(i)
						continue
					var land := Vector2((st["land"] as Vector3).x, (st["land"] as Vector3).z)
					var u := clampf(fposmod(fposmod((rig._dist + rig._main_offset) / stride, 1.0) - float(st["from"]), 1.0) / maxf(1e-4, float(st["to"]) - float(st["from"])), 0.0, 1.0)
					if f >= 180 and last.has(i) and u > 0.66:
						most = maxf(most, land.distance_to(last[i]))
					last[i] = land
			assert_true(most < 0.02 * rig._size, "%s, circling %s at pace: a landing is never thrown as its foot comes down (%.2f units in a frame)" % [id, "left" if rate > 0.0 else "right", most])
		model.free()
	assert_true(planned > 0, "a machine plans its footfalls")


func test_a_planned_walker_steps_round_on_the_spot_with_its_feet_where_they_stand() -> void:
	# Ryan, 8 December, of the Polar Bear: "Pivot still needs fixing". Turning on the spot, a walker that
	# plans its footfalls steps its stride round at the pace its feet go round (the furthest of them from
	# its middle), so a foot stands through no more of the turn than its leg reaches, and lands each foot
	# for the turn to come: through a sixth of a turn at the pace the map turns it onto its way, a foot
	# is seldom stepped out of its gait's turn (under a tenth of its feet's frames; one with a pivot stance
	# or on two turning ankles steps round on the feet it stands on, their own tests), and a foot down stays
	# where it stands.
	var planned := 0
	for id in _machines:
		var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
		var rig := MechRig.new()
		rig.setup(model, id, model, 2)
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		rig.top_speed = 80.0
		_drive(rig, 0.0, 0.5)
		var plan: Array = rig._square_plan("main")
		var far := 0.0
		for p in plan:
			far = maxf(far, Vector2((p["mid"] as Vector3).x, (p["mid"] as Vector3).z).length())
		assert_true(absf(rig._plan_round() - far) < 1e-3, "%s: its stride steps round the circle its furthest foot stands on" % id)
		assert_true(absf(rig._pivot_rate(0.5, 0.0, far) - 0.5 * far) < 1e-3, "%s: at the pace that foot goes round" % id)
		var seconds := 1.7
		var at := func(t: float) -> float: var u := clampf(t / seconds, 0.0, 1.0); return -PI / 3.0 * u * u * u * (u * (6.0 * u - 15.0) + 10.0)
		var stepped := 0
		var slid := 0.0
		var stood := {}
		for f in range(int(seconds * 60.0) + 30):
			var t := float(f) / 60.0
			var facing: float = at.call(t + 1.0 / 60.0)
			var ahead: Array = []
			for k in range(1, 25):
				ahead.append(Vector3(0.0, 0.0, float(at.call(t + 1.0 / 60.0 + k * MechRig.AHEAD_STEP)) - facing))
			rig.drive(0.0, 0.0, (facing - float(at.call(t))) * 60.0, 1.0 / 60.0, INF, ahead)
			var limbs: Array = rig._plants.get("limbs", [])
			var down: Array = rig._square_plan("main")   # the limbs it stands on now: fewer in a pivot stance
			for i in range(limbs.size()):
				var st: Dictionary = limbs[i]
				if st.has("step"):
					stepped += 1
				if st.has("lock") and not st.has("step") and not st.has("short"):
					var here := Basis(Vector3.UP, facing) * rig._sole_mid(down[i]["sole"])
					if stood.has(i):
						slid = maxf(slid, Vector2(here.x - (stood[i] as Vector3).x, here.z - (stood[i] as Vector3).z).length())
					stood[i] = here
				else:
					stood.erase(i)
			if limbs.is_empty():
				stood = {}
		assert_true(not rig._pivot_hold.is_empty() or rig._feet_turn() or stepped * 10 < (int(seconds * 60.0) + 30) * plan.size(), "%s: a foot is seldom stepped out of its gait's turn (%d of its feet's frames)" % [id, stepped])
		assert_true(slid < 0.01 * rig._size, "%s: a foot down stays where it stands (%.2f units in a frame)" % [id, slid])
		model.free()
	assert_true(planned > 0, "a machine plans its footfalls")


## A model's widest across, as the hangar measures it to give it the map's pace (MechView3D).
func _widest(model: Node3D) -> float:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).visible:
			continue
		var xf := _in_model(mi, model)
		for c in MechWeld.corners(mi):
			var q := xf * c
			lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
			hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
	return maxf(hi.x - lo.x, hi.z - lo.z)


## How far a limb reaches: its root to its end over the length of its two bones, 1 straight.
func _reach_of(rig: MechRig, model: Node3D, trio: Array) -> float:
	var a := _in_model(rig.joints[trio[0]], model).origin
	var b := _in_model(rig.joints[trio[1]], model).origin
	var c := _in_model(rig.joints[trio[2]], model).origin
	return a.distance_to(c) / maxf(0.001, a.distance_to(b) + b.distance_to(c))


func test_a_splayed_walker_turning_on_the_spot_reaches_no_further_than_it_walks() -> void:
	# Ryan, 14 December: "Funnel pivot has some really strange leg extensions - is that correct? The Scorpion does
	# it too". A splayed leg rows its foot round its hip as it walks, and turning on the spot the turn's sweep came on
	# top of its gait's: read against the pose its gait had it in, its turn forced the inside feet up mid-stance, and
	# its stride stepped round 164 degrees a cycle (the Funnel-web's), its legs thrown out to reach. At the map's pace
	# (its top speed, and its turn on the spot, eased in and out), a walker on splayed legs plans its footfalls, each
	# of its legs reaches no further turning half round on the spot than walking straight, and no foot down is
	# stepped out of its gait's turn.
	var db := ContentDB.load_default()
	var splayed := 0
	for id in _machines:
		var c: Dictionary = db.chassis.get(id, {})
		var move := int(c.get("movespeed", Unit.MECH_MOVE))
		var most := {}
		for spot in [false, true]:
			var pair := _rig_for(id, 2)
			var rig: MechRig = pair[0]
			var model: Node3D = pair[1]
			var plan: Array = rig._square_plan("main")
			if not plan.any(func(p: Dictionary) -> bool: return int(p["side"]) == 1):
				model.free()
				break
			rig.top_speed = MechRig.map_speed(_widest(model), move, Map3D.fit_for(str(c.get("size", ""))))
			_drive(rig, 0.0, 0.5)
			if not spot:
				splayed += 1
				assert_true(bool(rig.move.get("plan", false)), "%s: a walker on splayed legs plans its footfalls" % id)
				for f in range(210):
					rig.drive(rig.top_speed, 0.0, 0.0, 1.0 / 60.0)
					if f >= 60:
						for p in plan:
							var k := str(p["trio"][2])
							most[k] = maxf(float(most.get(k, 0.0)), _reach_of(rig, model, p["trio"]))
				model.free()
				continue
			var pace := Map3D.turn_pace(float(move))
			var acc := Map3D.REST_TURN_ACCEL
			var ease := pace / acc
			var held := (PI - pace * ease) / pace
			var whole := 2.0 * ease + held
			var at := func(t: float) -> float:
				if t <= 0.0:
					return 0.0
				if t < ease:
					return 0.5 * acc * t * t
				if t < ease + held:
					return 0.5 * acc * ease * ease + pace * (t - ease)
				if t < whole:
					return PI - 0.5 * acc * (whole - t) * (whole - t)
				return PI
			var reach := {}
			var forced := 0
			var was := {}
			for f in range(int(whole * 60.0) + 30):
				var t := float(f) / 60.0
				var facing: float = at.call(t + 1.0 / 60.0)
				var ahead: Array = []
				for k in range(1, 25):
					ahead.append(Vector3(0.0, 0.0, float(at.call(t + 1.0 / 60.0 + k * MechRig.AHEAD_STEP)) - facing))
				rig.drive(0.0, 0.0, (facing - float(at.call(t))) * 60.0, 1.0 / 60.0, INF, ahead)
				var limbs: Array = rig._plants.get("limbs", [])
				for i in range(limbs.size()):
					var st: Dictionary = limbs[i]
					if st.has("short") and st.has("lock") and not bool(was.get(i, false)):
						forced += 1
					was[i] = st.has("short")
				for p in plan:
					var k := str(p["trio"][2])
					reach[k] = maxf(float(reach.get(k, 0.0)), _reach_of(rig, model, p["trio"]))
			for k in reach.keys():
				assert_true(float(reach[k]) <= float(most[k]), "%s: its %s reaches no further turning on the spot than walking straight (%.2f against %.2f)" % [id, k, reach[k], most[k]])
			assert_eq(forced, 0, "%s: no foot down is stepped out of its gait's turn on the spot" % id)
			model.free()
	assert_true(splayed > 0, "a walker stands on splayed legs")


const WalkFloor = preload("res://tools/walk_floor.gd")


## The hangar's Route's first move as the map drives a walker through it (tools/walk_floor.gd's Route, which
## the walk tool reads every walker over): two hexes north, two north-east, two north and two south-east, a
## sixth of a turn either way and then a third, on hexes fitted to the machine as the map fits them, its
## facing chasing its path's heading from a stand facing north. Sets the rig's top speed to the map's; each
## frame's [speed, aim, turn, the travel left, the way ahead] is MechRig.drive's.
func _route_move(rig: MechRig, model: Node3D, id: String) -> Array:
	var c: Dictionary = ContentDB.load_default().chassis.get(id, {})
	var route := WalkFloor.Route.new(_widest(model), str(c.get("size", "")), int(c.get("movespeed", Unit.MECH_MOVE)), rig.move)
	rig.top_speed = route.top
	var out: Array = []
	while route.played < 1:
		var d := route.advance(1.0 / 60.0, rig.reads_ahead())
		if route.moving() and not is_inf(float(d["left"])):
			out.append([d["speed"], d["aim"], d["turn"], d["left"], d["ahead"]])
	return out


func test_the_walk_tool_walks_reads_and_logs_a_walker() -> void:
	# tools/walk_floor.gd reads how every walker's feet meet the floor over the hangar's Route, and writes the log
	# tools/walk_port.js drives the hangar's port by: a new walker goes through both before Ryan judges it running.
	# Neither runs in the suite, so this holds the tool to the rig it reads: a walker that plans its footfalls,
	# over the Route's first move, walked, read, reported and logged.
	var db := ContentDB.load_default()
	var id := ""
	for m in _machines:
		if id.is_empty() and bool((MechRig.load_sidecar(m).get("move", {}) as Dictionary).get("plan", false)):
			id = m
	assert_false(id.is_empty(), "a machine plans its footfalls")
	var w: Dictionary = WalkFloor.walk(id, db, "skirmish", true, 1)
	var frames: Array = w.get("frames", [])
	var limbs: Array = w.get("limbs", [])
	assert_true(frames.size() > 120 and limbs.size() >= 2, "%s: it is walked on its limbs (%d frames, %d limbs)" % [id, frames.size(), limbs.size()])
	var kinds := {}
	for fr in frames:
		kinds[str(fr["stretch"])] = true
	for k in kinds.keys():
		assert_true(WalkFloor.STRETCHES.has(k), "%s: a frame's stretch is one the tool names (%s)" % [id, k])
	assert_true(kinds.has("stand") and kinds.has("setoff") and kinds.has("stop"), "%s: it stands, sets off and stops in its first move (%s)" % [id, ", ".join(kinds.keys())])
	var r: Dictionary = WalkFloor.scan(w)
	var counted := 0
	for k in WalkFloor.STRETCHES:
		counted += int(r["by"][k]["frames"])
	assert_eq(counted, frames.size(), "%s: every frame is read in one stretch" % id)
	assert_eq((r["feet"] as Array).size(), limbs.size(), "%s: every limb is read" % id)
	for i in range((r["feet"] as Array).size()):
		var foot: Dictionary = r["feet"][i]
		assert_true(int(foot["falls"]) >= 2, "%s: its %s comes down more than once in a move (%d footfalls)" % [id, limbs[i], int(foot["falls"])])
		# A reading that lost the foot would have it cross the machine: a foot the rig plants strays a few hundredths.
		assert_true(float(foot["slide"]) < 0.25 and float(foot["sunk"]) < 0.1, "%s: its %s is read on the floor it lands on (strays %.3f of its size, sinks %.3f)" % [id, limbs[i], float(foot["slide"]), float(foot["sunk"])])
	# The log tools/walk_port.js reads: a row a frame, a turn and a place for every joint and the body, a state and a sole's middle for every limb.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(WalkFloor.log_of(w)))
	var joints: Array = kept["joints"]
	var pair := _rig_for(id)
	assert_eq(joints.size(), (pair[0] as MechRig).joints.size(), "%s: every joint is logged" % id)
	(pair[1] as Node3D).free()
	for key in ["drive", "pose", "feet"]:
		assert_eq((kept[key] as Array).size(), frames.size(), "%s: the log's %s has a row a frame" % [id, key])
	assert_eq((kept["drive"][0] as Array).size(), 8, "%s: a frame's drive is its speed, aim, turn, the way left, its place, its facing and the way ahead" % id)
	assert_eq((kept["pose"][0] as Array).size(), 7 * (joints.size() + 1), "%s: a frame's pose is seven numbers a joint, and the body's" % id)
	assert_eq((kept["feet"][0] as Array).size(), 4 * limbs.size(), "%s: a frame's feet are a state and a place a limb" % id)
	# Read again as the map seats it, the tool's own seat, and reported: a line a limb under its head, the machine's own, and its stretches.
	var text: String = WalkFloor.report(WalkFloor.read(id, db, "map", false, 1), true, 2)
	for limb in limbs:
		assert_true(text.contains("\n  %s " % limb), "%s: its report has a line for its %s" % [id, limb])
	assert_true(text.begins_with(id + ":") and text.contains("seated map") and text.contains("by stretch"), "%s: its report names it, its seat and its stretches" % id)


func test_a_planned_walker_steps_no_foot_out_of_its_gait_on_a_move_of_the_maps() -> void:
	# Ryan, 11 December, of the corners: "the skipping"; 14 December, of the spiders: "better footfalls". Through
	# a move of the map's own, its corners and all, a walker that plans its footfalls lifts each foot with its
	# gait or early into its swing, and never steps one from where it stands as it travels. A splayed leg's root
	# follows its mark round its hip, a foot down where it stands and one in the air to where it lands: held to
	# SQUARE_SWAY beyond its gait's own swing alone, a foot coming down in the sharp corner was 9 units behind its
	# mark the frame before it landed (the Funnel-web's inside fore foot, 117 degrees of root from where it
	# lifted), landed off it and was stepped again at once, as the Whip Scorpion's was.
	var planned := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		var plan: Array = rig._square_plan("main")
		var frames := _route_move(rig, model, id)
		_drive(rig, 0.0, 0.6)
		var stepped := ""
		var was := {}
		for f in range(frames.size()):
			var fr: Array = frames[f]
			rig.drive(float(fr[0]), float(fr[1]), float(fr[2]), 1.0 / 60.0, float(fr[3]), fr[4])
			var limbs: Array = rig._plants.get("limbs", [])
			for i in range(limbs.size()):
				var st: Dictionary = limbs[i]
				if st.has("step") and not bool(was.get(i, false)) and float(fr[0]) > 0.5:
					stepped += " %s at frame %d" % [plan[i]["trio"][2], f]
				was[i] = st.has("step")
		assert_eq(stepped, "", "%s: no foot is stepped out of its gait as it travels the move" % id)
		model.free()
	assert_true(planned >= 7, "the walkers that plan their footfalls were driven (%d)" % planned)


func test_a_gait_it_starts_in_steps_round_a_turn_as_often_as_its_own_and_plans_its_footfalls() -> void:
	# Ryan, 14 December, of the Clydesdale: "Still hot steps really fast through the corner". Slowed into a sharp
	# corner, a walker shows the gait it starts and stops in, and its turn stepped that gait round by its own
	# stride: the trot's 55 units to the gallop's 88 went round at two and a half steps a second. Under way it
	# steps round a turn as often in that gait as in its own. Past the stride it changes gait in, a foot it
	# swings there lands for the stance to come, as its own gait's do: unplanned, its feet were carried out of
	# reach and lifted early, all four at once. Setting off, its change of gait is worked out foot by foot.
	var starts := 0
	for id in _machines:
		var rates: Array = []
		for own in [true, false]:
			var model: Node3D = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
			var rig := MechRig.new()
			rig.setup(model, id, model, 2)
			if rig._start_gait.is_empty() or not bool(rig.move.get("plan", false)):
				model.free()
				break
			if not own:
				var g: Dictionary = rig.gait.duplicate()
				g.erase("start")
				rig.use_gait(g)
			rig.top_speed = 80.0
			_drive(rig, 0.0, 0.5)
			var set_off := 0
			var planned_off := 0
			for f in range(180):
				rig.drive(80.0, 0.0, 0.0, 1.0 / 60.0)
				if own and rig.changing():
					for st in rig._plants.get("limbs", []):
						if not (st as Dictionary).has("lock"):
							set_off += 1
							planned_off += 1 if (st as Dictionary).has("land") else 0
			for f in range(30):
				var k := float(f + 1) / 30.0
				rig.drive(lerpf(80.0, 16.0, k), 0.0, 1.9 * k, 1.0 / 60.0)
			var was := rig._dist
			var swung := 0
			var planned := 0
			for f in range(60):
				rig.drive(16.0, 0.0, 1.9, 1.0 / 60.0)
				if own and str(rig._plants.get("key", "")) == "start":
					for st in rig._plants.get("limbs", []):
						if not (st as Dictionary).has("lock"):
							swung += 1
							planned += 1 if (st as Dictionary).has("land") else 0
			var stride := float((rig._start_gait["gait"] as Dictionary)["stride"]) if own else float(rig.gait["stride"])
			rates.append((rig._dist - was) / stride)
			if own:
				assert_true(set_off > 0 and planned_off == 0, "%s: setting off, its change of gait lands its feet as it is worked out (%d of %d planned)" % [id, planned_off, set_off])
				assert_true(swung > 0 and planned == swung, "%s: slowed into a turn past it, its feet land for the stance to come (%d of %d)" % [id, planned, swung])
			model.free()
		if rates.size() < 2:
			continue
		starts += 1
		assert_true(float(rates[0]) <= float(rates[1]) * 1.05, "%s: it steps round a turn no more often in the gait it starts in than in its own (%.2f against %.2f steps a second)" % [id, rates[0], rates[1]])
	assert_true(starts > 0, "a walker that plans its footfalls starts in a gait of its own")


func test_a_limb_keeps_the_reach_it_stands_at_as_its_walk_comes_in() -> void:
	# Ryan, 14 December, of the Ammit: "the takeoff and landing. All really bad". The planting holds a limb within
	# PLANT_REACH of its full length, or as far as its gait's pose has it reach, and never shorter than it reached
	# as the frame began (_reach_in's `least`, read by _reach_of): one that stands straighter than PLANT_REACH
	# keeps the place it stands at while its walk comes in. Drawn in to PLANT_REACH as its gait's pose folded,
	# the Ammit's hand let go three frames into its set-off and hung 57 frames in the air. Setting off from
	# standing at the map's pace, no limb of a walker that plans its footfalls comes up short while its gait
	# comes in, and each one down is on the floor.
	var db := ContentDB.load_default()
	var planned := 0
	var drawn := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		var c: Dictionary = db.chassis.get(id, {})
		rig.top_speed = MechRig.map_speed(_widest(model), int(c.get("movespeed", Unit.MECH_MOVE)), Map3D.fit_for(str(c.get("size", ""))))
		_drive(rig, 0.0, 0.5)
		var plan: Array = rig._square_plan("main")
		for p in plan:
			var trio: Array = p["trio"]
			var reach := rig._reach_of(trio)
			if reach <= 0.0:
				continue   # a limb that folds in no upright plane is asked nothing
			var root := rig._in_model(rig.joints[trio[0]]).origin
			var out := root + (rig._in_model(rig.joints[trio[2]]).origin - root) * 1.05   # a mark a twentieth further out than it stands
			if rig._reach_in(trio, out, MechRig.PLANT_REACH).distance_to(out) > 1e-3:
				drawn += 1
			assert_true(rig._reach_in(trio, out, MechRig.PLANT_REACH, reach * 1.05 + 1e-3).distance_to(out) < 1e-4, "%s %s: a mark within what its limb reached as the frame began is kept" % [id, trio[2]])
		var short := 0
		var high := 0.0
		for f in range(60):
			rig.drive(rig.top_speed * float(f + 1) / 60.0, 0.0, 0.0, 1.0 / 60.0)
			if rig._blend >= 1.0:
				break
			var limbs: Array = rig._plants.get("limbs", [])
			for i in range(mini(limbs.size(), plan.size())):
				var st: Dictionary = limbs[i]
				if st.has("short") or st.has("early") or st.has("step"):
					short += 1
				if st.has("lock"):
					high = maxf(high, rig._sole_low(plan[i]["sole"]) - float(plan[i]["floor"]))
		assert_eq(short, 0, "%s: setting off, no limb comes up short while its walk comes in" % id)
		assert_true(high < 0.01 * rig._size, "%s: and each one down is on the floor (%.2f over it)" % [id, high])
		model.free()
	assert_true(planned > 0, "a machine plans its footfalls")
	assert_true(drawn > 0, "and a limb's mark past PLANT_REACH of its length is drawn in but for what it reached")


func test_a_step_round_on_the_spot_lands_no_further_than_its_leg_sets_it_down() -> void:
	# Ryan, 14 December, of the Ammit: "some really weird slides and jitters". Stepping round on the spot, a foot
	# on a turning ankle lands as far round, and as far turned, as its leg sets the middle of its sole down on the
	# floor (_round_fit): the share of its step its reach takes, the whole of it where it reaches. Landing past
	# that, the Ammit's outside foot came down over the floor, a unit off, and stepped again at once (left, left,
	# right), its other foot drawn up behind it. Turning on the spot either way, the feet of a walker that steps
	# round on turning ankles take their steps in turn, never one twice running, each one down on the floor, and
	# each counts the turn it has stood through against the share it landed with (_round_turned).
	var rounds := 0
	for id in _machines:
		var feet := 0
		for rate in [-0.8, 0.8]:
			var pair := _rig_for(id, 2)
			var rig: MechRig = pair[0]
			var model: Node3D = pair[1]
			rig.top_speed = 61.0
			_drive(rig, 0.0, 0.5)
			rig.drive(0.0, 0.0, rate, 1.0 / 60.0)
			var plan: Array = rig._square_plan(rig._spot_key()) if rig._rounding else []
			if plan.size() < 2 or not plan.all(func(p: Dictionary) -> bool: return int(p["side"]) == 2 and rig._round_span(p) > 0.0):
				model.free()
				break
			feet = plan.size()
			var order: Array = []   # the limbs, as each began a step
			var stepping := {}
			var high := 0.0
			for f in range(300):
				rig.drive(0.0, 0.0, rate, 1.0 / 60.0)
				var limbs: Array = rig._plants.get("limbs", [])
				for i in range(mini(limbs.size(), plan.size())):
					var st: Dictionary = limbs[i]
					if st.has("step"):
						if not stepping.has(i):
							order.append(i)
							assert_true(float(st.get("fit", 1.0)) > 0.0 and float(st.get("fit", 1.0)) <= 1.0, "%s %s: its step takes a share of its lead (%.3f)" % [id, plan[i]["trio"][2], float(st.get("fit", 1.0))])
						stepping[i] = true
					else:
						stepping.erase(i)
						if st.has("lock") and f >= 60:
							high = maxf(high, absf(rig._sole_low(plan[i]["sole"]) - float(plan[i]["floor"])))
							if absf(float(st.get("yaw", 0.0))) > 0.01 and float(st.get("fit", 1.0)) > 0.0:
								var whole := rig._round_turned(i, rate)
								var fit := float(st.get("fit", 1.0))
								st["fit"] = fit * 0.5
								assert_true(absf(rig._round_turned(i, rate) - 2.0 * whole) < 1e-4, "%s %s: landed with half the share, it has stood through twice as much of its turn" % [id, plan[i]["trio"][2]])
								st["fit"] = fit
			assert_true(order.size() >= 4, "%s: it steps round as it turns %s (%d steps in five seconds)" % [id, "left" if rate > 0.0 else "right", order.size()])
			for k in range(1, order.size()):
				assert_true(order[k] != order[k - 1], "%s, turning %s: its feet step in turn, never one twice running (%s)" % [id, "left" if rate > 0.0 else "right", order])
			assert_true(high < 0.01 * rig._size, "%s, turning %s: a foot down from its step stands on the floor (%.2f off it)" % [id, "left" if rate > 0.0 else "right", high])
			model.free()
		if feet >= 2:
			rounds += 1
	assert_true(rounds >= 2, "walkers step round on the spot on turning ankles (%d)" % rounds)


func test_a_limb_its_pivot_stance_lets_go_comes_down_on_one_path() -> void:
	# Ryan, 14 December, of the Ammit: "getting into and out of the pivot, the takeoff and landing. All really bad".
	# On the joints it holds, a pivot stance's pose takes its gait's place, as a takeoff's does (_cross_stride), so
	# a limb the stance lets go as the machine sets off comes down from where it was held into its walk on one
	# path. Added to its gait's turn instead, the Ammit's hand was thrown back 18 units in a quarter of a second
	# by a gait that came in in that time (two units a frame from a standing start), then swung forward again to
	# land. In its stance, a joint it holds is posed as the stance has it whatever its gait would turn it; and
	# setting off out of it, a limb it held comes down from where it was held, moving off over the floor gently.
	var stances := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if rig._pivot_hold.is_empty():
			model.free()
			continue
		stances += 1
		rig.top_speed = 61.0
		_drive(rig, 0.0, 0.5)
		var held: Array = rig._square_plan("main").filter(func(p: Dictionary) -> bool: return rig._pivot_lifts(p))
		for f in range(90):
			rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
		assert_true(rig._pivot_up >= 1.0, "%s: turning on the spot it is in its stance" % id)
		var was: Array = held.map(func(p: Dictionary) -> Vector3: return rig._sole_mid(p["sole"]))
		var most := 0.0
		for f in range(6):
			rig.drive(rig.top_speed * float(f + 1) / 60.0, 0.0, 0.0, 1.0 / 60.0)
			for i in range(held.size()):
				var mid := rig._sole_mid(held[i]["sole"])
				most = maxf(most, Vector2(mid.x - (was[i] as Vector3).x, mid.z - (was[i] as Vector3).z).length())
				was[i] = mid
		assert_true(rig._pivot_up < 1.0 and rig._blend > 0.0, "%s: setting off, its stance eases out as its walk comes in" % id)
		assert_true(most < 0.005 * rig._size, "%s: a limb its stance lets go moves off over the floor gently (%.2f units in a frame, its size %.0f)" % [id, most, rig._size])
		# its walk wholly in and its stance still whole: the joints it holds are posed as the stance has them
		rig._pivot_up = 1.0
		for p in held:
			rig._pivot_share[str(p["trio"][2])] = 1.0
		rig._blend = 1.0
		rig._evaluate_gait(0.0, 0.0)
		for name in rig._pivot_hold.keys():
			if not rig.joints.has(name):
				continue
			var h: Array = rig._pivot_hold[name]
			assert_true((rig._gait_rot.get(name, Vector3.ZERO) as Vector3).distance_to(Vector3(float(h[0]), float(h[1]), float(h[2]))) < 1e-4, "%s %s: in its stance, a joint it holds is posed as the stance has it" % [id, name])
		model.free()
	assert_true(stances > 0, "a machine has a pivot stance")


func test_a_planned_walker_under_way_steps_round_a_turn_no_slower_than_its_ankles_hold() -> void:
	# Ryan, 11 December, of the Nemesis, the Baboon and the Polar Bear in a corner: "the skipping". Under way, a
	# planned walker's stride steps round a turn by the circle its furthest foot stands on, and never a smaller
	# one than its turning ankles ask (_plan_stand): a foot lands leading the turn by ANKLE_LEAD_MOST of its
	# ankle's limit at the most and lifts no further behind it, so its stance takes no more of the turn than
	# twice that. Slowed through a sharp corner at its travel's rate alone, one stance of the Nemesis's took 105
	# degrees of it on an ankle that holds 96, and the foot lifted early with the other in the air. Standing,
	# the circle is its feet's own: the ankles' asks nothing of a turn on the spot.
	var planned := 0
	var ankled := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if not bool(rig.move.get("plan", false)):
			model.free()
			continue
		planned += 1
		rig.top_speed = 80.0
		_drive(rig, 0.0, 0.5)
		var stride := maxf(1.0, float(rig.gait["stride"]))
		var round := MechRig.PLAN_ROUND * rig._plan_round()
		var stand := rig._plan_stand()
		var turning: Array = rig._square_plan("main").filter(func(p: Dictionary) -> bool: return int(p["side"]) == 2 and rig._round_span(p) > 0.0)
		assert_true((stand > 0.0) == (not turning.is_empty()), "%s: its turning ankles ask a circle of its stride, and none without them (%.1f)" % [id, stand])
		assert_true(absf(rig._pivot_rate(1.0, 0.0, round, 1.0, stand) - rig._pivot_rate(1.0, 0.0, round)) < 1e-6, "%s: standing, its stride steps round its feet's own circle" % id)
		if turning.is_empty():
			model.free()
			continue
		ankled += 1
		for w in [0.5, 1.0, 1.9]:
			var speed := 0.2 * rig.top_speed
			if float(w) * maxf(round, stand) >= rig.top_speed:
				continue   # its stride at its full speed's rate: no faster
			var cycle := speed + rig._pivot_rate(float(w), speed, round, 1.0, stand)
			for p in turning:
				var y: Array = ((rig.meta[str(p["foot"])] as Dictionary).get("limits", {}) as Dictionary).get("yaw", [])
				var holds := 2.0 * deg_to_rad(minf(absf(float(y[0])), absf(float(y[1])))) * MechRig.ANKLE_LEAD_MOST
				var stands := float(w) * MechRig._stance_share(p) * stride / cycle   # the turn its body makes while the foot stands
				assert_true(stands <= holds + 1e-3, "%s %s: turning %.1f a second under way, a stance takes no more of the turn than its ankle holds (%.0f degrees of %.0f)" % [id, p["trio"][2], w, rad_to_deg(stands), rad_to_deg(holds)])
		model.free()
	assert_true(planned > 0 and ankled > 0, "walkers that plan their footfalls stand on turning ankles (%d of %d)" % [ankled, planned])


func test_a_walker_sets_off_mid_step_with_its_stride_where_that_foot_is_up() -> void:
	# Ryan, 14 December, of the Ammit: "getting into and out of the pivot, the takeoff and landing. All really bad".
	# A walker sets off with its stride where its feet are nearest where they stand; with a foot off the floor
	# as it does (a step round on the spot not yet down), at the one of its start and the phases it stops at
	# that has the most of its feet as they are, up or down (_start_phase). Setting off at its start regardless,
	# the Ammit's left foot lifted with its right still stepping round, neither down for eleven frames. On its
	# feet, it sets off at its start; and set off mid-step from a turn on the spot, a walk keeps a foot down.
	var walks := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		rig.top_speed = 61.0
		_drive(rig, 0.0, 0.5)
		if rig._square_plan("main").is_empty() or not rig._plants_feet() or rig._runs() or not rig._start_gait.is_empty():
			model.free()
			continue
		assert_true(absf(rig._start_phase() - float(rig._square_starts.get("main", 0.0))) < 1e-6, "%s: on its feet, its stride sets off where they are nearest where they stand" % id)
		rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
		if not rig._rounding:
			model.free()
			continue
		var feet: Array = rig._square_plan("main")   # the limbs it stands on as it steps round
		var up := -1
		for f in range(240):
			rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
			var limbs: Array = rig._plants.get("limbs", [])
			for i in range(mini(limbs.size(), feet.size())):
				var st: Dictionary = limbs[i]
				if st.has("step") and float(st["step"]["t"]) > 0.3 * float(st["step"]["dur"]) and rig._sole_low(feet[i]["sole"]) - float(feet[i]["floor"]) > MechRig.SQUARE_TOUCH * float(feet[i]["rise"]):
					up = i   # a third through its step, off the floor
			if up >= 0:
				break
		if up < 0:
			model.free()
			continue
		walks += 1
		var none := 0
		for f in range(45):
			rig.drive(rig.top_speed * float(f + 1) / 60.0, 0.0, 0.0, 1.0 / 60.0)
			var down := 0
			for p in feet:
				down += 1 if rig._sole_low(p["sole"]) - float(p["floor"]) <= MechRig.SQUARE_TOUCH * float(p["rise"]) else 0
			none += 1 if down == 0 else 0
		assert_eq(none, 0, "%s: set off with its %s mid-step, it keeps a foot down (none for %d frames)" % [id, feet[up]["trio"][2], none])
		model.free()
	assert_true(walks > 0, "a walker steps round on the spot a foot at a time")


func test_a_stop_is_planned_only_while_its_travel_alone_steps_its_stride() -> void:
	# Ryan, 12 December: "there shouldn't be any cadence changes when turning". Over its last strides a walker
	# brings its stride to a phase it stops at (STOP_PLAN), by its travel left; never while a turn steps its
	# stride round faster than its travel does: that share of its stride is no travel, and its stop is planned
	# again once the turn is through. Held to its travel through a sharp corner a stride and a half from its
	# stop, the Ammit's stride went at under half the rate its feet's landings were planned by, and each stood
	# through three times the turn it had landed for.
	var planned := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if not bool(rig.move.get("plan", false)) or not rig._plants_feet() or rig._runs() or not rig._start_gait.is_empty() or (rig._square_stops.get("main", []) as Array).is_empty():
			model.free()
			continue
		planned += 1
		rig.top_speed = 80.0
		_drive(rig, 0.0, 0.5)
		_drive(rig, 80.0, 1.5)
		var stride := maxf(1.0, float(rig.gait["stride"]))
		rig.drive(80.0, 0.0, 0.0, 1.0 / 60.0, stride)
		assert_true(not is_nan(rig._stop_at), "%s: a stride from its stop going straight, its stop is planned" % id)
		var slow := 0.2 * rig.top_speed
		assert_true(rig._pivot_rate(1.9, slow, MechRig.PLAN_ROUND * rig._plan_round(), 1.0, rig._plan_stand()) > 0.0, "%s: slowed through a sharp turn, the turn steps its stride round" % id)
		for f in range(30):
			rig.drive(slow, 0.0, 1.9, 1.0 / 60.0, stride)
		assert_true(is_nan(rig._stop_at), "%s: and while it does, no stop is planned" % id)
		for f in range(30):
			rig.drive(slow, 0.0, 0.0, 1.0 / 60.0, stride * 0.5)
		assert_true(not is_nan(rig._stop_at), "%s: the turn through, its stop is planned again" % id)
		model.free()
	assert_true(planned > 0, "a walker that plans its footfalls plans its stop")


func test_a_limb_its_pivot_stance_lets_go_comes_down_with_a_swing_of_its_gait() -> void:
	# Ryan, 14 December, of the Ammit: "some really weird slides and jitters". Walking out of its pivot stance, each
	# limb the stance had lifted comes down with a swing of its own gait (_pivot_swings), so where it comes down
	# its gait has it standing, most of a stance still to go: let go over the stance's own time whatever its gait
	# had it at, a hand its gait had standing came down onto a place going back with the ground, went 3 units
	# along the floor within a unit of it (the Ammit's; the Baboon's 5) and lifted again as it got there. It
	# stands on a limb only once the stance has let all of it go. Standing again instead, each limb goes with the
	# stance, and one caught walking out goes back to it without a jump.
	var stances := 0
	for id in _machines:
		var pair := _rig_for(id, 2)
		var rig: MechRig = pair[0]
		var model: Node3D = pair[1]
		if rig._pivot_hold.is_empty():
			model.free()
			continue
		stances += 1
		rig.top_speed = 61.0
		_drive(rig, 0.0, 0.5)
		var whole: Array = rig._square_plan("main")
		var held: Array = whole.filter(func(p: Dictionary) -> bool: return rig._pivot_lifts(p))
		var shares := func() -> Array: return held.map(func(p: Dictionary) -> float: return float(rig._pivot_share.get(str(p["trio"][2]), 0.0)))
		var stride := maxf(1.0, float(rig.gait.get("stride", 40.0)))
		# into its stance, out of it standing, and into it again: each limb with the stance
		var with := true
		for turn in [0.8, 0.0, 0.8]:
			for f in range(90):
				rig.drive(0.0, 0.0, turn, 1.0 / 60.0)
				for s in shares.call():
					with = with and absf(float(s) - smoothstep(0.0, 1.0, rig._pivot_up)) < 1e-6
			assert_true(absf(rig._pivot_up - (1.0 if turn > 0.0 else 0.0)) < 1e-6 and rig._square_plan("main").size() == (whole.size() - held.size() if turn > 0.0 else whole.size()), "%s: turning on the spot it stands on the limbs its stance leaves down, and standing again on every one" % id)
		assert_true(with, "%s: on the spot, each limb its stance lifts has the stance's own share of it" % id)
		# walking out of it, wherever its turn had its stride as it set off
		for turned in [0, 15, 30, 45]:
			for f in range(60):
				rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
			for f in range(90 + turned):
				rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
			var touched: Dictionary = {}   # a limb's end -> the share of its gait's stance still to go as it first came down
			var early := ""
			for f in range(200):
				rig.drive(minf(rig.top_speed, rig.top_speed * float(f + 1) / 60.0), 0.0, 0.0, 1.0 / 60.0)
				var plan := rig._square_plan("main")
				var phase := fposmod((rig._dist + rig._main_offset) / stride, 1.0)
				for p in held:
					var name := str(p["trio"][2])
					var stands := plan.any(func(q: Dictionary) -> bool: return is_same(q, p))
					if stands != (float(rig._pivot_share.get(name, 0.0)) <= 0.0):
						early = name
					if not touched.has(name) and rig._sole_low(p["sole"]) - float(p["floor"]) <= MechRig.SQUARE_TOUCH * float(p["rise"]):
						# as its gait lands it (within a frame or two of that: its sole is that near the floor a moment sooner)
						var lands := 0.0 if rig._cycle_down(p, phase) else fposmod(rig._cycle_lands(p, phase) - phase, 1.0)
						var till := 1.0
						for l in p["lifts"]:
							till = minf(till, fposmod(float(l) - phase - lands, 1.0))
						touched[name] = till / MechRig._stance_share(p) if lands <= 0.05 else 0.0
			assert_eq(early, "", "%s: it stands on a limb its stance lifted once the stance has let all of it go, never before" % id)
			for p in held:
				var name := str(p["trio"][2])
				assert_true(touched.has(name) and float(touched.get(name, 0.0)) > 0.75, "%s %s: let go as it walks (%d frames on into its turn), it comes down where its gait has it standing (%.2f of its stance to go)" % [id, name, turned, float(touched.get(name, -1.0))])
			assert_true(not rig._stance_in() and rig._square_plan("main").size() == whole.size(), "%s: walked out of its stance, it stands on every limb" % id)
		for f in range(60):
			rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
		# caught walking out, a limb goes back to the stance's own share no faster than the stance eases
		for f in range(90):
			rig.drive(0.0, 0.0, 0.8, 1.0 / 60.0)
		var waits := false
		for f in range(12):
			rig.drive(rig.top_speed * float(f + 1) / 60.0, 0.0, 0.0, 1.0 / 60.0)
		for k in range(held.size()):
			waits = waits or absf(float(shares.call()[k]) - smoothstep(0.0, 1.0, rig._pivot_up)) > 0.05
		assert_true(waits, "%s: walking out, a limb keeps its own share of the stance" % id)
		var most := 0.0
		var had: Array = shares.call()
		for f in range(90):
			rig.drive(0.0, 0.0, 0.0, 1.0 / 60.0)
			var now: Array = shares.call()
			for k in range(held.size()):
				most = maxf(most, absf(float(now[k]) - float(had[k])))
			had = now
		assert_true(most <= MechRig.PIVOT_SLOPE / 60.0 / MechRig.PIVOT_RISE + 1e-6, "%s: stopped as it walks out, a limb goes to the stance's share at the stance's pace (%.3f of it in a frame)" % [id, most])
		assert_true(not rig._stance_in(), "%s: and stands out of its stance" % id)
		model.free()
	assert_true(stances > 0, "a machine has a pivot stance")
