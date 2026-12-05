class_name ColourTuner
extends RefCounted

## A debug build's colour tuner (Ryan, 30 October: "put in a whole colour wheel or hex entry, as
## I want to try out a lot of things"): the colours that carry a meaning, and the HUD's presets,
## set from the pause menu's COLOURS page and kept in user://settings.cfg, so a pick survives a
## restart and can be judged on the phone. Only what is still in play (Ryan, the same evening:
## "Make sure the colours tab is simplified to only what we need"): the enemy's four violets, the
## meanings, the presets and the chip roles (2 December, the game's since 4 December); white, the
## neutrals and the plaque's look are settled and out of it. Only a debug build with a screen reads
## the saved picks; every other build, and every headless run (tests, tools), draws the scripts'
## defaults.

const SECTION := "colours"
const SETTINGS := "res://game/settings.gd"   # a HUD choice lives in Settings.HUD_OPTIONS
const PALETTE := "res://game/ui/palette.gd"
const MAP := "res://game/battle/battle_map_view.gd"

## [key, heading, script, variable, what it paints]: the page's rows, in order.
const SLOTS := [
	["hud_green", "HUD PRESETS", SETTINGS, "green", "The display colour GREEN: chrome, frames, the grid"],
	["hud_amber", "HUD PRESETS", SETTINGS, "amber", "The display colour AMBER"],
	["hud_blue", "HUD PRESETS", SETTINGS, "blue", "The display colour BLUE"],
	["ENEMY", "THE ENEMY'S VIOLET", PALETTE, "ENEMY", "What a foe does: plaques, an acting foe's glow, its target's marks, rings, bands, routes, the rift's bars and tears"],
	["ENEMY_HOT", "THE ENEMY'S VIOLET", MAP, "ENEMY_HOT", "What the map's violet marks breathe toward; brackets, warnings, the tapped route's pulse"],
	["ENEMY_DEEP", "THE ENEMY'S VIOLET", MAP, "ENEMY_DEEP", "The intent field's dark stripes and a route's crawling gaps"],
	["ENEMY_EDGE", "THE ENEMY'S VIOLET", MAP, "ENEMY_EDGE", "The dark line under the map's violet rings, bands and tags"],
	["HEAT", "MEANINGS", PALETTE, "HEAT", "Heat: the Overheated chip, the gauge, a die's heat, a passive's name"],
	["ENGAGE", "MEANINGS", PALETTE, "ENGAGE", "On the map, a fight to engage: the packs a machine could fight, a fight confirmed and its pulse, the queue's crossed swords"],
	["LOSS", "MEANINGS", PALETTE, "LOSS", "Harm to a unit: a number moved against it, a kill or wreck forecast, DRY, SHORT, NO ROOM"],
	["LOSS_DIM", "MEANINGS", PALETTE, "LOSS_DIM", "A blank entry, a wrecked machine's die, a dying foe's ghost"],
	["SHIELD", "MEANINGS", PALETTE, "SHIELD", "Shield: its gauge and a shield cost"],
	["HULL", "MEANINGS", PALETTE, "HULL", "Hull: its gauge, a hull cost"],
	["GAIN", "MEANINGS", PALETTE, "GAIN", "A number moved in its unit's favour"],
	["FIELD", "MEANINGS", PALETTE, "FIELD", "The White Rhino's field: the tether from its emitter to the Sprite it holds, on its dark edge"],
	["LIGHTS", "MEANINGS", PALETTE, "LIGHTS", "The Giant Sloth's lights over the slots its burst lands on, on their dark edge"],
	["ROLE_BUFF", "CHIP ROLES", PALETTE, "ROLE_BUFF", "A buff: its chip, its mark on the die and its term in text"],
	["ROLE_DEBUFF", "CHIP ROLES", PALETTE, "ROLE_DEBUFF", "A debuff: its chip, what lays it (a keyword, an intent's rider) and its term"],
	["ROLE_ABILITY", "CHIP ROLES", PALETTE, "ROLE_ABILITY", "An ability: its hexagon's edge and glyph, its mark and its term"],
	["ROLE_INTENT", "CHIP ROLES", PALETTE, "ROLE_INTENT", "A Sprite's intent: its plate, its lines, and the words of its moves (All, Countdown, what moves an intent: Lure, Disrupt); the INTENT row lays it"],
	["ROLE_DEATH", "CHIP ROLES", PALETTE, "ROLE_DEATH", "Death: the skull, a Frame the round wrecks or a Sprite it defeats"],
	["ROLE_DEATH_SOLID", "CHIP ROLES", PALETTE, "ROLE_DEATH_SOLID", "Death's solid tile, under DEATH SOLID, inside its black border"],
]

## The COLOURS page's sets for the chip roles, each laying the buff's, the debuff's and the
## Ability's colours at once; the intent has its row (intent_swatches) and Death its own swatches.
## E is the game's (Palette's ROLE_ colours, whose note has his words for each), off Ryan's pick of D
## (4 December: "D works the best by far"); D is his pick as it was, beside it.
const ROLE_PRESETS := {
	"d": {"ROLE_BUFF": "5cff6a", "ROLE_DEBUFF": "e040ff", "ROLE_ABILITY": "5cd8ff"},
	"e": {"ROLE_BUFF": "30ff50", "ROLE_DEBUFF": "ff40c0", "ROLE_ABILITY": "6b7b93"},
}

## The intent's swatches on the COLOURS page, each laying ROLE_INTENT, which its plate, its words and
## its lines wear alike (Ryan, 5 December: "Intent chips and lines need to be the same colour,
## regardless of what we do"), with the debuff and heat beside it, so one swatch undoes another, and
## never moving the map's violets, which were picked there ("we should definitely not be setting the
## map intent colours to anything we're changing here. The colour was chosen there, precisely"). The
## violet is the map's deep violet brightened ("Try Intents violet a bit brighter", off "I'd like to
## see that darker one from the skirmish, actually, as our intent here"), and his red has heat at
## either of two oranges ("I'd like to see intent red at the current ff2000, with both heat ff5000
## and ff6000 as options"). The DEBUFF row keeps the violet intent and gives the debuff and heat the
## red and the orange, each way round ("Debuffs to ff2000 heat ff6000 / Debuffs ff6000 heat
## ff2000"). docs/measurements.md, 5 December.
const BRIGHT_VIOLET := "7f3ae6"
const RED_INTENT := "ff2000"
const RED_HEATS := {"red50": "ff5000", "red60": "ff6000"}
const INTENT_SWATCH_LABELS := {"violet": "VIOLET", "red50": "RED 50", "red60": "RED 60"}
const DEBUFF_HEATS := {"debuff20": ["ff2000", "ff6000"], "debuff60": ["ff6000", "ff2000"]}
const DEBUFF_SWATCH_LABELS := {"debuff20": "20 / 60", "debuff60": "60 / 20"}

static func intent_swatches() -> Dictionary:
	var base := defaults()
	var debuff := (base["ROLE_DEBUFF"] as Color).to_html(false)
	var out := {"violet": {"ROLE_INTENT": BRIGHT_VIOLET, "ROLE_DEBUFF": debuff, "HEAT": (base["HEAT"] as Color).to_html(false)}}
	for id in RED_HEATS:
		out[id] = {"ROLE_INTENT": RED_INTENT, "ROLE_DEBUFF": debuff, "HEAT": RED_HEATS[id]}
	return out


## The DEBUFF row: the bright violet intent, the debuff and heat a red and an orange.
static func debuff_swatches() -> Dictionary:
	var out := {}
	for id in DEBUFF_HEATS:
		out[id] = {"ROLE_INTENT": BRIGHT_VIOLET, "ROLE_DEBUFF": DEBUFF_HEATS[id][0], "HEAT": DEBUFF_HEATS[id][1]}
	return out


static var _defaults := {}    # key -> Color, as the scripts declare them
static var _picks := {}       # key -> Color, the tuner's settings


## Whether this run keeps picks: a debug build with a screen.
static func enabled() -> bool:
	return OS.is_debug_build() and DisplayServer.get_name() != "headless"


static func slot(key: String) -> Array:
	for s in SLOTS:
		if s[0] == key:
			return s
	return []


## The value each slot's script declares, read once before any pick lands.
static func defaults() -> Dictionary:
	if _defaults.is_empty():
		for s in SLOTS:
			_defaults[s[0]] = _read(s)
	return _defaults


static func value(key: String) -> Color:
	var s := slot(key)
	return _read(s) if not s.is_empty() else Color.MAGENTA


static func is_set(key: String) -> bool:
	return _picks.has(key)


static func picks() -> Dictionary:
	return _picks.duplicate()


## The saved picks into the scripts (Settings.apply, once a run).
static func load_saved(cf: ConfigFile) -> void:
	defaults()
	_picks.clear()
	if enabled() and cf.has_section(SECTION):
		for key in cf.get_section_keys(SECTION):
			var hex := str(cf.get_value(SECTION, key, ""))
			if not slot(key).is_empty() and Color.html_is_valid(hex):
				_picks[key] = Color.html(hex)
	apply()


## Every slot to its pick, else to its default; then the HUD colour from its (perhaps picked)
## choice.
static func apply() -> void:
	var base := defaults()
	for s in SLOTS:
		var key: String = s[0]
		_write(s, _picks[key] if _picks.has(key) else base[key])
	Palette.HUD = Settings.HUD_OPTIONS.get(Settings.hud, Settings.HUD_OPTIONS[Settings.DEFAULT_HUD])


static func set_colour(key: String, c: Color, save := true) -> void:
	if slot(key).is_empty():
		return
	defaults()
	_picks[key] = Color(c, 1.0)
	apply()
	if save:
		_save()


## Several picks at once (a chip-role preset, an intent swatch), saved once; a pick at its slot's
## default lifts that slot's pick, so COPY lists only what moved.
static func lay(picks: Dictionary, save := true) -> void:
	var base := defaults()
	for k in picks.keys():
		var key := str(k)
		if slot(key).is_empty():
			continue
		var c := Color(Color(str(picks[k])), 1.0)
		if c.to_html(false) == (base[key] as Color).to_html(false):
			_picks.erase(key)
		else:
			_picks[key] = c
	apply()
	if save:
		_save()


## Whether every pick of `picks` stands as it lays it (its preset's button filled).
static func laid(picks: Dictionary) -> bool:
	return picks.keys().all(func(k) -> bool: return value(str(k)).to_html(false) == Color(str(picks[k])).to_html(false))


static func reset(key: String, save := true) -> void:
	_picks.erase(key)
	apply()
	if save:
		_save()


static func reset_all(save := true) -> void:
	_picks.clear()
	apply()
	if save:
		_save()


## The picks as text to paste into a message: one line a slot, its key and its hex.
static func export_text() -> String:
	var lines := PackedStringArray()
	for s in SLOTS:
		if _picks.has(s[0]):
			lines.append("%s #%s" % [s[0], (_picks[s[0]] as Color).to_html(false)])
	return "\n".join(lines) if not lines.is_empty() else "No colours changed."


static func _read(s: Array) -> Color:
	if s[2] == SETTINGS:
		return Settings.HUD_OPTIONS.get(s[3], Color.MAGENTA)
	var v: Variant = (load(s[2]) as Script).get(s[3])
	return v if v is Color else Color.MAGENTA


static func _write(s: Array, c: Color) -> void:
	if s[2] == SETTINGS:
		Settings.HUD_OPTIONS[s[3]] = c
	else:
		(load(s[2]) as Script).set(s[3], c)


static func _save() -> void:
	if not enabled():
		return
	var cf := ConfigFile.new()
	cf.load(Settings.PATH)
	if cf.has_section(SECTION):
		cf.erase_section(SECTION)
	for key in _picks.keys():
		cf.set_value(SECTION, key, (_picks[key] as Color).to_html(false))
	cf.save(Settings.PATH)
