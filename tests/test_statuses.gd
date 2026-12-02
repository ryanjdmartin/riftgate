extends TestCase

## Statuses as data (built 30 November): every status names its
## own clock and every grant of it runs on that clock unless the caller says otherwise; the lists the
## engine and the validator read (the team's marks, what a buff may grant, the drill's forms, the
## dooms) derive from the table's tags and are kept by no hand; and a reader of one effect kind is
## one of four shapes (a sum, the largest, whether any, the first rule), on synthetic pieces.

const CLOCKS := ["tick", "none", "round", "turn", "turn_all", "half", "after_turn", "turn_start", "break", "round_end"]
## The team's marks on a Sprite as they stood when the lists became tags, the stun among them (Ryan,
## 26 November, of a Sprite's cleanse: "Change the cleanse to remove suppress"), the White Rhino's
## field and Enforcer with them.
const MARKS := ["ablating", "suppressed", "paradox", "vitriol", "webbed", "shocked", "pinned", "seared", "exposure", "mine",
	"inverted_polarity", "rhino_drone", "sonic_needle", "applied_momentum", "frozen_momentum", "heated_momentum", "frozen",
	"cryoed", "gassed", "sapped", "brittled", "aftershocked"]
## What a buff component may grant: the eleven of the list it replaced, and the two primers the
## engine ran while the validator refused a buff that granted them (a leftover of 7 November).
const GRANTABLE := ["overcharged", "braced", "primed", "barrier", "ward", "spun_up", "phased", "ricochet", "aile_boost",
	"aile_blitz", "aile_assault", "charged", "supercooled"]


func _sorted(a: Array) -> Array:
	var out := a.duplicate()
	out.sort()
	return out


func _foe() -> Foe:
	return Foe.make("revenant", 500, 5)


# ---------------------------------------------------------------- every status names its clock

func test_every_status_names_a_clock_the_engine_knows() -> void:
	for id in Effects.STATUS.keys():
		var named := str(Effects.STATUS[id].get("decay", ""))
		assert_true(CLOCKS.has(named), "%s names its clock (%s)" % [id, named])
	assert_eq(Effects.status_decay({"id": "x"}), Effects.DECAY_TICK, "a synthetic status that names none fades a stack a turn")
	assert_eq(Effects.status_decay({"decay": "tick"}), Effects.DECAY_TICK, "and may say so")


func test_a_grant_runs_on_the_status_own_clock() -> void:
	var expect := {"mine": Effects.DECAY_NONE, "paradox": Effects.DECAY_NONE, "guarded": Effects.DECAY_NONE, "risen": Effects.DECAY_NONE,
		"ablating": Effects.DECAY_TICK, "suppressed": Effects.DECAY_TICK, "golden": Effects.DECAY_TICK, "brittled": Effects.DECAY_HALF,
		"braced": Effects.DECAY_ROUND, "sapped": Effects.DECAY_AFTER_TURN, "exposure": Effects.DECAY_START}
	for id in expect.keys():
		var f := _foe()
		var m = Effects.stack(f, Effects.STATUS[id], Effects.SKIRMISH, "test", 2)
		assert_true(m != null, "%s lands" % id)
		if m != null:
			assert_eq(m.decay, expect[id], "%s runs on its own clock" % id)
	var g := _foe()
	var named = Effects.stack(g, Effects.STATUS["ablating"], Effects.SKIRMISH, "test", 1, Effects.DECAY_NONE)
	assert_eq(named.decay, Effects.DECAY_NONE, "a caller may still name a clock")
	var h := _foe()
	var plain = Effects.stack(h, {"id": "mark_x", "name": "X", "description": "", "effects": []}, Effects.SKIRMISH, "test", 1)
	assert_eq(plain.decay, Effects.DECAY_TICK, "a synthetic status that names none fades a stack a turn, as before")
	var u := Unit.mech(0, "A", Vector2i.ZERO)
	var bite := Effects.corrupt_entry(u, 2, "foe:x", 1)
	assert_eq(bite.decay, Effects.DECAY_NONE, "a corrupted entry keeps its template's clock, none")


# ---------------------------------------------------------------- the lists derive from the tags

func test_the_lists_are_the_table_tags() -> void:
	assert_eq(_sorted(Effects.TEAM_MARKS), _sorted(MARKS), "the team's marks are the statuses tagged mark")
	assert_eq(_sorted(Effects.MECH_STATUSES), _sorted(GRANTABLE), "what a buff may grant is the statuses tagged grantable")
	assert_eq(_sorted(Effects.DRILL_STATUSES), ["applied_momentum", "frozen_momentum", "heated_momentum"], "the drill's forms are tagged drill")
	assert_eq(_sorted(Effects.DOOMS), ["knell", "omen"], "the dooms are tagged doom")
	for id in Effects.TEAM_MARKS:
		assert_eq(Effects.status_kind(id), "debuff", "%s, a mark the team lays, is a debuff to its Sprite" % id)
		assert_true(Effects.STATUS.keys().find(id) >= 0, "%s is a status" % id)
	for id in Effects.MECH_STATUSES:
		assert_true((Effects.STATUS[id].get("tags", []) as Array).has("buff"), "%s, which a buff may grant, is a buff" % id)
	for id in Effects.DRILL_STATUSES:
		assert_true(Effects.TEAM_MARKS.has(id), "%s, a drill's form, is a mark the team lays" % id)
	for id in Effects.DOOMS:
		assert_eq(Effects.status_kind(id), "debuff", "%s, a doom, is a debuff" % id)
	# The table's order, so a list reads as the table does.
	var last := -1
	for id in Effects.TEAM_MARKS:
		var at := Effects.STATUS.keys().find(id)
		assert_true(at > last, "%s stands in the table's order" % id)
		last = at


func test_a_ward_turns_every_mark_and_a_cleanse_takes_them() -> void:
	var f := _foe()
	Effects.stack(f, Effects.STATUS["ward"], Effects.SKIRMISH, "foe:x", 1)
	for id in Effects.TEAM_MARKS:
		assert_true(Effects.turns_mark(f, id), "a Ward turns %s" % id)
		assert_true(Effects.stack(f, Effects.STATUS[id], Effects.SKIRMISH, "mech", 1) == null, "and %s never lands through it" % id)
	assert_false(Effects.turns_mark(f, "numbed"), "Numbed is no mark")
	assert_false(Effects.turns_mark(f, "overcharged"), "nor the Sprite's own Empowered")
	var g := _foe()
	for id in ["brittled", "shocked", "suppressed"]:
		Effects.stack(g, Effects.STATUS[id], Effects.SKIRMISH, "mech", 1)
	Effects.stack(g, Effects.STATUS["overcharged"], Effects.SKIRMISH, "foe:x", 2)
	assert_eq(Effects.team_marks(g), 3, "three marks on it, the stun among them")
	var gone := Effects.clear_marks(g)
	assert_eq(gone, ["Suppressed", "Shocked", "Brittle"], "a cleanse lifts them in the table's order")
	assert_eq(Effects.stacks_of(g, "overcharged"), 2, "and leaves its own buff")


# ---------------------------------------------------------------- the readers' four shapes

const RULES := {"id": "rules", "name": "Rules", "description": "", "effects": [
	{"trigger": "static", "effect": "free_reroll", "value": 2},
	{"trigger": "static", "effect": "bank_rerolls", "value": 3},
	{"trigger": "static", "effect": "shove_behind", "value": 25},
	{"trigger": "static", "effect": "carry"},
	{"trigger": "static", "effect": "forge", "value": 8, "start": 3},
	{"trigger": "static", "effect": "add_stat", "stat": "armour", "value": 1},
	{"trigger": "static", "effect": "add_stat", "stat": "hull", "value": 4}]}
const MORE := {"id": "more", "name": "More", "description": "", "effects": [
	{"trigger": "static", "effect": "bank_rerolls", "value": 5},
	{"trigger": "static", "effect": "forge", "value": 2}]}


func test_a_sum_counts_every_stack_the_largest_takes_one_and_the_first_rule_stands() -> void:
	var u := Unit.mech(0, "A", Vector2i.ZERO)
	assert_eq(Effects.free_rerolls(u), 0, "nothing yet")
	assert_false(Effects.carries(u), "nor a carry")
	assert_eq(Effects.forge_rule(u), {}, "nor a forge")
	Effects.stack(u, RULES, Effects.SKIRMISH, "test", 3)   # three stacks of the rules
	assert_eq(Effects.free_rerolls(u), 6, "a sum counts every stack")
	assert_eq(Effects.shove_share(u), 25, "the Juggernaut's share counts once, whatever the stacks")
	assert_eq(Effects.bank_cap(u), 3, "the largest grant's cap")
	assert_true(Effects.carries(u), "any one grant carries")
	assert_eq(int(Effects.forge_rule(u).get("start", 0)), 3, "the first rule with its fields")
	assert_eq(Effects.sum_of(u, "static", "add_stat", null, null, true, {"stat": "armour"}), 3, "a sum held to a field")
	assert_eq(Effects.sum_of(u, "static", "add_stat"), 15, "and not held")
	u.grant_passive(MORE)
	assert_eq(Effects.bank_cap(u), 5, "the larger of two grants")
	assert_eq(int(Effects.forge_rule(u).get("value", 0)), 8, "the first rule is the shortest-lived grant's, the fight's before the loadout's")
	assert_false(Effects.any_of(u, "static", "forge", null, null, {"value": 9}), "a field held to a value nothing carries")
	assert_true(Effects.any_of(u, "static", "forge", null, null, {"value": 8.0}), "a number read as a number, a save's float beside the engine's int")


## A status's shown name is the vocabulary's, or the engine's own where content names none
## (Swallowing), or the caller's word, or the id: one lookup, no second call (the engine's own
## fallback called the lookup again until 2 December, a stack overflow the suite's error check
## could not catch, since the check overflowed with it).
func test_a_status_name_falls_back_to_the_engines_own_without_calling_itself() -> void:
	assert_eq(Effects.status_name("swallowing"), "Swallowing", "the engine's own name where the vocabulary has none")
	assert_eq(Effects.status_name("no_such_status"), "no_such_status", "the id where nothing names it")
	assert_eq(Effects.status_name("no_such_status", "?"), "?", "or the caller's word")
	assert_eq(Effects.status_name("brittled_mech"), Effects.status_name("brittled"), "a Frame's twin by its Sprite twin's entry")
