extends TestCase

## The caches lying on the field (the bible's loot rows; Ryan, 7 November: "have all the loot on
## the field round 1"; 8 November: "place the loot, farther away it is means more likely to spawn a
## higher tier cache, and don't build any seam interaction yet"): seeded with the map short of the
## wall, the better kinds likelier the farther from the wall, claimed by a machine standing on one
## as the turn ends or as the battle is won, its contents its kind's and the battle tier's, banked
## by the campaign as the kills are, kept by a save, and read on a tap. Content-agnostic: the kinds
## and their numbers are the content's, every id read from it.

func _team() -> Array:
	var db := ContentDB.load_default()
	var out: Array = []
	for id in ["badger", "clydesdale", "kite"]:
		out.append(db.make_mech(id))
	return out


func _battle(seed_value: int = 3) -> Battle:
	var b := Battle.new(seed_value)
	b.setup(_team(), "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
	quiet_start(b)
	return b


## A hex a machine's move reaches, with nothing on it and room for a cache.
func _reachable(b: Battle, m: Unit) -> Vector2i:
	for h in b.destinations_for(m).keys():
		if b.field.cache_at(h).is_empty() and b.field.unit_at(h) == null:
			return h
	return Battlefield.NO_HEX


func test_the_caches_lie_on_the_field_from_the_start_short_of_the_wall() -> void:
	var db := ContentDB.load_default()
	var per := int(db.loot_rules["per_battle"])
	assert_true(per > 0 and db.loot_kinds().size() >= 2, "the content seeds caches of several kinds")
	var seen_kinds := {}
	var differs := false
	var first: Array = []
	for sd in [3, 4, 5, 6, 7, 8]:
		var b := Battle.new(sd)
		b.setup(_team(), "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
		var f := b.field
		var behind := int(db.loot_rules.get("behind_shell", 0))
		assert_true(f.caches.size() > 0 and f.caches.size() <= per + behind, "seed %d: the field holds its caches from the first turn (%d)" % [sd, f.caches.size()])
		var lo := int(db.loot_rules["rift_gap"])
		var hi := f.apron_row() - int(db.loot_rules["wall_gap"])
		for c in f.caches:
			var h: Vector2i = c["pos"]
			var row := Hex.axial_to_offset(h).y
			if f.map.shell_hexes().has(h):
				continue   # the one behind the rift's shell (test_shell.gd), the rest in the field's rows
			assert_true(row >= lo and row <= hi, "seed %d: a cache in the rows %d to %d, never that close to the wall (row %d)" % [sd, lo, hi, row])
			assert_true(f.map.has(h) and not f.map.is_structure(h), "on the field")
			assert_true(BattleMap.passable(int(f.map.terrain[h]), []), "on ground a walker can cross (Ryan, 2 December: any traversable hex)")
			assert_true(f.unit_at(h) == null, "on no unit")
			assert_false(db.loot_kind_of_tier(int(c["tier"])).is_empty(), "of one of the content's kinds")
			assert_false(c.has("flattened"), "the seam does nothing to a cache (8 November)")
			seen_kinds[int(c["tier"])] = true
			for o in f.caches:
				if o != c:
					assert_true(Hex.distance(o["pos"], h) > 1, "none beside another")
		var again := Battle.new(sd)
		again.setup(_team(), "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
		assert_eq(again.field.caches, f.caches, "seed %d: the same caches from the same seed" % sd)
		if first.is_empty():
			first = f.caches
		elif f.caches != first:
			differs = true
	assert_true(differs, "and other seeds lay others")
	assert_true(seen_kinds.size() >= 2, "more than one kind comes up")


## A cache's kind follows its depth (Ryan, 8 November): each kind's weight is read between its
## wall's-end and rift's-end values by the row, so a kind weighted nothing at the wall never lies in
## the nearest row, and over many battles the better kinds lie deeper.
## A cache carries its kind from its seeding (the battle screen audit's Structure 2: the engine
## rolled a kind and kept a tier, and the readers recovered the kind from the tier), and the kind
## rides with it in a save; a cache from before reads by its tier still.
func test_a_cache_carries_its_kind_and_a_save_keeps_it() -> void:
	var b := _battle(3)
	var db := ContentDB.load_default()
	assert_true(b.field.caches.size() > 0, "caches to read")
	for c in b.field.caches:
		assert_true(db.loot.has(str(c["kind"])), "seeded with its kind: %s" % str(c["kind"]))
		assert_eq(int(db.loot[str(c["kind"])]["tier"]), int(c["tier"]), "its tier its kind's")
		assert_eq(Battlefield.cache_kind(c), str(c["kind"]), "read as it was seeded")
	var b2 := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))   # through JSON, as a save goes
	for i in range(b.field.caches.size()):
		assert_eq(str(b2.field.caches[i]["kind"]), str(b.field.caches[i]["kind"]), "the kind rides with the save")
	var old := {"id": 9, "tier": 2, "pos": Vector2i.ZERO}
	assert_eq(Battlefield.cache_kind(old), db.loot_kind_of_tier(2), "a cache from before the kind rode with it reads by its tier")


## A cache may lie on any ground a walker can cross, a wade as much as the open (Ryan, 2 December:
## "it should be able to spawn on any traversible hex, not just open"), never on a wall hex.
func test_a_cache_fits_any_ground_a_walker_crosses_and_no_wall() -> void:
	var b := _battle(3)
	var f := b.field
	var h := Hex.offset_to_axial(f.map.width / 2, f.apron_row() - 4)
	for c in f.caches.duplicate():
		if Hex.distance(c["pos"], h) <= 1:
			f.caches.erase(c)
	if f.unit_at(h) != null:
		f.units.erase(f.unit_at(h))
	f.map.terrain[h] = BattleMap.Terrain.WATER
	assert_true(f._cache_fits(h), "a wade fits a cache: a walker can cross it")
	f.map.terrain[h] = BattleMap.Terrain.ROUGH
	assert_true(f._cache_fits(h), "rough ground fits")
	f.map.terrain[h] = BattleMap.Terrain.MOUNTAIN
	assert_false(f._cache_fits(h), "a wall hex fits none: no walker crosses it")
	f.map.terrain[h] = BattleMap.Terrain.PLAIN


func test_a_caches_kind_is_likelier_the_better_the_farther_from_the_wall() -> void:
	var db := ContentDB.load_default()
	var kinds := db.loot_kinds()
	var top := str(kinds[kinds.size() - 1])
	var low := str(kinds[0])
	assert_eq(float(db.loot[top]["weight"][0]), 0.0, "the content's top kind is weighted nothing at the wall's end")
	assert_true(float(db.loot[low]["weight"][0]) > float(db.loot[low]["weight"][1]), "and its lowest kind leans to the wall")
	var rows := {}   # tier -> [rows]
	var last := 0
	for sd in range(1, 25):
		var b := Battle.new(sd)
		b.setup(_team(), "marsh", Battle.DEFAULT_WIDTH, Battle.DEFAULT_HEIGHT)
		last = b.field.apron_row() - int(db.loot_rules["wall_gap"])
		for c in b.field.caches:
			var row := Hex.axial_to_offset(c["pos"]).y
			if int(c["tier"]) == int(db.loot[top]["tier"]):
				assert_true(row < last, "seed %d: the top kind never lies in the row nearest the wall" % sd)
			if not rows.has(int(c["tier"])):
				rows[int(c["tier"])] = []
			(rows[int(c["tier"])] as Array).append(row)
	assert_true(rows.has(int(db.loot[top]["tier"])) and rows.has(int(db.loot[low]["tier"])), "both kinds come up over 24 battles")
	var mean := func(xs: Array) -> float:
		var t := 0.0
		for x in xs:
			t += float(x)
		return t / maxf(1.0, float(xs.size()))
	assert_true(mean.call(rows[int(db.loot[top]["tier"])]) < mean.call(rows[int(db.loot[low]["tier"])]), "the top kind lies deeper (a lower row) than the lowest, on the whole")


## A battle won mid-turn (the boss's fall) banks the last turn's fetch (8 November): a machine
## standing on a cache as the boss dies claims it as it would at the turn's end.
func test_a_cache_under_a_machine_is_claimed_as_the_battle_is_won() -> void:
	var b := _battle()
	b.field.caches.clear()
	var m: Unit = b.mechs()[0]
	b.field.caches.append({"id": 7, "tier": 1, "pos": m.pos})
	b.field.units.erase(b.boss)   # the boss's fight won, as finish_skirmish leaves it
	assert_true(b._check_outcome(), "the battle is decided")
	assert_eq(b.outcome, Battle.Outcome.VICTORY, "won")
	assert_eq(b.loot.size(), 1, "the cache under the machine claimed with the win")
	assert_true(b.field.caches.is_empty(), "and off the field")


func test_a_machine_standing_on_a_cache_claims_it_as_the_turn_ends() -> void:
	var b := _battle()
	var db := ContentDB.load_default()
	b.field.caches.clear()
	var m: Unit = b.mechs()[0]
	var h := _reachable(b, m)
	assert_ne(h, Battlefield.NO_HEX, "a hex its move reaches")
	var kind := db.loot_kind_of_tier(1)
	b.field.caches.append({"id": 7, "tier": 1, "pos": h})
	assert_false(b.move_to(m, h).is_empty(), "the machine moves onto it")
	assert_false(b.field.cache_at(h).is_empty(), "the cache waits for the turn's end: an undo never shows what it holds")
	assert_true(b.loot.is_empty(), "nothing claimed yet")
	b.undo()
	assert_ne(m.pos, h, "an undo takes the move back")
	assert_false(b.field.cache_at(h).is_empty(), "and the cache is still there")
	b.move_to(m, h)
	var want := b.open_cache(b.field.cache_at(h))
	b.forced = []   # no hunter's catch in the way of the turn's end
	b.end_turn()
	assert_true(b.field.cache_at(h).is_empty(), "claimed as the turn ends: off the field")
	assert_eq(b.loot.size(), 1, "the battle holds what it held")
	var got: Dictionary = b.loot[0]
	assert_eq(str(got["kind"]), kind, "the kind it stood as")
	assert_eq(int(got["by"]), m.id, "claimed by the machine on it")
	var e: Dictionary = db.loot[kind]
	assert_true(int(got["salvage"]) >= int(e["salvage"][0]) and int(got["salvage"]) <= int(e["salvage"][1]), "its kind's salvage")
	var pool := db.loot_pool(b.tier + 1)
	assert_eq((got["components"] as Array).size(), int(e["components"]) if not pool.is_empty() else 0, "its kind's count of components")
	for cid in got["components"]:
		assert_true(pool.has(str(cid)), "of the battle's tier")
	assert_eq(got["salvage"], want["salvage"], "what it holds is drawn from the battle's seed and the cache, the same whenever it is opened")
	assert_eq(got["components"], want["components"], "the same components")
	assert_true(b.field.log.any(func(l) -> bool: return str(l).contains("claims a %s" % str(e["name"]))), "the log says who claimed what")
	b.field.caches.append({"id": 8, "tier": 1, "pos": Hex.offset_to_axial(0, 1)})
	b.forced = []
	b.end_turn()
	assert_eq(b.loot.size(), 1, "a cache nobody stands on stays where it lies")


## A cache may hold a module (economy_pass.md: the Relic's old blueprint chance a one-in-two module
## chance), of the battle's tier or the highest under it with one (ContentDB.module_pool).
func test_a_cache_may_hold_a_module() -> void:
	var b := _battle()
	var db := ContentDB.load_default()
	var mod_tier := 0
	for k in db.loot_kinds():
		if float(db.loot[k].get("module", 0.0)) > 0.0:
			mod_tier = int(db.loot[k]["tier"])
	assert_true(mod_tier > 0, "a kind holds a chance at a module")
	var pool := db.module_pool(b.tier + 1)
	assert_false(pool.is_empty(), "the tier has modules to find")
	var found := 0
	for id in range(1, 41):
		var got := b.open_cache({"id": id, "tier": mod_tier, "pos": Vector2i.ZERO})
		if not str(got["module"]).is_empty():
			found += 1
			assert_true(pool.has(str(got["module"])), "a module of the pool")
	assert_true(found > 0, "the chance comes up across caches")
	var low := b.open_cache({"id": 1, "tier": 1, "pos": Vector2i.ZERO})
	if float(db.loot[db.loot_kind_of_tier(1)].get("module", 0.0)) <= 0.0:
		assert_eq(str(low["module"]), "", "a kind with no chance holds none")


func test_the_campaign_banks_the_loot_as_it_banks_the_kills() -> void:
	var db := ContentDB.load_default()
	var c := Campaign.new(5)
	var uids: Array = []
	for m in c.ready_machines().slice(0, Campaign.SQUAD):
		uids.append(m.uid)
	var front := str(c.fronts()[0])
	var b := c.start_battle(front, uids)
	var pool := db.loot_pool(b.tier + 1)
	var cid := str(pool[0])
	var mid := str(db.module_pool(b.tier + 1)[0])
	b.loot = [{"kind": db.loot_kind_of_tier(1), "tier": 1, "salvage": 25, "components": [cid], "module": mid, "by": int(uids[0])}]
	var before := int(c.components.get(cid, 0))
	b.outcome = Battle.Outcome.VICTORY
	b.state = Battle.State.DONE
	var r := c.finish_battle()
	assert_eq(c.salvage, Campaign.START_SALVAGE + 25 + int(r["bonus"]), "its salvage banked beside the kills' (none killed here) and the win's bonus")
	assert_eq(int(r["loot_salvage"]), 25, "the report says how much was the loot's")
	assert_eq(int(c.components.get(cid, 0)), before + 1, "a component found is one copy in the stores")
	assert_eq(int(c.modules.get(mid, 0)), 1, "a module found is one in the stores")
	assert_eq((r["loot"] as Array).size(), 1, "and the report lists what was claimed")
	# A fall loses it, as it loses the kills'.
	var c2 := Campaign.new(5)
	var b2 := c2.start_battle(str(c2.fronts()[0]), uids)
	b2.loot = [{"kind": db.loot_kind_of_tier(1), "tier": 1, "salvage": 25, "components": [cid], "module": "", "by": int(uids[0])}]
	b2.field.gate_hp = 0
	b2.outcome = Battle.Outcome.GATE_FALLEN
	b2.state = Battle.State.DONE
	c2.finish_battle()
	assert_eq(c2.salvage, Campaign.START_SALVAGE, "a fallen city banks nothing")
	assert_eq(int(c2.components.get(cid, 0)), 0, "nor what was claimed")


func test_a_save_keeps_the_caches_and_what_was_claimed() -> void:
	var b := _battle()
	assert_false(b.field.caches.is_empty(), "caches on the field")
	b.loot = [{"kind": "x", "tier": 2, "salvage": 12, "components": ["a", "b"], "module": "c", "by": 3},
		{"kind": "y", "tier": 3, "salvage": 30, "components": [], "module": "", "by": 0, "from": "boss"}]
	var back := SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(b))))
	assert_eq(back.field.caches, b.field.caches, "the caches where they lie")
	assert_eq(back.loot, b.loot, "what was claimed, and the drops")


func test_the_content_refuses_a_bad_kind() -> void:
	var db := ContentDB.new()
	db.load_dir(ContentDB.DIR)
	assert_true(db.validate().filter(func(e) -> bool: return str(e).begins_with("loot")).is_empty(), "the content's kinds are sound")
	var ids: Array = db.loot_kinds()
	db.loot[ids[1]]["tier"] = int(db.loot[ids[0]]["tier"])
	db.loot[ids[0]]["salvage"] = [9, 3]
	db.loot[ids[0]]["module"] = 1.5
	db.loot_rules["drops"] = {"elite": "nothing", "minion": str(ids[0]), "boss": {"kind": str(ids[0]), "components": [3, 1], "module": 2.0}}
	db.loot[ids[0]]["fantasy"] = "shown by mistake"
	var errs := db.validate().filter(func(e) -> bool: return str(e).begins_with("loot"))
	assert_true(errs.any(func(e) -> bool: return str(e).contains("one kind a tier")), "two kinds of one tier")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("salvage is [lo, hi]")), "salvage the wrong way round")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("module is a chance")), "a chance past one")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("drop nothing is no kind")), "a drop that names no kind")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("not minion")), "a drop for neither an elite nor a boss")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("drop's components is [lo, hi]")), "a drop's range the wrong way round")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("drop's module is a chance")), "a drop's module chance past one")
	assert_true(errs.any(func(e) -> bool: return str(e).contains("belongs under design")), "internal text at the top")


func test_a_tap_on_a_cache_says_its_kind_and_likely_contents() -> void:
	var b := _battle()
	var db := ContentDB.load_default()
	var c := {"id": 5, "tier": 1, "pos": Vector2i.ZERO}
	var lines := BattleScreen.cache_lines(c)
	var said := "\n".join(lines.map(func(l) -> String: return str(l.get("text", ""))))
	var e: Dictionary = db.loot[db.loot_kind_of_tier(1)]
	assert_true(said.contains(str(e["name"]).to_upper()), "its kind")
	assert_true(said.contains(Templates.say("map.salvage", {"low": int(e["salvage"][0]), "high": int(e["salvage"][1])})), "its kind's salvage, a range, never the number")
	assert_false(said.contains("seam"), "nothing of the seam: it does nothing to a cache")
	var said_lines := 2 + (1 if int(e.get("components", 0)) > 0 else 0) + (1 if float(e.get("module", 0.0)) > 0.0 else 0) + (0 if str(e.get("codex", "")).is_empty() else 1)
	assert_eq(lines.size(), said_lines, "its name, its numbers and its codex, nothing of how it is claimed (Ryan, 1 December: \"remove\")")
	var top := 0
	for id in db.loot.keys():
		top = maxi(top, int(db.loot[id].get("tier", 0)))
	var up := BattleScreen.cache_lines({"id": 6, "tier": top, "pos": Vector2i.ZERO})
	var said_up := "\n".join(up.map(func(l) -> String: return str(l.get("text", ""))))
	assert_true(said_up.contains(str(db.loot[db.loot_kind_of_tier(top)]["name"]).to_upper()), "the top kind by its name")


# ---------------------------------------------------------------- a cache's picture

## Every kind in content has its model for solid ground and its flat token for the painting, and
## no picture is left under a kind content no longer names: the files are keyed by the kind's id
## (art/models/cache_<id>.glb, art/loot/<id>_map.png), so a renamed kind fails here until its
## files and its grid in tools/loot_tokens.py follow.
func test_every_kind_has_its_model_and_its_token_and_no_other_has() -> void:
	var db := ContentDB.load_default()
	for kind in db.loot_kinds():
		assert_true(Map3D.has_cache_model(str(kind)), "%s has a model" % kind)
		assert_true(Sprites.map_cache(str(kind)) != null, "%s has a token for flattened ground" % kind)
	for f in DirAccess.get_files_at("res://art/models"):
		if f.begins_with("cache_") and f.ends_with(".glb"):
			assert_true(db.loot.has(f.trim_prefix("cache_").trim_suffix(".glb")), "%s is a kind content names" % f)
	for f in DirAccess.get_files_at("res://art/loot"):
		if f.ends_with("_map.png"):
			assert_true(db.loot.has(f.trim_suffix("_map.png")), "%s is a kind content names" % f)
	assert_false(Map3D.has_cache_model(""), "no kind, no model")


func _cache_map(f: Battlefield) -> Map3D:
	var m := Map3D.new()
	m.field = f
	m.hex_px = 44.0
	m._ppu = m.hex_px / Map3D.HEX_WORLD
	m._sin = sin(deg_to_rad(Map3D.PITCH))
	m._cos = cos(deg_to_rad(Map3D.PITCH))
	return m


## On the 3D map a cache is a model on its hex while the ground is solid, sunk and gone where the
## painting has the hex, pressed flat under a machine standing on it, and freed once it is claimed.
func test_a_caches_model_stands_on_solid_ground_alone_and_goes_when_claimed() -> void:
	var b := _battle(11)
	var f := b.field
	assert_true(f.caches.size() >= 2, "caches to show")
	var m := _cache_map(f)
	var solid_ground := Vector2(-1.0e7, -1.0e7 + 1.0)   # the seam's painting stopped everywhere: every hex solid
	var painted := Vector2(1.0e7, 1.0e7 + 1.0)          # whole everywhere, as RIFTGATE_BLEED_DEBUG paints it
	var seam := Vector4(0.0, 0.0, 1.0e7, 1.0)           # the seam's circle past everything, so the stop alone decides
	m._sync_caches({}, [], solid_ground, seam, PackedVector3Array())
	for c in f.caches:
		assert_true(m.cache_shown(int(c["id"])), "cache %d stands on solid ground" % int(c["id"]))
		assert_true(is_equal_approx((m._caches[int(c["id"])] as Node3D).scale.y, Map3D.CACHE_FIT), "at its whole height")
	var first: Dictionary = f.caches[0]
	# A machine on its hex presses it flat, and one on its way there part of the way, never blinking
	# it out (Ryan, 25 November: "The caches and terrain elements flickering in and out of existence
	# when a frame moves through the hex is weird").
	var on := MapOrient.to_pixel(first["pos"], m.hex_px)
	m._sync_caches({}, [on], solid_ground, seam, PackedVector3Array())
	assert_false(m.cache_shown(int(first["id"])), "flat under a machine on its hex")
	assert_true(m.cache_shown(int(f.caches[1]["id"])), "the others stand")
	var near := on.lerp(MapOrient.to_pixel(first["pos"] + Hex.DIRECTIONS[0], m.hex_px), 0.7)
	m._sync_caches({}, [near], solid_ground, seam, PackedVector3Array())
	var part := (m._caches[int(first["id"])] as Node3D).scale.y
	assert_true(m.cache_shown(int(first["id"])) and part > 0.0 and part < Map3D.CACHE_FIT, "a machine on its way past presses it part of the way (%.2f)" % part)
	var asked := {}
	m._sync_caches(asked, [], solid_ground, seam, PackedVector3Array())
	for c in f.caches:
		assert_true(asked.has(c["pos"]), "a cache's hex hides its own dressing")
	m._sync_caches({}, [], painted, seam, PackedVector3Array())
	for c in f.caches:
		assert_false(m.cache_shown(int(c["id"])), "gone under the painting, where the map view draws its token")
	f.caches.remove_at(0)
	m._sync_caches({}, [], solid_ground, seam, PackedVector3Array())
	assert_false(m._caches.has(int(first["id"])), "a claimed cache's model is freed")
	assert_eq(m._caches.size(), f.caches.size(), "one model a cache left")
	m.free()


## A cache is dressed matt whatever maker's tiles it was built from, and a part named `core` is
## the one the map turns: built about its own centre, so it turns in place.
func test_a_caches_model_is_matt_and_its_core_turns_in_place() -> void:
	var db := ContentDB.load_default()
	var m := _cache_map(_battle(11).field)
	var cores := 0
	for kind in db.loot_kinds():
		var node := m._make_cache(str(kind))
		for child in node.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = child
			if mi.has_meta("is_trace") or mi.mesh == null:
				continue
			for i in range(mi.mesh.get_surface_count()):
				var mat := mi.get_surface_override_material(i) as StandardMaterial3D
				if mat != null:
					assert_true(mat.metallic == 0.0 and mat.roughness > 0.9, "%s's %s is matt" % [kind, mi.name])
		var core := node.find_child("core", true, false) as MeshInstance3D
		if core != null:
			cores += 1
			var box := core.mesh.get_aabb()
			assert_true(box.get_center().length() < 0.5, "%s's core is built about its own centre (off by %.2f)" % [kind, box.get_center().length()])
			assert_true(core.position.y > 5.0, "and hung clear of the ground")
		node.free()
	assert_true(cores >= 1, "one kind at least has a core to turn")
	m.free()
