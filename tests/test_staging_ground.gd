extends TestCase

## The staging ground behind the campaign's menu (game/campaign/staging_ground.gd), built without
## a window: the scene a step of a run shows; the room a site and a great bay's door keep for
## every chassis; each setting standing the run's Frames stood down on sites of their own, a flyer
## on a trailer; a Frame moving only to leave the scene and come back, its feet on the ground as
## it goes and nothing in its way; a hovercraft's cushion holding it off the ground; the pad's
## flyer flying and coming down, a flyer alone taking the first site; every view of a setting
## holding the Frame on its first site whole, through the lens's own look; and the lamps a setting
## stands against what the phone's renderer lights a mesh by.

const STEP := 1.0 / 15.0
const LOOK_STEP := 1.75     # seconds between the moments a lens's own slow look is read at,
const LOOK_MOMENTS := 160   # over more than the longest of its turns
const RUNS_S := 120.0       # seconds the comings and goings before a person's lens are watched for
const IN_SIGHT := 0.4       # the share of their walking each is in the picture for, at the least: they set out from beside the lens and end past the Frame's flank
const TRAFFIC_S := 150.0    # seconds a busy setting's traffic is watched for
const PERSON := 0.25        # metres from one of the crew's middle to the edge of its body
const STILL_MOST := 12.0    # seconds of the place's ways all open that a thing on wheels may stand through off its stops: what holds it up moves on

static var _measured: Dictionary = {}   # chassis -> {"extent", "flyer", "hover"}: every one with a model, at the ground's sizes


## A roster's Frame as the campaign's screen hands it over.
func _frame(db: ContentDB, id: String, uid: int, shop: bool = false) -> Dictionary:
	var u := db.make_mech(id, uid)
	return {"chassis": id, "plan": MechView3D.plan_for(u, db), "paint": u.paint, "uid": u.id, "shop": shop}


## `count` Frames of the first tier, the first `wrecks` of them in the shop.
func _frames(db: ContentDB, count: int, wrecks: int = 0) -> Array:
	var out: Array = []
	for id in db.chassis_of_tier(1):
		if out.size() >= count:
			break
		if not db.chassis_runnable(str(id)) or not MechView3D.has_model(str(id)):
			continue
		out.append(_frame(db, str(id), out.size() + 1, out.size() < wrecks))
	return out


## Every chassis with a model as the ground sizes it: {"extent": across, up and along in metres,
## "flyer", "hover"}.
func _sizes(db: ContentDB) -> Dictionary:
	if _measured.is_empty():
		for id in db.chassis.keys():
			var a := FrameActor.make(db, str(id), [], {}, 1, "map", YardKit.YARD_BULK_M)
			if a == null:
				continue
			_measured[str(id)] = {"extent": a.extent, "flyer": a.flyer, "hover": a.hover}
			a.free()
	return _measured


## The runnable chassis that fly, or that do not, the largest first.
func _by_bulk(db: ContentDB, flyers: bool) -> Array:
	var sizes := _sizes(db)
	var out: Array = []
	for id in sizes.keys():
		if bool(sizes[id]["flyer"]) == flyers and db.chassis_runnable(str(id)):
			out.append(str(id))
	out.sort_custom(func(a: String, b: String) -> bool:
		var ea: Vector3 = sizes[a]["extent"]
		var eb: Vector3 = sizes[b]["extent"]
		return ea.x * ea.y * ea.z > eb.x * eb.y * eb.z or (ea.x * ea.y * ea.z == eb.x * eb.y * eb.z and a < b))
	return out


func _ground(db: ContentDB, frames: Array, scene: Dictionary) -> StagingGround:
	var g := StagingGround.new()
	g.setup(db, frames, Vector2(360.0, 640.0), 1.0, 7, scene)
	return g


## How many nodes of `kind` stand under `node`, itself among them, none that is on its way out.
func _count(node: Node, kind: String) -> int:
	if node.is_queued_for_deletion():
		return 0
	var n := 1 if node.is_class(kind) else 0
	for c in node.get_children():
		n += _count(c, kind)
	return n


## A Frame's lowest point over the ground as it is posed now.
func _lowest(a: FrameActor) -> float:
	var sized := a._node.get_parent() as Node3D
	return a.rig._lowest_under(a.rig.model, a.transform * a._pivot.transform * sized.transform * a._node.transform)


## Where a Frame rests on its site.
func _rest_of(f: Dictionary) -> Vector3:
	return (f["site"]["at"] as Vector3) + Vector3(0.0, float(f["rest"]), 0.0)


## Where `point` stands in the picture of a lens at `eye` looking at `aim`, `fov` degrees top to
## bottom and `aspect` wide for its height: x and y from -1 to 1 across and up it, and z how far
## ahead of the lens.
func _in_picture(point: Vector3, eye: Vector3, aim: Vector3, fov: float, aspect: float) -> Vector3:
	var ahead := (aim - eye).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var up := right.cross(ahead)
	var v := point - eye
	var depth := v.dot(ahead)
	var half := tan(deg_to_rad(fov * 0.5))
	return Vector3(v.dot(right) / (depth * half * aspect), v.dot(up) / (depth * half), depth)


func test_a_run_shows_another_setting_hour_and_view_at_every_step() -> void:
	for seed_value in [1, 7, 20261213]:
		var seen := {}
		var last := {}
		var bustles := {}
		var hours := {}
		var views := {}
		for step in range(Campaign.FINALE_AT):
			var scene := StagingGround.scene_of(seed_value, step)
			assert_true(StagingGround.SETTINGS.has(scene["setting"]) and StagingGround.HOURS.has(scene["hour"]) and StagingGround.BUSTLES.has(scene["bustle"])
				and StagingGround.VIEWS.has(scene["view"]), "a scene is a setting, an hour, a bustle and a view")
			if not last.is_empty():
				assert_ne(scene["setting"], last["setting"], "the setting changes with the step")
				assert_ne(scene["hour"], last["hour"], "the hour moves on")
				assert_ne(scene["view"], last["view"], "and the view changes")
			seen["%s,%s" % [scene["setting"], scene["hour"]]] = true
			bustles[scene["bustle"]] = true
			var at_hours: Dictionary = hours.get(scene["setting"], {})
			if at_hours.size() < StagingGround.HOURS.size():
				assert_false(at_hours.has(scene["hour"]), "a setting come round again is seen at an hour it has not been seen at")
			at_hours[scene["hour"]] = true
			hours[scene["setting"]] = at_hours
			var of_setting: Dictionary = views.get(scene["setting"], {})
			if of_setting.size() < StagingGround.VIEWS.size():
				assert_false(of_setting.has(scene["view"]), "a setting come round again is seen from a view it has not been seen from")
			of_setting[scene["view"]] = true
			views[scene["setting"]] = of_setting
			last = scene
			assert_eq(StagingGround.scene_of(seed_value, step), scene, "the same step of the same run is the same scene")
		assert_eq(seen.size(), mini(Campaign.FINALE_AT, StagingGround.SETTINGS.size() * StagingGround.HOURS.size()), "no setting is seen twice at one hour until it has been at every hour")
		assert_true(bustles.size() > 1, "and the bustle is not one thing all run")
	assert_ne(StagingGround.scene_of(1, 0), StagingGround.scene_of(2, 0), "another run starts elsewhere")
	var runs := {}
	for seed_value in range(1, 41):
		runs["".join(range(Campaign.FINALE_AT).map(func(step) -> String: return str(StagingGround.scene_of(seed_value, step)["bustle"])))] = true
	assert_true(runs.size() > 30, "each step's bustle is its own draw: %d orders of it over 40 runs" % runs.size())


## A tile is worn at the tint asked, brighter than white included, whichever was asked first.
func test_a_tile_brighter_than_white_is_its_own() -> void:
	var bright := Color(1.5, 1.55, 1.7)
	assert_eq([YardKit.skin("gate_plate", bright).albedo_color, YardKit.skin("gate_plate").albedo_color], [bright, Color.WHITE], "a skin")
	assert_eq([YardKit.flat(bright).albedo_color, YardKit.flat(Color.WHITE).albedo_color], [bright, Color.WHITE], "a flat colour")
	assert_eq([YardKit.glow(bright).albedo_color, YardKit.glow(Color.WHITE).albedo_color], [bright, Color.WHITE], "a glow")


func test_a_scene_is_named_by_its_parts_in_any_order() -> void:
	var base := {"setting": "yard", "hour": "day", "bustle": "rush", "view": "mast"}
	assert_eq(StagingGround.named("night, RAIL ,foot,busy", base), {"setting": "rail", "hour": "night", "bustle": "busy", "view": "foot"}, "each part by its word")
	assert_eq(StagingGround.named("range", base), {"setting": "range", "hour": "day", "bustle": "rush", "view": "mast"}, "a part unnamed stays")
	assert_eq(StagingGround.named("", base), base, "no word, no change")
	assert_eq(StagingGround.named("moon,dusk", base), {"setting": "yard", "hour": "dusk", "bustle": "rush", "view": "mast"}, "a word that is no part is passed over")


## The place's clock reads its hour's own time, running on as the scene does.
func test_the_clock_reads_the_hours_time_and_runs_on() -> void:
	var db := ContentDB.load_default()
	for hour in StagingGround.HOURS:
		var g := _ground(db, _frames(db, 1), {"setting": "yard", "hour": hour, "bustle": "busy", "view": "mast"})
		var text := g.clock_text()
		var opened := int(text.substr(0, 2)) * 60 + int(text.substr(3, 2))
		var from := int(StagingGround.CLOCK[hour])
		assert_true(text.length() == 5 and opened >= from and opened < from + StagingGround.CLOCK_SPREAD + 1, "%s: the clock opens in the hour's own time (%s)" % [hour, text])
		for i in range(61):
			g.tick(1.0)
		var later := g.clock_text()
		assert_eq(int(later.substr(0, 2)) * 60 + int(later.substr(3, 2)), opened + 1, "%s: and a minute on, it reads a minute later" % hour)
		g.free()


## A site's room and a great bay's door are sized on the largest chassis there is, found, never
## assumed: every one with a model has a walk round it on a site, and every one that taxis goes
## through each setting's door.
func test_every_chassis_has_room_on_a_site_and_through_every_great_bay() -> void:
	var db := ContentDB.load_default()
	var sizes := _sizes(db)
	assert_true(sizes.size() >= StagingGround.MAX_FRAMES, "content's chassis have models to measure")
	var g := StagingGround.new()
	var sets: Array = []
	for setting in StagingGround.SETTINGS:
		sets.append(g._set_of(setting))
	for id in sizes.keys():
		var e: Vector3 = sizes[id]["extent"]
		assert_true(e.x + 2.0 * StagingWorks.CLEAR <= StagingGround.SITE.x and e.z + 2.0 * StagingWorks.CLEAR <= StagingGround.SITE.y,
			"%s (%.1f across, %.1f along) stands on a site with a walk round it" % [id, e.x, e.z])
		if bool(sizes[id]["flyer"]):
			continue
		for k in range(sets.size()):
			assert_true((sets[k] as StagingSet).admits(e.x, e.y), "%s (%.1f across, %.1f high) goes through the %s's great bay door" % [id, e.x, e.y, StagingGround.SETTINGS[k]])
	g.free()


func test_every_setting_stands_the_frames_stood_down_on_sites_of_their_own() -> void:
	var db := ContentDB.load_default()
	var frames := _frames(db, StagingGround.MAX_FRAMES)
	assert_eq(frames.size(), StagingGround.MAX_FRAMES, "content has the Frames to fill a ground")
	for setting in StagingGround.SETTINGS:
		for scene in [{"setting": setting, "hour": "day", "bustle": "busy", "view": "foot"}, {"setting": setting, "hour": "night", "bustle": "rush", "view": "air"}]:
			var g := _ground(db, frames, scene)
			assert_eq([g.setting, g.view], [setting, scene["view"]], "the setting and the view asked for")
			assert_true(g._sites.size() >= StagingGround.MAX_FRAMES, "%s: a site for every Frame it shows" % setting)
			assert_false(g._pad.is_empty(), "%s: a pad" % setting)
			assert_false(g._marshals.is_empty(), "%s: a marshal's post" % setting)
			assert_eq(g._frames.size(), frames.size(), "%s: every Frame stands in it" % setting)
			var out := [int(g._errand.get("frame", -1)), int(g._flight.get("frame", -1)) if str(g._flight.get("phase", "down")) != "down" else -1]
			var held := {}
			for i in range(g._frames.size()):
				var f: Dictionary = g._frames[i]
				var a: FrameActor = f["actor"]
				held[f["site"]["at"]] = true
				assert_false(a.rig.idles, "%s: a Frame between operations plays none of its own acts" % setting)
				assert_eq(f["trailer"] != null, a.flyer, "%s: a flyer rests on a trailer, and no other does" % setting)
				assert_eq(float(f["rest"]) > 0.0, a.flyer, "%s: off the ground by its trailer's deck, the rest on it" % setting)
				if not out.has(i):
					assert_false(a.up, "%s: stood down" % setting)
					assert_true(a.position.is_equal_approx(_rest_of(f)), "%s: on its site" % setting)
			assert_eq(held.size(), frames.size(), "%s: each on a site of its own" % setting)
			for i in range(150):
				g.tick(STEP)
			g.free()


## Ryan, 13 December: "Frames don't need to move from one bay to another. They don't need to move
## much at all, actually, unless they're going to taxi to exit the scene or enter it", and of the
## walkers, "Frames frequently fall through the ground". Called one after another with no wait
## between, in a busy place, one Frame at a time goes and comes back to stand as it stood; the
## rest never stir, the one on the first site among them; whichever walks keeps its feet on the
## ground; and nothing that drives or walks is within its reach as it goes, its way being closed
## and cleared before it sets off.
func test_a_frame_moves_only_to_leave_the_scene_and_come_back() -> void:
	var db := ContentDB.load_default()
	var frames: Array = []
	for id in _by_bulk(db, false).slice(0, StagingGround.MAX_FRAMES):
		frames.append(_frame(db, id, frames.size() + 1))
	var g := _ground(db, frames, {"setting": "yard", "hour": "day", "bustle": "busy", "view": "mast"})
	assert_false(g._wheels.is_empty(), "a busy place has wheels about")
	g.debug = true
	g._errand_wait = 0.0
	var hero := int(g._sites[0]["holder"])
	assert_true(hero >= 0, "the first site holds a Frame")
	var strays := 0
	var deepest := 0.0
	var nearest := INF
	var went := {}
	var back := 0
	var last := -1
	for tick in range(9000):
		g.tick(STEP)
		var now := int(g._errand.get("frame", -1))
		if now >= 0:
			var going: FrameActor = g._frames[now]["actor"]
			went[now] = true
			deepest = minf(deepest, _lowest(going))
			if going.moving:
				var waved: Tech = (g._errand.get("marshal", {}) as Dictionary).get("tech")
				var about: Array = []
				for w in g._wheels:
					about.append((w["node"] as Node3D).position)
					for tow in w["tows"]:
						about.append((tow as Node3D).position)
				for t in g._techs:
					if (t as Tech).moving and t != waved and (t as Tech).get_parent() == g:
						about.append((t as Tech).position)
				for p in about:
					nearest = minf(nearest, Vector2(p.x - going.position.x, p.z - going.position.z).length() - going.radius())
		elif last >= 0:
			var f: Dictionary = g._frames[last]
			var a: FrameActor = f["actor"]
			back += 1
			assert_true(a.position.distance_to(_rest_of(f)) < 0.05, "the Frame that went stands on its site again")
			assert_true(absf(wrapf(a.yaw() - float(f["site"]["yaw"]), -PI, PI)) < 0.02, "facing the way it stood")
			assert_false(a.up, "and stood down")
		last = now
		for i in range(g._frames.size()):
			var f: Dictionary = g._frames[i]
			if i != now and ((f["actor"] as FrameActor).moving or not (f["actor"] as FrameActor).position.is_equal_approx(_rest_of(f))):
				strays += 1
		if back >= 2:
			break
	assert_true(back >= 2, "a Frame is called out and comes back, and then another (%d came back)" % back)
	assert_eq(strays, 0, "no Frame stirs but the one called")
	assert_false(went.has(hero), "and the one on the first site is never called: every view is taken of it")
	assert_true(deepest > -0.3, "a Frame taxiing keeps its feet on the ground (its lowest point went to %.2f m)" % deepest)
	assert_true(nearest > 0.0, "and nothing that drives or walks comes within its reach (the nearest came to %.1f m of it)" % nearest)
	g.free()


## From a person's height the place is at work before the lens: one of the crew goes out from the
## two by it to the first site's Frame, looks it over from off its nose and comes back, and a loader
## carries cases out to it from a stack beside them, two loaders at a rush. Each gets there and
## back, in the picture most of the way, and none of them, nor their cases, is left behind as the
## view changes.
func test_the_crew_before_the_lens_come_and_go_as_the_place_is_busy() -> void:
	var db := ContentDB.load_default()
	var frames: Array = []
	for id in _by_bulk(db, false).slice(0, StagingGround.MAX_FRAMES):
		frames.append(_frame(db, id, frames.size() + 1))
	for setting in StagingGround.SETTINGS:
		for bustle in StagingGround.BUSTLES:
			var g := _ground(db, frames, {"setting": setting, "hour": "day", "bustle": bustle, "view": "foot"})
			var hands := int(g.pace("hands"))
			assert_eq(g._runs.size(), hands, "%s, %s: %d of the crew come and go before the lens" % [setting, bustle, hands])
			assert_eq(g._near_kit != null, hands >= 2, "%s, %s: a stack of cases beside the two where a loader carries them" % [setting, bustle])
			if bustle == "busy":
				_watch_runs(g, setting)
			var runs := g._runs.duplicate()
			g.view = "mast"
			g._frame_view()
			assert_true(g._runs.is_empty() and g._near.is_empty() and g._near_kit == null, "%s, %s: from a mast no one is by a lens that is not there" % [setting, bustle])
			for p in g._porters:
				assert_false(runs.has(p["tech"]), "%s, %s: and no way of theirs is walked" % [setting, bustle])
			g.free()


## A busy scene from a person's height for RUNS_S: each of those who come and go before the lens
## gets to the far end of its way and back to where it set out, the loader with a case on its way
## out and none on its way back, and is in the picture for a good part of its walking (IN_SIGHT).
func _watch_runs(g: StagingGround, setting: String) -> void:
	var routes := {}
	var records := {}
	for p in g._porters:
		if g._runs.has(p["tech"]):
			routes[p["tech"]] = p["route"]
			records[p["tech"]] = p
	assert_eq(routes.size(), g._runs.size(), "%s: each has its way" % setting)
	var trips := {}     # each -> 1 got to its way's far end, 2 back where it set out
	var walked := {}    # each -> [its ticks walking, those of them in the picture]
	var carried := {}   # each -> [carrying on a way out, carrying on a way back]
	for tick in range(int(RUNS_S / STEP)):
		g.tick(STEP)
		var lens: Transform3D = g._camera.transform
		for t in g._runs:
			var one: Tech = t
			var route: Array = routes[one]
			var stage := int(trips.get(one, 0))
			if stage == 0 and one.position.distance_to(route[route.size() - 1]) < 0.3:
				trips[one] = 1
			elif stage == 1 and one.position.distance_to(route[0]) < 0.3:
				trips[one] = 2
			if not one.moving or one.held:
				continue
			var seen := _in_picture(one.position + Vector3(0.0, 1.2, 0.0), lens.origin, lens.origin - lens.basis.z, g._camera.fov, 360.0 / 640.0)
			var w: Array = walked.get(one, [0, 0])
			walked[one] = [int(w[0]) + 1, int(w[1]) + (1 if seen.z > 0.0 and absf(seen.x) <= 1.0 and absf(seen.y) <= 1.0 else 0)]
			var leg := 1 if bool(records[one]["out"]) else 0   # set out, its record waits to send it the other way
			var c: Array = carried.get(one, [false, false])
			c[leg] = bool(c[leg]) or one.carrying
			carried[one] = c
	for t in g._runs:
		var one: Tech = t
		assert_eq(int(trips.get(one, 0)), 2, "%s: the %s goes out to the first site's Frame and comes back" % [setting, one.role])
		var w: Array = walked.get(one, [0, 0])
		assert_true(int(w[0]) > 0 and float(w[1]) / float(w[0]) >= IN_SIGHT, "%s: the %s is in the picture for a good part of its walking (%d of %d)" % [setting, one.role, int(w[1]), int(w[0])])
		var carries := bool(records[one]["carries"])
		assert_eq(carried.get(one, [false, false]), [carries, false], "%s: the %s carries a case out, where it carries one, and none back" % [setting, one.role])


## Nothing on the ground goes through anything else there: in each setting at its busiest, from a
## person's height, with a Frame called out the moment the last has stood down, no one of the crew
## on the ground, walking or standing, comes within its body (PERSON) of anything on wheels or what
## it tows; nothing on wheels runs into anything else on wheels, or what that tows; nothing that
## drives or walks comes within a taxiing Frame's reach; and nothing on wheels stands off its stops
## for long while no way is closed (STILL_MOST): held up, never for good.
func test_nothing_that_walks_or_drives_goes_through_another() -> void:
	var db := ContentDB.load_default()
	var frames: Array = []
	for id in _by_bulk(db, false).slice(0, StagingGround.MAX_FRAMES - 1):
		frames.append(_frame(db, id, frames.size() + 1))
	frames.append(_frame(db, str(_by_bulk(db, true)[0]), frames.size() + 1))
	for setting in StagingGround.SETTINGS:
		var g := _ground(db, frames, {"setting": setting, "hour": "day", "bustle": StagingGround.BUSTLES.back(), "view": "foot"})
		assert_true(g._wheels.size() >= 3, "%s: at its busiest, it has wheels about" % setting)
		g.debug = true
		g._errand_wait = 0.0
		var crew := INF
		var crew_at := ""
		var wheels := INF
		var wheels_at := ""
		var reach := INF
		var stand := INF   # how near anything that walks, drives or taxis comes to the work stand a person's lens stands on
		var stand_at := ""
		var still := {}
		var last_at := {}
		var longest := 0.0
		for tick in range(int(TRAFFIC_S / STEP)):
			g.tick(STEP)
			var bodies: Array = []   # each [its place in _wheels, its node, its corners on the ground]
			for k in range(g._wheels.size()):
				var w: Dictionary = g._wheels[k]
				var node: Node3D = w["node"]
				var moved := last_at.has(node) and (last_at[node] as Vector3).distance_to(node.position) > 0.001
				if moved or float(w["wait"]) > 0.0:
					still[node] = 0.0
				elif g._corridor.is_empty():
					still[node] = float(still.get(node, 0.0)) + STEP
				last_at[node] = node.position
				longest = maxf(longest, float(still.get(node, 0.0)))
				var things: Array = [node]
				things.append_array(w["tows"])
				for thing in things:
					bodies.append([k, thing, _ground_corners(thing)])
			for a in range(bodies.size()):
				for b in range(a + 1, bodies.size()):
					if int(bodies[a][0]) == int(bodies[b][0]) or absf((bodies[a][1] as Node3D).position.y - (bodies[b][1] as Node3D).position.y) > 1.0:
						continue
					var gap := _apart(bodies[a][2], bodies[b][2])
					if gap < wheels:
						wheels = gap
						wheels_at = "at %.0f s by (%.0f, %.0f)" % [g._clock, (bodies[a][1] as Node3D).position.x, (bodies[a][1] as Node3D).position.z]
			var prints: Array = g.place.footprints()   # what the setting drives itself
			for p in prints:
				for body in bodies:
					var gap := _apart(p, body[2])
					if gap < wheels:
						wheels = gap
						wheels_at = "by what %s drives itself at %.0f s" % [setting, g._clock]
			var waved: Tech = (g._errand.get("marshal", {}) as Dictionary).get("tech")
			var going: FrameActor = g._frames[int(g._errand["frame"])]["actor"] if not g._errand.is_empty() else null
			for t in g._techs:
				var one: Tech = t
				if one.get_parent() != g:
					continue
				for shape in bodies.map(func(body: Array) -> PackedVector2Array: return body[2]) + prints:
					var gap := _apart(shape, PackedVector2Array([Vector2(one.position.x, one.position.z)]))
					if gap < crew:
						crew = gap
						crew_at = "a %s %s at %.0f s at (%.0f, %.0f)" % ["walking" if one.moving else "standing", one.role, g._clock, one.position.x, one.position.z]
				var by_stand := _apart(g.place.stand_ground, PackedVector2Array([Vector2(one.position.x, one.position.z)])) - PERSON
				if by_stand < stand:
					stand = by_stand
					stand_at = "a %s %s at %.0f s at (%.0f, %.0f)" % ["walking" if one.moving else "standing", one.role, g._clock, one.position.x, one.position.z]
				if going != null and going.moving and one.moving and one != waved:
					reach = minf(reach, Vector2(one.position.x - going.position.x, one.position.z - going.position.z).length() - going.radius())
			if going != null and going.moving:
				for body in bodies:
					reach = minf(reach, Vector2((body[1] as Node3D).position.x - going.position.x, (body[1] as Node3D).position.z - going.position.z).length() - going.radius())
				var taxi := _apart(g.place.stand_ground, PackedVector2Array([Vector2(going.position.x, going.position.z)])) - going.radius()
				if taxi < stand:
					stand = taxi
					stand_at = "%s taxiing at %.0f s" % [going.chassis_id, g._clock]
			for body in bodies:
				var gap := _apart(g.place.stand_ground, body[2])
				if gap < stand:
					stand = gap
					stand_at = "something on wheels at %.0f s by (%.0f, %.0f)" % [g._clock, (body[1] as Node3D).position.x, (body[1] as Node3D).position.z]
		assert_true(crew > PERSON, "%s: no one of the crew comes within its body of what drives (%.2f m, %s)" % [setting, crew, crew_at])
		assert_true(wheels > 0.0, "%s: nothing that drives runs into another (%.2f m apart at the nearest, %s)" % [setting, wheels, wheels_at])
		assert_true(reach > 0.0 and reach < INF, "%s: a Frame taxis, and nothing that drives or walks comes within its reach (the nearest came to %.1f m of it)" % [setting, reach])
		assert_true(longest < STILL_MOST, "%s: and nothing on wheels stands off its stops for long with every way open (%.0f s at the longest)" % [setting, longest])
		assert_true(g.place.stand_ground.size() == 4 and stand > 0.0, "%s: nothing that walks, drives or taxis comes into the work stand (%.2f m at the nearest, %s)" % [setting, stand, stand_at])
		g.free()


## The corners on the ground of what a node's mesh covers, as the node stands.
func _ground_corners(node: Node3D) -> PackedVector2Array:
	var box := (node as MeshInstance3D).get_aabb()
	var out := PackedVector2Array()
	for x in [box.position.x, box.end.x]:
		for z in ([box.position.z, box.end.z] if x == box.position.x else [box.end.z, box.position.z]):
			var on: Vector3 = node.transform * Vector3(x, 0.0, z)
			out.append(Vector2(on.x, on.z))
	return out


## How far apart two shapes on the ground stand along the line that parts them the most, of those
## across the edges of either (a point has none); less than nothing where they overlap.
func _apart(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := -INF
	for shape in [a, b]:
		if shape.size() < 2:
			continue
		for k in range(shape.size()):
			var edge: Vector2 = shape[(k + 1) % shape.size()] - shape[k]
			var across := Vector2(-edge.y, edge.x).normalized()
			var on_a := Vector2(INF, -INF)
			var on_b := Vector2(INF, -INF)
			for p in a:
				on_a = Vector2(minf(on_a.x, p.dot(across)), maxf(on_a.y, p.dot(across)))
			for p in b:
				on_b = Vector2(minf(on_b.x, p.dot(across)), maxf(on_b.y, p.dot(across)))
			best = maxf(best, maxf(on_b.x - on_a.y, on_a.x - on_b.y))
	return best


## The Frame called out is another than the one that went last, wherever another may go: from the
## scene's opening with one already gone, and call after call. One alone that may go goes again.
func test_the_frame_called_is_another_than_the_last_where_another_may_go() -> void:
	var db := ContentDB.load_default()
	var walkers := _by_bulk(db, false)
	var frames: Array = []
	for id in walkers.slice(0, StagingGround.MAX_FRAMES):
		frames.append(_frame(db, id, frames.size() + 1))
	for setting in StagingGround.SETTINGS:
		var g := _ground(db, frames, {"setting": setting, "hour": "day", "bustle": "busy", "view": "mast"})
		var may := g._errand_frames()
		assert_true(may.size() >= 2, "%s: more than one Frame may be called" % setting)
		_call_off(g)
		g.debug = true
		g._open_scene()
		var last := int(g._errand.get("frame", -1))
		assert_true(last >= 0 and g._called == last, "%s: the scene opens with one gone" % setting)
		var called := {}
		for k in range(24):
			_call_off(g)
			g._tick_errand(0.0)
			var now := int(g._errand.get("frame", -1))
			assert_true(may.has(now), "%s: one that may go is called" % setting)
			assert_ne(now, last, "%s: never the one that went last" % setting)
			called[now] = true
			last = now
		assert_eq(called.size(), may.size(), "%s: each that may go is called in its turn" % setting)
		g.show_frames([frames[0], frames[1]])
		assert_eq(g._errand_frames(), [1], "%s: the first site's Frame and one more" % setting)
		for k in range(3):
			_call_off(g)
			g._tick_errand(0.0)
			assert_eq(int(g._errand.get("frame", -1)), 1, "%s: one alone that may go goes again" % setting)
		g.free()


## Whatever Frame is out or being called goes back to its site at once and its crew to their work,
## its marshal to the post, and the next call is due now.
func _call_off(g: StagingGround) -> void:
	if not g._errand.is_empty():
		var f: Dictionary = g._frames[int(g._errand["frame"])]
		var a: FrameActor = f["actor"]
		g._release(g._errand["marshal"])
		a.put(f["site"]["at"], float(f["site"]["yaw"]))
		(f["works"] as StagingWorks).resume()
	g._errand = {}
	g._errand_wait = 0.0


## A hovercraft rides a cushion, and a cushion holds what it carries off the ground: balancing
## where it stands and leaning into a taxi, the widest of them and the longest keep their lowest
## point clear of it, and stood down they settle onto it.
func test_a_hovercraft_up_keeps_clear_of_the_ground_however_it_tips() -> void:
	var db := ContentDB.load_default()
	var sizes := _sizes(db)
	var picked: Array = []
	for axis in [0, 2]:
		var best := ""
		for id in sizes.keys():
			if bool(sizes[id]["hover"]) and (best == "" or (sizes[id]["extent"] as Vector3)[axis] > (sizes[best]["extent"] as Vector3)[axis]):
				best = str(id)
		if best != "" and not picked.has(best):
			picked.append(best)
	assert_false(picked.is_empty(), "content has a hovercraft with a model")
	for id in picked:
		var a := FrameActor.make(db, id, [], {}, 1, "map", YardKit.YARD_BULK_M)
		a.rig.idles = false
		a.put(Vector3.ZERO, 0.0)
		var lowest := INF
		for i in range(1800):
			a.tick(STEP)
			lowest = minf(lowest, _lowest(a))
		a.walk([Vector3(0.0, 0.0, -60.0), Vector3(40.0, 0.0, -60.0)])
		var ticks := 0
		while a.moving and ticks < 3000:
			a.tick(STEP)
			lowest = minf(lowest, _lowest(a))
			ticks += 1
		assert_false(a.moving, "%s taxis its way and comes to rest" % id)
		assert_true(lowest > FrameActor.CUSHION - 0.01, "%s up, balancing and taxiing, keeps off the ground (its lowest point came to %.2f m)" % [id, lowest])
		a.stand_down()
		var settling := INF
		for i in range(int(FrameActor.POWER_S / STEP) + 5):
			a.tick(STEP)
			settling = minf(settling, _lowest(a))
		assert_true(a.settled() and absf(_lowest(a)) < 0.01, "%s stood down rests on the ground" % id)
		assert_true(settling > -0.01, "and goes no way into it as it settles (%.2f m)" % settling)
		a.free()


## A flyer has no gear to stand on: it rests on a trailer, the first of them on the pad, and the
## pad's lifts off, passes over and comes back down where it stood. Another keeps its trailer.
func test_the_pads_flyer_flies_and_comes_down_where_it_stood() -> void:
	var db := ContentDB.load_default()
	var flyers := _by_bulk(db, true)
	var walkers := _by_bulk(db, false)
	assert_true(flyers.size() >= 2 and walkers.size() >= 2, "content has flyers and Frames that go on the ground")
	var frames := [_frame(db, walkers[0], 1), _frame(db, flyers[0], 2), _frame(db, flyers[flyers.size() - 1], 3), _frame(db, walkers[walkers.size() - 1], 4)]
	var g := _ground(db, frames, {"setting": "rail", "hour": "day", "bustle": "busy", "view": "air"})
	g.debug = true
	var on_pad := int(g._pad["holder"])
	assert_true(on_pad >= 0 and (g._frames[on_pad]["actor"] as FrameActor).flyer, "the pad is a flyer's")
	assert_eq(str(g._frames[on_pad]["job"]), "flight", "between flights")
	var other := -1
	for i in range(g._frames.size()):
		if i != on_pad and (g._frames[i]["actor"] as FrameActor).flyer:
			other = i
	assert_true(other >= 0 and g._frames[other]["trailer"] != null and (g._frames[other]["site"] as Dictionary).has("way"), "the second flyer is on a site, on a trailer of its own")
	assert_false(g._errand_frames().has(other), "and is never called to taxi")
	var f: Dictionary = g._frames[on_pad]
	var a: FrameActor = f["actor"]
	var flew := false
	var landed := false
	var highest := 0.0
	for tick in range(6000):
		g.tick(STEP)
		var phase := str(g._flight.get("phase", ""))
		if phase == "lift" or phase == "pass" or phase == "land":
			flew = true
			highest = maxf(highest, a.position.y)
		if flew and phase == "down":
			landed = true
			break
	assert_true(flew and highest > 20.0, "it lifts off and flies (%.0f m up)" % highest)
	assert_true(landed, "and comes down again")
	assert_true(a.position.distance_to(_rest_of(f)) < 0.05 and absf(wrapf(a.yaw() - float(g._pad["yaw"]), -PI, PI)) < 0.02, "onto its trailer, as it stood")
	assert_false(a.up, "stood down")
	assert_true((g._frames[other]["actor"] as FrameActor).position.is_equal_approx(_rest_of(g._frames[other])), "the other flyer has kept its trailer")
	g.free()


func test_a_flyer_alone_stands_on_the_first_site() -> void:
	var db := ContentDB.load_default()
	var flyers := _by_bulk(db, true)
	assert_true(not flyers.is_empty(), "content has a Frame that flies")
	for setting in StagingGround.SETTINGS:
		var g := _ground(db, [_frame(db, flyers[0], 1)], {"setting": setting, "hour": "day", "bustle": "busy", "view": "mast"})
		assert_eq(int(g._sites[0]["holder"]), 0, "%s: a flyer alone stands on the first site, which every view is taken of" % setting)
		assert_true(g._frames[0]["trailer"] != null and (g._frames[0]["actor"] as FrameActor).position.is_equal_approx(_rest_of(g._frames[0])), "%s: on a trailer of its own" % setting)
		assert_true(g._pad.is_empty() or int(g._pad["holder"]) < 0, "%s: and the pad stands empty" % setting)
		assert_true(g._flight.is_empty(), "%s: with nothing to fly from it" % setting)
		g.free()


func test_a_frame_in_the_shop_is_under_repair_where_it_stands() -> void:
	var db := ContentDB.load_default()
	var g := _ground(db, _frames(db, StagingGround.MAX_FRAMES, 2), {"setting": "yard", "hour": "night", "bustle": "busy", "view": "roof"})
	var wrecks := 0
	for i in range(g._frames.size()):
		var f: Dictionary = g._frames[i]
		if bool(f["shop"]):
			wrecks += 1
			assert_eq(str(f["job"]), "repair", "a Frame in the shop is under repair")
			assert_false(g._errand_frames().has(i), "and is never called to taxi")
			assert_ne(int(g._flight.get("frame", -1)), i, "nor to fly")
	assert_eq(wrecks, 2, "both wrecks stand in it")
	var lights := _count(g, "OmniLight3D")
	g.show_frames(_frames(db, StagingGround.MAX_FRAMES, 2))
	for i in range(30):
		g.tick(STEP)
	assert_eq(_count(g, "OmniLight3D"), lights, "the Frames stood again, no light of the last standing is left")
	g.show_frames(_frames(db, 3))
	assert_eq(g._frames.size(), 3, "the Frames are stood again as the roster changes")
	for f in g._frames:
		assert_eq(str(f["job"]) == "repair", bool(f["shop"]), "and no repair is left with none in the shop")
	g.free()


## Every view of a setting is taken of the Frame on its first site, whichever chassis that is:
## every one that runs is whole across the picture from every view, as the lens rests and through
## the whole of the slow look it keeps of its own, and from a person's height the lens is drawn
## in or let out until the whole of it is, two of the crew by it.
func test_every_view_holds_the_first_sites_frame() -> void:
	var db := ContentDB.load_default()
	var sizes := _sizes(db)
	var ids: Array = []
	for id in sizes.keys():
		if db.chassis_runnable(str(id)):
			ids.append(str(id))
	ids.sort()
	assert_true(ids.size() >= 2, "content has Frames to stand")
	var aspect := 360.0 / 640.0
	for setting in StagingGround.SETTINGS:
		var g := _ground(db, [_frame(db, ids[0], 1)], {"setting": setting, "hour": "day", "bustle": "busy", "view": "foot"})
		for id in ids:
			g.show_frames([_frame(db, id, 1)])
			var h := g.hero()
			var at: Vector3 = h["at"]
			var top := float(h["top"])
			var size: Vector2 = h["size"]
			assert_true(at.is_equal_approx(g._sites[0]["at"]), "%s: %s alone stands on the first site" % [setting, id])
			var a: FrameActor = g._frames[0]["actor"]
			var inside := true
			var tall := Vector2(INF, -INF)   # its shape as it was built, from its lowest point to its highest
			for point in a.shape():
				inside = inside and absf(point.x) <= size.x * 0.5 + 0.01 and absf(point.z) <= size.y * 0.5 + 0.01
				tall = Vector2(minf(tall.x, point.y), maxf(tall.y, point.y))
			assert_true(inside and tall.y - tall.x <= top - float(g._frames[0]["rest"]) + 0.01, "%s: the whole of %s is inside the box the views are taken of" % [setting, id])
			var box: Array = []
			for x in [-0.5, 0.5]:
				for z in [-0.5, 0.5]:
					for up in [0.0, top]:
						box.append(StagingSet.by(at, float(h["yaw"]), x * size.x, z * size.y, up))
			for view in StagingGround.VIEWS:
				g.view = view
				g._frame_view()
				var lens: Array = g.place.lens(view)
				var eye: Vector3 = lens[0]
				var aim: Vector3 = lens[1]
				var fov := float(lens[2])
				var mid := _in_picture(at + Vector3(0.0, top * 0.5, 0.0), eye, aim, fov, aspect)
				assert_true(mid.z > 0.0 and absf(mid.x) < 0.8 and absf(mid.y) < 0.8, "%s from %s: %s is in the picture (at %.2f, %.2f)" % [setting, view, id, mid.x, mid.y])
				var widest := 0.0
				var highest := -INF
				for corner in box:
					var p := _in_picture(corner, eye, aim, fov, aspect)
					widest = maxf(widest, absf(p.x))
					highest = maxf(highest, p.y)
				assert_true(widest <= 1.0, "%s from %s: the whole of %s is across the picture (%.2f)" % [setting, view, id, widest])
				var swung := 0.0
				for moment in range(LOOK_MOMENTS):
					g._clock = moment * LOOK_STEP
					g._place_lens()
					var cam: Transform3D = g._camera.transform
					for corner in box:
						swung = maxf(swung, absf(_in_picture(corner, cam.origin, cam.origin - cam.basis.z, g._camera.fov, aspect).x))
				assert_true(swung <= 1.0, "%s from %s: and through the whole of the lens's own look (%.2f)" % [setting, view, swung])
				if view != "foot":
					continue
				assert_eq(g._near.size(), 2, "%s: two of the crew by the lens at a person's height" % setting)
				assert_true(is_equal_approx(eye.y, StagingSet.STEP_M + StagingSet.EYE_M), "%s: the lens at a person's height on the work stand's deck" % setting)
				assert_true(fov >= StagingSet.FOOT_FOV.x - 0.01 and fov <= StagingSet.FOOT_FOV.y + 0.01, "%s: drawn in and let out within its limits (%.0f)" % [setting, fov])
				assert_true(highest <= 0.7, "%s: and its top is under the screen's own band (%.2f)" % [setting, highest])
				assert_true((lens[3] as Vector3).y == 0.0 and (lens[3] as Vector3).distance_to(Vector3(eye.x, 0.0, eye.z)) < 16.0, "%s: the two by the lens stand on the ground near it" % setting)
		g.free()


## Ryan, 15 December: "The airfield is intended to be for the players flyers to get their chance
## to shine, with runways and VTOL pads." Where a setting has several pads, each of the roster's
## flyers out of the shop stands on one while a Frame is left for the first site, and they fly in
## turn: one in the air at a time, each down again where it stood before the next goes.
func test_each_flyer_on_a_pad_flies_in_turn_and_comes_down_where_it_stood() -> void:
	var db := ContentDB.load_default()
	var flyers := _by_bulk(db, true)
	var walkers := _by_bulk(db, false)
	assert_true(flyers.size() >= 2 and not walkers.is_empty(), "content has two flyers and a Frame that goes on the ground")
	var frames := [_frame(db, walkers[0], 1), _frame(db, flyers[0], 2), _frame(db, flyers[flyers.size() - 1], 3)]
	var g := _ground(db, frames, {"setting": "airfield", "hour": "day", "bustle": "busy", "view": "air"})
	g.debug = true
	assert_true(g._pads.size() >= 2, "the air station has several pads")
	var on_pads: Array = []
	for p in g._pads:
		if int(p["holder"]) >= 0:
			on_pads.append(int(p["holder"]))
	assert_eq(on_pads.size(), 2, "both flyers stand on pads")
	for i in on_pads:
		assert_true((g._frames[i]["actor"] as FrameActor).flyer and str(g._frames[i]["job"]) == "flight", "a pad is a flyer's, between flights")
	assert_false((g._frames[int(g._sites[0]["holder"])]["actor"] as FrameActor).flyer, "and the Frame left for the first site stands on it")
	var flew: Array = []         # the flyers in the order they went up
	var up_together := 0
	var settled := true
	var turn := -1
	for tick in range(16000):
		g.tick(STEP)
		var now := int(g._flight.get("frame", -1))
		var phase := str(g._flight.get("phase", ""))
		if now != turn:   # the turn has passed on: whoever had it is down where it stood
			if turn >= 0 and flew.has(turn):
				var was: Dictionary = g._frames[turn]
				var a: FrameActor = was["actor"]
				settled = settled and not a.up and a.position.distance_to(_rest_of(was)) < 0.05 and absf(wrapf(a.yaw() - float(was["site"]["yaw"]), -PI, PI)) < 0.02
			turn = now
		if phase == "lift" and (flew.is_empty() or int(flew[-1]) != now):
			flew.append(now)
		var up := 0
		for i in on_pads:
			var f: Dictionary = g._frames[i]
			if (f["actor"] as FrameActor).visible and (f["actor"] as FrameActor).position.distance_to(_rest_of(f)) > 0.5:
				up += 1
		up_together = maxi(up_together, up)
		if flew.size() >= 3:
			break
	assert_true(flew.size() >= 3, "each goes up, and the first again (%d flights)" % flew.size())
	if flew.size() >= 3:
		assert_true(flew[0] != flew[1] and flew[0] == flew[2] and on_pads.has(flew[0]) and on_pads.has(flew[1]), "in turn")
	assert_eq(up_together, 1, "one off its pad at a time")
	assert_true(settled, "each down on its cradle as it stood before the next goes")
	g.free()


## Ryan, 15 December, of the parent's lean that CARE's other squadrons fly the game's own flyers
## where the roster has none: "Your airfield leans are good, cut the transports." A roster with no
## flyer still has an air station that flies: watched long enough, one of the squadron's goes out
## down the runway and one comes in along it, each again, never two on the runway at once, the
## crew and the wheels warned off whichever is low over it, and a pair passes over together.
func test_the_air_stations_squadron_takes_turns_on_the_runway() -> void:
	var db := ContentDB.load_default()
	var walkers := _by_bulk(db, false)
	assert_true(walkers.size() >= 2, "content has Frames that go on the ground")
	var g := _ground(db, [_frame(db, walkers[0], 1), _frame(db, walkers[walkers.size() - 1], 2)], {"setting": "airfield", "hour": "night", "bustle": "busy", "view": "mast"})
	g.debug = true
	var field := g.place as StagingAirfield
	assert_eq(field._squad.size(), 2, "two of the squadron use the runway")
	assert_eq((field._pair.get("actors", []) as Array).size(), 2, "and two more pass over together")
	for a in field._flyers():
		assert_true((a as FrameActor).flyer and (db.chassis[(a as FrameActor).chassis_id].get("traits", []) as Array).has("flyer"), "each a chassis of content's that flies")
	var high := [false, false]       # each seen well up since it was last down on the runway,
	var down := [false, false]       # and down on it since it was last well up
	var landings := 0
	var take_offs := 0
	var together := 0
	var warned := true
	var passes := 0
	var passing := false
	for tick in range(int(480.0 / STEP)):
		field.tick(STEP)
		var on := 0
		var low := 0
		for i in range(field._squad.size()):
			var a: FrameActor = field._squad[i]["actor"]
			if not a.visible:
				continue
			var p := a.position
			var runway := absf(p.z - StagingAirfield.RWY_Z) < StagingAirfield.RWY_W * 0.5 and p.x > StagingAirfield.RWY_X.x and p.x < StagingAirfield.SQUAD_AT.x + StagingAirfield.SQUAD.z
			if runway and p.y < 30.0:
				on += 1
			if p.y < 8.0:
				low += 1
			if runway and p.y < StagingAirfield.HOVER + 0.5:
				if high[i]:
					landings += 1
				high[i] = false
				down[i] = true
			elif p.y > 60.0:
				if down[i]:
					take_offs += 1
				down[i] = false
				high[i] = true
		together = maxi(together, on)
		warned = warned and field.footprints().size() == low + field._parked.size()
		var both := true
		for a in field._pair["actors"]:
			both = both and (a as FrameActor).visible and (a as FrameActor).position.y > 20.0
		if both and not passing:
			passes += 1
		passing = both
	assert_true(landings >= 2 and take_offs >= 2, "one comes in and one goes out, and each again (%d landings, %d take-offs)" % [landings, take_offs])
	assert_eq(together, 1, "never two on the runway at once")
	assert_true(warned, "each low over the ground is given as what it covers there")
	assert_true(passes >= 2, "and the pair passes over together, again and again (%d)" % passes)
	g.free()


## The phone's renderer lights a mesh by so many lamps of a kind, and a setting's ground is one
## mesh: past the limit a lamp lights nothing, so every setting stays inside it with two wrecks'
## torches and the first site's work light lit.
func test_a_setting_stands_no_more_lamps_than_the_renderer_lights() -> void:
	var limit := int(ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 8))
	var db := ContentDB.load_default()
	var frames := _frames(db, StagingGround.MAX_FRAMES, 2)
	for setting in StagingGround.SETTINGS:
		var g := _ground(db, frames, {"setting": setting, "hour": "night", "bustle": "busy", "view": "mast"})
		assert_true(_count(g, "SpotLight3D") <= limit, "%s: %d lamps with a beam, %d the most a mesh is lit by" % [setting, _count(g, "SpotLight3D"), limit])
		assert_true(_count(g, "OmniLight3D") <= limit, "%s: %d lights without one, %d the most" % [setting, _count(g, "OmniLight3D"), limit])
		assert_eq(_count(g, "SpotLight3D"), g._spots, "%s: every lamp with a beam is one the ground counted" % setting)
		g.free()
