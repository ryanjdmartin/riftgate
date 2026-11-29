extends TestCase

## The countdown's rework (Ryan, 29 November: the countdown "as such a ubiquitous thing" is "UI
## clutter", "hand-holding" and "takes away an avenue of player mastery"; kept where thematic and
## "REALLY lethal"): a doom a Sprite lays on a Frame, ticking down at the end of the Frame's turn
## and striking at the end of its second ("Two stacks, leaves you two turns to deal with it, maybe
## risking a reboot, and on the end of turn 2 it strikes with an animation, then the enemies take
## their turns"); the Pilgrim's Approach, unlocking its knife ("a countdown to UNLOCK it's stab
## move. After which it can stab as much as it wants"); the moves that wound up, landing as
## announced (his: "every turn taken off by the enemy is a significant chunk of the fight played in
## complete safety"); and the Firestorm's Countdown, run at Round Start while the Tyrant acts ("Round
## Start: Reduce stacks by 1. At 0: The Obsidian Tyrant uses Firestorm this round").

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


func test_a_move_that_wound_up_lands_the_round_it_is_announced() -> void:
	var db := ContentDB.load_default()
	var lancer := db.make_foe("lancer")
	var jump: Dictionary = {}
	for a in lancer.actions:
		if str(a.get("id", "")) == "jump":
			jump = a
	assert_false(jump.is_empty(), "the Lancer's Jump")
	assert_eq(Foe.countdown_of(jump), 0, "no count of its own")
	lancer.actions = [jump]
	lancer.action = jump
	var u := _mech("A", 0, 500)
	var sk := _fight([u], [lancer])
	sk.start_round()
	assert_false(lancer.counting(), "nothing counts")
	assert_eq(str(lancer.action.get("id", "")), "jump", "its Jump announced")
	var hull := u.hull
	sk.end_round()
	assert_eq(hull - u.hull, lancer.damage_of(jump), "and landed that round")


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
	assert_true(tip.contains("At 0: %s uses %s this round." % [tyrant.display_name, str(storm.get("name", ""))]), "and the tip says so, by name: %s" % tip)
	assert_true(KeywordTip.filled("countdown", str(db.vocabulary["countdown"]["codex"]), {}).contains("At 0: The Sprite uses the move this round."), "the list's tip names neither")
