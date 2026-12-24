class_name FightSummary
extends VBoxContainer

## The fight's summary, in the outcome's popup over a battle's fight, above BACK TO THE FIELD
## (Ryan, 9 December: "Fracture should be shown as a growing meter in the 'return to the field'
## popup after a skirmish (along with salvage and anathema) as a post skirmish summary"): the
## Rupture meter's gauge as the top bar draws it, standing a moment where it stood, then growing to
## where the fight leaves it, flashing as it starts and again at each Fracture it passes; under it
## the salvage and the Anathema the fight earned, counting up as it grows, and under them what a
## fallen elite or boss dropped, a line each as the log says it, its salvage in the count (Ryan,
## 18 December: loot "tallied after the fight" with the salvage, the Anathema and the meter). Read
## from Battle.fight_pay and fight_drops as the outcome shows, before the battle is told
## (finish_skirmish pays and drops the same at BACK). A battle with no meter shows the numbers
## alone. RIFTGATE_SUMMARY_DEBUG=1 plays it again every SUMMARY_DEBUG_EVERY seconds, a boss's drop
## standing in where the fight dropped nothing, to judge it running.

const WAIT_S := 0.5       # the meter stands as it was a moment before it grows
const COUNT_S := 1.2      # the numbers count up, seconds
const GROW_RATE := 2.4    # the meter's easing: most of the way in about a second
const WIDTH := 420.0
const SUMMARY_DEBUG_EVERY := 4.0
static var SUMMARY_DEBUG := OS.get_environment("RIFTGATE_SUMMARY_DEBUG") == "1"

var battle: Battle
var _meter: TopBar = null
var _salvage: Label
var _anathema: Label
var _drops: VBoxContainer   # a line a drop
var _dropped: Array = []   # Battle.fight_drops: what the fight's fallen elites and boss drop
var _pay := {}
var _t := -1.0            # seconds since it began playing; -1 until it does
var _passed := 0          # the Fractures the fill has passed, so each new one flashes
var _debug_t := 0.0


func setup(b: Battle) -> void:
	battle = b
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not battle.thresholds.is_empty():
		_meter = TopBar.new()
		_meter.battle = battle
		_meter.fractures_only = true
		_meter.ease_rate = GROW_RATE
		_meter.custom_minimum_size = Vector2(WIDTH, 50)
		add_child(_meter)
	_salvage = _row(Templates.say("hud.salvage"))
	_anathema = _row(Templates.say("hud.anathema"))
	_drops = VBoxContainer.new()
	_drops.add_theme_constant_override("separation", 4)
	_drops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drops)
	_show_counts(0.0)


## A line of the summary: its name at the left and its number at the right, the number returned.
func _row(name: String) -> Label:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(WIDTH, 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var l := Hud.label(name, 18, Palette.HUD, Hud.mono())
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var v := Hud.label("", 22, Palette.INK, Hud.mono())
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	return v


## The fight is over: read what it pays and play it.
func play() -> void:
	if battle == null:
		return
	_pay = battle.fight_pay()
	_dropped = battle.fight_drops()
	if SUMMARY_DEBUG and int(_pay.get("menace", 0)) == 0:
		_pay = {"menace": 300, "bonus": Battle.pack_bonus()}   # the debug's stand-in: a formation's fall, so there is a growth to judge
	if SUMMARY_DEBUG and _dropped.is_empty() and battle.boss != null:
		var d := battle.drop_of(battle.boss)   # the debug's stand-in: the battle's boss's drop
		if not d.is_empty():
			d["name"] = battle.boss.display_name
			_dropped = [d]
	for c in _drops.get_children():
		_drops.remove_child(c)
		c.queue_free()
	for d in _dropped:
		var kind := str(battle.db.loot.get(str(d["kind"]), {}).get("name", d["kind"]))
		var line := Hud.label(Templates.say("log.drops", {"name": str(d["name"]), "kind": kind, "loot": battle.loot_text(d)}), 16, Palette.INK)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(WIDTH, 0)
		_drops.add_child(line)
	_t = 0.0
	_debug_t = 0.0
	if _meter != null:
		_meter.preview_meter = -1.0
		_meter.snap()   # stands where the battle stands, with no move to show yet
		_passed = _meter.fractures_shown()
	_show_counts(0.0)


## What the fight earned: "menace" the tally gains, "salvage" it banks (its kills' and what its
## fallen dropped), "meter" the meter's gain.
func earned() -> Dictionary:
	var menace := int(_pay.get("menace", 0))
	var before := battle.menace_killed if battle != null else 0
	var dropped := 0
	for d in _dropped:
		dropped += int(d.get("salvage", 0))
	return {"menace": menace, "salvage": Campaign.salvage_for(before + menace) - Campaign.salvage_for(before) + dropped, "meter": menace + int(_pay.get("bonus", 0))}


## Anathema in pips, the threat rating's unit the map shows: whole, or to the hundredth a worn
## pack pays.
static func pips(menace: int) -> String:
	if menace % ContentDB.MENACE_PER_PIP == 0:
		return str(menace / ContentDB.MENACE_PER_PIP)
	return ("%.2f" % (float(menace) / ContentDB.MENACE_PER_PIP)).rstrip("0")


func _show_counts(k: float) -> void:
	var e := 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
	var got := earned() if battle != null else {"menace": 0, "salvage": 0}
	_salvage.text = Templates.say("hud.gain", {"n": roundi(int(got["salvage"]) * e)})
	# Anathema counts in whole pips, its hundredths (a worn pack's share) shown once it arrives.
	var m := int(got["menace"])
	var counted := m if k >= 1.0 else floori(m * e / ContentDB.MENACE_PER_PIP) * ContentDB.MENACE_PER_PIP
	_anathema.text = Templates.say("hud.gain", {"n": pips(counted)})
	# White while counting, settling to the ink.
	var c := Palette.INK.lerp(Color.WHITE, 1.0 - k) if _t >= 0.0 else Palette.INK
	_salvage.add_theme_color_override("font_color", c)
	_anathema.add_theme_color_override("font_color", c)


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if _meter != null:
		if _t >= WAIT_S and _meter.preview_meter < 0.0:
			_meter.preview_meter = float(battle.meter() + int(earned()["meter"]))
		var n := _meter.fractures_shown()
		if n > _passed:
			_passed = n
			_meter.flash("fractures")   # a Fracture passed: the gauge flashes again
	_show_counts(clampf((_t - WAIT_S) / COUNT_S, 0.0, 1.0))
	if SUMMARY_DEBUG:
		_debug_t += delta
		if _debug_t > SUMMARY_DEBUG_EVERY:
			play()
