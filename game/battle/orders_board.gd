class_name OrdersBoard
extends Control

## The strip between the map and the buttons, while no readout is held. The readout keeps a
## strip of its own so that, held, it never covers a hex someone wants to tap (Ryan, 28
## September: an overlay on the map would make selecting under it annoying); empty, the
## strip read as a black gap on a tall phone, so it carries the orders board while it
## waits. What a player wants at a glance (Ryan, 29 September): every machine's hull (no
## shield: the fight's, full as every fight opens), what it can still do this turn (the only
## place that says so: Ryan, 9 November, the pip on the map retired as clutter), and whether a
## hunter is after it; the turn; the enemy on the field as a count; what the enemy's turn will do
## to the gate. Not the gate's integrity, the rift's count or the Fractures (the top bar's
## gauges), not the nearest pack (the map is faster). The display dresses it: a bytes readout ticking in the corner, and a
## line whose text changed settles from a scramble. Covered (drawn blank) while the
## readout is up. The LOG button at its corner belongs to the screen and opens the full log.

var battle: Battle
var walks: Callable = Callable()     # -> Dictionary: every pack's walk on the enemy's turn (the map's)
var covered: Callable = Callable()   # -> bool: the readout panel is up
var playing: Callable = Callable()   # -> bool: the movement phase is playing

const ROW_H := 24.0
const SETTLE := 0.45   # seconds a changed line spends scrambled
const BAR_W := 54.0
const BAR_H := 10.0   # one gauge, the hull, so a little heavier than the two it replaced
const BADGE_H := 19.0 # a fight's badge on a machine's row (Hud.engage_badge), its rim clear of the rows above and below (Ryan, 24 November: "Shrink the chips slightly in the info panel so they don't clip")

var _t := 0.0
var _last: Dictionary = {}    # line key -> text last drawn, to see a change
var _changed: Dictionary = {} # line key -> when it changed


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if battle == null or (covered.is_valid() and covered.call()):
		return
	var hud := Palette.HUD
	var mono := Hud.mono()
	var frame := int(_t * 18.0)
	Hud.brackets(self, Rect2(Vector2.ZERO, size), 12.0, Color(hud, 0.55), 1.0)
	# Header: the board's name at the left, the display's bytes before the LOG button.
	var y := 17.0   # the header two down and a size up, at full strength (Ryan, 29 September: its top half read dimmed on the phone)
	draw_string(mono, Vector2(10.0, y), _title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(hud, 0.9))
	draw_string(mono, Vector2(0.0, y), Hud.hex_bytes(4, frame, 3), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 76.0, 12, Color(hud, 0.45))
	draw_line(Vector2(10.0, y + 6.0), Vector2(size.x - 10.0, y + 6.0), Color(hud, 0.22), 1.0)
	y += ROW_H
	# The machines, one row each, in the team's order: name, hull, order, contact.
	var split := size.x * 0.64   # the field column starts here
	var rows := _rows()
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var key := "m%d" % i
		var x := 10.0
		_text(mono, Vector2(x, y), _settled(key + "n", r["name"], frame), 13, Color(hud, 0.95), 118.0)
		x += 124.0
		var u: Unit = r["unit"]
		# The hull alone: the shield is the fight's, full as every fight opens (the long wall brief
		# 7.5; Ryan, 9 November: "Lower panel shows shield still").
		_bar(Rect2(x, y - 10.0, BAR_W, BAR_H), u.hull, u.hull_max, Palette.HULL)
		x += BAR_W + 12.0
		_text(mono, Vector2(x, y), _settled(key + "o", r["order"], frame), 13, r["colour"], 90.0)
		x += mono.get_string_size(r["order"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
		if int(r["fight"]) > 0:
			# The fight it is in, as the map numbers it on the pack: the crossed swords and its place
			# in the queue (Ryan, 24 November: "The info panel should indicate that icon with the
			# number for machines involved in that fight").
			x = Hud.engage_badge(self, Vector2(x - 4.0, y - 5.0), int(r["fight"]), BADGE_H, true).end.x + 10.0
		if not str(r["meets"]).is_empty():
			_text(mono, Vector2(x, y), _settled(key + "c", r["meets"], frame), 13, Color(Palette.ENEMY, 0.9), split - x - 8.0)
		y += ROW_H
	# The field, at the right.
	var fy := 15.0 + ROW_H + 2.0
	var lines := _field_lines()
	for j in range(lines.size()):
		var line: Array = lines[j]
		_text(mono, Vector2(split, fy), _settled("f%d" % j, line[0], frame), 12, line[1], size.x - split - 10.0)
		fy += ROW_H


func _text(font: Font, at: Vector2, s: String, px: int, col: Color, width: float) -> void:
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, maxf(20.0, width), px, col)


## A thin gauge on a dark ground, the colour of what it measures, wearing its scale (Hud.ticks).
func _bar(r: Rect2, now: int, top: int, col: Color) -> void:
	draw_rect(r.grow(1.0), Color(Palette.BG, 0.9))
	draw_rect(r, Color(col, 0.25))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(now) / maxf(1.0, float(top)), 0.0, 1.0), r.size.y)), col)
	Hud.ticks(self, r, now, top, col)


## A line's text, scrambled for a moment after it changed, so a number is seen to settle.
func _settled(key: String, text: String, frame: int) -> String:
	if _last.get(key, null) != text:
		_last[key] = text
		_changed[key] = _t
	if _t - float(_changed.get(key, -10.0)) < SETTLE:
		return Hud.scramble(text, frame, key.hash() % 97)
	return text


func _title() -> String:
	var turn := "%02d" % (battle.field.phase + 1)
	if playing.is_valid() and playing.call():
		return Templates.say("hud.board_moving", {"turn": turn})
	match battle.state:
		Battle.State.PLAN:
			return Templates.say("hud.board_orders", {"turn": turn})
		Battle.State.SKIRMISH:
			return Templates.say("hud.board_fight", {"turn": turn})
	return Templates.say("hud.board_over")


## One entry per machine: its unit (for the gauges), what it can still do this turn (READY,
## MOVED, ONE MORE, SPENT, its order, CAUGHT) and which hunter is after it: the one whose tag it
## wears on the map, its prey. A caught
## machine names its fight there instead, as an order names its pack (Ryan, 2 November: the catch
## reads as its attack order): CAUGHT > the hunter that caught it, +1 a hunter more. `fight` is the
## place in the queue of the fight it is in (fight_numbers), 0 for none.
func _rows() -> Array:
	var out: Array = []
	var shown: Dictionary = walks.call() if walks.is_valid() else {}
	var fights := fight_numbers(battle)
	var hunting := battle.field.hunting(shown)
	for m in battle.mechs():
		# The ladder's words for the engine's states (Battle.state_of): CAUGHT in the enemy's violet,
		# SPENT dimmed, an order its pack's name.
		var order := Templates.say("hud.ready")
		var col := Palette.HUD
		var caught := battle.catchers_of(m)
		match battle.state_of(m):
			"caught":
				order = Templates.say("hud.caught_row")
				col = Palette.ENEMY
			"spent":
				order = Templates.say("hud.spent")
				col = Color(Palette.HUD, 0.45)
			"ordered":
				order = Templates.say("hud.ordered", {"pack": _short(battle.order_of(m).display_name)})
			"moved":
				order = Templates.say("hud.moved")
			"one_more":
				order = Templates.say("hud.one_more")
		var meets := ""
		if caught.size() > 1:
			meets = Templates.say("hud.caught_by_more", {"hunter": _short((caught[0] as Unit).display_name), "n": caught.size() - 1})
		elif not caught.is_empty():
			meets = Templates.say("hud.caught_by", {"hunter": _short((caught[0] as Unit).display_name)})
		elif hunting.has(m.id):
			meets = Templates.say("hud.hunted_by", {"hunter": _short((hunting[m.id][0] as Unit).display_name)})
		out.append({"unit": m, "name": m.display_name.to_upper(), "order": order, "meets": meets, "colour": col, "fight": int(fights.get(m.id, 0))})
	return out


## Each machine in a fight waiting, by id, to that fight's place in the order ENGAGE opens them
## (Battle.fights_waiting, the map's queue), from 1: a pack's fight holds the machines ordered onto
## it, a catch the machine caught and those ordered onto its hunters.
static func fight_numbers(b: Battle) -> Dictionary:
	var out := {}
	if b.state != Battle.State.PLAN:
		return out
	var waiting := b.fights_waiting()
	for k in range(waiting.size()):
		var q: Dictionary = waiting[k]
		var onto: Array = []
		if q["target"] != null:
			onto = [q["target"]]
		else:
			var prey: Unit = q["prey"]
			out[prey.id] = k + 1
			for f in b.forced:
				if f["prey"] == prey:
					onto = f["hunters"]
		for uid in b.orders.keys():
			if onto.has(b.orders[uid]) and not out.has(int(uid)):
				out[int(uid)] = k + 1
	return out


## The packs on the field as a count (no count of what they hold: a pack's formation says it,
## the fights-picked row; the HOSTILES total went on 2 December, Ryan: "Both go"), and what the
## enemy's turn will do to the gate.
func _field_lines() -> Array:
	var packs := battle.field.packs()
	var lines: Array = [[Templates.say("hud.packs", {"n": "%02d" % packs.size()}), Color(Palette.HUD, 0.75)]]
	if battle.state == Battle.State.PLAN:
		if not battle.forced.is_empty():
			lines.append([Templates.say("hud.caught_first", {"n": battle.forced.size()}), Color(Palette.ENEMY, 0.9)])
		elif not battle.orders.is_empty():
			lines.append([Templates.say("hud.orders_ready"), Color(Palette.HUD, 0.9)])
		# The strikes the walks carry and what they take off the gate's bar (Battlefield.strikes_of,
		# the one query the round's showing reads too).
		var strikes: Array = battle.field.strikes_of(walks.call() if walks.is_valid() else {})
		var struck := 0
		for st in strikes:
			struck += int(st["hit"])
		if not strikes.is_empty():
			lines.append([Templates.say("hud.gate_strikes", {"n": strikes.size(), "hit": struck}), Color(Palette.ENEMY, 0.9)])
		else:
			lines.append([Templates.say("hud.gate_clear"), Color(Palette.HUD, 0.5)])
	return lines


## "ghoul squad" -> "GHOUL": the pack's kind, the word that tells it apart.
func _short(name: String) -> String:
	return name.split(" ")[0].to_upper()
