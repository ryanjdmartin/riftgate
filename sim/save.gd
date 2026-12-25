class_name SaveGame
extends RefCounted

## One battle, whole, as plain data and back (built 30 September, for a phone that may be
## put down mid-fight), and since 6 October the run around it (`user://campaign.json`, the
## battle under way inside it) and the profile that outlives every run (`user://profile.json`): the map by its seed, every unit with its numbers, die, damage and
## live modifiers, the player's turn (who has moved and fought, the fights hunters forced), and the skirmish under
## way with its dice, foes, ranks and both random streams, so a resumed fight plays on
## exactly as it would have. Headless, like everything in sim/: the screens only decide
## when to call it.
##
## The file is JSON under user://. Every number comes back as a float from JSON, so the
## reader casts; a random stream's state is a 64-bit integer, which JSON cannot hold, so
## it travels as a string. Nothing here is shown to the player.

const PATH := "user://battle.json"
## The save's form. Raised whenever a save written before would be read wrong, or draw or run what is
## gone: a key or an id renamed, a rule whose state changed. A file of another version is no save
## (_read), so nothing here reads an older form. A run's version goes up with the battle's, which a run
## holds, and the Gauntlet's with the fight's; a key added whose default is right raises none.
const VERSION := 54


# ---------------------------------------------------------------- the file

## Whether a battle is saved that this build can open: another version's file is no save.
static func exists(path: String = PATH) -> bool:
	return not _read(path, VERSION).is_empty()


static func save(b: Battle, path: String = PATH) -> bool:
	return _write(to_dict(b), path)


## The saved battle, or null when there is none or it cannot be read.
static func load(path: String = PATH) -> Battle:
	var d := _read(path, VERSION)
	return from_dict(d) if not d.is_empty() else null


## A file's data, {} when there is none, it cannot be read or another version wrote it (`version` 0
## takes any).
static func _read(path: String, version: int = 0) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary and (version == 0 or int(parsed.get("version", 0)) == version) else {}


## Data written to a file whole or not at all: beside it first, then moved into its place, so an app
## closed as it writes leaves the last save standing (a disk that refuses the move is written to
## directly). The keys keep the order they stand in: orders are fought in the order they were given
## (Battle.orders), and sorted, "12" comes before "3".
static func _write(data: Dictionary, path: String) -> bool:
	var text := JSON.stringify(data, "", false)
	var beside := path + ".new"
	return (_store(text, beside) and DirAccess.rename_absolute(beside, path) == OK) or _store(text, path)


static func _store(text: String, path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


static func clear(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ---------------------------------------------------------------- the battle

static func to_dict(b: Battle) -> Dictionary:
	var forced: Array = []
	for f in b.forced:
		var hunters: Array = []
		for h in f["hunters"]:
			hunters.append(h.id)
		forced.append({"prey": f["prey"].id, "hunters": hunters})
	var moved: Array = []
	for uid in b.moved.keys():
		moved.append(int(uid))
	var played: Array = []
	for uid in b.played.keys():
		played.append(int(uid))
	return {
		"version": VERSION,
		"seed": b.seed_value,
		"faction": b.faction,
		"guest": b.guest,
		"foes_killed": b.foes_killed,
		"menace_killed": b.menace_killed, "menace_by": b.menace_by,
		"meter_bonus": b.meter_bonus,   # what the pack bonus's trial has added to the meter, 0 with none
		"pack_paid": _string_keys(b.pack_paid),   # what each standing pack's kills have paid of its rating (11 November)
		"tier": b.tier, "ramp": b.ramp,
		"thresholds": b.thresholds, "fractures": b.fractures, "rupture_turn": b.rupture_turn,
		"elites_spawned": b.elites_spawned, "field_menace": b.field_menace,
		"sponsorship": b.sponsorship,
		"loot": b.loot,   # the caches claimed (7 November) and the elites' and the boss's drops
		"action_hexes": _string_keys(b.action_hexes),
		"move_used": _string_keys(b.move_used),   # the move points each machine's waypoints have spent this action (22 November)
		"wrecks": _units(b.field.wrecks),   # where each fell, its hexes held for the battle (16 November)
		"state": b.state,
		"outcome": b.outcome,
		"spent": _string_keys(b.spent),
		"moved": moved,
		"played": played,   # the machines whose move has played with an order standing (16 November)
		"history": b.history,   # the turn's undo, in order: snapshots kept JSON's way already
		"planned": b.planned,   # and the moves not yet played on the map
		"forced": forced,
		"orders": _order_ids(b.orders),
		"boss_fight": b.boss_fight,
		"boss": b.boss.id if b.boss != null else -1,
		"skirmishes_fought": b.skirmishes_fought,
		"columns": b.columns,
		"map": {"w": b.map.width, "h": b.map.height, "seed": b.map.map_seed, "kind": b.map.kind},
		"field": _field_dict(b.field),
		"skirmish": _skirmish_dict(b.current, b.field) if b.current != null else null,
		"lineup": b.lineup, "escort": b.escort,
		"powers": b.powers,   # the commander's powers the squad brings to each fight, by id (3 December)
	}


## Attack orders as mech id -> target id, with string keys for JSON.
static func _order_ids(orders: Dictionary) -> Dictionary:
	var out := {}
	for k in orders.keys():
		out[str(k)] = (orders[k] as Unit).id
	return out


## A dictionary keyed by number (a unit's id, a rating) as JSON keeps it, its keys strings.
static func _string_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d.keys():
		out[str(k)] = d[k]
	return out


static func _units(list: Array) -> Array:
	var out: Array = []
	for u in list:
		out.append(_unit_dict(u))
	return out


static func from_dict(d: Dictionary) -> Battle:
	var b := Battle.new(int(d.get("seed", 1)))
	b.faction = str(d.get("faction", ""))
	b.guest = str(d.get("guest", ""))
	b.foes_killed = int(d.get("foes_killed", 0))
	b.menace_killed = int(d.get("menace_killed", 0))
	for fid in d.get("menace_by", {}).keys():
		b.menace_by[str(fid)] = int(d["menace_by"][fid])
	b.meter_bonus = int(d.get("meter_bonus", 0))
	for uid in d.get("pack_paid", {}).keys():
		b.pack_paid[int(str(uid))] = int(d["pack_paid"][uid])
	b.tier = int(d.get("tier", 0))
	b.ramp = int(d.get("ramp", 0))
	for t in d.get("thresholds", []):
		b.thresholds.append(int(t))
	b.fractures = int(d.get("fractures", 0))
	b.rupture_turn = int(d.get("rupture_turn", -1))
	b.elites_spawned = _strings(d.get("elites_spawned", []))
	b.field_menace = int(d.get("field_menace", 0))
	for ld in d.get("loot", []):
		if ld is Dictionary:
			b.loot.append(_loot_from(ld))
	var tally: Dictionary = d.get("sponsorship", {})
	for k in tally.keys():
		b.sponsorship[str(k)] = int(tally[k])
	var hexes: Dictionary = d.get("action_hexes", {})
	for uid in hexes.keys():
		b.action_hexes[int(str(uid))] = int(hexes[uid])
	b.state = int(d.get("state", Battle.State.PLAN))
	b.outcome = int(d.get("outcome", Battle.Outcome.NONE))
	var md: Dictionary = d.get("map", {})
	var w := int(md.get("w", Battle.DEFAULT_WIDTH))
	var h := int(md.get("h", Battle.DEFAULT_HEIGHT))
	var map_seed := int(md.get("seed", 0))
	b.map_kind = str(md.get("kind", ""))
	b.map = BattleMap.generate(w, h, map_seed, b.map_kind) if map_seed != 0 else BattleMap.flat(w, h)
	b.field = _field_from(d.get("field", {}), b.map)
	b.field.seed_value = b.seed_value   # a dealt layout's draw reads the battle's seed (section 6)
	for wd in d.get("wrecks", []):
		b.field.wrecks.append(_unit_from(wd))
	# What the map knows of each foe type, from the content as the setup gives it: a pack Rift
	# Pressure spawns after a resume is dressed by it, its ring, move and hunt (the mechanics
	# audit, 25 October: a resumed battle's spawns came out as plain pushers).
	b.field.foe_profiles = b.db.pack_profiles()
	for uid in d.get("spent", {}).keys():
		b.spent[int(str(uid))] = int(d["spent"][uid])
	for uid in d.get("moved", []):
		b.moved[int(uid)] = true
	for uid in d.get("move_used", {}).keys():
		b.move_used[int(str(uid))] = int(d["move_used"][uid])
	for uid in d.get("played", []):
		b.played[int(uid)] = true
	# The undo and the plan (25 October), as they were; the snapshots read a JSON round trip's
	# floats and string keys themselves (Battle._restore, Battle.plan_pieces).
	b.history = (d.get("history", []) as Array).duplicate(true)
	b.planned = (d.get("planned", []) as Array).duplicate(true)
	for fd in d.get("forced", []):
		var prey := b.field.unit_by_id(int(fd.get("prey", -1)))
		var hunters: Array = []
		for hid in fd.get("hunters", []):
			var hunter := b.field.unit_by_id(int(hid))
			if hunter != null:
				hunters.append(hunter)
		if prey != null and not hunters.is_empty():
			b.forced.append({"prey": prey, "hunters": hunters})
	for uid in d.get("orders", {}).keys():
		var target := b.field.unit_by_id(int(d["orders"][uid]))
		if target != null:
			b.orders[int(str(uid))] = target
	b.boss_fight = bool(d.get("boss_fight", false))
	var boss_id := int(d.get("boss", -1))
	b.boss = b.field.unit_by_id(boss_id) if boss_id >= 0 else null
	b.field.set_shell(b.is_sealed())   # the rift's shell stands while the seal does
	b.skirmishes_fought = int(d.get("skirmishes_fought", 0))
	b.columns = int(d.get("columns", Skirmish.DEFAULT_COLUMNS))
	var sd = d.get("skirmish", null)
	if sd is Dictionary:
		b.current = _skirmish_from(sd, b.field)
		b.current.foe_factory = b.db.foe_factory()
	b.lineup = _strings(d.get("lineup", []))
	var esc: Array = d.get("escort", [])
	b.escort = [str(esc[0]), int(esc[1])] if esc.size() >= 2 else []
	b.powers = _strings(d.get("powers", []))
	return b


# ---------------------------------------------------------------- the field

static func _field_dict(f: Battlefield) -> Dictionary:
	var units: Array = []
	for u in f.units:
		units.append(_unit_dict(u))
	var tears: Array = []
	for t in f.tears:
		tears.append([(t["pos"] as Vector2i).x, (t["pos"] as Vector2i).y, int(t.get("opened", 0))])
	var caches: Array = []   # the caches lying on the field (7 November)
	for c in f.caches:
		caches.append([int(c["id"]), int(c["tier"]), (c["pos"] as Vector2i).x, (c["pos"] as Vector2i).y, str(c["kind"])])
	return {
		"gate_hp": f.gate_hp, "gate_hp_max": f.gate_hp_max,
		"rift_pressure": f.rift_pressure, "rift_pressure_max": f.rift_pressure_max,
		"spawn_faction": f.spawn_faction, "ramp": f.ramp,
		# The tide's packs by rating, its hunting packs and where each list stands.
		"graded": _string_keys(f.graded), "graded_at": _string_keys(f._graded_at), "hunters": f.hunters, "hunter_index": f._hunter_index,
		"tear_row": f.tear_row, "tears": tears, "caches": caches, "peaks": f.peaks, "rift_spawns": f.rift_spawns, "tear_spawns": f.tear_spawns,
		"phase": f.phase, "log": f.log, "next_id": f._next_id,
		"units": units,
	}


## Compositions as the tide's lists hold them, read back from JSON (members as [id, count] pairs).
static func _compositions_from(list: Array) -> Array:
	var out: Array = []
	for c in list:
		if not (c is Dictionary):
			continue
		var members: Array = []
		for m in c.get("members", []):
			if m is Array and (m as Array).size() >= 2:
				members.append([str(m[0]), int(m[1])])
		var entry := {"id": str(c.get("id", "")), "size": str(c.get("size", "patrol")), "faction": str(c.get("faction", "")), "members": members}
		for key in ["squad", "layout", "lead", "hunts", "pace"]:   # the long wall brief's composition fields (3.7, section 6), the hunt (8 November) and a pack's own pace
			if c.has(key):
				entry[key] = c[key]
		out.append(entry)
	return out


static func _field_from(d: Dictionary, map: BattleMap) -> Battlefield:
	var f := Battlefield.new(map)
	f.gate_hp = int(d.get("gate_hp", f.gate_hp))
	f.gate_hp_max = int(d.get("gate_hp_max", f.gate_hp_max))
	f.rift_pressure = int(d.get("rift_pressure", 0))
	f.rift_pressure_max = int(d.get("rift_pressure_max", f.rift_pressure_max))
	f.spawn_faction = str(d.get("spawn_faction", f.spawn_faction))
	f.ramp = int(d.get("ramp", 0))
	var graded = d.get("graded", {})
	if graded is Dictionary:
		for r in (graded as Dictionary).keys():
			f.graded[int(str(r))] = _compositions_from(graded[r] if graded[r] is Array else [])
	var graded_at = d.get("graded_at", {})
	if graded_at is Dictionary:
		for r in (graded_at as Dictionary).keys():
			f._graded_at[int(str(r))] = int(graded_at[r])
	f.hunters = _compositions_from(d.get("hunters", []))
	f._hunter_index = int(d.get("hunter_index", 0))
	f.tear_row = int(d.get("tear_row", f.tear_row_start()))
	for t in d.get("tears", []):
		f.tears.append({"pos": Vector2i(int(t[0]), int(t[1])), "opened": int(t[2])})
	for c in d.get("caches", []):
		f.caches.append({"id": int(c[0]), "tier": int(c[1]), "pos": Vector2i(int(c[2]), int(c[3])), "kind": str(c[4])})
	f.peaks = int(d.get("peaks", 0))
	f.rift_spawns = int(d.get("rift_spawns", 0))
	f.tear_spawns = int(d.get("tear_spawns", 0))
	f.phase = int(d.get("phase", 0))
	for line in d.get("log", []):
		f.log.append(str(line))
	for ud in d.get("units", []):
		f.units.append(_unit_from(ud))
	f._next_id = int(d.get("next_id", 1))
	return f


# ---------------------------------------------------------------- units

static func _unit_dict(u: Unit) -> Dictionary:
	var faces = null
	if u.die != null:
		faces = []
		for face in u.die.faces:
			faces.append(_face_dict(face))
	var paint := {}
	for k in u.paint.keys():
		paint[str(k)] = (u.paint[k] as Color).to_html()
	var mods: Array = []
	for m in u.modifiers:
		mods.append(_modifier_dict(m))
	return {
		"id": u.id, "name": u.display_name, "side": u.side, "pos": _hex(u.pos),
		"hull": u.hull, "shield": u.shield, "base": u.base, "modifiers": mods,
		"traits": u.traits, "footprint": _hexes(u.footprint), "facing": u.facing,
		"faction": u.faction, "foe_id": u.foe_id, "strength": u.strength, "members": u.members, "composition": u.composition, "composition_size": u.composition_size, "behaviour": u.behaviour, "hunts": u.hunts, "prey": u.prey, "goal_col": u.goal_col, "squad": u.squad, "full_strength": u.full_strength, "layout": u.layout, "is_boss": u.is_boss, "sealed": u.sealed, "lineup": u.lineup, "boss_tier": u.boss_tier, "boss_step": u.boss_step, "attack_range": u.attack_range,
		"die": faces, "paint": paint, "passive": u.passive, "chassis_id": u.chassis_id,
		"hardpoints": u.hardpoints, "modules": u.modules, "branches": u.branches, "tier": u.tier,
	}


static func _unit_from(d: Dictionary) -> Unit:
	var u := Unit.new()
	_unit_into(u, d)
	return u


## A unit's dictionary written into `u`: a fresh unit on a load, the field's own on an undo
## (restore_skirmish), so every collection it fills is emptied first.
static func _unit_into(u: Unit, d: Dictionary) -> void:
	u.id = int(d.get("id", 0))
	u.display_name = str(d.get("name", ""))
	u.side = int(d.get("side", Unit.Side.PLAYER))
	u.pos = _hex_from(d.get("pos", [0, 0]))
	u.hull = int(d.get("hull", 100))
	u.shield = int(d.get("shield", 0))
	var base: Dictionary = d.get("base", {})
	u.base.clear()
	for k in base.keys():
		u.base[str(k)] = int(base[k])
	u.modifiers.clear()
	u.modifiers.append_array(_modifiers_from(d.get("modifiers", [])))
	u.traits.clear()
	for t in d.get("traits", []):
		u.traits.append(str(t))
	var fp: Array = d.get("footprint", [])
	if not fp.is_empty():
		u.footprint = _hexes_from(fp)
	u.facing = int(d.get("facing", 0))
	u.faction = str(d.get("faction", ""))
	u.foe_id = str(d.get("foe_id", ""))
	u.strength = int(d.get("strength", 0))
	u.members.clear()
	for m in d.get("members", []):   # a composition's members (30 October)
		if m is Array and (m as Array).size() >= 2:
			u.members.append([str(m[0]), int(m[1])])
	u.composition = str(d.get("composition", ""))
	u.composition_size = str(d.get("composition_size", ""))
	u.behaviour = str(d.get("behaviour", "push"))
	u.hunts = str(d.get("hunts", "nearest"))
	u.prey = int(d.get("prey", 0))
	u.goal_col = int(d.get("goal_col", -1))
	u.squad = int(d.get("squad", ContentDB.SQUAD_DEFAULT))
	u.full_strength = int(d.get("full_strength", 0))
	u.layout = []
	for cell in d.get("layout", []):
		u.layout.append(str(cell))
	u.attack_range = int(d.get("attack_range", 1))
	u.is_boss = bool(d.get("is_boss", false))
	u.sealed = bool(d.get("sealed", false))
	u.lineup = _strings(d.get("lineup", []))
	u.boss_tier = int(d.get("boss_tier", 0))
	u.boss_step = int(d.get("boss_step", 0))
	var faces = d.get("die", null)
	if faces is Array:
		var list: Array = []
		for fd in faces:
			list.append(_face_from(fd))
		u.die = Die.of(list)
	u.paint.clear()
	for k in d.get("paint", {}).keys():
		u.paint[str(k)] = Color.html(str(d["paint"][k]))
	var p = d.get("passive", {})
	u.passive = p if p is Dictionary else {}
	u.chassis_id = str(d.get("chassis_id", ""))
	u.hardpoints = int(d.get("hardpoints", 0))
	u.modules.clear()
	for mid in d.get("modules", []):   # the fitted modules' ids, for the codex (their effects are the modifiers above)
		u.modules.append(str(mid))
	u.branches.clear()
	for pick in d.get("branches", []):   # its branches' picks, the same
		u.branches.append(str(pick))
	u.tier = int(d.get("tier", 0))   # the machine's tier, the same (its lift is the modifiers above)


## A die entry with everything the die keeps beyond the content shape: its component (none for
## an empty hardpoint) and whether it is fixed.
static func _face_dict(f: Face) -> Dictionary:
	var d := f.to_dict()
	d["component"] = f.component
	d["fixed"] = f.fixed
	if not f.tags.is_empty():
		d["tags"] = f.tags
	return d


static func _face_from(d: Dictionary) -> Face:
	var f := Face.from_dict(d)
	f.component = str(d.get("component", ""))
	f.fixed = bool(d.get("fixed", false))
	for t in d.get("tags", []):
		f.tags.append(str(t))
	return f


static func _modifier_dict(m: Effects.Modifier) -> Dictionary:
	return {
		"id": m.id, "name": m.name, "description": m.description, "source": m.source,
		"component": m.component, "scope": m.scope, "expires_round": m.expires_round,
		"tags": m.tags, "effects": m.effects, "seq": m.seq, "stacks": m.stacks, "decay": m.decay,
	}


static func _modifier_from(d: Dictionary) -> Effects.Modifier:
	var m := Effects.Modifier.new()
	m.id = str(d.get("id", ""))
	m.name = str(d.get("name", ""))
	m.description = str(d.get("description", ""))
	m.source = str(d.get("source", ""))
	m.component = str(d.get("component", ""))
	m.scope = int(d.get("scope", Effects.LOADOUT))
	m.expires_round = int(d.get("expires_round", -1))
	for t in d.get("tags", []):
		m.tags.append(str(t))
	m.effects = d.get("effects", [])
	m.seq = int(d.get("seq", 0))
	m.stacks = int(d.get("stacks", 1))
	m.decay = int(d.get("decay", Effects.DECAY_NONE))
	# Grant order decides override ties; the counter carries on past the loaded ones.
	Effects._seq = maxi(Effects._seq, m.seq)
	return m


## A unit's or a foe's modifiers as saved.
static func _modifiers_from(list: Array) -> Array:
	var out: Array = []
	for md in list:
		out.append(_modifier_from(md))
	return out


# ---------------------------------------------------------------- the skirmish

static func _skirmish_dict(sk: Skirmish, field: Battlefield) -> Dictionary:
	var mechs: Array = []
	for ms in sk.mechs:
		mechs.append({"unit": ms.unit.id, "heat": ms.heat, "heat_max": ms.heat_max, "face_index": ms.face_index,
			"assigned": ms.assigned, "free_rerolls": ms.free_rerolls, "ammo": ms.ammo, "ammo_max": ms.ammo_max,
			"hot_entry": ms.hot_entry, "spends": ms.spends, "rebooting": ms.rebooting, "ray_from": ms.ray_from, "shield_broken": ms.shield_broken, "overheated": ms.overheated,
			"killed_round": ms.killed_round, "offhand": ms.offhand, "last_entry": ms.die.faces.find(ms.last_used) if ms.last_used != null else -1, "last_shape": ms.last_shape,
			"held_entry": ms.held_entry})
	var packs: Array = []
	for sq in sk.packs:
		packs.append(sq.id)
	# Every foe on the field once, by index; the ranks, the twins and the picks point at them.
	var foes: Array[Foe] = []
	for f in sk.field_foes():
		foes.append(f)
	var foe_dicts: Array = []
	var ally_picks: Array = []   # each foe's pick among its own (Ryan, 26 November), by its place in the list
	for f in foes:
		foe_dicts.append(_foe_dict(f, sk))
		ally_picks.append(foes.find(f.ally_pick) if f.ally_pick != null else -1)
	var front: Array = []
	var back: Array = []
	for col in range(sk.columns):
		front.append(foes.find(sk.front[col]) if sk.front[col] != null else -1)
		back.append(foes.find(sk.back[col]) if sk.back[col] != null else -1)
	var paired: Array = []   # the twin slots (the Gel's halves): each slot and its right-hand half
	for at in sk.twins.keys():
		paired.append([at.x, at.y, foes.find(sk.twins[at])])
	var held: Array = []   # the corpses holding their slots till their parts regrow (7 November)
	for slot in sk.corpses.keys():
		held.append({"rank": slot.x, "column": slot.y, "foe": _foe_dict(sk.corpses[slot], sk)})
	var lit: Array = []   # the Giant Sloth's lights over the slots, till they burst as the round ends (30 November)
	for rec in sk.lights:
		var slots: Array = []
		for s in rec["slots"]:
			slots.append([s.x, s.y])
		lit.append({"mech": rec["mech"], "slots": slots, "face": (rec["face"] as Dictionary).duplicate(true), "component": rec["component"], "fixed": rec["fixed"],
			"tags": (rec["tags"] as Array).duplicate(), "fired": (rec.get("fired", []) as Array).duplicate(true),
			"base_times": float(rec.get("base_times", 1.0))})   # the Commit double it fired with (the Cassowary's)
	return {
		"rng": str(sk.rng.state), "columns": sk.columns, "terrain": sk.terrain, "ground": sk.ground,
		"round": sk.round, "rerolls_left": sk.rerolls_left, "banked": sk.banked, "state": sk.state, "outcome": sk.outcome,
		"log": sk.log, "mechs": mechs, "packs": packs, "foes": foe_dicts, "ally_picks": ally_picks, "front": front, "back": back,
		"layout": sk.layout, "twins": paired, "corpses": held,
		"lights": lit,
		"kills": _typed_tallies(sk.kills),
		"roll_marks": sk.roll_marks, "history": sk.history,   # the trail's bars and the undo's snapshots (2 November)
		"team_kills": sk.team_kills,
		"powers": sk.powers,   # the commander's powers, each its record and its cooldown (3 December)
		"flipped": sk.flipped_columns,   # the columns a rank flip traded this turn, to trade back as it ends (Feint, 4 December)
		# The fight's own counts: its share of the Sponsorship measures, this round's rerolls lost to a
		# drain and the next's owed to one, and where the turn's records stand. The runner's
		# (reach_tally, taken_by_rank, mine_tally) are left out: it never saves nor undoes.
		"tallies": {"seq": sk._seq, "reroll_debt": sk.reroll_debt, "drained": sk.drained, "sponsorship": sk.sponsorship},
	}


static func _skirmish_from(d: Dictionary, field: Battlefield) -> Skirmish:
	return _skirmish_build(d, func(uid: int) -> Unit: return field.unit_by_id(uid))


## A fight and its units in one dictionary, the units by place (the machines first and the packs
## after, never by id: a test's machines may share one) under `units`, each machine's `unit` its
## index there; the undo's own stack left out. The clone's and the snapshot's shared source; its
## arrays are the fight's own until duplicated.
static func _fight_dict(sk: Skirmish) -> Dictionary:
	var d := _skirmish_dict(sk, null)
	d.erase("history")
	var units: Array = []
	for i in range(sk.mechs.size()):
		units.append(_unit_dict(sk.mechs[i].unit))
		d["mechs"][i]["unit"] = i
	var packs: Array = []
	for sq in sk.packs:
		units.append(_unit_dict(sq))
		packs.append(units.size() - 1)
	d["packs"] = packs
	d["units"] = units
	return d


## A deep copy of a skirmish and its machines through the save's own round trip (the planner's
## rollouts, the stock pass's second chunk, 22 October): every unit and live modifier, the dice,
## the foes and their intents (their Mines among their statuses), the ranks, the twins and the random stream's state,
## so the copy plays on exactly as the original would. What the save leaves to the battle (the
## summoning factory) is carried across; the log and the undo are not.
static func clone_skirmish(sk: Skirmish) -> Skirmish:
	var d := _fight_dict(sk)
	d["log"] = []
	var units: Array[Unit] = []
	for ud in d["units"]:
		units.append(_unit_from(ud))
	var c := _skirmish_build(d, func(at: int) -> Unit: return units[at] if at >= 0 and at < units.size() else null)
	c.foe_factory = sk.foe_factory
	return c


## The fight as it stands, for the undo (Skirmish.history, 2 November): the fight's dictionary
## with every unit's numbers inside, deep-copied, so the fight's own arrays (the log, a foe's
## statuses, a foe's moves) move on without it. Its tallies ride in it, so an undone spend counts
## for nothing.
static func snapshot_skirmish(sk: Skirmish) -> Dictionary:
	return _fight_dict(sk).duplicate(true)


## The fight put back as a snapshot had it, in place: the machines' units are the field's own,
## their numbers written back; the machines, the foes, the ranks, the queue, the
## stream and the log as they were; the packs' units, the callables and the undo stack stand.
## The last blow and acts, the screen's, are cleared: they were the spend's.
static func restore_skirmish(sk: Skirmish, d: Dictionary) -> void:
	var units: Array[Unit] = []
	for ms in sk.mechs:
		units.append(ms.unit)
	var dicts: Array = d.get("units", [])
	for i in range(mini(units.size(), dicts.size())):
		_unit_into(units[i], dicts[i])
	units.append_array(sk.packs)
	_skirmish_into(sk, d, func(at: int) -> Unit: return units[at] if at >= 0 and at < units.size() else null)
	sk.last_roll.clear()
	sk.last_acts.clear()


## A skirmish from its dictionary, its units found by id through `lookup` (the battlefield's on
## a resume, a copy's own on a clone).
static func _skirmish_build(d: Dictionary, lookup: Callable) -> Skirmish:
	var sk := Skirmish.new(0, int(d.get("columns", Skirmish.DEFAULT_COLUMNS)))
	_skirmish_into(sk, d, lookup)
	return sk


## A skirmish's dictionary written into `sk`: a fresh one on a load or a clone, the fight itself
## on an undo (restore_skirmish), so every collection it fills is emptied first. The undo stack
## is read only where the dictionary carries one (a save's): a snapshot carries none, and the
## undo keeps the stack it pops from.
static func _skirmish_into(sk: Skirmish, d: Dictionary, lookup: Callable) -> void:
	sk.rng.state = str(d.get("rng", "0")).to_int()
	sk.terrain = int(d.get("terrain", BattleMap.Terrain.PLAIN))
	sk.ground = str(d.get("ground", BattleMap.TERRAIN_NAMES.get(sk.terrain, "plain")))
	sk.round = int(d.get("round", 0))
	sk.rerolls_left = int(d.get("rerolls_left", 0))
	sk.banked = int(d.get("banked", 0))   # the rerolls Maverick's Playbook carries to the next round (30 October)
	sk.layout = []
	for cell in d.get("layout", []):
		sk.layout.append(str(cell))
	sk.state = int(d.get("state", Skirmish.State.SETUP))
	sk.outcome = int(d.get("outcome", Skirmish.Outcome.NONE))
	sk.log.clear()
	for line in d.get("log", []):
		sk.log.append(str(line))
	sk.mechs.clear()
	for md in d.get("mechs", []):
		var u: Unit = lookup.call(int(md.get("unit", 0)))
		if u == null:
			continue
		var ms := sk.add_mech(u)
		ms.heat = int(md.get("heat", 0))
		ms.heat_max = int(md.get("heat_max", ms.heat_max))
		ms.face_index = int(md.get("face_index", -1))
		ms.assigned = bool(md.get("assigned", false))
		ms.free_rerolls = int(md.get("free_rerolls", 0))
		ms.ammo_max = int(md.get("ammo_max", ms.ammo_max))
		ms.ammo = int(md.get("ammo", ms.ammo))
		ms.hot_entry = int(md.get("hot_entry", -1))   # the overheat's culprit
		# The reboot's states.
		ms.spends = int(md.get("spends", 0))
		ms.rebooting = bool(md.get("rebooting", false))
		ms.ray_from = int(md.get("ray_from", -1))   # the entry it showed before its reboot piece came up (the Whip Scorpion's Death Ray)
		ms.shield_broken = bool(md.get("shield_broken", false))
		ms.overheated = bool(md.get("overheated", false))
		ms.killed_round = bool(md.get("killed_round", false))   # an attack of its own killed this round: its passive's flare as the round ends (16 November)
		ms.offhand = int(md.get("offhand", -1))   # the offhand's form by its place in the cycle (the Macaque's, 19 November); its chip rides the unit's modifiers
		var last := int(md.get("last_entry", -1))   # the entry it used last this skirmish (the Cottonmouth's Spitter I), by its place on the die
		ms.last_used = ms.die.faces[last] if last >= 0 and last < ms.die.faces.size() else null
		ms.last_shape = int(md.get("last_shape", 0))    # that use's shape (its Stalker I)
		ms.held_entry = int(md.get("held_entry", -1))   # the entry a commander's lock keeps into the next round (Lock In, 4 December)
	sk.packs.clear()
	for pid in d.get("packs", []):
		var sq: Unit = lookup.call(int(pid))
		if sq != null:
			sk.packs.append(sq)
	sk.twins.clear()
	sk.corpses.clear()
	for cd in d.get("corpses", []):
		if cd is Dictionary and (cd as Dictionary).has("foe"):
			sk.corpses[Vector2i(int(cd.get("rank", 0)), int(cd.get("column", 0)))] = _foe_from(cd["foe"], sk)
	var foes: Array[Foe] = []
	for fd in d.get("foes", []):
		foes.append(_foe_from(fd, sk))
	var front: Array = d.get("front", [])
	var back: Array = d.get("back", [])
	for col in range(sk.columns):
		var fi := int(front[col]) if col < front.size() else -1
		var bi := int(back[col]) if col < back.size() else -1
		sk.front[col] = foes[fi] if fi >= 0 and fi < foes.size() else null
		sk.back[col] = foes[bi] if bi >= 0 and bi < foes.size() else null
	for tw in d.get("twins", []):
		var ti := int(tw[2])
		if ti >= 0 and ti < foes.size():
			sk.twins[Vector2i(int(tw[0]), int(tw[1]))] = foes[ti]
	sk.lights.clear()
	for ld in d.get("lights", []):
		if not (ld is Dictionary):
			continue
		var slots: Array[Vector2i] = []
		for s in ld.get("slots", []):
			slots.append(Vector2i(int(s[0]), int(s[1])))
		sk.lights.append({"mech": int(ld.get("mech", -1)), "slots": slots, "face": (ld.get("face", {}) as Dictionary).duplicate(true),
			"component": str(ld.get("component", "")), "fixed": bool(ld.get("fixed", false)), "tags": (ld.get("tags", []) as Array).duplicate(),
			"fired": (ld.get("fired", []) as Array).duplicate(true),   # its machine as the salvo fired (Skirmish._as_fired)
			"base_times": float(ld.get("base_times", 1.0))})
	sk.kills = _typed_tallies_from(d.get("kills", {}))
	sk.roll_marks.clear()
	for m in d.get("roll_marks", []):
		sk.roll_marks.append(int(m))
	if d.has("history"):
		sk.history.clear()
		for h in d["history"]:
			if h is Dictionary:
				sk.history.append(h)
	sk.team_kills = int(d.get("team_kills", 0))   # the foes the team has killed this fight (30 October)
	var t: Dictionary = d.get("tallies", {})
	sk._seq = int(t.get("seq", 0))
	sk.reroll_debt = int(t.get("reroll_debt", 0))
	sk.drained = int(t.get("drained", 0))   # this round's loss to a drain, for the REROLL button's note
	var share: Dictionary = t.get("sponsorship", {})
	for k in share.keys():
		sk.sponsorship[str(k)] = int(share[k])
	# The commander's powers (3 December): each its record as the fight holds it, its numbers
	# whole (JSON gives floats), the fight's own copy so a snapshot is never written through.
	sk.powers = []
	for pd in d.get("powers", []):
		if pd is Dictionary:
			sk.powers.append({"id": str(pd.get("id", "")), "name": str(pd.get("name", "")), "effect": str(pd.get("effect", "")),
				"value": int(pd.get("value", 0)), "cooldown": int(pd.get("cooldown", 0)), "ready": int(pd.get("ready", 0))})
	sk.flipped_columns = []   # the columns a rank flip traded this turn (Feint, 4 December), whole numbers as JSON gives floats
	for col in d.get("flipped", []):
		sk.flipped_columns.append(int(col))
	# Each foe's pick among its own (Ryan, 26 November: "Intents pick their target at round start"),
	# by its place in the list, and the stuns its cleanses free.
	var picks: Array = d.get("ally_picks", [])
	for i in range(foes.size()):
		var pi := int(picks[i]) if i < picks.size() else -1
		foes[i].ally_pick = foes[pi] if pi >= 0 and pi < foes.size() else null
	sk._refresh_freed()


## A tally by pack and type (pack id -> {content id: count}), with string keys for JSON.
static func _typed_tallies(t: Dictionary) -> Dictionary:
	var out := {}
	for pid in t.keys():
		var inner := {}
		for cid in (t[pid] as Dictionary).keys():
			inner[str(cid)] = int(t[pid][cid])
		out[str(pid)] = inner
	return out


static func _typed_tallies_from(d: Dictionary) -> Dictionary:
	var out := {}
	for pid in d.keys():
		var inner := {}
		for cid in (d[pid] as Dictionary).keys():
			inner[str(cid)] = int(d[pid][cid])
		out[int(str(pid))] = inner
	return out


static func _foe_dict(f: Foe, sk: Skirmish) -> Dictionary:
	var mods: Array = []
	for m in f.modifiers:
		mods.append(_modifier_dict(m))
	var target := -1
	if f.target != null:
		target = sk.mechs.find(f.target)
	return {
		"name": f.display_name, "content_id": f.content_id, "hp": f.hp, "hp_max": f.hp_max, "attack": f.attack,
		"prefers_back": f.prefers_back, "pack_id": f.pack_id, "size": f.size, "armour": f.armour, "last_special": f.last_special, "kin": f.kin,
		"resist": f.resist,
		"actions": f.actions, "rank": f.rank, "column": f.column, "target": target,
		"action": f.actions.find(f.action), "modifiers": mods,
		"boss": f.boss, "hero": f.hero, "elite": f.elite, "commands": f.commands, "escorts": f.escorts, "on_death": f.on_death, "stays_down": f.stays_down, "joined": f.joined, "fresh": f.fresh,
		"pending": f.actions.find(f.pending) if not f.pending.is_empty() else -1, "charge": f.charge,
		"part_ids": f.part_ids, "guard": f.guard, "regrow_parts": f.regrow_parts, "regrow_due": f.regrow_due,
		"next_move": f.next_move, "committed": f.committed, "grudge": f.grudge, "spent_once": f.spent_once, "swallow_mark": f.swallow_mark,
		"rage": f.rage, "golden_mark": f.golden_mark, "drains": f.drains, "strikes_when_buffed": f.strikes_when_buffed, "immune": f.immune,
	}


static func _foe_from(d: Dictionary, sk: Skirmish) -> Foe:
	var f := Foe.new()
	f.display_name = str(d.get("name", "foe"))
	f.content_id = str(d.get("content_id", ""))
	f.hp = int(d.get("hp", 30))
	f.hp_max = int(d.get("hp_max", f.hp))
	f.attack = int(d.get("attack", 10))
	f.prefers_back = bool(d.get("prefers_back", false))
	f.pack_id = int(d.get("pack_id", 0))
	f.size = int(d.get("size", 1))
	f.armour = int(d.get("armour", 0))
	f.resist = int(d.get("resist", -1))   # its stun resist (2 November), -1 the default by size
	f.last_special = str(d.get("last_special", ""))
	f.kin = int(d.get("kin", 0))
	f.boss = bool(d.get("boss", false))
	f.hero = bool(d.get("hero", false))
	f.elite = bool(d.get("elite", false))   # a mini-boss (3 November)
	f.commands = bool(d.get("commands", false))
	f.escorts = bool(d.get("escorts", false))
	var od = d.get("on_death", {})
	if od is Dictionary and od.has("summon"):
		f.on_death = {"summon": str(od["summon"]), "count": maxi(1, int(od.get("count", 1)))}
		if bool(od.get("pair", false)):
			f.on_death["pair"] = true   # the halves stand as a pair in its slot (26 October)
	if od is Dictionary and od.get("blow", null) is Dictionary:
		f.on_death["blow"] = Foe.death_blow_from(od["blow"])   # a last act (15 October), with what it does also
	elif od is Dictionary and od.get("act", null) is Dictionary:
		f.on_death["act"] = Foe.fall_act_from(od["act"])   # a fall that is one special (16 November)
	f.stays_down = bool(d.get("stays_down", false))
	f.joined = bool(d.get("joined", false))
	f.fresh = bool(d.get("fresh", false))
	f.actions = []
	for a in d.get("actions", []):
		var act: Dictionary = a.duplicate()
		for key in ["strikes", "weight", "swarm", "value", "count", "countdown"]:
			if act.has(key):
				act[key] = int(act[key])
		for list in ["before", "also"]:
			if not (act.get(list, null) is Array):
				continue
			# What the move does also (16 November) and what its blow does before it lands (18
			# November): each step's numbers whole again.
			var steps: Array = []
			for st in act[list]:
				if st is Dictionary:
					var step: Dictionary = (st as Dictionary).duplicate()
					for key in ["value", "count", "rounds"]:
						if step.has(key):
							step[key] = int(step[key])
					steps.append(step)
			act[list] = steps
		f.actions.append(act)
	if f.actions.is_empty():
		f.actions = [Foe.basic_action()]
	f.rank = int(d.get("rank", -1))
	f.column = int(d.get("column", -1))
	var ti := int(d.get("target", -1))
	f.target = sk.mechs[ti] if ti >= 0 and ti < sk.mechs.size() else null
	var ai := int(d.get("action", -1))
	f.action = f.actions[ai] if ai >= 0 and ai < f.actions.size() else f.actions[0]
	f.part_ids = Array(d.get("part_ids", [])).map(func(x): return str(x))   # a boss in parts (15 October)
	f.guard = str(d.get("guard", ""))
	f.regrow_parts = int(d.get("regrow_parts", 0))
	f.regrow_due = Array(d.get("regrow_due", [])).map(func(x): return [str(x[0]), int(x[1])])
	f.next_move = str(d.get("next_move", ""))   # a follow-up it announces next round (30 October)
	f.committed = bool(d.get("committed", false))   # its action the announced follow-up, which no Disrupt turns (2 November)
	f.grudge = int(d.get("grudge", 0))   # the team's kills its grudge reads (30 October)
	f.spent_once = Array(d.get("spent_once", [])).map(func(x): return str(x))   # its moves used once a fight (30 October)
	f.swallow_mark = int(d.get("swallow_mark", -1))   # its HP as it swallowed, -1 holding none (31 October)
	f.rage = int(d.get("rage", 0))   # what the team's safe spends add to its blows while it stands (3 November; its own from the start since 8 November)
	f.golden_mark = int(d.get("golden_mark", -1))   # its HP as it went gold, -1 while calm (4 November)
	f.drains = bool(d.get("drains", false))   # its blows regrow what they take from a hull, its own Ability (16 November)
	f.strikes_when_buffed = bool(d.get("strikes_when_buffed", false))   # it strikes only with a buff on it or coming, its own Ability (20 November)
	var im = d.get("immune", null)   # what never lands on it, its own Ability (17 November)
	if im is Dictionary:
		for k in (im as Dictionary).keys():
			f.immune[str(k)] = true if im[k] is bool else str(im[k])
	var pi := int(d.get("pending", -1))   # the move its Countdown counts toward (29 November)
	if pi >= 0 and pi < f.actions.size():
		f.pending = f.actions[pi]
		f.charge = int(d.get("charge", 0))
	f.modifiers.append_array(_modifiers_from(d.get("modifiers", [])))
	return f


# ---------------------------------------------------------------- hexes

static func _hex(h: Vector2i) -> Array:
	return [h.x, h.y]


static func _hex_from(a) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1])) if a is Array and a.size() >= 2 else Vector2i.ZERO


static func _hexes(list) -> Array:
	var out: Array = []
	for h in list:
		out.append(_hex(h))
	return out


static func _hexes_from(list) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for a in list:
		out.append(_hex_from(a))
	return out


# ---------------------------------------------------------------- the run

const RUN_PATH := "user://campaign.json"
const RUN_VERSION := 47   # raised with the battle's (VERSION), and for the run's own form


## Whether a run is saved that this build can open.
static func campaign_exists(path: String = RUN_PATH) -> bool:
	return not _read(path, RUN_VERSION).is_empty()


static func save_campaign(c: Campaign, path: String = RUN_PATH) -> bool:
	return _write(campaign_to_dict(c), path)


## The saved run, or null when there is none or it cannot be read.
static func load_campaign(path: String = RUN_PATH) -> Campaign:
	var d := _read(path, RUN_VERSION)
	return campaign_from_dict(d) if not d.is_empty() else null


static func campaign_to_dict(c: Campaign) -> Dictionary:
	var cities: Array = []
	for city in c.cities.values():
		cities.append({"id": city.id, "capital": city.capital, "gate": city.gate, "gate_max": city.gate_max,
			"fallen": city.fallen, "quiet": city.quiet, "rift": city.rift})
	var roster: Array = []
	for m in c.roster:
		roster.append({"uid": m.uid, "chassis": m.chassis, "loadout": m.loadout, "modules": m.modules, "shop": m.shop, "tier": m.tier, "branches": m.branches})
	return {
		"version": RUN_VERSION,
		"seed": c.seed_value,
		"rng": str(c.rng.state),
		"state": c.state, "won": c.won, "turn": c.turn, "convergence": c.convergence,
		"cities": cities, "roster": roster, "next_uid": c._next_uid,
		"components": c.components, "modules": c.modules, "salvage": c.salvage, "shelf": c.shelf, "ledger": c.ledger,
		"rewards": c.rewards, "bosses_beaten": c.bosses_beaten, "bosses_ended": c.bosses_ended, "finals_won": c.finals_won, "party": c.party,
		"anathema": c.anathema,
		"battle": to_dict(c.battle) if c.battle != null else null,
		"battle_city": c.battle_city, "squad": c.squad,
		"history": c.history,
		"sponsorship": c.sponsorship,
		"powers": c.powers,
	}


static func campaign_from_dict(d: Dictionary) -> Campaign:
	var c := Campaign.new(int(d.get("seed", 1)))
	c.rng.state = str(d.get("rng", "0")).to_int()
	c.state = int(d.get("state", Campaign.PICK))
	c.won = bool(d.get("won", false))
	c.turn = int(d.get("turn", 0))
	c.convergence = int(d.get("convergence", 0))
	c.cities.clear()
	for cd in d.get("cities", []):
		var city := Campaign.City.new()
		city.id = str(cd.get("id", ""))
		city.capital = bool(cd.get("capital", false))
		city.gate = int(cd.get("gate", 0))
		city.gate_max = int(cd.get("gate_max", 0))
		city.fallen = bool(cd.get("fallen", false))
		city.quiet = int(cd.get("quiet", 0))
		var rift: Dictionary = cd.get("rift", {})
		city.rift = {} if rift.is_empty() else {"faction": str(rift.get("faction", "")), "guest": str(rift.get("guest", "")), "final": bool(rift.get("final", false)), "tier": int(rift.get("tier", 0)),
			"seed": int(rift.get("seed", 0)), "boss": str(rift.get("boss", "")), "offer": _choices(rift.get("offer", []))}
		c.cities[city.id] = city
	c.roster.clear()
	for md in d.get("roster", []):
		var m := Campaign.Machine.new()
		m.uid = int(md.get("uid", 0))
		m.chassis = str(md.get("chassis", ""))
		for cid in md.get("loadout", []):
			m.loadout.append(str(cid))
		for mid in md.get("modules", []):
			m.modules.append(str(mid))
		m.shop = int(md.get("shop", 0))
		m.tier = int(md.get("tier", 0))
		for pick in md.get("branches", []):
			m.branches.append(str(pick))
		c.roster.append(m)
	c._next_uid = int(d.get("next_uid", c.roster.size() + 1))
	c.components.clear()
	var owned: Dictionary = d.get("components", {})
	for cid in owned.keys():
		c.components[str(cid)] = int(owned[cid])
	c.modules.clear()
	var stored: Dictionary = d.get("modules", {})
	for mid in stored.keys():
		c.modules[str(mid)] = int(stored[mid])
	c.salvage = int(d.get("salvage", 0))
	c.shelf.clear()
	var stocked: Dictionary = d.get("shelf", {})
	for cid in stocked.keys():
		c.shelf[str(cid)] = _choices(stocked[cid])
	c.ledger.clear()
	var ledger: Dictionary = d.get("ledger", {})
	for k in ledger.keys():
		c.ledger[str(k)] = int(ledger[k])
	# A won battle's choice while it waits (the maker's offer).
	c.rewards = []
	for rw in d.get("rewards", []):
		if rw is Dictionary and not _choices(rw.get("choices", [])).is_empty():
			var owed := {"kind": str(rw.get("kind", "")), "choices": _choices(rw.get("choices", []))}
			for key in ["faction", "maker"]:
				if rw.has(key):
					owed[key] = str(rw[key])
			c.rewards.append(owed)
	c.bosses_beaten.clear()
	var beaten: Dictionary = d.get("bosses_beaten", {})
	for f in beaten.keys():
		c.bosses_beaten[str(f)] = int(beaten[f])
	c.bosses_ended.clear()
	var ended: Dictionary = d.get("bosses_ended", {})
	for f in ended.keys():
		c.bosses_ended[str(f)] = _strings(ended[f])
	c.finals_won = _strings(d.get("finals_won", []))
	c.anathema.clear()
	var ana: Dictionary = d.get("anathema", {})
	for f in ana.keys():
		c.anathema[str(f)] = int(ana[f])
	c.party.clear()
	var dealt: Dictionary = d.get("party", {})
	for fid in dealt.keys():
		c.party[str(fid)] = str(dealt[fid])
	var bd = d.get("battle", null)
	c.battle = from_dict(bd) if bd is Dictionary else null
	c.battle_city = str(d.get("battle_city", ""))
	c.squad.clear()
	for uid in d.get("squad", []):
		c.squad.append(int(uid))
	c.history.clear()
	for rd in d.get("history", []):
		c.history.append(_report_from(rd))
	c.powers = _strings(d.get("powers", []))
	c.sponsorship.clear()
	var tally: Dictionary = d.get("sponsorship", {})
	for k in tally.keys():
		c.sponsorship[str(k)] = int(tally[k])
	return c


## A battle's report as Campaign.finish_battle wrote it: JSON brings every number back as a
## float, so the counts are cast back.
static func _report_from(rd: Dictionary) -> Dictionary:
	var r := rd.duplicate(true)
	for k in ["turn", "gate_left", "phases", "salvage", "kill_salvage", "loot_salvage", "bonus", "bonus_full",
			"menace", "kills", "fractures", "fractures_of", "rupture_turn", "elites", "peaks", "rift_spawns", "tear_spawns", "tears"]:
		if r.has(k):
			r[k] = int(r[k])
	if r.has("loot"):   # the caches the battle claimed (7 November)
		var loot: Array = []
		for l in r["loot"]:
			if l is Dictionary:
				loot.append(_loot_from(l))
		r["loot"] = loot
	var wrecked: Array = []
	for uid in r.get("wrecked", []):
		wrecked.append(int(uid))
	r["wrecked"] = wrecked
	return r


## A claimed cache or a drop read back (Battle.loot's shape).
static func _loot_from(l: Dictionary) -> Dictionary:
	var out := {"kind": str(l.get("kind", "")), "tier": int(l.get("tier", 1)), "salvage": int(l.get("salvage", 0)),
		"components": _strings(l.get("components", [])), "module": str(l.get("module", "")), "by": int(l.get("by", 0))}
	if l.has("from"):
		out["from"] = str(l["from"])
	return out


static func _strings(list) -> Array:
	var out: Array = []
	for x in list:
		out.append(str(x))
	return out


## A reward's or an offer's choices read back, each {"kind", "id"}.
static func _choices(v) -> Array:
	var out: Array = []
	if v is Array:
		for it in v:
			if it is Dictionary:
				out.append({"kind": str(it.get("kind", "")), "id": str(it.get("id", ""))})
	return out


# ---------------------------------------------------------------- the Gauntlet

const GAUNTLET_PATH := "user://gauntlet.json"
const GAUNTLET_VERSION := 27   # raised with the fight's form (VERSION), and for the run's own


## Whether a Gauntlet run is saved that this build can open.
static func gauntlet_exists(path: String = GAUNTLET_PATH) -> bool:
	return not _read(path, GAUNTLET_VERSION).is_empty()


static func save_gauntlet(r: Gauntlet, path: String = GAUNTLET_PATH) -> bool:
	return _write(gauntlet_to_dict(r), path)


## The saved Gauntlet run, or null when there is none or it cannot be read.
static func load_gauntlet(path: String = GAUNTLET_PATH) -> Gauntlet:
	var d := _read(path, GAUNTLET_VERSION)
	return gauntlet_from_dict(d) if not d.is_empty() else null


## The run whole: its roster and stores, the battle ahead or under way with the squad's machines
## as they stand (their damage, dice and live modifiers) and the fight open, if one is, with its
## random stream, so a resumed fight plays on exactly as it would have.
static func gauntlet_to_dict(r: Gauntlet) -> Dictionary:
	var roster: Array = []
	for m in r.roster:
		roster.append({"uid": m.uid, "chassis": m.chassis, "loadout": m.loadout, "modules": m.modules, "tier": m.tier, "branches": m.branches})
	return {
		"version": GAUNTLET_VERSION,
		"seed": r.seed_value,
		"rng": str(r.rng.state),
		"state": r.state, "won": r.won, "battle": r.battle,
		"roster": roster, "next_uid": r._next_uid, "squad": r.squad,
		"components": r.components, "modules": r.modules,
		"party": r.party, "bosses_ended": r.bosses_ended, "finals_won": r.finals_won,
		"lead": r.lead, "guest": r.guest, "encounters": r.encounters, "fight": r.fight,
		"units": _units(r.units),
		"skirmish": _skirmish_dict(r.current, null) if r.current != null else null,
		"rewards": r.rewards, "history": r.history, "lost_at": r.lost_at,
		"powers": r.powers,   # the commander's powers the run brings, by id (3 December)
	}


static func gauntlet_from_dict(d: Dictionary) -> Gauntlet:
	var r := Gauntlet.new(int(d.get("seed", 1)))
	r.rng.state = str(d.get("rng", "0")).to_int()
	r.state = int(d.get("state", Gauntlet.DRAFT))
	r.won = bool(d.get("won", false))
	r.battle = int(d.get("battle", 0))
	for md in d.get("roster", []):
		var m := Gauntlet.Machine.new()
		m.uid = int(md.get("uid", 0))
		m.chassis = str(md.get("chassis", ""))
		m.loadout = _strings(md.get("loadout", []))
		m.modules = _strings(md.get("modules", []))
		m.tier = int(md.get("tier", 0))
		m.branches = _strings(md.get("branches", []))
		r.roster.append(m)
	r._next_uid = int(d.get("next_uid", r.roster.size() + 1))
	for uid in d.get("squad", []):
		r.squad.append(int(uid))
	for key in ["components", "modules"]:
		var store: Dictionary = r.components if key == "components" else r.modules
		var saved: Dictionary = d.get(key, {})
		for id in saved.keys():
			store[str(id)] = int(saved[id])
	var dealt: Dictionary = d.get("party", {})
	for fid in dealt.keys():
		r.party[str(fid)] = str(dealt[fid])
	var ended: Dictionary = d.get("bosses_ended", {})
	for fid in ended.keys():
		r.bosses_ended[str(fid)] = _strings(ended[fid])
	r.finals_won = _strings(d.get("finals_won", []))
	r.lead = str(d.get("lead", ""))
	r.guest = str(d.get("guest", ""))
	r.encounters = []
	for e in d.get("encounters", []):
		var enc := {}
		for k in e.keys():
			if str(k) == "index":
				enc["index"] = int(e[k])   # which of the domain's formation compositions (30 October)
			else:
				enc[str(k)] = _strings(e[k]) if e[k] is Array else str(e[k])   # the finale's line is a list
		r.encounters.append(enc)
	r.fight = int(d.get("fight", 0))
	r.powers = _strings(d.get("powers", []))
	r.units = []
	for ud in d.get("units", []):
		r.units.append(_unit_from(ud))
	var sd = d.get("skirmish", null)
	if sd is Dictionary:
		# The fight's machines by their ids and its pack, which has none of its own (0): the encounter's
		# unit again, as the fight opened on it (Gauntlet.open_fight).
		var pack := r.encounter_unit(r.encounters[r.fight])
		var by_id := func(uid: int) -> Unit: return pack if uid == 0 else r.unit_of(uid)
		r.current = _skirmish_build(sd, by_id)
		r.current.foe_factory = r.db.foe_factory()
	r.rewards = []
	for rd in d.get("rewards", []):
		var reward := {"kind": str(rd.get("kind", "")), "choices": []}
		if rd.has("maker"):
			reward["maker"] = str(rd["maker"])
		for it in rd.get("choices", []):
			reward["choices"].append({"kind": str(it.get("kind", "")), "id": str(it.get("id", ""))})
		r.rewards.append(reward)
	r.history = []
	for hd in d.get("history", []):
		var h: Dictionary = hd.duplicate(true)
		for k in ["battle", "tier", "fights"]:
			if h.has(k):
				h[k] = int(h[k])
		h["wrecked"] = Array(h.get("wrecked", [])).map(func(x) -> int: return int(x))
		r.history.append(h)
	var at: Dictionary = d.get("lost_at", {})
	r.lost_at = {}
	for k in at.keys():
		r.lost_at[str(k)] = int(at[k]) if (k == "battle" or k == "fight") else str(at[k])
	return r


# ---------------------------------------------------------------- the profile

const PROFILE_PATH := "user://profile.json"


static func save_profile(p: Profile, path: String = PROFILE_PATH) -> bool:
	return _write(p.to_dict(), path)


## The saved profile, or a fresh one when there is none.
static func load_profile(path: String = PROFILE_PATH) -> Profile:
	return Profile.from_dict(_read(path))
