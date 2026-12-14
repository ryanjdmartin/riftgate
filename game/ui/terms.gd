class_name Terms
extends RefCounted

## The terms the keywords list defines (its reach, keywords, rules on a component, statuses and
## the keywords a foe's move carries: PauseMenu.GLOSSARY), each with its icon and its colour: the one
## table the die's marks, the chips and shown text read, so a term looks the same wherever it shows
## (Ryan, 30 October: "standardize the keyword colours ... We don't need a unique colour for each
## keyword, obviously. Just groups that kind of make sense. Neutral white or grey or whatever is also
## available ... Stay away from HUD colour obviously"). A term's group is the role its chip wears
## (Ryan, 4 December: "I think die marks and readouts should follow the same colours, yes"), never
## the HUD colour, which is decoration:
##   buff     a buff, and what lays one
##   debuff   a debuff, and what lays one (a keyword, a Sprite's rider)
##   ability  a unit's own rule: an Ability chip's status, a Sprite's own way of fighting (Drain)
##   intent   a Sprite's move: its words (All, Countdown) and what moves it (Lure, Disrupt)
##   heat     heat's orange: the overheat (Ryan, 5 December: "Debuffs to ff2000 heat ff6000")
##   shield   the shield's blue: a price paid in shield
##   hull     the hull's colour: a price paid in hull
##   plain    ink: a shape, a reach, a rule, a keyword that lays nothing (Chain, Dispel, Cleanse)
## A status's group is its kind (Effects.status_kind) and a keyword's the kind of the status it lays
## (Face.KEYWORD_STATUS), which a test holds. Ids are the vocabulary's (content/vocabulary.json); a
## test ties the table to it, so a term added or renamed there fails the build until it has its row
## here. A glyph "" draws none.
const TABLE := {
	# Damage: the three ways it lands (the standard's rule 39), listed and never matched in a line.
	"damage_hit": ["", "plain"], "damage_suffer": ["", "plain"], "damage_lose": ["", "plain"],
	# Reach.
	"direct": ["aim_direct", "plain"], "indirect": ["aim_indirect", "plain"],
	# Keywords.
	"cleave": ["cleave", "plain"], "penetrate": ["penetrate", "plain"],
	"every_foe": ["aim_every_foe", "plain"], "every_ally": ["aim_every_ally", "plain"], "every_other_ally": ["aim_every_other_ally", "plain"],
	"rapid": ["rapid", "plain"], "instant": ["instant", "plain"],
	"ablate": ["ablate", "debuff"], "shock": ["shock", "debuff"], "chain": ["chain", "plain"],
	"brittle": ["brittle", "debuff"], "sap": ["sap", "debuff"],
	"aftershock": ["aftershock", "debuff"],   # the Giant Sloth's lights' rider (30 November): a hit bringing another
	"volatile_gas": ["gas", "debuff"],   # the Cottonmouth's Canister's (27 November): its own cloud
	"cryo": ["cryo", "debuff"], "lure": ["lure", "intent"], "disrupt": ["disrupt", "intent"],
	"suppress": ["suppress", "debuff"],
	"invert": ["invert", "debuff"],   # the White Rhino's (27 November): its field, a magnet's mark: where the blows go
	"dispel": ["dispel", "plain"], "cleanse": ["cleanse", "plain"],
	"expose": ["exposed", "debuff"],
	"jam": ["blank", "debuff"], "corrupt": ["corrupt", "debuff"],
	# Rules on a component.
	"targets": ["", "plain"], "strikes": ["strikes", "plain"],   # its mark after a total, the hits it is over (Ryan, 9 December: "have hits be an icon")
	"gated": ["", "plain"], "fixed": ["", "plain"],
	"cooldown": ["cooldown", "plain"],
	"volatile": ["hull", "hull"], "shield_cost": ["shield", "shield"],
	"ignores_armour": ["", "plain"],
	"team_rerolls": ["reroll", "plain"],
	# Statuses.
	"ablating": ["ablate", "debuff"], "scorched": ["scorch", "debuff"], "primed": ["primed", "buff"],
	"overcharged": ["overcharge", "buff"], "enraged": ["overcharge", "buff"], "golden": ["overcharge", "ability"], "shocked": ["shocked", "debuff"],
	"rage": ["rapid", "ability"],   # the Nemesis's Rage (23 November): its Knuckles Instant, the fists' mark
	"charged": ["charged", "buff"], "supercooled": ["supercooled", "buff"],
	"brittled": ["brittle", "debuff"], "aftershocked": ["aftershock", "debuff"], "vitriol": ["vitriol", "debuff"], "gassed": ["gas", "debuff"], "spun_up": ["spin", "buff"], "ricochet": ["ricochet", "buff"],
	"caustic_coating": ["caustic", "buff"],   # the Cottonmouth's Stalker I (28 November): what eats a hit's armour and then bites harder; its own mark, a drop
	"parry": ["parry", "buff"],   # the Beam Buckler's return (19 November): its stacks on the next weapon's hits, a shield turning a blow
	"max_overdrive": ["overdrive", "buff"],   # the Puffin's Afterburner (7 December): every stack Ablate on the next weapon's target at once, a round driven by Ablate's flame
	"buckler_up": ["buckler", "buff"],   # the Beam Buckler's guard (29 November: "Buckler Up"), what turns its blocked damage into Parry
	"knell": ["knell", "debuff"], "omen": ["eye", "debuff"],   # the dooms a Sprite lays on a Frame (29 November)
	"approach": ["lock", "ability"],   # the Pilgrim's walk, its knife locked behind it (29 November)
	"aile_boost": ["rapid", "buff"], "aile_blitz": ["rapid", "buff"], "aile_assault": ["rapid", "buff"],   # the Aile Booster's dash, the Rapid piece's own mark
	"burrowed": ["seal", "ability"], "drill_out": ["spin", "ability"],   # the Mole's (16 November): its armoured form under, the shell's mark; its drill out of its bore
	"inverted_polarity": ["invert", "debuff"],   # the White Rhino's field (27 November): the magnet, since it turns where the blows go
	"rhino_drone": ["drone", "debuff"],   # the White Rhino's Enforcer (27 November): its drone from above, with the Suppress it brings
	"sonic_needle": ["needle", "debuff"],   # the Echidna's (20 November): a spike ringing in its foe, a conductor of Chain that hits harder later; its own mark, so it never reads as Shocked
	"applied_momentum": ["spin", "debuff"],   # the Mole's momentum laid in a foe: the drill's turn (its Conserved Momentum a store, a bar under the heat as every store is)
	"frozen_momentum": ["hardened", "debuff"],   # the Glacial Mole's drill (24 November): its own mark, never Applied Momentum's
	"heated_momentum": ["scorch", "debuff"],      # the Magma Mole's drill: its own mark
	"frozen": ["seal", "debuff"],                # what keeps the Cryo through a cash: the shell's mark, never Cryo's own
	"mine": ["mine", "debuff"],
	"essence": ["essence", "ability"], "essence_flare": ["essence_flare", "buff"],   # the Ammit's count and its Tap's buff (12 and 15 November)
	"braced": ["armoured", "buff"], "barrier": ["barrier", "buff"], "ward": ["ward", "buff"], "hardened": ["hardened", "buff"],
	"phased": ["phased", "buff"], "phasing": ["phased", "buff"], "guarded": ["lock", "ability"], "sealed": ["seal", "ability"], "ore_plate": ["hopper", "ability"], "changed_over": ["carriage_a", "ability"],
	"suppressed": ["suppress", "debuff"], "webbed": ["web", "debuff"],
	"numbed": ["numbed", "buff"], "paradox": ["paradox", "debuff"], "cryoed": ["cryo", "debuff"],
	"exposure": ["exposed", "debuff"], "pinned": ["pin_brittle", "debuff"], "sapped": ["sap", "debuff"], "juggernaut": ["juggernaut", "ability"], "seared": ["pin_ablate", "debuff"],
	"corrupted": ["corrupt", "debuff"], "jammed": ["blank", "debuff"],
	"risen": ["rises", "buff"], "regenerating": ["regenerating", "buff"], "swallowed": ["swallowed", "debuff"],
	"coolant": ["coolant", "buff"],   # the commander's Cold Front (4 December): Heat lost a stack a turn, heat's mark going down
	"appropriated": ["taken", "ability"],   # what a foe took off a machine (Gilgamesh's, 16 November; the steal's mark until then)
	"aloft": ["aloft", "buff"],   # a foe out of the dice's reach (the Roc's Stoop's until the wind-ups went, 29 November)
	"ability": ["", "ability"],   # a unit's own mechanic, no buff or debuff (8 November): its chips carry their own marks
	"overheated": ["heat", "heat"], "broken": ["shieldbreak", "debuff"], "rebooting": ["shield_vent", "plain"],   # the reboot's three states (13 November), read off the gauges: no status of the engine's table; Broken a debuff, as its chip says
	# A foe's moves: the keywords they carry, the list's last heading. A foe-side word without a row
	# here (its aim, its menace, the seal) is the engine's and stays out of the list.
	"scorch": ["scorch", "debuff"], "golden_rage": ["overcharge", "ability"], "swallow": ["swallowed", "debuff"],
	"self_destruct": ["blast", "intent"], "all": ["all", "intent"], "every_sprite": ["aim_every_foe", "intent"], "countdown": ["warning", "intent"],
	"last_act": ["last_gasp", "ability"], "parts": ["parts", "ability"],
	"drain": ["drain", "ability"],   # the Vampire Lord's (31 October): a blow that regrows what it took from the hull
	"timid": ["timid", "ability"],   # the goblins' (20 November): a foe that strikes only with a buff on it or coming
}

## The keywords that shape a hit rather than do something to a foe (an area, Rapid, Instant): the
## die keeps them on its rail, never in a debuff's gear (DieFaceView.inside_effect).
const SHAPES := ["cleave", "penetrate", "rapid", "instant"]

## A die entry's own mark, by the engine's prefix on its status id, and the term it reads as.
const ENTRY_MARKS := {"corrupted": "corrupted", "disabled": "jammed"}
## An engine status keyed apart from its term: a machine's Ablating reading as the foe's, the
## swallower's hold as the Swallowed it lays. Each reads as a term the table holds (a test).
const ALIASES := {"ablating_mech": "ablating", "brittled_mech": "brittled", "exposure_mech": "exposure", "swallowing": "swallowed"}

## Terms never matched in prose: names a shown text uses as a plain word in their place
## ("Targets any front-rank foe", a move that "Strikes twice"), and the three ways damage lands,
## whose words are a label's ("When Hit") and a line's own verbs.
const UNMATCHED := ["targets", "strikes", "damage_hit", "damage_suffer", "damage_lose"]

## An offhand form's term id (the Macaque's Beam Rifle is "offhand:beam_rifle"): a name text taps
## like a term's, with no row in the table above (no icon, ink), its tip the form's own line
## (Ryan, 2 December: "tapping each offhand name should pop up its tip, that which gets applied to
## its weapon").
const FORM := "offhand:"

static var _rx: RegEx = null          # every matched name, longest first, with a number after it
static var _skip_rx: RegEx = null     # names of things that hold a term's word (the Web Bomb)
static var _by_name: Dictionary = {}  # a shown name or form -> its term ids, the keyword's first
static var _holders: Array[String] = []  # the names _skip_rx holds, longest first


static func has(id: String) -> bool:
	return TABLE.has(id)


static func glyph(id: String) -> String:
	return str(TABLE.get(id, ["", "plain"])[0])


## A status whose chip shows its state as its mark, a glyph for each count and no number: the
## Clydesdale's Changed Over, A while Carriage Alpha is active and B while Carriage Bravo is (Ryan,
## 2 December: "something that shows A or B for the two sets, so you don't need to tap").
const STACK_GLYPHS := {"changed_over": ["carriage_a", "carriage_b"]}


## The mark a status's chip wears at `stacks` where its state is its mark (STACK_GLYPHS), else "".
static func glyph_at(id: String, stacks: int) -> String:
	var marks: Array = STACK_GLYPHS.get(id, [])
	return "" if marks.is_empty() else str(marks[clampi(stacks, 1, marks.size()) - 1])


static func group(id: String) -> String:
	return str(TABLE.get(id, ["", "plain"])[1])


## A group's colour, read live, so a debug build's COLOURS page moves it (ColourTuner).
static func group_colour(g: String) -> Color:
	match g:
		"buff":
			return Palette.ROLE_BUFF
		"debuff":
			return Palette.ROLE_DEBUFF
		"ability":
			return Palette.ROLE_ABILITY
		"intent":
			return Palette.ROLE_INTENT
		"heat":
			return Palette.HEAT
		"shield":
			return Palette.SHIELD
		"hull":
			return Palette.HULL
	return Palette.INK


## The groups a term may sit in (group_colour's).
const GROUPS := ["buff", "debuff", "ability", "intent", "heat", "shield", "hull", "plain"]


static func colour(id: String) -> Color:
	return group_colour(group(id))


## The term an engine status stands for: its own id, an alias's, or a component's mark by its
## prefix ("corrupted_2"; an entry a foe switched off, the engine's "disabled_2", reads Jammed);
## "" when the list defines none (a store with no term of its own).
static func of_status(status_id: String) -> String:
	if ALIASES.has(status_id):
		return str(ALIASES[status_id])
	for prefix in ENTRY_MARKS.keys():
		if status_id.begins_with(prefix):
			return str(ENTRY_MARKS[prefix])
	return status_id if TABLE.has(status_id) else ""


## A status's colour on its chip: its term's, or ink when the list defines none.
static func status_colour(status_id: String) -> Color:
	var term := of_status(status_id)
	return colour(term) if not term.is_empty() else Palette.INK


## What one term is, over its tip: the list's headings (PauseMenu.GLOSSARY) for one.
const KINDS := {"damage": "DAMAGE", "reach": "REACH", "keyword": "KEYWORD", "component_property": "RULE ON A COMPONENT", "status": "STATUS", "foe": "A SPRITE'S MOVE"}
## A status's heading by what it is to its unit (Effects.status_kind; Ryan, 9 November: buffs and
## debuffs "clearly labeled as such, so that it's clear what gets purged").
const STATUS_KINDS := {"buff": "BUFF // A PURGE TAKES IT", "debuff": "DEBUFF", "ability": "ABILITY // NOTHING STRIPS IT"}


## The list's entry for a term, for its tip: its name, its line and what kind of term it is, a
## status's by what it is to its unit.
static func entry(id: String, db: ContentDB = null) -> Dictionary:
	if db == null:
		db = ContentDB.load_default()
	if id.begins_with(FORM):
		var form: Dictionary = db.offhand_forms().get(id.trim_prefix(FORM), {})
		return {"id": id, "name": str(form.get("name", id)), "codex": str(form.get("description", "")), "heading": ""}
	var e: Dictionary = db.vocabulary.get(id, {})
	var heading := str(KINDS.get(str(e.get("category", "")), ""))
	if str(e.get("category", "")) == "status":
		heading = str(STATUS_KINDS.get(Effects.status_kind(engine_status(id)), heading))
	return {"id": id, "name": str(e.get("name", id)), "codex": str(e.get("codex", "")), "heading": heading}


## The engine's status a status term names: its own id, or the engine's where an alias keys it apart
## (a machine's Ablating reading as the foe's).
static func engine_status(term_id: String) -> String:
	for k in ALIASES.keys():
		if str(ALIASES[k]) == term_id and Effects.STATUS.has(str(k)) and not Effects.STATUS.has(term_id):
			return str(k)
	for prefix in ENTRY_MARKS.keys():
		if str(ENTRY_MARKS[prefix]) == term_id:
			return str(prefix)   # a die entry's mark, by the engine's own prefix (Jammed is its "disabled")
	return term_id


## `text` cut into runs, each {text, terms}: a term the list defines, by its name or a keyword's
## verb form ("Exposes"), with a number after it ("Spread 2", "Brittle N"), carries its ids (two
## where a keyword and the status it leaves share a name: Cryo, Brittle); the rest has none. A name
## inside the name of a component, a module, a chassis, a passive or a foe (the Web Bomb, the
## Pocket Paradox) is no term there.
## Case counts: shown text writes a term with its capital, so a plain "shield" stays a word.
static func split(text: String) -> Array:
	_build()
	var out: Array = []
	if text.is_empty() or _rx == null:
		return [{"text": text, "terms": []}]
	var skips: Array = []
	if _skip_rx != null:
		for m in _skip_rx.search_all(text):
			skips.append(Vector2i(m.get_start(), m.get_end()))
	var at := 0
	for m in _rx.search_all(text):
		var start := m.get_start()
		var inside := false
		for s in skips:
			if start >= s.x and start < s.y:
				inside = true
				break
		if inside or start < at:
			continue
		if start > at:
			out.append({"text": text.substr(at, start - at), "terms": []})
		out.append({"text": m.get_string(), "terms": _by_name.get(m.get_string(1), [])})
		at = m.get_end()
	if at < text.length():
		out.append({"text": text.substr(at), "terms": []})
	return out


## The matcher, built once from the vocabulary: every implemented term the list shows by its
## name, a keyword by its verb forms too ("Suppresses", "Suppressing"), longest first.
static func _build() -> void:
	if _rx != null:
		return
	var db := ContentDB.load_default()
	var names: Array[String] = []
	_by_name.clear()
	for kind in PauseMenu.GLOSSARY:
		for id in db.vocabulary.keys():
			var e: Dictionary = db.vocabulary[id]
			if str(e.get("category", "")) != str(kind[0]) or str(e.get("status", "")) != "implemented" or UNMATCHED.has(str(id)):
				continue
			var name := str(e.get("name", ""))
			if name.is_empty():
				continue
			var forms: Array[String] = [name]
			if str(kind[0]) == "keyword":
				forms.append_array(verb_forms(name))
			for f in forms:
				if not _by_name.has(f):
					_by_name[f] = []
					names.append(f)
				if not (_by_name[f] as Array).has(str(id)):
					(_by_name[f] as Array).append(str(id))
	# An offhand's forms by their names (the Macaque's), each its own term keyed apart from the
	# vocabulary's ids, its tip the form's line (entry).
	var forms := db.offhand_forms()
	for fid in forms.keys():
		var name := str((forms[fid] as Dictionary).get("name", ""))
		if name.is_empty() or _by_name.has(name):
			continue
		_by_name[name] = [FORM + str(fid)]
		names.append(name)
	names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var alt: PackedStringArray = []
	for n in names:
		alt.append(_escape(n))
	_rx = RegEx.new()
	_rx.compile("\\b(" + "|".join(alt) + ")(?: (?:\\d+|N))?\\b")
	# The names of things that hold a term's word without being one: a piece's, a chassis's and
	# its passive's ("Pocket Paradox"), a foe's.
	var holders: Array[String] = []
	for table in [db.components, db.modules, db.chassis, db.foes]:
		for key in (table as Dictionary).keys():
			var e = (table as Dictionary)[key]
			if not (e is Dictionary):
				continue
			var said: Array[String] = [str(e.get("name", ""))]
			if e.get("passive") is Dictionary:
				said.append(str((e["passive"] as Dictionary).get("name", "")))
			for n in said:
				if not n.is_empty() and not _by_name.has(n) and _rx.search(n) != null and not holders.has(n):
					holders.append(n)
	holders.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	_holders = holders
	if not holders.is_empty():
		var halt: PackedStringArray = []
		for n in holders:
			halt.append(_escape(n))
		_skip_rx = RegEx.new()
		_skip_rx.compile("(" + "|".join(halt) + ")")


## A keyword's verb forms as shown text writes them: "Exposes", "Exposing"; "Suppresses".
static func verb_forms(name: String) -> Array[String]:
	if name.contains(" ") or name.ends_with("ed"):
		return []   # a name of two words, or one already the status's word (Corrupted lays Corrupted)
	var stem := name.substr(0, name.length() - 1) if name.ends_with("e") else name
	var s := name + ("es" if name.ends_with("s") or name.ends_with("sh") or name.ends_with("ch") or name.ends_with("x") else "s")
	return [s, stem + "ing"]


## The matcher's lists, for a page that marks terms as split does (tools/hangar_readouts.gd, the
## hangar's codex look): each shown name or form with its ids, and the names that hold a term's
## word without being one, longest first.
static func matcher() -> Dictionary:
	_build()
	return {"by_name": _by_name.duplicate(true), "holders": _holders.duplicate()}


## Rebuild the matcher (a test that swaps the content).
static func reset() -> void:
	_rx = null
	_skip_rx = null
	_by_name.clear()
	_holders = []


static func _escape(s: String) -> String:
	var out := ""
	for ch in s:
		out += ("\\" + ch) if "\\^$.|?*+()[]{}".contains(ch) else ch
	return out
