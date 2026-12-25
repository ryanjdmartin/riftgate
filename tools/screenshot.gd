extends SceneTree

## Renders a scene into a 720x1280 offscreen viewport and saves a PNG. Needs a window
## (not headless) because the dummy renderer produces no pixels.
##   godot --path . --resolution 360x640 -s tools/screenshot.gd -- res://game/skirmish/skirmish_screen.tscn out.png [pose]
## Poses put the skirmish screen into a state before the capture: codex (a foe's entry), pair
## and pair_spread (a Gel's halves in its slot, and a Spread held over them; RIFTGATE_FOES=gel:2,goblin:3),
## mechcodex, hold (the second die's readout; RIFTGATE_HOLD_ENTRY=<place> picks the entry
## showing), mechhold and foehold (the first machine's and the first foe's codex, as a hold opens it), mechtap and
## foetap (their readouts, as a tap opens them; RIFTGATE_RHINO_TAP=mech|foe does the same in the rhino pose), confirm (the
## end-turn question), lock, rage (the Nemesis raging, its die all Knuckles of Fury), heat (Ablating and
## Scorched on the first machine), foeheat (heat's red-orange beside the enemy's violet on three foes' chips), repick (a foe whose machine falls before it acts, a second
## arrow dashed to the machine it will strike), columns (every foe aimed at the machine nearest its column, every arrow on).

var _frames := 0
var _vp: SubViewport
var _out := "screenshot.png"
var _pose := ""
var _node: Node
var _window := false
var _taps: PackedStringArray = []   # RIFTGATE_SHOT_TAP's, still to come


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := "res://game/skirmish/skirmish_screen.tscn"
	if args.size() >= 1:
		scene_path = args[0]
	if args.size() >= 2:
		_out = args[1]
	if args.size() >= 3:
		_pose = args[2]
	# RIFTGATE_SHOT_TAP="HANGAR,INVENTORY,#2" taps each in turn once the pose stands: the button, the
	# tile or the card that wears the word, the topmost where two do, or by "#n" the page's nth tile.
	_taps = OS.get_environment("RIFTGATE_SHOT_TAP").split(",", false)
	_vp = SubViewport.new()
	# RIFTGATE_SHOT_H=1616 renders at a taller phone's height (with RIFTGATE_SAFE=top,bottom
	# for its safe bands): the phone's layout on the Mac.
	var shot_h := OS.get_environment("RIFTGATE_SHOT_H")
	var design := Vector2i(720, int(shot_h) if not shot_h.is_empty() else 1280)
	# RIFTGATE_SHOT_SCALE=1.5 renders the design at a phone's pixel density (a 1080-wide
	# phone is 1.5 design pixels per device pixel), the way the window's canvas_items stretch
	# does on the device: the PNG comes out that many times larger, and shows how text and
	# textures survive the scale.
	var scale_env := OS.get_environment("RIFTGATE_SHOT_SCALE")
	if not scale_env.is_empty():
		var s := float(scale_env)
		_vp.size = Vector2i(int(design.x * s), int(design.y * s))
		_vp.size_2d_override = design
		_vp.size_2d_override_stretch = true
	else:
		_vp.size = design
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.gui_embed_subwindows = true   # a popup (the colour picker) drawn inside the capture, as the phone embeds it
	# RIFTGATE_SHOT_WINDOW=1 skips the SubViewport and puts the scene in the window itself,
	# so the capture goes through the project's own stretch and font oversampling, the way
	# the phone does: run with --resolution 1080x1920 for a 1080 phone's density.
	_window = OS.get_environment("RIFTGATE_SHOT_WINDOW") == "1"
	if not _window:
		root.add_child(_vp)
	LoadingScreen.at_once = _pose != "loading"   # a pose builds a screen and acts on it in one frame, so nothing waits under a cover
	var scene: PackedScene = load(scene_path)
	if scene == null:
		push_error("cannot load %s" % scene_path)
		quit(2)
		return
	_node = scene.instantiate()
	if _window:
		root.add_child(_node)
	else:
		_vp.add_child(_node)
	process_frame.connect(_tick)


func _apply_pose() -> void:
	if _pose.is_empty():
		return
	if _node is BattleScreen:
		_apply_battle_pose()
		return
	if _node is GauntletScreen:
		_apply_gauntlet_pose()
		return
	if _node is CampaignScreen:
		_apply_campaign_pose()
		return
	if _node is MainMenu:
		_apply_menu_pose()
		return
	if not (_node is SkirmishScreen):
		return
	var s: SkirmishScreen = _node
	match _pose:
		"codex":
			s._on_foe_held(s._foe_view_for(s.sk.front[0]))
		"mechcodex":
			s._on_mech_held(0)
		"termtip":
			# A term's tip (30 October): the first machine's codex, then the first term its passive
			# names opened as a tap on it opens it, once the plate has laid out (RIFTGATE_TEAM
			# chooses the machine).
			s._on_mech_held(0)
			_later(2, func() -> void:
				var r: EntryReadout = s._codex._passives
				if not r._hits.is_empty():
					r.open_tip(r._hits[0]["terms"], r._hits[0]["rect"]))
		"pair", "pair_spread":
			# The Gel's pair (26 October): the first Gel on the front falls and its halves stand
			# in its slot (RIFTGATE_FOES=gel:2,goblin:3); pair_spread holds a Spread weapon over
			# the formation, the pair bracketed as one slot.
			var db := ContentDB.load_default()
			s.sk.foe_factory = func(id: String) -> Foe: return db.make_foe(id)
			for f in s.sk.field_foes():
				if f.content_id == "gel" and f.rank == 0:
					f.hp = 0
					break
			s.sk._clear_dead()
			if _pose == "pair_spread":
				s.sk.mechs[0].die = Die.single(Face.attack(3, Face.Reach.DIRECT, Face.Keyword.CLEAVE))
				s.sk.mechs[0].face_index = 0
				s._drag_from = 0
			s._refresh()
		"hold":
			# The second machine's die read, a tap (its readout). RIFTGATE_HOLD_ENTRY=<place> (from
			# 1) shows that entry of its die first, to read any piece's (with RIFTGATE_TEAM to
			# choose the machine).
			var at := int(OS.get_environment("RIFTGATE_HOLD_ENTRY")) - 1
			if at >= 0 and at < s.sk.mechs[1].die.faces.size():
				s.sk.mechs[1].face_index = at
				s._refresh()
			s._on_die_tapped(1)
		"mechhold":
			s._on_mech_held(0)
		"foehold":
			s._on_foe_held(s._foe_view_for(s.sk.front[0]))
		"mechtap":
			# The first machine's readout, a tap (its gauges with the round's change, its chips).
			s._open_pop({"mech": 0})
		"foetap":
			# The first front foe's readout, a tap (its HP with the round's change, its chips, its intent).
			s._open_pop({"foe": s.sk.front[0]})
		"confirm":
			s._on_end_turn()
		"lock":
			s._toggle_lock(0)
		"reboot":
			# The reboot (13 November; the rule since 15 November): the first machine past
			# its maximum, the second's shield broken, the third rebooting, the first die read, and
			# REBOOT at rest at the row's right end, REROLL at its left.
			var hot: Skirmish.MechState = s.sk.mechs[0]
			hot.heat = hot.heat_max + 4
			if s.sk.mechs.size() > 1:
				s.sk.mechs[1].unit.shield = 0
				s.sk._note_break(s.sk.mechs[1])
			if s.sk.mechs.size() > 2:
				s.sk.reboot_mech(2)
			s._refresh()
			s._on_die_tapped(0)
		"rebootdrag":
			# A die in hand over REBOOT (14 November; run with RIFTGATE_REBOOT=1): the control lit
			# as the die's target and filled under it.
			s._on_drag_started(0)
			s._on_drag_moved(s._reboot_btn.get_global_rect().get_center())
		"dieview":
			# A die's hold (23 November, a double-tap until 5 December): the whole die at its live numbers, the one showing marked.
			s._open_die_view(0)
		"powers":
			# The commander's powers used (3 December; RIFTGATE_POWERS picks them, lock_in,feint for
			# a die locked in and the ranks traded): the first on the first die, the second on the
			# second, each slot dark with its rounds left; one aimed at a Sprite on the first it may
			# land on, a Decoy turning it on its first Frame, one over the whole field on any Sprite.
			for k in range(s.sk.powers.size()):
				var i := k if k < s.sk.mechs.size() else 0
				var foes: Array = []
				for foe in s.sk.field_foes():
					if s.sk.power_aims_foe(k, foe):
						foes.append(foe)
				if not foes.is_empty():
					var frames: Array = s.sk.lure_frames(k, foes[0])
					s.use_power(k, int(frames[0]) if Commander.target_of(s.sk.powers[k]) == "lure" else -1, foes[0])
				elif s.sk.power_aims(k, i):
					var asks := s.sk.power_choices(k, i)
					s.use_power(k, i, asks[0] if not asks.is_empty() else null)
				elif s.sk.can_use_power(k):
					s.use_power(k, -1)
		"poweraim":
			# A power in hand over the second die (3 December): its slot lit, the dice it may land on
			# bracketed, the aim locked on the die under the finger.
			s._on_power_drag_started(0)
			s._on_power_drag_moved(s._dice[1].get_global_rect().get_center())
		"powerpick":
			# A power that asks, let go on the first die (RIFTGATE_POWERS=direct_order): its chooser
			# of the die's components open over the tray.
			s._on_power_drag_started(0)
			s._on_power_drag_ended(s._dice[0].get_global_rect().get_center())
		"powerfoe", "powerwait":
			# A power aimed at a Sprite in hand over the first it may land on (RIFTGATE_POWERS=paint_target
			# or decoy): the Sprites it may land on lit, the aim locked on the one under the finger; or
			# ("powerwait", RIFTGATE_POWERS=decoy) let go there, the aim pinned on it and the Frames the
			# Decoy may turn it on lit, waiting on a tap.
			s._on_power_drag_started(0)
			var lit := s._power_foes()
			if not lit.is_empty():
				var fv := s._foe_view_for(lit[0])
				var at := fv.get_global_transform() * fv.drawing_rect().get_center()
				if _pose == "powerwait":
					s._on_power_drag_ended(at)
				else:
					s._on_power_drag_moved(at)
		"powerread":
			# A tap on the first power's slot: its readout over the row.
			s._on_power_tapped(0)
		"aim", "aimfree":
			# A die in hand (22 November): the die stays in its tray, the crosshair on the first
			# foe ("aim", locked, the die reading what it deals there) or in the open sky
			# ("aimfree"), a dashed tether between them.
			s._on_drag_started(1)
			var fv := s._foe_view_for(s.sk.front[0])
			var at := fv.get_global_transform() * fv.drawing_rect().get_center() if _pose == "aim" else Vector2(s.size.x * 0.55, s.size.y * 0.2)
			s._on_drag_moved(at)
		"touch":
			# The first die lit as its tap waits out the double-tap window (30 October).
			s._dice[0]._tap_due = 1.0e12
			s._dice[0].queue_redraw()
		"swaphome":
			# A Swap waiting on its first target, its crosshair pinned there, then a tap on nothing
			# setting it back (30 October): RIFTGATE_SHOT_FRAME=2 catches it pinned.
			var ms: Skirmish.MechState = s.sk.mechs[0]
			ms.die.faces[ms.face_index] = Face.from_dict({"kind": "attack", "reach": "indirect", "power": 0, "swaps": true})
			s._refresh()
			_later(1, func() -> void:
				s._begin_second(0, s.sk.targets_for(0)[0])
				_later(2, func() -> void: s._send_second_home()))
			s._toggle_all_arrows(true)
		"acquire":
			# The display locking onto every intent, mid-collapse (RIFTGATE_SHOT_FRAME=10).
			s._acquire_intents()
		"groundtear":
			# The corrupted side's tear, caught as it fires: the backdrop's clock is set just
			# past the first firing time (RIFTGATE_SHOT_FRAME=4).
			s._bg._t = TearLayer.fire_time() + 0.03
		"feed_scanbox", "feed_databox", "feed_readout", "feed_levels", "feed_recalc", "feed_wobble", "feed_tear", "feed_signal":
			# One of the feed's analysis events, started now (RIFTGATE_SHOT_FRAME=20 for the
			# boxes, 8 for the tear, the signal drop and the recalculation).
			s._fx.force(_pose.trim_prefix("feed_"))
		"keywords":
			s._open_menu()
			s._menu._show_page("keywords")   # as the menu's KEYWORDS opens it
		"menu", "settings", "quit", "trials":
			s._open_menu()
			if _pose != "menu":
				s._menu._show_page(_pose)
		"strike":
			# Spend the first mech's face on the first front foe: the attack animation plays, a
			# strike at a time (RIFTGATE_SHOT_FRAME catches a burst between its blows), the entry
			# RIFTGATE_HOLD_ENTRY=<place> names showing first (RIFTGATE_TEAM=skua and its Flechette Pod).
			var place := int(OS.get_environment("RIFTGATE_HOLD_ENTRY")) - 1
			if place >= 0 and place < s.sk.mechs[0].die.faces.size():
				s.sk.mechs[0].face_index = place
				s._refresh()
			var foe: Foe = s.sk.front[0]
			s._use_die(0, foe)
		"plaque":
			# The other world's window announcing a foe's named move (RIFTGATE_SHOT_FRAME=20,
			# past its fade-in).
			s._announce("Self-Destruct")
		"lure_all":
			# The lure-all's forecast (22 October): the first machine whose die carries a Lure over
			# every foe shows that entry, hot enough to fire, dragged over a foe for the turned
			# foes' dashed arrows and the gauges. With none on the team, the content's first
			# lure-all (the Shift Whistle) takes the first machine's first entry.
			var at_i := -1
			var at_k := -1
			for i in range(s.sk.mechs.size()):
				var dm: Skirmish.MechState = s.sk.mechs[i]
				for k in range(dm.die.faces.size()):
					var df: Face = dm.die.faces[k]
					if at_i < 0 and df.reaches_all and df.has(Face.Keyword.LURE):
						at_i = i
						at_k = k
			if at_i < 0:
				var db := ContentDB.load_default()
				for cid in db.components:
					var comp: Dictionary = db.components[cid]
					if str(comp.get("status", "")) == "planned":
						continue
					var lf := db.build_face(comp.get("face", {}))
					if lf.reaches_all and lf.has(Face.Keyword.LURE):
						lf.component = str(cid)
						for t in comp.get("tags", []):
							lf.tags.append(str(t))
						s.sk.mechs[0].die.faces[0] = lf
						at_i = 0
						at_k = 0
						break
			if at_i >= 0:
				var ms: Skirmish.MechState = s.sk.mechs[at_i]
				ms.face_index = at_k
				ms.heat = maxi(ms.heat, 40)
				s._refresh()
				s._on_drag_started(at_i)
				var over: Control = s._foe_view_for(s.sk.front[0])
				s._on_drag_moved(over.get_global_rect().get_center())
		"rage":
			# The Nemesis's Rage (23 November): every machine with a rage form at its heat maximum and
			# raging, its chip up and its die all Knuckles of Fury.
			for ms in s.sk.mechs:
				if ms.alive() and not Effects.rage_piece(ms.unit).is_empty():
					ms.heat = maxi(ms.heat, ms.heat_max)
					s.sk._rage_opens(ms)
					ms.face_index = s.sk._roll(ms)
			s._refresh()
		"repick":
			# The round preview's settled re-pick (26 October): the first machine falls to the first
			# front foe's blow, so the second, aimed at it too, strikes the pick it will make; every
			# arrow on, both intents solid and the second foe's spill dashed to that machine.
			s.sk.mechs[0].unit.shield = 0
			s.sk.mechs[0].unit.hull = 1
			var foes := s.sk.field_foes()
			for i in range(mini(2, foes.size())):
				for a in foes[i].actions:
					if Foe.is_attack_action(a):
						foes[i].action = a   # a blow, not a howl
						break
				foes[i].target = s.sk.mechs[0]
			s._toggle_all_arrows(true)
			s._refresh()
		"columns":
			# One column's two arrows apart (Ryan, 9 November: two foes of one column at the machine
			# below blended): every foe aimed at the machine nearest its column, its blow drawn, every
			# arrow on (RIFTGATE_FOES=goblin:4,mandragora:4 fills both ranks).
			for foe in s.sk.field_foes():
				for a in foe.actions:
					if Foe.is_attack_action(a):
						foe.action = a
						break
				foe.target = s.sk.mechs[clampi(foe.column - (s.sk.columns - s.sk.mechs.size()) / 2, 0, s.sk.mechs.size() - 1)]
			s._toggle_all_arrows(true)
			s._refresh()
		"chips":
			# Every unit crowded with chips (Ryan, 2 November: "chips can go off the sides of the
			# screen ... Need to wrap rows ... space for 2-3 rows of chips under the player units"):
			# seven statuses on each machine and five on each foe, so the rows wrap at the unit's
			# width and the third row under a machine shows its room.
			for ms in s.sk.mechs:
				var u: Unit = ms.unit
				for st in ["ablating_mech", "scorched", "primed", "overcharged", "braced", "phased", "cryoed"]:
					if Effects.STATUS.has(st):
						Effects.stack(u, Effects.STATUS[st], Effects.SKIRMISH, "shot", 2)
			for foe in s.sk.field_foes():
				for id in ["ablating", "brittled", "shocked", "cryoed", "vitriol"]:
					Effects.stack(foe, Effects.STATUS[id], Effects.SKIRMISH, "mech", 2)
			s._refresh()
		"essence":
			# The Ammit's count and its Tap's buff (12 and 15 November; RIFTGATE_TEAM=ammit,...): every
			# machine that banks a count as foes fall holds seven of it, two stacks of Empowered and
			# Essence Flare, and the first foe carries three stacks of Empowered: the count's chip and
			# the flare's on the machine, and nothing on the foe's Empowered for the hold.
			for ms in s.sk.mechs:
				for count_id in Effects.kill_counts(ms.unit):
					Effects.stack(ms.unit, Effects.STATUS[str(count_id)], Effects.status_scope(Effects.STATUS[str(count_id)]), "mech", 7)
					Effects.stack(ms.unit, Effects.STATUS["overcharged"], Effects.SKIRMISH, "mech", 2)
					Effects.grant_for_rounds(ms.unit, Effects.STATUS["essence_flare"], "shot", s.sk.round)
			var foes := s.sk.field_foes()
			if not foes.is_empty():
				Effects.stack(foes[0], Effects.STATUS["overcharged"], Effects.SKIRMISH, "foe", 3)
			s._refresh()
		"stores":
			# Every machine's own resource row part filled, to judge the rows beside the heat bar
			# (10 November; RIFTGATE_TEAM=badger,nemesis,cassowary,swallowtail, then musk_ox): the
			# Honey Badger's hopper at three loads of four, the
			# Cassowary's Spun Up full, the Swallowtail's Muster a charge and a
			# half, the Musk Ox's magazine two down, and each machine a little hot.
			for ms in s.sk.mechs:
				var u: Unit = ms.unit
				ms.heat = maxi(ms.heat, int(u.heat_max * 0.4))
				if Effects.store_cap(u, "hopper") > 0:
					Effects.add_loads(u, 3)
				var double := Effects.commit_double(u)
				if not double.is_empty():
					Effects.stack(u, Effects.STATUS[str(double["status"])], Effects.SKIRMISH, "mech", int(double["cap"]))
				var rule := Effects.muster_rule(u)
				if not rule.is_empty():
					Effects.stack(u, Effects.STATUS["muster"], Effects.SKIRMISH, "mech", int(int(rule.get("value", 30)) * 1.5))
				if ms.ammo_max > 0:
					ms.ammo = maxi(0, ms.ammo_max - 2)
			s._refresh()
		"rhino":
			# The White Rhino's kit on the field (RIFTGATE_TEAM=white_rhino,...): its Enforcer moved onto
			# the second front foe, which carries Enforced, and the first's pick turned to the Rhino as
			# its field's Lure turns it, so both chips show; a later RIFTGATE_SHOT_FRAME catches the
			# Enforcer out and round its Sprite.
			var rms: Skirmish.MechState = s.sk.mechs[0]
			var held: Foe = s.sk.front[0]
			var marked: Foe = s.sk.front[1]
			s.sk._recall_drone(rms)
			var dm := Effects.make(Effects.STATUS["enforced"], Effects.SKIRMISH, Skirmish.drone_source(rms))
			dm.stacks = 1
			dm.decay = Effects.DECAY_NONE
			Effects.grant(marked, dm)
			held.target = rms
			s._refresh()
			# RIFTGATE_RHINO_TAP=mech opens the Rhino's readout, =foe the marked Sprite's.
			match OS.get_environment("RIFTGATE_RHINO_TAP"):
				"mech":
					s._open_pop({"mech": 0})
				"foe":
					s._open_pop({"foe": marked})
		"heat":
			# A foe's fire on the first machine: Ablating ×2 and Scorched ×1 on its chip row, with
			# Primed beside them, the one other flame a machine wears.
			var u: Unit = s.sk.mechs[0].unit
			Effects.stack(u, Effects.STATUS["ablating_mech"], Effects.SKIRMISH, "shot", 2)
			Effects.stack(u, Effects.STATUS["scorched"], Effects.SKIRMISH, "shot", 1)
			Effects.stack(u, Effects.STATUS["primed"], Effects.SKIRMISH, "shot", 1)
			s._refresh()
		"foeheat":
			# Heat's red-orange beside the enemy's violet on the foes' chip rows, the one place the two
			# sit side by side: Ablating on the first front foe, Brittle on the second, Shocked on the third.
			var ids := ["ablating", "brittled", "shocked"]
			var k := 0
			for foe in s.sk.front:
				if foe == null or k >= ids.size():
					continue
				var st: Dictionary = Effects.STATUS[ids[k]]
				Effects.stack(foe, st, Effects.SKIRMISH, "shot", 1 if ids[k] == "shocked" else 2)
				k += 1
		"swallowed":
			# A foe's swallow on the first machine (30 October, Floraison's): out of the fight for two
			# rounds, drawn as a ghost under a dashed edge, its chip the maw.
			var sw: Unit = s.sk.mechs[0].unit
			Effects.grant_for_rounds(sw, Effects.STATUS["swallowed"], "swallow:0:shot", s.sk.round + 2)
			s.sk.mechs[0].assigned = true
			s._refresh()
		"enemyturn":
			# Thin every shield so the enemy turn breaks some: the replay and shatter play.
			for ms in s.sk.mechs:
				ms.unit.shield = mini(ms.unit.shield, 10)
			s._end_turn_now()
		"rounds", "logfull":
			# A few rounds of events; logfull then opens the whole log, as LOG does.
			for k in range(3):
				s._use_die(0, s.sk.front[0])
				s._end_turn_now()
			if _pose == "logfull":
				s._toggle_log_full()
		"killed":
			# The first foe killed by a big die: its slot cleared, the death ghost mid-flight
			# (RIFTGATE_SHOT_FRAME=14), the foe behind it exposed, every arrow on.
			s.sk.mechs[0].die.faces[s.sk.mechs[0].face_index] = Face.attack(200)
			s._use_die(0, s.sk.front[0])
			s._toggle_all_arrows(true)
		"undo":
			# One die spent on a scratch (3 November): UNDO lit at the bottom row's right end with
			# the one spend it reaches on its badge, the round's bar in the trail over the spend's line.
			s.sk.mechs[0].die.faces[s.sk.mechs[0].face_index] = Face.attack(1)
			s._use_die(0, s.sk.front[0])
			s._undo_from = 0   # the blow's wait skipped: the shot is of the button open
			s._refresh_undo()


## Battle screen poses: select (a mech and its reach), route (two machines' moves planned),
## plan_play (those two played on END TURN), execute (played on EXECUTE, the turn going on),
## endask (END TURN's question while machines can still act), inspect (a pack tapped: its walk and its hold), queue
## (two machines ordered onto two packs: the numbered fights and ENGAGE 1 OF 2), draft (a
## route drawn by hand, about halfway through the move), carry (a
## carrier's route drawn to a stop where its rider cannot land: NO ROOM), hold (a
## pack's readout; boss and ground the others'), bossformation (the boss's formation, its hold), fracture (a Fracture announced), summary (a fight won: the outcome's popup with the fight's summary), rift (the rift's end: the vortex and the boss), shell (the rift's shell, two stretches cracked, or as RIFTGATE_SHOT_CRACKS and RIFTGATE_SHELL_LOOK say), wrecks (a wreck, with RIFTGATE_WRECK_DEBUG=1), codex / foecodex (a machine's or a pack's entry), resolve (one turn
## ended), attack (a fight set up beside a pack), caught (a hunter's forced fight), engage
## (the handover into a fight), bosscontact (the boss's reveal).
func _apply_battle_pose() -> void:
	var s: BattleScreen = _node
	var b := s.battle
	match _pose:
		"select":
			s._on_hex_tapped(b.mechs()[0].pos)
		"route":
			# The first machine in hand with two waypoints laid (22 November): its legs, the first
			# waypoint lit, and its reach drawn again from the second with what is left.
			s._on_hex_tapped(b.mechs()[0].pos)
			for i in range(2):
				var dests: Array = s._map.destinations.keys()
				if not dests.is_empty():
					s._on_hex_tapped(dests[0])
		"hold":
			s._read_unit(b.field.packs()[0])
		"boss":
			s._read_unit(b.boss)
		"ground":
			# Nothing in hand, a tap on the first open water (else ruins): what the ground is.
			var pick := Vector2i(-9999, -9999)
			for want in [BattleMap.Terrain.WATER, BattleMap.Terrain.RUINS]:
				for h in b.field.map.all_hexes():
					if b.field.map.terrain.get(h, -1) == want and b.field.unit_at(h) == null and not b.field.map.is_structure(h):
						pick = h
						break
				if pick != Vector2i(-9999, -9999):
					break
			s._on_hex_tapped(pick)
		"plan_play", "execute":
			# The first machine's move laid, then END TURN, or EXECUTE (the turn going on): the plan
			# playing (RIFTGATE_SHOT_FRAME), or played, at a later frame.
			s._on_hex_tapped(b.mechs()[0].pos)
			var dests: Array = s._map.destinations.keys()
			if not dests.is_empty():
				s._on_hex_tapped(dests[dests.size() / 2])
			if _pose == "execute":
				s._on_main_button()
			else:
				s._on_end_turn()
		"endask":
			# END TURN pressed with every machine still able to act: the question.
			s._on_main_button()
		"summary":
			# A fight won over the battle (Ryan, 9 December): the outcome's popup with its summary,
			# the meter standing, then growing to what the fight pays, the salvage and the
			# Anathema counting up (RIFTGATE_SHOT_FRAME catches it mid-flight).
			var m: Unit = b.mechs()[0]
			var sq: Unit = b.field.packs()[0]
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(sq, n):
					sq.pos = n
					break
			sq.movespeed = 0
			sq.behaviour = "push"
			var sk := b.attack(sq, [m])
			if sk != null:
				s._enter_skirmish(sk, [m], false)
				for f in s._skirmish.sk.field_foes():
					f.hp = 0
				s._skirmish._end_turn_now()
		"inspect":
			# A pack tapped with nothing in hand: its ring lit, every other pack's at rest.
			var sq: Unit = b.field.packs()[0]
			s._on_hex_tapped(sq.pos)
			s._map.scroll_to_unit(sq)
		"hunter":
			# A hunter and its chip (10 November): the first pack a few hexes off the first machine
			# and hunting it, the map looking at the pack: its chip with the machine's small picture
			# and the attack mark, the machine's tag with the hunter's, no ring round either.
			var hsq: Unit = b.field.packs()[0]
			var hm: Unit = b.mechs()[0]
			var best := hsq.pos
			for h in b.field.map.all_hexes():
				if Hex.distance(h, hm.pos) == 4 and b.field.can_stand(hsq, h) and Hex.axial_to_offset(h).y < Hex.axial_to_offset(hm.pos).y:
					best = h
					break
			hsq.pos = best
			hsq.behaviour = "hunt"
			hsq.prey = hm.id
			s._refresh()
			s._map.scroll_to_unit(hsq)
		"draft":
			# A route being drawn by hand: it stops about halfway through the move. The first
			# machine that has such a hex.
			for m in b.mechs():
				s._on_route_drag_started(m)
				s._map._route_drag = m
				var pick := Vector2i(-9999, -9999)
				for h in s._map.destinations.keys():
					var cost := b.field.route_cost(m, b.field.route_to(m, h))
					if cost >= m.movespeed / 2 and cost < m.movespeed:
						pick = h
						break
				if pick != Vector2i(-9999, -9999):
					s._on_route_drag_to(pick)
					s._map.scroll_to_unit(m)
					break
				s._on_route_drag_ended(false)
				s._map._route_drag = null
		"carry":
			# The Swallowtail's block (Ryan, 21 October): the first machine carries, the second
			# rides beside it, the third holds the hex the rider would land on, and the route is
			# drawn two hexes on, over the rider: the landing that fails and the stop marked.
			var ours: Array = [b.mechs()[0], b.mechs()[1], b.mechs()[2]]
			(ours[0] as Unit).grant_passive({"id": "deck", "name": "Deck", "description": "", "effects": [{"trigger": "static", "effect": "carry"}]})
			var near: Array = b.field.map.all_hexes()   # nearest the machines first, away from the packs
			var home: Vector2i = (ours[0] as Unit).pos
			near.sort_custom(func(x, y): return Hex.distance(x, home) < Hex.distance(y, home))
			for c in near:
				var by_pack := false
				for sq in b.field.packs():
					if Hex.distance(sq.pos, c) <= 4:
						by_pack = true
				if by_pack:
					continue
				var done := false
				for d in Hex.DIRECTIONS:
					var line: Array = [c, c + d, c + d * 2, c + d * 3]
					var ok := true
					for k in range(4):
						var h: Vector2i = line[k]
						var o := b.field.unit_at(h) if b.field.map.has(h) else null
						if not b.field.map.has(h) or b.field.map.is_structure(h) or (o != null and not ours.has(o)) \
								or BattleMap.step_cost(b.field.map.terrain[h], (ours[0] as Unit).traits) != BattleMap.STEP:
							ok = false
							break
					if ok:
						(ours[0] as Unit).pos = line[0]
						(ours[1] as Unit).pos = line[1]
						(ours[2] as Unit).pos = line[3]
						s._refresh()
						s._on_route_drag_started(ours[0])
						s._map._route_drag = ours[0]
						s._on_route_drag_to(line[2])
						s._map.scroll_to_unit(ours[0])
						done = true
						break
				if done:
					break
		"north":
			# The rift end of the map, where the other world bleeds in.
			s._map.scroll_to_top()
			s._map.queue_redraw()
		"tune":
			s._toggle_tuner()
		"menu":
			s._open_menu()
		"settings":
			s._open_menu()
			s._menu._show_page("settings")
		"trials":
			# A debug build's TRIALS page (the refit's and the field's dials), to check it fits the glass.
			s._open_menu()
			s._menu._show_page("trials")
		"queue":
			# The fight queue (the long wall brief 7.4): two packs parked beside two machines and
			# each machine ordered onto one, so the map numbers the two fights and the button reads
			# ENGAGE 1 OF 2; the third machine's action pip still lit.
			var ms := b.mechs()
			var packs: Array = b.field.packs().filter(func(u: Unit) -> bool: return not u.is_boss)
			for k in range(mini(2, mini(ms.size(), packs.size()))):
				var m: Unit = ms[k]
				var sq: Unit = packs[k]
				for n in Hex.neighbors(m.pos):
					if b.field.can_stand(sq, n):
						sq.pos = n
						break
				sq.movespeed = 0
				sq.behaviour = "push"
				b.order(m, sq)
			s._refresh()
			s._map.scroll_to_unit(ms[0])
		"attack", "predict":
			# A pack parked beside the first machine and tapped with it in hand: the fight's
			# panel, the target lit and the machines in it bracketed.
			var m: Unit = b.mechs()[0]
			var sq: Unit = b.field.packs()[0]
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(sq, n):
					sq.pos = n
					break
			sq.movespeed = 0
			sq.behaviour = "push"
			s._refresh()
			s._on_hex_tapped(m.pos)
			s._on_hex_tapped(sq.pos)
		"caught":
			# A hunter beside the first machine at the turn's start: the warning, then the panel.
			var m: Unit = b.mechs()[0]
			var sq: Unit = b.field.packs()[0]
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(sq, n):
					sq.pos = n
					break
			sq.behaviour = "hunt"
			sq.prey = m.id
			b._new_turn()
			b.take_locks()
			var caught: Array = []
			for f in b.forced:
				caught.append({"kind": "catch", "hunter": (f["hunters"] as Array)[0], "prey": f["prey"]})
			s._map.play_events(caught, s._declare, s._refresh)
		"flyer":
			# The flyer parked two rows south of the rift, in the other world's ground, zoomed.
			for m in b.mechs():
				if m.traits.has("flyer"):
					var want := Hex.offset_to_axial(Hex.axial_to_offset(b.field.map.rift).x, Hex.axial_to_offset(b.field.map.rift).y + 2)
					m.pos = b.field.nearest_standable(m, want)
					s._map.zoom_at(s._map.size * 0.5, 2.0)
					s._map.scroll_to_unit(m)
					break
		"caches", "cachesflat":
			# Zoomed in on the first cache (with RIFTGATE_CACHE_DEBUG=1 the three kinds beside the
			# team, on solid ground) or the last (the three by the rift, under the painting).
			var cs: Array = b.field.caches
			if not cs.is_empty():
				var on: Vector2i = cs[0 if _pose == "caches" else cs.size() - 1]["pos"]
				s._map.zoom_at(s._map.size * 0.5, 2.0)
				var p: Vector2 = s._map.center(on)
				s._map.scroll_x = s._map.size.x * 0.5 - p.x * s._map.zoom
				s._map.scroll_y = s._map.size.y * 0.5 - p.y * s._map.zoom
				s._map._clamp_scroll()
				s._map.queue_redraw()
		"shell":
			# The rift's shell, the wall on the seven's outer edges with two stretches cracked (16
			# November; RIFTGATE_SHELL_DEBUG=1 runs it through all seven cracks and its burst instead),
			# the rift's end in view. RIFTGATE_SHELL_LOOK stands a trial look in the wall's place
			# (ShellLooks), and for any of them RIFTGATE_SHOT_CRACKS says how it stands: a count of
			# Fractures landed long since (two when unset), a count and "f" for the last one caught
			# landing ("1f"), or "burst" for the Rupture caught mid-burst, each held RIFTGATE_SHOT_AGE
			# seconds in (0.3 when unset) however long the frames take; RIFTGATE_SHOT_NEED the
			# Fractures the Rupture takes (three when unset).
			var cracks := OS.get_environment("RIFTGATE_SHOT_CRACKS")
			var need := maxi(1, int(OS.get_environment("RIFTGATE_SHOT_NEED"))) if OS.get_environment("RIFTGATE_SHOT_NEED").is_valid_int() else 3
			var landed := int(cracks) if cracks.is_valid_int() or cracks.ends_with("f") else (need - 1 if cracks == "burst" else 2)
			var age := float(OS.get_environment("RIFTGATE_SHOT_AGE")) if OS.get_environment("RIFTGATE_SHOT_AGE").is_valid_float() else 0.3
			s._map.set_shell(0, true, need)
			s._map.set_shell(landed, true, need)
			var at := {}
			for k in range(landed):
				at[k] = -100.0   # landed long since: the cracks whole, no flash
			s._map._shell_crack_at = at
			if cracks == "burst":
				s._map.set_shell(need, false, need)
			if cracks == "burst" or cracks.ends_with("f"):
				# Held at its age as each frame is drawn (the signal comes before the map's own
				# drawing), so the still is the same moment however long a frame took.
				s._map.draw.connect(func() -> void:
					if cracks == "burst":
						s._map._shell_burst_at = s._map._ring_t - age
						s._map._shell_crack_at[need - 1] = s._map._ring_t - age
					else:
						s._map._shell_crack_at[landed - 1] = s._map._ring_t - age)
			s._map.scroll_to_top()
			s._map.queue_redraw()
		"wrecks":
			# Zoomed in on the first wreck (with RIFTGATE_WRECK_DEBUG=1 one of each of the team's
			# chassis lies beside it, 16 November).
			if not b.field.wrecks.is_empty():
				s._map.zoom_at(s._map.size * 0.5, 2.0)
				var p: Vector2 = s._map.center(b.field.wrecks[0].pos)
				s._map.scroll_x = s._map.size.x * 0.5 - p.x * s._map.zoom
				s._map.scroll_y = s._map.size.y * 0.5 - p.y * s._map.zoom
				s._map._clamp_scroll()
				s._map.queue_redraw()
		"zoom", "zoomlast":
			# Zoomed in twice on the first (or last) mech, panned so it sits mid-screen.
			s._map.zoom_at(s._map.size * 0.5, 2.4)
			s._map.scroll_to_unit(b.mechs()[0] if _pose == "zoom" else b.mechs()[b.mechs().size() - 1])
		"codex":
			s._on_hex_held(b.mechs()[0].pos)
		"formation":
			# A pack's formation, its hold (23 November).
			s._on_hex_held(b.field.packs()[0].pos)
		"bossformation":
			# The boss's formation, its hold as a pack's (1 December): its fight's grid.
			s._on_hex_held(b.boss.pos)
		"foecodex":
			# A foe's codex over its pack's formation, a tap on it there.
			var pk: Unit = b.field.packs()[0]
			s._on_hex_held(pk.pos)
			for cell in FormationBox.cells_of(pk):
				if not str(cell).is_empty():
					s._on_formation_foe(str(cell))
					break
		"resolve", "round":
			# END TURN: the enemy's turn under the whole field's view, the round's number over it
			# (23 November); RIFTGATE_SHOT_FRAME picks the moment (in a cloud session the banner
			# with the packs walking near 14). RIFTGATE_PEAKS=<n> plays that many turns first, so
			# the seam has grown and tears stand open.
			for i in range(maxi(0, int(OS.get_environment("RIFTGATE_PEAKS")))):
				b.end_turn()
			s._refresh()
			s._on_end_turn()
		"whole":
			# The zoom at its floor: the whole field in view (23 November). RIFTGATE_PEAKS=<n>
			# plays that many turns first.
			for i in range(maxi(0, int(OS.get_environment("RIFTGATE_PEAKS")))):
				b.end_turn()
			s._refresh()
			s._map.zoom_at(s._map.size * 0.5, 0.01)
			s._map.queue_redraw()
		"rift":
			# The rift's end of the field: the vortex standing on its hexes (on the lowest of them
			# with the wall at the left) and the boss's picture at its size beside it (9 November).
			s._map.scroll_to_top()
			s._map.queue_redraw()
		"tear":
			# A peak of Rift Pressure (RIFTGATE_PEAKS=<n> for more): a tear open, its own painting
			# round it, the map looking at the newest, a little off the middle so the ring is seen
			# to stand on its hex under its name wherever the map is scrolled (10 November).
			for i in range(maxi(1, int(OS.get_environment("RIFTGATE_PEAKS")))):
				b.field.peak()
			s._refresh()
			if not b.field.tears.is_empty():
				var tp: Vector2 = s._map.center(b.field.tears[b.field.tears.size() - 1]["pos"])
				s._map.scroll_x = s._map.size.x * 0.4 - tp.x * s._map.zoom
				s._map.scroll_y = s._map.size.y * 0.6 - tp.y * s._map.zoom
				s._map._clamp_scroll()
			s._map.queue_redraw()
		"peak":
			# A peak shown (10 November; 20 December, one thing at a time): the map gliding to each
			# mouth as its packs burst in, then in on the new tear as it bursts open, then back
			# where it was; RIFTGATE_SHOT_FRAME picks the moment.
			s._map.hold_peak()
			b.field.peak()
			s._refresh()
			var shown: Array = []
			for sent in b.field.last_sends:
				for sq in sent["packs"]:
					s._map.hold_spawn(sq)
				shown.append({"kind": "spawn", "mouth": sent["mouth"], "packs": sent["packs"]})
			for i in range(s._map.tears_shown, b.field.tears.size()):
				shown.append({"kind": "tear", "index": i})
			s._map.play_events(shown, s._declare, s._refresh)
		"hunted":
			# A hunter turns on a machine (10 November): the map gliding in on it, zoomed, the
			# HUNTED band over it, then back; RIFTGATE_SHOT_FRAME picks the moment.
			var lm: Unit = b.mechs()[0]
			s._map.play_events([{"kind": "hunt", "hunter": b.field.packs()[0], "prey": lm}], s._declare, s._refresh)
		"fracture":
			# A Fracture announced as a fight's tally earns it (Ryan, 9 November: "Fractures need to
			# be announced"): the band over the map and the top bar's gauge flashing (the default
			# frame catches the band at full; it is gone by about the fortieth in a cloud session).
			if not b.thresholds.is_empty():
				b.menace_killed = int(b.thresholds[0])
				b.fractures = 1
			s._refresh()
			s._show_fracture(false)
		"elite":
			# A Fracture's elite introduced as it arrives (10 November): the map gliding in on its
			# hex, zoomed, the elite bursting out under the band that names it; RIFTGATE_SHOT_FRAME
			# picks the moment (in a cloud session the burst near 10, the band over it near 14).
			if not b.thresholds.is_empty():
				b.menace_killed = int(b.thresholds[0])
				b.fractures = 1
			b._spawn_elite()
			s._refresh()
			s._show_fracture(true)
		"foe":
			# A pack tapped: bracketed, its path heavy, its strength over it; the map looks at it.
			var fsq: Unit = b.field.packs()[0]
			s._map.scroll_to_unit(fsq)
			s._on_hex_tapped(fsq.pos)
		"wallpack":
			# A pack set beside the wall, striking it from where it stands: its pips over its
			# picture and the warning over them (4 December); the map looks at it.
			var wsq: Unit = b.field.packs()[0]
			for hh in b.field.apron_hexes().keys():
				if b.field.can_stand(wsq, hh) and BattleMap.is_land_terrain(b.field.map.terrain_of(hh)):
					wsq.pos = hh
					break
			s._refresh()
			s._map.scroll_to_unit(wsq)
		"bosstap":
			# The boss tapped with nothing in hand: its readout, and no hex marked as its target
			# (Ryan, 4 December: "Tapping the boss shows an attack hex").
			s._on_hex_tapped(b.boss.pos)
			s._map.scroll_to_unit(b.boss)
		"cachetap":
			# The first cache nothing stands on, tapped with nothing in hand: its readout, its chest
			# in the hex at the readout's right (4 December: "The hex preview in the info panel can
			# be much bigger").
			for c in b.field.caches:
				if b.field.unit_at(c["pos"]) == null:
					s._on_hex_tapped(c["pos"])
					break
		"onprops":
			# The first machine set down on the nearest hex with props (ruins, city, rough):
			# the props there hide under it.
			var fm: Unit = b.mechs()[0]
			var bmap := b.field.map
			var best := fm.pos
			var best_d := 1 << 30
			for hh in bmap.all_hexes():
				var tt: int = bmap.terrain_of(hh)
				if (tt == BattleMap.Terrain.RUINS or tt == BattleMap.Terrain.ROUGH or bmap.city.has(hh)) and b.field.can_stand(fm, hh):
					var dd := Hex.distance(fm.pos, hh)
					if dd < best_d:
						best_d = dd
						best = hh
			fm.pos = best
			s._refresh()
			s._map.scroll_to_unit(fm)
		"logfull":
			# The battle's log, full screen, from the board's LOG button.
			s._toggle_log_full()
		"engage":
			# ENGAGE pressed: the handover into the skirmish, mid-flight (RIFTGATE_SHOT_FRAME).
			var m: Unit = b.mechs()[0]
			var sq: Unit = b.field.packs()[0]
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(sq, n):
					sq.pos = n
					break
			sq.movespeed = 0
			sq.behaviour = "push"
			s._refresh()
			s._on_hex_tapped(m.pos)
			s._on_hex_tapped(sq.pos)
			s._engage()
		"contact":
			# The fight open over the map: as engage, at its end (a later RIFTGATE_SHOT_FRAME).
			var m: Unit = b.mechs()[0]
			var sq: Unit = b.field.packs()[0]
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(sq, n):
					sq.pos = n
					break
			sq.movespeed = 0
			sq.behaviour = "push"
			s._refresh()
			s._on_hex_tapped(m.pos)
			s._on_hex_tapped(sq.pos)
			s._engage()
		"bosscontact":
			# The boss attacked: the reveal over the map (RIFTGATE_REVEAL_T pins its second).
			var m: Unit = b.mechs()[0]
			var boss: Unit = b.boss
			for n in Hex.neighbors(m.pos):
				if b.field.can_stand(boss, n):
					boss.pos = n
					break
			boss.movespeed = 0
			s._refresh()
			s._on_hex_tapped(m.pos)
			s._on_hex_tapped(boss.pos)
			s._engage()
	# RIFTGATE_SHOT_ZOOM=<z> shows any pose zoomed to z on its first machine, to judge its marks
	# zoomed in (they hold their size on screen at every zoom).
	var z := float(OS.get_environment("RIFTGATE_SHOT_ZOOM"))
	if z > 0.0 and is_instance_valid(s._map):
		s._map.zoom_at(s._map.size * 0.5, z / s._map.zoom)
		s._map.scroll_to_unit(b.mechs()[0])

## The campaign's poses (RIFTGATE_SEED picks the run): draft (its first Frame on the bay's
## pad), picked (three taken), hub (the menu over the staging ground, the first battle ahead), map
## (mission select, no city chosen), chosen (a front's sheet), convergence (the band's sheet),
## battle (its battle opened), report, offer (the first battle won: the fourth Frame's choice),
## hangar (the roster's floor after it), stores (the inventory, a module in it), basics, frame (a
## Frame's page), chooser (its hardpoint's pieces), upgrade (a branch's picks), shelf (procurement:
## the showroom and the shelves), intel, engineering, briefing (a front's), standdown (the question),
## lateoffer (a later win's offer), late (some of the Convergence gone: a city fallen, a final set, a
## front chosen), capital (its sheet then), latehub (the menu then) and over. RIFTGATE_SHOT_TAP goes on
## from any of them. RIFTGATE_TEAM=nemesis,skua,baboon starts the run on those Frames in place of the
## draft's first three (a layout is checked against the tallest).
func _apply_campaign_pose() -> void:
	var s: CampaignScreen = _node
	if _pose == "draft":
		return
	var team: Array = Campaign.draft_choices(s._db, s.seed_value).slice(0, Campaign.START_MACHINES)
	var named := OS.get_environment("RIFTGATE_TEAM")
	if not named.is_empty():
		team = Array(named.split(",", false)).slice(0, Campaign.START_MACHINES)
	for id in team:
		s._toggle_pick(str(id))
	if _pose == "picked":
		return
	s._on_primary()
	var r := s.run
	if _pose == "hub":
		return
	s._show_view("map")
	if _pose == "map":
		return
	if _pose == "convergence":
		s._explain_convergence()
		return
	s._choose_front(str(r.fronts()[0]))
	if _pose == "chosen":
		return
	if _pose == "battle":
		s._deploy()   # the battle screen, hosted over the run's
		return
	# The first battle won, as a battle ends it, with a cache claimed and a Frame wrecked.
	var b := r.start_battle(s._front, s._squad)
	b.menace_killed = 900
	b.menace_by = {b.faction: 900}   # its Anathema
	b.loot = [{"kind": "derelict", "tier": 1, "salvage": 15, "components": ["laser_carbine"], "module": "", "by": 1}]
	b.field.gate_hp -= 30
	b.field.units[0].hull = 0
	b.outcome = Battle.Outcome.VICTORY
	b.state = Battle.State.DONE
	s._on_battle_back()
	if _pose == "report":
		return
	s._on_primary()
	if _pose == "offer":
		while str(r.reward().get("kind", "offer")) != "offer":
			s._select_reward(0)
			s._on_primary()
		s._select_reward(1)
		return
	while not r.rewards.is_empty():
		s._select_reward(0)
		s._on_primary()
	var draw := RandomNumberGenerator.new()
	draw.seed = 5
	match _pose:
		"hangar":
			s._show_view("hangar")
		"frame":
			s._open_frame(r.ready_machines()[mini(1, r.ready_machines().size() - 1)].uid)
		"briefing":
			s._show_view("map")
			s._choose_front(str(r.fronts()[0]))
			s._on_primary()
		"basics", "intel", "engineering":
			s._show_view(_pose)
		"stores":
			r.modules[str(r.db.modules.keys()[0])] = 1
			s._show_view("inventory")
		"shelf":
			s._show_view("procurement")
			var kind := OS.get_environment("RIFTGATE_SHOT_ITEM")   # chassis, component or module: the first of that kind chosen
			for w in s._items_now():
				if str(w["kind"]) == kind:
					s._show_item(str(w["key"]))
					break
		"chooser":
			var m: Campaign.Machine = r.ready_machines()[0]   # a wreck's page changes nothing
			s._open_frame(m.uid)
			s._open_hardpoint(m.uid, 0)
		"upgrade":
			r.convergence = Campaign.TIER_EVERY
			r.salvage = 200
			for m in r.ready_machines():
				if not r.db.upgrade_picks(m.chassis, m.branches).is_empty():
					s._open_frame(m.uid)
					s._open_upgrade(m.uid)
					break
		"standdown":
			s._show_view("map")
			s._ask_pass()
		"lateoffer":
			var maker := str(r.db.city_makers()[0])
			r.rewards = [{"kind": "offer", "maker": maker, "choices": Campaign.offer_of(r.db, maker, 2, r.held_chassis(), draw)}]
			s._refresh()
			s._select_reward(0)
		"late", "capital", "latehub", "over":
			var fid := str(r.db.opening_faction())
			r.bosses_beaten[fid] = Campaign.FINAL_AFTER
			var around: Array = r.cities.keys().filter(func(id) -> bool: return not r.cities[id].capital)
			r._fall(r.cities[around[3]])
			r.cities[around[0]].rift = r._rift(fid, "", true, str(around[0]))
			r.cities[around[0]].gate = 50
			r.convergence = 6
			r.capital().gate = 180
			if _pose == "over":
				r.state = Campaign.OVER
				s._refresh()
			elif _pose == "latehub":
				s._refresh()
			else:
				s._front = r.capital().id if _pose == "capital" else str(around[0])
				s._show_view("map")


## The main menu's poses: a page by its name (campaign, gauntlet, battle, skirmish, squad, codex),
## kit (the first Frame fielded), fit (what its first hardpoint may take, one chosen), sprites and
## keywords (the codex's other tabs), chooser (the quick battle's domains), seed (its keys),
## compositions (the instant skirmish's, one chosen), settings, and loading (the cover held up over
## the title). RIFTGATE_SHOT_TAP goes on from any of them.
func _apply_menu_pose() -> void:
	var m: MainMenu = _node
	match _pose:
		"loading":
			LoadingScreen.LOADING_DEBUG = true
			var c := LoadingScreen.cover(m, "QUICK BATTLE", func() -> void: pass)
			if c != null:
				c.step(LoadingScreen.FADE_IN)   # up at once, so the capture shows it whole
		"kit", "fit":
			m.open_kit(str(m.setup.fielded()[0]))
			if _pose == "fit":
				m.open_hardpoint(0)
				m._choose_pick(_first_tile(m).tag)
		"sprites", "keywords":
			m.codex_tab = _pose
			m.show_page("codex")
		"chooser":
			m.show_page("battle")
			m._choose_battle_domain()
		"seed":
			m.show_page("battle")
			m._open_seed()
		"compositions":
			m.show_page("skirmish")
			m._open_compositions()
			m._choose_pick(_first_tile(m).tag)
		"settings":
			m._open_settings()
		_:
			m.show_page(_pose)


## The first tile of a menu's list.
func _first_tile(m: MenuScreen) -> HudTile:
	return m._list.find_children("*", "HudTile", true, false)[0]


## The Gauntlet's screens (25 October): draft (the default, nothing picked), picked (three
## picked), hangar (the first battle ahead, a stored piece and module: RIFTGATE_SHOT_H=3000 shows
## the stores at its foot), chooser (a hardpoint's pieces), fight (the first fight open), track
## (between fights, one won), rewards (the boss down, a card chosen), over.
func _apply_gauntlet_pose() -> void:
	var s: GauntletScreen = _node
	var r := s.run
	if _pose == "draft":
		return
	for id in Gauntlet.draft_choices(r.db).slice(0, Gauntlet.START_MACHINES):
		s._toggle_pick(str(id))
	if _pose == "picked":
		return
	s._on_primary()
	for it in r.pool(2):
		if it["kind"] == "component":
			r.components[str(it["id"])] = 1
			break
	r.modules[str(r.db.modules.keys()[0])] = 1
	s._refresh()
	match _pose:
		"chooser":
			var m: Gauntlet.Machine = r.roster[0]
			s._open_hardpoint(m.uid, 0, r.db.chassis[m.chassis].get("fixed", []).size())
		"fight":
			s._on_primary()
			s._on_primary()
		"track", "rewards", "over":
			r.start_battle()
			var sk := r.open_fight()
			r.units[0].hull = r.units[0].hull_max / 2
			r.units[1].shield = 1
			sk.outcome = Skirmish.Outcome.VICTORY if _pose != "over" else Skirmish.Outcome.DEFEAT
			sk.state = Skirmish.State.DONE
			r.finish_fight()
			if _pose == "rewards":
				while r.state == Gauntlet.BATTLE:
					var next := r.open_fight()
					next.outcome = Skirmish.Outcome.VICTORY
					next.state = Skirmish.State.DONE
					r.finish_fight()
				s._choice = 1
			s._refresh()


## Run `f` `frames` frames on, once the containers have laid out what a pose opened.
func _later(frames: int, f: Callable) -> void:
	for i in range(frames):
		await process_frame
	f.call()


## Tap what wears `word`: a button, a tile or a card on the glass, the topmost where two do; "#n" is
## the page's nth tile.
func _tap(word: String) -> void:
	var tiles: Array = []
	var hit: BaseButton = null
	for n in _node.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if not b.is_visible_in_tree() or b.disabled:
			continue
		if b is HudTile:
			tiles.append(b)
		if str(b.get("text") if b is HudButton else b.get("title")) == word:
			hit = b
	if word.begins_with("#"):
		var at := int(word.substr(1)) - 1
		hit = tiles[at] if at >= 0 and at < tiles.size() else null
	if hit == null:
		push_error("nothing on the glass to tap wears \"%s\"" % word)
		return
	hit.pressed.emit()


func _tick() -> void:
	_frames += 1
	if _frames == 2:
		_apply_pose()
	elif _frames % 2 == 0 and not _taps.is_empty():
		_tap(_taps[0])
		_taps.remove_at(0)
		_frames = 2   # the capture is counted from the last tap
		return
	# RIFTGATE_SHOT_FRAME picks the capture frame (default 6), to catch an animation mid-flight.
	var want := 6
	var env := OS.get_environment("RIFTGATE_SHOT_FRAME")
	if not env.is_empty():
		want = int(env)
	if _frames < want:
		return
	process_frame.disconnect(_tick)
	var img := (root.get_viewport().get_texture() if _window else _vp.get_texture()).get_image()
	var err := img.save_png(_out)
	print("saved %s (%s)" % [_out, error_string(err)])
	quit(0 if err == OK else 1)
