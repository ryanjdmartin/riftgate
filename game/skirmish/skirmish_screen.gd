class_name SkirmishScreen
extends Control

## The skirmish screen as a tactical overlay. Portrait, 720x1280 logical, positioned
## absolutely so every coordinate is a plain number.
##
##   header      the round as a tag and the fight's clock, the music, LOG and MENU at the right
##   formation   two ranks of four unit views; a massive foe spans both ranks of its column;
##               under each foe its intent (fantasy icon and number) and its statuses
##   powers      the commander's powers in their slots either side of Reroll, before or after
##               attacking: a tap reads one, or uses one aimed at nothing; a hold reads any; a drag aims one at a die,
##               a Frame or a Sprite; the intent eye floating at the right between the fields
##   dice        a hold shows the whole die at its live numbers and a double-tap locks (5
##               December); a drag of the crosshair onto a target spends
##   mechs       gauges hugging the sprite, warning chips under it: shield break, component
##               risk, wreck, overheat; the gauges pulse where they are about to change
##   bottom      End turn bottom-left, asking first over unspent dice; Undo bottom-right
##
## No names on screen. A hit's number flashes over the target as it lands. Hold a unit for
## numbers, statuses and arrows, a die for every entry and what applies to it. Double-tap a unit
## for its codex entry.
##
## The enemy's turn is replayed blow by blow at the ENEMY PACE setting, the struck mech's
## gauges stepping down as each lands, before the next round's dice show or the outcome
## (Ryan, 23 September). Taps are held off while it plays.

signal finished(outcome: int)
signal back_requested
signal quit_requested   # the menu's QUIT: the host leaves for the main menu

var back_label := "BACK"   # the outcome's button: the battle screen says where back leads
## What the host lays under the outcome's words, above its button: a maker of the control, called
## each time the screen is built, so a rebuild keeps it (the battle's fight summary, FightSummary).
## A control it makes with a play() is played as the outcome shows.
var outcome_extra := Callable()
var _outcome_extra: Control = null
var music_set := "skirmish"   # what this fight plays: the battle's pair on its battle half, or a family's boss theme the battle screen already started at contact
var autosave: Callable = Callable()   # the battle screen's save, called after every change to the fight, so a phone put down mid-fight resumes here

const W := 720.0
const BASE_H := 1280.0   # the design's height; on a taller phone the rows spread out to fill it
var H := BASE_H
var FOES_TOP := 58.0   # the foes' ground's top: 16 px of black under the header (Ryan, 23 September)
var BACK_Y := 62.0     # the back rank's views' top, under the ground's (_lay_rows)
var FRONT_Y := 312.0   # the front rank's, under the back rank's stacks
const SLOT_W := 150.0  # a foe's slot across: a 72x96 foe at two device pixels a pixel on the 1080 phone (96x128 design), its chips wrapping at its column (_chip_wrap)
const FOE_FRAME := Vector2(72, 96)   # a rank-and-file foe's frame in sprite pixels; a massive foe's is 96x144 and stands across both ranks
const FOE_ROOM := 150.0   # the most a foe's drawing may take: two device pixels a sprite pixel on the 1080 phone, three on a 1440 one (UnitView.snap_scale)
const RANK_TOP := 4.0     # the back rank's stacks under the ground's top
const RANK_GAP := 8.0     # the back rank's plates over the front rank's chips
var slot_size := Vector2(SLOT_W, 250.0)   # a slot's view, its stack whole, so a die drops anywhere on it (_lay_rows)
var foe_rows := 2         # the rows of chips each foe's stack keeps room for (UnitView.stack_rows)
var _laid_scale := 1.0    # the device pixels a design pixel the rows were laid for (_device_scale)
## The powers' row's top (the commander's powers on the row the log strip stood on, Ryan, 3
## December).
var ROW_Y := 532.0
## With the controls in the middle, the console's pane of dark glass: its top over the powers' row
## and its foot under the dice (_lay_rows).
var GLASS_TOP := 524.0
var GLASS_END := 762.0
## The powers' row's height: the powers' slots and Reroll on it as tall (Ryan, 4 December: "They and
## the log/view/target buttons should be the same height ... I'd like to keep them square if
## possible"), as the bottom row's buttons are.
const POWERS_H := 60.0
## Each end of the powers' row, where the slots stand, Reroll taking the row between (Ryan, 4
## December: "I think reroll should go between the two powers, first of all, so it's fairly centered
## for both right and left thumbs"): the row in thirds, a power's name taking its own steps
## (PowerSlotView.name_fit).
const POWER_W := 219.0
const POWER_GAP := 20.0   # from a slot to Reroll, and between two slots sharing an end
## The band at the top of the machines' row that no machine's gauges reach: the Nemesis's, the tallest,
## stop 12 px under the row's top on one side of the middle and the Ammit's 12 to 13 since it was
## brought down (Ryan, 6 December), so the Frames' numbers may stand this far into the row
## (NUMBERS_ROOM). Every runnable chassis is held under it, drawn on the floor with its own kit either
## side of the middle (Ryan, 11 December: "make sure you're using the tallest possible frame when
## sizing").
const MECH_TOP_CLEAR := 10.0
## The room the Frames' result numbers take over the machines' row: two rows of plates (Ryan, 10
## December: "the worst case scenario is 8 numbers of 2 digits. I think it's reasonable to do two rows
## of 4, if we have the height") over the tallest gauges, the bottom row's lift under them
## (ArrowLayer.plate_y). A Frame's numbers stand over its own gauges, so a shorter one's stand lower.
const NUMBERS_ROOM := ArrowLayer.LABEL_LIFT + 2.0 * ArrowLayer.LABEL_H + ArrowLayer.PLATE_GAP - MECH_TOP_CLEAR
## From the powers' row to the die faces under it, the same on any glass (Ryan, 4 December: "I would
## maybe use some of the space to create a bit of a gap between the new buttons and the die faces";
## 6 December, "We could also remove space between the dice and the commander buttons"), the
## console's one pane of dark glass running through it ("keep the mask in the gap between").
const POWERS_DICE_GAP := 24.0
## With the controls in the middle, the gaps round the console, each [what it is on a glass with room,
## what it keeps on one short of room] (Ryan, 6 December, the field's gap: "Needs to be a minimum
## distance between the front rank and the commander buttons so they don't touch"; the floor's: "That
## space between the bar and the frames is able to shrink if it has to"; the pads: "a tiny bit more
## padding to the top and bottom of the black bar ... Not at the expense of the below items"):
## the field from the front rank's foot to the glass, the glass's pad over the powers' row and under
## the dice, and the floor from the glass to the machines' row, which keeps the room of the Frames'
## numbers (NUMBERS_ROOM) a plate's gap under the glass (NUMBERS_UNDER_CONSOLE). The pads give way
## first, then the floor, then the field (Claude's lean). A taller glass adds its share to the field
## and the floor (ROOM_OVER_CONSOLE).
const FIELD_OVER_CONSOLE := [20.0, 12.0]
const CONSOLE_PAD_TOP := [16.0, 8.0]
const CONSOLE_PAD_FOOT := [18.0, 12.0]
const NUMBERS_UNDER_CONSOLE := ArrowLayer.PLATE_GAP
const MECH_UNDER_CONSOLE := [84.0, NUMBERS_UNDER_CONSOLE + NUMBERS_ROOM]
## With the controls at the bottom, the Frames' numbers stand in the gap over the machines' row, their
## top row this far under the foes' intent plates, so the two kinds of plate read apart.
const NUMBERS_UNDER_PLATES := 10.0
var DIE_Y := 630.0
const DIE_SIZE := 120.0
const UNDO_AFTER := 0.8   # the undo opens this long after a spend's blow has landed: its views have settled
const ROLL_BAR := "- - - - - - - - - - - - - - - - - - - - - - - - - - - - - -"   # a roll's bar in the trail (Ryan, 2 November): where the undo stops
var MECH_Y := 852.0
const MECH_SIZE := Vector2(176, 284)   # gauges 46 + 80x96 sprite at 2x + chip row 38; neighbours overlap 4 px at PITCH
## Room under the machines for two more rows of chips past the first (Ryan, 2 November: "there needs
## to be space for 2-3 rows of chips under the player units specifically without bumping into the
## UI"): the rows wrap at a machine's width, so three hold six or more.
const CHIP_ROOM := 2.0 * (UnitView.CHIP_H + UnitView.ROW_GAP)
var BOTTOM_Y := 1210.0
const BELOW_FOOT := 10.0   # the glass's foot under the bottom row
## With the controls in the middle, the share of the room a taller glass adds that goes over the
## console, to the field; the rest goes under it, between the dice and the
## machines (Ryan, 4 December: "Don't give ALL of the new space to the field on a larger screen, as
## the point of center-die layout is to reduce the distance to the targets for the thumb. Some can go
## between the die row and the machines"). The console is the powers' row, Reroll on it, and the
## dice, and keeps its size on any glass.
const ROOM_OVER_CONSOLE := 0.5
## The field (Ryan, 29 October: "it's 100% field"): one floor from the horizon to the machines'
## feet, the other world painted far under the foes and our ground near under the machines,
## seen by one level camera that the floor, the backdrop's bands and every machine's view
## share. It is set so a row of hexes PITCH wide runs through the machines' feet, seen
## FIELD_THETA down there; the squad stands in SLOTS hexes of it, a smaller one leaving its
## spots empty, so the floor never changes with the squad.
const FIELD_THETA := 30.0
const SLOTS := Skirmish.SQUAD_SPOTS
const MECH_FOOT := 214.0    # a machine's hex centre below the top of its row
const HORIZON_OVER_FEET := 82.0   # the floor's horizon over the back rank's feet line, where the 1280 design had it
const MECH_WINDOW := Rect2(-22.0, 14.0, 220.0, 256.0)   # a machine's view in its row: the floor camera's window it is drawn through
const MECH_FILL := 0.96     # a machine's size in hexes at its class's full share (MechView3D.SIZE_FILL)
const FLYER_LIFT := 0.4     # hexes a flyer stands off the floor, and a hovercraft
const HOVER_LIFT := 0.06
const WINGED_LIFT := 16.0   # design pixels a winged foe floats over its feet line
const ALOFT_LIFT := 34.0    # and how much higher a foe that has climbed out of reach rides (Aloft, 16 November)
## RIFTGATE_ALOFT_DEBUG=1: every foe is drawn as one that has climbed out of reach, to judge the look
## running; the engine is untouched, so the dice still land.
static var ALOFT_DEBUG := OS.get_environment("RIFTGATE_ALOFT_DEBUG") == "1"
const FIELD_TURN := 15.0    # degrees a machine turns toward the middle, those left of it to the right and those right of it to the left
var _cam := {}              # _field_camera
const BOTTOM_BTN := Vector2(210, 60)   # END TURN, and the bottom row's height
const BOTTOM_GAP := 12.0   # between the bottom row's buttons: END TURN, REBOOT, UNDO and the intent eye (Ryan, 12 December: "I think you can afford to go to 12px instead of 14 on the bottom")
const UNDO_W := 136.0      # UNDO, narrowed for the intent eye past it (11 December)
const EYE_W := 66.0        # the intent eye, given what the row's gaps gave up ("Give the extra 6px to the eye")
const MECH_POWERS_GAP := 20.0  # with the controls at the bottom, from the machines' row to the powers' row
const MECH_POWERS_GAP_MIN := 10.0   # what it keeps on a glass short of room
const PITCH := 172.0
const ENEMY_BEAT := 0.45   # seconds between the enemy's blows at ENEMY PACE 1; the setting divides it
const ACT_LEAD := 0.45     # how much of a beat the next foe is lit before its move lands
const PLAQUE_HOLD := 1.0   # seconds the replay holds on a named move's plaque (decided 9 October; a placeholder, judged running); the pace setting does not shorten a read
const SKIP_HOLD := 1.0     # seconds the replay holds on a foe whose action a stun took (_land_skip), a read as the plaque's is
const DOOM_TICK_BEAT := 0.6   # a doom's stack going as the player's turn ends, in beats: a short one on its chip (_land_end_step)
const GAUGE_POP_SIZE := 36    # a change rising off a machine's gauge as its turn ends (_pop_gauge): louder than a chip's count, a blow's number's size short
const GAUGE_POP_RISE := 44.0  # how far it rises, clearing the gauges over it
const GAUGE_POP_GAP := 0.15   # seconds between the changes of one step on two gauges (the shield's, then the hull's)
const PLAQUE_Y := -10.0    # the plaque's top, from 14 under the foes' ground's top: over the foes, where the other world is
## RIFTGATE_PLAQUE_DEBUG=1: the plaque fires one of the field's move names after another.
static var PLAQUE_DEBUG := OS.get_environment("RIFTGATE_PLAQUE_DEBUG") == "1"
## RIFTGATE_ACT_DEBUG=1: one foe after another lit as if acting, a beat each, to judge the
## highlight running (Ryan, 2 November: "enemies need to highlight during their attacks").
static var ACT_DEBUG := OS.get_environment("RIFTGATE_ACT_DEBUG") == "1"
## RIFTGATE_SEAL_DEBUG=1 (the model's own switch: its seal held and let go in turn): the sealed
## machine's shell and its burst follow the model, to judge them running together.
static var SEAL_DEBUG := OS.get_environment("RIFTGATE_SEAL_DEBUG") == "1"
var _act_debug_at := 0.0
## RIFTGATE_RAGE_DEBUG=1: every machine with a rage form (the Nemesis's) opens each turn at its
## heat maximum, so it rages every turn: its flurry of Instant Knuckles and the reboot its Rage
## ends in are judged running.
static var RAGE_DEBUG := OS.get_environment("RIFTGATE_RAGE_DEBUG") == "1"
## A debug switch (RIFTGATE_FULL_GLOW_DEBUG=1): every store whose bar glows while full is shown
## full, so the Cassowary's Spun Up glows and pulses all the time, to judge running (Ryan, 26
## November: "When all are filled, the whole bar should glow and pulse").
static var FULL_GLOW_DEBUG := OS.get_environment("RIFTGATE_FULL_GLOW_DEBUG") == "1"
## RIFTGATE_BREAK_DEBUG=1 draws a break point at three quarters of every foe's HP (the swallow's
## release, the golden rage's break), to judge the notch on a phone.
static var BREAK_DEBUG := OS.get_environment("RIFTGATE_BREAK_DEBUG") == "1"
## RIFTGATE_PREY_DEBUG=1: the predator sense stays on, over the foes the first ambusher's entry
## showing marks (or, with no ambusher on the team, the first machine's, the read forced), to
## judge it running.
static var PREY_DEBUG := OS.get_environment("RIFTGATE_PREY_DEBUG") == "1"
## RIFTGATE_PREVIEW_DEBUG=1: every foe showing a blow wears the pulsing preview chip of a rally on
## its way (+1 where none is coming, its number unchanged), to judge the pulse running.
static var PREVIEW_DEBUG := OS.get_environment("RIFTGATE_PREVIEW_DEBUG") == "1"
## RIFTGATE_ABILITY_DEBUG=1: every foe and machine wears an ability's chip (its glyph in an edged
## hexagon), to judge the look on the phone beside the buffs and debuffs.
static var ABILITY_DEBUG := OS.get_environment("RIFTGATE_ABILITY_DEBUG") == "1"
## RIFTGATE_OVERHEAT_DEBUG=1: every machine whose shield stands wears the pulsing Broken an overheat
## on its way would bring, all fight, and each one's shield shatters every OVERHEAT_DEBUG_EVERY
## seconds as an overheat's does on the spend, to judge both running. Nothing in the fight changes.
static var OVERHEAT_DEBUG := OS.get_environment("RIFTGATE_OVERHEAT_DEBUG") == "1"
const OVERHEAT_DEBUG_EVERY := 2.5
var _overheat_debug_at := 0.0
## RIFTGATE_ROUND_CUE_DEBUG=1: the top bar plays the round's turn (RoundCue) every ROUND_CUE_DEBUG_EVERY
## seconds, to judge it running. Nothing in the fight changes.
static var ROUND_CUE_DEBUG := OS.get_environment("RIFTGATE_ROUND_CUE_DEBUG") == "1"
const ROUND_CUE_DEBUG_EVERY := 3.0
var _round_debug_at := 0.0
## RIFTGATE_STALL_DEBUG=1: every STALL_DEBUG_EVERY seconds the next foe plays a lost action (_land_skip),
## its Suppressed chip worn for the moment where it has none, to judge it running. Nothing in the
## fight changes.
static var STALL_DEBUG := OS.get_environment("RIFTGATE_STALL_DEBUG") == "1"
const STALL_DEBUG_EVERY := 2.0
var _stall_debug_at := 0.0
var _stall_debug_n := 0
## RIFTGATE_TURN_END_DEBUG=1: every TURN_END_DEBUG_EVERY seconds the next machine plays a turn's end a
## step a beat (_land_end_step): its Ablating, Regenerating and Coolant, a Knell's stack going and then
## its strike named on the plaque, the seal's heat and the burn, each chip worn for the moment where it
## has none; then the next foe ticks its Ablating and Regenerating (_land_tick), to judge them running.
## Nothing in the fight changes: the screen reads the fight again after each.
static var TURN_END_DEBUG := OS.get_environment("RIFTGATE_TURN_END_DEBUG") == "1"
const TURN_END_DEBUG_EVERY := 8.0
var _turn_end_debug_at := 1.0 - TURN_END_DEBUG_EVERY   # the first a second in
var _turn_end_debug_n := 0
## RIFTGATE_SPEND_DEBUG=1: every SPEND_DEBUG_EVERY seconds the next machine plays a spend's own steps a
## beat each (_land_spend_step), a pause standing in for its fire between its price and its heat, in
## turn: a Corrupted bite, then its heat and the shield the heat stands up with its passive's name
## rising; a shield cost, then heat past the maximum, the Overheated chip flaring as the shield
## shatters; a hull cost, then its heat. Each chip is worn for the moment where it has none. Nothing in
## the fight changes: the screen reads the fight again after each.
static var SPEND_DEBUG := OS.get_environment("RIFTGATE_SPEND_DEBUG") == "1"
const SPEND_DEBUG_EVERY := 5.0
var _spend_debug_at := 1.0 - SPEND_DEBUG_EVERY   # the first a second in
var _spend_debug_n := 0
## RIFTGATE_MINE_DEBUG=1: every foe opens the fight carrying a Mine of 3 with Ablate 1 and Shock (the
## Lammergeier's, 9 November), so any kill shows its blast land round the slot and the chips, to
## judge them running.
static var MINE_DEBUG := OS.get_environment("RIFTGATE_MINE_DEBUG") == "1"
## RIFTGATE_ESSENCE_DEBUG=<n>: every machine that banks a count as foes fall (the Ammit's Essence, 12
## November) opens the fight holding n of it, so its flare, its Tap and their chips are judged
## in the first fight of a battle, where it would hold none.
static var ESSENCE_DEBUG := int(OS.get_environment("RIFTGATE_ESSENCE_DEBUG"))
## RIFTGATE_HIT_DEBUG=1: every second and a half a machine takes a blow, in turn a hull hit from the
## left, a blow its shield takes, a blow its armour turns and a hull hit from the right, and every
## fifth beat one is lost and comes back, to judge the hit reactions running (3 November).
static var HIT_DEBUG := OS.get_environment("RIFTGATE_HIT_DEBUG") == "1"
const HIT_DEBUG_KINDS := [["hull", -1.0], ["shield", 0.0], ["block", 0.6], ["hull", 1.0]]
var _hit_debug_at := 0.0
var _hit_debug_n := 0
## RIFTGATE_DEATH_DEBUG=1: the machines are lost one after another, each lying a beat once its death
## has played and then standing again before the next goes, to judge the deaths running (Ryan, 2
## December: how hard each "hits the ground"); RIFTGATE_TEAM picks who stands on the field.
static var DEATH_DEBUG := OS.get_environment("RIFTGATE_DEATH_DEBUG") == "1"
const DEATH_DEBUG_LIE := 1.5   # seconds a lost machine lies once its death has played
var _death_debug_at := 1.0
var _death_debug_n := 0

var sk: Skirmish
var locked: Array[bool] = []
var show_all_arrows: bool = false

var _header: HudButton
var _round_cue: RoundCue = null   # the round's turn on the top bar
var _shown_round := 0             # the round the header shows: a change plays the cue
var _clock_label: Label
var _eye: HudButton
var _log_btn: HudButton              # LOG, left of MENU: the fight's whole log full screen (Ryan, 3 December: "log can move to a button popup")
var _log_full: Control = null        # the log full screen: a shade with a panel
var _log_full_text: RichTextLabel
var _log_full_scroll: ScrollContainer
## The commander's powers (the bible's section 8; Ryan, 3 December: "Go with two slots, they can go
## where the log is"): a slot each, in the fight's order. One is aimed as a die is, by a drag: at a
## die or its Frame, at any Frame for one over the whole team, or at a Sprite; a tap reads it. One
## aimed at nothing (Recalibrate) is used by a tap instead (Ryan, 4 December: "Recalibrate should be
## a tap, not a drag"), UNDO taking it back as any power that draws nothing; a hold reads any.
var _power_views: Array[PowerSlotView] = []
var _power_from: int = -1            # the power in hand, by slot; -1 for none
## A Decoy dropped on its Sprite, waiting on the Frame it turns the Sprite on (a Lure power's second
## pick, as a Swap waits on its second target): {"slot", "foe"}. The aim stays pinned on the Sprite,
## the Frames it may turn on light, a tap on one lands it, a tap on nothing puts it back.
var _power_wait: Dictionary = {}
var _chooser: Control = null         # what a power asks before it lands (Direct Order's component): a shade with a panel
var _chooser_panel: HudPanel
var _chooser_title: HudButton
var _chooser_box: VBoxContainer      # the question's answers, built for each question
var _chooser_for: Dictionary = {}    # the power asking and its machine: {"slot", "mech"}; empty while none asks
var _home: Dictionary = {}           # Control -> where it rests; every animation returns there
var _live_tweens: Dictionary = {}    # Control -> the tweens moving it now, killed before a new one starts
var _slot_views: Array = []          # [rank][col] -> UnitView
var _massive_views: Array = []       # [col] -> UnitView
var _twin_views: Array = []          # [rank][col] -> UnitView: a twin slot's right-hand half (the Gel's pair), hidden otherwise
var _pair_marks: PairMarks = null    # an area weapon's target brackets round a twin slot whole
var _half_sides: Dictionary = {}     # Foe -> 0 left, 1 right: the side of its slot each half of a pair was last shown on


## The brackets an area weapon draws round a twin slot's pair, one for the slot (Ryan, 26
## October: "show both halves selected as if they were a single slot", so a Spread plainly
## still reaches the neighbours and a Penetrate both halves), over the views.
class PairMarks extends Control:
	var rects: Array = []   # Rect2 in the screen's space

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_rects(r: Array) -> void:
		if r != rects:
			rects = r
			queue_redraw()

	func _draw() -> void:
		for r in rects:
			Hud.brackets(self, r, 14.0, Palette.TARGET, 2.0)
var _view_foe: Dictionary = {}       # UnitView -> Foe
var _mech_views: Array[UnitView] = []
var _dice: Array[DieFaceView] = []
var _aim: AimLayer                    # the die in hand's crosshair and its tether to the die (AimLayer)
## A spend waiting on its second target (a Swap, the Dingo's Combat Translocator; Ryan, 21
## October: drag to the first target, drop, the seconds light, tap one): {"mech", "primary"}.
## The crosshair stays pinned on its first target; dragging the die again picks it back up, to
## aim again or cancel.
var _pending: Dictionary = {}
var _arrows: ArrowLayer
var _chips: ChipLayer
var _details: HudPanel
var _details_label: Label
var _details_entry: EntryReadout     # the die's hold: the entry showing, its effects listed (Ryan, 25 October)
var _codex: CodexBox                 # the spec plate, shared with the battle screen
var _mech_3d: Array[MechView3D] = [] # parallel to _mech_views; null where the mech is a sprite
var _laid := false   # _refresh has laid the screen _build made: a machine framed after that re-lays what stands on it
var _bg: HudBackdrop = null
var _plaque: Plaque = null           # the other world's window: a foe's named move, announced
var _plaque_debug_at := 0.0
var _prey: PreyLayer = null          # the predator sense: the foes' ground dimmed, eyes on the foes looking away
var _enforcers: EnforcerLayer = null # the White Rhino's drones in flight, over the foes and the machines (null for a squad with none)
var _drone_back: Control = null      # and the far side of their rings, under the foes' views
var _field_layer: Control = null     # the White Rhino's field, its beam and its ring's near side: over the foes, under the dice and the machines
var _lights: LightsLayer = null      # the Giant Sloth's lights over the slots, on the field layer


var _fight_t := 0.0                  # seconds since the feed opened: the header's clock
var _clock_sec := -1


## Every frame: the scan band lights the mechs' traces as it crosses them (as on the map), and
## the header's clock ticks (Ryan, 23 September: the HUD as a feed being read in real time; the
## band lighting gauges and buttons too was tried the same day and cut, a horizontal band
## crossing a horizontal bar only blinks it).
func _process(delta: float) -> void:
	if _bg == null:
		return
	_fight_t += delta
	if PLAQUE_DEBUG and _plaque != null and not _plaque.is_showing() and _fight_t - _plaque_debug_at > PLAQUE_HOLD + 1.2:
		_plaque_debug_at = _fight_t
		var names: Array = []
		for f in sk.field_foes():
			for a in f.actions:
				names.append(str(a.get("name", "")))
		if names.is_empty():
			names = ["Protect", "1000 Needles", "Self-Destruct", "Bone Storm"]
		_announce(str(names[int(_fight_t / (PLAQUE_HOLD + 1.2)) % names.size()]))
	if SEAL_DEBUG:
		for k in range(mini(_mech_3d.size(), _mech_views.size())):
			var mv3 := _mech_3d[k]
			if mv3 == null or mv3.rig == null or not mv3.rig.forms.has("sealed"):
				continue
			var held := mv3.rig.form_held("sealed")
			if held != _mech_views[k].shell:
				_mech_views[k].shell = held
				_mech_views[k].form_shift(held)
	if ACT_DEBUG and not _replay_shade.visible and _fight_t - _act_debug_at > 1.2:
		_act_debug_at = _fight_t
		var views := _live_foe_views()
		if not views.is_empty():
			var at := views.find(_lit)
			_spotlight(views[(at + 1) % views.size()])
	if HIT_DEBUG and _fight_t - _hit_debug_at > 1.5 and not _mech_views.is_empty():
		_hit_debug_at = _fight_t
		_hit_debug()
	if DEATH_DEBUG and _fight_t >= _death_debug_at and not _mech_3d.is_empty():
		_death_debug()
	if DRAIN_DEBUG and _reroll_btn != null and _fight_t - _drain_debug_at > 3.0:
		_drain_debug_at = _fight_t
		_reroll_btn.strike()   # the landing's flash, every three seconds beside the standing rings
	if NEEDLE_DEBUG and not _replay_shade.visible and _fight_t - _needle_debug_at > NEEDLE_DEBUG_EVERY:
		_needle_debug_at = _fight_t
		_needle_debug()
	if ROUND_CUE_DEBUG and _round_cue != null and _fight_t - _round_debug_at > ROUND_CUE_DEBUG_EVERY:
		_round_debug_at = _fight_t
		_round_cue.fire()
	if STALL_DEBUG and not _replay_shade.visible and _fight_t - _stall_debug_at > STALL_DEBUG_EVERY:
		_stall_debug_at = _fight_t
		_stall_debug()
	if TURN_END_DEBUG and not _replay_shade.visible and _fight_t - _turn_end_debug_at > TURN_END_DEBUG_EVERY:
		_turn_end_debug_at = _fight_t
		_turn_end_debug()
	if SPEND_DEBUG and not _replay_shade.visible and _fight_t - _spend_debug_at > SPEND_DEBUG_EVERY:
		_spend_debug_at = _fight_t
		_spend_debug()
	if OVERHEAT_DEBUG and not _replay_shade.visible and _fight_t - _overheat_debug_at > OVERHEAT_DEBUG_EVERY:
		_overheat_debug_at = _fight_t
		for k in range(mini(sk.mechs.size(), _mech_views.size())):
			if sk.mechs[k].alive() and sk.mechs[k].unit.shield > 0:
				_overheat_shatter_at(0.0, k, false)
	if _undo_waiting and Time.get_ticks_msec() >= _undo_from:
		_undo_waiting = false
		_refresh_undo()   # the spend's blow has played: the undo opens
	var sec := int(_fight_t)
	if sec != _clock_sec:
		_clock_sec = sec
		_clock_label.text = _clock_text()
	var y := _bg.scan_y()
	for i in range(_mech_3d.size()):
		var view := _mech_3d[i]
		if view == null or i >= _mech_views.size():
			continue
		var v := _mech_views[i]
		if v.size.y <= 0.0:
			continue
		view.set_sweep_screen((y - v.position.y - v.sprite_at.position.y) * view.density)


## The feed's analysis events pick from what is alive right now.
func _live_foe_views() -> Array:
	var out: Array = []
	for v in _view_foe.keys():
		if v.visible and not v.dead:
			out.append(v)
	return out


func _live_mech_views() -> Array:
	var out: Array = []
	for v in _mech_views:
		if not v.dead:
			out.append(v)
	return out


func _live_dice() -> Array:
	var out: Array = []
	for d in _dice:
		if not d.dead and not d.spent and d.face != null:
			out.append(d)
	return out


## The fight's clock in the header, minutes and seconds since the feed opened.
func _clock_text() -> String:
	var sec := maxi(_clock_sec, 0)
	return "%02d:%02d" % [sec / 60, sec % 60]


## The display locks onto every foe's intent: called as a round's intents appear, with the
## round opening's figure, once a round.
func _acquire_intents() -> void:
	if not is_inside_tree():
		return
	Sound.play("round_open")
	for v in _view_foe.keys():
		if v.visible and not v.dead:
			v.acquire()
var _confirm_shade: Control
var _confirm: HudPanel
var _confirm_text: Label
var _confirm_action: Callable = Callable()
var _reroll_btn: HudButton
var _reboot_btn: HudButton   # the reboot's control, the middle of the bottom row: a drop's target and no button, live while any machine may reboot
var _reboot_hover := false   # a die whose machine may reboot is held over REBOOT
## What the screen played for the last spend: {"dead": the foes it showed falling, "rose": those
## among them it showed getting back up}.
var spend_played: Dictionary = {"dead": [], "rose": []}
var _undo_btn: HudButton
var _undo_from: int = 0   # the tick (ms) the undo opens again after a spend, once its blow has played
var _undo_waiting := false   # a spend's blow is playing: _process opens the undo once the clock passes _undo_from
var _end_btn: HudButton
var _overlay: Control
var _overlay_title: Label
var _overlay_text: Label
var _replay_shade: Control            # swallows taps while the enemy's turn replays
var _fx: FeedFX = null                # the display's rare analysis events
var _drag_from: int = -1
## The unit or die whose readout a tap left open, one at a time (Ryan, 29 October: "a tap toggle,
## only one unit popup allowed at a time"; a die's too, 30 October): {"foe": Foe}, {"mech":
## index} or a die's {"die": index}; empty, none.
var _pop: Dictionary = {}
const POP_ALPHA := 0.85   # a unit's readout lets the arrows under it show through (Ryan, 29 October: "slightly translucent"; 2 November: "Increase the opacity of the popups in skirmish a bit", from 0.7)
const POP_GAP := 4.0      # a machine's readout over its gauges
var _drag_over = null                 # what the dragged die is over and may be spent on: a Foe, a MechState or an empty slot
var _round: Dictionary = {}           # the rest of the round as it stands (Skirmish.preview_round): every machine's gauges and warnings, every foe's HP after it
var _round_base: Dictionary = {}      # the same with no die in hand: what each plate shows, and what a die in hand's changes are read against (_update_round)
var _round_base_stamp := ""           # the fight as that baseline read it (_fight_stamp)
var _turns: Array[Foe] = []           # the foes a Lure in hand would turn, their arrows drawn dashed to the die's machine


func setup(skirmish: Skirmish) -> void:
	sk = skirmish
	sk.keeps_undo = true   # the screen's fight keeps the undo's snapshots (the runners never)
	_heat_warned.clear()
	locked.clear()
	for m in sk.mechs:
		locked.append(false)
	if ESSENCE_DEBUG > 0 and sk.state == Skirmish.State.SETUP:
		for ms in sk.mechs:
			for count_id in Effects.kill_counts(ms.unit):
				var short_by := ESSENCE_DEBUG - Effects.stacks_of(ms.unit, str(count_id))
				if short_by > 0:
					Effects.stack(ms.unit, Effects.STATUS[str(count_id)], Effects.status_scope(Effects.STATUS[str(count_id)]), "debug", short_by)
	if sk.state == Skirmish.State.SETUP:
		sk.begin()
	if sk.state == Skirmish.State.ROUND_START:
		_rage_debug()
		sk.start_round()
	if MINE_DEBUG:
		for foe in sk.field_foes():
			if Skirmish.mine_of(foe).is_empty():
				sk._add_mine(foe, 3, {"stacks": {"ablating": 1}, "keywords": ["shock"]})
	_build()
	_refresh()


func _ready() -> void:
	Settings.apply()
	add_child(FramePace.new("skirmish"))   # this screen's 3D at the pace the player set
	Hud.oversample(get_window())   # standalone runs too: text at the glass's density
	if sk == null:
		Settings.field_trial()   # RIFTGATE_REBOOT and the other trials, for a shot or a scene run alone
		setup(_default_skirmish())
	elif _header == null or H != Hud.screen_height(self) or not is_equal_approx(_laid_scale, _device_scale()):
		_build()   # built here for the screen's real height (a taller phone than the design) and its density (a foe's drawing's size)
		_refresh()
	_acquire_intents()
	Sound.music(music_set)   # the flip ENGAGE started (or a boss theme from the field) carries on; a fight resumed from a save flips here


## Standalone default, used when the scene runs on its own (screenshots, quick checks): two
## chained packs of the first faction in content. RIFTGATE_TEAM=badger,clydesdale,kite,baboon overrides the team,
## and an id may carry its branch picks for a look (`macaque@duelist+duelist`, as a Frame's kit in the main menu fields them);
## RIFTGATE_BOSS=1 adds the faction's boss as a third unit; RIFTGATE_COLUMNS=4 widens the formation.
static func _default_skirmish() -> Skirmish:
	var db := ContentDB.load_default()
	var s := Skirmish.new(7, int(OS.get_environment("RIFTGATE_COLUMNS")) if not OS.get_environment("RIFTGATE_COLUMNS").is_empty() else Skirmish.DEFAULT_COLUMNS)
	var team: Array = db.default_team()
	var env := OS.get_environment("RIFTGATE_TEAM")
	if not env.is_empty():
		team = ContentDB.one_of_each_chassis(Array(env.split(",")))   # one of each chassis (27 November)
	# RIFTGATE_PAINT=badger:ff8800/223344,kite:ffffff repaints for a look (primary/secondary).
	var paints := {}
	for spec in OS.get_environment("RIFTGATE_PAINT").split(",", false):
		var kv := spec.split(":")
		if kv.size() == 2:
			var cols := kv[1].split("/")
			var pd := {"primary": Color(cols[0])}
			if cols.size() > 1:
				pd["secondary"] = Color(cols[1])
			paints[kv[0]] = pd
	for spec in team:
		var parts := str(spec).split("@")
		var id := parts[0]
		var picks: Array = Array(parts[1].split("+", false)) if parts.size() > 1 else []
		if db.chassis.has(id):
			var u := db.make_mech(id, s.mechs.size() + 1, Vector2i.ZERO, null, [], picks)   # an id each: a mark that names its machine reads it
			if paints.has(id):
				u.paint = paints[id]
			s.add_mech(u)
	# RIFTGATE_TERRAIN=ruins puts the fight on that ground (BattleMap.TERRAIN_NAMES), for a look.
	var ground := OS.get_environment("RIFTGATE_TERRAIN")
	for t in BattleMap.TERRAIN_NAMES.keys():
		if BattleMap.TERRAIN_NAMES[t] == ground:
			s.terrain = int(t)
	# The first faction's first and last spawn entries: its rank and file, then its support.
	# RIFTGATE_FOES=warrior,goblin:3,cleric puts those foes on instead, by content id and
	# count (heroes included), each its own pack: to see any sprite in the fight.
	var fac := db.default_faction()
	var table: Array = db.spawn_table(fac, 1)   # the standalone fight is tier one
	var uid := 1
	var foes_env := OS.get_environment("RIFTGATE_FOES")
	if not foes_env.is_empty():
		table = []
		for spec in foes_env.split(",", false):
			var kv := spec.split(":")
			if db.foes.has(kv[0]):
				table.append([kv[0], int(kv[1]) if kv.size() > 1 else 1])
		for entry in table:
			var fid := str(entry[0])
			var sq := Unit.pack(uid, "%s pack" % fid, Vector2i.ZERO, db.faction_of_foe(fid), 2, int(entry[1]), fid)
			s.add_foes(db.foes_for(sq), sq)
			uid += 1
		table = []
	for entry in [table[0], table[table.size() - 1]] if not table.is_empty() else []:
		var sq := Unit.pack(uid, "%s pack" % str(entry[0]), Vector2i.ZERO, fac, 2, int(entry[1]), str(entry[0]))
		s.add_foes(db.foes_for(sq), sq)
		uid += 1
	if OS.get_environment("RIFTGATE_BOSS") == "1":
		var boss := db.make_boss(uid, fac)
		s.add_foes(db.foes_for(boss), boss)
	# RIFTGATE_POWERS=recalibrate,retask picks the commander's powers ("none" for none); content's first by default.
	s.set_powers(Commander.build(Commander.picks_from(OS.get_environment("RIFTGATE_POWERS"), db), db))
	return s


# ---------------------------------------------------------------- build

func _build() -> void:
	_laid = false
	for c in get_children():
		if c != _menu and not c is FramePace:   # the menu outlives a rebuild it asked for (a colour change), the screen's pace every one
			c.queue_free()
	_slot_views = [[], []]
	for rank in range(2):
		_slot_views[rank].resize(sk.columns)
		_slot_views[rank].fill(null)
	_massive_views = []
	_massive_views.resize(sk.columns)
	_massive_views.fill(null)
	_twin_views = [[], []]
	for rank in range(2):
		_twin_views[rank].resize(sk.columns)
		_twin_views[rank].fill(null)
	_mech_views.clear()
	_mech_3d.clear()
	_dice.clear()
	_power_views.clear()
	_home.clear()
	_live_tweens.clear()
	_log_full = null
	_chooser = null
	H = Hud.screen_height(self)
	_lay_rows()
	_cam = _field_camera()
	custom_minimum_size = Vector2(W, H)
	Hud.inset_screen(self)   # clear of the phone's corners, cutout and gesture zone
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # text linear; the ground bands and the sprites pin nearest on themselves

	var bg := HudBackdrop.new()
	_lay_ground(bg)
	bg.scan = bool(Settings.display["scan"])   # off: no band, and the machines' traces rest as ink
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_bg = bg
	set_process(true)

	# Header: the round as a tag and the fight's clock beside it, and nothing more of the fight
	# (Ryan, 4 December: "A lot of that stuff is flavour, and useless. Lets just go ROUND 1 . timer
	# and scrap the terrain and "assign.""). The tag holds a round of two figures.
	var tag_w := Hud.mono().get_string_size(Templates.say("hud.round", {"n": 88}), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 32.0
	_header = _tag("", 13, true)
	_place(_header, Vector2(12, 14), Vector2(tag_w, 28))
	_shown_round = 0   # laid out afresh: the round shows without its cue
	_clock_label = Hud.label(_clock_text(), 12, Color(Palette.HUD, 0.7), Hud.mono())
	var clock_x := 12.0 + tag_w + 14.0
	_place(_clock_label, Vector2(clock_x, 20), Vector2(48, 20))
	# LOG left of MENU (Ryan, 3 December: "log can move to a button popup"; 4 December: "Log can go in
	# the top bar, we have space there"): the whole fight so far, full screen, as the battle screen's
	# LOG opens the battle's.
	var log_x := W - 96.0 - 12.0 - 64.0
	_log_btn = HudButton.new("LOG", _toggle_log_full)
	_log_btn.hit_pad = Vector2(0.0, 10.0)   # over the whole bar's height, short of MENU's reach
	_log_btn.tooltip_text = "Every event of the fight so far"
	_place(_log_btn, Vector2(log_x, 10), Vector2(64, 34))
	var menu_btn := HudButton.new("MENU", _open_menu)
	menu_btn.sound = ""   # the menu's own breaker is the sound
	menu_btn.hit_pad = Vector2(12.0, 10.0)   # answers over the whole bar's height and out to the edge
	_place(menu_btn, Vector2(W - 96, 10), Vector2(84, 34))
	# The music ticker fills the rest of the bar up to LOG (Ryan, 25 September).
	var ticker_x := clock_x + 48.0 + 14.0
	_place(MusicTicker.new(), Vector2(ticker_x, 20), Vector2(log_x - 12.0 - ticker_x, 20))
	# The round's turn plays over the bar (Ryan, 9 December: "maybe something in the top bar?").
	_round_cue = RoundCue.new()
	_round_cue.tag = _header
	_round_cue.foot = 54.0
	_place(_round_cue, Vector2.ZERO, Vector2(W, 60))

	# The far side of an Enforcer's ring round its Sprite (EnforcerLayer), under the foes' views.
	_drone_back = Control.new()
	_drone_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drone_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_drone_back)
	# Formation: a slot view a rank a column with a twin slot's right half beside it, and a
	# massive view a column (the twins and the massive hidden until needed). Ranks need no label;
	# the back rank is the one behind.
	for col in range(sk.columns):
		for rank in range(2):
			var v := UnitView.new()
			v.is_enemy = true
			_stack(v)
			var y := FRONT_Y if rank == 0 else BACK_Y
			_stand(v, y, slot_size.y)
			v.empty_pad = true
			v.chip_wrap = _chip_wrap(_rank_x(rank, col))   # a foe's chips wrap at its column, wider than its drawing
			_place(v, Vector2(_rank_x(rank, col) - SLOT_W * 0.5, y), slot_size)
			v.held.connect(_on_foe_held.bind(v))
			v.tapped.connect(_on_foe_tapped.bind(v, rank, col))
			_slot_views[rank][col] = v
			# A twin slot's right-hand half (26 October): the slot's right half while the pair
			# stands, the left half's view taking the other.
			var tv := UnitView.new()
			tv.is_enemy = true
			_stack(tv)
			_stand(tv, y, slot_size.y)
			tv.visible = false
			tv.chip_wrap = _half_wrap()
			_place(tv, Vector2(_rank_x(rank, col), y), Vector2(SLOT_W * 0.5, slot_size.y))
			tv.held.connect(_on_foe_held.bind(tv))
			tv.tapped.connect(_on_foe_tapped.bind(tv, rank, col, true))
			_twin_views[rank][col] = tv
		var mv := UnitView.new()
		mv.is_enemy = true
		mv.massive = true
		_stack(mv)
		_stand(mv, BACK_Y, _massive_size().y)
		mv.visible = false
		mv.chip_wrap = _col_pitch() - 6.0
		_place(mv, Vector2(_col_x(col) - SLOT_W * 0.5, BACK_Y), _massive_size())
		mv.held.connect(_on_foe_held.bind(mv))
		mv.tapped.connect(_on_foe_tapped.bind(mv, -1, col))
		_massive_views[col] = mv
	_pair_marks = PairMarks.new()
	_place(_pair_marks, Vector2.ZERO, Vector2(W, H))
	# The corrupted side's tear, over the foes and their ground alike (Ryan, 23 September:
	# under the sprites it was lost): a screen-reading layer the size of the foes' ground.
	var tear := TearLayer.new()
	tear.clock = bg.time
	var foes_ground := _foes_ground()
	tear.position = foes_ground.position
	tear.size = foes_ground.size
	add_child(tear)
	# The predator sense (the funnel-web, 18 October): the foes' ground and the foes on it
	# dim while an ambusher's die is read or dragged, and the foes looking away get their eyes.
	_prey = PreyLayer.new()
	_prey.position = tear.position
	_prey.size = tear.size
	add_child(_prey)
	# The White Rhino's field (EnforcerLayer's tether): over the foes, so its beam meets its Sprite, and
	# under the powers, the dice, the controls and the machines, so it hides none of them (Ryan, 30
	# November: "It also hides a lot of UI over the dice - is there a way to draw it behind the die layer?").
	_field_layer = Control.new()
	_field_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_field_layer)
	# The Giant Sloth's lights over the slots (LightsLayer), over the foes and under the dice.
	_lights = LightsLayer.new()
	_lights.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lights.columns = sk.columns
	_lights.slot_rect = _slot_global_rect
	_field_layer.add_child(_lights)
	# The foes' intent lines, in the field's band: over the foes, the field and the lights, and
	# under the powers' row, the dice, the controls and the machines (Ryan, 4 December: "intent lines should
	# draw under the dice"), as the field's beam is; the foes' chips and the aim draw over them.
	_arrows = ArrowLayer.new()
	_arrows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_arrows)

	# The commander's powers over the dice, where the log strip stood (Ryan, 3 December: "Go with two
	# slots, they can go where the log is, and log can move to a button popup"): a slot each at the
	# row's ends, Reroll between them (power_slot_rect). A tap reads one, or uses one aimed at nothing;
	# a hold reads any; a drag aims one as a die is aimed.
	for k in range(sk.powers.size()):
		var pv := PowerSlotView.new()
		_place(pv, power_slot_rect(k).position, power_slot_rect(k).size)
		pv.tapped.connect(_on_power_tapped.bind(k))
		pv.held.connect(_read_power.bind(k))   # no whole to show: it reads
		pv.drag_started.connect(_on_power_drag_started.bind(k))
		pv.drag_moved.connect(_on_power_drag_moved)
		pv.drag_ended.connect(_on_power_drag_ended)
		_power_views.append(pv)

	# Dice in the middle, each centred on its mech's spot.
	var n := sk.mechs.size()
	for i in range(n):
		var cx := _slot_x(_mech_slot(i))
		var d := DieFaceView.new()
		_place(d, Vector2(cx - DIE_SIZE * 0.5, DIE_Y), DieFaceView.view_size())
		# A tap reads the die once the double-tap window has passed, so a double-tap, which locks,
		# never flashes the readout open (Ryan, 30 October: "Yeah, agreed to all"); the face lights
		# from the touch so the beat never reads as lag. The die is the one place a tap waits (Ryan,
		# 5 December: the lock "will need to change from hold to double-tap, so that will be the
		# only place the delay will still exist"); a hold opens the whole die, as a hold opens a codex.
		d.confirm_taps = true
		d.tapped.connect(_on_die_tapped.bind(i))
		d.double_tapped.connect(_toggle_lock.bind(i))
		d.held.connect(_open_die_view.bind(i))   # the whole die as the fight has it (Ryan, 23 November)
		d.drag_started.connect(_on_drag_started.bind(i))
		d.drag_moved.connect(_on_drag_moved)
		d.drag_ended.connect(_on_drag_ended)
		_dice.append(d)

	# Reroll on the powers' row between the two powers, about the middle for either thumb (Ryan, 4
	# December: "I think reroll should go between the two powers, first of all, so it's fairly
	# centered for both right and left thumbs"). Far from End turn and from Undo alike, so a thumb
	# going for one cannot land on the other: a reroll is the undo's floor, so the slip from Undo onto
	# it is the dearest on the screen (Ryan, 14 November).
	_reroll_btn = HudButton.new("REROLL", _on_reroll)
	_reroll_btn.sound = ""   # the reroll is its own figure
	_reroll_btn.glyph = "reroll"
	_reroll_btn.font_size = 20
	_reroll_btn.badge_size = 20
	_reroll_btn.center_text = true
	_reroll_btn.tooltip_text = "A reroll never shows the same component twice."
	_place(_reroll_btn, reroll_rect().position, reroll_rect().size)
	# The reboot's control: the middle of the bottom row, between End
	# turn and Undo (his option of 14 November: "keep it centered and put reboot on the bottom
	# middle between end turn and undo"), a drop's target and no button, so it parts the two
	# presses and can be slipped onto by neither. A die dragged onto it gives its machine's turn, and nothing else does (Ryan, 14
	# November: "dragging is the gesture we already have, we should stick with that"; the press
	# that asked which machine, and the one that took the machine being read, were cut on that
	# word the day they were built). It is live while any machine may reboot (one that has spent
	# nothing), dashed at rest since there is nothing to press; a die in hand lights it,
	# pulsing, or darkens it for a machine that may not; it fills under the die and takes the
	# drop a thumb's width past its own edge (REBOOT_DROP). A touch passes through it.
	_reboot_hover = false
	_reboot_btn = HudButton.new("REBOOT")
	_reboot_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reboot_btn.glyph = "shield_vent"
	_reboot_btn.font_size = 20
	_reboot_btn.center_text = true
	_reboot_btn.state_marked = true
	_reboot_btn.socket = true
	_place(_reboot_btn, reboot_rect().position, reboot_rect().size)

	# Mechs: each on its hex of the floor, drawn by the floor's camera, gauges above, chips under.
	for i in range(n):
		var cx := _slot_x(_mech_slot(i))
		var hex_x := _slot_hex_x(_mech_slot(i))
		var ms: Skirmish.MechState = sk.mechs[i]
		var v := UnitView.new()
		v.display_name = ms.unit.display_name
		v.bars_above = true
		var db := ContentDB.load_default()
		var fill := MECH_FILL * float(MechView3D.SIZE_FILL.get(str(db.chassis.get(ms.unit.chassis_id, {}).get("size", "")), 1.0))   # the team in proportion
		var flies := ms.unit.traits.has("flyer")
		v.ground_shadow = true
		v.ground_at = Vector2(MECH_SIZE.x * 0.5, MECH_FOOT)
		v.shadow_rx = fill * PITCH * (0.4 if flies else 0.5)
		v.shadow_ratio = (_cam.row - _cam.horizon) / _cam.focal
		# Mechs are 3D (decided 16 September); headless (and RIFTGATE_MECH3D=off) draws the
		# placeholder shape. A chassis with no model uses the Badger's.
		var look := MechView3D.look_setting()
		_mech_3d.append(null)
		if not look.is_empty():
			var maker := db.maker_of(ms.unit.chassis_id)
			var window := Rect2(Vector2(cx - MECH_SIZE.x * 0.5, MECH_Y) + MECH_WINDOW.position, MECH_WINDOW.size)
			var lift := FLYER_LIFT if flies else (HOVER_LIFT if ms.unit.traits.has("hover") else 0.0)
			var view := MechView3D.make_on_floor(ms.unit.chassis_id, maker, look, {
				"focal": _cam.focal, "height": _cam.height, "principal": Vector2(W * 0.5, _cam.horizon),
				"at": Vector2(hex_x, _cam.depth), "window": window, "fill": fill, "lift": lift,
				"turn": _mech_turn(i),
			}, ms.unit.paint, MechView3D.plan_for(ms.unit, db))
			view.set_sheen(MechView3D.SHEEN_SKIRMISH)   # the rear pose needs more to shine like the codex
			view.pivots = flies or ms.unit.traits.has("hover")   # aims by turning its whole body
			v.sprite_at = MECH_WINDOW
			# Idle: an aircraft hovers, a hover chassis skims, a ground machine stands still
			# (its idle is limb movement, which waits on annotated joints).
			if ms.unit.traits.has("flyer"):
				view.sway = true
				view.sway_bob = 1.4
				view.sway_yaw = 0.06
			elif ms.unit.traits.has("hover"):
				# A hovercraft balances on its cushion as the currents shift it, every way at
				# once (Ryan, 5 October: not the flyers' bob; a platform on the water).
				view.sway = true
				view.sway_bob = 1.0
				view.sway_yaw = 0.04
				view.balance = HoverBalance.new(i + 1)
			view.sway_phase = i * 2.1
			# Hug the model by its framed bounds, never the render read back. The view frames
			# its camera on ready, so the bounds are taken then: connected before add_child,
			# because when the screen is already in the tree ready fires inside it. A screen set
			# up out of the tree has laid its numbers before then, so they are laid again over
			# the model.
			view.ready.connect(func() -> void:
				v.used_override = view.model_rect()
				v.queue_redraw()
				if _laid:
					_refresh_arrows())
			add_child(view)
			_mech_3d[i] = view
			v.sprite = view.texture
			v.sprite_density = view.density
			if look == "clean":
				v.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_place(v, Vector2(cx - MECH_SIZE.x * 0.5, MECH_Y), MECH_SIZE)
		v.held.connect(_on_mech_held.bind(i))
		v.tapped.connect(_on_mech_tapped.bind(i))
		_mech_views.append(v)

	# The White Rhino's Enforcer in flight (its Drone), over the foes, the machines and the intent
	# lines, under the chips and the panels: one for each machine that flies one.
	_enforcers = EnforcerLayer.new()
	_enforcers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enforcers.back = _drone_back
	_enforcers.field_front = _field_layer
	_enforcers.foe_view = _foe_view_for
	_enforcers.mech_view = func(k: int) -> UnitView: return _mech_views[k] if k < _mech_views.size() else null
	_enforcers.mech_3d = func(k: int) -> MechView3D: return _mech_3d[k] if k < _mech_3d.size() else null
	_enforcers.replaying = func() -> bool: return _replay_shade != null and _replay_shade.visible
	_enforcers.scan_y = func() -> float: return _bg.scan_y() if _bg != null else -1000.0
	_enforcers.bearing = func(k: int, foe: Foe) -> float:
		var fv := _foe_view_for(foe)
		return _aim_turn(k, fv) if fv != null else 0.0
	add_child(_enforcers)
	_enforcers.setup(sk)
	if not _enforcers.has_work():
		_enforcers.queue_free()
		_enforcers = null

	# Bottom row: End turn bottom-left, Undo bottom-right, as the map's two are, the intent eye past
	# it at the row's end (eye_rect). There is no withdrawal (the long wall brief 3.5 and 7.5): a
	# fight ends in the pack's fall or the machines' wreck, so no button pulls out of one, and Undo
	# has its corner (Ryan, 9 November: "with withdraw gone from skirmish, there's a lot of free real
	# estate down there. Undo at least should move there"), far from Reroll, whose draw it can never
	# take back.
	_end_btn = HudButton.new("END TURN", _on_end_turn)
	_end_btn.sound = ""   # the lever is the sound
	_end_btn.filled = true
	_place(_end_btn, Vector2(16, BOTTOM_Y), BOTTOM_BTN)
	# Undo (Ryan, 2 November: "undo to your last roll"): its badge says how many spends it reaches,
	# and whether it can be pressed reads by structure (HudButton.state_marked).
	_undo_btn = HudButton.new("UNDO", _on_undo)
	_undo_btn.sound = ""   # the undo plays its own dismiss
	_undo_btn.state_marked = true
	_undo_btn.font_size = 20
	_undo_btn.badge_size = 20
	_undo_btn.tooltip_text = "Take back the last spend, back to the last roll."
	_place(_undo_btn, undo_rect().position, undo_rect().size)
	# The intent eye (Ryan, 23 September: off the ground band): every foe's line drawn or not, the
	# numbers standing on the machines either way.
	_eye = HudButton.new("")
	_eye.glyph = "eye"
	_eye.toggle_mode = true
	_eye.set_pressed_no_signal(show_all_arrows)   # a screen laid again (the controls moved) keeps it as it was
	_eye.tooltip_text = "Show every intent arrow"
	_eye.toggled.connect(_toggle_all_arrows)
	_place(_eye, eye_rect().position, eye_rect().size)

	# While the enemy's turn replays, nothing on the screen takes a tap.
	_replay_shade = Control.new()
	_replay_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_replay_shade.visible = false
	_replay_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_replay_shade)
	# The plaque sits over the foes' rows and above everything but the menu; it places
	# itself on each announcement, since its width is its name's.
	_plaque = Plaque.new()
	_plaque.px = 4.0 * H / BASE_H
	add_child(_plaque)

	# The display reading the fight: every few seconds one brief analysis event on a random
	# unit or die (brackets and a meter, a telemetry box, a tear, a recalculation).
	_fx = FeedFX.new()
	_fx.foe_views = _live_foe_views
	_fx.mech_views = _live_mech_views
	_fx.dice = _live_dice
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)

	# Overlays: the aim, details, codex, confirm, outcome.
	_aim = AimLayer.new()
	_aim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_aim)
	# The foes' chips over their intent lines, the lines over their sprites, and over the crosshair
	# too, so its ring never hides a chip it passes (Ryan, 2 December: "Drawing chips over - sure").
	_chips = ChipLayer.new()
	_chips.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chips.source = func() -> Array: return _view_foe.keys()
	add_child(_chips)

	_details = HudPanel.new(14.0)
	_details.fill_alpha = 1.0   # the powers' slots sit behind it; a readout of text reads over nothing
	# An open readout takes every tap that lands on it (Ryan, 2 November: "i managed to reroll when
	# trying to click a keyword on a unit popup since it was underneath. Popups intuitively should
	# prevent triggering things behind them, even other popup triggers"): a term opens its tip, and
	# a tap anywhere else on it does nothing, never reaching a button, a die or a unit beneath.
	_details.mouse_filter = Control.MOUSE_FILTER_STOP
	_details.visible = false
	_details.custom_minimum_size = Vector2(340, 0)
	add_child(_details)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_child(dv)
	_details_label = Hud.label("", 16, Palette.INK)
	dv.add_child(_details_label)
	_details_entry = EntryReadout.new()
	_details_entry.visible = false
	dv.add_child(_details_entry)

	_build_codex()
	_build_confirm()
	_build_outcome()
	_build_log_full()
	_build_chooser()
	if _menu != null:
		_menu.move_to_front()


## The rows for the glass, laid in `_build`. The foes take the room their stacks need from the top
## (Ryan, 2 December: "Can't we just move the ranks down to make space?", and "a design that requires
## a certain screen size, is probably a bad one"): the back rank under the ground's top (FOES_TOP, the
## 1280 design's scaled to the glass as before), the front rank under it, and the rows under the foes
## (_below) in what is left, each at its own size under its gap. With the controls in the middle the
## console (the powers' row and the dice) keeps its size, and the room to spare is split by
## ROOM_OVER_CONSOLE: its share goes to the field between the front rank and the console, the rest
## between the dice and the machines. With the controls at the bottom it goes to the field
## over the machines, which rest on the powers' row (Ryan, 29 October: "extra black space above that
## doesn't need to be there"). A glass short of room takes it first from the gaps that give way (a
## row's fourth entry, its floor, and its fifth, the order it gives in: the console's pads, its floor
## and its field, FIELD_OVER_CONSOLE and the rest, and in Bottom the gaps round the powers' row;
## Claude's lean, as the log strip once gave way first), then from what a foe keeps: two rows of
## chips where the glass has room for them, one where it does not (FOE_ROWS). Where neither fits (a
## dense 16:9 glass, its foes drawn at three device pixels a sprite pixel), the drawing steps down a
## device pixel a sprite pixel and the rows are tried again, so the rows always fit the glass. `d`
## lays them for that density in place of the glass's (a test's).
const FOE_ROWS := [2, 1]   # the rows of chips a foe keeps room for, roomiest first

func _lay_rows(d: float = 0.0) -> void:
	FOES_TOP = 58.0 * H / BASE_H
	_laid_scale = d if d > 0.0 else _device_scale()
	var below := _below()
	var fixed := BELOW_FOOT
	var give := 0.0   # what the gaps that give way can give
	for b in below:
		fixed += float(b[1]) + float(b[2])
		if b.size() > 3:
			give += float(b[2]) - float(b[3])
	var giving := below.filter(func(b: Array) -> bool: return b.size() > 3)
	giving.sort_custom(func(a: Array, b: Array) -> bool: return int(a[4]) < int(b[4]))
	var room := FOE_ROOM
	var spare := 0.0
	while true:
		var draw_h := UnitView.snap_scale(FOE_FRAME, Vector2(SLOT_W, room), _laid_scale) * FOE_FRAME.y
		var fits := false
		for rows in FOE_ROWS:
			foe_rows = int(rows)
			slot_size = Vector2(SLOT_W, UnitView.stack_above(foe_rows, draw_h) + UnitView.stack_below())
			spare = H - (FOES_TOP + RANK_TOP + slot_size.y * 2.0 + RANK_GAP) - fixed
			fits = spare >= -give
			if fits:
				break
		if fits or draw_h * _laid_scale <= FOE_FRAME.y + 0.5:
			break   # it fits, or the drawing is at one device pixel a sprite pixel, as small as it draws
		room = draw_h - 1.0   # a device pixel a sprite pixel fewer
	var short := maxf(0.0, -spare)   # taken from the gaps that give way, in their order
	var took := {}
	for b in giving:
		took[b[0]] = minf(short, float(b[2]) - float(b[3]))
		short -= float(took[b[0]])
	spare = maxf(0.0, spare)
	var bottom := controls() == "bottom"
	BACK_Y = FOES_TOP + RANK_TOP
	FRONT_Y = BACK_Y + slot_size.y + RANK_GAP
	var y := FRONT_Y + slot_size.y
	for b in below:
		var row := str(b[0])
		y += float(b[2]) - float(took.get(row, 0.0))
		if bottom and row == "MECH_Y":
			y += spare   # the field over the machines
		elif not bottom and row == "GLASS_TOP":
			y += spare * ROOM_OVER_CONSOLE   # the field over the console
		elif not bottom and row == "MECH_Y":
			y += spare * (1.0 - ROOM_OVER_CONSOLE)   # the floor between the console and the machines
		set(row, y)
		y += float(b[1])


## The rows under the foes, top to bottom, as [row, the height of what stands there, its gap over
## it, and for a gap that gives way on a short glass its floor and its turn to give]: in the middle the
## console's glass, the powers' row on it (the commander's powers and Reroll, where the log strip
## stood, Ryan, 3 December), the dice POWERS_DICE_GAP under it, the glass's foot, the machines with
## room for three rows of chips under them (CHIP_ROOM) and the bottom row; with the controls at the bottom
## (Ryan, 29 October: "Skirmish Controls", "bottom" or "middle", Settings;
## RIFTGATE_SKIRMISH_CONTROLS=bottom|middle forces it) the machines right under the foes in one
## scene, their numbers in the gap over them (NUMBERS_UNDER_PLATES, NUMBERS_ROOM), then the powers' row
## and the dice, the dice's foot 16 over the bottom row at the least.
func _below() -> Array:
	var mechs := MECH_SIZE.y + CHIP_ROOM
	if controls() == "bottom":
		return [["MECH_Y", mechs, NUMBERS_UNDER_PLATES + NUMBERS_ROOM], ["ROW_Y", POWERS_H, MECH_POWERS_GAP, MECH_POWERS_GAP_MIN, 0], ["DIE_Y", DIE_SIZE, POWERS_DICE_GAP], ["BOTTOM_Y", BOTTOM_BTN.y, 16.0, 6.0, 1]]
	return [["GLASS_TOP", 0.0, FIELD_OVER_CONSOLE[0], FIELD_OVER_CONSOLE[1], 3], ["ROW_Y", POWERS_H, CONSOLE_PAD_TOP[0], CONSOLE_PAD_TOP[1], 0], ["DIE_Y", DIE_SIZE, POWERS_DICE_GAP],
		["GLASS_END", 0.0, CONSOLE_PAD_FOOT[0], CONSOLE_PAD_FOOT[1], 1], ["MECH_Y", mechs, MECH_UNDER_CONSOLE[0], MECH_UNDER_CONSOLE[1], 2], ["BOTTOM_Y", BOTTOM_BTN.y, 6.0]]


## Device pixels a design pixel on this glass, the window's stretch; 1 off the tree, where the design
## is the glass. A foe's drawing is sized by it (UnitView.snap_scale), and so the rows that hold it.
func _device_scale() -> float:
	if not is_inside_tree():
		return 1.0
	return maxf(0.01, (get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().y)


## A foe's view stacked (UnitView.stacked; Ryan, 2 December): its chips over its full-width gauge,
## its plate under its feet, keeping the rows of chips the glass gives it room for (_lay_rows).
func _stack(v: UnitView) -> void:
	v.stacked = true
	v.bars_above = true
	v.stack_rows = foe_rows


## The least share of its padding a plate narrows to where it would touch its neighbour's (Claude's
## lean, from 11 December's renders: past it the marks crowd their dividers), and the step it narrows by.
const PLATE_PAD_MIN := 0.4
const PLATE_PAD_STEP := 0.01


## The Sprites' plates, a rank's row at a time (a massive foe's stands in the front rank's): every plate
## that would come within a chip's gap of a neighbour's narrows its padding a step, all of them alike,
## while it does and has padding to give (PLATE_PAD_MIN), and a plate clear of its neighbours keeps all
## of its own (Ryan, 12 December: "Go with normal size and squeeze padding evenly as needed"). Fitted
## where each view rests, at every refresh, so a plate the die in hand changes, or a neighbour that
## falls, fits anew.
func _fit_plates() -> void:
	for rank in range(2):
		var row: Array = []   # [view, its left on the screen, its marks' width, its padding's width at all of it, its drawing's centre, its screen span]
		for col in range(sk.columns):
			var views: Array = [_slot_views[rank][col], _twin_views[rank][col]]
			if rank == 0:
				views.append(_massive_views[col])
			for v: UnitView in views:
				v.intent_pad = 1.0
				if not v.visible or v.dead:
					continue
				var widths := v.plate_widths()
				if widths != Vector2.ZERO:
					var at: float = _home.get(v, v.position).x
					row.append([v, at, widths.x, widths.y, v.drawing_rect().get_center().x, v.screen_span(at)])
		row.sort_custom(func(a: Array, b: Array) -> bool: return _plate_left(a) < _plate_left(b))
		var narrowing := true
		while narrowing:
			narrowing = false
			var touching := {}
			for k in range(row.size() - 1):
				if _plate_left(row[k]) + _plate_w(row[k]) + UnitView.CHIP_GAP > _plate_left(row[k + 1]):
					touching[row[k][0]] = true
					touching[row[k + 1][0]] = true
			for v: UnitView in touching:
				if v.intent_pad > PLATE_PAD_MIN:
					v.intent_pad = maxf(PLATE_PAD_MIN, v.intent_pad - PLATE_PAD_STEP)
					narrowing = true
		for p: Array in row:
			(p[0] as UnitView).queue_redraw()


## A plate in _fit_plates' row: its width at its view's padding, and its left edge on the screen.
static func _plate_w(p: Array) -> float:
	return float(p[2]) + float(p[3]) * (p[0] as UnitView).intent_pad


static func _plate_left(p: Array) -> float:
	return float(p[1]) + UnitView.plate_left(float(p[4]), p[5], _plate_w(p))


## Reroll on the powers' row: in its middle, between its two ends, POWER_GAP from each.
func reroll_rect() -> Rect2:
	var left := 12.0 + POWER_W + POWER_GAP
	return Rect2(left, ROW_Y, W - left * 2.0, POWERS_H)


## Where power slot `k` stands: the fight's powers fill the row's two ends either side of Reroll,
## the first half of them (rounded up) at its left and the rest at its right, the slots at one end
## sharing it (two powers since 3 December: one an end), each as tall as the row.
func power_slot_rect(k: int) -> Rect2:
	var n := sk.powers.size() if sk != null else 0
	var on_left := (n + 1) / 2
	var left := k < on_left
	var r := reroll_rect()
	var from := 12.0 if left else r.end.x + POWER_GAP
	var to := (r.position.x - POWER_GAP) if left else W - 12.0
	var count := maxi(1, on_left if left else n - on_left)
	var w := (to - from - POWER_GAP * (count - 1)) / count
	return Rect2(Vector2(from + (k if left else k - on_left) * (w + POWER_GAP), ROW_Y), Vector2(w, POWERS_H))


## REBOOT between END TURN and UNDO, the row's gap either side.
func reboot_rect() -> Rect2:
	var left := 16.0 + BOTTOM_BTN.x + BOTTOM_GAP
	return Rect2(left, BOTTOM_Y, undo_rect().position.x - BOTTOM_GAP - left, BOTTOM_BTN.y)


## UNDO the row's gap short of the intent eye (eye_rect).
func undo_rect() -> Rect2:
	return Rect2(eye_rect().position.x - BOTTOM_GAP - UNDO_W, BOTTOM_Y, UNDO_W, BOTTOM_BTN.y)


## The intent eye ends the bottom row at its margin, as tall as the row and EYE_W wide, wherever the
## controls sit (Ryan, 11 December: "Ok, I cave, we'll put it in the bottom row like you said"),
## slanted as the row's buttons are ("Slant the eye too. Same shape as the others"): the Frames'
## numbers, shown all turn since 10 December, took the gap it floated in between the fields.
func eye_rect() -> Rect2:
	return Rect2(W - 16.0 - EYE_W, BOTTOM_Y, EYE_W, BOTTOM_BTN.y)


## The console's one pane of dark glass with the controls in the middle: from its pad over the powers'
## row to its pad under the dice.
func _console_glass() -> Rect2:
	return Rect2(0.0, GLASS_TOP, W, GLASS_END - GLASS_TOP)


## Where the controls sit (Settings.SKIRMISH_CONTROLS): the environment's, else the setting.
static func controls() -> String:
	var env := OS.get_environment("RIFTGATE_SKIRMISH_CONTROLS")
	if Settings.SKIRMISH_CONTROLS.has(env):
		return env
	var v := str(Settings.display.get("skirmish_controls", "middle"))
	return v if Settings.SKIRMISH_CONTROLS.has(v) else "middle"


## The foes' ground: from above the back rank to the console's glass, or with the controls at the bottom
## to the machines.
func _foes_ground() -> Rect2:
	var top := FOES_TOP
	var bottom := (MECH_Y + 4.0) if controls() == "bottom" else GLASS_TOP
	return Rect2(0.0, top, W, bottom - top)


## The floor's camera (the field, above), for the rows as laid: the horizon a little above the
## back rank's feet (HORIZON_OVER_FEET), the machines' hex row MECH_FOOT into theirs. focal in design pixels,
## height and depth (to the machines' row) in hexes, shift the lattice's offset in depth so a
## row of hex centres runs through the machines' feet: the half-offset row (centres at x = n +
## 1/2) for an even number of spots, the other for an odd one.
func _field_camera() -> Dictionary:
	var horizon := BACK_Y + slot_size.y - UnitView.stack_below() - HORIZON_OVER_FEET
	var row := MECH_Y + MECH_FOOT
	var d := row - horizon
	var focal := d / tan(deg_to_rad(FIELD_THETA))
	var depth := focal / PITCH
	var half := 0.5 if _slot_count() % 2 == 0 else 0.0
	var shift := depth - (roundf(depth / sqrt(3.0) - half) + half) * sqrt(3.0)
	return {"horizon": horizon, "row": row, "focal": focal, "height": d / PITCH, "depth": depth, "shift": shift}


## A point on the floor (x across, z deep, in hexes) on the screen.
func _on_floor(x: float, z: float) -> Vector2:
	return Vector2(W * 0.5 + _cam.focal * x / z, _cam.horizon + _cam.focal * _cam.height / z)


## The squad's spots: SLOTS, or more for a bigger squad.
func _slot_count() -> int:
	return maxi(SLOTS, sk.mechs.size())


## The spot machine `i` stands in: a squad of one or two in the middle hexes, the outer ones
## left empty (Ryan, 29 October), a squad of three from the left.
func _mech_slot(i: int) -> int:
	return sk.mech_spot(i)   # the sim's rule, so the foe a machine faces is the one drawn in front of it


## How far machine `i` turns from facing the foes, toward the middle (Ryan, 29 October: "player
## units on the left side can face slightly to the right, and units on the right can face
## slightly left"): MechView3D's turn, positive to the machine's left.
func _mech_turn(i: int) -> float:
	return signf(_slot_hex_x(_mech_slot(i))) * FIELD_TURN


## A spot's place across the floor, in hexes from the middle, and on the screen.
func _slot_hex_x(i: int) -> float:
	return float(i) - float(_slot_count() - 1) * 0.5


func _slot_x(i: int) -> float:
	return W * 0.5 + _slot_hex_x(i) * PITCH


## A foe's view stands on its rank's feet line (or a massive one's, the front rank's), its plate's
## room under it, its shadow flattened as the floor is there.
func _stand(v: UnitView, top: float, tall: float) -> void:
	v.ground_shadow = true
	v.feet_y = tall - UnitView.stack_below()
	v.shadow_ratio = clampf((top + v.feet_y - _cam.horizon) / _cam.focal, 0.14, 0.6)


## A massive foe's view: its column across both ranks, from the back rank's top to the front rank's
## plate, standing on the front rank's feet line.
func _massive_size() -> Vector2:
	return Vector2(SLOT_W, FRONT_Y + slot_size.y - BACK_Y)


## How wide a twin's chips run in its half of the slot: half its column's rows, less a gap between
## the two halves'.
func _half_wrap() -> float:
	return (_col_pitch() - 6.0) * 0.5 - 3.0


## The field (the const block above): the other world's backdrop over the whole of it, our floor
## laid over that below its seam (under the console's glass in the middle, at the machines'
## backs at the bottom), the rules at its edges and the squad's hexes marked, an empty spot's
## dashed.
func _lay_ground(bg: HudBackdrop) -> void:
	var bottom := controls() == "bottom"
	var foes := _foes_ground()
	var end := (ROW_Y - 12.0) if bottom else (BOTTOM_Y - 16.0)
	var field := Rect2(0.0, foes.position.y, W, end - foes.position.y)
	var camera := {"horizon": _cam.horizon - field.position.y, "focal": _cam.focal, "height": _cam.height, "shift": _cam.shift}
	var backdrop := camera.duplicate()
	backdrop.merge({"biome": _biome(), "dim": 0.9})
	var floor := camera.duplicate()
	floor.merge({"seam": (foes.end.y if bottom else (ROW_Y + DIE_Y) * 0.5) - field.position.y, "seam_band": 34.0, "grid": 0.14, "grid_fade": 220.0})
	bg.grounds = [[field, sk.terrain, sk.rng.seed, "backdrop", backdrop], [field, sk.terrain, sk.rng.seed + 1, "floor", floor]]
	bg.rules = [field.position.y, field.end.y]
	bg.glass = []
	if not bottom:
		# The console floats on the floor: one pane of dark glass from the powers' row to under the
		# dice, so neither the floor nor a pane's edge shows in the gap between the row and the dice
		# (Ryan, 4 December: "keep the mask in the gap between", then "that faint divider line between
		# dice and buttons can go").
		bg.glass.append(_console_glass())
	var r := 1.0 / sqrt(3.0)
	var corners := [Vector2(0.0, r), Vector2(0.5, r * 0.5), Vector2(0.5, -r * 0.5), Vector2(0.0, -r), Vector2(-0.5, -r * 0.5), Vector2(-0.5, r * 0.5)]
	bg.marks = []
	var first := _mech_slot(0)
	for i in range(_slot_count()):
		var pts := PackedVector2Array()
		for c in corners:
			pts.append(_on_floor(_slot_hex_x(i) + c.x, _cam.depth + c.y))
		bg.marks.append([pts, i < first or i >= first + sk.mechs.size()])


## The fight's domain, by its bleed in content: the domain most of the foes come from.
func _biome() -> String:
	var db := ContentDB.load_default()
	var count := {}
	for f in sk.field_foes():
		var fac := db.faction_of_foe(str(f.content_id))
		if not fac.is_empty():
			count[fac] = int(count.get(fac, 0)) + 1
	var best := db.default_faction()
	for fac in count.keys():
		if int(count[fac]) > int(count.get(best, 0)):
			best = fac
	return str(db.factions.get(best, {}).get("bleed", ""))


## A log body: bbcode, sized by its content, filling its scroller's width.
func _log_label(size_px: int) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("normal_font", Hud.mono())
	l.add_theme_font_size_override("normal_font_size", size_px)
	l.add_theme_color_override("default_color", Palette.HUD)
	return l


## The log full screen, from LOG: the whole fight so far in a bigger face, on a shade. A tap on
## the shade or CLOSE puts it away.
func _build_log_full() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.visible = false
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_toggle_log_full())
	add_child(shade)
	_log_full = shade
	var panel := HudPanel.new(18.0)
	panel.position = Vector2(16, 40)
	panel.size = Vector2(W - 32, H - 80)
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := _tag("LOG // EVERY EVENT", 12, true)
	head.custom_minimum_size = Vector2(220, 26)
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(head)
	_log_full_scroll = _log_scroller()
	_log_full_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_log_full_scroll)
	_log_full_text = _log_label(18)
	_log_full_scroll.add_child(_log_full_text)
	var close := HudButton.new("CLOSE", _toggle_log_full)
	close.sound = "ui_back"
	close.custom_minimum_size = Vector2(0, 52)
	col.add_child(close)


func _toggle_log_full() -> void:
	if _log_full == null:
		return
	_log_full.visible = not _log_full.visible
	if _log_full.visible:
		_log_full_text.text = _log_text()
		_scroll_to_end(_log_full_scroll)


func _build_codex() -> void:
	# Codex: a hold opens it; a tap anywhere outside closes it (`CodexBox`).
	_codex = CodexBox.new()
	add_child(_codex)


func _build_confirm() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	_confirm_shade = shade
	_confirm_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_shade.visible = false
	_confirm_shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_hide_confirm())
	add_child(_confirm_shade)
	_confirm = HudPanel.new(22.0)
	_confirm.custom_minimum_size = Vector2(520, 0)
	_confirm.visible = false
	_place(_confirm, Vector2(100, 560), Vector2(520, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	_confirm.add_child(v)
	_confirm_text = Hud.label("", 20, Palette.INK)
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_confirm_text.custom_minimum_size = Vector2(470, 0)
	v.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var no := HudButton.new("NO", _hide_confirm)
	no.sound = "ui_back"
	no.custom_minimum_size = Vector2(0, 54)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no)
	var yes := HudButton.new("YES", _confirm_yes)
	yes.sound = "confirm"
	yes.filled = true
	yes.custom_minimum_size = Vector2(0, 54)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(yes)


func _build_outcome() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.72)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)
	var oc := CenterContainer.new()
	oc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(oc)
	var op := HudPanel.new(28.0)
	oc.add_child(op)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 14)
	op.add_child(ov)
	_overlay_title = Hud.label("", 44, Palette.HUD, Hud.display_bold())
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(_overlay_title)
	_overlay_text = Hud.label("", 18, Palette.MUTED)
	_overlay_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_overlay_text.custom_minimum_size = Vector2(420, 0)
	ov.add_child(_overlay_text)
	_outcome_extra = null
	if outcome_extra.is_valid():
		_outcome_extra = outcome_extra.call()
		if _outcome_extra != null:
			ov.add_child(_outcome_extra)
	var back := HudButton.new(back_label, func() -> void: back_requested.emit())
	back.sound = "ui_back"
	back.custom_minimum_size = Vector2(0, 54)
	ov.add_child(back)


## Enemy column centres: three columns at a wide pitch, four at a tight one. A massive foe stands
## here, filling both ranks of its column.
func _col_x(col: int) -> float:
	return W * 0.5 + (col - (sk.columns - 1) * 0.5) * _col_pitch()


## How far each rank stands off its column's centre: the front rank a little to the left and the
## back a little to the right (Ryan, 9 November: "the lines should come from the intent chip, and
## always from the intent chip's middle. A slight offset or squeezing would fix the rest, whether
## that's moving the front rank, back rank, or both"), so one column's two foes aiming at the
## machine below draw a narrow V from their intent chips, never one line, the back's passing clear
## of the front's intent chip. Both ranks move, so the parting is twice what either rank gives up;
## a squeeze would part the outer columns and barely the inner, where the pitch is narrowest.
const RANK_SHIFT := 18.0


## A foe's slot centre across the screen: its column's, its rank's slight shift off it.
func _rank_x(rank: int, col: int) -> float:
	return _col_x(col) + (-1.0 if rank == 0 else 1.0) * RANK_SHIFT


## How wide a foe's chip rows run before they wrap, for a view centred at `x`: its column's pitch
## less the gap between two columns' rows; an outer view the shift moved toward the screen's edge
## (the front rank's first, the back rank's last) loses only what its rows would hang past the glass,
## so a full row, held on the screen, keeps the same gap to its neighbour's as every other (Ryan, 9
## November: "What happens to back rank enemies with a lot of chips if they're that close to the
## right edge?").
func _chip_wrap(x: float) -> float:
	var w := _col_pitch() - 6.0
	var over := maxf(maxf(0.0, x + w * 0.5 - (W - 2.0)), maxf(0.0, 2.0 - (x - w * 0.5)))
	return w - over


## The formation's columns apart.
func _col_pitch() -> float:
	var n := sk.columns
	return 210.0 if n <= 3 else minf(176.0, (W - 16.0) / n)


func _place(c: Control, pos: Vector2, sz: Vector2) -> void:
	c.position = pos
	c.size = sz
	_home[c] = pos
	add_child(c)


## A filled, non-interactive readout tag such as "LOG // EVERY EVENT".
func _tag(text: String, size_px: int, mono: bool) -> HudButton:
	var t := HudButton.new(text)
	t.filled = true
	t.mono = mono
	t.font_size = size_px
	t.slant_px = 8.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# ---------------------------------------------------------------- refresh

func _refresh(save: bool = true) -> void:
	var assigning := sk.state == Skirmish.State.ASSIGN
	_update_preview()
	_update_round()
	_header.text = Templates.say("hud.round", {"n": sk.round})
	_header.queue_redraw()
	if sk.round != _shown_round:
		if _shown_round > 0 and _round_cue != null:
			_round_cue.fire()   # the number turns: the bar says so (the fight's first round and a resume show without it)
		_shown_round = sk.round
	_view_foe.clear()

	var targets: Array[Foe] = []
	var support: Array[Skirmish.MechState] = []   # the machines a dragged buff may land on
	var seconds: Array = []   # a pending Swap's second targets: foes and empty slots (Vector2i)
	var aims: Array[Vector2i] = []   # the lights in hand: every slot an aim, a Sprite's or an empty one
	var aimed: Array[Vector2i] = []  # and the wave of the slot they are held over
	if not _pending.is_empty():
		seconds = _swap_seconds()
		for x in seconds:
			if x is Foe:
				targets.append(x)
	elif _power_from >= 0:
		targets = _power_foes()   # a power aimed at a Sprite lights the Sprites it may land on; one aimed at a Frame the machines and dice (_power_targets)
	elif _drag_from >= 0:
		var dm: Skirmish.MechState = sk.mechs[_drag_from]
		var f := sk.spend_face(dm)   # the charged form when it goes out charged, the form its Charges pick
		if f != null and f.lights:
			aims = sk.light_aims()
			if _drag_over is Vector2i:
				aimed = sk.light_wave(_drag_over)
		if f != null and f.is_attack():
			targets = sk.targets_for_face(dm, f)
		elif f != null and f.on_machines():
			support = sk.machine_targets_for(dm, sk.entry_in_use(dm, f))
	_show_lights(aimed)

	var pairs: Array = []   # [left view, right view, left foe, right foe]: the twin slots shown this refresh
	for col in range(sk.columns):
		var front_foe := sk.foe_at(0, col)
		var massive := front_foe != null and front_foe.is_massive()
		var mv: UnitView = _massive_views[col]
		mv.visible = massive
		if massive:
			_fill_foe_view(mv, front_foe, targets, col)
			_view_foe[mv] = front_foe
		for rank in range(2):
			var v: UnitView = _slot_views[rank][col]
			v.visible = not massive
			var tv: UnitView = _twin_views[rank][col]
			var foe := sk.foe_at(rank, col)
			var twin: Foe = sk.twins.get(Vector2i(rank, col), null) if not massive and foe != null else null
			# A twin slot (the Gel's pair, 26 October): the left half's view takes the slot's left
			# half and the right half's view the other, each foe its own target; a plain slot is
			# one view across the whole.
			var at := Vector2(_rank_x(rank, col) - SLOT_W * 0.5, FRONT_Y if rank == 0 else BACK_Y)
			var half := Vector2(SLOT_W * 0.5, slot_size.y)
			v.chip_wrap = _chip_wrap(_rank_x(rank, col))
			if twin != null:
				_half_sides[foe] = 0
				_half_sides[twin] = 1
				v.chip_wrap = _half_wrap()   # each half's chips over its own half, apart from its twin's
				_lay(v, at, half)
				_lay(tv, at + Vector2(SLOT_W * 0.5, 0.0), half)
				tv.visible = true
				tv.modulate = Color.WHITE
				_fill_foe_view(tv, twin, targets, rank * sk.columns + col + 11)
				_view_foe[tv] = twin
				pairs.append([v, tv, foe, twin])
			elif foe != null and not massive and is_half(foe):
				# A half alone keeps its half of the slot, on its side (Ryan, 2 November: "a half unit
				# should not take the full unit slot when it's other half dies, only when both are
				# vacated does it return to a full size slot"); its twin's half stands empty.
				tv.visible = false
				v.chip_wrap = _half_wrap()
				_lay(v, at + Vector2(SLOT_W * 0.5 * int(_half_sides.get(foe, 0)), 0.0), half)
			else:
				tv.visible = false
				_lay(v, at, slot_size)
			if massive:
				continue
			if foe == null and sk.corpses.has(Vector2i(rank, col)):
				# A fallen part its core will regrow holds its slot (Ryan, 7 November: "anything
				# that regrows should leave it's corpse in place, to make it clear"): drawn as it
				# fell, dimmed and greyed, saying when it regrows; no target.
				var corpse: Foe = sk.corpses[Vector2i(rank, col)]
				_fill_foe_view(v, corpse, [], rank * sk.columns + col)
				v.dead = true
				v.intent = _regrow_text(corpse)
				v.intent_kind = ""
				v.highlight = false
				v.modulate = Color(1, 1, 1, 0.7)
				v.queue_redraw()
				continue
			if foe == null:
				# An empty slot.
				v.display_name = ""
				v.bars = []
				v.intent = ""
				v.intent_kind = ""
				v.statuses = []
				# A slot a pending Swap may move its foe into, or the lights in hand may be aimed at.
				v.highlight = seconds.has(Vector2i(rank, col)) or aims.has(Vector2i(rank, col))
				v.dead = false
				v.sprite = null
				_settle(v)   # a hit still playing on the foe that stood here would end at full brightness
				v.modulate = Color(1, 1, 1, 0.75 if v.highlight else 0.3)
				v.queue_redraw()
				continue
			v.modulate = Color.WHITE
			_fill_foe_view(v, foe, targets, rank * sk.columns + col)
			_view_foe[v] = foe

	# An area weapon in hand reads a twin slot as one: one bracket round the pair, never two,
	# whichever half it lands on behind the scenes.
	var marks: Array = []
	if _drag_from >= 0:
		var dm: Skirmish.MechState = sk.mechs[_drag_from]
		var df := sk.spend_face(dm)
		for p in pairs:
			var lv: UnitView = p[0]
			var rv: UnitView = p[1]
			if df == null or not df.is_attack() or not (lv.highlight and rv.highlight):
				continue
			var ef := sk.entry_in_use(dm, df, p[2])
			if not (ef.has_area() or ef.reaches_all):
				continue
			lv.highlight = false
			rv.highlight = false
			lv.queue_redraw()
			rv.queue_redraw()
			var a := lv.drawing_rect()
			var b := rv.drawing_rect()
			marks.append(Rect2(_home.get(lv, lv.position) + a.position, a.size).merge(Rect2(_home.get(rv, rv.position) + b.position, b.size)).grow(6.0))
	if _pair_marks != null:
		_pair_marks.set_rects(marks)
	_fit_plates()

	var power_aims := _power_targets()   # the machines a power in hand may land on
	for i in range(sk.mechs.size()):
		var ms: Skirmish.MechState = sk.mechs[i]
		var v := _mech_views[i]
		# The forecast counts this die's own heat only while it is being dragged: shown
		# unasked, it read as something done to the mech rather than by the player.
		var fc: Dictionary = _forecast_for(i) if assigning and ms.alive() else {}
		# Shield above hull: it is what the enemy meets first, and it drops first. The eighth: the gauge as
		# the die in hand's spend leaves it, a gain the round then takes back shown from there (Ryan, 20
		# December: "The Storm petrel doesn't preview the shield it gains by heating").
		v.bars = [
			[ms.unit.shield, ms.unit.shield_max, Palette.SHIELD, fc.get("shield_after", ms.unit.shield), 0, 1 if ms.shield_broken else 0, 0, fc.get("shield_spend", ms.unit.shield)],   # the sixth: a broken shield (the reboot's trial), drawn on the gauge as a dashed frame
			[ms.unit.hull, ms.unit.hull_max, Palette.HULL, fc.get("hull_after", ms.unit.hull), 0, 0, 0, fc.get("hull_spend", ms.unit.hull)],
			[ms.heat, ms.heat_max, Palette.HEAT, fc.get("heat_after", ms.heat), 0, 0, 0, fc.get("heat_spend", ms.heat)],
		]
		if _shown_gauges.has(i):
			# A last act on its way, or a spend's own steps (_land_spend_step): the gauges hold what
			# they were until it lands.
			var held: Array = _shown_gauges[i]
			v.bars[0] = [int(held[0]), ms.unit.shield_max, Palette.SHIELD, int(held[0])]
			v.bars[1] = [int(held[1]), ms.unit.hull_max, Palette.HULL, int(held[1])]
			if held.size() > 2:
				v.bars[2] = [int(held[2]), ms.heat_max, Palette.HEAT, int(held[2])]
		# The Charges it banks (the Swallowtail's Muster, 21 October; the Giant Sloth's Power, Ryan, 29
		# November: "two separate segments on its resource bar"): a filling gauge under the heat, a
		# notch a Charge, the points it holds against its cap.
		var gauge := Skirmish.charge_gauge(ms)
		if not gauge.is_empty():
			v.bars.append([int(gauge[0]), int(gauge[1]), Palette.SELECT, int(gauge[0]), int(gauge[2])])
		# The magazine (the Musk Ox's, 21 October): a bar under the heat, a notch an ammo, the
		# dragged gun's price pending on it.
		if ms.ammo_max > 0:
			var after := ms.ammo
			if _drag_from == i and ms.face() != null:
				after = maxi(0, ms.ammo - sk.ammo_price_of(ms, sk.spend_face(ms)))
			v.bars.append([ms.ammo, ms.ammo_max, Palette.SELECT, after, 1])
		v.dead = not ms.alive()
		# What the model holds while the machine carries a status (the Polar Bear's seal, the
		# Cassowary's spin), and its numbers on its count displays (the Cassowary's capacitor).
		if i < _mech_3d.size() and _mech_3d[i] != null:
			_mech_3d[i].hold_statuses(ms.unit)
			_mech_3d[i].show_counts(ms)
			_mech_3d[i].show_heat(ms)   # its heat glow follows its gauge (the Puffin's)
		if not SEAL_DEBUG:
			v.shell = ms.alive() and Effects.is_sealed(ms.unit)   # the sealed form's shell (the Polar Bear's, 2 November)
		v.away = Skirmish.is_swallowed(ms)   # a foe's swallow (30 October): out of the fight, a ghost of itself
		# A capped store as a bar under the heat (Ryan, 21 and 22 October: every store a bar;
		# 10 November: in the heat bar's shape, a segment a stack up to its cap), in its chip's
		# colour and place.
		v.store = []
		for id in Effects.STATUS.keys():
			var cap := Effects.store_cap(ms.unit, str(id)) if (Effects.STATUS[id].get("tags", []) as Array).has("store") else 0
			if cap <= 0 or int(Effects.STATUS[id].get("step", 0)) > 0:
				continue   # a store banked in Charges is the charge gauge above (Power), never cells
			var glows := bool(Effects.STATUS[id].get("glows_full", false))
			v.store = [cap if glows and FULL_GLOW_DEBUG else Effects.banked(ms.unit, str(id)), cap, _chip_colour(str(id)), status_glyph(str(id)), glows]
			break
		v.highlight = support.has(ms) or power_aims.has(i)
		v.statuses = []
		for r in _mech_rows(i):
			v.statuses.append([r[0], r[1], r[3], r[4] if r.size() > 4 else "status", r[5] if r.size() > 5 else ""])
		v.queue_refresh()
		var d := _dice[i]
		# The die in hand stays in its tray and shows what it will deal where it is aimed (22
		# November: the finger covered a die carried under it): over a foe it may strike, its
		# missing hull, a status on it, its armour and the keywords its rank grants (10 October),
		# a gated keyword's chip struck where it will not land; over a machine a shield may land
		# on, what it gives there (21 October); anywhere else, the plain entry and number.
		var over_foe: Foe = _drag_over if _drag_from == i and _drag_over is Foe else null
		var over_ally: Skirmish.MechState = _drag_over if _drag_from == i and _drag_over is Skirmish.MechState else null
		# A condition met glows (Ryan, 14 December), in the tray by what its machine holds, over a
		# Sprite by what the blow previewed there finds, and over a Frame by what it does there. One that
		# changes what the piece does holds its gear (17 December): the Booster's act again over an
		# ally it buys a turn, and anywhere but over a Frame while any ally's turn is for sale; over
		# itself, its reroll ("When empowered, the default should be to show the extra action one, and
		# change back to reroll when hovered over self").
		var blow: Dictionary = _round.get("spend", {}).get(over_foe, {}) if over_foe != null else {}
		d.glow = not ms.assigned and sk.condition_met(ms, ms.face(), over_foe, int(blow.get("taken", -1)), over_ally)
		d.met.clear()
		var buys := sk.buys_action(ms, ms.face(), over_ally) if over_ally != null else sk.buys_any_action(ms, ms.face())
		if not ms.assigned and buys:
			d.met.append("action_price")
		var sf := sk.shown_face(ms, sk.spend_face(ms), over_foe)   # reach as the passive reads it now, the charged form when it goes out charged
		# Over REBOOT, the die of a machine whose reboot fires a piece first shows what the drop
		# brings up (the Whip Scorpion's Death Ray, at the number its heat makes now), or over
		# CANCEL the entry it goes back to.
		var swap: Face = reboot_swap(ms) if _drag_from == i and _reboot_hover else null
		if swap != null:
			sf = sk.shown_face(ms, swap, null)
		if _drag_from == i and _drag_over is Skirmish.MechState and sf != null and sf.kind == Face.Kind.SHIELD:
			d.set_face(sf, str(sk.shield_amount(ms, sf, _drag_over)))
		else:
			var number := _die_number(ms, sf, over_foe)
			d.set_face(sf, str(number[0]), bool(number[1]))   # and the number the blow will deal, a strike's, or its total on the Sprite in hand
		var gates: Array[int] = []
		if _drag_from == i:
			gates.assign(sk.shut_gates(ms, sf, over_foe))
		d.shut = gates
		d.ricochet = _ricochets(ms, sf) if not ms.assigned and ms.alive() else 0   # the strikes of 1 its Ricochet adds after each shot
		d.offhand = _offhand_box(ms, sf, over_foe) if not ms.assigned and ms.alive() else []   # its offhand's armament riding it, its mark and what it gives (the Macaque's)
		d.parry = _parry_of(ms, sf) if not ms.assigned and ms.alive() else 0   # its Parry's return on the next strike
		d.upgrades = Effects.steps_on(ms.unit, ms.die.faces[ms.face_index]) if ms.face_index >= 0 and ms.face_index < ms.die.faces.size() else 0   # a chevron each step taken on the piece showing
		d.zap_cost = _zap_cost(ms, sf) if not ms.assigned and ms.alive() else 0   # the shield its zap will pay (the Buzzard's)
		d.passing = int(sk.pass_preview(ms, sf)["heat"]) if sf != null and sf.passes_heat and not ms.assigned and ms.alive() else 0   # the heat its dump would pass (the Puffin's)
		d.form_mark = form_mark(ms, sf) if not ms.assigned and ms.alive() else ""   # it seals its machine or opens it
		d.corrupted = Effects.corrupt_stacks(ms.unit, ms.face_index) if ms.face_index >= 0 else 0
		# A dark entry shows the rounds it has left, this one included (the cooldown row).
		d.dark = Effects.dark_rounds(ms.unit, ms.face_index, sk.round) if sf != null and sf.disabled else 0
		# Its own face under the dark's veil (Ryan, 23 November: "they should have effects they
		# apply on top of the face"), what it would do were it lit; a jam's veil apart from a cooldown's.
		d.under = sk.shown_face(ms, ms.die.faces[ms.face_index]) if sf != null and sf.disabled and ms.face_index >= 0 and ms.face_index < ms.die.faces.size() else null
		d.jammed = d.under != null and Effects.cleansable_disable(ms.unit, ms.face_index)
		d.cooldown = sf.cooldown_rounds() if sf != null else 0   # the rounds a spend darkens it: a cost along its foot
		# A stepping die's next chamber, where its next roll steps it; held over a target it may be
		# spent on, a Rapid or Instant entry shows the random roll it acts again on in its place (the
		# Cassowary's: Ryan, 17 December, "spinner should keep the next, but change to the jump when
		# its being hovered"; 18 December, "rapid or instant does a fully random roll").
		d.next_face = sk.next_face(ms) if ms.alive() else null
		d.next_random = d.next_face != null and _drag_from == i and _drag_over != null and not ms.assigned and sf != null and sf.acts_again()
		if d.next_face == null and ms.alive():
			d.next_face = sk.turn_face(ms)   # the entry a one-of-each die turns to once this is spent (the Swift's), when one stands
		d.next_number = sk.shown_number_text(ms, d.next_face) if d.next_face != null and d.next_face.is_weapon() else ""   # its blow as it would deal it now
		d.slot = ms.face_index + 1   # its place on the die: a reroll onto a copy shows by it
		d.spent = ms.assigned
		d.dead = not ms.alive()
		d.held_over = ms.held_entry >= 0   # a commander's Lock In: locked this round, used or not, its entry kept into the next
		d.aimed = power_aims.has(i)
		d.locked = locked[i] or ms.held_entry >= 0
		d.can_tap = ms.alive()   # a tap reads the die, spent too, and the one waiting on a Swap's second target
		# A die done still lifts while its machine may reboot (the Swift's, after its one action
		# with nothing lit to flip to): REBOOT is the one place it lands. The die waiting on a
		# Swap's second target lifts again to aim anew.
		d.can_drag = assigning and ms.alive() and (not ms.assigned or sk.can_reboot(i))
		d.modulate = Color.WHITE   # the die never leaves its tray: the aim leaves it (AimLayer)
		d.queue_redraw()
	if _drag_from < 0:
		_pin_aim()   # a waiting Swap's crosshair held on its first target, wherever the field now lays it
	if _power_from < 0:
		_pin_power_aim()   # and a waiting Decoy's on its Sprite

	_refresh_powers()
	_refresh_log()
	# A die in hand that would bring the team a reroll lights REROLL and shows the count it
	# would leave (15 November: the grant's own preview, no buff and no chip).
	var gained := int(_round.get("rerolls", 0)) if assigning else 0
	_reroll_btn.badge = "×%d" % sk.rerolls_left if gained <= 0 else "×%d+%d" % [sk.rerolls_left, gained]
	_reroll_btn.set_granting(gained > 0)
	_reroll_btn.set_enabled(assigning and sk.can_reroll() and not _reroll_indices().is_empty())
	var note := drain_note(sk, _drain_landed, _drain_pending)
	_reroll_btn.set_draining(str(note[0]), bool(note[1]))
	if _reboot_btn != null:
		var may := assigning and _pending.is_empty() and _any_may_reboot()
		if _drag_from >= 0:
			may = may and sk.can_reboot(_drag_from)   # a die in hand: its target, or dark for a machine that may not
		_reboot_btn.set_enabled(may)
		_dress_reboot()
	_refresh_undo()
	_end_btn.set_enabled(assigning)
	# Nothing left to spend, rerolls aside: END TURN is the next thing to press (Ryan, 25 October).
	var left := false
	for i in range(sk.mechs.size()):
		left = left or sk.can_spend(i)
	_end_btn.set_pulse(assigning and not left)
	_show_pop()
	_refresh_arrows()
	_laid = true
	_refresh_prey()
	if save and autosave.is_valid():
		autosave.call()


## The round preview a machine's gauges and warnings read now (_update_round): the round as it
## stands, the dragged die's own spend counted over the foe under the finger, the lure's turn
## while a die in hand would turn foes. Empty for a wreck or outside the player's turn.
func _forecast_for(i: int) -> Dictionary:
	var ms: Skirmish.MechState = sk.mechs[i]
	if not ms.alive() or sk.state != Skirmish.State.ASSIGN:
		return {}
	var all: Array = _round.get("mechs", [])
	return all[i] if i < all.size() else {}


## The lure preview (22 October): while a die whose entry Lures is dragged over a foe it may be
## spent on, or read or dragged anywhere when it reaches every foe (the Shift Whistle's), the foes
## it would turn draw their arrows dashed to its machine, and the round preview reads the round as
## the lure would leave it (_update_round): the lured blows, the brace, the heat a passive banks
## from them (the Whip Scorpion's).
func _update_preview() -> void:
	_turns = []
	if sk.state != Skirmish.State.ASSIGN or not _pending.is_empty():
		return
	var i := _drag_from if _drag_from >= 0 else _read_die()
	if i < 0 or i >= sk.mechs.size():
		return
	var ms: Skirmish.MechState = sk.mechs[i]
	var aimed: Foe = _drag_over if _drag_from >= 0 and _drag_over is Foe else null
	_turns = sk.lure_turns(ms, aimed)


## The round preview for this refresh (Skirmish.preview_round; Ryan, 26 October: it accounts for
## everything that will happen but chance and the player's own choices, and "Die faces only apply
## to the preview when hovered over a valid target"): the die in hand counts dragged over somewhere
## it may be spent, or read or dragged anywhere when its Lure reaches every foe (any foe it turns
## is its target, its pieces dealing no damage). While a Swap waits on its second target the round
## as it stands, the die uncounted (the audit's Bug 16: the gauges fell back to the bot's estimate
## there, which knows no coming chips, no next-in-line pick and no last act).
func _update_round() -> void:
	_round = {}
	if sk.state != Skirmish.State.ASSIGN:
		_round_base = {}   # out of the player's turn every plate reads its move as it stands (_intent_read)
		_round_base_stamp = ""
		return
	var hm := -1
	var ht = null
	if _drag_from >= 0 and _drag_over != null:
		hm = _drag_from
		ht = _drag_over
	elif not _turns.is_empty():
		hm = _drag_from if _drag_from >= 0 else _read_die()
		ht = _turns[0]
	_round = sk.preview_round(hm, ht)
	# The round with no die in hand, what each plate shows and the die in hand's preview is read
	# against (_fill_foe_view): kept while the fight stands as it was, read again once it moves.
	var stamp := _fight_stamp()
	if hm < 0:
		_round_base = _round
		_round_base_stamp = stamp
	elif stamp != _round_base_stamp:
		_round_base = sk.preview_round()
		_round_base_stamp = stamp


## The fight as the no-die round preview reads it, in a few numbers: any spend, reroll, reboot,
## power or blow moves one of them (_update_round's baseline).
func _fight_stamp() -> String:
	var bits: Array = [sk.round, sk.rerolls_left, sk.log.size(), sk.field_foes().size()]
	for ms in sk.mechs:
		bits.append_array([ms.face_index, ms.assigned, ms.spends, ms.rebooting, ms.heat, ms.unit.shield, ms.unit.hull])
	for f in sk.field_foes():
		bits.append_array([f.hp, Skirmish._move_key(f.action), f.target])
	return str(bits)


## The full log, while it is open, follows the fight: what just happened is its last line.
func _refresh_log() -> void:
	if _log_full == null or not _log_full.visible:
		return
	var text := _log_text()
	if _log_full_text.text != text:
		_log_full_text.text = text
		_scroll_to_end(_log_full_scroll)


## The whole log as bbcode, one line per event, every line at full strength (Ryan, 9 November:
## "don't fade out the log text in the skirmish log"), a roll's bar where a draw was made, dimmer,
## under the lines (Ryan, 2 November: "undo to your last roll"; the round's roll, a reroll, a spend
## that drew), which is where the undo stops.
func _log_text() -> String:
	var n := sk.log.size()
	var out := ""
	if n == 0:
		out = "[color=#%s]> round %d // awaiting orders[/color]\n" % [Color(Palette.HUD, 0.45).to_html(true), sk.round]
	for j in range(n + 1):
		if sk.roll_marks.has(j):
			out += "[color=#%s]%s[/color]\n" % [Color(Palette.HUD, 0.6).to_html(true), ROLL_BAR]   # a bar sits under the lines
		if j < n:
			out += "[color=#%s]> %s[/color]\n" % [Color(Palette.HUD, 1.0).to_html(true), sk.log[j]]
	return out


## Scroll a log to its last line once the new text has been laid out: the label sizes
## itself on its next process and the scroller sorts a frame after, so keep pushing to the
## end for a few frames rather than guessing which one.
func _scroll_to_end(sc: ScrollContainer) -> void:
	if sc == null or not is_inside_tree():
		return
	for k in range(3):
		await get_tree().process_frame
		if not is_instance_valid(sc) or not sc.is_inside_tree():
			return
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


## A scroller in the overlay style: a thin track in the HUD colour, no arrows.
func _log_scroller() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var bar := sc.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(Palette.HUD, 0.12)
	track.content_margin_left = 2.0
	track.content_margin_right = 2.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(Palette.HUD, 0.7)
	var grab_hi := StyleBoxFlat.new()
	grab_hi.bg_color = Palette.HUD
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hi)
	bar.custom_minimum_size = Vector2(8, 0)
	return sc


func _fill_foe_view(v: UnitView, foe: Foe, targets: Array[Foe], slot: int = 0) -> void:
	v.display_name = foe.display_name
	v.sprite = Sprites.combat_foe(foe.content_id)
	v.pixel_snap = true
	# Enemies face left, the convention; a sprite painted facing right says so in content.
	var entry: Dictionary = ContentDB.load_default().foes.get(foe.content_id, {})
	v.flip_h = bool(entry.get("flip", false))
	v.hover = WINGED_LIFT if bool(entry.get("winged", false)) else 0.0   # what flies floats over its shadow
	# Aloft (16 November; no move grants it since the wind-ups went, 29 November): no die may be dropped on it, so it is
	# drawn as what is out of the fight is, a faint ghost under a dashed edge, and higher over its
	# shadow. A first cut, to judge running (RIFTGATE_ALOFT_DEBUG=1 holds every foe so). A Phased
	# foe (17 November) is drawn the same, where it stands, while it is out of reach: the fight
	# says for whom (Skirmish.drawn_away), the machine whose die is in hand, or a machine that
	# is not Phased when none is. So a Phased machine's die lifted shows it solid, a target. A
	# field's seal is never drawn so: its tether is its mark (EnforcerLayer).
	v.away = Skirmish.drawn_away(foe, _die_in_hand()) or ALOFT_DEBUG
	if Effects.has(foe, "aloft") or ALOFT_DEBUG:
		v.hover = maxf(v.hover, WINGED_LIFT) + ALOFT_LIFT
	v.breathe = true
	# Breathing spread by slot at the golden angle, so no two neighbours are near in phase
	# (Ryan, 23 September: the instance-id phases read as in step).
	v.breathe_phase = slot * 2.39996 + 0.7
	# Its HP as the round will leave it (the round preview: its ticks, a heal, the die in hand over
	# it, its own self-destruct) pulses on its gauge as a machine's coming change does, a loss
	# dimming and lit, a heal hatched, the whole bar when it falls (Ryan, 26 October). It is the
	# hull's colour, never the HUD's (Ryan, 4 December: "the HUD should not change the enemy HP
	# bars. Those should be Hull colour").
	var after := int(_round.get("foes", {}).get(foe, {}).get("hp", foe.hp)) if foe.alive() else foe.hp
	v.bars = [[foe.hp, foe.hp_max, Palette.HULL, after]]
	if _shown_hp.has(foe):
		# A spend's blows still landing: the gauge shows what they have left so far, no forecast.
		v.bars = [[int(_shown_hp[foe]), foe.hp_max, Palette.HULL, int(_shown_hp[foe])]]
	# Its break point (Ryan, 22 November: "Swallowed's threshold can be shown on the HP bar"): the
	# HP its swallow lets go at, or its golden rage breaks at, a notch across the bar.
	var breaks := -1
	if foe.swallow_mark >= 0 and sk.swallowed_by(foe) != null:
		breaks = Skirmish.swallow_release_at(foe)
	elif foe.golden_mark >= 0 and Effects.has(foe, "golden"):
		breaks = Skirmish.golden_break_at(foe)
	elif BREAK_DEBUG:
		breaks = foe.hp_max * 3 / 4
	if breaks > 0:
		var bar: Array = v.bars[0]
		v.bars = [[bar[0], bar[1], bar[2], bar[3], 0, 0, breaks]]
	v.dead = not foe.alive()
	v.highlight = targets.has(foe)
	v.intent = ""
	v.intent_dim = false
	# The intent is this round's chosen attack: a sword, its damage, and a mark for a double
	# strike; a suppressed foe shows no intent, only the status; a dead one
	# threatens nothing.
	v.intent_kind = "" if not foe.shows_intent() else ("climb" if foe.climbing() else Foe.kind_of(foe.action))
	# Its plate as the round stands with no die in hand (_round_base), and what the die in hand would
	# make of it (Ryan, 2 December: "A sapped drag over a target doesn't change its intent number like
	# it should"; 9 December: "I would like all changes to show when hovering"): a change to its
	# number, its hits, its marks or the move it makes pulses on the plate, showing what the plate
	# would become, as every coming change does; a turn the die's stun takes strikes the plate
	# through. Where its blows land and what they take there are its lines' (_refresh_arrows). A foe
	# the round fells keeps the intent it shows, its skull chip saying it falls (_foe_rows).
	var base_round := _round_base if not _round_base.is_empty() else _round
	var was := _intent_read(foe, base_round)
	var now := _intent_read(foe, _round)
	var p_was: Dictionary = base_round.get("foes", {}).get(foe, {})
	var p_now: Dictionary = _round.get("foes", {}).get(foe, {})
	var falls := not bool(p_now.get("alive", true))
	var lost := bool(p_now.get("skips", false)) and not bool(p_was.get("skips", false))
	var changed := int(now[0]) != int(was[0]) or int(now[1]) != int(was[1]) or str(now[2]) != str(was[2]) \
		or Skirmish._move_key(now[3]) != Skirmish._move_key(was[3]) or lost
	v.intent_pending = foe.alive() and not falls and changed
	var read: Array = now if v.intent_pending and not lost else was   # a lost turn strikes through the blow it would have dealt
	if v.intent_pending and not lost and not v.intent_kind.is_empty() and Skirmish._move_key(read[3]) != Skirmish._move_key(foe.action):
		v.intent_kind = Foe.kind_of(read[3])   # the move the die would make it make (a Disrupt's switch)
	v.intent_value = read[0]
	v.intent_strikes = read[1] if Foe.is_attack_action(read[3]) else 1
	v.intent_riders = read[2]
	v.intent_lost = v.intent_pending and lost
	v.statuses = _status_chips(foe)
	v.reading = _read_chips(foe)
	v.queue_redraw()


## A Sprite's chips as its view draws them, from its rows (_foe_rows).
func _status_chips(foe: Foe) -> Array:
	var out: Array = []
	for r in _foe_rows(foe):
		out.append([r[0], r[1], r[3], r[4] if r.size() > 4 else "status", r[5] if r.size() > 5 else ""])
	return out


## The chips on a Sprite the die in hand's blow reads as it lands there, by glyph, while the die is
## held over it (Effects.taken_reads; Ryan, 9 December: "when hovering a Sprite with buffs or debuffs
## that affect incoming damage, like armour, brittle, shock, etc, those should pulse"): its Brittle,
## a Shocked its strike doubles on, what gives it armour unless the piece ignores armour, its Barrier
## unless the piece passes it, and what the piece consumes. None for equipment, or with no die over it.
func _read_chips(foe: Foe) -> Array:
	if _drag_from < 0 or not (_drag_over is Foe) or _drag_over != foe:
		return []
	var ms: Skirmish.MechState = sk.mechs[_drag_from]
	var sf := sk.shown_face(ms, sk.spend_face(ms), foe)
	if sf == null or not sf.is_weapon():
		return []
	var ids: Array = Effects.taken_reads(foe, true, sf.reach != Face.Reach.EVERY_FOE, sf.ignores_armour, sf.ignores_barrier)
	if not sf.consumes.is_empty() and Effects.has(foe, sf.consumes) and not ids.has(sf.consumes):
		ids.append(sf.consumes)
	var out: Array = []
	for r in _foe_rows(foe):
		if ids.has(row_key(r)) and not out.has(str(r[0])):
			out.append(str(r[0]))
	return out


## The number a weapon's die prints, [text, whether it is the total on the Sprite in hand] (Ryan, 10
## December: "It shows the attacker output when not held. When hovered over a target, the die should
## drop the hits marker and show the total damage on the die. We can't put it on the tether because
## the thumb will cover it"): one strike's blow as its machine fires it, its strikes by the strikes
## mark beside it (Skirmish.shown_number_text); held over a Sprite, what the round preview's spend of
## it takes off that Sprite across its strikes (9 December: "dragging over a sprite should 100% show
## barrier and shocked"), its Shocked double, a Barrier's whole blow and a kill's overkill in it.
func _die_number(ms: Skirmish.MechState, sf: Face, over_foe: Foe) -> Array:
	if over_foe != null and sf != null and sf.is_weapon():
		var hit: Dictionary = _round.get("spend", {}).get(over_foe, {})
		if not hit.is_empty():
			return [str(int(hit["taken"])), true]
	return [sk.shown_number_text(ms, sf), false]


## A Sprite's chips drawn again on its view alone, as a spend's blow changes what one shows (a Sonic
## Needle landing: _shown_needles), the rest of the screen left as it stands; a felled foe's
## stand-in keeps the look it had.
func _restatus(foe: Foe) -> void:
	if _stand_ins.has(foe):
		return
	var v := _foe_view_for(foe)
	if v == null or not is_instance_valid(v):
		return
	v.statuses = _status_chips(foe)
	v.queue_redraw()


## Whether `foe` is one half of a pair (the Gel's), shown at half a slot even alone: a half this
## screen has shown in a pair, or, with none remembered (a resumed fight), a foe content stands up
## as a pair's half.
func is_half(foe: Foe) -> bool:
	if foe == null:
		return false
	if _half_sides.has(foe):
		return true
	return pair_halves().has(foe.content_id)


static var _pair_halves: Dictionary = {}

## The foes a split stands up as a pair, by content id (a foe whose `on_death` names a pair).
static func pair_halves() -> Dictionary:
	if _pair_halves.is_empty():
		var db := ContentDB.load_default()
		for id in db.foes.keys():
			var od = (db.foes[id] as Dictionary).get("on_death", {})
			if od is Dictionary and bool(od.get("pair", false)) and not str(od.get("summon", "")).is_empty():
				_pair_halves[str(od["summon"])] = true
	return _pair_halves


## The strikes of 1 a machine's Ricochet adds after each shot of the weapon it shows (the Skua's,
## 11 November): its stacks for a weapon, none for anything else. The die's passive box and the
## readout's line read it.
static func _ricochets(ms: Skirmish.MechState, f: Face) -> int:
	return Effects.stacks_of(ms.unit, "ricochet") if ms != null and f != null and f.is_weapon() else 0


## What a machine's Parry returns on the weapon it shows, on its next strike alone (the Beam
## Buckler's, 19 November): its stacks for a weapon, none for anything else.
static func _parry_of(ms: Skirmish.MechState, f: Face) -> int:
	return Effects.stacks_of(ms.unit, "parry") if ms != null and f != null and f.is_weapon() else 0


## The armament its machine's offhand holds, riding the entry when it is a weapon (the Macaque's;
## Ryan, 2 December: "Any Weapon it uses gains the effect of the current offhand"): [its name, its
## line], empty for anything else. The die's star and the readout's line read it.
static func _offhand_of(ms: Skirmish.MechState, f: Face) -> Array:
	return Effects.held_form_line(ms.unit) if ms != null and f != null and f.is_weapon() else []


## An offhand slot's mark (art/glyphs/offhand_<slot>.svg: the rifle's, the sword's, the shield's), the
## slot the content names (a test ties each to its mark, so a renamed slot fails the build); the star
## for a slot with none.
const OFFHAND_MARK := "offhand_"


## The offhand's box on a weapon it rides (the Macaque's; Ryan, 9 December: "Macaques sword needd to
## display the damage they will deal, somehow. I think macaque offhand should go in the lower box
## like Ricochet, so it can show the current offhand icon and the number or effect there"): [its
## slot's mark, what its riders give, the Ability's colour], the die's passive box and the head of
## the readout's line alike. The sword's hit again and the rifle's blow on the foe to the right by
## their numbers, over the foe in hand what it takes (Skirmish.rider_numbers); a status the form lays
## on its machine by its mark and its stacks, a set for every Sprite the spend reaches counted over
## the foe in hand and for one without (the Pavise's); a keyword it adds by its mark and its number.
## In the Ability's colour, the form being its passive's (Ryan, 9 December, of the die's chips: "beam
## sword should be ability coloured, since it's granted by the ability"). Empty where none rides.
func _offhand_box(ms: Skirmish.MechState, f: Face, target: Foe = null) -> Array:
	if _offhand_of(ms, f).is_empty():
		return []
	var col := Terms.group_colour("ability")
	var numbers := sk.rider_numbers(ms, f, target)
	var runs: Array = []
	for r in Effects.held_riders(ms.unit):
		if not (r is Dictionary):
			continue
		var bit: Array = []
		match str(r.get("effect", "")):
			"strike_again":
				if int(numbers["again"]) >= 0:
					bit = [[str(numbers["again"]), col]]
			"side_strike":
				if int(numbers["side"]) >= 0:
					bit = [[str(numbers["side"]), col]]
			"self_status":
				var id := str(r.get("status", ""))
				var term := Terms.of_status(id)
				var n := maxi(1, int(r.get("value", 1)))
				if bool(r.get("per_foe", false)):
					n = n * (sk.ridden_by(f, target, ms).size() if target != null else 1) + maxi(0, int(r.get("plus", 0)))
				var c := stack_count(id, n)
				bit = [["", col, Terms.glyph(term)]]   # its term's mark ("" draws none: a count no term names)
				if not c.is_empty():
					bit.append([c, col])
			"grant_keyword":
				var kw := str(r.get("value", ""))
				bit = [["", col, Terms.glyph(kw)]]
				if r.has("number"):
					bit.append([str(r["number"]), col])
		if bit.is_empty():
			continue
		if not runs.is_empty() and (runs.back() as Array).size() < 3:
			runs.append([" ", col])   # a number ends the rider before: a space before the next
		runs.append_array(bit)
	var mark := OFFHAND_MARK + Effects.held_slot(ms.unit)
	return [mark if Glyphs.has_mark(mark) else "", runs, col]


## The shield a machine's zap will pay for the weapon it shows (the Buzzard's, 18 November): its cost
## when the shield holds it, none when it would fire plain. The die's passive box reads it beside
## the number, which carries the zap's damage already (Skirmish.shown_number).
static func _zap_cost(ms: Skirmish.MechState, f: Face) -> int:
	if ms == null or f == null or Skirmish.zap_ready(ms, f) <= 0:
		return 0
	return int(Effects.zap_of(ms.unit, f).get("cost", 0))


## Whether spending entry `f` changes its machine's form (Ryan, 2 November: "armadillo needs
## indication when a die face will transform it"): "seal" for a buff it may spend on itself while
## its shell is open (the Polar Bear's Lockdown seals it so), "unseal" for a weapon while it is
## sealed (it opens it), "" for anything else or a machine with no form.
static func form_mark(ms: Skirmish.MechState, f: Face) -> String:
	match Skirmish.form_change(ms, f, f != null and f.targets != Face.Target.ALLY):
		"seal":
			return "seal"
		"open":
			return "unseal"
	return ""


## The riders of a foe's blow, inside its intent chip after its number (Ryan, 2 November: "Enemy
## intents with a rider need to show that rider as part of the intent chip"): each keyword its
## move carries by its term's mark in its term's colour (Terms), a numbered one with its stacks
## (Scorch 2: two), so a scorch or a blow at every machine is read off the chip itself.
## `inert` names the riders, and `idle` the steps by their effect, that lay nothing this round:
## neither wears a mark, so the chip never promises what will not land. `a` is the move read, its
## own by default (a round preview's switch where a Disrupt makes another).
static func intent_riders(foe: Foe, inert: Array = [], idle: Array = [], a = null) -> Array:
	var out: Array = []
	if foe == null:
		return out
	var move: Dictionary = foe.action if a == null else a
	if not Foe.is_attack_action(move):
		# A move at every Frame wears the Every Frame mark first, as a blow at every Frame does (Ryan,
		# 19 December: "Yes, fix the cards that miss their marks"): it holds no pick, so its card says
		# where it lands, as its lines do (Foe.lands_on_every).
		if Foe.lands_on_every(move) and Terms.has("all"):
			out.append([Terms.glyph("all"), "", Terms.colour("all")])
		# A move of its own that lays Exposed wears the mark all the same (16 November): the
		# intent is the first of its two warnings, and a bare debuff mark would not say which.
		if Foe.exposes(move) and Terms.has("expose"):
			out.append([Terms.glyph("expose"), "", Terms.colour("expose")])
		# Its own effect wears its term's mark as a step's does, first (Ryan, 9 December: "Half
		# slimes engulf doesn't show the ablate chip"): a move is a short list of steps, and a
		# debuff mark alone would not say which debuff lands.
		out.append_array(_step_marks({"also": [move]}, out, idle))
		out.append_array(_step_marks(move, out, idle))
		return out
	# What the blow does before it lands (18 November: the Pilgrim's knife purges first) wears
	# its mark ahead of the blow's riders, in the order it happens.
	out.append_array(_step_marks(move, out, idle, "before"))
	for k in move.get("keywords", []):
		var id := str(k)
		if not Terms.has(id) or Terms.glyph(id).is_empty() or inert.has(id):
			continue   # a rider that will lay nothing this round wears no mark (`inert`: a blow's Expose while a machine stands Exposed)
		out.append([Terms.glyph(id), str(foe.rider(move, id)) if Foe.NUMBERED_RIDERS.has(id) else "", Terms.colour(id)])
	out.append_array(_step_marks(move, out, idle))
	return out


## The term whose mark each step's effect wears on an intent: the word a rider of the same effect
## wears, the status it grants, or for a drain REROLL's own mark, the reroll (Ryan, 19 December: "Yes,
## fix the cards that miss their marks"). A doom wears the doom its move names (step_term).
const STEP_TERMS := {"ablate": "ablate", "jam": "jam", "expose": "expose", "dispel": "dispel", "swallow": "swallow",
	"brittle": "brittle", "brittle_all": "brittle", "sap_all": "sap", "scorch_all": "scorch", "corrupt_all": "corrupt", "appropriate": "appropriated", "phase": "phased",
	"drain_rerolls": "team_rerolls"}
## The steps whose mark carries their number: the stacks they lay (Purge's, the stacks it takes off;
## Swallow's, the rounds its target is swallowed), and a drain's, the rerolls it takes (step_number).
const NUMBERED_STEPS := ["ablate", "brittle", "brittle_all", "sap_all", "scorch_all", "corrupt_all", "dispel", "swallow", "doom", "drain_rerolls"]


## The marks of what a move does also (16 November: a move is a short list of steps), beside
## its blow's own: each step's effect by the term it reads as (step_term), with its number where
## its mark carries one (step_number), once each and never a mark the blow already shows.
## A step with no term of its own shows none: the move's text says it, and a step named in
## `idle` shows none either (it lays nothing this round: a fade on a foe Phased already).
static func _step_marks(a: Dictionary, shown: Array = [], idle: Array = [], list: String = "also") -> Array:
	var out: Array = []
	var seen: Array = shown.map(func(row) -> String: return str(row[0]))
	for st in a.get(list, []):
		var term := step_term(st)
		if term.is_empty() or idle.has(str(st.get("effect", ""))) or seen.has(Terms.glyph(term)):
			continue
		seen.append(Terms.glyph(term))
		out.append([Terms.glyph(term), step_number(st), Terms.colour(term)])
	return out


## The term whose mark a step wears (STEP_TERMS), a doom's the doom its move names (the Reaper's
## Knell, the Augur's Omen); "" for a step with no term of its own or one whose term draws no mark.
static func step_term(st: Dictionary) -> String:
	var effect := str(st.get("effect", ""))
	var term := str(st.get("doom", "")) if effect == "doom" else str(STEP_TERMS.get(effect, ""))
	return term if not term.is_empty() and Terms.has(term) and not Terms.glyph(term).is_empty() else ""


## The number a step's mark carries: the stacks it lays as the fight lays them, one where it names
## none (Skirmish._foe_acts: the Djinn's Unmake, Purge 1), and a drain's the rerolls it takes, as
## REROLL's note says them ("-1", drain_note); "" for a step whose mark carries none.
static func step_number(st: Dictionary) -> String:
	var effect := str(st.get("effect", ""))
	if not NUMBERED_STEPS.has(effect):
		return ""
	if effect == "drain_rerolls":
		var n := int(st.get("value", 0))
		return "-%d" % n if n > 0 else ""
	return str(maxi(1, int(st.get("value", 0))))


## Whether a move's number is its own mark's: a move with no blow whose effect wears its term's mark
## with its number (the Half-Gel's Engulf, Ablate 1; the Reaper's Death's Knell, Knell 2), so its chip
## shows that number once, on the mark, and none beside its kind's.
static func number_on_mark(a: Dictionary) -> bool:
	return not Foe.is_attack_action(a) and not step_term(a).is_empty() and not step_number(a).is_empty()


## A foe's abilities (Ryan, 8 November: "Nob, and any other enemies with a passive ability, should
## have an unpurgable passive chip that points out what's going on ... It's not a Buff, it's not
## a Debuff, it's labelled as an Ability"), each its glyph in an edged hexagon, the readout drawing
## the same (Ryan, 9 December: no prefix, "the colours say that") and saying what goes on, since
## the chip is the rule it plays by: the Nob's rage, a
## core's guard while its parts stand, a split, a last act and a golden rage while it lasts. No
## Purge reaches any of them.
func _foe_abilities(foe: Foe) -> Array:
	var rows: Array = []
	if foe.rage > 0:
		# Enraged's growth lives here, on what grants it (the standard's rule 37; Ryan, 27 November: a
		# status's stacks never multiply themselves, their source applies them).
		rows.append(["overcharge", "", Templates.say("ability.enrage", {"n": foe.rage}), _foe_chip_colour("enraged"), "ability"])
	if foe.drains:
		# The Vampire Lord's (Ryan, 15 November: "This should be moved to an ability on the unit
		# since it's on every attack. Like the Nob"): the rule its every blow plays by.
		rows.append([Terms.glyph("drain"), "", Templates.say("ability.drain"), Terms.colour("drain"), "ability"])
	if foe.strikes_when_buffed:
		# The goblins' (Ryan, 20 November: "goblins only attack when they have any buff, or are
		# predicted to get one"): the rule its every round's move is chosen by, said on its chip.
		rows.append([Terms.glyph("timid"), "", Templates.say("ability.timid"), Terms.colour("timid"), "ability"])
	var taken := Effects.stacks_of(foe, "appropriated")
	if taken > 0:
		# Gilgamesh's (Ryan, 16 November: "make it his ability, a number that fluctuates depending
		# on what he's currently holding"): his Ability, its number the piece he holds, worn only
		# while he holds one (9 December: "Appropriated only needs to show when something is
		# appropriated"). No Purge reaches it.
		rows.append([_foe_glyph("appropriated"), str(taken), Templates.say("term.count", {"term": str(Effects.status_name("appropriated")), "n": taken}),
			_foe_chip_colour("appropriated"), "ability"])
	for what in Foe.IMMUNITIES:
		# An immunity (17 November): what of the team's never lands on it, always or while the
		# move it names is its move, so a die's struck chip has its reason on the foe itself.
		if not foe.immune.has(what):
			continue
		var held = foe.immune[what]
		var said := ""
		if held is bool:
			said = Templates.say("ability.immune_suppress") if what == "suppress" else Templates.say("ability.immune_disrupt")
		else:
			var move := EntryReadout._move_name(foe, str(held))
			said = Templates.say("ability.immune_suppress_while", {"move": move}) if what == "suppress" else Templates.say("ability.immune_disrupt_while", {"move": move})
		rows.append(["lock", "", said, _foe_chip_colour("guarded"), "ability"])
	if Effects.has(foe, "guarded"):
		# A boss in parts (15 October): the lock while its parts stand, so the zero its die
		# shows has a reason on the foe itself.
		rows.append(["lock", "", Templates.say("ability.guarded"), _foe_chip_colour("guarded"), "ability"])
	if foe.on_death.has("summon"):
		rows.append(["splits", "", Templates.say("ability.splits"), Palette.ENEMY, "ability"])
	if not foe.fall().is_empty():
		# A last act (15 October): the skull and what the foe does the moment it falls, its
		# blow's number where it strikes; a fall that only curses or blesses says its name (16
		# November: a fall is a short list of steps), and the foe's own page says the rest.
		var la := foe.fall()
		var strikes := Foe.is_attack_action(la)
		var term := str(ContentDB.load_default().vocabulary.get("last_act", {}).get("name", ""))   # the term's own word, content's (Last Gasp, 28 November)
		var said := Templates.say("ability.last_gasp", {"term": term, "move": str(la.get("name", ""))})
		if strikes and Array(la.get("keywords", [])).has("all"):
			said = Templates.say("ability.last_gasp_attack_all", {"term": term, "move": str(la.get("name", "")), "n": foe.damage_of(la), "all": str(ContentDB.load_default().vocabulary.get("all", {}).get("name", ""))})
		elif strikes:
			said = Templates.say("ability.last_gasp_attack", {"term": term, "move": str(la.get("name", "")), "n": foe.damage_of(la)})
		rows.append(["last_gasp", str(foe.damage_of(la)) if strikes else "", said, Palette.ENEMY, "ability"])
	if Effects.has(foe, "golden"):
		# A golden rage (4 November): the add it carries, the rounds left and the damage that
		# breaks it, so burst-or-shield reads off the chip.
		var rounds_left := sk.golden_rounds_left(foe)
		rows.append(["overcharge", str(rounds_left), Templates.say("ability.golden", {"n": rounds_left, "left": Skirmish.golden_left(foe)}), _foe_chip_colour("golden"), "ability"])
	if ABILITY_DEBUG and rows.is_empty():
		rows.append(["overcharge", "", "Enrage (RIFTGATE_ABILITY_DEBUG)", _foe_chip_colour("enraged"), "ability"])
	return rows


## The chip a Sprite's Sonic Needles show at `needles` stacks (the Echidna's, 20 November), counted
## toward the stacks its machine's rule fires them at, as Paradox counts toward its gate; the stacks
## alone when no machine standing fires them. Empty at none.
func _needle_row(sid: String, needles: int) -> Array:
	if needles <= 0:
		return []
	var fires := sk.needler_of(sid)
	var at := int(Effects.needle_rule(fires.unit)["at"]) if fires != null else 0
	return status_row(sid, _foe_glyph(sid), "%d/%d" % [needles, at] if at > 0 else str(needles), "%s %d%s" % [str(Effects.status_name(sid)), needles, " of %d" % at if at > 0 else ""], _foe_chip_colour(sid))


## A Sprite's Sonic Needle chip on its view stepping to `stacks` in the foes' turn's replay, as a
## needle or its bolt lands (_answer_needles), its other chips left as the turn found them, since the
## replay shows the turn before it; a chip the needle brings joins the row's end until the next refresh.
func _patch_needle_chip(v: UnitView, sid: String, stacks: int) -> void:
	if v == null or not is_instance_valid(v):
		return
	var glyph := _foe_glyph(sid)
	var at := -1
	for k in range(v.statuses.size()):
		if str(v.statuses[k][0]) == glyph:
			at = k
			break
	var r := _needle_row(sid, stacks)
	if r.is_empty():
		if at >= 0:
			v.statuses.remove_at(at)
	elif at >= 0:
		v.statuses[at] = [r[0], r[1], r[3], r[4], r[5]]
	else:
		v.statuses.append([r[0], r[1], r[3], r[4], r[5]])
	v.queue_redraw()


## Statuses on a foe as [glyph, chip text, readout text, colour, kind, what, status], kind
## "preview" for one on its way: its rows as it stands with what the round preview lands on it
## joined in (_joined). A rally on its way (Ryan, 26 October: "a pulsing version of the incoming
## buff as a preview chip, so the player knows it's incoming and that's the reason for the
## increased damage") is the Empowered the preview lands, already in the number its intent shows,
## its readout naming the rallier; RIFTGATE_PREVIEW_DEBUG lands one on every foe showing a blow.
func _foe_rows(foe: Foe) -> Array:
	var coming: Dictionary = (_round.get("foes", {}).get(foe, {}).get("coming", {}) as Dictionary).duplicate() if foe.alive() else {}
	var notes := {}
	if foe.shows_intent() and foe.attacks():
		var who: Array[String] = []
		for r in sk.rallies_on(foe):
			who.append(r.display_name)
		if PREVIEW_DEBUG and not coming.has("overcharged"):
			coming["overcharged"] = {"stacks": 1, "name": str(Effects.status_name("overcharged")), "modifier": Effects.make(Effects.STATUS["overcharged"], Effects.ROUNDS, "debug")}
			who = ["RIFTGATE_PREVIEW_DEBUG"]
		if coming.has("overcharged") and not who.is_empty():
			notes["overcharged"] = ", ".join(who)
	return _joined(foe, coming, _foe_status_rows.bind(foe), _foe_glyph, _foe_chip_colour, [], notes)


## A foe's rows as it stands. The readout text is the chip's name and count, never what it does
## (Ryan, 2 November: "unit popups don't need the chips descriptions spelled out now that we can
## tap keywords"): its term opens its meaning on a tap, and only what the chip cannot say is added
## (the move a last act or a countdown lands, the neighbour a web catches, the machine a swallow holds).
func _foe_status_rows(foe: Foe) -> Array:
	var rows: Array = []
	# A fall the round will bring (the round preview; Ryan, 26 October: "It should get a destroyed
	# chip same as the player to indicate incoming death"): the machines' skull, its intent kept,
	# since its line still matters to what reads it.
	# A kill it comes back from takes the skull's place (Ryan, 7 November: "a revive or a split
	# SHOULD be a preview chip that shows up, taking the place of a death chip"): the rising arrow
	# for a foe that gets back up and stands at the round's end, the fork for one whose halves
	# step up; a foe that rises and falls again keeps the skull.
	var fate: Dictionary = _round.get("foes", {}).get(foe, {})
	var returns := str(fate.get("returns", ""))
	if foe.alive() and returns == "rises" and bool(fate.get("alive", true)):
		rows.append(["rises", "", Templates.say("preview.rises"), _foe_chip_colour("risen"), "preview"])
	elif foe.alive() and returns == "splits":
		rows.append(["splits", "", Templates.say("preview.splits"), _foe_chip_colour("risen"), "preview"])
	elif foe.alive() and not fate.is_empty() and not bool(fate.get("alive", true)):
		rows.append(["skull", "", Templates.say("preview.defeated"), Palette.LOSS, "preview", "death"])
	if foe.ablate_stacks() > 0:
		rows.append(status_row("ablating", "ablate", stack_count("ablating", foe.ablate_stacks()), stack_named(str(Effects.status_name("ablating")), "ablating", foe.ablate_stacks()), _foe_chip_colour("ablating")))
	var vitriol := Effects.stacks_of(foe, "vitriol")
	if vitriol > 0:
		# The funnel-web's acid (18 October): its stacks, and the share they eat as its turn ends.
		rows.append(status_row("vitriol", "vitriol", stack_count("vitriol", vitriol), stack_named("Vitriol", "vitriol", vitriol), _foe_chip_colour("vitriol")))
	var brittle := Effects.stacks_of(foe, "brittled")
	if brittle > 0:
		# Wainwright & Sutler's on-hit (21 October): the count is the extra every blow of a
		# weapon it takes deals.
		rows.append(status_row("brittled", "brittle", stack_count("brittled", brittle), stack_named("Brittle", "brittled", brittle), _foe_chip_colour("brittled")))
	var cryo := Effects.stacks_of(foe, "cryoed")
	if cryo > 0:
		# The Polar Bear's mark (20 October; its chip from 21 October): what a weapon's hit on it
		# cools the hitter, the stacks it spends.
		rows.append(status_row("cryoed", "cryo", stack_count("cryoed", cryo), stack_named("Cryo", "cryoed", cryo), _foe_chip_colour("cryoed")))
	if Effects.has(foe, "webbed"):
		# The funnel-web's web (18 October): the chip points at the neighbour the burst catches
		# as the round ends (> the right-hand one; < the left-hand one, with none to its right).
		var caught := sk.web_catch(foe)
		var mark := "" if caught == null else (">" if caught.column > foe.column else "<")
		rows.append(status_row("webbed", "web", mark, "Web Bomb" + ("" if caught == null else ": bursts on %s too" % caught.display_name), _foe_chip_colour("webbed")))
	if foe.is_suppressed():
		rows.append(status_row("suppressed", "suppress", "", "Suppressed", _foe_chip_colour("suppressed")))
	var holding := sk.swallowed_by(foe) if foe.swallow_mark >= 0 else null
	if holding != null:
		# A swallow (30 October) and its release (31 October): the damage still to deal before it
		# lets its machine go, a quarter of its HP counted from the swallow.
		var left := Skirmish.swallow_left(foe)
		rows.append([status_glyph("swallowed"), str(left), Templates.say("chip.swallow", {"name": holding.unit.display_name, "left": left}), Palette.ENEMY])
	if foe.counting():
		# Its Countdown (Ryan, 29 November: "Round Start: Reduce stacks by 1. At 0: The Obsidian
		# Tyrant uses Firestorm this round"): the warning glyph and its stacks, 0 through the round
		# the move is used, so the chip says why that move is its intent, in the intent's colour (its
		# term's).
		rows.append(["warning", str(foe.charge), Templates.say("chip.countdown", {"term": str(ContentDB.load_default().vocabulary.get("countdown", {}).get("name", "")), "n": foe.charge, "move": str(foe.pending.get("name", ""))}), Terms.colour("countdown")])
	if Effects.has(foe, "aloft"):
		# Aloft (16 November; no move grants it since the wind-ups went, 29 November): no die may
		# be dropped on it, and the chip says why the foe is no target; a Purge that reaches it takes it.
		rows.append(status_row("aloft", _foe_glyph("aloft"), "", str(Effects.status_name("aloft")), _foe_chip_colour("aloft")))
	if Skirmish.foe_phased(foe):
		# A foe's Phased (17 November): in a Phased machine's reach alone until the round's
		# end, on the chip a Phased machine wears.
		rows.append(status_row("phased", status_glyph("phased"), "", str(Effects.status_name("phased")), _foe_chip_colour("phased")))
	if Effects.has(foe, "enforced"):
		# Enforced, the White Rhino's Drone on this Sprite (Ryan, 14 December: "While the drone remains
		# attached, that Sprite gains Enforced"): its status's name and tip on the drone's chip, in an
		# Ability's colour, the Drone's aura (his "It could be tagged as ability?"). Under Peacekeeper II
		# (16 December: "it gains Enforced 2 instead ... Round end: Reduce Enforced by 1") its stacks are
		# its clock, counted on the chip at one too, as a timer's, on a Sprite its Enforcer has left as
		# well; the base kit's single stack, which never runs, shows none.
		var n := Effects.stacks_of(foe, "enforced")
		var ticks := sk.enforced_ticks(foe)
		var named := str(Effects.status_name("enforced"))
		rows.append(status_row("enforced", status_glyph("enforced"), str(n) if ticks else "", Templates.say("term.count", {"term": named, "n": n}) if ticks else named, _foe_chip_colour("enforced")))
	# An announced follow-up is committed (2 November: no Disrupt turns it, a Suppress still takes it),
	# and shows no chip (Ryan, 29 November: "Drop both"): the pattern is the player's to learn.
	if Effects.has(foe, "braced"):
		# Armoured, the machines' status (16 October; Braced until 18 October): their chip's
		# glyph, with the armour every grant adds (its own brace, a Protect).
		var arm := Effects.foe_armour_bonus(foe)
		rows.append(status_row("braced", status_glyph("braced"), "+%d" % arm, "%s +%d" % [Effects.status_name("braced"), arm], _foe_chip_colour("braced")))
	if Effects.has(foe, "overcharged") and Effects.foe_attack_bonus(foe) > 0:
		var empowered := Effects.foe_attack_bonus(foe)
		rows.append(status_row("overcharged", "overcharge", "+%d" % empowered, "Empowered +%d" % empowered, _foe_chip_colour("overcharged")))
	var raged := Effects.stacks_of(foe, "enraged")
	if raged > 0:
		# What the Nob's rage has gathered (3 November), a buff a Purge lowers; the rage itself is
		# its ability (_foe_abilities).
		rows.append(status_row("enraged", "overcharge", "+%d" % raged, "Enraged +%d" % raged, _foe_chip_colour("enraged")))
	if Effects.has(foe, "risen"):
		rows.append(status_row("risen", _foe_glyph("risen"), "", str(Effects.status_name("risen")), _foe_chip_colour("risen")))
	# The four buffs a foe's specials grant (28 October), on the machines' chips: Primed's lit
	# flame, the shield with its wall or its struck ring, the heart regrowing.
	var primed := Effects.stacks_of(foe, "primed")
	if primed > 0:
		rows.append(status_row("primed", _foe_glyph("primed"), stack_count("primed", primed), stack_named("Primed", "primed", primed), _foe_chip_colour("primed")))
	if Effects.has(foe, "barrier"):
		rows.append(status_row("barrier", _foe_glyph("barrier"), "", "Barrier", _foe_chip_colour("barrier")))
	if Effects.has(foe, "ward"):
		rows.append(status_row("ward", _foe_glyph("ward"), "", "Ward", _foe_chip_colour("ward")))
	var regrow := Effects.regrowth(foe)
	if regrow > 0:
		# A point a stack as its turn ends, then a stack goes (15 and 16 November): the chip is the count,
		# its tip what it does.
		var mending := Effects.stacks_of(foe, "regenerating")
		rows.append(status_row("regenerating", _foe_glyph("regenerating"), stack_count("regenerating", mending), stack_named("Regenerating", "regenerating", mending), _foe_chip_colour("regenerating")))
	var paradox := Effects.stacks_of(foe, "paradox")
	if paradox > 0:
		var at := sk.paradox_count()
		rows.append(status_row("paradox", "paradox", "%d/%d" % [paradox, at] if at > 0 else str(paradox), "Paradox %d%s" % [paradox, " of %d" % at if at > 0 else ""], _foe_chip_colour("paradox")))
	if Effects.has(foe, "shocked"):
		rows.append(status_row("shocked", "shocked", "×2", "Shocked", _foe_chip_colour("shocked")))
	# The Echidna's needles, held at what a spend's needles still have to land (_shown_needles).
	var needle := _needle_row("sonic_needle", int(_shown_needles.get(foe, Effects.stacks_of(foe, "sonic_needle"))))
	if not needle.is_empty():
		rows.append(needle)
	var numbed := Effects.stacks_of(foe, "numbed")
	if numbed > 0:
		rows.append(status_row("numbed", "numbed", stack_count("numbed", numbed), stack_named("Numbed", "numbed", numbed), _foe_chip_colour("numbed")))
	var mine := Skirmish.mine_of(foe)
	if not mine.is_empty():
		# A Mine (the Lammergeier's Reverberant Payload, Ryan, 9 November: "the chip shows the damage
		# instead of the stacks, with the tooltip showing the riders"): the sea mine's glyph with its
		# damage, its readout its riders; what it does when its Sprite is defeated is its tip's.
		rows.append(status_row("mine", "mine", str(int(mine["damage"])), Skirmish.mine_text(mine), _foe_chip_colour("mine")))
	var sap := Effects.stacks_of(foe, "sapped")
	if sap > 0:
		rows.append(status_row("sapped", "sap", "-%d" % sap, stack_named("Sapped", "sapped", sap), _foe_chip_colour("sapped")))
	var shocks := Effects.stacks_of(foe, "aftershocked")
	if shocks > 0:
		# Aftershock (the Giant Sloth's lights' rider, 30 November): the trace with its stacks, each a
		# weapon's hit bringing another of its number.
		rows.append(status_row("aftershocked", _foe_glyph("aftershocked"), stack_count("aftershocked", shocks), stack_named(str(Effects.status_name("aftershocked")), "aftershocked", shocks), _foe_chip_colour("aftershocked")))
	var gas := Effects.stacks_of(foe, "gassed")
	if gas > 0:
		# Volatile Gas (the Cottonmouth's Canister, 27 November): the cloud with its stacks, each a
		# random debuff as the round ends.
		rows.append(status_row("gassed", _foe_glyph("gassed"), stack_count("gassed", gas), stack_named(str(Effects.status_name("gassed")), "gassed", gas), _foe_chip_colour("gassed")))
	for sid in Effects.DRILL_STATUSES + ["frozen"]:
		if Effects.has(foe, sid):
			# The Mole's drill in it, in its branch's form, and the Glacial Mole's Frozen (24 November):
			# marks that never stack, so the chip is bare; how long the drill stays is its Mole's
			# Momentum, the bar under that machine's heat.
			rows.append(status_row(sid, _foe_glyph(sid), "", str(Effects.status_name(sid)), _foe_chip_colour(sid)))
	for pin in Effects.HOLDERS.values():   # a pin's chip: the lock on the status it holds
		if Effects.has(foe, pin):
			rows.append(status_row(pin, Terms.glyph(pin), "", str(Effects.status_name(pin)), _foe_chip_colour(pin)))
	if Effects.has(foe, "exposure"):
		# Exposed, the debuff (21 October): the formation's reticle with its armour zeroed. The
		# chip is the debuff's alone: a back-rank foe with nothing in front wears none (Ryan, 26
		# October: a chip for it "steps on the debuff and is very confusing"); a dragged Direct
		# weapon lighting it says it is in reach.
		rows.append(status_row("exposure", "exposed", "0", "Exposed", _foe_chip_colour("exposure")))
	rows.append_array(_foe_abilities(foe))   # the abilities the right-most chips (Ryan, 2 December)
	return rows


## A chip's stack count (Ryan's mark of 28 November, the text standard's rule 17: "2" instead of
## "×2"): a plain number, none for a single stack, a timer's and a count's at one too.
static func stack_count(id: String, n: int) -> String:
	if Terms.STACK_GLYPHS.has(id):
		return ""   # its mark says its state (the Clydesdale's Changed Over, A or B)
	return str(n) if n > 1 or Effects.is_counted(id) else ""


## A chip's readout of its stacks as a label writes them, "Name N" (rule 16), the count where the
## chip shows one.
static func stack_named(name: String, id: String, n: int) -> String:
	var c := stack_count(id, n)
	return name if c.is_empty() else Templates.say("term.count", {"term": name, "n": c})


## A status's row, as the chips and the hold read it: [glyph, chip text, readout text, colour, kind,
## what it is to its unit, the status it stands for]. The readout says its name alone, the chip its
## role by its colour and frame, in the readout as on the field (Ryan, 9 December: "We don't need the
## buff/debuff/ability prefixes on unit taps, the colours say that"): what it is to its unit (a buff,
## a debuff, Effects.status_kind) is the colour it wears (UnitView.chip_role); one that is neither
## wears its own. The status (chip_key) is what the round preview's grants are joined by (join_coming).
static func status_row(status_id: String, glyph: String, chip_text: String, text: String, colour: Color, kind: String = "status") -> Array:
	var what := Effects.status_kind(status_id)
	return [glyph, chip_text, text, colour, kind, what if what == "buff" or what == "debuff" else "", chip_key(status_id)]


## The status a chip stands for, as the round preview's grants are joined to it: a corrupted entry's
## is Corrupted, one chip for every entry (Ryan, 2 December: "Corrupted doesn't stack together. I get
## why, but its clutter. It should be a single stack"), and a wait's is what it lands as (Swallowing's
## Swallowed: Effects.landing_of), so a wait and its landing are one chip.
static func chip_key(status_id: String) -> String:
	if status_id.begins_with("corrupted"):
		return "corrupted"
	return Effects.landing_of(status_id)


## The status a row stands for, or "" for a row that is no status (a warning, an ability, a store).
static func row_key(r: Array) -> String:
	return str(r[6]) if r.size() > 6 else ""


## The preview chips for statuses the round preview lands that no row of the unit's draws: one a
## status, its glyph and colour from the callables, its number the stacks it lands at (the standard's
## rule 17: none for one stack), its readout its line as coming (_incoming_row).
static func _coming_rows(coming: Dictionary, skip: Array, glyph_of: Callable, colour_of: Callable) -> Array:
	var rows: Array = []
	for id in coming.keys():
		if skip.has(id):
			continue
		var c: Dictionary = coming[id]
		var n := int(c.get("stacks", 0))
		var named := stack_named(str(c.get("name", Effects.status_name(str(id)))), str(id), n)
		rows.append(_incoming_row(status_row(str(id), glyph_of.call(id), stack_count(str(id), n), named, colour_of.call(id)), 0, ""))
	return rows


## A unit's rows with what the round preview lands on it joined in (Ryan, 24 November: "if a unit
## has 1 Brittle and another one is inbound, the original brittle chip should have the preview effect
## and show 2"; 2 December: the readout on one line, "Debuff: Brittle (+1 incoming)"): `build` read
## once as the unit stands and once with the coming stacks landed on it (Effects.landed), its own
## modifiers put back, the two joined by status (join_coming). So a chip's number is whatever its own
## row counts (a stack, an add, a needle toward its bolt), as it lands.
func _joined(u, coming: Dictionary, build: Callable, glyph_of: Callable, colour_of: Callable, skip: Array = [], notes: Dictionary = {}) -> Array:
	var now: Array = build.call()
	if coming.is_empty():
		return now
	var kept: Array = u.modifiers
	u.modifiers = Effects.landed(u, coming)
	var after: Array = build.call()
	u.modifiers = kept
	return join_coming(now, after, coming, glyph_of, colour_of, skip, notes)


## The join (_joined): each status coming whose row changes takes the row it lands at, as a preview
## in its place, its readout its landed line and what is coming (_incoming_row); a status the unit
## lacks joins as a preview ahead of the abilities (the right-most chips); one no row draws stands as
## its own chip (_coming_rows) unless `skip` names it; a row that is no status, or a status coming at
## no more than it shows (a renewal), stays as it stands. `notes` names who sends a status where its
## readout says so ({status: names}: a rally's ralliers).
static func join_coming(now: Array, after: Array, coming: Dictionary, glyph_of: Callable, colour_of: Callable, skip: Array = [], notes: Dictionary = {}) -> Array:
	var gained := {}   # the status -> its grants' stacks, every grant it stands for
	var rest := {}     # the status -> what a chip of its own shows when no row draws it
	for id in coming.keys():
		if skip.has(id):
			continue
		var k := chip_key(str(id))
		var c: Dictionary = coming[id]
		gained[k] = int(gained.get(k, 0)) + int(c.get("stacks", 0))
		var own: Dictionary = rest.get(k, {"stacks": 0, "name": c.get("name", Effects.status_name(k))})
		own["stacks"] = int(own["stacks"]) + int(c.get("stacks", 0))
		rest[k] = own
	var landed := {}
	for r in after:
		var k := row_key(r)
		if not k.is_empty() and not landed.has(k):
			landed[k] = r
	var out: Array = []
	var drawn := {}
	for r in now:
		var k := row_key(r)
		if not k.is_empty():
			drawn[k] = true
		if k.is_empty() or not gained.has(k) or not landed.has(k):
			out.append(r)
			continue
		var to: Array = landed[k]
		if str(to[0]) == str(r[0]) and str(to[1]) == str(r[1]):
			out.append(r)   # nothing it shows changes
			continue
		out.append(_incoming_row(to, _chip_number(str(to[1])) - _chip_number(str(r[1])), str(notes.get(k, ""))))
	var fresh: Array = []
	for r in after:
		var k := row_key(r)
		if k.is_empty() or drawn.has(k) or not gained.has(k):
			continue
		drawn[k] = true
		fresh.append(_incoming_row(r, 0, str(notes.get(k, ""))))
	var undrawn := {}
	for k in rest.keys():
		if not drawn.has(k):
			undrawn[k] = rest[k]
	fresh.append_array(_coming_rows(undrawn, [], glyph_of, colour_of))
	var at := out.size()
	for i in range(out.size()):
		if (out[i] as Array).size() > 4 and str(out[i][4]) == "ability":
			at = i
			break
	for r in fresh:
		out.insert(at, r)
		at += 1
	return out


## A row as the round preview lands it: a preview, pulsing, its readout its landed line with what is
## coming on the same line (Ryan, 2 December: "Debuff: Brittle (+1 incoming)"): the `gain` its number
## takes where it stood already, the whole of it where `gain` is none, and who sends it where `from`
## names them.
static func _incoming_row(r: Array, gain: int, from: String) -> Array:
	var out: Array = r.duplicate()
	while out.size() < 7:
		out.append("status" if out.size() == 4 else "")
	out[4] = "preview"
	var fills := {"status": str(r[2]), "n": gain, "names": from}
	if gain > 0:
		out[2] = Templates.say("chip.incoming_more_from" if not from.is_empty() else "chip.incoming_more", fills)
	else:
		out[2] = Templates.say("chip.incoming_from" if not from.is_empty() else "chip.incoming", fills)
	return out


## A chip's number as an int: its digits, whatever sign leads them, up to any mark after (a needle's
## "2/3" toward its bolt); a chip showing none stands at one (the standard's rule 17).
static func _chip_number(t: String) -> int:
	var digits := ""
	for ch in t.lstrip("+-×"):
		if not ch.is_valid_int():
			break
		digits += ch
	return int(digits) if not digits.is_empty() else 1


## The glyph a foe's status wears on its chip (the rows above name them inline).
static func _foe_glyph(id: String) -> String:
	match id:
		"ablating":
			return "ablate"
		"brittled":
			return "brittle"
		"sapped":
			return "sap"
		"cryoed":
			return "cryo"
		"webbed":
			return "web"
		"suppressed":
			return "suppress"
		"guarded":
			return "lock"
		"braced":
			return "armoured"
		"overcharged":
			return "overcharge"
		"exposure":
			return "exposed"
		"appropriated":
			return "taken"
		"vitriol", "paradox", "shocked", "numbed", "mine", "aloft":
			return id
	return status_glyph(id)


## A foe's status's colour on its chip: its term's, by its group (Terms, the one table the die,
## the chips and the text read; Ryan, 30 October: "standardize the keyword colours").
static func _foe_chip_colour(id: String) -> Color:
	return Terms.status_colour(id)


## The glyph a machine's status wears on its chip.
static func status_glyph(id: String) -> String:
	if id.begins_with("corrupted"):
		return "corrupt"
	if id.begins_with("disabled"):
		return "blank"
	match id:
		"ablating_mech":
			return "ablate"   # one mark on either body (15 November): the machine's thermometer flame went with Burning as heat
		"brittled_mech":
			return "brittle"   # and Brittle's the same (15 November): the airburst a foe wears
		"exposure_mech":
			return "exposed"   # and Exposed's (16 November): the mark an Exposed foe wears
		"scorched":
			return "scorch"
		"overcharged":
			return "overcharge"
		"rage":
			return "rapid"
		"braced":
			return "armoured"
		"primed":
			return "primed"
		"regenerating":
			return "regenerating"
		"hopper", "ore_plate":
			return "hopper"   # the Ore chip, its armour, wears the hopper's mark (Ryan, 20 November: "an Ore ability chip")
		"sealed":
			return "seal"   # the shell's mark, as the die's chip that seals it (2 November)
		"phased", "phasing":
			return "phased"   # the wait for it wears its mark, on a preview's dashed edge (_mech_rows)
		"swallowed", "swallowing":
			return "swallowed"   # the wait for it wears its mark, as a preview chip (_mech_rows)
		"barrier":
			return "barrier"
		"ward":
			return "ward"
		"buckler_up":
			return "buckler"   # the Buckler's guard, a round shield (6 December)
		"parry":
			return "parry"
		"spun_up":
			return "chambers"   # a revolver's chambers (Ryan, 17 December: "The spinner icon should be revolver chambers, not a..propeller?")
		"aile_boost", "aile_blitz", "aile_assault":
			return "rapid"   # the Aile Booster's dash
		"ricochet":
			return "ricochet"
		"essence":
			return "essence"
		"essence_flare":
			return "essence_flare"   # the Tap's hold, a buff on its machine (15 November)
		"cryoed":
			return "cryo"
	# Any other status wears its term's mark (Terms, the one table the die, the chips and the text
	# read), so a status no line above names never wears a mark its tip does not (22 November: the
	# Echidna's needles on their way, the Mole's Burrowed and Drill Out, each a star once); a status
	# whose term names none wears none (a test holds every status a chip shows to a mark).
	return Terms.glyph(Terms.of_status(id))


## Statuses and warnings on a mech as [glyph, chip text, readout text, colour], the readout text
## the chip's name and count (as a foe's, _foe_rows). Warnings come from the forecast: what the
## end of the round does if nothing changes.
## A machine status's colour on its chip, or on a capped store's bar: its term's (Terms), and any
## other in ink, never the HUD colour (Ryan, 30 October: "Stay away from HUD colour").
static func _chip_colour(id: String) -> Color:
	return Terms.status_colour(id)


## Whether a machine's status shows as a store's bar under its heat in place of a chip: a store with
## a cap on this machine (the Honey Badger's Ore). A capped buff is a buff and wears its chip.
static func _store_bar(ms: Skirmish.MechState, id: String) -> bool:
	return Effects.status_kind(id) == "store" and Effects.store_cap(ms.unit, id) > 0


## Whether a machine's modifier wears no chip: one rule for its chips as they stand and as the round
## preview lands them (_mech_rows), so the preview never shows a chip the machine will not wear. A
## chassis passive, a module's rule or a battle reward that is no status stays in the codex; a spent
## entry's own cooldown is no status (Ryan, 2 December: "Cooldown is not a debuff, and should not be
## a chip"): its die entry says it; the offhand's form rides its die's entries (Ryan, 22 November:
## "it's ability does not need to appear as a chip on the unit. The ability should appear as a chip
## on its die faces"); a capped store shows as its bar, and the muster's gate by the Rapid it grants.
static func _chipless(ms: Skirmish.MechState, id: String, source: String, scope: int) -> bool:
	if scope < Effects.SKIRMISH and not Effects.is_status(id):
		return true
	# A chassis's passive is its codex's whatever its id names (Ryan, 9 December, of the White Rhino's
	# Askari Enforcement Drone: "The drone on the rhino shouldn't be a debuff when it's docked"); its
	# own chip says where the drone is (_mech_status_rows).
	if source == "chassis" and scope == Effects.LOADOUT:
		return true
	return source == "cooldown" or id == "muster" or id == "offhand" or _store_bar(ms, id)


## A machine's rows with what the round preview lands on it joined in (_joined), leaving out what
## wears no chip by the rule its rows as it stands keep (_chipless).
func _mech_rows(i: int) -> Array:
	var ms: Skirmish.MechState = sk.mechs[i]
	var coming: Dictionary = _forecast_for(i).get("coming", {})
	var skip: Array = []
	for id in coming.keys():
		var m = (coming[id] as Dictionary).get("modifier")
		if _chipless(ms, str(id), str(m.source) if m != null else "", int(m.scope) if m != null else Effects.SKIRMISH):
			skip.append(id)
	return _joined(ms.unit, coming, _mech_status_rows.bind(i), status_glyph, _chip_colour, skip)


## A machine's rows as it stands.
func _mech_status_rows(i: int) -> Array:
	var ms: Skirmish.MechState = sk.mechs[i]
	var rows: Array = []
	if not ms.alive():
		return rows
	if ms.free_rerolls > 0 and not ms.assigned and sk.state == Skirmish.State.ASSIGN:
		rows.append(["reroll", str(ms.free_rerolls), Templates.say("chip.free_reroll", {"n": ms.free_rerolls}), Palette.HUD])
	# An on_foe_status passive is live all fight, so it reads here as an active effect (Ryan,
	# 28 September); its count is the chip (the Paradox meter, 10 October).
	var meter := Effects.paradox(ms.unit)
	if meter[1] > 0:
		var loop_names: Array[String] = []
		for m in Effects.live(ms.unit):
			for eff in m.effects:
				if str(eff.get("trigger", "")) == "on_foe_status" and not loop_names.has(m.name):
					loop_names.append(m.name)
		rows.append(["paradox", str(meter[1]), Templates.say("chip.paradox", {"names": ", ".join(loop_names), "n": meter[1]}), Terms.colour("paradox")])
	# Every in-combat effect on the machine (Ryan, 26 September: the codex is the base state;
	# the fight's statuses live here, as chips that the hold expands into their descriptions),
	# and every status whatever its scope (Ryan, 16 October: the Ammit is Empowered, "so
	# anything that interacts with overcharged needs it displayed"): the talons' kills' stacks kept for
	# the battle are a chip like a buff's for the round. A chassis passive, a module's rule or
	# a battle reward that is no status stays in the codex.
	# One chip a status, counting its stacks from every grant: a timed buff spent in two rounds
	# is two modifiers, each going when its own rounds run out (16 October), and one status.
	var order: Array[String] = []
	var first := {}
	var total := {}
	for d in Effects.describe(ms.unit):
		var id := str(d[5])
		if _chipless(ms, id, str(d[2]), int(d[3])):
			continue
		if id.begins_with("corrupted"):
			id = "corrupted"   # every corrupted entry one chip, its stacks together (Ryan, 2 December: "It should be a single stack"); the die marks which entries
		if not first.has(id):
			order.append(id)
			first[id] = d
			total[id] = 0
		total[id] = int(total[id]) + int(d[4])
	# An ability (Ryan, 8 November: "It's not a Buff, it's not a Debuff, it's labelled as an
	# Ability, so it doesn't get purged"): the machine's own mechanic, the Polar Bear's seal,
	# in an edged hexagon on the field and in its readout alike, ahead of the buffs.
	var abilities: Array = []
	for id in order:
		var d: Array = first[id]
		var stacks := int(total[id])
		var glyph := Terms.glyph_at(id, stacks)   # a mark that says its state (Changed Over's A or B)
		if glyph.is_empty():
			glyph = status_glyph(id)
		var colour := _chip_colour(id)
		# A count says itself at one too (the Ammit's Essence, 12 November); a buff or an ability of
		# one stack is its glyph alone (stack_count).
		var count := stack_count(id, stacks)
		var named := stack_named(str(d[0]), id, stacks)
		if Effects.is_ability(id):
			abilities.append([glyph, count, named, colour, "ability"])
		elif id == "phasing":
			# Phased on its way (15 November: granted as the round ends): a status to come, so a
			# preview chip, as a rally's Empowered is on a foe. The wait is its own term, its tip
			# "Round End: Gain Phased." (Ryan's mark of 28 November, B), so its name is all it says.
			rows.append(status_row(id, glyph, "", str(d[0]), colour, "preview"))
		elif id == "swallowing":
			# Swallowed on its way (22 November: it lands as the round ends): a preview chip, its count the rounds it will be out.
			rows.append(status_row(id, glyph, str(stacks), Templates.say("preview.swallowed", {"n": stacks}), colour, "preview"))
		else:
			rows.append(status_row(id, glyph, count, named, colour))
	# Juggernaut (the Wild Boar's, Ryan, 3 December: "While the Boar has Barrier or Armoured, it has
	# Juggernaut"), held while either stands and never laid, so read live (Effects.juggernaut).
	if Effects.juggernaut(ms.unit):
		abilities.append([status_glyph("juggernaut"), "", str(Effects.status_name("juggernaut")), _chip_colour("juggernaut"), "ability"])
	# The drone at home (the White Rhino's Askari Enforcement Drone; Ryan, 9 December: "It should be
	# ability coloured, and say 'Askari Enforcement Drone: Docked.'"): the machine's own mechanic while
	# its drone is on no Sprite; deployed, its chip is on the Sprite it marks (_foe_status_rows).
	var drone := Effects.drone_rule(ms.unit)
	if drone != null and sk.drone_of(ms) == null:
		abilities.append([status_glyph("enforced"), "", Templates.say("chip.drone_docked", {"name": drone.name}), _chip_colour("enforced"), "ability"])
	if ABILITY_DEBUG and abilities.is_empty():
		abilities.append([status_glyph("sealed"), "", "Sealed (RIFTGATE_ABILITY_DEBUG)", _chip_colour("sealed"), "ability"])
	# The reboot's three states (Ryan, 13 November: heat past the maximum
	# "in an uncleanseable debuff on the unit, a stack for every point of heat", a broken shield
	# "another uncleanseable debuff"), no status of the engine's table: the gauges are what they
	# say. Their terms are the vocabulary's (overheated, broken, rebooting), drafts for his writing.
	var fc := _forecast_for(i) if sk.state == Skirmish.State.ASSIGN else {}
	# Overheated is one chip with the burn it forecasts (Ryan, 4 December: "Overheat burn and
	# overheat should be merged into the overheat chip - there's no reason to have them duplicated
	# with the same number saying the same thing"): its count as the turn ends is the hull it burns
	# (its tip, "Turn End: Lose 1 Hull per stack"), so where the round raises it the chip shows the
	# raised count as a preview, as any status the round lands joins its chip (join_coming); a fall
	# is the heat gauge's to show, as a status's fall is no chip's.
	var stacks := ms.overheat_stacks()
	var ends := maxi(stacks, int(fc.get("overheat", 0)))
	if ends > 0:
		var overheated := ["heat", stack_count("overheated", ends), stack_named(str(ContentDB.load_default().vocabulary.get("overheated", {}).get("name", "")), "overheated", ends), Palette.HEAT, "status", "debuff"]
		rows.append(overheated if ends == stacks else _incoming_row(overheated, ends - stacks if stacks > 0 else 0, ""))
	var broken := ["shieldbreak", "", Templates.say("chip.broken"), Palette.SHIELD, "status", "debuff"]
	if ms.rebooting:
		rows.append(["shield_vent", "", Templates.say("chip.rebooting"), Palette.HUD])
	elif ms.shield_broken:
		rows.append(broken)
	elif (bool(fc.get("overheat_break", false)) or OVERHEAT_DEBUG) and ms.unit.shield > 0:
		# An overheat the round brings breaks the shield as the gauge passes its maximum (Ryan, 9
		# December: "We need to make it clear that overheating is going to kill the shield. Pulse the
		# shield break icon, and change overheat to blow the shield immediately on gain"): Broken
		# coming, pulsing as every coming chip does. A foe's blow that will break it shows on the
		# gauge alone, the shield-break chip's place since 26 October (below).
		rows.append(_incoming_row(broken, 0, ""))
	if not fc.is_empty():
		# Every warning is a prediction, so each pulses as the incoming chips do (Ryan, 26 October:
		# the skull "is just another predicted chip, like any other. It just symbolizes death").
		if bool(fc["destroyed"]):
			rows.append(["skull", "", Templates.say("preview.wrecked", {"n": int(fc["incoming"])}), Palette.LOSS, "preview", "death"])
		# The shield-break chip went on 26 October (Ryan: "It's clutter, the bar previews are more
		# than enough"). Every status the round will land on it (Ryan, 26 October: "All incoming
		# chips should appear as pulsing opacity versions") is joined in by _mech_rows, beside the
		# skull when the round wrecks it (one may be the cause: an Ablating it lit on itself).
	rows.append_array(abilities)   # the abilities the right-most chips (Ryan, 2 December)
	return rows


## A corpse's word: how many rounds its core needs to regrow it, by the core's schedule.
func _regrow_text(corpse: Foe) -> String:
	for core in sk.field_foes():
		if core.pack_id != corpse.pack_id or not core.part_ids.has(corpse.content_id):
			continue
		for d in core.regrow_due:
			if str(d[0]) == corpse.content_id:
				var n := maxi(1, int(d[1]) - sk.round + 1)
				return "REGROWS IN %d" % n
	return "REGROWS"


func _foe_view_for(foe: Foe) -> UnitView:
	for v in _view_foe.keys():
		if _view_foe[v] == foe:
			return v
	return null


func _refresh_arrows() -> void:
	var list: Array = []
	var inv := _arrows.get_global_transform().affine_inverse()
	var line := Palette.ROLE_INTENT   # its plate's colour (Ryan, 5 December: "Intent chips and lines need to be the same colour, regardless of what we do")
	# During a lure preview every blow its machine would take shows: the foes on it already
	# solid, the ones the lure would turn dashed (below).
	var lurer := (_drag_from if _drag_from >= 0 else _read_die()) if not _turns.is_empty() else -1
	# The Sprite a weapon or a debuff in hand is held over shows every line of its intent (Ryan, 19
	# December: "When I hover a sprite that's a valid target with a weapon or debuff, I want to see all
	# its intent lines").
	var held := _held_over_foe()
	# Every line the round holds onto a machine, drawn or not: {"from", "mech", "rank", "dashed",
	# "label", "pulse", "wanted"}, laid out on its machine below.
	var landing: Array = []
	for foe in sk.field_foes():
		if not foe.shows_intent():
			continue   # a stun takes its action, and no cleanse lifts it first
		# A move on one of its own (a heal, a cleanse, a revive) runs its line to its pick, drawn
		# as the round opened (Ryan, 26 November: "Can't we run a dashed line to the sprite
		# target?"): from under the caster's intent plate to the top of the one it lands on, shown
		# with the rest, whenever either is open and while the caster is held over; none on itself.
		var pick := sk.ally_landing(foe)
		if pick != null and pick != foe:
			var cv := _foe_view_for(foe)
			var pv := _foe_view_for(pick)
			if cv != null and pv != null and (show_all_arrows or _pop.get("foe") == foe or _pop.get("foe") == pick or held == foe):
				list.append([inv * cv.intent_anchor_global(), inv * pv.bar_anchor_global(), line])
		# A foe on a special that acts on nobody in particular (a regrow, a rally) has no arrow
		# to a machine: it holds no pick there, and the ambush read says so too (Foe.intent_on,
		# 18 October).
		if foe.acts_on_nobody():
			continue
		if _turns.has(foe):
			continue   # its arrow is the lure preview's, below
		# A move at every machine draws an arrow to each live machine it reaches in the fight: a blow
		# at every machine (`all`), and a move with no blow that lands on each, its lines numberless
		# (Ryan, 20 December: "it should draw to everything, just like an attack all does"). None to a
		# Phased one from a foe that is not Phased (Foe.intent_on), nor to a Swallowed one, out of the
		# fight, which a move at every machine passes by (Skirmish.is_out).
		var targets: Array[int] = []
		if foe.reaches_every_machine():
			for i in range(sk.mechs.size()):
				if sk.mechs[i].alive() and not Skirmish.is_out(sk.mechs[i], foe):
					targets.append(i)
		else:
			var target_index := sk.mechs.find(foe.target)
			if target_index < 0:
				continue
			targets.append(target_index)
		# Its machine falls before it acts, as the round stands, and it strikes another (the round
		# preview, 26 October: the next machine in line): a second arrow, dashed
		# the way a lure's turn is drawn, to the machine its blow lands on. Its own stays solid on
		# its pick (Ryan, 26 October: a dashed arrow in its place "masks the true intent", which
		# whatever reads the intent still needs; "We either need to show both arrows, or ... just
		# preview the damage, not the target cascade").
		var fv := _foe_view_for(foe)
		if fv == null:
			continue
		var spill: Array[int] = []
		for i in _round.get("foes", {}).get(foe, {}).get("struck", []):
			if not targets.has(int(i)) and int(i) >= 0 and int(i) < _mech_views.size():
				spill.append(int(i))
		# A foe the die in hand sends to other Frames shows where its blows land now, unasked, as its
		# plate pulses the change (Ryan, 9 December: "I would like all changes to show when hovering").
		var p_now: Dictionary = _round.get("foes", {}).get(foe, {})
		var p_was: Dictionary = _round_base.get("foes", {}).get(foe, {}) if not _round_base.is_empty() else p_now
		var shifted := bool(p_now.get("alive", true)) and not bool(p_now.get("skips", false)) \
			and str(p_now.get("struck", [])) != str(p_was.get("struck", []))
		for target_index in targets + spill:
			# What its blows take there (Ryan, 10 December: "on the intent LINE show the resulting total
			# on the target"), and a line whose number the die in hand changes, shown unasked, its number
			# pulsing.
			var label := _line_result(foe, p_now, target_index)
			var changes := label != _line_result(foe, p_was, target_index)
			var wanted: bool = show_all_arrows or shifted or changes or _pop.get("foe") == foe or target_index == int(_pop.get("mech", -1)) or target_index == lurer or held == foe
			landing.append({"from": inv * fv.intent_anchor_global(), "mech": target_index, "rank": foe.rank, "dashed": spill.has(target_index), "label": label, "pulse": changes, "wanted": wanted})
	# The lure preview: every foe the die in hand would turn, dashed to its machine, shown unasked;
	# one whose blow lands elsewhere as the round stands (the lurer falls before it acts, and it
	# picks again) dashes to that machine too, so the lure reads as worked and the blow as landing.
	if lurer >= 0 and lurer < _mech_views.size():
		for foe in _turns:
			var fv := _foe_view_for(foe)
			if fv == null:
				continue
			var p_now: Dictionary = _round.get("foes", {}).get(foe, {})
			var at: Array[int] = [lurer]
			for i in p_now.get("struck", []):
				if int(i) != lurer and int(i) >= 0 and int(i) < _mech_views.size():
					at.append(int(i))
			for i in at:
				var label := _line_result(foe, p_now, i)
				landing.append({"from": inv * fv.intent_anchor_global(), "mech": i, "rank": foe.rank, "dashed": true, "label": label, "pulse": not label.is_empty(), "wanted": true})
	# Every number shows through the player's turn, its line only when asked for or changed (Ryan, 10
	# December: "Is there a case to be made for always displaying them even if no lines?"), what shows
	# on one machine laid out together (_lay_plates). A line with no number takes a place only while it
	# is drawn, so no row holds a gap (Claude's call): a number keeps its place as lines come and go,
	# but for a numberless line drawn onto its machine.
	var on: Dictionary = {}   # machine index -> what shows on it
	for l in landing:
		if str(l["label"]).is_empty() and not l["wanted"]:
			continue
		if not on.has(l["mech"]):
			on[l["mech"]] = []
		(on[l["mech"]] as Array).append(l)
	var numbers: Array = []
	for m in on.keys():
		var lines: Array = on[m]
		_lay_plates(lines, _mech_views[int(m)], inv)
		for l in lines:
			if l["wanted"]:
				list.append([l["from"], l["to"], line, l["dashed"]])
			if not str(l["label"]).is_empty():
				numbers.append([l["at"], l["label"], line, l["dashed"], l["pulse"], l["from"]])
	_arrows.set_arrows(list, numbers)


## Where each of the lines onto machine view `mv` ends and its number stands (ArrowLayer's plates), in
## `inv`'s space: over the top of its gauges, a row of up to four, each left to right as its Sprite
## stands, so a number's place says whose it is with no line drawn; a row spreads across the gauges,
## and numbers too wide to spread stand side by side, centred on them. Past four, a row a rank, the back
## rank's over the front's as the ranks stand, a rank past four (a twin slot's pair counts two) running
## on in a row over it (Ryan, 10 December: "the worst case scenario is 8 numbers of 2 digits. I think
## it's reasonable to do two rows of 4, if we have the height"). A line in the bottom row ends on the
## gauges' top under its number, a line higher up in its own. Sets each line's "at" and "to".
func _lay_plates(lines: Array, mv: UnitView, inv: Transform2D) -> void:
	var left: Vector2 = inv * mv.bar_anchor_at(0.0)
	var right: Vector2 = inv * mv.bar_anchor_at(1.0)
	var ranked := lines.size() > ArrowLayer.PLATE_ROW
	var order := lines.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if ranked and int(a["rank"]) != int(b["rank"]):
			return int(a["rank"]) < int(b["rank"])
		return (a["from"] as Vector2).x < (b["from"] as Vector2).x)
	var rows: Array = []
	for l in order:
		var row: Array = rows.back() if not rows.is_empty() else []
		if rows.is_empty() or row.size() == ArrowLayer.PLATE_ROW or (ranked and int(row[0]["rank"]) != int(l["rank"])):
			rows.append([l])
		else:
			row.append(l)
	var widest := 0.0
	var most := 1
	for row in rows:
		most = maxi(most, row.size())
		for l in row:
			widest = maxf(widest, ArrowLayer.plate_width(str(l["label"])))
	var pitch := maxf((right.x - left.x) / most, widest + ArrowLayer.PLATE_GAP)
	var middle := (left.x + right.x) * 0.5
	for r in range(rows.size()):
		var row: Array = rows[r]
		for k in range(row.size()):
			var l: Dictionary = row[k]
			var x := middle + (k - (row.size() - 1) * 0.5) * pitch
			l["at"] = Vector2(x, ArrowLayer.plate_y(left.y, r))
			l["to"] = Vector2(x, left.y) if r == 0 else l["at"]


## What a foe's blows take off machine `mech`'s shield and hull as a round preview's entry `p` for
## the foe plays them (Skirmish.preview_round's "dealt"), its intent line's number there (Ryan, 10
## December: "on the intent LINE show the resulting total on the target"): "" where its blows land
## nothing there (a move that strikes nobody, a climb's blow to come, a stun that takes its turn, a
## foe felled first, the pick a fallen machine leaves for the next).
func _line_result(foe: Foe, p: Dictionary, mech: int) -> String:
	if p.is_empty() or not Foe.is_attack_action(p.get("move", foe.action)) or not (p.get("struck", []) as Array).has(mech):
		return ""
	return str(int((p.get("dealt", {}) as Dictionary).get(mech, 0)))


## The Sprite the die in hand is held over while it may be spent there and its entry is a weapon or a
## debuff (Face.is_attack, as the screen reads it there): the foe under the finger, or the one standing
## in the slot its lights are aimed at (the Giant Sloth's). Null with no die in hand, or over a
## machine, an empty slot or REBOOT.
func _held_over_foe() -> Foe:
	if _drag_from < 0 or _drag_from >= sk.mechs.size():
		return null
	var foe: Foe = null
	if _drag_over is Foe:
		foe = _drag_over
	elif _drag_over is Vector2i:
		foe = sk.foe_at(_drag_over.x, _drag_over.y)
	if foe == null:
		return null
	var ms: Skirmish.MechState = sk.mechs[_drag_from]
	var sf := sk.shown_face(ms, sk.spend_face(ms), foe)
	return foe if sf != null and sf.is_attack() else null


## Readout over a control: a text block (a mined slot's), or lines (EntryReadout): a die's
## entry showing with its effects listed, or a unit's gauges, chips and intent. `top` is where
## the control's drawing starts inside it (a machine's gauges), `gap` the air between the readout
## and that.
func _show_details(text: String, near: Control, entry: Array = [], top: float = 0.0, gap: float = 10.0) -> void:
	_details_label.text = text
	_details_label.visible = not text.is_empty()
	var width := 360.0
	# The readout's lines at the panel's content width, so their wrapping is measured at the
	# width they are drawn.
	_details_entry.visible = not entry.is_empty()
	if not entry.is_empty():
		width = EntryReadout.WIDTH + 28.0
		_details_entry.set_lines(entry, EntryReadout.WIDTH)
	_details.custom_minimum_size = Vector2(width, 0)
	_details.visible = true
	# Size from the children's minimums now, not from the last frame's layout: the first
	# open of a differently shaped readout used to keep the previous panel's height.
	var wanted := _details.get_combined_minimum_size()
	_details.size = Vector2(width, wanted.y)
	var height := wanted.y
	# Over the control, centred on it, whenever it fits: the thumb holding the thing covers
	# what is beside and below it (Ryan, 22 September). Only when there is no room above
	# (the back rank) does it sit beside.
	var pos := Vector2(near.position.x + near.size.x * 0.5 - width * 0.5, near.position.y + top - height - gap)
	if pos.y < 8.0:
		pos = near.position + Vector2(near.size.x + 8.0, 0)
		if pos.x + width > W - 8.0:
			pos.x = near.position.x - width - 8.0
	pos.x = clampf(pos.x, 8.0, W - width - 8.0)
	pos.y = clampf(pos.y, 8.0, H - 8.0 - height)
	_details.position = pos


# ---------------------------------------------------------------- gestures

## A tap on a die reads it, as a tap on a unit does (Ryan, 30 October: "change lock/unlock to
## hold and double-tap, and tap to inspect for dice ... That way it's standard across the
## board"): its readout opens, a tap on it again closes it, a tap on another die or unit moves it
## there. The readout stays open, so its terms take a tap too. A double-tap locks (a hold until 5
## December, which opens the whole die now), and leaves the readouts as they stand. A tap lands a beat late, so one that lands as the enemy's
## turn replays, or under a codex opened meanwhile, is dropped.
func _on_die_tapped(i: int) -> void:
	if _replay_shade.visible or _codex.is_open():
		return
	if _land_wait(i):
		return
	if _pop == {"die": i}:
		_close_pop()
	else:
		_open_pop({"die": i})


## A die locked or unlocked, for the reroll to keep or roll: while the player assigns, a live die
## not yet spent.
func _toggle_lock(i: int) -> void:
	if _pending.get("mech", -1) == i:
		# The die waiting on a Swap's second target is being spent: nothing to lock, so a double-tap
		# reads it as a tap does.
		if _pop != {"die": i}:
			_open_pop({"die": i})
		return
	if sk.state != Skirmish.State.ASSIGN:
		return
	var ms: Skirmish.MechState = sk.mechs[i]
	if not ms.alive() or ms.assigned:
		return
	if ms.held_entry >= 0:
		# Locked in by the commander (Lock In): the lock holds this round, so a double-tap reads the
		# die as a tap does, its readout saying what it keeps.
		if _pop != {"die": i}:
			_open_pop({"die": i})
		return
	locked[i] = not locked[i]
	Sound.play("die_lock" if locked[i] else "die_unlock")
	_refresh()


## What holds on die entry `i` now, for its readout: a cooldown with its turns left (Ryan, 26
## October: "On Cooldown (X turns left)"), a foe's switch-off, its corruption. A
## stepping die's next chamber is its cylinder's arrow.
func _entry_states(ms: Skirmish.MechState, i: int) -> Array:
	var out: Array = []
	if i < 0 or i >= ms.die.faces.size():
		return out
	var f: Face = ms.die.faces[i]
	if Effects.is_entry_disabled(ms.unit, i):
		# By the clock the die shows along its foot with the turns left (Ryan, 2 November).
		var dark := Effects.dark_rounds(ms.unit, i, sk.round)
		if dark >= Effects.DARK_REBOOT:
			out.append([Templates.say("state.jammed_reboot"), EntryReadout.mark("shield_vent", Palette.INK, false)])
		else:
			var jammed := Effects.cleansable_disable(ms.unit, i)
			var said := Templates.say("state.jammed_left" if jammed else "state.cooldown_left", {"n": dark}) if dark > 0 else Templates.say("state.jammed" if jammed else "state.cooldown")
			out.append([said, EntryReadout.mark("cooldown", Palette.INK, false)])
	return out


## The marked states of die entry `i`, for its readout: its words and the mark the die shows for
## them (Ryan, 2 November: every icon on a die face in the popup), the corruption's chip and, on
## the die in hand, the lock.
func _entry_marks(ms: Skirmish.MechState, i: int, die: int) -> Array:
	var out: Array = []
	if ms.held_entry >= 0 and ms.held_entry < ms.die.faces.size():
		# A commander's Lock In, by the lock the die wears used or not: the entry it keeps, which a
		# one-of-each die's turn may have left (the Swift's).
		out.append([Templates.say("state.held", {"piece": _held_piece(ms)}), EntryReadout.mark("lock", Palette.HUD, false)])
	elif die >= 0 and die < locked.size() and locked[die] and not ms.assigned:
		out.append([Templates.say("state.locked"), EntryReadout.mark("lock", Palette.HUD, false)])
	var rot := Effects.corrupt_stacks(ms.unit, i) if i >= 0 else 0
	if rot > 0:
		out.append([Templates.say("state.corrupted", {"n": rot, "bite": rot * Skirmish.corrupt_bite()}), EntryReadout.mark("corrupt", Glyphs.colour_for("corrupt"))])   # the bite a spend will take (Ryan, 23 November: "Corrupted needs to show the damage it will deal in the die readout")
	return out


## The component a commander's lock keeps on a machine's die (Lock In), as the die names it.
func _held_piece(ms: Skirmish.MechState) -> String:
	return sk.entry_name(ms, ms.held_entry)


## Each machine's locked-in entry before the round turns, by index (-1 for none): read again once
## the next round opens, to lock the dice that opened on it (_opened_held).
func _held_entries() -> Array:
	var out: Array = []
	for ms in sk.mechs:
		out.append(ms.held_entry)
	return out


## Whether machine `i`'s die opened the round on the entry it was locked into (Lock In, `kept` read
## before the round turned): kept and lit, so the screen's own lock holds it from the reroll.
func _opened_held(i: int, kept: Array) -> bool:
	if i >= kept.size() or i >= sk.mechs.size():
		return false
	var ms: Skirmish.MechState = sk.mechs[i]
	var at := int(kept[i])
	return at >= 0 and ms.alive() and ms.face_index == at and not Effects.is_entry_disabled(ms.unit, at)


## The die's entries as the player should see them (effective reach), for lists.
func _shown_faces(ms: Skirmish.MechState) -> Array:
	var out: Array = []
	for f in ms.die.faces:
		out.append(sk.shown_face(ms, f))
	return out


## A die's readout over its place in the tray, as its machine stands now: false when there is
## nothing to read (a wreck's die).
func _show_die(i: int) -> bool:
	var ms: Skirmish.MechState = sk.mechs[i]
	if not ms.alive():
		return false
	# The entry showing, alone (Ryan, 25 October: "only show the visible component"; 26
	# October: "it just turns the iconography into text"): its place and name, what holds on
	# it now, its codex, a line for each mark on the die, a number the live sources moved
	# highlighted, its own rules last, its tags (EntryReadout).
	# The whole die is the hold's, a stepping die's chambers round its cylinder with it: a
	# tap shows the entry alone (Ryan, 24 November: "single tap on the cassowary die doesn't need to
	# show the whole circle"), its next chamber on its line below.
	var at := ms.face_index
	var f: Face = ms.die.faces[at] if at >= 0 and at < ms.die.faces.size() else null
	var entry: Array = []
	if f != null:
		var sf := sk.shown_face(ms, f)
		var shown: int = sk.shown_number(ms, sf) if sf.is_attack() and not sf.is_debuff() else -1
		# What the die prints in its passive's box heads its line here with that box (Ryan, 2
		# November: every icon on a die face in the popup).
		var extra: Array = []
		# A stepping die's next chamber (the Cassowary's), by the passive box the die shows it in
		# (Ryan, 4 November: "should also explain its next-chamber chip in the tap popup").
		var next_at := sk.next_index(ms)
		if next_at >= 0:
			extra.append(EntryReadout.next_chamber_line(sk.next_face(ms), next_at + 1, ContentDB.load_default()))
		# The entry a one-of-each die turns to once this is spent (the Swift's two things a
		# round), by the same box.
		var turn_at := sk.turn_index(ms)
		if next_at < 0 and turn_at >= 0:
			extra.append(EntryReadout.turn_line(sk.turn_face(ms), turn_at + 1, ContentDB.load_default()))
		# The strikes its Ricochet adds to a weapon (the Skua's), by the same box.
		var bounced := _ricochets(ms, sf) if not ms.assigned else 0
		if bounced > 0:
			extra.append(EntryReadout.ricochet_line(bounced))
		# The armament its offhand holds, riding a weapon (the Macaque's): its name and its line, by
		# the box the die shows it in, the name a tap opening its tip.
		var rides := _offhand_of(ms, sf) if not ms.assigned else []
		if not rides.is_empty():
			extra.append(EntryReadout.offhand_line(str(rides[0]), str(rides[1]), _offhand_box(ms, sf)))
		var returned := _parry_of(ms, sf) if not ms.assigned else 0
		if returned > 0:
			extra.append(EntryReadout.parry_line(returned))
		# A burrower's drill (the Mole's): the form it lays and the turns its machine's Momentum keeps
		# it in (its drain a turn), by the drill's mark with the Momentum.
		if not ms.assigned and sf.component != "" and sf.component == str(Effects.burrow_rule(ms.unit).get("piece", "")):
			var tick := Effects.momentum_of(ms.unit, sf)
			var have := Effects.stacks_of(ms.unit, "momentum")
			var turns := maxi(1, ceili(float(have) / float(maxi(1, int(tick["drain"])))))
			extra.append(EntryReadout.drill_line(str(tick["status"]), have, turns))
		# The shield its zap pays for a weapon (the Buzzard's), by the same box.
		var zap := _zap_cost(ms, sf) if not ms.assigned else 0
		if zap > 0:
			extra.append(EntryReadout.zap_line(zap, Skirmish.zap_ready(ms, sf)))
		# The heat its dump would pass now (the Puffin's), by heat's mark beside its stacks; and the
		# heat its pull takes off an ally for any other equipment.
		if sf.passes_heat and not ms.assigned:
			extra.append(EntryReadout.pass_line(int(sk.pass_preview(ms, sf)["heat"]), ms.heat, sf.reaches_all))
		elif sf.kind == Face.Kind.BUFF and sf.targets != Face.Target.SELF and Effects.granted_pull(ms.unit) > 0:
			extra.append(EntryReadout.pull_line(Effects.granted_pull(ms.unit)))
		# Its machine's form (the Polar Bear's): the seal or the opening this entry brings, by the
		# chip the die shows for it, Sealed a term a tap opens.
		var shift := form_mark(ms, sf) if not ms.assigned else ""
		if not shift.is_empty():
			var said := "Seals it, spent on itself: Sealed" if shift == "seal" else "Opens it, spent: Sealed goes"
			extra.append(EntryReadout.marked(EntryReadout.text_line("effect", said, "rule"), [EntryReadout.mark(shift, Glyphs.colour_for(shift))]))
		var states: Array = _entry_states(ms, at)
		states.append_array(_entry_marks(ms, at, i))
		entry = EntryReadout.lines_for(sf, at + 1, shown, f, states, Effects.written_rules(ms.unit, f), ContentDB.load_default(), EntryReadout.face_types(sf, ms.unit), extra, sf.cooldown_rounds() if sf != null else 0)
	if entry.is_empty():
		return false
	_show_details("", _dice[i], entry)
	return true


## A tap on a foe opens its readout, a tap on it again closes it, a
## tap on another unit moves it there and a tap on nothing closes it (Ryan, 29 October: "a tap
## toggle, only one unit popup allowed at a time"); a hold opens it too. While a Swap waits for
## its second target, the tap picks that instead.
func _on_foe_tapped(v: UnitView, rank: int, col: int, twin: bool = false) -> void:
	if not _pending.is_empty():
		if twin:
			_on_twin_tapped(rank, col)
		elif rank >= 0:
			_on_slot_tapped(rank, col)
		return
	var what := _pop_for(v)
	if what.is_empty() or what == _pop:
		_close_pop()
	else:
		_open_pop(what)


func _on_mech_tapped(i: int) -> void:
	if _land_wait(i):
		return
	if _pop == {"mech": i}:
		_close_pop()
	else:
		_open_pop({"mech": i})


## What a foe's view would open: its foe, or nothing.
func _pop_for(v: UnitView) -> Dictionary:
	var foe: Foe = _view_foe.get(v, null)
	if foe != null:
		return {"foe": foe}
	return {}


func _open_pop(what: Dictionary) -> void:
	var die := _pop.has("die") or what.has("die")
	_pop = what
	Sound.play("hold")
	if die:
		_refresh(false)   # the marks and a lure's preview read the die whose readout is open, or let it go
	else:
		_show_pop()
		_refresh_arrows()


func _close_pop() -> void:
	if _pop.is_empty():
		return
	var die := _pop.has("die")
	_pop = {}
	KeywordTip.fills = {}   # no unit open: its tips' sums go with it
	Templates.self_name = ""   # and {self} with them
	_details.visible = false
	if die:
		_refresh(false)   # its marks and its lure's preview go with it
	else:
		_refresh_arrows()


## The die whose readout is open, or -1: the marks and the lure's preview read it as the die in
## hand, as they read a dragged one.
func _read_die() -> int:
	return int(_pop.get("die", -1))


## The open readout drawn again over its unit or its die as it stands now (after a blow, a swap,
## a reroll, a new round), a unit's translucent so the arrows it brings show under it; its unit
## gone, or its die's machine, it closes.
func _show_pop() -> void:
	if _pop.is_empty():
		return
	_details.fill_alpha = 1.0 if (_pop.has("die") or _pop.has("power")) else POP_ALPHA   # a die's or a power's over the row of slots: a readout of text reads over nothing
	_details.queue_redraw()
	if _pop.has("die"):
		if not _show_die(int(_pop["die"])):
			_pop = {}   # the refresh that drew it lets the marks go
			_details.visible = false
	elif _pop.has("power"):
		var k := int(_pop["power"])
		if k < 0 or k >= mini(_power_views.size(), sk.powers.size()):
			_pop = {}
			_details.visible = false
			return
		KeywordTip.fills = {}
		Templates.self_name = ""
		_show_details("", _power_views[k], _power_lines(k))
	elif _pop.has("foe"):
		var foe: Foe = _pop["foe"]
		var v := _foe_view_for(foe)
		if v == null:
			_close_pop()
			return
		KeywordTip.fills = term_fills(foe)
		Templates.self_name = Templates.self_of(foe)   # {self} names the unit open (27 November)
		_show_details("", v, _foe_hold_lines(foe), v.drawn_top())   # over its chips, however many rows they run to
	elif _pop.has("mech"):
		var i: int = _pop["mech"]
		var mv: UnitView = _mech_views[i]
		KeywordTip.fills = term_fills(sk.mechs[i].unit)
		Templates.self_name = Templates.self_of(sk.mechs[i].unit)   # {self} names the unit open (27 November)
		_show_details("", mv, _mech_hold_lines(i), mv.drawn_top(), POP_GAP)


## A tap on nothing (the ground, the black) closes an open readout; with none open, it sets a
## waiting Swap back in the tray (Ryan, 30 October), so closing the die's readout never throws
## the Swap away.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not _pop.is_empty():
			_close_pop()
		elif not _pending.is_empty():
			_send_second_home()
		elif not _power_wait.is_empty():
			_send_power_home()


## A machine's hold (Ryan, 26 October: "the hold press on an ally or enemy should follow a
## similar format as the hold press on the die, showing resource bars with numbers and
## modification up/downs if they exist, a list of all chips on the unit"): its name; its
## gauges with their numbers, a maximum anything moved off the chassis's coloured with its
## arrow, the round's change after them; its armour, and its cooling where it is granted any, as the codex's stats, the base with the change beside it
## ("Armour 2 (+1▲)"); then every chip on it and the round's warnings, each by its name and count,
## its term opening what it does on a tap (Ryan, 2 November).
func _mech_hold_lines(i: int) -> Array:
	var ms: Skirmish.MechState = sk.mechs[i]
	var u := ms.unit
	var out: Array = [_hold_title(u.display_name)]
	if not ms.alive():
		out.append({"style": "state", "text": "Wrecked: out for the rest of the battle", "parts": [], "place": ""})
		return out
	# Each gauge with what the round leaves it at, as the field's gauge pulses it (Ryan, 9 December: "On
	# unit tap, incoming health/shield/heat changes should appear in the popup"); held where the field
	# holds it, a last act still to land.
	var fc: Dictionary = _forecast_for(i) if sk.state == Skirmish.State.ASSIGN else {}
	var shield := u.shield
	var hull := u.hull
	var heat := ms.heat
	if _shown_gauges.has(i):
		shield = int(_shown_gauges[i][0])
		hull = int(_shown_gauges[i][1])
		if (_shown_gauges[i] as Array).size() > 2:
			heat = int(_shown_gauges[i][2])
		fc = {}
	out.append(EntryReadout.coming(EntryReadout.bar_line("Shield", shield, u.shield_max, int(u.base["shield"]), Palette.SHIELD), int(fc.get("shield_after", shield))))
	out.append(EntryReadout.coming(EntryReadout.bar_line("Hull", hull, u.hull_max, int(u.base["hull"]), Palette.HULL), int(fc.get("hull_after", hull))))
	out.append(EntryReadout.coming(EntryReadout.bar_line("Heat", heat, ms.heat_max, int(u.base["heat"]), Palette.HEAT), int(fc.get("heat_after", heat)), true))
	if ms.ammo_max > 0:
		out.append(EntryReadout.bar_line("Ammo", ms.ammo, ms.ammo_max, ms.ammo_max, Palette.SELECT))
	var stats: Array = [_armour_parts(Effects.stat(u, "armour", Effects.BATTLE), u.armour, Effects.stat_sources(u, "armour", Effects.BATTLE))]
	var cools := Skirmish.cooling_of(ms)
	if cools > 0:
		stats.append(_stat("Cooling", 0, cools))   # granted alone: a chassis has none of its own (the reboot)
	var line := _stats_line(stats)
	if not line.is_empty():
		out.append(line)
	for r in _mech_rows(i):
		out.append(EntryReadout.chip_line(str(r[0]), UnitView.row_colour(r), str(r[2]), UnitView.row_frame(r)))
	return out


## A foe's hold, the same way: its name, its HP with the round's change to it, its armour against its
## own, the colour the foe's (Ryan, 26 October: "Positive and negative are always relative to the
## unit, not the player"), every chip on it, then its intent as the die's hold lists an entry (Ryan:
## "for enemies their current intent in the same format as the die hold press for a component"), the
## machine it is aimed at named.
func _foe_hold_lines(foe: Foe) -> Array:
	var db := ContentDB.load_default()
	var own: Dictionary = db.foes.get(foe.content_id, {})
	var out: Array = [_hold_title(foe.display_name)]
	if not foe.alive():
		out.append({"style": "state", "text": "Destroyed: cleared at the end of the round", "parts": [], "place": ""})
		return out
	# Its HP with what the round leaves it at, as its gauge pulses it; held where a spend's blows are
	# still landing (_shown_hp).
	var hp := int(_shown_hp.get(foe, foe.hp))
	var hp_after := hp if _shown_hp.has(foe) else int(_round.get("foes", {}).get(foe, {}).get("hp", foe.hp))
	out.append(EntryReadout.coming(EntryReadout.bar_line("HP", hp, foe.hp_max, int(own.get("hp", foe.hp_max)), Palette.HULL), hp_after))
	# Its armour; no attack stat (Ryan, 9 December: "the sprite attack stat is useless and should be
	# removed from displays everywhere"): its moves' numbers say what it hits for.
	var stats: Array = [_armour_parts(foe.armour, foe.armour_total(), Effects.stat_sources(foe, "armour"))]
	if foe.is_massive():
		stats.append([EntryReadout.word("Massive: fills the column")])
	var line := _stats_line(stats)
	if not line.is_empty():
		out.append(line)
	for r in _foe_rows(foe):
		out.append(EntryReadout.chip_line(str(r[0]), UnitView.row_colour(r), str(r[2]), UnitView.row_frame(r)))
	# A suppressed foe's intent clears here too (Ryan, 14 October): its Suppressed chip says what
	# it does this round, as the chip does under its sprite; one a cleanse frees first shows it.
	if foe.stays_stunned() or foe.action.is_empty():
		return out
	var target := ""
	if foe.target != null and foe.aims_at_one():
		target = foe.target.unit.display_name
	var pick := sk.ally_landing(foe)
	if target.is_empty() and pick != null:
		target = Templates.say("foe_target.self") if pick == foe else pick.display_name   # its pick among its own (26 November)
	out.append({"style": "caption", "text": "INTENT", "parts": [], "place": ""})
	# Its blow as its plate reads it (_intent_read): one strike's, as it leaves the foe in the round
	# with no die in hand.
	var base_round := _round_base if not _round_base.is_empty() else _round
	var read := _intent_read(foe, base_round)
	var move := EntryReadout.move_lines(foe, read[3], db, true, target, int(read[0]) if Foe.is_attack_action(read[3]) else -1)
	move[0]["style"] = "name"
	move[0]["tags"] = ""
	# The move's lines alone, no copy of its intent chip at their head (Ryan, 9 December: "the intent
	# preview in the popup can be removed"): the plate under the foe is the chip.
	out.append_array(move)
	return out


## What a foe's intent says, read off a round preview (`round`, Skirmish.preview_round) for its
## plate and its hold: [its number, the hits its blow lands (its strikes: past one, the strikes mark
## and the count after the number), its riders, the move that round makes (a Disrupt's switch in
## place of the one it shows)]. A blow's number is what one strike deals as it leaves the foe, a
## climb's to come included (Skirmish.intent_value: its own statuses, its kin, the rallies on their
## way, a Sap the die in hand lays), whatever it meets (Ryan, 10 December: "show the output from the
## attacker on the intent chip, going back to {modified base} x hits instead of total, but still
## using your new hits icon since the X was ambiguous before"); what its strikes take off a Frame is
## its line's (_refresh_arrows). Any other move shows its own number at its turn and the marks of
## what it lays, its number on its mark where the mark carries it (number_on_mark).
func _intent_read(foe: Foe, round: Dictionary) -> Array:
	var p: Dictionary = round.get("foes", {}).get(foe, {})
	var a: Dictionary = p.get("move", foe.action)
	var climbs := Foe.climbs(a) and not Effects.has(foe, "aloft")
	var blow := Foe.is_attack_action(a) and not climbs
	# A blow's Expose lays nothing while a machine stands Exposed or another's is out ahead of it
	# (Skirmish.expose_rider_lands): its mark is off the chip for that round.
	var inert: Array = ["expose"] if Foe.is_attack_action(a) and foe.has_keyword(a, "expose") and not sk.expose_rider_lands(foe) else []
	# And a step that fades a foe lays nothing on one Phased already (Skirmish.fade_lands): a
	# ghost is out one round in two, and the round it is out its bolt wears no Phased mark.
	var idle: Array = [] if Skirmish.fade_lands(foe) else ["phase"]
	var marked := blow or not Foe.is_attack_action(a) or Foe.exposes(a) or a.has("also")   # a climb's blow wears its riders the turn it lands
	var strikes := maxi(1, int(a.get("strikes", 1))) if Foe.is_attack_action(a) else 1
	var number := 0
	if not number_on_mark(a):
		number = int(p["intent"]) if p.has("intent") else (foe.damage_of(a, sk.incoming_rally(foe)) if Foe.is_attack_action(a) else int(a.get("value", 0)))   # no round to read: a screen outside the player's turn
	return [number, strikes, intent_riders(foe, inert, idle, a) if marked else [], a]


## A stat in a hold, as the codex has it: its label, its base in ink and the change in a
## bracket beside it, coloured for the unit with its arrow (ContentDB.stat_parts).
static func _stat(label: String, base: int, now: int) -> Array:
	return [EntryReadout.word(label)] + ContentDB.stat_parts(base, now)


## A unit's armour in its hold (Ryan, 9 December: "Armour on any unit popup or codex only needs to
## show if it's greater than zero. If the unit has an Armoured buff, then the line should show on the
## tap (not codex) with the total number, with the same kind of readout"): nothing at none; else the
## total, and where anything moves it off the unit's own `base`, coloured with its arrow and the
## base and each source after it in a bracket, a status by its mark in its term's colour, a tap on the
## mark its tip (EntryReadout.chain_parts): "Armour 3 (1 +2 [Armoured])".
static func _armour_parts(base: int, total: int, sources: Array) -> Array:
	if total <= 0:
		return []
	var marked: Array = []
	for src in sources:
		var id := str(src["id"])
		var term := Terms.of_status(id)
		var said := str(Effects.status_name(id)) if Effects.is_status(id) else str(src.get("name", ""))
		marked.append({"add": int(src["add"]), "mult": float(src["mult"]), "glyph": Terms.glyph(term) if not term.is_empty() else "", "ink": Terms.status_colour(id), "term": term, "name": said})
	return EntryReadout.chain_parts("Armour", total, base, marked)


## A hold's stats on one line, each group of parts apart by a dot; none, no line.
static func _stats_line(groups: Array) -> Dictionary:
	var parts: Array = []
	for g in groups:
		if (g as Array).is_empty():
			continue
		if not parts.is_empty():
			parts.append(EntryReadout.word("·"))
		parts.append_array(g)
	return {} if parts.is_empty() else EntryReadout.parts_line("effect", parts)


## A unit hold's first line: its name, as the die's hold heads an entry.
static func _hold_title(name: String) -> Dictionary:
	return {"style": "title", "text": name.to_upper(), "parts": [], "place": ""}


## A unit held: its codex (Ryan, 5 December: "remove double tap codex on everything and replace it
## with hold").
func _on_foe_held(v: UnitView) -> void:
	var foe: Foe = _view_foe.get(v, null)
	if foe != null:
		KeywordTip.fills = term_fills(foe)
		Templates.self_name = Templates.self_of(foe)   # {self} names the unit open (27 November)
		_open_codex(ContentDB.load_default().codex_for_foe(foe))


func _on_mech_held(i: int) -> void:
	var ms: Skirmish.MechState = sk.mechs[i]
	# The codex is the machine as it stands outside the fight (Ryan, 23 November: "Codex does not
	# need to show the current die face. Codex entries should only ever show elements as they are
	# outside the skirmish"): no entry showing marked.
	KeywordTip.fills = term_fills(ms.unit)
	Templates.self_name = Templates.self_of(ms.unit)   # {self} names the unit open (27 November)
	_open_codex(ContentDB.load_default().codex_for_unit(ms.unit))


## The whole die on a hold (a double-tap until 5 December; Ryan, 23 November: "Die face double tap needs to open a display
## of the whole die, with current buffs and debuffs applied to all faces. That leaves only hold to
## lock the die"): every entry as the fight now has it, at its live numbers, the one showing
## marked, in the codex's panel with nothing else of the machine's.
func _open_die_view(i: int) -> void:
	if _replay_shade.visible or _codex.is_open():
		return
	var ms: Skirmish.MechState = sk.mechs[i]
	var base := ContentDB.load_default().codex_for_unit(ms.unit)
	_open_codex({
		"title": ms.unit.display_name, "subtitle": "LOADOUT",   # Ryan's word, 23 November
		"faces": _shown_faces(ms), "face_rules": base.get("face_rules", []), "face_steps": base.get("face_steps", []),
		"face_live": _live_faces(ms),
		"current": ms.face_index, "steps": base.get("steps", false), "stowed": base.get("stowed", []),
	})


## Each die entry as the fight has it, for the die's view (Ryan, 2 December: "The double-tap die
## readout should show the affected faces. That readout should also be showing the faces AS THEY ARE
## NOW ... So it should be applying empowered, sapped, and other effects"): its blow as it would deal
## it now (`shown`, -1 for an entry with none) and the number its tile prints, the piece as built
## each number is read against (`base`), its cooldown as its machine has it, what holds on it (a
## cooldown, a jam, its corruption, each with the mark the die shows for it), and its corruption's
## stacks and dark rounds for its tile, and whether a condition on it is met (its tile's glow).
func _live_faces(ms: Skirmish.MechState) -> Array:
	var out: Array = []
	for k in range(ms.die.faces.size()):
		var f: Face = ms.die.faces[k]
		var sf := sk.shown_face(ms, f)
		var states := _entry_states(ms, k)
		states.append_array(_entry_marks(ms, k, -1))
		out.append({"shown": sk.shown_number(ms, sf) if sf.is_attack() and not sf.is_debuff() else -1, "number": sk.shown_number_text(ms, sf),
			"base": f, "cooldown": sf.cooldown_rounds(), "states": states, "corrupted": Effects.corrupt_stacks(ms.unit, k),
			"glow": not Effects.is_entry_disabled(ms.unit, k) and sk.condition_met(ms, f),
			"dark": Effects.dark_rounds(ms.unit, k, sk.round) if Effects.is_entry_disabled(ms.unit, k) else 0})
	return out


## What a unit carries, by term, for its tips' {N} and {caster} (KeywordTip.fills): each status's
## stacks summed under the term it reads as, and a swallow's swallower by name.
func term_fills(u) -> Dictionary:
	var out := {}
	for m in Effects.live(u):
		var term := Terms.of_status(m.id)
		if term.is_empty():
			continue
		var f: Dictionary = out.get(term, {"N": 0})
		f["N"] = int(f["N"]) + m.stacks
		if m.id == "swallowed" or m.id == "swallowing":
			for foe in sk.field_foes():
				if Skirmish.swallow_source(foe) == m.source:
					f["caster"] = foe.display_name
		out[term] = f
	# Enforced as its Frame's steps make it (the White Rhino's Peacekeeper, Ryan, 16 December: "Enforced
	# gains: This Sprite is unaffected by Buffs from its allies"; "Enforced gains: Round end: Reduce
	# Enforced by 1"): the lines they give it, and its clock in place of its going with the Enforcer.
	if u is Foe and Effects.has(u, "enforced"):
		var shut := sk.shuts_buffs(u as Foe)
		var ticks := sk.enforced_ticks(u as Foe)
		if shut or ticks:
			var held := Terms.of_status("enforced")
			var ef: Dictionary = out.get(held, {"N": Effects.stacks_of(u, "enforced")})
			var said := "term.enforced_shut_ticks" if shut and ticks else ("term.enforced_shut" if shut else "term.enforced_ticks")
			ef["codex"] = Templates.say(said, {"n": "%+d" % Effects.status_value_static("enforced", "add_attack")})
			out[held] = ef
	# A Countdown names its Sprite and the move it counts toward (Ryan, 29 November: "At 0: The
	# Obsidian Tyrant uses Firestorm this round").
	if u is Foe and (u as Foe).counting():
		var named := (u as Foe).display_name
		out["countdown"] = {"N": (u as Foe).charge, "sprite": named if named.to_lower().begins_with("the ") else "the " + named, "move": str((u as Foe).pending.get("name", ""))}
	return out


## Fill and show the codex (see `CodexBox` for the entry keys).
func _open_codex(entry: Dictionary) -> void:
	_close_pop()
	_codex.open(entry)


func _close_codex() -> void:
	_codex.close()
	KeywordTip.fills = {}
	Templates.self_name = ""   # and {self} with them


var _menu: PauseMenu = null

## The pause menu, on PAUSED from MENU.
func _open_menu() -> void:
	if _menu == null:
		_menu = PauseMenu.new()
		_menu.display_changed.connect(func(key: String, value: Variant) -> void:
			if key == "pace":
				BattleMapView.pace = float(value)
			elif key == "scan" and _bg != null:
				_bg.scan = bool(value)
			elif key == "aa_mode" or key == "skirmish_controls":
				_build()   # the machines remade at another AA mode, or the controls moved
				_refresh())
		_menu.hud_changed.connect(func() -> void:
			_build()
			_refresh())
		_menu.quit_requested.connect(func() -> void: quit_requested.emit())
		add_child(_menu)
	_menu.move_to_front()
	_menu.open()


func _toggle_all_arrows(on: bool) -> void:
	show_all_arrows = on
	_refresh_arrows()


## The predator sense (Ryan, 17 October; the funnel-web's row, 18 October): while a die is read
## or dragged on a machine whose passive reads a foe's intent on it (the funnel-web's Ambush),
## the foes' ground dims and the foes the entry showing can reach that show no intent on the
## machine get their eyes. RIFTGATE_PREY_DEBUG=1 keeps it on.
func _refresh_prey() -> void:
	if _prey == null:
		return
	var i := _drag_from if _drag_from >= 0 else _read_die()
	var force := false
	if i < 0 and PREY_DEBUG:
		for j in range(sk.mechs.size()):
			if sk.mechs[j].alive() and Effects.reads_intent(sk.mechs[j].unit):
				i = j
				break
		if i < 0 and not sk.mechs.is_empty():
			i = 0
			force = true
	if i < 0:
		_prey.hide_marks()
		return
	var foes := prey_for(i, force)
	if foes.is_empty() and not (PREY_DEBUG and _drag_from < 0 and _read_die() < 0):
		_prey.hide_marks()
		return
	var rects: Array = []
	for foe in foes:
		var fv := _foe_view_for(foe)
		if fv == null or not fv.visible:
			continue
		var r := fv.drawing_rect()
		var xf := fv.get_global_transform()
		rects.append(Rect2(xf * r.position, xf.get_scale() * r.size))
	_prey.show_marks(rects)


## The foes an ambusher's entry showing marks: those it can reach that show no intent on the
## machine, when the machine's passives read that (`force` reads it for any machine, the debug
## switch's); nothing for another machine, an entry not aimed at a foe, one whose hit the read
## passes by (a debuff, where the rule asks for a weapon's hit), or a spent die.
func prey_for(i: int, force: bool = false) -> Array[Foe]:
	var out: Array[Foe] = []
	if i < 0 or i >= sk.mechs.size():
		return out
	var ms: Skirmish.MechState = sk.mechs[i]
	if not ms.alive() or ms.assigned:
		return out
	var f := sk.shown_face(ms, ms.face())
	if f == null or not f.is_attack() or not (force or Effects.reads_intent(ms.unit, f)):
		return out
	for foe in sk.targets_for_face(ms, f):
		if not foe.intent_on(ms.unit):
			out.append(foe)
	return out


func _on_drag_started(i: int) -> void:
	_drop_die_pop()
	if not _pending.is_empty():
		_cancel_second()   # a die lifted while a Swap waits: the waiting one picked back up, or set back for another
	_cancel_power_wait()   # and a waiting Decoy goes back to its slot
	_drag_from = i
	_drag_over = null
	Sound.play("die_pick")
	_aim_at(_dice[i].get_global_rect().get_center(), false)
	_refresh()


## The aim drawn from the die in hand's middle to a global point, locked over somewhere it may be
## spent or pinned on a Swap's first target (AimLayer).
func _aim_at(global_pos: Vector2, locked: bool, pinned: bool = false) -> void:
	var i: int = _drag_from if _drag_from >= 0 else int(_pending.get("mech", -1))
	if i < 0:
		_aim.clear()
		return
	# The die's own face, never the chips on its rail (Ryan, 24 November: the braces "need to wrap the
	# die corners, not the die+chip corners"), in the HUD's colour ("the targeting reticle ... needs
	# to be in HUD colour").
	var to_aim := _aim.get_global_transform().affine_inverse() * _dice[i].get_global_transform()
	var face := to_aim * Rect2(Vector2.ZERO, Vector2.ONE * DieFaceView.FACE)
	_aim.aim(face, _aim.get_global_transform().affine_inverse() * global_pos, locked, Palette.HUD, pinned)



## A die picked up closes a die's readout: the drag reads the die in hand. The caller refreshes.
func _drop_die_pop() -> void:
	if _pop.has("die"):
		_pop = {}
		_details.visible = false
func _on_drag_moved(global_pos: Vector2) -> void:
	if _drag_from < 0:
		return
	# The hover hum while the die is over somewhere it may be spent (Ryan, 5 October).
	var target = _drop_target_at(global_pos)
	var can := target != null and _drag_from >= 0 and sk.can_assign(_drag_from, target)
	# Over REBOOT, a die whose machine may reboot hums as over a target, and the control fills.
	var boots := _drag_from >= 0 and _over_reboot(global_pos) and sk.can_reboot(_drag_from)
	if boots != _reboot_hover:
		_reboot_hover = boots
		_dress_reboot()
		if reboot_swap(sk.mechs[_drag_from]) != null:
			_refresh(false)   # the die shows what the drop brings up, or what it goes back to
	Sound.hover(can or boots)
	# What the die is over decides what the gauges forecast (a lure's turn, a Cryo cash): read
	# again only when it changes, never saved mid-drag.
	var over = target if can else null
	_aim_at(global_pos, can or boots)
	if not _same_target(over, _drag_over):
		# The die in its tray reads what it will deal there and the gauges what the round will
		# leave (_refresh); the heat bar the net over a Cryo foe (Ryan, 16 October: on the bar,
		# never the die) through the forecast it reads (_forecast_for).
		_drag_over = over
		_refresh(false)


func _on_drag_ended(global_pos: Vector2) -> void:
	var i := _drag_from
	_drag_from = -1
	_drag_over = null
	_reboot_hover = false   # every way out of here refreshes, which dresses the control
	_aim.clear()
	Sound.hover(false)
	if i < 0:
		_refresh()
		return
	if _over_reboot(global_pos) and _do_reboot(i):
		return   # the die dropped on REBOOT: its machine's turn given
	var target = _drop_target_at(global_pos)
	if target is Foe and sk.needs_second(sk.mechs[i]) and sk.can_assign(i, target):
		_begin_second(i, target)
		return
	if target == null or not _use_die(i, target):
		Sound.play("die_drop")   # set back
	_refresh()


# ---------------------------------------------------------------- the commander's powers

## What each power's use sounds like, by its effect: a lock's click, a die's turn, a vent, a
## deflector's or a coil's hum as a component's (Sound.BLOWS); anything else confirms.
const POWER_SOUNDS := {"hold": "die_lock", "retask": "die_roll", "call": "die_roll", "heat_dump": "vent",
	"team_cooling": "vent", "shield_fill": "w_dish_shield", "team_regen": "w_dish_shield",
	"barrier_ward": "w_dish_shield", "primers": "w_dish_coil", "phase": "w_dish_coil", "team_cleanse": "w_dish_coil"}


## The machines the power in hand may land on now (Skirmish.power_aims), by index: none with no
## power in hand or one aimed at a Sprite (the Sprites light, _power_foes); every Frame in the fight
## for one over the whole team; and while a Decoy waits on its Frame, the Frames it may turn its
## Sprite on (Skirmish.lure_frames).
func _power_targets() -> Array:
	var out: Array = []
	if sk.state != Skirmish.State.ASSIGN:
		return out
	if not _power_wait.is_empty():
		return sk.lure_frames(int(_power_wait["slot"]), _power_wait["foe"])
	if _power_from < 0 or _power_from >= sk.powers.size():
		return out
	for i in range(sk.mechs.size()):
		if sk.power_aims(_power_from, i):
			out.append(i)
	return out


## The Sprites the power in hand may land on now (Skirmish.power_aims_foe): one aimed at a Sprite,
## a Decoy's first pick, or every Sprite in reach for one over the whole field; none for any other
## power.
func _power_foes() -> Array[Foe]:
	var out: Array[Foe] = []
	if _power_from < 0 or _power_from >= sk.powers.size() or sk.state != Skirmish.State.ASSIGN:
		return out
	for foe in sk.field_foes():
		if sk.power_aims_foe(_power_from, foe):
			out.append(foe)
	return out


## Whether power `k` has a use to make now: a machine or a Sprite it may land on, or for one aimed
## at nothing its use.
func _power_usable(k: int) -> bool:
	if sk.state != Skirmish.State.ASSIGN or k < 0 or k >= sk.powers.size():
		return false
	match Commander.target_of(sk.powers[k]):
		"":
			return sk.can_use_power(k)
		"foe", "lure", "field":
			for foe in sk.field_foes():
				if sk.power_aims_foe(k, foe):
					return true
			return false
	for i in range(sk.mechs.size()):
		if sk.power_aims(k, i):
			return true
	return false


## The slots as the fight stands: each up or dark, with a use to make or none, the one in hand lit.
func _refresh_powers() -> void:
	var assigning := sk.state == Skirmish.State.ASSIGN
	for k in range(mini(_power_views.size(), sk.powers.size())):
		var pv := _power_views[k]
		var dark := sk.power_dark_rounds(k)
		pv.armed = _power_from == k or int(_power_wait.get("slot", -1)) == k   # in hand, or a Decoy waiting on its Frame
		pv.can_drag = assigning and dark <= 0 and not Commander.target_of(sk.powers[k]).is_empty()   # one aimed at nothing is a tap's
		pv.show_power(sk.powers[k], dark, _power_usable(k))


## A tap on a slot: a power aimed at nothing (Recalibrate) is used while it may be, as a drop of it
## once was (a Swap waiting on its second target and a waiting Decoy go back first); any other, and
## one that may not be used now, is read (_read_power).
func _on_power_tapped(k: int) -> void:
	if _replay_shade.visible or _codex.is_open():
		return
	if Commander.target_of(sk.powers[k]).is_empty() and sk.state == Skirmish.State.ASSIGN and sk.can_use_power(k):
		if not _pending.is_empty():
			_cancel_second()
		_cancel_power_wait()
		use_power(k, -1)
		return
	_read_power(k)


## A power read, as a tap on a die reads the die: its readout opens, read again it closes, and a read
## of anything else moves it there.
func _read_power(k: int) -> void:
	if _replay_shade.visible or _codex.is_open():
		return
	if _pop == {"power": k}:
		_close_pop()
	else:
		_open_pop({"power": k})


## A power picked up: the aim rides the finger from its slot, as a die's does, and what it may land
## on lights (the machines and their dice, or the Sprites).
func _on_power_drag_started(k: int) -> void:
	if _replay_shade.visible or sk.state != Skirmish.State.ASSIGN:
		return
	if not _pending.is_empty():
		_cancel_second()   # a Swap waiting on its second target goes back to the tray first
	_cancel_power_wait()   # a Decoy waiting on its Frame is picked back up, to aim again or set back
	if _pop.has("die") or _pop.has("power"):
		_pop = {}
		_details.visible = false
	_power_from = k
	Sound.play("die_pick")
	_aim_power(_power_views[k].get_global_rect().get_center(), false)
	_refresh(false)


## The aim drawn from power `k`'s slot (the one in hand by default) to a global point, locked over
## somewhere it may land, or pinned on a waiting Decoy's Sprite (AimLayer).
func _aim_power(global_pos: Vector2, locked: bool, k: int = -1, pinned: bool = false) -> void:
	if k < 0:
		k = _power_from
	if k < 0 or k >= _power_views.size():
		_aim.clear()
		return
	var pv := _power_views[k]
	var inv := _aim.get_global_transform().affine_inverse()
	_aim.aim((inv * pv.get_global_transform()) * Rect2(Vector2.ZERO, pv.size), inv * global_pos, locked, Palette.HUD, pinned)


## Where the power in hand would land if let go at `global_pos`: the Sprite under it for one aimed
## at a Sprite, a Decoy's first pick or one over the whole field; the machine whose die or view is
## under it for one aimed at a Frame or over the whole team; each only where the power may land;
## else null.
func power_target_at(global_pos: Vector2):
	if _power_from < 0 or _power_from >= sk.powers.size():
		return null
	match Commander.target_of(sk.powers[_power_from]):
		"foe", "lure", "field":
			var foe := _foe_at(global_pos)
			return foe if foe != null and sk.power_aims_foe(_power_from, foe) else null
	for i in range(sk.mechs.size()):
		if _dice[i].get_global_rect().has_point(global_pos) or _mech_views[i].get_global_rect().has_point(global_pos):
			return i if sk.power_aims(_power_from, i) else null
	return null


## The Sprite whose view is under a global point, or null.
func _foe_at(global_pos: Vector2) -> Foe:
	for v in _view_foe.keys():
		if v.visible and v.get_global_rect().has_point(global_pos):
			return _view_foe[v]
	return null


func _on_power_drag_moved(global_pos: Vector2) -> void:
	if _power_from < 0:
		return
	var over = power_target_at(global_pos)
	Sound.hover(over != null)
	_aim_power(global_pos, over != null)


## A power let go: on somewhere it may land it lands, or first asks what it needs (Direct Order its
## component, a Decoy its Frame); anywhere else it goes back to its slot unused.
func _on_power_drag_ended(global_pos: Vector2) -> void:
	var k := _power_from
	var over = power_target_at(global_pos) if k >= 0 else null
	_power_from = -1
	_aim.clear()
	Sound.hover(false)
	if over == null:
		if k >= 0:
			Sound.play("die_drop")   # set back
		_refresh(false)
		return
	if over is Foe:
		if Commander.target_of(sk.powers[k]) == "lure":
			_begin_power_wait(k, over)
		else:
			use_power(k, -1, over)
		return
	if Commander.target_of(sk.powers[k]) == "team":
		use_power(k, -1)
	elif str(sk.powers[k].get("effect", "")) == "call":
		_refresh(false)
		_open_entry_chooser(k, int(over))
	else:
		use_power(k, int(over))


## A Decoy dropped on its Sprite (a Lure power's first pick): the aim stays pinned on the Sprite,
## tethered to the power's slot, the Frames it may turn the Sprite on light, and a tap on one's view
## or die lands it (_land_wait); a tap on nothing puts it back, and dragging the power again picks
## it back up.
func _begin_power_wait(k: int, foe: Foe) -> void:
	_power_wait = {"slot": k, "foe": foe}
	_pin_power_aim()
	Sound.play("die_drop")
	_refresh()


## The aim pinned on the waiting Decoy's Sprite, wherever the field now lays it; the Decoy put back
## if its Sprite has left the field.
func _pin_power_aim() -> void:
	if _power_wait.is_empty():
		return
	var fv := _foe_view_for(_power_wait["foe"])
	if fv == null:
		_cancel_power_wait()
		return
	_aim_power(fv.get_global_transform() * fv.drawing_rect().get_center(), true, int(_power_wait["slot"]), true)


## The waiting Decoy put back in its slot, unused.
func _cancel_power_wait() -> void:
	if _power_wait.is_empty():
		return
	_power_wait = {}
	if _drag_from < 0 and _power_from < 0 and _pending.is_empty():
		_aim.clear()


## A tap on nothing puts the waiting Decoy back, with a drop on nowhere's sound.
func _send_power_home() -> void:
	_cancel_power_wait()
	Sound.play("die_drop")
	_refresh(false)


## A tap on machine `i`'s view or die while a Decoy waits: it lands, turning its Sprite on that
## Frame, if it is one the Decoy may turn it on. True when the tap was the Decoy's; any other tap
## reads as ever, the Decoy still waiting.
func _land_wait(i: int) -> bool:
	if _power_wait.is_empty() or not sk.lure_frames(int(_power_wait["slot"]), _power_wait["foe"]).has(i):
		return false
	var k := int(_power_wait["slot"])
	var foe: Foe = _power_wait["foe"]
	_cancel_power_wait()
	if not use_power(k, i, foe):
		Sound.play("die_drop")
	return true


## Use power `k` on machine `i` (-1 for one aimed at nothing, at the whole team or at a Sprite) with
## what it asked (Direct Order's entry, the Sprite it is aimed at): the fight changes and the slot
## goes dark; a die it turned flips as a reroll's do. UNDO takes it back, back to the last roll (a
## power that draws is a roll of its own). False when it may not.
func use_power(k: int, i: int, choice = null) -> bool:
	if _replay_shade.visible or not sk.can_use_power(k, i, choice):
		_refresh(false)
		return false
	_flush_blows()   # whatever of the last spend is still landing lands first
	if not _pop.is_empty():
		_pop = {}
		_details.visible = false
	var was: int = sk.mechs[i].face_index if i >= 0 else -1
	var effect := str(sk.powers[k].get("effect", ""))
	if not sk.use_power(k, i, choice):
		_refresh(false)
		return false
	Sound.play(str(POWER_SOUNDS.get(effect, "confirm")))
	_refresh()
	if i >= 0 and is_inside_tree() and (effect == "retask" or effect == "call") and sk.mechs[i].face_index != was:
		var d := _dice[i]
		d.pivot_offset = d.size * 0.5
		d.scale = Vector2(0.15, 1.0)
		var tw := create_tween()
		tw.tween_property(d, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return true


## A power's readout, as a die's reads its entry: its name, its cooldown left while it is dark, its
## cooldown and whom it is aimed at as a component's costs and target read, then its own lines.
func _power_lines(k: int) -> Array:
	var p: Dictionary = sk.powers[k]
	var out: Array = [_hold_title(str(p.get("name", "")))]
	var dark := sk.power_dark_rounds(k)
	if dark > 0:
		out.append(EntryReadout.marked(EntryReadout.text_line("state", Templates.say("state.cooldown_left", {"n": dark})), [EntryReadout.mark("cooldown", Palette.INK, false)]))
	out.append(EntryReadout.cooldown_line(int(p.get("cooldown", 0))))
	var aim := Commander.target_of(p)
	if not aim.is_empty():
		out.append(EntryReadout.marked(EntryReadout.text_line("effect", Templates.say(str(Commander.TARGET_LINES[aim])), "attr"), [EntryReadout.mark("aim_any", Palette.HUD, false)]))
	for line in Commander.description(str(p.get("id", ""))).split("\n", false):
		out.append(EntryReadout.text_line("effect", line, "rule"))
	return out


## What a power asks before it lands, over the screen: a shade that takes every tap (one on the
## shade puts the power back unused, as CANCEL does) and a panel with the question and its answers.
func _build_chooser() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.visible = false
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close_chooser())
	add_child(shade)
	_chooser = shade
	_chooser_panel = HudPanel.new(20.0)
	_chooser_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_child(_chooser_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chooser_panel.add_child(col)
	_chooser_title = _tag("", 12, true)
	_chooser_title.custom_minimum_size = Vector2(300, 26)
	_chooser_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_chooser_title)
	_chooser_box = VBoxContainer.new()
	_chooser_box.add_theme_constant_override("separation", 14)
	col.add_child(_chooser_box)
	var cancel := HudButton.new("CANCEL", close_chooser)
	cancel.sound = "ui_back"
	cancel.custom_minimum_size = Vector2(0, 54)
	col.add_child(cancel)


## The chooser opened over machine `i` for power `k`, its question `title` and its answers `body`.
func _open_chooser(k: int, i: int, title: String, body: Control) -> void:
	for c in _chooser_box.get_children():
		_chooser_box.remove_child(c)   # gone now, not at the frame's end: the next question's answers stand alone
		c.queue_free()
	_chooser_for = {"slot": k, "mech": i}
	_chooser_title.text = "%s // %s" % [str(sk.powers[k].get("name", "")).to_upper(), title]
	_chooser_title.queue_redraw()
	_chooser_box.add_child(body)
	_chooser.visible = true
	var width := maxf(460.0, body.get_combined_minimum_size().x + 40.0)
	_chooser_panel.custom_minimum_size = Vector2(width, 0)
	_chooser_panel.size = Vector2(width, _chooser_panel.get_combined_minimum_size().y)
	_chooser_panel.position = Vector2((W - width) * 0.5, clampf(DIE_Y + DIE_SIZE * 0.5 - _chooser_panel.size.y * 0.5, 40.0, H - 40.0 - _chooser_panel.size.y))
	Sound.play("hold")


## Direct Order's question: the die's components as the fight has them, in its order, a tap on one
## choosing it; the one showing, a dark one and a blank are there, dimmed, and take no tap.
func _open_entry_chooser(k: int, i: int) -> void:
	var ms: Skirmish.MechState = sk.mechs[i]
	var pool := sk.power_choices(k, i)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 22)
	for at in range(ms.die.faces.size()):
		var f: Face = ms.die.faces[at]
		var sf := sk.shown_face(ms, f)
		var d := DieFaceView.new()
		d.animate = false
		d.can_drag = false
		d.slot = at + 1
		d.upgrades = Effects.steps_on(ms.unit, f)
		d.set_face(sf, sk.shown_number_text(ms, sf))
		var ok := pool.has(at) and sk.can_use_power(k, i, at)
		d.spent = not ok
		d.can_tap = ok
		if ok:
			d.tapped.connect(choose_power.bind(at))
		grid.add_child(d)
	_open_chooser(k, i, Templates.say("hud.power_pick"), grid)


## The chooser's answer: the power lands with it.
func choose_power(choice) -> void:
	if _chooser_for.is_empty():
		return
	var k := int(_chooser_for["slot"])
	var i := int(_chooser_for["mech"])
	close_chooser(false)
	use_power(k, i, choice)


## The chooser put away; the power it asked for goes back to its slot unused.
func close_chooser(set_back: bool = true) -> void:
	if _chooser == null or not _chooser.visible:
		return
	_chooser.visible = false
	_chooser_for = {}
	for c in _chooser_box.get_children():
		_chooser_box.remove_child(c)   # gone now, not at the frame's end: the next question's answers stand alone
		c.queue_free()
	if set_back:
		Sound.play("die_drop")
		_refresh(false)


## A Swap dropped on its first target (Ryan, 21 October): the crosshair stays pinned on that foe,
## tethered to the die in its tray, the second targets light (every other foe that moves, every
## empty slot), and a tap on one spends it; dragging the die again picks it back up; a tap reads
## it as ever.
func _begin_second(i: int, primary: Foe) -> void:
	_pending = {"mech": i, "primary": primary}
	_pin_aim()
	Sound.play("die_drop")
	_refresh()


## The crosshair pinned on the waiting Swap's first target, if one waits.
func _pin_aim() -> void:
	if _pending.is_empty():
		return
	var fv := _foe_view_for(_pending["primary"])
	if fv != null:
		_aim_at(fv.get_global_transform() * fv.drawing_rect().get_center(), true, true)


## The machine whose die is in hand, dragged or waiting on a Swap's second target; null with
## none. What the foes' views show as out of reach is read for it.
func _die_in_hand() -> Skirmish.MechState:
	var i: int = _drag_from if _drag_from >= 0 else int(_pending.get("mech", -1))
	return sk.mechs[i] if i >= 0 and i < sk.mechs.size() else null


## The second targets the Swap that waits may take, as the fight lists them for its machine
## (Skirmish.swap_targets: the foes that machine reaches, and the empty slots).
func _swap_seconds() -> Array:
	if _pending.is_empty():
		return []
	var m: Skirmish.MechState = sk.mechs[int(_pending["mech"])]
	return sk.swap_targets(_pending["primary"], sk.swap_carries(m), m)


## A tap on a slot while a Swap waits for its second target: the foe there, or the empty slot,
## if it is one the Swap may take. Any other tap leaves the Swap waiting.
func _on_slot_tapped(rank: int, col: int) -> void:
	if _pending.is_empty():
		return
	var foe := sk.foe_at(rank, col)
	var second = foe if foe != null else Vector2i(rank, col)
	if not _swap_seconds().has(second):
		return
	var i: int = _pending["mech"]
	var primary: Foe = _pending["primary"]
	_cancel_second()
	if not _use_die(i, primary, second):
		Sound.play("die_drop")
	_refresh()


## A tap on a twin slot's right-hand half while a Swap waits for its second target.
func _on_twin_tapped(rank: int, col: int) -> void:
	var twin: Foe = sk.twins.get(Vector2i(rank, col), null)
	if _pending.is_empty() or twin == null or not _swap_seconds().has(twin):
		return
	var i: int = _pending["mech"]
	var primary: Foe = _pending["primary"]
	_cancel_second()
	if not _use_die(i, primary, twin):
		Sound.play("die_drop")
	_refresh()


## A control laid where it now rests, its animations settled first when that moves it.
func _lay(c: Control, pos: Vector2, sz: Vector2) -> void:
	if c.size == sz and _home.get(c, Vector2(-1.0e9, 0.0)) == pos:
		return
	_settle(c)
	c.position = pos
	c.size = sz
	_home[c] = pos


## The pending Swap put back in the tray, unspent.
func _cancel_second() -> void:
	_pending = {}
	if _drag_from < 0:
		_aim.clear()


## A tap on nothing sets the waiting Swap back (Ryan, 30 October), with a drop on nowhere's sound:
## the crosshair lets go of its first target, the die unspent in its tray.
func _send_second_home() -> void:
	_cancel_second()
	Sound.play("die_drop")
	_refresh(false)


## Two drop targets the same (a Foe, a MechState, an empty slot's Vector2i, or null), compared by
## type first, since GDScript refuses == across an object and a vector.
static func _same_target(a, b) -> bool:
	if typeof(a) != typeof(b):
		return false
	return typeof(a) == TYPE_NIL or a == b


## What sits under a global point: a Foe, an empty slot as Vector2i(rank, column) (a Swap's
## second target), a MechState, or null.
func _drop_target_at(global_pos: Vector2):
	var hand := _die_in_hand()
	if hand != null and sk.spend_face(hand) != null and sk.spend_face(hand).lights:
		return _slot_at(global_pos)   # the lights aim at a slot, whatever stands in it (the Giant Sloth's)
	for v in _view_foe.keys():
		if v.visible and v.get_global_rect().has_point(global_pos):
			return _view_foe[v]
	for rank in range(2):
		for col in range(sk.columns):
			var sv: UnitView = _slot_views[rank][col]
			if sv != null and sv.visible and sk.foe_at(rank, col) == null and sv.get_global_rect().has_point(global_pos):
				return Vector2i(rank, col)
	for j in range(_mech_views.size()):
		if _mech_views[j].get_global_rect().has_point(global_pos):
			return sk.mechs[j]
	return null


## A slot's rect in global coordinates, whatever stands in it: where its views are laid (the lights
## stand over it, LightsLayer).
func _slot_global_rect(rank: int, col: int) -> Rect2:
	return get_global_transform() * Rect2(Vector2(_rank_x(rank, col) - SLOT_W * 0.5, FRONT_Y if rank == 0 else BACK_Y), slot_size)


## The slot under a global point, a Sprite's or an empty one; null off the formation.
func _slot_at(global_pos: Vector2):
	for rank in range(2):
		for col in range(sk.columns):
			if _slot_global_rect(rank, col).has_point(global_pos):
				return Vector2i(rank, col)
	return null


## The Giant Sloth's barrels lowered once its lights have fired (LIGHTS_FORM keyed off).
func _lower_barrels(i: int) -> void:
	if i < _mech_3d.size() and _mech_3d[i] != null:
		_mech_3d[i].key_form(LIGHTS_FORM, false)


## The lights standing over the slots and the wave the die in hand is held over (LightsLayer). While the
## enemy's turn replays, the layer keeps what it shows: the fight has burst them already, and the
## replay's last beat bursts them on screen (_play_bursts).
func _show_lights(aimed: Array[Vector2i]) -> void:
	if _lights == null or (_replay_shade != null and _replay_shade.visible):
		return
	var lit: Array[Vector2i] = []
	for rec in sk.lights:
		for s in rec["slots"]:
			if not lit.has(s):
				lit.append(s)
	_lights.show_lights(lit, aimed)


## A foe's blow this big or bigger lands as its family's heavy blow (a placeholder, like
## every number).
const HEAVY_DAMAGE := 20


## The sound of a component's use: by the weapon (ContentDB.sound_of: its shape, an energy
## barrel a laser, the Arsenal's a plasma, the label where content names one), a shield's
## deflector and a buff's coil. "" for none.
func _blow_sound(f: Face) -> String:
	if f == null or f.component.is_empty():
		return ""
	return Sound.blow(ContentDB.load_default().sound_of(f.component))


## The maker whose metal a machine is.
func _maker_of(ms: Skirmish.MechState) -> String:
	return ContentDB.load_default().maker_of(ms.unit.chassis_id)


## Each live machine's heat as a mark: 0 cool, 1 past three quarters, 2 over the cap (it will
## burn at the round's end).
func _heat_marks() -> Array:
	var out: Array = []
	for ms in sk.mechs:
		var m := 0
		if ms.alive() and ms.heat_max > 0:
			if ms.heat > ms.heat_max:
				m = 2
			elif ms.heat * 4 >= ms.heat_max * 3:
				m = 1
		out.append(m)
	return out


## Each machine's heat as the gauge holds it, to tell a spend that heated one.
func _heats() -> Array:
	var out: Array = []
	for ms in sk.mechs:
		out.append(ms.heat)
	return out


## The machines Jenny has warned are past three quarters heat (mech index -> true), each until it
## is seen back under (_heat_rearm).
var _heat_warned: Dictionary = {}


## A machine seen back under three quarters heat can be warned of it again: looked at as a
## round opens, once the machines have cooled, and after every spend.
func _heat_rearm() -> void:
	var marks := _heat_marks()
	for k in range(marks.size()):
		if int(marks[k]) == 0:
			_heat_warned.erase(k)


## Jenny on the heat a spend just added, one line for the spend (Ryan, 10 November: "The heat
## warning shouldn't fire every time, not anymore ... I think we only need to warn: -Every time
## we're overheating -The first time we reach over the warning threshold, but not again until
## we've got back under"). The overheat, every time: a spend that heats a machine and leaves it
## over its cap says so, whether it was over already or not. The warning, once: a machine past
## three quarters is warned the first time it gets there and not again until it has been seen
## back under, so a machine that stays hot, or comes down from an overheat to its cap, is not
## warned a second time. `before` is _heats() as the spend began.
func _heat_hook(before: Array) -> String:
	_heat_rearm()
	var marks := _heat_marks()
	var worst := 0
	for k in range(mini(before.size(), marks.size())):
		var m := int(marks[k])
		if m == 0:
			continue
		var first := not _heat_warned.has(k)
		_heat_warned[k] = true
		if m == 2 and (first or sk.mechs[k].heat > int(before[k])):
			worst = 2
		elif first:
			worst = maxi(worst, 1)
	return "overheat" if worst == 2 else ("heat_high" if worst == 1 else "")


## The chain a spend is heard in (Ryan, 8 and 9 October). The die is let go at once and the
## blow fires BLOW_AT after; the hit's flash, a kill and its death come where the blow lands
## (Sound.LAND). Nothing waits on Jenny (Ryan, 3 December: "Don't wait for Jenny on attack. It
## feels like lag"; until then the weapon held for her line). When she speaks on it:
##   a blow that does not kill: as the die is let go, confirming the input, over the machine's
##     turn and its fire;
##   a blow that kills: the foe's short death where the blow lands, her line right after it
##     (Ryan, 9 October: at the landing she was early and buried, the death being the
##     machine's then; a foe's own is under a second);
##   a buff (an Integrated shield or vent alike): as the die is let go, over the buff, the
##     same as a blow;
##   heat pushed past a mark: the warning in place of any of those, where the blow lands
##     (the damage applied), or after the death on a kill.
## The die that wins the fight has none of her.
const BLOW_AT := 0.08
const LIGHTS_FLASH := 0.15   # seconds into the round's end before the first light bursts, the replay's last beat
const BURST_SPAN := 1.8      # seconds the replay holds for the lights' burst before the round turns over (a placeholder, judged running)
const LIGHTS_FORM := "lights_up"   # the Giant Sloth's model's form for the lights: its four barrels raised (Ryan, 30 November: "just raise the 4 barrels as part of the animation")
const LIGHTS_RAISE := 0.5    # seconds its barrels take to raise before they fire
const AIM_HOLD := 0.35       # a machine that turned to fire holds its aim this long past the blow's landing
const PRE_LINE_AT := 0.1     # her line, just after the die's own sound
const AFTER_DEATH := 0.45   # her line, this long after a foe's death begins


## Spend die `i` on `target` (a Foe or a MechState). Returns whether the simulation accepted it.
## Its blows land a strike at a time (Ryan, 2 November: "flechette pod and other multistrikes need
## to clearly show the strikes in order, with individual ticks of damage. The damage animation is
## individual, but the damage is not - damage needs to be timed to the animation across the
## board"): each strike fires on its own beat, STRIKE_GAP apart, and its blows land with it, every
## foe it struck flashing, its gauge stepping down to what the blow left and the blow's number
## rising off it; a foe the spend killed is stood in for, gauge and all, until its killing blow
## lands, then dies; a last act lands its damage on the machines as it is named.
## The foes that got back up since the engine's returns stood at `n` (Skirmish.returned): what the
## screen plays as a fall and a rise.
func _risen_since(n: int) -> Array:
	var out: Array = []
	for r in sk.returned.slice(n):
		if str(r.get("how", "")) == "rises":
			out.append(r["foe"])
	return out


func _use_die(i: int, target, second = null) -> bool:
	_flush_blows()
	# Every foe's view and look before the die lands: a kill clears its slot at once, so the
	# death is played from what stood there (a stand-in dressed as its view).
	var was: Dictionary = {}
	var hp_before: Dictionary = {}
	for foe in sk.field_foes():
		hp_before[foe] = foe.hp
		var fv := _foe_view_for(foe)
		if fv != null:
			was[foe] = [fv, fv.look(), _home.get(fv, fv.position)]
	var returns_before := sk.returned.size()
	var spent: Face = sk.mechs[i].face()
	# The Enforcer ringing the field's target before the spend (a Sprite carrying Enforced, any Frame's):
	# the field's Suppress on it rings sparks across from that drone as it lands.
	var enforcer: Skirmish.MechState = null
	if _enforcers != null and EnforcerLayer.fires_field(spent) and target is Foe:
		enforcer = sk.drone_owner(target)
	var sealed_before := Effects.is_sealed(sk.mechs[i].unit)
	var heat_before := _heats()
	var booting_before: Array = sk.mechs.map(func(m: Skirmish.MechState) -> bool: return m.rebooting)
	var shields_before: Array = sk.mechs.map(func(m: Skirmish.MechState) -> int: return m.unit.shield)
	var breaks_from := sk.overheat_log.size()
	var ok := sk.assign(i, target, second)
	if ok:
		locked[i] = false
		if is_inside_tree():
			_undo_from = Time.get_ticks_msec() + int((BLOW_AT + 2.0) * 1000.0)   # until the blow's timing is known, below
	var blows: Array = sk.spend_blows.duplicate() if ok else []
	# The spend's own steps on its machine (Skirmish.spend_steps), a beat each in the order the engine
	# took them (Ryan, 20 December: "Petrel uses a corrupted face, gains shield from heat, those should
	# happen in order"): its price before it turns to fire, its heat and what the heat brings after its
	# hits, its gauges held meanwhile (_shown_gauges).
	var own := _own_steps(i) if ok and is_inside_tree() else []
	var price: Array = own.filter(func(st: Dictionary) -> bool: return PRICE_STEPS.has(str(st["kind"])))
	var paid: Array = own.filter(func(st: Dictionary) -> bool: return not PRICE_STEPS.has(str(st["kind"])))
	var lead := SPEND_BEAT * price.size()
	var own_break := paid.any(func(st: Dictionary) -> bool: return bool(st["broke"]))
	# What its gauges show as it turns to fire: as its work leaves them before its heat, or, where a
	# foe it felled struck it as it fell (a last act, before the heat in the engine's order), as that
	# act met them until the act lands (_land_last_act), then as the act left them (_after_acts).
	var met: Array = []
	for act in (sk.last_acts if ok else []):
		var k: int = (act["mechs"] as Array).find(i)
		if k >= 0 and k < (act["gauges"] as Array).size():
			met = act["gauges"][k]
			break
	var fires_hold: Array = (paid[0]["before"] as Array).duplicate() if not paid.is_empty() else []
	if not met.is_empty():
		fires_hold = [int(met[0]), int(met[1])] + (fires_hold.slice(2) if fires_hold.size() > 2 else [])
	var dead: Array = []
	# The foes the spend felled that got back up, as the engine says (its returns; the audit's
	# eleventh bug, 8 November: never inferred from a lost Undying, which a Purge takes too).
	var rose: Array = _risen_since(returns_before) if ok else []
	if ok:
		for foe in was.keys():
			if not foe.alive() or rose.has(foe):
				dead.append(foe)   # a foe that got back up dies on screen first, then stands again
	spend_played = {"dead": dead, "rose": rose}
	# The gauges the blows struck hold what they showed until each blow lands, and a machine a last
	# act struck its gauges until the act lands.
	if ok and is_inside_tree():
		for b in blows:
			var foe: Foe = b["foe"]
			if hp_before.has(foe) and not dead.has(foe) and foe.alive():
				_shown_hp[foe] = int(hp_before[foe])
			if str(b["kind"]) == "needle" and not _shown_needles.has(foe):
				_shown_needles[foe] = maxi(0, int(b["after"]) - 1)   # what it had before its first needle of the spend
		for act in sk.last_acts:
			var g: Array = act.get("gauges", [])
			for k in range(mini(g.size(), (act["mechs"] as Array).size())):
				if not _shown_gauges.has(int(act["mechs"][k])):
					_shown_gauges[int(act["mechs"][k])] = g[k]
	# The shields the spend's heat broke (Skirmish._overheat): each gauge holds what it showed until
	# the spend fires, then shatters (below).
	var heat_broke: Array[int] = []
	if ok:
		for e in sk.overheat_log.slice(breaks_from):
			# The spender's own heat shatters its shield on that heat's step (_land_spend_step).
			if bool(e["broke"]) and not heat_broke.has(int(e["mech"])) and not (int(e["mech"]) == i and own_break):
				heat_broke.append(int(e["mech"]))
		if is_inside_tree():
			for k in heat_broke:
				if k < shields_before.size() and not _shown_gauges.has(k):
					_shown_gauges[k] = [int(shields_before[k]), sk.mechs[k].unit.hull]
			if not price.is_empty():
				_shown_gauges[i] = (price[0]["before"] as Array).duplicate()   # as they stood before its first step
			elif not fires_hold.is_empty():
				_shown_gauges[i] = fires_hold.duplicate()
			if not met.is_empty() and not paid.is_empty():
				_after_acts[i] = (paid[0]["before"] as Array).duplicate()
	_refresh()
	if ok:
		Sound.play("die_spend")   # the console letting the die go; the component's own sound lands after
	# The fight decided by this die: nothing queued during it is said after (the win clears
	# Jenny's queue, so the last kill never gets a heat warning behind it).
	var won := ok and sk.outcome == Skirmish.Outcome.VICTORY
	if won:
		Sound.voice_clear()
	var blow := _blow_sound(spent)
	var heat_hook := _heat_hook(heat_before) if ok and not won else ""
	var quiet := won or not heat_hook.is_empty()   # nothing but the heat may take her line
	var fire_at := BLOW_AT + lead   # its price paid first, a beat a step
	# A machine turns onto what it fires at before its weapon fires (Ryan, 2 November: "make sure
	# that the turns or aims happen before the sound effects. It's part of the whole immersion
	# package"): the blow, its kick and its sound wait on the turn.
	var aim_view: UnitView = null
	if ok and target is Foe:
		aim_view = was[target][0] if was.has(target) else null
	var aim := _aim_plan(i, aim_view, spent)
	fire_at += float(aim[1])
	# A fixed weapon whose firing slice winds up before its blow (MechRig.fire_wind: the Buzzard's
	# cannon charging up its spine) plays it from the turn's end, the blow and its sound waiting on it.
	var wind := _fire_wind(i, spent) if ok and target is Foe else 0.0
	fire_at += wind
	for k in heat_broke:
		_overheat_shatter_at(fire_at, k)   # the heat comes as it fires, and the shield goes with it
	var landed := fire_at + Sound.lands(blow)   # where the first strike lands, from the die let go
	var strikes := _strikes_of(blows)
	var beats := _beats(blows)   # when each strike lands after the first: a Ricochet follows its shot fast
	if ok and target is Foe:
		var tv: UnitView = was[target][0] if was.has(target) else null
		var fallen := ""
		for foe in dead:
			fallen = ContentDB.load_default().faction_of_foe(foe.content_id)
		if not quiet:
			if dead.is_empty():
				Sound.claim_line("die_spent", PRE_LINE_AT)   # over the turn and the fire, which never wait on her
			else:
				var hook := "foe_down_" + fallen
				Sound.claim_line(hook if Sound.FAMILIES.has(fallen) else "foe_down", landed + _beat(beats, strikes - 1) + AFTER_DEATH)
		landed = fire_at + Sound.lands(blow)
		# A weapon that lunges (melee with nothing that crosses the field, read from the tags it was
		# fired with) lunges; anything else kicks back, a shotgun tagged melee among them.
		var fired = sk.last_roll.get("tags", [])
		var shape := str(ContentDB.load_default().components.get(spent.component, {}).get("shape", "")) if spent != null else ""
		var ranged := not MuzzleFlare.lunges(fired if fired is Array else [], shape)
		var cid := spent.component if spent != null else ""
		# The turn holds until the last strike has landed.
		_aim_before(i, aim, fire_at - BLOW_AT - wind, landed + _beat(beats, strikes - 1), cid)
		# The Magnetic Inversion Field's shot is its beam (EnforcerLayer.fire): from the prongs as it
		# fires, onto the Sprite as the shot lands, in place of a trail (_shoot_trail).
		if _enforcers != null and _enforcers.draws_shot(i, cid):
			_enforcers.fire(i, target, fire_at - BLOW_AT, landed)
		if wind > 0.0:
			_wind_up(i, ranged, cid, fire_at - BLOW_AT - wind)
		for k in range(strikes):
			# Each strike fires on its own beat: the machine kicks back (or lunges at the foe the
			# strike is aimed at) and the weapon sounds, so a burst reads as its strikes in order; a
			# fixed weapon its wind-up began plays its act once (_wind_up).
			# A Ricochet (the Skua's) is the shot striking again, no fire of its machine's: it lands
			# on its own quick beat with the blow's sound under it, quieter.
			if _is_ricochet(blows, k):
				Sound.play_after(fire_at + _beat(beats, k), blow, -9.0)
				continue
			_attack_at(fire_at - BLOW_AT + _beat(beats, k), _mech_views[i], _view_struck(blows, k, was, tv), ranged, BLOW_AT + Sound.lands(blow), cid, wind > 0.0)
			Sound.play_after(fire_at + _beat(beats, k), blow, 0.0 if k == 0 else -3.0)
	elif ok and target is Vector2i and spent != null:
		# The lights (the Giant Sloth's gun at two Charges): its barrels raise and all four fire, the
		# turrets aimed up over the foes, and the lights stand over their slots as the shot lands
		# (LightsLayer.hold), to burst as the round ends.
		var cid := spent.component
		var raised := i < _mech_3d.size() and _mech_3d[i] != null and is_inside_tree() and _mech_3d[i].key_form(LIGHTS_FORM, true)
		if raised:
			fire_at += LIGHTS_RAISE
		_attack_at(fire_at - BLOW_AT, _mech_views[i], null, true, BLOW_AT + Sound.lands(blow), cid)
		Sound.play_after(fire_at, blow, 0.0)
		landed = fire_at + Sound.lands(blow)
		if _lights != null:
			_lights.hold(sk.light_wave(target), landed)
		if raised:
			var lower := create_tween()
			lower.tween_interval(landed + 0.6)
			lower.tween_callback(_lower_barrels.bind(i))
	elif ok and spent != null:
		var vent := spent.kind == Face.Kind.VENT
		var effect := "vent" if vent else blow
		if spent.kind == Face.Kind.VENT or spent.kind == Face.Kind.SHIELD or spent.kind == Face.Kind.BUFF:
			var hook := "heat_vented" if vent else ("shield" if spent.kind == Face.Kind.SHIELD else "buff")
			if not quiet:
				Sound.claim_line(hook, PRE_LINE_AT)   # over the buff, which never waits on her
			if lead > 0.0:
				Sound.play_after(lead, effect, -3.0 if spent.kind == Face.Kind.BUFF else 0.0)   # once its price is paid
			else:
				Sound.play(effect, -3.0 if spent.kind == Face.Kind.BUFF else 0.0)
			landed = lead + Sound.lands(effect)
			# A fixed piece of equipment moves as it is used, with its slice of an act where the
			# model names one (Ryan's go of 3 November: the Puffin's Ionizer, the Giant Petrel's
			# boosters and uplink), starting with its sound.
			if i < _mech_3d.size() and _mech_3d[i] != null and is_inside_tree():
				if lead > 0.0:
					var used := create_tween()
					used.tween_interval(lead)
					used.tween_callback(_mech_3d[i].use.bind(spent.component))
				else:
					_mech_3d[i].use(spent.component)
	if ok and Effects.is_sealed(sk.mechs[i].unit) != sealed_before:
		# Its form shifts as the spend lands (Ryan, 2 November: "It also needs some highlight or
		# something when it is transforming").
		_form_shift_at(landed, i, not sealed_before)
	var ends := landed
	if ok:
		# Its own steps on the blows' clock (_spend_schedule), the undo opening after the last.
		var hits_end := landed + _beat(beats, strikes - 1)
		for b in blows:
			hits_end = maxf(hits_end, _blow_time(b, landed, beats))
		var steps_at := _spend_schedule(i, price, paid, fires_hold, hits_end, not sk.last_acts.is_empty())
		if not paid.is_empty():
			ends = maxf(ends, float(steps_at.back()[0]))
		var deaths := _land_blows(blows, landed, was, dead, hp_before, null, steps_at)
		for b in blows:
			ends = maxf(ends, _blow_time(b, landed, beats))
		for k in range(dead.size()):
			var at := float(deaths.get(dead[k], ends))
			ends = maxf(ends, at)
			Sound.play_after(at + 0.07 * k, "kill", -2.0 * k)
		# A reboot the spend brought on (the Whip Scorpion's Death Ray once it has fired, a Rage
		# spent at no heat, the Nemesis's): its vent sounds once the blows have landed.
		for k in range(mini(booting_before.size(), sk.mechs.size())):
			if sk.mechs[k].rebooting and not bool(booting_before[k]):
				Sound.play_after(ends, "vent", -3.0)
				break
	if not heat_hook.is_empty():
		Sound.say_after(ends + (AFTER_DEATH if not dead.is_empty() else 0.0), heat_hook)
	# No Enforcer reads the fight again before the blows have landed. The field's Suppress on a Sprite
	# carrying Enforced rings sparks across from its drone as it lands.
	if ok and _enforcers != null:
		_enforcers.hold(ends + 0.15)
		if enforcer != null and enforcer.alive() and (target as Foe).is_suppressed():
			_enforcers.zap(sk.mechs.find(enforcer), landed)
	# A split's halves step up where it fell (the Gel's, 25 October), and a foe getting back up
	# stands again in its slot (26 October), in once the deaths have landed.
	if ok:
		var stepped := 0
		for foe in sk.field_foes():
			if not was.has(foe) or rose.has(foe):
				_animate_arrival(_foe_view_for(foe), ends + 0.3)
				Sound.play_after(ends + 0.55 + 0.09 * stepped, "arrival", -3.0 * stepped)
				stepped += 1
	if ok and sk.outcome != Skirmish.Outcome.NONE:
		# Decided by this die: the fight ends once the last blow has landed and played.
		if is_inside_tree():
			var tw := create_tween()
			tw.tween_interval(ends + 0.75)
			tw.tween_callback(_show_outcome.bind(sk.outcome))
		else:
			_show_outcome(sk.outcome)
	if ok and is_inside_tree():
		# The undo opens once the last blow has landed and played out: a view mid-tween takes no
		# refresh well, and the die should be seen to land before it is taken back. _process opens
		# it, reading the same clock that shut it: a tween timed to the same moment ran on the
		# frames' deltas, which run a frame ahead of the clock, so it fired just short of the mark
		# and left the button shut for good (Ryan, 9 November: "skirmish undo, it doesn't work
		# anymore").
		_undo_from = Time.get_ticks_msec() + int((ends + UNDO_AFTER) * 1000.0)
		_undo_waiting = true
		_refresh_undo()
	return ok


const STRIKE_GAP := 0.24   # seconds between a spend's strikes, each its own flash, tick and number (Ryan, 2 November; a placeholder, judged running)
const SPEND_BEAT := 0.4    # seconds a spend's own step holds on its machine, its price before it turns to fire and its heat after its hits (Ryan, 20 December: "Petrel uses a corrupted face, gains shield from heat, those should happen in order"); a placeholder, judged running
const PRICE_AT := 0.05     # seconds from the die let go to its price's first step
const PRICE_STEPS := ["toll", "bite", "volatile"]   # a spend's steps paid before it fires (Skirmish.spend_steps); the rest land after its hits
const LAST_ACT_AFTER := 0.35   # seconds from a felled foe's death to its last act landing (_land_blows)
const RICOCHET_GAP := 0.09   # seconds from a shot to its Ricochet's strike, and from one to the next (the Skua's, 11 November): quicker than a strike follows a strike, so a long burst stays a burst; a placeholder, never judged running
const NEEDLE_GAP := 0.14   # seconds between Sonic Needles landing one on another's heels (the Echidna's volley off its bristle, 2 December): quicker than a strike follows a strike; a placeholder, not yet judged running
const NEEDLE_AFTER := 0.4   # seconds from the hit before it to a Sonic Needle going in, a spend's last strike or the blow it answers (Ryan, 3 December, of 0.24 and 0.06: "it can be a little more delayed after the hit"); judged running that day ("looks good")
const NEEDLE_IN := 0.06   # seconds a needle takes to drive into its Sprite (ShotTrail's NEEDLE), its bead flaring as it starts (Ryan, 3 December: "the spike is good")
const NEEDLE_SPOTS := [Vector2(0.4, 0.36), Vector2(0.62, 0.5), Vector2(0.45, 0.66)]   # where on a Sprite's body (its share across and down) its first, second and third needles go in, so they stand apart
const BOLT_FLIGHT := 0.12   # seconds the bolt's arcs take from the bristle to the conductors (ShotTrail.MIN_FLIGHT); a placeholder, not yet judged running
const NEEDLE_COLOUR := Color("4cbcff")   # a needle's streak, its ring and the bolt's arcs: electric blue, the beads' (Ryan, 2 December, of the first cut in amber: "the needle colour, the glows, the zaps, all need to be in an electric blue"); an effect, no meaning in play: unchecked, never on the tuner
var _shown_hp: Dictionary = {}       # Foe -> the HP its gauge shows while a spend's blows land
var _shown_needles: Dictionary = {}  # Foe -> the Sonic Needles its chip shows while a spend's needles land
var _shown_gauges: Dictionary = {}   # machine index -> [shield, hull] its gauges show until a last act lands on it, or [shield, hull, heat] through its spend's own steps
var _stand_ins: Dictionary = {}      # Foe -> the view standing in for it, killed by a spend, until its death plays
var _blows_tw: Tween = null          # the spend's blows as they land


## Machine `i`'s shield, broken by an overheat, shatters `t` seconds from now (Ryan, 9 December:
## "change overheat to blow the shield immediately on gain"): its gauge, held until then, drops to
## what the fight says, and the break is heard and seen as a blow's is. `held` false where no gauge
## was held (a round's start, its gauges already the fight's; the debug switch, which changes
## nothing).
func _overheat_shatter_at(t: float, i: int, held: bool = true) -> void:
	if not is_inside_tree() or i < 0 or i >= _mech_views.size():
		_shown_gauges.erase(i)
		return
	var tw := create_tween()
	tw.tween_interval(maxf(0.0, t))
	tw.tween_callback(func() -> void:
		if held:
			_shown_gauges.erase(i)
		Sound.play("shield_break")
		_mech_views[i].shatter_shield()
		if held:
			_refresh(false))


## Machine `i`'s form shifts `t` seconds from now: its view's burst, sealing or opening.
func _form_shift_at(t: float, i: int, sealing: bool) -> void:
	if not is_inside_tree() or i < 0 or i >= _mech_views.size():
		return
	var tw := create_tween()
	tw.tween_interval(maxf(0.0, t))
	tw.tween_callback(_mech_views[i].form_shift.bind(sealing))


## The strikes a spend's blows came in: one past the last strike any landed on, and one at least.
## What lands after them is no strike (AFTER_STRIKES): the machine fires once a strike, and a Mine's
## blast, a Chain's ping, a Sonic Needle and its bolt are no fire of its own. A Chain's ping
## was counted as one from the day it became a ping (24 November) to 2 December, so a Chain weapon
## fired a shot past its strikes, and the Echidna one more as its bolt fired.
static func _strikes_of(blows: Array) -> int:
	var n := 1
	for b in blows:
		if not AFTER_STRIKES.has(str(b["kind"])):
			n = maxi(n, int(b["strike"]) + 1)
	return n


const AFTER_STRIKES := ["mine", "chain", "needle", "bolt"]   # the blows a spend lands after its strikes, none a fire of its machine's (_strikes_of)


## When a blow lands, from the die let go: its strike's beat after the first strike lands.
static func _blow_time(b: Dictionary, landed: float, beats: Array[float]) -> float:
	return landed + _beat(beats, int(b["strike"]))


## When each beat of a spend lands, in seconds after its first strike, by its place in the spend: a
## strike STRIKE_GAP after the one before it, a Ricochet's RICOCHET_GAP (the Skua's: the shot
## striking again, quick on its heels), a Sonic Needle NEEDLE_AFTER past the hit before it and on
## another's heels NEEDLE_GAP (the Echidna's volley off its bristle). Every beat a blow landed on,
## and one past the last, for what lands after.
static func _beats(blows: Array) -> Array[float]:
	var last := _strikes_of(blows)
	for b in blows:
		last = maxi(last, int(b["strike"]) + 1)
	var out: Array[float] = [0.0]
	for k in range(1, last + 1):
		var gap := STRIKE_GAP
		if _is_ricochet(blows, k):
			gap = RICOCHET_GAP
		elif _is_needle(blows, k):
			gap = NEEDLE_GAP if _is_needle(blows, k - 1) else NEEDLE_AFTER
		out.append(out[k - 1] + gap)
	return out


## The beat of strike `k` (_beats), a strike past the list a STRIKE_GAP on for each place past it.
static func _beat(beats: Array[float], k: int) -> float:
	if beats.is_empty():
		return k * STRIKE_GAP
	if k < beats.size():
		return beats[maxi(0, k)]
	return beats[beats.size() - 1] + (k - beats.size() + 1) * STRIKE_GAP


## Is beat `k` of the spend a Sonic Needle's landing?
static func _is_needle(blows: Array, k: int) -> bool:
	for b in blows:
		if int(b["strike"]) == k and str(b["kind"]) == "needle":
			return true
	return false


## Is strike `k` of the spend a Ricochet's (its blow's kind)?
static func _is_ricochet(blows: Array, k: int) -> bool:
	for b in blows:
		if int(b["strike"]) == k and (str(b["kind"]) == "ricochet" or str(b["kind"]) == "again"):
			return true   # a Ricochet's, or the Beam Sword's hit again on the heels of its strike
	return false


## The view a strike is aimed at, for the attacker's lunge: its first blow's foe as the spend found
## it, else `fallback`.
func _view_struck(blows: Array, k: int, was: Dictionary, fallback) -> UnitView:
	for b in blows:
		if int(b["strike"]) != k:
			continue
		if str(b["kind"]) in ["strike", "ricochet", "again", "mine"]:
			var foe: Foe = b["foe"]
			if was.has(foe):
				return was[foe][0]
			return _foe_view_for(foe)
	return fallback


## The attacker's move for a strike, `t` seconds from now: `lands`, `cid` and `wound` as
## _animate_attack takes them (the shot's landing from the move, the component fired, a wind-up
## that began its act), the hit the blows' own (_land_blows).
func _attack_at(t: float, attacker: UnitView, aimed, ranged: bool, lands: float = 0.08, cid: String = "", wound: bool = false) -> void:
	if not is_inside_tree() or t <= 0.001:
		_animate_attack(attacker, aimed, ranged, false, lands, cid, wound)
		return
	var tw := create_tween()
	tw.tween_interval(t)
	tw.tween_callback(_animate_attack.bind(attacker, aimed, ranged, false, lands, cid, wound))


## The spend's blows, landing (the spend's doc above): a stand-in for every foe it killed, then
## every blow at its strike's beat, every death at its killing blow, every last act after its
## foe's death, and the gauges let go after the last. Returns Foe -> when each killed foe dies.
## Off the tree it all lands at once (the gauges already read the fight). `acts`, the last acts the
## kills brought: the spend's (the fight's last_acts) unless the caller gives a burst's.
func _land_blows(blows: Array, landed: float, was: Dictionary, dead: Array, hp_before: Dictionary, acts = null, extra: Array = []) -> Dictionary:
	var deaths := {}
	var last := landed
	# The death check (Ryan, 7 November: "check death(s)" once the hits
	# are done): every foe the spend killed dies after its last blow, so a later hit or shot on it
	# lands on its stand-in first and nothing it took is cut short ("Anything truncated confuses
	# the player").
	var beats := _beats(blows)
	var check := landed + _beat(beats, _strikes_of(blows) - 1)
	for b in blows:
		check = maxf(check, _blow_time(b, landed, beats))
	for foe in dead:
		deaths[foe] = check
	if not is_inside_tree():
		return deaths
	for foe in dead:
		if not was.has(foe):
			continue
		var si := UnitView.new()
		si.dress(was[foe][1])
		si.mouse_filter = Control.MOUSE_FILTER_IGNORE
		si.highlight = false
		si.bars = [[int(hp_before.get(foe, foe.hp_max)), foe.hp_max, Palette.HULL, int(hp_before.get(foe, foe.hp_max))]]
		si.position = was[foe][2]
		add_child(si)
		move_child(si, _pair_marks.get_index())   # among the foes, under the arrows and the readouts
		si.queue_refresh()
		_stand_ins[foe] = si
	var events: Array = []   # [time, callable], played in time order
	var count := {}
	for b in blows:
		var foe: Foe = b["foe"]
		var n := int(count.get(foe, 0))
		var at := _blow_time(b, landed, beats)
		events.append([at, _land_spend_blow.bind(b, n)])
		last = maxf(last, at)
		if str(b["kind"]) != "needle":
			count[foe] = n + 1   # a needle rises no number, so it moves none aside
			continue
		# A Sonic Needle goes into its Sprite as its machine's next bead flares (Ryan, 2 December: "is
		# there a way to actually incorporate the spines into when it applies Sonic Needle"), drawn
		# on the Sprite alone (_needle_pin), and the bolt it fires leaves the whole bristle for every
		# conductor as its beat comes, its chip letting go of what the bolt spent as it lands.
		events.append([maxf(0.0, at - NEEDLE_IN), _needle_pin.bind(int(b.get("by", -1)), str(b["status"]), foe, int(b.get("after", 1)) - 1, minf(NEEDLE_IN, at))])
		if int(b.get("left", -1)) >= 0:
			var bolt_at := landed + _beat(beats, int(b["strike"]) + 1)
			var struck: Array = []
			for ping in b.get("bolt", []):
				struck.append(ping[0])
			events.append([maxf(0.0, bolt_at - BOLT_FLIGHT), _bolt_arcs.bind(int(b.get("by", -1)), str(b["status"]), struck, minf(BOLT_FLIGHT, bolt_at))])
			events.append([bolt_at, _bolt_lands.bind(b)])
			last = maxf(last, bolt_at)
	for foe in dead:
		events.append([float(deaths[foe]) + 0.01, _stand_in_dies.bind(foe)])
		last = maxf(last, float(deaths[foe]))
	for act in (acts if acts != null else sk.last_acts):
		var at := float(deaths.get(act["foe"], last)) + LAST_ACT_AFTER
		events.append([at, _land_last_act.bind(act)])
		last = maxf(last, at)
	for e in extra:
		events.append(e)   # the spend's own steps on its machine (_use_die), [time, callable]
		last = maxf(last, float(e[0]))
	events.append([last + 0.05, _release_blows])
	events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_blows_tw = create_tween()
	var now := 0.0
	for e in events:
		if float(e[0]) > now:
			_blows_tw.tween_interval(float(e[0]) - now)
			now = float(e[0])
		_blows_tw.tween_callback(e[1])
	return deaths


## One blow landing: its foe's gauge steps down to what it left, the foe flashes and the blow's
## number rises off it, the `n`-th on that foe this spend set apart from the ones before; a Sonic
## Needle steps its foe's chip alone.
func _land_spend_blow(b: Dictionary, n: int) -> void:
	var foe: Foe = b["foe"]
	var v: UnitView = _stand_ins.get(foe, null)
	if v == null:
		v = _foe_view_for(foe)
	if str(b["kind"]) == "needle":
		# A needle is no hit: its Sprite neither flinches nor rises a number, its chip stepping up as
		# the needle goes in (_needle_pin draws it), so it never reads as another shot (Ryan, 2
		# December: "The 'needle' when it gets thrown, looks like another shot").
		if _shown_needles.has(foe):
			_shown_needles[foe] = int(b["after"])
			_restatus(foe)
		return
	var hp := maxi(0, int(b["hp"]))
	if _shown_hp.has(foe):
		_shown_hp[foe] = hp
	if v == null or not is_instance_valid(v):
		return
	if not v.bars.is_empty():
		var bar: Array = v.bars[0]
		bar[0] = hp
		if bar.size() >= 4:
			bar[3] = hp
		v.queue_redraw()
	_animate_hit(v)
	if int(b["taken"]) > 0 or bool(b.get("weapon", true)):
		_pop_damage(v, int(b["taken"]), n)   # equipment that deals nothing rises no 0 (Ryan, 23 November)


## The bolt a spend's needle fired has landed: its Sprite's chip lets go of the stacks it spent.
func _bolt_lands(b: Dictionary) -> void:
	var foe: Foe = b["foe"]
	if _shown_needles.has(foe):
		_shown_needles[foe] = int(b.get("left", 0))
		_restatus(foe)


## Where a status machine `mi` lays leaves it, on the screen (global): the next part its model names
## it leaving from, flared as it goes (MechView3D.emit: the Echidna's beads), else the middle of its
## view; null with no such machine.
func _emit_from(mi: int, sid: String):
	if mi < 0 or mi >= _mech_views.size():
		return null
	var v := _mech_views[mi]
	if mi < _mech_3d.size() and _mech_3d[mi] != null and v.sprite_at.size.x > 0.0:
		var px = _mech_3d[mi].emit(sid)
		if px is Vector2:
			return v.get_global_transform() * (v.sprite_at.position + px)
	return v.anchor_global()


## Every part a status leaves machine `mi` from, flaring at once (MechView3D.emit_all: the Echidna's
## whole bristle), on the screen (global); the middle of its view alone where its model names none.
func _emit_all_from(mi: int, sid: String) -> Array:
	var out: Array = []
	if mi < 0 or mi >= _mech_views.size():
		return out
	var v := _mech_views[mi]
	if mi < _mech_3d.size() and _mech_3d[mi] != null and v.sprite_at.size.x > 0.0:
		for px in _mech_3d[mi].emit_all(sid):
			out.append(v.get_global_transform() * (v.sprite_at.position + (px as Vector2)))
	if out.is_empty():
		out.append(v.anchor_global())
	return out


## The view a Sprite is drawn on now: a felled one's stand-in while its death waits, else its own.
func _drawn_as(foe: Foe) -> UnitView:
	var v: UnitView = _stand_ins.get(foe, null)
	if v != null and is_instance_valid(v):
		return v
	return _foe_view_for(foe) if foe != null else null


## A Sonic Needle machine `mi` lays in `target` (a Foe, or the view it is drawn on): the machine's
## next bead flares (_emit_from) and, on the Sprite alone, a needle drives in over `drive` seconds,
## stands and rings, then sinks away (ShotTrail's NEEDLE), pointing back toward the bead; nothing
## crosses the field (Ryan, 2 December: "Maybe the answer is an effect that only shows on the sprite
## when needle gets applied"). The `k`-th needle in a Sprite goes in at its own place on the body
## (NEEDLE_SPOTS), so a second and a third stand apart from the first.
func _needle_pin(mi: int, sid: String, target, k: int, drive: float) -> void:
	if not is_inside_tree():
		return
	var tv: UnitView = target if target is UnitView else _drawn_as(target)
	if tv == null or not is_instance_valid(tv):
		return
	var from = _emit_from(mi, sid)
	var body := tv.body_rect_global()
	var spot: Vector2 = NEEDLE_SPOTS[posmod(k, NEEDLE_SPOTS.size())]
	var at := body.position + body.size * spot
	var back := get_global_transform().affine_inverse()
	var pin := ShotTrail.make(ShotTrail.NEEDLE, back * (from if from is Vector2 else at + Vector2.DOWN), back * at, NEEDLE_COLOUR, 0.0, drive)
	pin.flight = maxf(0.01, drive)   # quicker than a shot's shortest flight (ShotTrail.MIN_FLIGHT): it only drives in
	add_child(pin)


## The bolt a machine's needles fire (the Echidna's Chain 2 on every conductor): its whole bristle
## flares (_emit_all_from) and an arc leaves it for each of `targets` (Foes, or the views they are
## drawn on), the bristle's parts shared out among them, landing `flight` seconds from now.
func _bolt_arcs(mi: int, sid: String, targets: Array, flight: float) -> void:
	if not is_inside_tree():
		return
	var froms := _emit_all_from(mi, sid)
	if froms.is_empty():
		return
	var back := get_global_transform().affine_inverse()
	for k in range(targets.size()):
		var tv: UnitView = targets[k] if targets[k] is UnitView else _drawn_as(targets[k])
		if tv == null or not is_instance_valid(tv):
			continue
		var from: Vector2 = froms[((k * froms.size()) / maxi(1, targets.size())) % froms.size()]
		add_child(ShotTrail.make(ShotTrail.BOLT, back * from, back * tv.anchor_global(), NEEDLE_COLOUR, 0.0, flight))


## A blow's number rising off the unit it struck, in ink on a dark edge (a blow that did nothing in
## grey), each after the first on that unit set a little aside so a burst's numbers stand apart.
func _pop_damage(v: UnitView, taken: int, n: int) -> void:
	_pop_number(v, str(taken), Palette.INK if taken > 0 else Palette.MUTED, n)


## A number rising off a unit as _pop_damage's does, `text` in `col`: what a Sprite's own turn's end
## stood up (_land_tick).
func _pop_number(v: UnitView, text: String, col: Color, n: int) -> void:
	var l := Hud.label(text, 40, col, Hud.mono())
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(Palette.BG, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(120.0, 52.0)
	var d := v.drawing_rect()
	var base: Vector2 = v.position if _stand_ins.values().has(v) else _home.get(v, v.position)
	var at := base + Vector2(d.get_center().x - 60.0 + float(n % 3 - 1) * 20.0, d.position.y - 16.0 - (n % 6) * 8.0)   # a long burst's numbers (a Ricochet's) start again from the foot
	l.position = at
	add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", at.y - 34.0, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.5)
	tw.set_parallel(false)
	tw.tween_callback(l.queue_free)


## A killed foe's stand-in dies at the spend's death check, after its last blow: its marks go,
## its drawing flashes, drops and fades in the red-red, and it is gone.
func _stand_in_dies(foe: Foe) -> void:
	var si: UnitView = _stand_ins.get(foe, null)
	if si == null or not is_instance_valid(si):
		return
	si.bars = []
	si.statuses = []
	si.intent_kind = ""
	si.breathe = false
	si.queue_redraw()
	# Bound to the stand-in, not the screen: a flush of the blows (`_flush_blows`) that frees it
	# mid-fade kills its fade with it, where the fade's end used to free it a second time.
	var tw := si.create_tween()
	tw.tween_property(si, "modulate", Color(2.0, 1.2, 1.2), 0.06)
	tw.tween_property(si, "modulate", Color(Palette.LOSS_DIM, 1.0), 0.12)
	tw.set_parallel(true)
	tw.tween_property(si, "modulate", Color(Palette.LOSS_DIM, 0.0), 0.4)
	tw.tween_property(si, "position:y", si.position.y + 16.0, 0.4).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		if _stand_ins.get(foe, null) == si:
			_stand_ins.erase(foe)
		si.queue_free())


## A last act lands (15 October): named on the plaque after its foe's death, and the machines it
## struck take it now, their gauges let go to what it left (its killer's short of its spend's heat,
## which lands after it: _use_die).
func _land_last_act(act: Dictionary) -> void:
	_announce(str(act["name"]))
	for mi in act["mechs"]:
		if int(mi) >= 0 and int(mi) < _mech_views.size():
			if _after_acts.has(int(mi)):
				_shown_gauges[int(mi)] = _after_acts[int(mi)]   # its spend's heat still to land (_use_die)
			else:
				_shown_gauges.erase(int(mi))
			_animate_hit(_mech_views[int(mi)], 0.1)
	_refresh(false)


## The spend's blows have all landed: the gauges read the fight again.
func _release_blows() -> void:
	_blows_tw = null
	_spend_lights_out()
	_after_acts.clear()
	_shown_hp.clear()
	_shown_needles.clear()
	_shown_gauges.clear()
	_refresh(false)


## Every blow still waiting lands at once (a new spend, the turn's end): the gauges read the fight
## and the stand-ins go.
func _flush_blows() -> void:
	if _blows_tw != null and _blows_tw.is_valid():
		_blows_tw.kill()
	_blows_tw = null
	_spend_lights_out()
	_after_acts.clear()
	var lagged := not _shown_hp.is_empty() or not _shown_gauges.is_empty() or not _shown_needles.is_empty()
	_shown_hp.clear()
	_shown_needles.clear()
	_shown_gauges.clear()
	for foe in _stand_ins.keys():
		var si = _stand_ins[foe]
		if is_instance_valid(si):
			si.queue_free()
	_stand_ins.clear()
	if lagged:
		_refresh(false)


var _spend_lit := false   # a spend's own step has lit its machine (_land_spend_step), until its light goes
var _after_acts := {}   # machine index -> its gauges as a last act that struck it left them, its spend's heat still to land (_use_die, _land_last_act)


## When a spend's own steps land on its machine `i` (_use_die), [[seconds from the die let go, callable],
## ...] on the blows' clock (_land_blows), so a new spend lands what is left of them at once
## (_flush_blows): its price a beat a step, then its turn to fire with its gauges as `fires_hold` has
## them; its heat and what the heat brings a beat a step after its last hit (`hits_end`) and after any
## last act (`acts`), which came before its heat; its light going once the last is read.
func _spend_schedule(i: int, price: Array, paid: Array, fires_hold: Array, hits_end: float, acts: bool) -> Array:
	var out: Array = []
	for k in range(price.size()):
		out.append([PRICE_AT + SPEND_BEAT * k, _land_spend_step.bind(i, price[k])])
	if not price.is_empty():
		out.append([SPEND_BEAT * price.size(), _spend_fires.bind(i, fires_hold)])
	var t := hits_end + (LAST_ACT_AFTER if acts else 0.0)
	for st in paid:
		t += SPEND_BEAT
		out.append([t, _land_spend_step.bind(i, st)])
	if not paid.is_empty():
		out.append([t + SPEND_BEAT * 0.8, _spend_lights_out])
	return out


## Machine `i`'s own steps of the spend just made (Skirmish.spend_steps), in order, heat after heat one
## step (the Incinerator's with the spend's first hit and the spend's own climb, one climb).
func _own_steps(i: int) -> Array:
	var out: Array = []
	for st in sk.spend_steps:
		if int(st["mech"]) != i:
			continue
		var last: Dictionary = out.back() if not out.is_empty() else {}
		if str(st["kind"]) == "heat" and str(last.get("kind", "")) == "heat":
			last["n"] = int(last["n"]) + int(st["n"])
			last["after"] = st["after"]
			last["broke"] = bool(last["broke"]) or bool(st["broke"])
			continue
		out.append((st as Dictionary).duplicate(true))
	return out


## One of a spend's own steps landing on its machine `i` (Skirmish.spend_steps; Ryan, 20 December:
## "Petrel uses a corrupted face, gains shield from heat, those should happen in order"): the machine
## lit in the colour of what acts, the cause flaring (Corrupted's chip; what has no chip of its own, a
## passive or a printed Volatile, its name rising off the machine; the Overheated chip as the heat
## first passes the maximum), its gauges stepping to what the step left with the number each moved
## rising off it (_step_gauges), held there until the next step or the spend's end.
func _land_spend_step(i: int, st: Dictionary) -> void:
	if i < 0 or i >= _mech_views.size():
		return
	var mv := _mech_views[i]
	var kind := str(st["kind"])
	var cause := str(st["cause"])
	var was: Array = st["before"]
	var now: Array = st["after"]
	_spotlight(mv, _spend_step_colour(kind))
	_spend_lit = true
	_shown_gauges[i] = now.duplicate()
	var broke := bool(st["broke"])
	_step_gauges(mv, was, now, kind == "heat", broke)
	if kind == "bite":
		mv.spend_chip(status_glyph("corrupted"), "")
	elif kind == "heat" and i < sk.mechs.size() and int(was[2]) <= sk.mechs[i].heat_max and int(now[2]) > sk.mechs[i].heat_max:
		mv.spend_chip("heat", "")   # the Overheated chip, as the gauge first passes its maximum
	elif not cause.is_empty() and (kind == "heat_gain" or kind == "volatile"):
		mv.rise_word(cause, _spend_step_colour(kind))   # what has no chip of its own names itself: a passive (the Hardlight Generator, the Tithe Coupling), a printed Volatile
	var maker := _maker_of(sk.mechs[i]) if i < sk.mechs.size() else ""
	match kind:
		"toll":
			Sound.play("shield_hit", -6.0)
		"bite", "volatile":
			Sound.play(Sound.struck("hit", maker) if int(now[1]) < int(was[1]) else "shield_hit", -4.0)
		"heat":
			Sound.play("overheat", -6.0)
		"heat_gain":
			Sound.play("w_dish_shield", -4.0)
	if broke:
		Sound.play("shield_break")


## The light on a machine for a step of its own spend (_land_spend_step): the colour of what acts, the
## gauge a price comes off or the heat's, Corrupted's chip's for its bite.
static func _spend_step_colour(kind: String) -> Color:
	match kind:
		"bite":
			return _chip_colour("corrupted")
		"volatile":
			return Palette.HULL
		"heat":
			return Palette.HEAT
	return Palette.SHIELD   # a shield cost, and a shield the heat stood up


## Machine `i` turns to fire, its price paid (_use_die): its light goes and its gauges stand as the
## spend's work leaves them before its heat (`held`), or as the fight has them where nothing waits.
func _spend_fires(i: int, held: Array) -> void:
	_spend_lights_out()
	if held.is_empty():
		_shown_gauges.erase(i)
	else:
		_shown_gauges[i] = held.duplicate()
	_refresh(false)


## The light a spend's own step put on its machine goes (_land_spend_step).
func _spend_lights_out() -> void:
	if _spend_lit:
		_spend_lit = false
		_spotlight(null)


# ---------------------------------------------------------------- filler animation
# Nothing here changes state. It makes the exchange readable: who struck, who was struck.

## A weapon that lunges (MuzzleFlare.lunges: melee with nothing that crosses the field) lunges the
## attacker at the target; anything else kicks it back, a shotgun tagged melee among them. The target
## flashes and shakes a beat later, when the blow lands. `cid`, the component that struck, flares a
## burn weapon's fire on its mount.
func _animate_attack(attacker: UnitView, target: UnitView, ranged: bool, hit: bool = true, lands: float = 0.08, cid: String = "", wound: bool = false) -> void:
	if not is_inside_tree() or attacker == null:
		return
	_settle(attacker)
	var origin: Vector2 = _home.get(attacker, attacker.position)
	var mi := _mech_views.find(attacker)
	if mi >= 0 and mi < _mech_3d.size() and _mech_3d[mi] != null and not wound:
		_mech_3d[mi].strike(ranged, cid)   # the weapon that fired kicks and flares, its aim already turned (_aim_before); a fixed one fires with its act, unless its wind-up began it (_wind_up)
	if mi >= 0 and ranged and target != null and not cid.is_empty():
		_shoot_trail(mi, target, cid, lands)
	var tw := _track(attacker, create_tween())
	if ranged or target == null:
		var kick := Vector2(0.0, 8.0) if attacker in _mech_views else Vector2(0.0, -8.0)
		tw.tween_property(attacker, "position", origin + kick, 0.05).set_ease(Tween.EASE_OUT)
		tw.tween_property(attacker, "position", origin, 0.18).set_ease(Tween.EASE_OUT)
	else:
		var dir := (target.anchor_global() - attacker.anchor_global()).normalized()
		tw.tween_property(attacker, "position", origin + dir * 18.0, 0.09).set_ease(Tween.EASE_OUT)
		tw.tween_property(attacker, "position", origin, 0.16).set_ease(Tween.EASE_IN_OUT)
	if target != null and hit:
		_animate_hit(target, lands)


## A shot crossing the field (ShotTrail): from the muzzle of the weapon machine `mi` fired, as
## its view projects it, to the middle of what it fired at, landing `lands` seconds from now as
## the blow's sound says it lands.
func _shoot_trail(mi: int, target: UnitView, cid: String, lands: float) -> void:
	var db := ContentDB.load_default()
	var c: Dictionary = db.components.get(cid, {})
	var k := maxi(ShotTrail.kind_for(c), ShotTrail.TRACER)   # fired as a gun though its own tags lunge (the drum's shot): a tracer
	if not is_inside_tree() or (_enforcers != null and _enforcers.draws_shot(mi, cid)):
		return   # the field's beam is its shot (EnforcerLayer.fire)
	var v := _mech_views[mi]
	var from := v.anchor_global()
	if mi < _mech_3d.size() and _mech_3d[mi] != null and v.sprite_at.size.x > 0.0:
		from = v.get_global_transform() * (v.sprite_at.position + _mech_3d[mi].muzzle_px(cid))
	var tags = c.get("tags", [])
	var look: String = MuzzleFlare.looks_for(tags if tags is Array else [], str(c.get("shape", "")))[0]
	var back := get_global_transform().affine_inverse()
	add_child(ShotTrail.make(k, back * from, back * target.anchor_global(), MuzzleFlare.colour(look), 0.0, lands))


## How machine `i` turns to fire at `target`: [degrees to its left, the seconds the turn takes],
## the seconds nought when it fires where it points (no joint turns for the weapon spent, or the
## gun already points at the foe). The turn is the foe's bearing less where the gun points as
## built (MechView3D.aim_rest: a gun house built facing aft swings from there).
func _aim_plan(i: int, target: UnitView, spent: Face) -> Array:
	if target == null or spent == null or i < 0 or i >= _mech_3d.size() or _mech_3d[i] == null:
		return [0.0, 0.0]
	var deg := wrapf(_aim_turn(i, target) - _mech_3d[i].aim_rest(spent.component), -180.0, 180.0)
	if absf(deg) < 1.0 or _mech_3d[i].aim_joint_for(spent.component).is_empty():
		return [deg, 0.0]
	return [deg, MechRig.AIM_UP]


## Start machine `i`'s turn so it ends as its weapon fires (`attack_at` seconds from now) and holds
## until the blow has landed and a beat after.
func _aim_before(i: int, aim: Array, attack_at: float, landed: float, cid: String) -> void:
	if float(aim[1]) <= 0.0 or not is_inside_tree():
		return
	var view: MechView3D = _mech_3d[i]
	var start := maxf(0.0, attack_at - float(aim[1]))
	# Held until the blow has landed and its firing slice has played out, a beat after either (Ryan,
	# 3 November: the Buzzard's cannon "turns back before the hit is complete").
	var hold := maxf(0.0, maxf(landed, attack_at + view.fire_span(cid)) + AIM_HOLD - attack_at)
	if start <= 0.0:
		view.aim_at(cid, float(aim[0]), hold)
		return
	var tw := create_tween()
	tw.tween_interval(start)
	tw.tween_callback(_aim_view.bind(view, cid, float(aim[0]), hold))


## How long machine `i`'s spend winds up before its blow (MechView3D.fire_wind), nought with no 3D.
func _fire_wind(i: int, spent: Face) -> float:
	if spent == null or i < 0 or i >= _mech_3d.size() or _mech_3d[i] == null:
		return 0.0
	return _mech_3d[i].fire_wind(spent.component)


## Start machine `i`'s firing slice `at` seconds from now, its wind-up playing before the blow lands
## (the blow's kick, flash and landing come at the blow, _animate_attack told it is wound).
func _wind_up(i: int, ranged: bool, cid: String, at: float) -> void:
	if i < 0 or i >= _mech_3d.size() or _mech_3d[i] == null or not is_inside_tree():
		return
	if at <= 0.0:
		_mech_3d[i].strike(ranged, cid)
		return
	var tw := create_tween()
	tw.tween_interval(at)
	tw.tween_callback(_strike_view.bind(_mech_3d[i], ranged, cid))


func _strike_view(view: MechView3D, ranged: bool, cid: String) -> void:
	if is_instance_valid(view):
		view.strike(ranged, cid)


func _aim_view(view: MechView3D, cid: String, deg: float, hold: float) -> void:
	if is_instance_valid(view):
		view.aim_at(cid, deg, hold)


## How far machine `i` turns to its left to face `target` across the floor: the bearing from its
## hex to the foe's feet (the floor's camera run backward from the screen), less the turn it
## already stands at toward the middle.
func _aim_turn(i: int, target: UnitView) -> float:
	var origin: Vector2 = _home.get(target, target.position)
	var feet := origin + Vector2(target.size.x * 0.5, target.feet_y if target.feet_y >= 0.0 else target.size.y * 0.5)
	var below: float = feet.y - float(_cam.horizon)
	if below <= 1.0:
		return 0.0
	var z: float = float(_cam.focal) * float(_cam.height) / below
	var x: float = (feet.x - W * 0.5) * z / float(_cam.focal)
	var bearing := rad_to_deg(atan2(x - _slot_hex_x(_mech_slot(i)), z - float(_cam.depth)))   # to the right, as the floor's x runs
	return -bearing - _mech_turn(i)


## A foe dies: a ghost of its drawing, where it stood, flashes, drops and fades, in the
## enemy's colour. The slot itself is already empty (a kill clears it at once), so the ghost
## stands in for the foe until the blow lands (`lands`), then goes.
func _animate_death(v: UnitView, tex: Texture2D, frame: Rect2, flip: bool, lands: float = 0.0, home = null) -> void:
	if not is_inside_tree() or v == null or tex == null:
		return
	var ghost := TextureRect.new()
	ghost.texture = tex
	ghost.flip_h = flip
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_SCALE
	ghost.texture_filter = v.texture_filter
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.position = (home if home is Vector2 else _home.get(v, v.position)) + frame.position   # where the view stood as it died: a pair's view may since rest elsewhere
	ghost.size = frame.size
	add_child(ghost)
	var tw := create_tween()
	if lands > 0.0:
		tw.tween_interval(lands)
	tw.tween_property(ghost, "modulate", Color(2.0, 1.2, 1.2), 0.06)
	tw.tween_property(ghost, "modulate", Color(Palette.LOSS_DIM, 1.0), 0.12)
	tw.set_parallel(true)
	tw.tween_property(ghost, "modulate", Color(Palette.LOSS_DIM, 0.0), 0.4)
	tw.tween_property(ghost, "position:y", ghost.position.y + 16.0, 0.4).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(ghost.queue_free)


## What a control looks like at rest: an empty foe slot sits faint, everything else plain.
func _rest_modulate(v: Control) -> Color:
	if v is UnitView and v.is_enemy and not _view_foe.has(v) and not _stand_ins.values().has(v):
		return Color(1, 1, 1, 0.3)
	return Color.WHITE


## The struck unit flashes bright, then shakes side to side and settles. A machine drawn in 3D
## takes the blow on its model instead (the to-do's hit reaction, on Ryan's go of 3 November):
## `kind` "hull" or "block" shoves it back and flashes its hull in heat's colour, the
## armour's block at half (MechView3D.hit), "shield" ripples its shield in the shield's blue and
## moves nothing, "none" nothing at all (a shield that broke taking the whole blow, its shatter
## being the only mark); `side`, -1 to 1, where across the screen the blow came from.
func _animate_hit(v: UnitView, delay: float = 0.0, kind: String = "hull", side: float = 0.0) -> void:
	if not is_inside_tree() or v == null:
		return
	var mi := _mech_views.find(v)
	if mi >= 0 and mi < _mech_3d.size() and _mech_3d[mi] != null:
		if kind == "none":
			return
		if delay <= 0.0:
			_hit_machine(mi, kind, side)
		else:
			var hw := create_tween()
			hw.tween_interval(delay)
			hw.tween_callback(_hit_machine.bind(mi, kind, side))
		return
	_settle(v)
	var origin: Vector2 = _home.get(v, v.position)
	var tw := _track(v, create_tween())
	tw.tween_interval(delay)
	tw.tween_property(v, "modulate", Color(1.8, 1.4, 1.4), 0.04)
	tw.tween_property(v, "modulate", _rest_modulate(v), 0.22)
	var shake := _track(v, create_tween())
	shake.tween_interval(delay)
	for k in range(4):
		var dx := (5.0 - k * 1.2) * (1.0 if k % 2 == 0 else -1.0)
		shake.tween_property(v, "position", origin + Vector2(dx, 0.0), 0.035)
	shake.tween_property(v, "position", origin, 0.05)


## What took a blow on a machine, for its reaction (_animate_hit): a shield that held ("shield",
## its ripple), a shield that broke taking it all ("none": its shatter is the only mark), the hull
## ("hull": a jolt and heat's flash) or the armour turning it on the bare hull ("block", at half).
static func blow_took(held: bool, broke: bool, through: int) -> String:
	if held:
		return "shield"
	if broke and through <= 0:
		return "none"
	return "hull" if through > 0 else "block"


func _hit_machine(mi: int, kind: String, side: float) -> void:
	if mi < 0 or mi >= _mech_views.size():
		return
	if kind == "shield":
		_mech_views[mi].ripple_shield()
	elif mi < _mech_3d.size() and is_instance_valid(_mech_3d[mi]):
		_mech_3d[mi].hit(kind, side)


## Where across the screen `from` stands from `to`, -1 (far left) to 1 (far right): the side a blow
## came from, for the struck machine's flash and the way it is shoved.
func _side_of(from: Control, to: Control) -> float:
	if from == null or to == null:
		return 0.0
	var a: Vector2 = _home.get(from, from.position) + from.size * 0.5
	var b: Vector2 = _home.get(to, to.position) + to.size * 0.5
	return clampf((a.x - b.x) / (W * 0.4), -1.0, 1.0)


## The hit debug switch's beat (HIT_DEBUG): the next machine takes the next kind of blow, and every
## fifth beat one is lost and lit again two seconds later.
func _hit_debug() -> void:
	var i := _hit_debug_n % _mech_views.size()
	_hit_debug_n += 1
	if _hit_debug_n % 5 == 0 and i < _mech_3d.size() and _mech_3d[i] != null:
		_mech_3d[i].lose()
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_mech_3d[i]):
				_mech_3d[i].revive())
		return
	var k: Array = HIT_DEBUG_KINDS[_hit_debug_n % HIT_DEBUG_KINDS.size()]
	_animate_hit(_mech_views[i], 0.0, str(k[0]), float(k[1]))


func _death_debug() -> void:
	var i := _death_debug_n % _mech_3d.size()
	_death_debug_n += 1
	var view: MechView3D = _mech_3d[i]
	if view == null or view.rig == null:
		_death_debug_at = _fight_t + 0.1
		return
	view.lose()
	var dies := float(view.rig.forms[MechRig.DEATH]["duration"]) if view.rig.forms.has(MechRig.DEATH) else MechRig.COLLAPSE_AT + MechView3D.LAND
	var lies := dies + MechRig.IMPACT_S + DEATH_DEBUG_LIE
	_death_debug_at = _fight_t + lies + 0.6   # stood again a moment before the next goes
	var tw := create_tween()
	tw.tween_interval(lies)
	tw.tween_callback(func() -> void:
		if is_instance_valid(view):
			view.revive())


## What the replay needs before the sim runs the enemy's turn: every field foe's view now (a
## slot an arrival takes afterwards, a summon's, must never lunge as if it had struck), and every
## mech's shield, hull and heat as they stand, for the gauges to wind back to.
func _before_enemy_turn() -> Dictionary:
	var views: Dictionary = {}
	var looks: Dictionary = {}   # each foe's view, look and place, for a stand-in where the lights' burst kills it (_play_bursts)
	for foe in sk.field_foes():
		var fv := _foe_view_for(foe)
		views[foe] = fv
		if fv != null:
			looks[foe] = [fv, fv.look(), _home.get(fv, fv.position)]
	var gauges: Array = []
	for ms in sk.mechs:
		gauges.append([ms.unit.shield, ms.unit.hull, ms.heat])
	return {"views": views, "looks": looks, "gauges": gauges}


## Seconds between the enemy's blows: the ENEMY PACE setting divides the beat, so its top
## is the old instant replay.
func _enemy_beat() -> float:
	return ENEMY_BEAT / clampf(float(Settings.display.get("enemy_pace", 1.0)), 0.1, 10.0)


## The enemy's turn the sim just resolved, replayed a beat a step: first the player's turn's end,
## a machine at a time (_land_end_step), then the foes, one blow a beat: the foe lunges down at its
## mech, and as the blow lands the mech's shield and hull step down to what it left, a broken shield
## shattering, and each foe's own turn's end ticks on it after its move (_land_tick). Then `then`
## runs: the next round, or the outcome. Off the tree (tests, headless) it all happens at once.
func _play_enemy_turn(before: Dictionary, then: Callable) -> void:
	var steps := _replay_steps(before)
	var hits: Array = []
	_drain_landed = 0
	_drain_pending = 0
	for st in steps:
		if not (st["blow"] as Array).is_empty():
			hits.append(st["blow"])
	if not is_inside_tree() or (steps.is_empty() and sk.turn_end.is_empty() and sk.light_bursts.is_empty()):
		then.call()
		return
	for st in steps:
		_drain_pending += int(st.get("drain", 0))   # the note stands, its rings closing, until each has landed
	_replay_shade.visible = true
	_replay_shade.move_to_front()
	if _menu != null:
		_menu.move_to_front()
	# The gauges wind back to before the turn, plain (no forecast pulse: it is happening).
	var gauges: Array = before["gauges"]
	for i in range(_mech_views.size()):
		var v := _mech_views[i]
		if v.bars.size() >= 2 and i < gauges.size():
			v.bars[0] = [gauges[i][0], v.bars[0][1], v.bars[0][2]]
			v.bars[1] = [gauges[i][1], v.bars[1][1], v.bars[1][2]]
			if v.bars.size() >= 3:
				v.bars[2] = [gauges[i][2], v.bars[2][1], v.bars[2][2]]
			v.queue_redraw()
	# The machines that fall this turn, to its end or to a blow, in the order they fall: each
	# dies at the end of the turn, one after another, with nothing over it (Ryan, 9 October).
	var deaths: Array = []
	_dying.clear()
	for st in sk.turn_end:
		var di := int(st["mech"])
		if di >= 0 and di < _mech_views.size() and int(st["hull"]) <= 0 and not _mech_views[di].dead and not _dying.has(_mech_views[di]):
			_dying[_mech_views[di]] = true
			deaths.append([_mech_views[di], _maker_of(sk.mechs[di])])
	for h in hits:
		if int(h[5]) <= 0 and not h[1].dead and not _dying.has(h[1]):
			_dying[h[1]] = true
			deaths.append([h[1], h[9]])
	var beat := _enemy_beat()
	# Each foe lights a beat before its move lands and stays lit through it (Ryan, 2 November:
	# "enemies need to highlight during their attacks, starting right before"); the next foe's lead
	# comes out of the beat after the last blow, so the turn keeps its pace.
	var lead := beat * ACT_LEAD
	var tw := create_tween()
	# The player's turn's end first, a step a beat in the order it resolved (Ryan, 20 December: "end
	# of turn effects, like getting ablate and knell and overheat should happen in order, breaking it
	# down"): each machine lit while its own steps land, in the colour of the status acting, a doom's
	# strike named on the plaque first, as a Sprite's named move is, and a doom's stack going a short beat.
	var shown: Array = []
	for g in gauges:
		shown.append((g as Array).duplicate())
	var lit_mech := -1
	for st in sk.turn_end:
		var mi := int(st["mech"])
		if mi < 0 or mi >= _mech_views.size() or mi >= shown.size():
			continue
		tw.tween_callback(_spotlight.bind(_mech_views[mi], _end_step_colour(str(st["status"]))))
		if mi != lit_mech:
			tw.tween_interval(lead)
			lit_mech = mi
		if str(st["kind"]) == "doom":
			tw.tween_callback(_announce.bind(str(Effects.status_name(str(st["status"])))))
			tw.tween_interval(PLAQUE_HOLD)
		tw.tween_callback(_land_end_step.bind(st, shown[mi]))
		shown[mi] = [int(st["shield"]), int(st["hull"]), int(st["heat"])]
		tw.tween_interval(beat * (DOOM_TICK_BEAT if str(st["kind"]) == "doom_tick" else 1.0))
	if lit_mech >= 0:
		tw.tween_callback(_spotlight.bind(null))
	for k in range(steps.size()):
		var st: Dictionary = steps[k]
		var actor = before["views"].get(st["foe"])
		if k == 0:
			tw.tween_callback(_spotlight.bind(actor))
			tw.tween_interval(lead)
		if not str(st["announce"]).is_empty():
			tw.tween_callback(_announce.bind(str(st["announce"])))
			tw.tween_interval(PLAQUE_HOLD)
		var switching: bool = k + 1 < steps.size() and before["views"].get(steps[k + 1]["foe"]) != actor
		if not (st["blow"] as Array).is_empty():
			tw.tween_callback(_land_blow.bind(st["blow"]))
			var after_blow := beat - lead if switching else beat
			var answers := _answer_plan(int(st["seq"]), st["blow"])
			if not answers.is_empty():
				tw.tween_callback(_answer_needles.bind(answers, before["views"]))
				after_blow = maxf(after_blow, _answer_end(answers) + 0.1)   # the needles land before the next foe acts
			tw.tween_interval(after_blow)
		elif st.has("tick"):
			# Its own turn's end, a tick a beat on it while it is still lit (_land_tick).
			tw.tween_callback(_land_tick.bind(st["tick"], actor))
			tw.tween_interval(beat - lead if switching else beat)
		elif not st.has("drain") and not st.has("skip"):
			# A debuff move's hits answered (Skirmish._debuff_hit): its needles after its plaque.
			var answers := _answer_plan(int(st["seq"]), [])
			if not answers.is_empty():
				tw.tween_callback(_answer_needles.bind(answers, before["views"]))
				tw.tween_interval(_answer_end(answers) + 0.1)
		if int(st.get("drain", 0)) > 0:
			tw.tween_callback(_land_drain.bind(int(st["drain"])))
			tw.tween_interval(beat * 0.5)
		if bool(st.get("skip", false)):
			# Held for a read, as a plaque is, whatever the pace: the next foe's lead comes out of it.
			tw.tween_callback(_land_skip.bind(actor))
			tw.tween_interval(maxf(0.1, SKIP_HOLD - lead) if switching else SKIP_HOLD)
		if switching:
			# The next foe lights while this one's move settles, its lead out of the beat.
			tw.tween_callback(_spotlight.bind(before["views"].get(steps[k + 1]["foe"])))
			tw.tween_interval(lead)
	tw.tween_callback(_spotlight.bind(null))
	tw.tween_callback(_land_deaths.bind(deaths, _end_enemy_turn.bind(before, then)))


## The machines lost this turn, at its end, one after another with nothing over it (Ryan, 9
## October): each death played out (_land_death) before the next, then `after`. Nothing waits on
## Jenny's "machine lost" (Ryan, 2 December, the to-do): her line falls in its death's gap and
## plays over whatever comes next.
func _land_deaths(deaths: Array, after: Callable) -> void:
	if deaths.is_empty():
		after.call()
		return
	var span := _land_death(deaths[0][0], deaths[0][1])
	var tw := create_tween()
	tw.tween_interval(span)
	tw.tween_callback(_land_deaths.bind(deaths.slice(1), after))


## The enemy's turn played: the Giant Sloth's lights burst as the round ends (Skirmish._burst_lights),
## the shade lifts, and `then` runs.
func _end_enemy_turn(before: Dictionary, then: Callable) -> void:
	var tw := create_tween()
	if not sk.light_bursts.is_empty():
		tw.tween_callback(_play_bursts.bind(before))
		tw.tween_interval(BURST_SPAN)
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void:
		_replay_shade.visible = false
		_drain_landed = 0   # the next round's own note takes over: what the drains took of it (Skirmish.drained)
		_drain_pending = 0
		then.call())


## The lights' burst as the round ends (Skirmish.light_bursts), the replay's last beat: each light
## flares on its slot as its hits land, a light a strike (LightsLayer.burst), and the hits land on
## the Sprites as a spend's do, their numbers rising and the felled dying from the look they had before
## the foes' turn (_land_blows), the last acts their falls bring after them.
func _play_bursts(before: Dictionary) -> void:
	var blows: Array = []
	var acts: Array = []
	for rec in sk.light_bursts:
		blows.append_array(rec["blows"])
		acts.append_array(rec["acts"])
		var slots: Array = rec["slots"]
		var report := Sound.blow(ContentDB.load_default().sound_of(str(rec.get("component", ""))))   # its gun's own blow, the Palladium Hammers' plasma (no burst recipe of its own yet)
		for k in range(slots.size()):
			var at := LIGHTS_FLASH + _beat(_beats(rec["blows"]), k) - 0.08
			if _lights != null:
				_lights.burst([slots[k]] as Array[Vector2i], at)
			if not report.is_empty():
				Sound.play_after(at, report, -3.0 - 1.5 * k)   # each light's report as it bursts
	var was: Dictionary = before.get("looks", {})
	var hp_before := {}
	for b in blows:
		var foe: Foe = b["foe"]
		if not hp_before.has(foe):
			hp_before[foe] = int(b["hp"]) + int(b["taken"])   # its first hit of the burst: what it had before
	var dead: Array = []
	for foe in hp_before.keys():
		if not foe.alive() and was.has(foe):
			dead.append(foe)
		elif foe.alive():
			_shown_hp[foe] = int(hp_before[foe])
	_land_blows(blows, LIGHTS_FLASH, was, dead, hp_before, acts)


## When the needles a struck machine answers a blow with play in the foes' turn's replay
## (Skirmish.turn_needles: the Echidna's, a needle on the Sprite whose blow or debuff move lands on
## it), in seconds from the blow's move (`h`, as _land_blow lands it; empty for a debuff move, from
## its plaque): [[it starts in, it is in, its record, when its
## bolt lands or -1], ...], the first in a NEEDLE_AFTER past the blow's landing, the next in a
## NEEDLE_GAP on, a bolt a STRIKE_GAP past its needle and the next needle a NEEDLE_AFTER past that,
## all quicker at a quicker ENEMY PACE. Empty for a blow nothing answered.
func _answer_plan(seq: int, h: Array) -> Array:
	var out: Array = []
	var pace := minf(1.0, _enemy_beat() / ENEMY_BEAT)
	var lands := NEEDLE_AFTER * pace   # a debuff move's hit (h empty): from its plaque
	if not h.is_empty():
		var foe_blow := Sound.family("heavy" if int(h[6]) >= HEAVY_DAMAGE else "hit", str(h[8]))
		lands += maxf(0.08, Sound.lands(foe_blow))
	for r in sk.turn_needles:
		if int(r["seq"]) != seq:
			continue
		var bolt := lands + STRIKE_GAP * pace if int(r.get("left", -1)) >= 0 else -1.0
		out.append([lands - NEEDLE_IN * pace, lands, r, bolt])
		lands = bolt + NEEDLE_AFTER * pace if bolt >= 0.0 else lands + NEEDLE_GAP * pace
	return out


## When the last of a blow's answering needles lands (_answer_plan), nought for none.
static func _answer_end(plan: Array) -> float:
	var end := 0.0
	for p in plan:
		end = maxf(end, maxf(float(p[1]), float(p[3])))
	return end


## The needles a struck machine answers a blow with, played (_answer_plan): each goes into the Sprite
## that struck it as the machine's next bead flares and steps its chip, and a bolt leaves the whole
## bristle for every conductor, their gauges stepping down to what it left and its number rising
## off each, the Sprite's chip letting go of what it spent. `views`, the foes' views as the turn
## found them.
func _answer_needles(plan: Array, views: Dictionary) -> void:
	if not is_inside_tree():
		return
	var events: Array = []
	for p in plan:
		var r: Dictionary = p[2]
		var target = views.get(r["foe"])
		if not (target is UnitView):
			target = r["foe"]
		events.append([float(p[0]), _needle_pin.bind(int(r["mech"]), str(r["status"]), target, int(r["after"]) - 1, float(p[1]) - float(p[0]))])
		events.append([float(p[1]), _answer_lands.bind(r, target if target is UnitView else null, int(r["after"]))])
		if float(p[3]) >= 0.0:
			var struck: Array = []
			for ping in r.get("bolt", []):
				struck.append(views.get(ping[0]) if views.get(ping[0]) is UnitView else ping[0])
			events.append([maxf(0.0, float(p[3]) - BOLT_FLIGHT), _bolt_arcs.bind(int(r["mech"]), str(r["status"]), struck, BOLT_FLIGHT)])
			events.append([float(p[3]), _answer_bolt_lands.bind(r, views)])
	events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var tw := create_tween()
	var now := 0.0
	for e in events:
		if float(e[0]) > now:
			tw.tween_interval(float(e[0]) - now)
			now = float(e[0])
		tw.tween_callback(e[1])


## An answering needle is in its Sprite's view (`v`) in the replay: its chip steps to `stacks`, the
## Sprite never flinching, as for no hit (_land_spend_blow's needle).
func _answer_lands(r: Dictionary, v: UnitView, stacks: int) -> void:
	if v == null or not is_instance_valid(v):
		return
	_patch_needle_chip(v, str(r["status"]), stacks)


## An answering needle's bolt lands in the replay: every conductor it pinged flinches, its gauge steps
## down to what the bolt left and the bolt's number rises off it, one it felled falling there
## (_replay_foe_falls), and the needled Sprite's chip lets go of what it spent.
func _answer_bolt_lands(r: Dictionary, views: Dictionary) -> void:
	var fallen := 0
	for ping in r.get("bolt", []):
		var v = views.get(ping[0])
		if not (v is UnitView) or not is_instance_valid(v):
			continue
		if not (v as UnitView).bars.is_empty():
			var bar: Array = (v as UnitView).bars[0]
			bar[0] = maxi(0, int(ping[2]))
			if bar.size() >= 4:
				bar[3] = bar[0]
		_pop_damage(v, int(ping[1]), 0)
		if int(ping[2]) <= 0 and not (ping[0] as Foe).alive():
			_replay_foe_falls(v, fallen)
			fallen += 1
		else:
			_animate_hit(v)
	var fv = views.get(r["foe"])
	if fv is UnitView:
		_patch_needle_chip(fv, str(r["status"]), int(r.get("left", 0)))


## A Sprite a blow in the foes' turn's replay fells, falling as it lands (an answering needle's bolt:
## no death in that turn had played before the bolt was shown, the slot simply emptying once the
## replay was done): a ghost of its drawing dies where it stood (_animate_death) as its view fades out
## under it, and the refresh after the replay settles the slot. One that gets back up is left to the
## fall and rise the replay's end plays; `k`, its place among the turn's falls, spaces their sounds.
func _replay_foe_falls(v: UnitView, k: int = 0) -> void:
	if v.sprite == null:
		_animate_hit(v)
		return
	_animate_death(v, v.sprite, v.sprite_frame(), v.flip_h, 0.0, _home.get(v, v.position))
	var tw := _track(v, create_tween())
	tw.tween_property(v, "modulate:a", 0.0, 0.06)
	Sound.play_after(0.07 * k, "kill", -2.0 * k)


## The enemy's turn as the replay plays it, in the order it happened: every blow (with the
## struck mech's gauges after it) and every special, merged by the sim's sequence numbers.
## Each step is {seq, announce, blow}: `announce` is the name the plaque shows first (a
## special's always; a boss's blow's and a blow at every machine's once per move, so a
## three-strike storm says it once; a plain blow's never), and `blow` is the blow to land after it, or empty for a special.
func _replay_steps(before: Dictionary) -> Array:
	var steps: Array = []
	for ev in sk.turn_events:
		var mi: int = ev["mech"]
		if mi < 0 or mi >= _mech_views.size():
			continue
		steps.append({"seq": int(ev.get("seq", steps.size())), "foe": ev["foe"], "name": str(ev.get("name", "")),
			"named": bool(ev.get("boss", false)) or bool(ev.get("all", false)), "announce": "",
			"blow": [before["views"].get(ev["foe"]), _mech_views[mi], bool(ev["broke_shield"]),
				bool(ev.get("blocked", false)), int(ev["shield"]), int(ev["hull"]),
				int(ev.get("absorbed", 0)) + int(ev.get("through", 0)),
				int(ev.get("through", 0)),
				ContentDB.load_default().faction_of_foe(ev["foe"].content_id) if ev["foe"] != null else "",
				_maker_of(sk.mechs[mi])]})
	for sp in sk.turn_specials:
		steps.append({"seq": int(sp.get("seq", 0)), "foe": sp["foe"], "name": str(sp.get("name", "")),
			"named": true, "announce": "", "blow": []})
	for dr in sk.turn_drains:
		# A drain landing, its own beat after its move is named: the REROLL button is struck.
		steps.append({"seq": int(dr.get("seq", 0)), "foe": dr["foe"], "name": "", "named": false, "announce": "", "blow": [], "drain": int(dr.get("value", 0))})
	for lost in sk.turn_skips:
		# A foe whose action a stun took, lit at its place in the order and shown held (_land_skip).
		steps.append({"seq": int(lost.get("seq", 0)), "foe": lost["foe"], "name": "", "named": false, "announce": "", "blow": [], "skip": true})
	for t in sk.turn_ticks:
		# A foe's own turn's end, a tick at its place in the order, after its move (_land_tick).
		steps.append({"seq": int(t.get("seq", 0)), "foe": t["foe"], "name": "", "named": false, "announce": "", "blow": [], "tick": t})
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) < int(b["seq"]))
	var last_foe = null
	var last_name := ""
	for st in steps:
		if st.has("drain") or st.has("skip") or st.has("tick"):
			continue   # a landing, a lost action or a tick, no move of its own: the names either side of it read as one
		if bool(st["named"]) and not (st["foe"] == last_foe and str(st["name"]) == last_name):
			st["announce"] = str(st["name"])
		last_foe = st["foe"]
		last_name = str(st["name"])
	return steps


var _lit: UnitView = null   # the foe lit as it acts in the enemy's turn
var _drain_landed := 0    # the rerolls the drains have taken so far in the enemy's turn being replayed
var _drain_pending := 0   # and those still to land in it


## RIFTGATE_DRAIN_DEBUG=1: the REROLL button wears a drain announced the whole fight, its rings
## closing in, and flashes as if one landed every three seconds, to judge the effect running.
static var DRAIN_DEBUG := OS.get_environment("RIFTGATE_DRAIN_DEBUG") == "1"
var _drain_debug_at := 0.0


## RIFTGATE_NEEDLE_DEBUG=1: every machine whose model names parts a status leaves it from (the
## Echidna's bristle) strikes a Sprite every NEEDLE_DEBUG_EVERY seconds and lays a needle in it a
## NEEDLE_AFTER later, its next bead flaring, the Sprites in turn and each one's needles at their
## places in turn, and every fourth time fires the bolt from the whole bristle at all of them, to
## judge the effect running, its beat after the hit with it. Nothing in the fight changes.
static var NEEDLE_DEBUG := OS.get_environment("RIFTGATE_NEEDLE_DEBUG") == "1"
const NEEDLE_DEBUG_EVERY := 1.2
var _needle_debug_at := 0.0
var _needle_debug_n := 0


func _needle_debug() -> void:
	var foes := _live_foe_views()
	if foes.is_empty():
		return
	_needle_debug_n += 1
	for mi in range(mini(_mech_3d.size(), _mech_views.size())):
		var v3 := _mech_3d[mi]
		if v3 == null or v3.rig == null or _mech_views[mi].dead:
			continue
		for sid in v3.rig.emitters.keys():
			if _needle_debug_n % 4 == 0:
				_bolt_arcs(mi, str(sid), foes, BOLT_FLIGHT)
				for v in foes:
					_animate_hit(v, BOLT_FLIGHT)
			else:
				var target: UnitView = foes[_needle_debug_n % foes.size()]
				_animate_hit(target)
				var tw := create_tween()
				tw.tween_interval(NEEDLE_AFTER - NEEDLE_IN)
				tw.tween_callback(_needle_pin.bind(mi, str(sid), target, floori(_needle_debug_n / float(foes.size())), NEEDLE_IN))


## What the REROLL button says of a drain (Ryan, 15 November: "There should be an effect on the
## reroll button when this happens"), as [the note, whether any of it is only announced]. While
## a foe announces a drain, what next round stands to lose, never more than a round gives, and
## the loss can still be stopped (a kill, a Suppress, a Disrupt): announced. In the enemy's
## turn's replay the same words stand, announced until the last drain has landed (`landed` and
## `pending`, as the replay reaches them), then settled. In a round a drain took from, with
## none announced, what it took.
static func drain_note(sk: Skirmish, landed: int = 0, pending: int = 0) -> Array:
	if sk == null:
		return ["", false]
	if DRAIN_DEBUG:
		return ["NEXT -1", true]
	if landed + pending > 0:
		return ["NEXT -%d" % mini(landed + pending, Skirmish.REROLLS_PER_ROUND), pending > 0]
	# What the foes standing announce: a drain lands in the enemy's turn alone, since no fall
	# takes a reroll (19 November).
	var coming := sk.drain_announced(null) if sk.state == Skirmish.State.ASSIGN else 0
	if coming > 0:
		return ["NEXT -%d" % mini(coming, Skirmish.REROLLS_PER_ROUND), true]
	if sk.drained > 0:
		return ["DRAINED -%d" % sk.drained, false]
	return ["", false]


## A drain lands in the enemy's turn's replay: the button is struck, and its note settles once
## the last has landed.
func _land_drain(n: int) -> void:
	_drain_landed += n
	_drain_pending = maxi(0, _drain_pending - n)
	_reroll_btn.strike()
	var landed_note := drain_note(sk, _drain_landed, _drain_pending)
	_reroll_btn.set_draining(str(landed_note[0]), bool(landed_note[1]))


## Light `v` as the foe acting now, and put out the one lit before; null puts it out. A machine its
## turn's end acts on is lit in `colour`, the status acting's (UnitView.act_colour); a foe in the
## enemy's own (clear).
func _spotlight(v, colour: Color = Color(0, 0, 0, 0)) -> void:
	if _lit != null and is_instance_valid(_lit):
		_lit.acting = false
		_lit.act_colour = Color(0, 0, 0, 0)
		_lit.queue_redraw()
	_lit = v if v is UnitView and is_instance_valid(v) else null
	if _lit != null:
		_lit.acting = true
		_lit.act_colour = colour
		_lit.set_process(true)
		_lit.queue_redraw()


## A foe whose action a stun took, at its place in the foes' turn (Ryan, 9 December: "There needs to
## be a suppressed animation or something to indicate it's skipping its action"): lit as any foe
## acting, it lurches toward the machines and is caught short, shuddering in place, while its
## Suppressed chip flares as the stun is spent and the stun's name rises off it (UnitView.stall),
## to the console's refusal.
func _land_skip(v) -> void:
	if not (v is UnitView) or not is_instance_valid(v) or v.dead or not v.visible:
		return
	_animate_stall(v)
	(v as UnitView).stall(status_glyph("suppressed"), str(Effects.status_name("suppressed")).to_upper())
	Sound.play("refuse", -2.0)


## The lurch caught short (_land_skip): a jolt toward the machines, a shudder held there, and back to
## its place, as every animation on a view returns it (_settle).
func _animate_stall(v: UnitView) -> void:
	if not is_inside_tree():
		return
	_settle(v)
	var origin: Vector2 = _home.get(v, v.position)
	var lurch := origin + Vector2(0.0, 12.0)
	var tw := _track(v, create_tween())
	tw.tween_property(v, "position", lurch, 0.08).set_ease(Tween.EASE_OUT)
	for k in range(8):
		tw.tween_property(v, "position", lurch + Vector2(7.0 if k % 2 == 0 else -7.0, 0.0), 0.04)
	tw.tween_property(v, "position", origin, 0.22).set_ease(Tween.EASE_IN_OUT)


## The stall's debug beat (STALL_DEBUG): the next foe on the field plays a lost action, wearing a
## Suppressed chip for the moment if it has none, so the flare has a chip to burst from.
func _stall_debug() -> void:
	var views := _live_foe_views()
	if views.is_empty():
		return
	_stall_debug_n += 1
	var v: UnitView = views[_stall_debug_n % views.size()]
	var glyph := status_glyph("suppressed")
	if not v.statuses.any(func(c) -> bool: return str(c[0]) == glyph):
		v.statuses = v.statuses + [[glyph, "", _foe_chip_colour("suppressed"), "status", "debuff"]]
		v.queue_redraw()
	_land_skip(v)


## The turn's end's debug beat (TURN_END_DEBUG): the next machine plays a made-up turn's end from its
## gauges as they show, then the next foe its ticks, as the replay lands them, and the screen reads
## the fight again.
func _turn_end_debug() -> void:
	var live: Array = []
	for k in range(mini(sk.mechs.size(), _mech_views.size())):
		if sk.mechs[k].alive() and _mech_views[k].bars.size() >= 3:
			live.append(k)
	if live.is_empty():
		return
	var i: int = live[_turn_end_debug_n % live.size()]
	var mv := _mech_views[i]
	for id in ["ablating_mech", "regenerating", "coolant", "knell", "sealed"]:
		var glyph := status_glyph(id)
		if not mv.statuses.any(func(c) -> bool: return str(c[0]) == glyph):
			mv.statuses = mv.statuses + [[glyph, stack_count(id, 2), _chip_colour(id), "status", Effects.status_kind(id)]]
	if not mv.statuses.any(func(c) -> bool: return str(c[0]) == "heat"):
		mv.statuses = mv.statuses + [["heat", "2", Palette.HEAT, "status", "debuff"]]
	mv.queue_redraw()
	var g := [int(mv.bars[0][0]), int(mv.bars[1][0]), int(mv.bars[2][0])]
	var top := int(mv.bars[0][1])
	var steps: Array = []
	var hit := func(kind: String, status: String, n: int, left: int) -> void:
		var off := mini(int(g[0]), n)
		var stood: int = g[0]
		g[0] = int(g[0]) - off
		g[1] = maxi(1, int(g[1]) - (n - off))
		steps.append({"mech": i, "kind": kind, "status": status, "n": n, "shield": g[0], "hull": g[1], "heat": g[2], "broke": stood > 0 and int(g[0]) == 0, "left": left})
	hit.call("ablate", "ablating_mech", 2, 1)
	g[0] = mini(top, int(g[0]) + 1)
	steps.append({"mech": i, "kind": "regen", "status": "regenerating", "n": 1, "shield": g[0], "hull": g[1], "heat": g[2], "broke": false, "left": 1})
	g[2] = maxi(0, int(g[2]) - 2)
	steps.append({"mech": i, "kind": "cool", "status": "coolant", "n": 2, "shield": g[0], "hull": g[1], "heat": g[2], "broke": false, "left": 1})
	steps.append({"mech": i, "kind": "doom_tick", "status": "knell", "n": 1, "shield": g[0], "hull": g[1], "heat": g[2], "broke": false, "left": 1})
	hit.call("doom", "knell", 4, 0)
	g[2] += 3
	steps.append({"mech": i, "kind": "heat", "status": "sealed", "n": 3, "shield": g[0], "hull": g[1], "heat": g[2], "broke": false, "left": 2})
	g[1] = maxi(1, int(g[1]) - 2)
	steps.append({"mech": i, "kind": "burn", "status": "overheated", "n": 2, "shield": g[0], "hull": g[1], "heat": g[2], "broke": false, "left": 0})
	var beat := _enemy_beat()
	var tw := create_tween()
	var was := [int(mv.bars[0][0]), int(mv.bars[1][0]), int(mv.bars[2][0])]
	tw.tween_callback(_spotlight.bind(mv, _end_step_colour("ablating_mech")))
	tw.tween_interval(beat * ACT_LEAD)
	for st in steps:
		tw.tween_callback(_spotlight.bind(mv, _end_step_colour(str(st["status"]))))
		if str(st["kind"]) == "doom":
			tw.tween_callback(_announce.bind(str(Effects.status_name("knell"))))
			tw.tween_interval(PLAQUE_HOLD)
		tw.tween_callback(_land_end_step.bind(st, was))
		was = [int(st["shield"]), int(st["hull"]), int(st["heat"])]
		tw.tween_interval(beat * (DOOM_TICK_BEAT if str(st["kind"]) == "doom_tick" else 1.0))
	var foes := _live_foe_views()
	if not foes.is_empty():
		var fv: UnitView = foes[_turn_end_debug_n % foes.size()]
		var hp := int(fv.bars[0][0]) if not fv.bars.is_empty() else 10
		tw.tween_callback(func() -> void:
			for id in ["ablating", "regenerating"]:
				var glyph := _foe_glyph(id)
				if not fv.statuses.any(func(c) -> bool: return str(c[0]) == glyph):
					fv.statuses = fv.statuses + [[glyph, stack_count(id, 2), _foe_chip_colour(id), "status", Effects.status_kind(id)]]
			fv.queue_redraw()
			_spotlight(fv))
		tw.tween_interval(beat * ACT_LEAD)
		tw.tween_callback(_land_tick.bind({"status": "ablating", "n": 2, "hp": maxi(1, hp - 2), "left": 1}, fv))
		tw.tween_interval(beat)
		tw.tween_callback(_land_tick.bind({"status": "regenerating", "n": 1, "hp": maxi(1, hp - 1), "left": 1}, fv))
		tw.tween_interval(beat)
	tw.tween_callback(_spotlight.bind(null))
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		_turn_end_debug_n += 1
		_refresh(false))


func _spend_debug() -> void:
	var live: Array = []
	for k in range(mini(sk.mechs.size(), _mech_views.size())):
		if sk.mechs[k].alive() and _mech_views[k].bars.size() >= 3 and not _shown_gauges.has(k):
			live.append(k)
	if live.is_empty():
		return
	var i: int = live[_spend_debug_n % live.size()]
	var case := _spend_debug_n % 3
	var mv := _mech_views[i]
	var ms: Skirmish.MechState = sk.mechs[i]
	if case == 0:
		var glyph := status_glyph("corrupted")
		if not mv.statuses.any(func(c) -> bool: return str(c[0]) == glyph):
			mv.statuses = mv.statuses + [[glyph, stack_count("corrupted", 1), _chip_colour("corrupted"), "status", Effects.status_kind("corrupted")]]
			mv.queue_redraw()
	var top := int(mv.bars[0][1])
	var g := [int(mv.bars[0][0]), int(mv.bars[1][0]), int(mv.bars[2][0])]
	var price: Array = []
	var paid: Array = []
	var step := func(into: Array, kind: String, n: int, shield: int, hull: int, heat: int, cause: String = "") -> void:
		var before: Array = g.duplicate()
		g[0] = shield
		g[1] = hull
		g[2] = heat
		into.append({"mech": i, "kind": kind, "cause": cause, "n": n, "before": before, "after": g.duplicate(), "broke": int(before[0]) > 0 and shield <= 0})
	match case:
		0:   # a Corrupted bite, then its heat and the shield the heat stands up
			var off := mini(int(g[0]), 3)
			step.call(price, "bite", 3, int(g[0]) - off, maxi(1, int(g[1]) - (3 - off)), int(g[2]))
			var climb := maxi(1, mini(4, ms.heat_max - int(g[2])))
			step.call(paid, "heat", climb, int(g[0]), int(g[1]), int(g[2]) + climb)
			var stood := mini(top, int(g[0]) + 3)
			step.call(paid, "heat_gain", stood - int(g[0]), stood, int(g[1]), int(g[2]), _debug_cause(ms, "on_heat_gain", "shield_per_heat"))
		1:   # a shield cost, then heat past the maximum, the shield shattering
			if int(g[0]) <= 0:
				g[0] = mini(top, 4)
			g[2] = maxi(int(g[2]), ms.heat_max - 1)   # standing a point under its maximum for the moment
			step.call(price, "toll", 2, maxi(0, int(g[0]) - 2), int(g[1]), int(g[2]))
			step.call(paid, "heat", 3, 0, int(g[1]), int(g[2]) + 3)
		_:   # a hull cost, then its heat
			step.call(price, "volatile", 3, int(g[0]), maxi(1, int(g[1]) - 3), int(g[2]), _debug_cause(ms, "static", "hull_per_spend"))
			step.call(paid, "heat", 2, int(g[0]), int(g[1]), int(g[2]) + 2)
	_shown_gauges[i] = (price[0]["before"] as Array).duplicate()
	var tw := create_tween()
	for st in price:
		tw.tween_callback(_land_spend_step.bind(i, st))
		tw.tween_interval(SPEND_BEAT)
	tw.tween_callback(_spend_fires.bind(i, (paid[0]["before"] as Array).duplicate()))
	tw.tween_callback(_animate_attack.bind(mv, null, true, false))
	tw.tween_interval(0.9)   # standing in for its fire and its hits
	for st in paid:
		tw.tween_interval(SPEND_BEAT)
		tw.tween_callback(_land_spend_step.bind(i, st))
	tw.tween_interval(SPEND_BEAT * 0.8)
	tw.tween_callback(_spend_lights_out)
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		_spend_debug_n += 1
		_shown_gauges.erase(i)
		_refresh(false))


## The name of what answers `effect` on its `trigger` for the debug switches: the machine's own, else
## the first dealt chassis's passive or module that carries it, by content, so a rename follows.
static func _debug_cause(ms: Skirmish.MechState, trigger: String, effect: String) -> String:
	var own := Effects.source_name(ms.unit, trigger, effect)
	if not own.is_empty():
		return own
	var db := ContentDB.load_default()
	var carries := func(effects) -> bool:
		return effects is Array and (effects as Array).any(func(e) -> bool: return e is Dictionary and str(e.get("effect", "")) == effect)
	for id in db.chassis:
		var p = db.chassis[id].get("passive")
		if str(db.chassis[id].get("status", "")) != "planned" and p is Dictionary and carries.call(p.get("effects", [])):
			return str(p.get("name", ""))
	for id in db.modules:
		var m: Dictionary = db.module_passive(str(id))
		if str(db.modules[id].get("status", "")) != "planned" and carries.call(m["effects"]):
			return str(m["name"])
	return ""


## The plaque: the move's name in the other world's window, centred over the foes' rows,
## above everything but the menu.
func _announce(name: String) -> void:
	if _plaque == null:
		return
	var sz := _plaque.size_for(name.to_upper())
	_plaque.position = Vector2((W - sz.x) * 0.5, FOES_TOP + 14.0 + PLAQUE_Y * H / BASE_H)
	_plaque.announce(name, PLAQUE_HOLD)
	_plaque.move_to_front()
	if _menu != null:
		_menu.move_to_front()


## One blow of the replay: [foe view or null, mech view, broke shield, blocked, shield after,
## hull after, damage, through to hull, the striker's family, the struck machine's maker]. A
## striker whose slot has since emptied (killed by burn) still lands its blow.
##
## Heard as the family's blow (its heavy blow from HEAVY_DAMAGE), then what took it: a
## standing shield (the shield hit), the shield breaking, the armour turning it on bare hull
## (the maker's block), or the hull (the maker's hit), and a machine that falls its maker's
## kill. A machine the blow fells dies at the end of the turn (`_land_death`), not here.
func _land_blow(h: Array) -> void:
	var fv: UnitView = h[0]
	var mv: UnitView = h[1]
	var broke: bool = h[2]
	var held: bool = h[3]
	var shield_after: int = h[4]
	var hull_after: int = h[5]
	var through: int = h[7]
	var maker: String = h[9]
	var foe_blow := Sound.family("heavy" if int(h[6]) >= HEAVY_DAMAGE else "hit", h[8])
	var landed := maxf(0.08, Sound.lands(foe_blow))
	var took := blow_took(held, broke, through)
	if fv != null and fv.visible:
		_animate_attack(fv, mv, false, false, landed)
	_animate_hit(mv, landed, took, _side_of(fv, mv) if fv != null else 0.0)
	Sound.play(foe_blow)
	var struck := "shield_break" if broke else ("shield_hit" if held else (Sound.struck("hit", maker) if through > 0 else Sound.struck("block", maker)))
	Sound.play_after(landed, struck, 0.0 if broke else -3.0)
	var t2 := create_tween()
	t2.tween_interval(landed)
	t2.tween_callback(func() -> void:
		if mv.bars.size() >= 2:
			mv.bars[0][0] = shield_after
			mv.bars[1][0] = hull_after
		mv.queue_redraw()
		if broke:
			mv.shatter_shield())


## A machine lost, at the end of the enemy's turn: the wreck shown, its maker's death, and
## Jenny's "machine lost" in that death's gap (Sound.death_voice_at). Returns the seconds its
## death plays (MechView3D.death_seconds), what the replay waits before anything else; never
## under the gutter, when the wreck shows.
var _dying: Dictionary = {}

func _land_death(mv: UnitView, maker: String) -> float:
	Sound.play(Sound.struck("kill", maker))
	Sound.say_after(Sound.death_voice_at(maker), "machine_lost")
	# The kill's own beat (Ryan's go of 3 November): a machine drawn in 3D has its lit parts gutter
	# out and its outline dim (MechView3D.lose), the wreck shown once they have.
	var mi := _mech_views.find(mv)
	if mi >= 0 and _enforcers != null:
		_enforcers.machine_lost(mi)   # a White Rhino's Enforcer aloft drops with it
	if mi >= 0 and mi < _mech_3d.size() and _mech_3d[mi] != null and is_inside_tree():
		_mech_3d[mi].lose()
		var tw := create_tween()
		tw.tween_interval(MechRig.GUTTER)
		tw.tween_callback(func() -> void:
			mv.dead = true
			mv.queue_redraw())
		return maxf(MechRig.GUTTER, _mech_3d[mi].death_seconds())
	mv.dead = true
	mv.queue_redraw()
	return MechRig.GUTTER


## One step of the player's turn's end (Skirmish.turn_end) lands on its machine, lit for it
## (_play_enemy_turn): the status's chip flares and counts off the stacks that went (the turn's
## decay, a doom's stack), every gauge it moved steps to what it left with the change rising off it
## (_pop_gauge), and the machine answers as a blow's would: a shield taken whole ripples, one taken to
## nothing shatters, the hull jolts, a shield stood up ripples, and a doom's strike that moved nothing
## is turned on the armour. `was`, its gauges [shield, hull, heat] as the step found them.
func _land_end_step(st: Dictionary, was: Array) -> void:
	var i := int(st["mech"])
	if i < 0 or i >= _mech_views.size():
		return
	var mv := _mech_views[i]
	var kind := str(st["kind"])
	var status := str(st["status"])
	var now := [int(st["shield"]), int(st["hull"]), int(st["heat"])]
	var glyph := _end_step_glyph(status)
	var counted := Effects.is_status(status)
	var gone := _chip_gone(mv, glyph, int(st.get("left", 0))) if counted else 0
	mv.spend_chip(glyph, ("-%d" % gone) if gone > 0 else "")
	if counted:
		_patch_end_chip(mv, glyph, status, int(st.get("left", 0)))
	var shield_lost: bool = int(now[0]) < int(was[0])
	var hull_lost: bool = int(now[1]) < int(was[1])
	var broke := bool(st.get("broke", false))
	_step_gauges(mv, was, now, kind == "heat" or kind == "cool", broke)
	if kind == "doom" and not shield_lost and not hull_lost and int(now[0]) == int(was[0]):
		_pop_gauge(mv, 1, now[1], now[1], Palette.MUTED, 0.0)   # struck and turned: a nought off the hull
		_animate_hit(mv, 0.0, "block")
	var maker := _maker_of(sk.mechs[i])
	match kind:
		"ablate", "burn":
			Sound.play("overheat", -4.0)
		"heat":
			Sound.play("overheat", -6.0)
		"regen":
			Sound.play("w_dish_shield", -4.0)
		"cool":
			Sound.play("vent", -2.0)
		"doom_tick":
			Sound.play("die_lock", -4.0)
		"doom":
			if not broke:
				Sound.play("shield_hit" if shield_lost and not hull_lost else Sound.struck("hit" if hull_lost else "block", maker), -3.0)
	if broke:
		Sound.play("shield_break")


## Machine view `mv`'s gauges stepping from `was` to `now` ([shield, hull, heat]) as a step lands on
## it (_land_end_step, _land_spend_step): each to what the step left, with no change pending on it, the
## number each moved rising off it a moment after the last (the heat first where `heat_first`, what
## it brought after it), and the step's reaction: a broken shield shattering, a blow on the hull or
## the shield flashing, a shield stood up rippling.
func _step_gauges(mv: UnitView, was: Array, now: Array, heat_first: bool, broke: bool) -> void:
	for k in range(mini(3, mv.bars.size())):
		mv.bars[k][0] = int(now[k])
		if (mv.bars[k] as Array).size() > 3:
			mv.bars[k][3] = int(now[k])
	mv.queue_redraw()
	var order := [2, 0, 1] if heat_first else [0, 1, 2]
	var cols := [Palette.SHIELD, Palette.HULL, Palette.HEAT]
	var at := 0.0
	for k in order:
		if k < mv.bars.size() and int(now[k]) != int(was[k]):
			_pop_gauge(mv, k, int(was[k]), int(now[k]), cols[k], at)
			at += GAUGE_POP_GAP
	if broke:
		mv.shatter_shield()
	if int(now[1]) < int(was[1]):
		_animate_hit(mv, 0.0, "hull")
	elif int(now[0]) < int(was[0]) and not broke:
		_animate_hit(mv, 0.0, "shield")
	elif int(now[0]) > int(was[0]):
		mv.ripple_shield()   # a shield stood up


## The chip a step of the turn's end flares (_land_end_step): its status's, or the Overheated chip's
## for the burn (_mech_status_rows).
static func _end_step_glyph(status: String) -> String:
	return "heat" if status == "overheated" else status_glyph(status)


## The light on a machine for a step of its turn's end (_spotlight): its status's colour, or the
## heat's for the burn (the Overheated chip's).
static func _end_step_colour(status: String) -> Color:
	return Palette.HEAT if status == "overheated" else _chip_colour(status)


## The stacks a status's chip on `v` shows going to `left`: what its count drops by, nought for a
## chip it does not wear or one that only previews (a coming chip's number is the round's).
static func _chip_gone(v: UnitView, glyph: String, left: int) -> int:
	for row in v.statuses:
		if str(row[0]) == glyph:
			if row.size() > 3 and str(row[3]) == "preview":
				return 0
			return maxi(0, _chip_number(str(row[1])) - left)
	return 0


## A status's chip on `v` steps to `left` stacks as its step lands, gone at none (its flare bursts
## where it was): the count the next refresh draws, early. A chip that only previews is the round's
## and stays.
static func _patch_end_chip(v: UnitView, glyph: String, status: String, left: int) -> void:
	for k in range(v.statuses.size()):
		var row: Array = v.statuses[k]
		if str(row[0]) != glyph:
			continue
		if row.size() > 3 and str(row[3]) == "preview":
			return
		if left <= 0:
			v.statuses.remove_at(k)
		else:
			row[1] = stack_count(status, left)
		v.queue_redraw()
		return


## A machine's gauge `k` moved from `from` to `to` (a step of its turn's end): the change rises off
## the part of the bar that moved, signed, in the gauge's own colour (`col`; a nought in grey) on a
## dark edge, `delay` seconds on, so a step that moves two gauges reads them in turn.
func _pop_gauge(v: UnitView, k: int, from: int, to: int, col: Color, delay: float = 0.0) -> void:
	var row := v.bar_rect(k)
	if row.size.x <= 0.0 or not is_inside_tree():
		return
	var mx := float(maxi(1, int(v.bars[k][1])))
	var mid := (clampf(float(from) / mx, 0.0, 1.0) + clampf(float(to) / mx, 0.0, 1.0)) * 0.5
	var l := Hud.label("%+d" % (to - from) if to != from else "0", GAUGE_POP_SIZE, col, Hud.mono())
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(Palette.BG, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(120.0, GAUGE_POP_SIZE + 12.0)
	var base: Vector2 = _home.get(v, v.position)
	var at := base + Vector2(row.position.x + row.size.x * mid - 60.0, row.get_center().y - l.size.y * 0.5)
	l.position = at
	l.modulate.a = 0.0
	add_child(l)
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(l, "modulate:a", 1.0, 0.0)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", at.y - GAUGE_POP_RISE, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tw.set_parallel(false)
	tw.tween_callback(l.queue_free)


## One tick of a Sprite's own turn's end in the foes' turn's replay (Skirmish.turn_ticks), on it while
## it is still lit after its move: the status's chip flares and counts off the stacks that went, its
## gauge steps to what the tick left with the change rising off it (a regrowth signed, in the hull's
## colour), and one it fells falls there (_replay_foe_falls). `v`, its view as the turn found it.
func _land_tick(t: Dictionary, v) -> void:
	if not (v is UnitView) or not is_instance_valid(v) or (v as UnitView).dead or not (v as UnitView).visible:
		return
	var fv := v as UnitView
	var status := str(t["status"])
	var glyph := _foe_glyph(status)
	var left := int(t.get("left", 0))
	var gone := _chip_gone(fv, glyph, left)
	fv.spend_chip(glyph, ("-%d" % gone) if gone > 0 else "")
	_patch_end_chip(fv, glyph, status, left)
	var hp := int(t["hp"])
	if not fv.bars.is_empty():
		var bar: Array = fv.bars[0]
		bar[0] = maxi(0, hp)
		if bar.size() >= 4:
			bar[3] = bar[0]
	fv.queue_redraw()
	if status == "regenerating":
		_pop_number(fv, "+%d" % int(t["n"]), Palette.HULL, 0)
		return
	_pop_damage(fv, int(t["n"]), 0)
	Sound.play("overheat", -6.0)
	var foe = t.get("foe")
	if hp <= 0 and foe is Foe and not (foe as Foe).alive():
		_replay_foe_falls(fv, 0)
	else:
		_animate_hit(fv)


## Every animation on a control returns it to where it was placed. Whatever is still
## moving it is stopped first, so a second blow landing mid-shake cannot carry the unit off
## (Ryan, 22 September: mechs drifted out of position under fire).
func _settle(v: Control) -> void:
	for tw in _live_tweens.get(v, []):
		if tw.is_valid():
			tw.kill()
	_live_tweens.erase(v)
	if _home.has(v):
		v.position = _home[v]
		v.modulate = _rest_modulate(v)


func _track(v: Control, tw: Tween) -> Tween:
	if not _live_tweens.has(v):
		_live_tweens[v] = []
	_live_tweens[v].append(tw)
	return tw


## An arrival steps in, a split's half or a summon: it fades up and drops into its slot after `delay`, so a fresh
## foe in a slot whose last holder just died reads as an arrival, never a resurrection.
func _animate_arrival(v: UnitView, delay: float) -> void:
	if not is_inside_tree() or v == null:
		return
	_settle(v)
	var home: Vector2 = _home.get(v, v.position)
	v.modulate = Color(1, 1, 1, 0)
	v.position = home + Vector2(0, -28.0)
	var tw := _track(v, create_tween())
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(v, "modulate", Color.WHITE, 0.28)
	tw.tween_property(v, "position", home, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- buttons and confirms

func _ask(text: String, on_yes: Callable) -> void:
	_confirm_text.text = text
	_confirm_action = on_yes
	_confirm_shade.visible = true
	_confirm.visible = true
	_confirm.reset_size()


func _hide_confirm() -> void:
	_confirm.visible = false
	_confirm_shade.visible = false
	_confirm_action = Callable()


func _confirm_yes() -> void:
	var action := _confirm_action
	_hide_confirm()
	if action.is_valid():
		action.call()


## The dice a REROLL rolls: every unspent, unlocked die of a machine still standing, never one the
## commander locked in (Lock In); with none, the button is dark (the audit's tenth bug, 8 November).
func _reroll_indices() -> Array:
	var idx: Array = []
	for i in range(sk.mechs.size()):
		var ms: Skirmish.MechState = sk.mechs[i]
		if ms.alive() and not ms.assigned and not locked[i] and ms.held_entry < 0:
			idx.append(i)
	return idx


func _on_reroll() -> void:
	if not _pending.is_empty():
		_cancel_second()   # a reroll takes the waiting die back to the tray first
	_cancel_power_wait()
	var idx := _reroll_indices()
	if not sk.reroll(idx):
		_refresh()
		return
	_refresh()
	if not idx.is_empty():
		Sound.play("die_roll")
	if is_inside_tree():
		for i in idx:
			var d := _dice[i]
			d.pivot_offset = d.size * 0.5
			d.scale = Vector2(0.15, 1.0)
			var tw := create_tween()
			tw.tween_property(d, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Machine `i` gives its turn to a reboot, if it may (its die dropped on REBOOT): its shield
## drops and its heat vents at once, the round preview plays it bare, and UNDO takes it back. A
## machine whose reboot fires a piece first (the Whip Scorpion's Death Ray) brings the piece up on
## its die instead, or stands it down again (Skirmish.reboot_mech): no vent yet, the piece's spend
## brings the reboot. False when it may not, and nothing changes.
func _do_reboot(i: int) -> bool:
	if _replay_shade.visible or not _pending.is_empty() or not sk.can_reboot(i):
		return false
	_flush_blows()   # whatever of the last spend is still landing lands first
	var sealed_before := Effects.is_sealed(sk.mechs[i].unit)
	if not sk.reboot_mech(i):
		return false
	_close_pop()
	if not sk.mechs[i].rebooting:
		Sound.play("die_roll")   # its die turns to the piece, or back
		_refresh()
		return true
	Sound.play("vent")
	if sealed_before and not Effects.is_sealed(sk.mechs[i].unit):
		_form_shift_at(0.0, i, false)   # a reboot opens a sealed machine: its shell bursts as the die drops
	if is_inside_tree():
		for act in sk.last_acts:   # a machine a last act struck holds its gauges until the act lands
			var g: Array = act.get("gauges", [])
			for k in range(mini(g.size(), (act["mechs"] as Array).size())):
				if not _shown_gauges.has(int(act["mechs"][k])):
					_shown_gauges[int(act["mechs"][k])] = g[k]
	_refresh()
	if sk.outcome != Skirmish.Outcome.NONE:
		_show_outcome(sk.outcome)
	return true


## The entry a drop on REBOOT would put on this machine's die (the Whip Scorpion's): its reboot
## piece while it is down, the entry it showed while the piece is up; null for any other machine.
static func reboot_swap(ms: Skirmish.MechState) -> Face:
	if ms == null or Effects.reboot_piece(ms.unit).is_empty():
		return null
	if ms.ray_from >= 0:
		return ms.die.faces[ms.ray_from] if ms.ray_from < ms.die.faces.size() else null
	var at := Skirmish.reboot_piece_at(ms)
	return ms.die.faces[at] if at >= 0 else null


## REBOOT's word for the die in hand (`ms`, null for none): REBOOT, or for a machine whose reboot
## fires a piece first its passive's word for the piece, CANCEL while the piece is up.
static func reboot_word(ms: Skirmish.MechState) -> String:
	if ms == null or Effects.reboot_piece(ms.unit).is_empty():
		return "REBOOT"
	if ms.ray_from >= 0:
		return "CANCEL"
	return Effects.reboot_label(ms.unit).to_upper()


func _any_may_reboot() -> bool:
	for i in range(sk.mechs.size()):
		if sk.can_reboot(i):
			return true
	return false


## How far past its own edge REBOOT takes a dropped die, in design pixels: left, up, right,
## down. A thumb hides a control 60 high, so the drop is given more room than the drawing: to
## the sides as far as its gap to End turn and Undo, upward toward the row above (the machines
## in the middle layout, Reroll in the bottom one, both clear of it), and down to the glass's
## edge.
const REBOOT_DROP := [BOTTOM_GAP, 24.0, BOTTOM_GAP, 10.0]


## Where a die dropped reboots its machine: REBOOT's drawing and REBOOT_DROP round it.
func reboot_drop_rect() -> Rect2:
	if _reboot_btn == null:
		return Rect2()
	var k := get_global_transform().get_scale()
	return _reboot_btn.get_global_rect().grow_individual(REBOOT_DROP[0] * k.x, REBOOT_DROP[1] * k.y, REBOOT_DROP[2] * k.x, REBOOT_DROP[3] * k.y)


## Whether a die held at `global_pos` is over REBOOT.
func _over_reboot(global_pos: Vector2) -> bool:
	return _reboot_btn != null and _reboot_btn.is_visible_in_tree() and reboot_drop_rect().has_point(global_pos)


## The control as it stands: dashed at rest; its edge solid and pulsing while a die it would take
## is in hand, the drop's target; filled once that die is over it. Its word is working text in
## code, his to write; with the die of a machine whose reboot fires a piece first in hand, the
## piece's word from its passive (the Whip Scorpion's, Ryan, 23 November: "Reboot is replaced with
## "Death Ray" when holding its die"), and CANCEL while that piece is up ("Holding the death ray
## changes reboot to "Cancel"").
func _dress_reboot() -> void:
	if _reboot_btn == null:
		return
	_reboot_btn.text = reboot_word(sk.mechs[_drag_from] if _drag_from >= 0 and _drag_from < sk.mechs.size() else null)
	_reboot_btn.filled = _reboot_hover
	# A burrower's die in hand burrows there (the Mole's; Ryan, 16 November: "Instead of Reboot, it
	# Burrows"): the control says so while it is held.
	var word := "BURROW" if _drag_from >= 0 and _drag_from < sk.mechs.size() and Effects.burrows(sk.mechs[_drag_from].unit) else "REBOOT"
	if _reboot_btn.text != word:
		_reboot_btn.text = word
	_reboot_btn.set_pulse(_drag_from >= 0 and sk.can_reboot(_drag_from))
	_reboot_btn.queue_redraw()


## UNDO, off while a spend's blow still plays, while the enemy's turn replays, and with nothing
## to take back. It wears no count (Ryan, 24 November: "undo doesn't need the count on it anywhere").
func _refresh_undo() -> void:
	if _undo_btn == null:
		return
	_undo_btn.set_enabled(sk.can_undo() and not _replay_shade.visible and Time.get_ticks_msec() >= _undo_from)


## UNDO (Ryan, 2 November: "undo to your last roll"): the last spend or reroll taken back, in
## the order made, the fight as it was before it, never past a roll (the round's, a reroll's
## draw, a spend's own: Rapid's reroll, a roll again). A reading or a
## pending Swap is put away first.
func _on_undo() -> void:
	if _replay_shade.visible or not sk.can_undo() or Time.get_ticks_msec() < _undo_from:
		return
	if not _pending.is_empty():
		_cancel_second()
	_cancel_power_wait()
	_close_pop()
	_flush_blows()   # whatever of the last spend is still landing lands now, before the fight it struck is taken back
	sk.undo()
	Sound.play("ui_back")
	_refresh()


## RIFTGATE_RAGE_DEBUG: every machine with a rage form that is not raging is put at its heat
## maximum as its turn is about to open, so the round's start lays its Rage (Skirmish._rage_opens).
func _rage_debug() -> void:
	if not RAGE_DEBUG or sk == null:
		return
	for ms in sk.mechs:
		if ms.alive() and not Effects.rage_piece(ms.unit).is_empty() and not Effects.raging(ms.unit):
			ms.heat = maxi(ms.heat, ms.heat_max)


## Live dice that still hold a usable face.
func _unspent_count() -> int:
	var n := 0
	for i in range(sk.mechs.size()):
		if sk.can_spend(i):
			n += 1   # a die with somewhere to be spent, as END TURN's pulse reads it (the audit's twelfth bug, 8 November): a dry gun or an unpayable cost is no waste
	return n


## End turn asks first only when usable dice would go to waste.
func _on_end_turn() -> void:
	if sk.state != Skirmish.State.ASSIGN:
		return
	if not _pending.is_empty():
		_cancel_second()
	_cancel_power_wait()
	var n := _unspent_count()
	if n > 0:
		_ask("%d %s still unspent. End the turn anyway?" % [n, "die is" if n == 1 else "dice are"], _end_turn_now)
	else:
		_end_turn_now()


## Ends the player's turn: unspent blank faces are discarded, the enemy acts and its turn
## replays, then the next round shows so the player is straight back to their own dice.
func _end_turn_now() -> void:
	if sk.state != Skirmish.State.ASSIGN:
		return
	_flush_blows()   # the last spend's blows land before the enemy moves
	_close_pop()   # a readout is for planning the turn: the enemy's plays without one
	Sound.play("resolve", -4.0)
	for i in range(sk.mechs.size()):
		var ms: Skirmish.MechState = sk.mechs[i]
		if ms.alive() and not ms.assigned and ms.face() != null and ms.face().kind == Face.Kind.BLANK:
			sk.assign(i, null)
	if sk.trade_ranks_back():
		_refresh(false)   # a rank flip's ranks trade back as the turn ends (Feint): the Sprites act from where they stood
	var before := _before_enemy_turn()
	var field_before: Array[Foe] = sk.field_foes()
	# The foes ready to get back up, as they look now: one that falls in the enemy's turn (to its
	# Ablating, to a Mine's blast) and stands again is shown dying and rising
	# once the turn has played (26 October), as one killed by a die is.
	var readied := {}
	for foe in field_before:
		var rv := _foe_view_for(foe)
		if Effects.has(foe, "risen") and rv != null:
			readied[foe] = [rv, rv.sprite, rv.sprite_frame(), rv.flip_h, _home.get(rv, rv.position)]
	var returns_before := sk.returned.size()
	var outcome := sk.end_round()
	var rose_in_turn := _risen_since(returns_before)   # read before the next round's start clears the returns
	var opened_from := sk.overheat_log.size()   # an overheat the next round's start brings (a turn start's heat) shatters once the turn has played
	if outcome == Skirmish.Outcome.NONE:
		_rage_debug()
		var kept := _held_entries()
		sk.start_round()
		_heat_rearm()   # the machines have cooled: one back under three quarters can be warned again
		for i in range(locked.size()):
			locked[i] = _opened_held(i, kept)   # locked again on the entry it was locked into (Lock In); every other die open to the reroll
	_refresh_log()   # an open log takes the enemy's turn as it is written
	_play_enemy_turn(before, func() -> void:
		if outcome != Skirmish.Outcome.NONE:
			_show_outcome(outcome)
			return
		_refresh()
		for e in sk.overheat_log.slice(opened_from):
			if bool(e["broke"]):
				_overheat_shatter_at(0.05, int(e["mech"]), false)
		_acquire_intents()
		# A foe that got back up in the enemy's turn falls on screen, then stands again.
		var rose := 0
		for foe in readied.keys():
			if not rose_in_turn.has(foe) or not sk.field_foes().has(foe):
				continue
			var w: Array = readied[foe]
			_animate_death(w[0], w[1], w[2], w[3], 0.05 + 0.2 * rose, w[4])
			Sound.play_after(0.05 + 0.2 * rose, "kill", -4.0)
			_animate_arrival(_foe_view_for(foe), 0.5 + 0.2 * rose)
			rose += 1
		# Then the arrivals step in: a split's halves, a summon.
		var arrived := 0
		for foe in sk.field_foes():
			if not field_before.has(foe):
				_animate_arrival(_foe_view_for(foe), 0.1)
				Sound.play_after(0.36 + 0.09 * arrived, "arrival", -3.0 * arrived)
				arrived += 1)


func _show_outcome(outcome: int) -> void:
	_refresh()
	match outcome:
		Skirmish.Outcome.VICTORY:
			Sound.voice_clear()
			Sound.play("victory")
			_overlay_title.text = "VICTORY"
			_overlay_text.text = "The pack is gone."
		Skirmish.Outcome.DEFEAT:
			Sound.play("defeat")
			_overlay_title.text = "WRECKED"
			_overlay_text.text = "Every machine is down. Survivors of the pack march on."
	_overlay.visible = true
	if _outcome_extra != null and _outcome_extra.has_method("play"):
		_outcome_extra.call("play")
	finished.emit(outcome)
