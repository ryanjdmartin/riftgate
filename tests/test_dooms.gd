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
	assert_true(sk.turn_end_of("doom").any(func(a) -> bool: return str(a["status"]) == "knell" and int(a["n"]) == blow), "landed with the turn's end, for the screen to show before the foes' turn")
	assert_eq(sk.turn_end.map(func(st: Dictionary) -> String: return str(st["kind"])), ["doom_tick", "doom"], "the stack going and the strike, each its own step, in order")
	assert_eq(int(sk.turn_end[0]["left"]), 1, "the stack going leaves its count on record, for its chip")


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
