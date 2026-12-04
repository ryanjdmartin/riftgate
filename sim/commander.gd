class_name Commander
extends RefCounted

## The commander's powers (content/commander.json; the bible's section 8, designed 3 December and
## built the same day on Ryan's "I'd rather have this in play. Go with two slots"): a few powers
## chosen in the hangar, each on a cooldown counted in rounds as a component's is, every one up as
## each skirmish opens. No command die and no one-shots. A fight holds its powers as records of its
## own (build), so a save reads them with no content to hand; the fight runs them
## (Skirmish.use_power), and the screen draws them where the log strip stood.

## What a power may do, the effects the engine runs. A content entry naming another fails the build.
##   hold          the target's die is locked into next round: no reroll and no roll this round,
##                 used or not, and it opens the next on the same entry, locked again (Lock In)
##   retask        the target's die turns to another component of the other kind, Weapon to
##                 Non-Weapon or back, as the Swift's die turns; a roll of its die
##   call          the target's die is set to the component chosen, a dark one never; a roll
##   rerolls       the team gains `value` rerolls
##   shield_fill   the target's Shield is restored to its maximum, a shield gain like any other
##   heat_dump     the target's Heat goes to 0
##   team_cleanse  every Frame is cleansed, as the Cleanse keyword cleanses
##   barrier_ward  the target gains Barrier and Ward
##   primers       the target gains `value` Charged, Primed and Supercooled each
##   expose        the target Sprite gains `value` Exposed
##   lure          the target Sprite's intended target changes to the Frame chosen, as a Lure's would
##   team_regen    every Frame gains `value` Regenerating
##   team_cooling  every Frame gains `value` Coolant
##   phase         the target gains Phasing (Phased as the round ends, the Phased trial's switch aside)
##   pin_sear      the target Sprite gains Pinned and Seared
##   rank_flip     the Sprites' front and back ranks trade places, and trade back as the Frames' turn ends
const EFFECTS := ["hold", "retask", "call", "rerolls", "shield_fill", "heat_dump",
	"team_cleanse", "barrier_ward", "primers", "expose", "lure", "team_regen", "team_cooling", "phase", "pin_sear",
	"rank_flip"]
## Whom each effect is aimed at: "unready" a Frame yet to act (its die unused this round), "frame"
## any Frame, "team" every Frame at once (dropped on any of them), "foe" a Sprite, "lure" a Sprite
## and then the Frame it turns on, "field" every Sprite at once (dropped on any of them), "" none
## (the team's rerolls, used by a tap on its slot).
const TARGETS := {"hold": "frame", "retask": "unready", "call": "unready",
	"rerolls": "", "shield_fill": "frame", "heat_dump": "frame", "team_cleanse": "team",
	"barrier_ward": "frame", "primers": "frame", "expose": "foe", "lure": "lure",
	"team_regen": "team", "team_cooling": "team", "phase": "frame", "pin_sear": "foe",
	"rank_flip": "field"}
## The template each target's line reads (content/templates.json).
const TARGET_LINES := {"unready": "target.ally_unready", "frame": "target.ally_or_self",
	"team": "target.every_ally", "foe": "target.any_foe", "lure": "target.foe_then_frame",
	"field": "target.every_foe"}
## The effects that read content's `value` (how many rerolls, how many stacks); every other reads none.
const READS_VALUE := ["rerolls", "primers", "expose", "team_regen", "team_cooling"]
## The most slots content may set: the screen lays them across the strip the log stood in.
const MAX_SLOTS := 3


## How many powers a squad brings (content's `slots`, 2 since 3 December).
static func slots(db: ContentDB = null) -> int:
	if db == null:
		db = ContentDB.load_default()
	return clampi(db.power_slots, 1, MAX_SLOTS)


## Every power the game may bring, in content's order: the ones the engine runs (a planned draft
## is kept in content, never offered).
static func ids(db: ContentDB = null) -> Array:
	if db == null:
		db = ContentDB.load_default()
	var out: Array = []
	for id in db.powers.keys():
		if str(db.powers[id].get("status", "implemented")) == "implemented":
			out.append(str(id))
	return out


## The picks a squad brings when nobody has chosen: content's first, one a slot.
static func defaults(db: ContentDB = null) -> Array:
	var all := ids(db)
	return all.slice(0, mini(all.size(), slots(db)))


## `picks` made legal: known powers alone, each once, no more than the slots hold, and the
## defaults filling what is left, so a hangar's list from older content still brings a full set.
static func legal(picks: Array, db: ContentDB = null) -> Array:
	var all := ids(db)
	var out: Array = []
	for p in picks:
		var id := str(p)
		if all.has(id) and not out.has(id) and out.size() < slots(db):
			out.append(id)
	for id in all:
		if out.size() >= slots(db):
			break
		if not out.has(id):
			out.append(id)
	return out


## The picks a scene run alone brings (its RIFTGATE_POWERS, given here as text): ids by commas, made
## legal; "none" for no powers at all; empty text for the defaults.
static func picks_from(text: String, db: ContentDB = null) -> Array:
	if text.strip_edges() == "none":
		return []
	if text.strip_edges().is_empty():
		return defaults(db)
	var named: Array = []
	for part in text.split(","):
		named.append(part.strip_edges())
	return legal(named, db)


## The fight's own records of the powers named, in slot order: {id, name, effect, value, cooldown,
## ready}, ready the first round it may be used again (0: up). An id content lacks is skipped.
static func build(picks: Array, db: ContentDB = null) -> Array:
	if db == null:
		db = ContentDB.load_default()
	var out: Array = []
	for p in picks:
		var e: Dictionary = db.powers.get(str(p), {})
		if e.is_empty() or str(e.get("status", "implemented")) != "implemented":
			continue
		out.append({"id": str(p), "name": str(e.get("name", p)), "effect": str(e.get("effect", "")),
			"value": int(e.get("value", 0)), "cooldown": maxi(0, int(e.get("cooldown", 0))), "ready": 0})
	return out


## Whom a power is aimed at (TARGETS): "unready", "frame", "team", "foe", "lure", "field" or "".
static func target_of(power: Dictionary) -> String:
	return str(TARGETS.get(str(power.get("effect", "")), ""))


## A power's own lines as the player reads them: its description, its {value} filled and {self}
## left to the readout; "" for an id content lacks.
static func description(id: String, db: ContentDB = null) -> String:
	if db == null:
		db = ContentDB.load_default()
	var e: Dictionary = db.powers.get(id, {})
	return str(e.get("description", "")).replace("{value}", str(int(e.get("value", 0))))


## A power's name as content gives it.
static func name_of(id: String, db: ContentDB = null) -> String:
	if db == null:
		db = ContentDB.load_default()
	return str(db.powers.get(id, {}).get("name", id))
