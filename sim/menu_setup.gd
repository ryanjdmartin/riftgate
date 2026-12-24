class_name MenuSetup
extends RefCounted

## What the main menu's modes launch (game/main_menu.gd is its view): the squad in the order it
## deploys, each Frame's hardpoints, modules and upgrades, and the commander's powers the squad
## brings (the bible's section 8, 3 December), the quick battle's and the instant skirmish's
## alike, the powers the Gauntlet's too; a QUICK BATTLE as a run deals it, its domain, a guest,
## the tier, the ramp and which of the domain's bosses (Ryan, 7 November: "The Battle from the
## harness should be a battle, as it will be in the final game"); an INSTANT SKIRMISH, one fight
## (7 November: "battle and fight are two seperate things"), a composition picked by its domain,
## tier and threat rating, or packs and a boss by hand; the seed every mode starts from and the
## battle's map shape. Pure, so the tests build the same battles and fights the menu does. Kept
## in user://menu_setup.json between launches; ids the content no longer has are dropped on load,
## never trusted.

const PATH := "user://menu_setup.json"
const MAX_STRENGTH := 18
const MAX_SEED := 9999

var db: ContentDB
var team: Array = []            # chassis ids, in the order they deploy
## Chassis id -> one pick per hardpoint, a component id or "" for a hardpoint left empty.
## A machine with no entry wears its chassis's stock loadout.
var loadouts: Dictionary = {}
## Chassis id -> one pick per module slot, a module id or "" for a slot left empty. A machine
## with no entry wears none (modules are never stock).
var modules: Dictionary = {}
## Chassis id -> its upgrades' picks along its chassis's branches, the direction ids in the order
## taken (ContentDB.branch_error), as a run's upgrades will buy them. A machine with no entry
## stands at its chassis's own tier.
var branches: Dictionary = {}
## The commander's powers the squad brings to every fight, one a slot, in slot order (Commander:
## content's first until picked; made legal on load and as they are set).
var powers: Array = []
var seed_value: int = 7         # the battle's map and every fight's dice
var map_kind: String = ""        # a map shape (BattleMap.KINDS), or "" for the one the seed draws
# ---- the quick battle: a battle as a run deals it
var battle_faction: String = ""  # the domain it is fought against, "" for the content's first
var battle_boss: String = ""     # which of its bosses, "" for its first
var guest: String = ""           # a guest domain, its compositions taking turns in the cycle; "" for none
var battle_tier: int = 1         # the tier, 1 to 3: who comes, the Fractures, the elites, the boss's numbers
var ramp: int = 0                # the Convergence, 0 to Ramp.TOP: the field's size, the opening's count, the beat
# ---- the instant skirmish: one fight
## A composition picked by its domain, tier and threat rating (Ryan, 6 November, of the harness, the
## menu since 19 December: it "should load a formation from a selected tier and threat level (the
## machine count, 1-4 that includes elites)"): fought alone, its elites at the tier, its layout
## dealt. "" for the packs.
var composition: String = ""
var comp_faction: String = ""    # its domain, "" for the content's first
var fight_tier: int = 1          # the tier it is listed and dealt at, 1 to 3, and a boss's
var rating: int = 0              # the threat rating listed, 1 to 4; 0 lists every one
var packs: Array = []            # [[foe_id, strength], ...]: one pack's members, or the boss's escort when one is picked
var boss: String = ""            # a boss by foe id with its escort at the fight's tier, "" for none


func _init(content: ContentDB = null) -> void:
	db = content if content != null else ContentDB.load_default()
	powers = Commander.defaults(db)


## Pick power `id` for slot `slot`: a power in another slot trades places with the one it leaves, so
## a squad never brings one twice.
func set_power(slot: int, id: String) -> void:
	if slot < 0 or slot >= powers.size() or not Commander.ids(db).has(id):
		return
	var was := powers.find(id)
	if was >= 0 and was != slot:
		powers[was] = powers[slot]
	powers[slot] = id


## The content's defaults: its starting team in stock loadouts; a battle against the first
## domain; a fight against its spawn list and boss.
static func defaults(content: ContentDB = null) -> MenuSetup:
	var s := MenuSetup.new(content)
	s.team = s.db.default_team()
	s.use_faction(s.db.default_faction())
	return s


## Fill the fight's packs from a faction: its spawn list as the packs, its boss.
func use_faction(faction_id: String) -> void:
	packs = []
	for e in db.spawn_table(faction_id, 1):   # its tier-one spawn list
		packs.append([str(e[0]), int(e[1])])
	var all := db.bosses_of(faction_id)
	boss = all[0] if not all.is_empty() else ""


## Every faction's boss, in content order: the instant skirmish's boss chooser.
func bosses() -> Array:
	var out: Array = []
	for fid in db.factions.keys():
		for b in db.bosses_of(str(fid)):
			if not out.has(b):
				out.append(b)
	return out


## The foes a pack can be made of: every foe that is no faction's boss and no boss's part (a part
## stands only with its core, 30 October), in content order.
func pack_foes() -> Array:
	var skip := bosses()
	for fid in db.foes.keys():
		for part in db.foes[fid].get("parts", []):
			if not skip.has(str(part)):
				skip.append(str(part))
	var out: Array = []
	for fid in db.foes.keys():
		if not skip.has(fid):
			out.append(str(fid))
	return out


## The battle's Convergence: the one picked, raised to its tier's first (a rift keeps its tier and the
## ramp only rises, so a tier is never fought under its first Convergence; ContentDB.first_ramp_of).
func battle_ramp() -> int:
	return clampi(ramp, ContentDB.first_ramp_of(battle_tier), Ramp.TOP)


## The domain a battle is fought against: the one picked, else the content's first.
func battle_domain() -> String:
	return battle_faction if db.factions.has(battle_faction) else db.default_faction()


## The battle domain's bosses, in content order: the quick battle's boss chooser.
func battle_bosses() -> Array:
	return db.bosses_of(battle_domain())


## The boss the battle brings: the one picked while it is the domain's, else the domain's first.
func battle_boss_id() -> String:
	var all := battle_bosses()
	if all.has(battle_boss):
		return battle_boss
	return str(all[0]) if not all.is_empty() else ""


## The compositions the instant skirmish lists: the domain's patrols, formations and elites as a
## battle at `fight_tier` deals them, those rated `rating` (every one at 0), in content order;
## each ContentDB's dealt dictionary.
func compositions_listed() -> Array:
	var out: Array = []
	var fac := comp_faction if db.factions.has(comp_faction) else db.default_faction()
	for size in ["patrol", "formation", "elite"]:
		for c in db.compositions(fac, fight_tier, size):
			if rating == 0 or ContentDB.squad_of(c) == rating:
				out.append(c)
	return out


## The composition picked, as listed now; empty when none is or it is no longer listed.
func picked_composition() -> Dictionary:
	if composition.is_empty():
		return {}
	for c in compositions_listed():
		if str(c["id"]) == composition:
			return c
	return {}


# ---------------------------------------------------------------- loadouts

## A chassis's stock loadout as one pick per hardpoint, "" for each hardpoint it leaves empty.
func stock_picks(chassis_id: String) -> Array:
	var c: Dictionary = db.chassis.get(chassis_id, {})
	var n := int(c.get("hardpoints", 0))
	var out: Array = []
	for cid in c.get("loadout", []):
		if out.size() < n:
			out.append(str(cid))
	while out.size() < n:
		out.append("")
	return out


## The picks a machine wears now: its edited loadout, else its stock.
func picks(chassis_id: String) -> Array:
	return loadouts[chassis_id].duplicate() if loadouts.has(chassis_id) else stock_picks(chassis_id)


## Put a component (or "" for none) on one hardpoint. A machine edited back to its stock
## forgets the edit.
func set_pick(chassis_id: String, slot: int, component_id: String) -> void:
	var p := picks(chassis_id)
	if slot < 0 or slot >= p.size():
		return
	p[slot] = component_id if db.components.has(component_id) else ""
	if p == stock_picks(chassis_id):
		loadouts.erase(chassis_id)
	else:
		loadouts[chassis_id] = p


func reset_loadout(chassis_id: String) -> void:
	loadouts.erase(chassis_id)


func is_refit(chassis_id: String) -> bool:
	return loadouts.has(chassis_id)


## A machine's module picks: one per slot it has (its chassis's, and what its picks add: the
## Clydesdale's Versatile), "" for each slot left empty.
func module_picks(chassis_id: String) -> Array:
	var n := db.module_slots(chassis_id, branch_picks(chassis_id))
	var out: Array = modules[chassis_id].duplicate() if modules.has(chassis_id) else []
	out.resize(mini(out.size(), n))
	while out.size() < n:
		out.append("")
	return out


## Put a module (or "" for none) in one slot. A machine with every slot empty forgets the edit.
func set_module(chassis_id: String, slot: int, module_id: String) -> void:
	var p := module_picks(chassis_id)
	if slot < 0 or slot >= p.size():
		return
	p[slot] = module_id if db.modules.has(module_id) else ""
	if p.all(func(m) -> bool: return str(m).is_empty()):
		modules.erase(chassis_id)
	else:
		modules[chassis_id] = p


## A machine's upgrades' picks: the direction ids in the order taken, none at its chassis's tier.
func branch_picks(chassis_id: String) -> Array:
	return (branches[chassis_id] as Array).duplicate() if branches.has(chassis_id) else []


## Set a machine's picks (ContentDB.branch_builds offers them); picks its chassis does not allow,
## or none, forget the edit.
func set_branches(chassis_id: String, picks: Array) -> void:
	var p: Array = []
	for d in picks:
		p.append(str(d))
	if p.is_empty() or not db.chassis.has(chassis_id) or not db.branch_error(chassis_id, p).is_empty():
		branches.erase(chassis_id)
	else:
		branches[chassis_id] = p


## The modules make_mech takes: the picks in slot order, the empty ones left out.
func fitted_modules(chassis_id: String) -> Array:
	return module_picks(chassis_id).filter(func(m) -> bool: return not str(m).is_empty())


## The loadout make_mech takes: the picks in hardpoint order, the empty ones left out (the
## die's empty entries are what the hardpoints leave over).
func fitted(chassis_id: String) -> Array:
	var out: Array = []
	for cid in picks(chassis_id):
		if not str(cid).is_empty():
			out.append(str(cid))
	return out


# ---------------------------------------------------------------- launching

## The team that deploys: the machines picked but those content will not deal (back in design
## or a planned draft: ContentDB.chassis_runnable), the team as picked kept for when one returns.
func fielded() -> Array:
	return team.filter(func(id) -> bool: return db.chassis_runnable(str(id)))


## Whether a Frame may join the squad: one the game can field, not in it, and a place left (a run's
## own count, Campaign.SQUAD: a spot under each of the Sprites' columns).
func can_deploy(id: String) -> bool:
	return db.chassis_runnable(id) and not team.has(id) and fielded().size() < Campaign.SQUAD


func make_team() -> Array:
	var out: Array = []
	var uid := 1
	for id in fielded():
		if db.chassis.has(id):
			out.append(db.make_mech(str(id), uid, Vector2i.ZERO, fitted(str(id)), fitted_modules(str(id)), branch_picks(str(id))))
			uid += 1
	return out


## One fight: the team against the composition picked, or against the packs and the boss built by
## hand as one unit. Null when either side is empty.
func make_skirmish() -> Skirmish:
	var mechs := make_team()
	if mechs.is_empty():
		return null
	var sk := Skirmish.new(seed_value)   # the formation is always four wide (Ryan, 23 September)
	for u in mechs:
		sk.add_mech(u)
	sk.set_powers(Commander.build(powers, db))
	var c := picked_composition()
	if not c.is_empty():
		# The composition alone, dealt as a battle deals it (Battlefield.pack_of): its grid, its
		# lead, its elites at the tier; a split, a summon and a regrown part call content up as in
		# play.
		var sq := Battlefield.pack_of(c)
		if sq == null:
			return null
		sq.id = 90
		sq.display_name = str(c["id"]).replace("_", " ")
		sq.boss_tier = clampi(fight_tier - 1, 0, 2)
		sk.foe_factory = func(foe_id: String) -> Foe: return db.make_foe(foe_id) if db.foes.has(foe_id) else null
		sk.add_foes(db.foes_for(sq), sq)
		sk.layout = sq.layout.duplicate()
		return sk if not sk.dealt.is_empty() else null
	# By hand, one unit as the game deals one (one pack is one fight): the packs' foes as one
	# pack's members, or with a boss picked, the boss at the fight's tier with them as its escort
	# (its own curated escort at the tier when none are listed: the King Gel's Gels, which its merge
	# takes in; none grown by the tier). What its slots cannot hold is left out here, so the fight
	# is one the game could deal.
	var members: Array = []
	for p in packs:
		if db.foes.has(str(p[0])):
			members.append([str(p[0]), int(p[1])])
	var unit: Unit = null
	if not boss.is_empty():
		# The boss picked, whichever of its domain's (30 October: the slate lists several), as the
		# battle fields it (Battle.make_boss_unit); the packs listed, if any, its escort instead.
		unit = Battle.make_boss_unit(db, db.faction_of_foe(boss), clampi(fight_tier - 1, 0, 2), boss, [boss])
		unit.id = 90
		if not members.is_empty():
			unit.set_members(members)
	elif not members.is_empty():
		var lead := str(members[0][0])
		unit = Unit.pack(90, Templates.say("unit.pack", {"name": str(db.foes[lead]["name"])}), Vector2i.ZERO, db.faction_of_foe(lead), Unit.PACK_MOVE, 1, lead)
		unit.set_members(members)
	if unit == null:
		return null
	sk.foe_factory = func(foe_id: String) -> Foe: return db.make_foe(foe_id) if db.foes.has(foe_id) else null
	sk.add_foes(ContentDB.fit_grid(db.foes_for(unit)), unit)
	if sk.dealt.is_empty():
		return null
	return sk


## A whole battle on a map from the seed, as a run deals it (Campaign.start_battle): the domain's
## compositions at the tier, the guest's taking turns, the ramp's opening and beat, the boss picked
## at the tier with its escort. Null without a team.
func make_battle() -> Battle:
	var mechs := make_team()
	if mechs.is_empty():
		return null
	var fac := battle_domain()
	var b := Battle.new(seed_value)
	b.map_kind = map_kind
	b.tier = clampi(battle_tier - 1, 0, 2)
	b.ramp = battle_ramp()
	b.guest = guest if guest != fac else ""
	var bid := battle_boss_id()
	if not bid.is_empty():
		b.lineup = [bid]
	b.powers = powers.duplicate()
	b.setup(mechs, fac)
	return b


# ---------------------------------------------------------------- keeping

func to_dict() -> Dictionary:
	return {"team": team, "loadouts": loadouts, "modules": modules, "branches": branches, "powers": powers, "seed": seed_value, "map_kind": map_kind,
		"battle_faction": battle_faction, "battle_boss": battle_boss, "guest": guest, "battle_tier": battle_tier, "ramp": ramp,
		"composition": composition, "comp_faction": comp_faction, "fight_tier": fight_tier, "rating": rating, "packs": packs, "boss": boss}


## A setup from a saved dictionary, checked against the content: unknown ids drop out, a
## loadout is cut or padded to its chassis's hardpoints, numbers are clamped.
static func from_dict(d: Dictionary, content: ContentDB = null) -> MenuSetup:
	var s := MenuSetup.new(content)
	for id in d.get("team", []):
		if s.db.chassis.has(str(id)) and not s.team.has(str(id)) and (s.can_deploy(str(id)) or not s.db.chassis_runnable(str(id))):
			s.team.append(str(id))   # one back in design keeps its place, and is not fielded
	if s.team.is_empty():
		s.team = s.db.default_team()
	var lo = d.get("loadouts", {})
	if lo is Dictionary:
		for id in lo.keys():
			if not s.db.chassis.has(str(id)) or not (lo[id] is Array):
				continue
			var n := int(s.db.chassis[str(id)].get("hardpoints", 0))
			var p: Array = []
			for cid in lo[id]:
				if p.size() < n:
					p.append(str(cid) if s.db.components.has(str(cid)) else "")
			while p.size() < n:
				p.append("")
			if p != s.stock_picks(str(id)):
				s.loadouts[str(id)] = p
	var br = d.get("branches", {})   # before the modules: a pick may add the slot one stands in
	if br is Dictionary:
		for id in br.keys():
			if br[id] is Array:
				s.set_branches(str(id), br[id])
	var mo = d.get("modules", {})
	if mo is Dictionary:
		for id in mo.keys():
			if s.db.chassis.has(str(id)) and mo[id] is Array:
				for k in range((mo[id] as Array).size()):
					s.set_module(str(id), k, str(mo[id][k]))
	s.powers = Commander.legal(d.get("powers", []) if d.get("powers", []) is Array else [], s.db)
	var foes := s.pack_foes()
	for p in d.get("packs", []):
		if p is Array and p.size() >= 2 and foes.has(str(p[0])):
			s.packs.append([str(p[0]), clampi(int(p[1]), 1, MAX_STRENGTH)])
	var b := str(d.get("boss", ""))
	s.boss = b if s.bosses().has(b) else ""
	var g := str(d.get("guest", ""))
	s.guest = g if s.db.factions.has(g) else ""
	s.seed_value = clampi(int(d.get("seed", 7)), 1, MAX_SEED)
	var k := str(d.get("map_kind", ""))
	s.map_kind = k if BattleMap.KINDS.has(k) else ""
	var bf := str(d.get("battle_faction", ""))
	s.battle_faction = bf if s.db.factions.has(bf) else ""
	var bb := str(d.get("battle_boss", ""))
	s.battle_boss = bb if s.battle_bosses().has(bb) else ""
	s.battle_tier = clampi(int(d.get("battle_tier", 1)), 1, 3)
	s.ramp = clampi(int(d.get("ramp", 0)), 0, Ramp.TOP)
	var cf := str(d.get("comp_faction", ""))
	s.comp_faction = cf if s.db.factions.has(cf) else ""
	s.fight_tier = clampi(int(d.get("fight_tier", 1)), 1, 3)
	s.rating = clampi(int(d.get("rating", 0)), 0, 4)
	s.composition = str(d.get("composition", ""))
	if s.picked_composition().is_empty():
		s.composition = ""
	return s


func save(path: String = PATH) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(to_dict(), "\t"))


## The setup last launched, or the content's defaults when there is none.
static func load_or_default(content: ContentDB = null, path: String = PATH) -> MenuSetup:
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			return from_dict(parsed, content)
	return defaults(content)
