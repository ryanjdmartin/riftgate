class_name Terms
extends RefCounted

## The terms the keywords list defines (its reach, keywords, rules on a component, statuses and
## the keywords a foe's move carries: PauseMenu.GLOSSARY), each with its icon and its colour: the one table the die's marks, the
## chips and shown text read, so a term looks the same wherever it shows (Ryan, 30 October:
## "standardize the keyword colours ... We don't need a unique colour for each keyword,
## obviously. Just groups that kind of make sense. Neutral white or grey or whatever is also
## available ... Stay away from HUD colour obviously"). A group is one of Palette's meanings,
## never the HUD colour, which is decoration:
##   heat   heat's red-orange: fire, heat and what hits harder
##   guard  the shield's blue: what protects or holds (a shield, armour, a ward, a stun, a lure)
##   enemy  the enemy's violet: what only a foe does
##   harm   the red-red: harm to a unit (Exposed, a destroyed component)
##   hull   the hull's colour: a price paid in hull
##   plain  ink: a shape, a reach or a rule
## Ids are the vocabulary's (content/vocabulary.json); a test ties the table to it, so a term
## added or renamed there fails the build until it has its row here. A glyph "" draws none.
const TABLE := {
	# Damage: the three ways it lands (the standard's rule 39), listed and never matched in a line.
	"damage_hit": ["", "plain"], "damage_suffer": ["", "plain"], "damage_lose": ["", "plain"],
	# Reach.
	"direct": ["aim_direct", "plain"], "indirect": ["aim_indirect", "plain"],
	# Keywords.
	"cleave": ["cleave", "plain"], "penetrate": ["penetrate", "plain"],
	"every_foe": ["aim_every_foe", "plain"], "every_ally": ["aim_every_ally", "plain"], "every_other_ally": ["aim_every_other_ally", "plain"],
	"rapid": ["rapid", "plain"], "instant": ["instant", "plain"],
	"ablate": ["ablate", "heat"], "shock": ["shock", "heat"], "chain": ["chain", "heat"],
	"brittle": ["brittle", "heat"], "sap": ["sap", "guard"],
	"aftershock": ["aftershock", "heat"],   # the Giant Sloth's lights' rider (30 November): a hit bringing another, with Brittle's group, what makes hits land harder
	"volatile_gas": ["gas", "plain"],   # the Cottonmouth's Canister's (27 November): its own cloud, in ink, since what it becomes is any group's
	"cryo": ["cryo", "guard"], "lure": ["lure", "guard"], "disrupt": ["disrupt", "guard"],
	"suppress": ["suppress", "guard"],
	"invert": ["invert", "guard"],   # the White Rhino's (27 November): its field, a magnet's mark, with Lure's and Suppress's group: where the blows go
	"dispel": ["dispel", "guard"], "cleanse": ["cleanse", "guard"],
	"expose": ["expose", "harm"],
	"jam": ["blank", "enemy"], "corrupt": ["corrupt", "enemy"],
	"destroy": ["crack", "enemy"],   # the rider that destroys the entry showing (15 November): the destroyed component's own mark
	# Rules on a component.
	"targets": ["", "plain"], "strikes": ["", "plain"],
	"gated": ["", "plain"], "fixed": ["", "plain"],
	"cooldown": ["cooldown", "plain"],
	"volatile": ["hull", "hull"], "shield_cost": ["shield", "guard"],
	"ignores_armour": ["", "plain"],
	"team_rerolls": ["reroll", "plain"],
	# Statuses.
	"ablating": ["ablate", "heat"], "scorched": ["scorch", "heat"], "primed": ["primed", "heat"],
	"overcharged": ["overcharge", "heat"], "enraged": ["overcharge", "heat"], "golden": ["overcharge", "heat"], "shocked": ["shocked", "heat"],
	"rage": ["rapid", "heat"],   # the Nemesis's Rage (23 November): its Knuckles Instant, the fists' mark, in heat's group
	"charged": ["shocked", "heat"], "supercooled": ["cryo", "guard"],
	"brittled": ["brittle", "heat"], "aftershocked": ["aftershock", "heat"], "vitriol": ["vitriol", "heat"], "gassed": ["gas", "plain"], "spun_up": ["spin", "heat"], "ricochet": ["ricochet", "heat"],
	"caustic_coating": ["caustic", "heat"],   # the Cottonmouth's Stalker I (28 November): what eats a hit's armour and then bites harder, with Empowered's group; its own mark, a drop
	"parry": ["spin", "heat"],   # the Beam Buckler's return (19 November): its stacks on the next weapon's hits, in Spun Up's family
	"max_overdrive": ["overdrive", "heat"],   # the Puffin's Afterburner (7 December): Ablate's flame driven, its own mark beside Primed's, in heat's group with the Ablate it lays
	"buckler_up": ["kite", "guard"],
	"knell": ["skull", "enemy"], "omen": ["eye", "enemy"],   # the dooms a Sprite lays on a Frame (29 November)
	"approach": ["lock", "enemy"],   # the Pilgrim's walk, its knife locked behind it (29 November)   # the Beam Buckler's guard (29 November: "Buckler Up"), what turns its blocked damage into Parry, a shield's mark beside Barrier and Ward
	"aile_boost": ["rapid", "plain"], "aile_blitz": ["rapid", "plain"], "aile_assault": ["rapid", "plain"],   # the Aile Booster's dash, the Rapid piece's own mark
	"burrowed": ["seal", "guard"], "drill_out": ["spin", "plain"],   # the Mole's (16 November): its armoured form under, the shell's mark and family; its drill out of its bore
	"inverted_polarity": ["invert", "guard"],   # the White Rhino's field (27 November): the magnet, with Lure's group, since it turns where the blows go
	"rhino_drone": ["drone", "guard"],   # the White Rhino's Enforcer (27 November): its drone from above, in control's group with the Suppress it brings
	"sonic_needle": ["needle", "heat"],   # the Echidna's (20 November): a spike ringing in its foe, with Shocked's group, a conductor of Chain that hits harder later; its own mark, so it never reads as Shocked by hue alone
	"applied_momentum": ["spin", "heat"],
	"frozen_momentum": ["hardened", "guard"],   # the Glacial Mole's drill (24 November): its own mark, cold's family, never Applied Momentum's by hue alone
	"heated_momentum": ["scorch", "heat"],      # the Magma Mole's drill: its own mark, heat's family
	"frozen": ["seal", "guard"],                # what keeps the Cryo through a cash: the shell's mark, never Cryo's own   # the Mole's momentum laid in a foe: the drill's turn, with what hits harder later (its Conserved Momentum a store, a bar under the heat as every store is)
	"mine": ["mine", "heat"],
	"essence": ["essence", "heat"], "essence_flare": ["essence_flare", "heat"],   # the Ammit's count and its Tap's buff (12 and 15 November), with Empowered's group: what hits harder
	"braced": ["shield", "guard"], "barrier": ["barrier", "guard"], "ward": ["ward", "guard"], "hardened": ["hardened", "guard"],
	"phased": ["phased", "guard"], "phasing": ["phased", "guard"], "guarded": ["lock", "guard"], "sealed": ["seal", "guard"], "ore_plate": ["hopper", "guard"], "changed_over": ["carriage_a", "plain"],
	"suppressed": ["suppress", "guard"], "webbed": ["web", "guard"],
	"numbed": ["numbed", "guard"], "paradox": ["paradox", "guard"], "cryoed": ["cryo", "guard"],
	"exposure": ["exposed", "harm"], "pinned": ["pin_brittle", "heat"], "sapped": ["sap", "guard"], "juggernaut": ["juggernaut", "heat"], "seared": ["pin_ablate", "heat"], "destroyed_component": ["crack", "harm"],
	"corrupted": ["corrupt", "enemy"], "jammed": ["blank", "enemy"],
	"risen": ["star", "enemy"], "regenerating": ["regenerating", "guard"], "swallowed": ["swallowed", "enemy"],
	"appropriated": ["taken", "enemy"],   # what a foe took off a machine (Gilgamesh's, 16 November; the steal's mark until then)
	"aloft": ["aloft", "guard"],   # a foe out of the dice's reach (the Roc's Stoop's until the wind-ups went, 29 November), with what keeps a blow off
	"ability": ["", "plain"],   # a unit's own mechanic, no buff or debuff (8 November): its chips carry their own marks
	"overheated": ["heat", "heat"], "broken": ["shieldbreak", "guard"], "rebooting": ["shield_vent", "plain"],   # the reboot's three states (13 November), read off the gauges: no status of the engine's table
	# A foe's moves: the keywords they carry, the list's last heading. A foe-side word without a row
	# here (its aim, its menace, the seal) is the engine's and stays out of the list.
	"scorch": ["scorch", "heat"], "golden_rage": ["overcharge", "heat"], "swallow": ["swallowed", "enemy"],
	"self_destruct": ["blast", "enemy"], "all": ["all", "enemy"], "every_sprite": ["aim_every_foe", "enemy"], "countdown": ["warning", "enemy"],
	"last_act": ["skull", "enemy"], "parts": ["parts", "enemy"],
	"drain": ["heart", "enemy"],   # the Vampire Lord's (31 October): a blow that regrows what it took from the hull
	"timid": ["shield", "enemy"],   # the goblins' (20 November): a foe that strikes only with a buff on it or coming
}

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
		"heat":
			return Palette.HEAT
		"guard":
			return Palette.SHIELD
		"enemy":
			return Palette.ENEMY
		"harm":
			return Palette.LOSS
		"hull":
			return Palette.HULL
	return Palette.INK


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
