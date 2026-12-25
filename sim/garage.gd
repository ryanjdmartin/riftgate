class_name Garage
extends RefCounted

## A run's machines and the stores they are fitted from, for the campaign and the Gauntlet alike (one
## code tree for both modes: Ryan, 7 November): the roster, each machine's tier and its branches'
## picks, and the hangar's verbs. When a machine may be worked on (_may_fit), what never runs out of
## the stores (_endless) and what an upgrade costs are the mode's own.


## One machine of the roster: a chassis, what is fitted to it, and its tier.
class Machine:
	var uid: int = 0
	var chassis: String = ""
	var loadout: Array = []         # hardpoint components fitted, in die order; the hardpoints past them are empty, and the Integrated ones are the chassis's
	var modules: Array = []         # the modules in its slots, in slot order (module_slots)
	var shop: int = 0               # battles left in the shop; 0 is ready (the campaign's: the Gauntlet has none)
	var tier: int = 0               # the machine's tier (ContentDB.machine_tier), 0 its chassis's: bought up in the hangar (upgrade); a wreck keeps it
	var branches: Array = []        # its upgrades' picks along its chassis's branches, in the order taken


var seed_value: int = 1
var rng := RandomNumberGenerator.new()
var db: ContentDB
var roster: Array = []            # Machine
var components: Dictionary = {}   # the stores: component id -> copies owned and not fitted
var modules: Dictionary = {}      # the stores: module id -> copies owned and not fitted
var _next_uid: int = 1


# ---------------------------------------------------------------- what each mode says

## The run's tier now, 0 to 2 (shown 1 to 3).
func tier() -> int:
	return 0


## The highest machine tier an upgrade reaches now: a tier's battles open its machines' upgrades.
func open_tier() -> int:
	return tier() + 1


## Whether a machine's kit may be changed now.
func _may_fit(_m: Machine) -> bool:
	return false


## Whether the stores never run out of a piece, nor keep a copy of it.
func _endless(_kind: String, _id: String) -> bool:
	return false


# ---------------------------------------------------------------- the roster

## Add a machine of `chassis_id` in its stock (a chassis brings one copy of each piece it stocks,
## bible section 10), ready. Its uid is the run's.
func add_machine(chassis_id: String) -> Machine:
	var m := Machine.new()
	m.uid = _next_uid
	_next_uid += 1
	m.chassis = chassis_id
	m.loadout = (db.chassis[chassis_id].get("loadout", []) as Array).duplicate()
	roster.append(m)
	return m


func machine(uid: int) -> Machine:
	for m in roster:
		if m.uid == uid:
			return m
	return null


## The chassis the roster holds, one id a machine.
func held_chassis() -> Array:
	return roster.map(func(m) -> String: return m.chassis)


func hardpoints(m: Machine) -> int:
	return int(db.chassis[m.chassis].get("hardpoints", 0))


## How many modules this machine takes (ContentDB.module_slots: its chassis's, and what its
## picks add).
func module_slots(m: Machine) -> int:
	return db.module_slots(m.chassis, m.branches, m.tier)


## A machine's tier (ContentDB.machine_tier): its chassis's as it arrives, more for each upgrade.
func machine_tier(m: Machine) -> int:
	return db.machine_tier(m.chassis, m.branches, m.tier)


## A machine as a battle fields it: its chassis in what it wears, at the tier its upgrades bought.
func make_unit(m: Machine) -> Unit:
	return db.make_mech(m.chassis, m.uid, Vector2i.ZERO, m.loadout.duplicate(), m.modules.duplicate(), m.branches.duplicate(), m.tier)


## A machine bought up a tier, its branch's pick with it: the change alone, each mode's `upgrade`
## asking first (upgrade_error).
func _buy_up(m: Machine, pick: String) -> void:
	m.tier = machine_tier(m) + 1
	if not pick.is_empty():
		m.branches.append(pick)


# ---------------------------------------------------------------- the stores

## A piece into the run's hands, a choice's {"kind", "id"}: a chassis onto the roster, a component or a
## module into the stores, one copy.
func _gain(kind: String, id: String) -> void:
	match kind:
		"chassis":
			add_machine(id)
		"component", "module":
			_keep(kind, id)


func _stores(kind: String) -> Dictionary:
	return modules if kind == "module" else components


## One copy into the stores.
func _keep(kind: String, id: String) -> void:
	if not _endless(kind, id):
		_stores(kind)[id] = int(_stores(kind).get(id, 0)) + 1


## One copy out of the stores: false, and nothing drawn, when they hold none.
func _draw_out(kind: String, id: String) -> bool:
	if _endless(kind, id):
		return true
	var held := int(_stores(kind).get(id, 0))
	if held <= 0:
		return false
	if held == 1:
		_stores(kind).erase(id)
	else:
		_stores(kind)[id] = held - 1
	return true


## Refit a hardpoint (instant, section 3): `slot` counts the chassis's hardpoints from 0. A component
## id fits one copy from the stores there, what the slot held going back to them; "" strips it. A
## slot past the fitted ones takes the next free hardpoint. False when refused: the machine may not
## be worked on now (_may_fit), a slot the chassis lacks, nothing to strip, or none in the stores.
func fit(uid: int, slot: int, component_id: String) -> bool:
	var m := machine(uid)
	return m != null and _may_fit(m) and _change("component", m.loadout, hardpoints(m), slot, component_id)


## Put a module from the stores in a slot of a machine, as `fit` a component: the one it replaces
## goes back to them, and "" empties the slot.
func fit_module(uid: int, slot: int, module_id: String) -> bool:
	var m := machine(uid)
	return m != null and _may_fit(m) and _change("module", m.modules, module_slots(m), slot, module_id)


## One slot of `worn`, of `slots` in all, given another piece of its kind, the old one back to the stores.
func _change(kind: String, worn: Array, slots: int, slot: int, id: String) -> bool:
	if slot < 0 or slot >= slots or (id.is_empty() and slot >= worn.size()):
		return false
	if not id.is_empty() and not _draw_out(kind, id):
		return false
	if slot < worn.size():
		_keep(kind, str(worn[slot]))
	if id.is_empty():
		worn.remove_at(slot)
	elif slot < worn.size():
		worn[slot] = id
	else:
		worn.append(id)
	return true
