extends TestCase

## The countdown's rework (Ryan, 29 November: the countdown "as such a ubiquitous thing" is "UI
## clutter", "hand-holding" and "takes away an avenue of player mastery"; kept where thematic and
## "REALLY lethal"): a doom a Sprite lays on a Frame, ticking down at the end of the Frame's turn
## and striking at the end of its second ("Two stacks, leaves you two turns to deal with it, maybe
## risking a reboot, and on the end of turn 2 it strikes with an animation, then the enemies take
## their turns"); the Pilgrim's Approach, unlocking its knife ("a countdown to UNLOCK it's stab
## move. After which it can stab as much as it wants"); the moves that wound up in reach, landing as
## announced (his: "every turn taken off by the enemy is a significant chunk of the fight played in
## complete safety"), the climbs aside ("Jump and the climb should both grant aloft and then hit the
## next turn"); and the Countdowns, run at Round Start while their Sprite acts ("Round Start: Reduce
## stacks by 1. At 0: The Obsidian Tyrant uses Firestorm this round"; "Self destruct should still be
## a countdown, but in the same way as firestorm").

const L := Face.Reach.DIRECT


func _mech(name: String, shield: int = 0, hull: int = 100) -> Unit:
	var u := Unit.mech(0, name, Vector2i.ZERO)
	u.shield = shield
	u.shield_max = shield
	u.hull = hull
	u.hull_max = hull
	u.die = Die.single(Face.attack(1, L))
	return u


func _fight(mechs: Array, foes: Array) -> Skirmish:
	var sk := Skirmish.new(1)
	for m in mechs:
		sk.add_mech(m)
	sk.add_foes(foes)
	sk.begin()
	return sk


func test_a_doom_strikes_at_the_end_of_its_frames_second_turn_for_its_own_number() -> void:
	var u := _mech("A", 0, 100)
	var foe := Foe.make("revenant", 300, 1)
	var sk := _fight([u], [foe])
	Effects.stack(u, Effects.STATUS["knell"], Effects.SKIRMISH, "foe:revenant", 2, Effects.DECAY_NONE)
	var blow := int(Effects.STATUS["knell"]["blow"])
	var hull := u.hull
	sk._doom_mechs()
	assert_eq(Effects.stacks_of(u, "knell"), 1, "its turn's end takes a stack")
	assert_eq(u.hull, hull, "and nothing strikes yet")
	sk._doom_mechs()
	assert_false(Effects.has(u, "knell"), "the last stack goes")
	assert_eq(hull - u.hull, blow, "and strikes for its own number")
	assert_true(sk.ablations.any(func(a) -> bool: return str(a.get("doom", "")) == "knell"), "landed with the turn's end, for the screen to show before the foes' turn")


func test_a_doom_is_a_hit_a_barrier_negates_and_a_ward_turns_its_move_away() -> void:
	var u := _mech("A", 0, 100)
	var foe := Foe.make("revenant", 300, 1)
	var sk := _fight([u], [foe])
	Effects.stack(u, Effects.STATUS["omen"], Effects.SKIRMISH, "foe:revenant", 1, Effects.DECAY_NONE)
	Effects.grant_buff(u, "barrier", 1, "test", sk.round)
	var hull := u.hull
	sk._doom_mechs()
	assert_eq(u.hull, hull, "a Barrier negates the doom's hit")
	assert_false(Effects.has(u, "barrier"), "and is removed")
	Effects.grant_buff(u, "ward", 1, "test", sk.round)
	foe.action = {"id": "omen", "name": "Omen", "kind": "debuff", "effect": "doom", "doom": "omen", "value": 2, "weight": 1, "text": ""}
	sk._foe_acts(foe, sk.mechs[0])
	assert_false(Effects.has(u, "omen"), "a Ward turns the doom away as it is laid")


# ---------------------------------------------------------------- never onto a doom still standing
# Ryan, 20 December, of the Reaper: "The reaper shouldn't try to give a unit with knell more
# knell. It just prolongs the timer." Narrowed on his word of 22 December ("Narrow the reaper
# rule"): a last stack strikes as its Frame's turn ends, so a doom laid after it prolongs nothing."

## A foe with a doom of its own and a plain blow.
func _doomer(doom: String = "knell") -> Foe:
	var f := Foe.make("doomer", 500, 1)
	f.actions = [{"id": "doom", "name": "Doom", "kind": "debuff", "effect": "doom", "doom": doom, "value": 2, "weight": 1, "text": ""}, Foe.basic_action()]
	return f


func _ids(list: Array) -> Array:
	return list.map(func(x): return str(x.get("id", "")))


func _lay(u: Unit, n: int, doom: String = "knell") -> void:
	Effects.stack(u, Effects.STATUS[doom], Effects.SKIRMISH, "foe:doomer", n, Effects.DECAY_NONE)


func test_a_doom_is_not_announced_while_it_would_stand_on_every_frame_in_reach() -> void:
	var a := _mech("A")
	var b := _mech("B")
	var foe := _doomer()
	var seer := _doomer("omen")
	var sk := _fight([a, b], [foe, seer])
	sk.start_round()
	foe.last_special = ""
	seer.last_special = ""
	assert_true(_ids(sk.legal_actions(foe, [])).has("doom"), "both free of it: the doom is open")
	_lay(a, 2)
	assert_true(_ids(sk.legal_actions(foe, [])).has("doom"), "one carries it: open, for the other")
	_lay(b, 1)
	assert_true(_ids(sk.legal_actions(foe, [])).has("doom"), "the other on its last stack, which strikes before the doom lands: open")
	assert_true(sk.doom_free(foe, foe.actions[0], []).size() == 1 and sk.doom_free(foe, foe.actions[0], [])[0].unit == b, "for that Frame alone")
	sk._foes_turn = true
	assert_false(_ids(sk.legal_actions(foe, [])).has("doom"), "in the foes' turn that stack has had its turn's end and stands: shut")
	sk._foes_turn = false
	_lay(b, 1)
	assert_false(_ids(sk.legal_actions(foe, [])).has("doom"), "two on each: shut")
	assert_eq(_ids(sk.legal_actions(foe, [])), ["attack"], "and the blow stands in for it")
	assert_true(_ids(sk.legal_actions(seer, [])).has("doom"), "another doom is its own: an Omen is open on Frames that carry Knell")


func test_a_doom_is_aimed_at_a_frame_free_of_it_exposed_or_not() -> void:
	var a := _mech("A")
	var b := _mech("B")
	var c := _mech("C")
	var foe := _doomer()
	var sk := _fight([a, b, c], [foe])
	sk.start_round()
	foe.action = foe.actions[0]
	_lay(a, 2)
	Effects.grant_for_rounds(a, Effects.STATUS["exposure_mech"], "test", sk.round + 1)
	var seen := {}
	for i in range(40):
		var t := sk._pick_mech_target(foe, [], [])
		seen[t.unit.display_name] = true
	assert_eq(seen.keys().size(), 2, "drawn level between the two free of it: %s" % str(seen.keys()))
	assert_false(seen.has("A"), "never the Frame that carries it, though it stands Exposed")
	foe.action = foe.actions[1]
	assert_eq(sk._pick_mech_target(foe, [], []).unit, a, "a blow still turns on the Exposed Frame")
	_lay(b, 2)
	_lay(c, 2)
	foe.action = foe.actions[0]
	assert_true(sk._pick_mech_target(foe, [], []) != null, "a doom that came another way and finds it standing on every Frame picks as any move")


func test_two_foes_never_lay_one_doom_on_one_frame_in_a_round() -> void:
	var a := _mech("A")
	var b := _mech("B")
	var first := _doomer()
	var second := _doomer()
	var seer := _doomer("omen")
	var sk := _fight([a, b], [first, second, seer])
	sk.start_round()
	first.action = first.actions[0]
	first.target = sk.mechs[0]
	second.action = second.actions[0]
	second.last_special = ""
	seer.last_special = ""
	var free := sk.doom_free(second, second.action, [first])
	assert_true(free.size() == 1 and free[0].unit == b, "the first's Knell out on A leaves the second B alone")
	b.hull = 0
	assert_false(_ids(sk.legal_actions(second, [first])).has("doom"), "with B gone the second announces none")
	assert_true(_ids(sk.legal_actions(seer, [first])).has("doom"), "while an Omen may still go on A")
	# Over whole fights: no doom on a Frame that carries it, and never two of one doom on one Frame.
	for seed in range(1, 9):
		var s2 := Skirmish.new(seed)
		for n in ["A", "B", "C"]:
			s2.add_mech(_mech(n, 0, 5000))
		s2.add_foes([_doomer(), _doomer(), _doomer()])
		s2.begin()
		var laid := 0
		for r in range(8):
			s2.start_round()
			var picked: Array = []
			for f in s2.field_foes():
				if Foe.doom_of(f.action).is_empty():
					continue
				assert_true(Effects.stacks_of(f.target.unit, "knell") <= 1, "seed %d round %d: never onto a doom that would still stand" % [seed, r + 1])
				assert_false(picked.has(f.target), "seed %d round %d: never two on one Frame" % [seed, r + 1])
				picked.append(f.target)
			laid += picked.size()
			s2.end_round()
		assert_true(laid >= 3, "seed %d: and the doom is still announced (%d in eight rounds)" % [seed, laid])


## The pick is smart as it is made and never after: a doom whose Frame falls before it acts goes
## on the next in line, carrying it or not (Its target's rule: "whatever its move's word").
func test_a_doom_picked_again_as_it_acts_takes_the_next_in_line() -> void:
	var a := _mech("A")
	var b := _mech("B")
	var c := _mech("C")
	var foe := _doomer()
	var sk := _fight([a, b, c], [foe])
	sk.start_round()
	foe.action = foe.actions[0]
	foe.target = sk.mechs[0]
	_lay(b, 2)
	a.hull = 0
	assert_eq(sk._repick(foe).unit, b, "the next in line, though it carries the doom")


# ---------------------------------------------------------------- the round preview
# Ryan, 21 December: "I think the knell clarity was just the fact that it said "3" knell stacks in
# the preview." A doom's last stack strikes as its Frame's turn ends, before the foes' turn, so a
# doom laid on that Frame then lands on none.

## A status's stacks in a set of modifiers (Effects.landed's).
func _stacks_in(mods: Array, id: String) -> int:
	var n := 0
	for m in mods:
		if m.id == id:
			n += m.stacks
	return n


func test_the_round_preview_lands_a_doom_on_what_the_turns_end_leaves_of_it() -> void:
	var a := _mech("A", 0, 500)
	var b := _mech("B", 0, 500)
	var foe := _doomer()
	var sk := _fight([a, b], [foe])
	sk.start_round()
	foe.action = foe.actions[0]
	foe.target = sk.mechs[0]
	_lay(a, 1)
	var coming: Dictionary = sk.preview_round()["mechs"][0]["coming"]
	assert_eq([int(coming["knell"]["stacks"]), int(coming["knell"].get("at", -1))], [2, 2], "its last stack strikes as the turn ends, so the 2 land on none")
	assert_eq(_stacks_in(Effects.landed(a, coming), "knell"), 2, "the chip a fresh 2, never 3")
	var hull := a.hull
	sk.end_round()
	assert_eq([hull - a.hull, Effects.stacks_of(a, "knell")], [int(Effects.STATUS["knell"]["blow"]), 2], "as the round plays it: the strike, then a fresh 2")
	# A stack still standing as it lands: the 2 on the 1 the turn's end left.
	sk.start_round()
	foe.action = foe.actions[0]
	foe.target = sk.mechs[0]
	coming = sk.preview_round()["mechs"][0]["coming"]
	assert_eq(int(coming["knell"].get("at", -1)), 3, "2 less the turn's stack, then 2 more: 3")
	assert_eq(_stacks_in(Effects.landed(a, coming), "knell"), 3, "never 4")
	sk.end_round()
	assert_eq(Effects.stacks_of(a, "knell"), 3, "as the round plays it")
	# A doom laid on a Frame free of it adds to nothing: no count of its own to land on.
	sk.start_round()
	foe.action = foe.actions[0]
	foe.target = sk.mechs[1]
	coming = sk.preview_round()["mechs"][1]["coming"]
	assert_false((coming["knell"] as Dictionary).has("at"), "nothing stood of it and nothing changed: its stacks are what it lands at")


func test_the_pilgrims_knife_opens_after_its_approach_and_is_its_only_move_after() -> void:
	var db := ContentDB.load_default()
	var pilgrim := db.make_foe("pilgrim")
	var sk := _fight([_mech("A", 0, 500)], [pilgrim])
	var n := Effects.stacks_of(pilgrim, "approach")
	assert_true(n > 0, "it opens the fight with its Approach: %d" % n)
	var knife := "chefs_knife"
	assert_false(sk.legal_actions(pilgrim).any(func(a) -> bool: return str(a.get("id", "")) == knife), "the knife is shut while a stack stands")
	sk.start_round()
	for i in range(n):
		sk.end_round()
		sk.start_round()
	assert_false(Effects.has(pilgrim, "approach"), "a stack a move it made: done after %d" % n)
	var legal := sk.legal_actions(pilgrim)
	assert_eq(legal.size(), 1, "one move open")
	assert_eq(str(legal[0].get("id", "")), knife, "the knife, its only move after")


## A content foe's move by its id, alone on its list.
func _only(foe: Foe, id: String) -> Dictionary:
	for a in foe.actions:
		if str(a.get("id", "")) == id:
			foe.actions = [a]
			foe.action = a
			return a
	return {}


func test_a_move_that_wound_up_lands_the_round_it_is_announced() -> void:
	var db := ContentDB.load_default()
	var needler := db.make_foe("great_needler")
	var volley := _only(needler, "thousand_needles")
	assert_false(volley.is_empty(), "the Great Needler's Thousand Needles")
	assert_true(Foe.countdown_of(volley) == 0 and not Foe.climbs(volley), "no count of its own, and no climb")
	var u := _mech("A", 0, 500)
	var sk := _fight([u], [needler])
	sk.start_round()
	assert_false(needler.counting(), "nothing counts")
	var hull := u.hull
	sk.end_round()
	assert_eq(hull - u.hull, needler.damage_of(volley), "it landed the round it was announced")


func test_the_lancers_jump_climbs_and_hits_the_next_turn() -> void:
	var db := ContentDB.load_default()
	var lancer := db.make_foe("lancer")
	var jump := _only(lancer, "jump")
	assert_true(Foe.climbs(jump), "the Jump climbs")
	var u := _mech("A", 0, 500)
	var sk := _fight([u], [lancer])
	sk.start_round()
	var hull := u.hull
	sk.end_round()
	assert_eq(u.hull, hull, "the round it is announced it leaves the ground, landing nothing")
	assert_true(Effects.has(lancer, "aloft"), "Aloft")
	sk.start_round()
	sk.end_round()
	assert_eq(hull - u.hull, lancer.damage_of(jump), "and comes down on the next")
	assert_false(Effects.has(lancer, "aloft"), "on the ground again")


func test_the_balloons_self_destruct_counts_down_once_it_is_hurt() -> void:
	var db := ContentDB.load_default()
	var balloon := db.make_foe("balloon")
	var burst: Dictionary = {}
	for a in balloon.actions:
		if str(a.get("id", "")) == "self_destruct":
			burst = a
	var n := Foe.countdown_of(burst)
	assert_true(n > 0, "its Self-Destruct comes by a Countdown: %d" % n)
	var sk := _fight([_mech("A", 0, 900), _mech("B", 0, 900)], [balloon])
	sk.start_round()
	assert_false(balloon.counting(), "whole, nothing counts (its condition, below half)")
	sk.end_round()
	balloon.hp = maxi(1, balloon.hp_max / 2 - 1)
	sk.start_round()
	assert_true(balloon.counting() and balloon.charge == n, "hurt, the count begins at its number")
	assert_ne(str(balloon.action.get("id", "")), "self_destruct", "and it acts as ever meanwhile")
	for i in range(n):
		sk.end_round()
		if not balloon.alive():
			break
		sk.start_round()
	assert_true(balloon.uses_count(), "at 0 it uses Self-Destruct this round")
	sk.end_round()
	assert_false(balloon.alive(), "and bursts")


func test_the_firestorm_counts_from_its_queens_fall_while_the_tyrant_acts() -> void:
	var db := ContentDB.load_default()
	var tyrant := db.make_foe("obsidian_tyrant")
	var storm: Dictionary = {}
	for a in tyrant.actions:
		if str(a.get("id", "")) == "firestorm":
			storm = a
	var n := Foe.countdown_of(storm)
	assert_true(n > 0, "the Firestorm comes by a Countdown: %d" % n)
	var queen := db.make_foe("saurian_queen")
	var sk := _fight([_mech("A", 0, 900), _mech("B", 0, 900)], [tyrant, queen])
	sk.start_round()
	assert_false(tyrant.counting(), "nothing counts while its queen stands (its condition, part_fallen)")
	sk.end_round()
	queen.hp = 0
	sk._turn_death_check()
	assert_eq(sk.parts_down(tyrant), 1, "the queen fallen")
	sk.start_round()
	assert_true(tyrant.counting(), "its queen fallen, the count begins")
	assert_eq(tyrant.charge, n, "at the Firestorm's count")
	assert_ne(str(tyrant.action.get("id", "")), "firestorm", "and the Tyrant acts as ever meanwhile")
	for i in range(n):
		sk.end_round()
		sk.start_round()
	assert_eq(tyrant.charge, 0, "a stack each Round Start after")
	assert_true(tyrant.uses_count(), "at 0 the Tyrant uses Firestorm this round")
	var fills: Dictionary = {"countdown": {"N": tyrant.charge, "sprite": tyrant.display_name, "move": str(storm.get("name", ""))}}
	var tip := KeywordTip.filled("countdown", str(db.vocabulary["countdown"]["codex"]), fills)
	assert_true(tip.contains("At 0 stacks: %s uses %s this round." % [tyrant.display_name, str(storm.get("name", ""))]), "and the tip says so, by name: %s" % tip)
	var bomb := KeywordTip.filled("countdown", str(db.vocabulary["countdown"]["codex"]), {"countdown": {"N": 0, "sprite": "the Balloon", "move": "Self-Destruct"}})
	assert_true(bomb.contains("At 0 stacks: The Balloon uses Self-Destruct this round."), "a name with no article takes one, capitalised where the line opens: %s" % bomb)
	assert_true(KeywordTip.filled("countdown", str(db.vocabulary["countdown"]["codex"]), {}).contains("At 0 stacks: The Sprite uses the move this round."), "the list's tip names neither")
