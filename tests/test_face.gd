extends TestCase

## One Face in three stages (the skirmish audit's Structure 11, 30 November): every field of the
## entry is printed, the entry in use's, the entry as shown's or the die's slot's (Face.EFFECTIVE_ONLY,
## SHOWN_ONLY, SLOT_FIELDS), the duplicate copies every one, and every printed field goes into the
## dictionary and comes back, so the five lists written by hand (the fields, from_dict, to_dict,
## duplicate_face, the stages) are held together here and never by care alone.

const KINDS := {Face.Kind.ATTACK: "attack", Face.Kind.SHIELD: "shield", Face.Kind.VENT: "vent", Face.Kind.BUFF: "buff"}
## The keywords an attack under test carries: every numbered one, so its numbers print.
const ATTACK_KEYWORDS := [Face.Keyword.ABLATE, Face.Keyword.CRYO, Face.Keyword.BRITTLE, Face.Keyword.SAP, Face.Keyword.VOLATILE_GAS,
	Face.Keyword.INVERT, Face.Keyword.AFTERSHOCK, Face.Keyword.CLEAVE, Face.Keyword.PENETRATE, Face.Keyword.CHAIN, Face.Keyword.DISPEL, Face.Keyword.SHOCK, Face.Keyword.RAPID]


## Every script variable of a Face but its one computed property (reaches_all).
func _fields() -> Array[String]:
	var out: Array[String] = []
	for p in Face.new().get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and str(p["name"]) != "reaches_all":
			out.append(str(p["name"]))
	return out


func _printed() -> Array[String]:
	var out: Array[String] = []
	for name in _fields():
		if not Face.EFFECTIVE_ONLY.has(name) and not Face.SHOWN_ONLY.has(name) and not Face.SLOT_FIELDS.has(name):
			out.append(name)
	return out


## A value of the field's own type that is no default: a number 7, a flag on, a name, a list or a
## table with something in it; the enums at a valid value for the kind.
func _test_value(f: Face, name: String, kind: int):
	match name:
		"kind":
			return kind
		"reach":
			return Face.Reach.INDIRECT if kind == Face.Kind.ATTACK else Face.Reach.NONE
		"targets":
			return Face.Target.FOE if kind == Face.Kind.ATTACK else Face.Target.ALLY
		"printed":
			return Face.blank()
		"extra_lines":
			return [{"keyword": Face.Keyword.ABLATE, "number": 2, "gate": {}}]
		"self_statuses":
			return [{"status": "hardened", "stacks": 7, "per_foe": true, "cap": 7}]
		"gates":
			return {"ablate": {"when": "target_status", "status": "brittled"}}
		"charged":
			return {"muster": 2, "shield": "full"}
		"holds":
			return "brittled"
		"consumes":
			return "ablating"
		"holds_all":
			return "overcharged"
		"advances_by":
			return "sustained_recoil"
	var v = f.get(name)
	match typeof(v):
		TYPE_INT:
			return 7
		TYPE_BOOL:
			return true
		TYPE_STRING:
			return "x_" + name
		TYPE_DICTIONARY:
			return {"k": 1}
		TYPE_ARRAY:
			return [{"k": 1}]
	return v


## A face of `kind` with every field named set to its test value; the typed lists by their own
## calls.
func _filled(kind: int, names: Array[String]) -> Face:
	var f: Face
	match kind:
		Face.Kind.ATTACK:
			f = Face.attack(7, Face.Reach.INDIRECT, ATTACK_KEYWORDS, 7)
		Face.Kind.SHIELD:
			f = Face.shield(7)
		Face.Kind.VENT:
			f = Face.vent(7)
		_:
			f = Face.buff("x_status", 7, 7)
			f.add_keyword(Face.Keyword.CLEANSE)
	for name in names:
		if name == "keywords":
			continue   # set by the kind's own call
		if name == "tags":
			f.tags.append("x_tag")
			continue
		f.set(name, _test_value(f, name, kind))
	return f


# ---------------------------------------------------------------- the stages

func test_every_field_belongs_to_one_stage() -> void:
	var fields := _fields()
	assert_true(fields.size() > 80, "a Face declares its fields (%d)" % fields.size())
	for name in fields:
		var stages := 0
		for stage in [Face.EFFECTIVE_ONLY, Face.SHOWN_ONLY, Face.SLOT_FIELDS]:
			if stage.has(name):
				stages += 1
		assert_true(stages <= 1, "%s belongs to one stage at most" % name)
	for stage in [Face.EFFECTIVE_ONLY, Face.SHOWN_ONLY, Face.SLOT_FIELDS]:
		for name in stage:
			assert_true(fields.has(name), "%s, named by a stage, is a field" % name)
	for name in Face.RULE_FIELDS:
		assert_true(_printed().has(name), "%s, a rule the entry prints, is a printed field" % name)
	for name in Face.NUMBER_FIELDS.values():
		assert_true(_printed().has(name), "%s, a keyword's number, is a printed field" % name)


func test_the_duplicate_copies_every_field() -> void:
	var fields := _fields()
	var f := _filled(Face.Kind.BUFF, fields)
	var c := f.duplicate_face()
	for name in fields:
		assert_true(c.get(name) == f.get(name), "duplicate_face copies %s (%s)" % [name, str(f.get(name))])
	assert_true(c.printed == f.printed, "the printed entry rides as itself, one object")
	assert_true(c.gates == f.gates and not is_same(c.gates, f.gates), "a table is copied, not shared")
	var a := _filled(Face.Kind.ATTACK, fields)
	var b := a.duplicate_face()
	for name in fields:
		assert_true(b.get(name) == a.get(name), "and on an attack, %s" % name)


func test_every_printed_field_goes_into_the_dictionary_and_comes_back() -> void:
	var printed := _printed()
	var survived := {}
	for kind in KINDS.keys():
		var f := _filled(kind, printed)
		var d := f.to_dict()
		for name in Face.EFFECTIVE_ONLY + Face.SHOWN_ONLY + Face.SLOT_FIELDS:
			assert_false(d.has(name), "a %s's dictionary never prints %s" % [KINDS[kind], name])
		var g := Face.from_dict(d)
		for name in printed:
			if g.get(name) == f.get(name):
				survived[name] = true
		var h := Face.from_dict(g.to_dict())
		for name in printed:
			assert_true(h.get(name) == g.get(name), "a %s's dictionary read and written again is the same: %s" % [KINDS[kind], name])
	for name in printed:
		assert_true(survived.has(name), "%s goes into the dictionary and comes back, on some kind" % name)


func test_the_stages_fields_stay_their_own() -> void:
	var f := Face.attack(7, Face.Reach.DIRECT, [Face.Keyword.ABLATE], 4)
	f.component = "x_gun"
	f.split = 2
	f.spills = true
	f.printed = Face.blank()
	f.short = true
	f.ammo = 3
	var d := f.to_dict()
	for name in Face.EFFECTIVE_ONLY + Face.SHOWN_ONLY + Face.SLOT_FIELDS:
		assert_false(d.has(name), "%s is no part of the printed entry" % name)
	var g := Face.from_dict(d)
	assert_true(g.printed == null and g.split == 1 and not g.spills and not g.short and g.ammo == 0 and g.component.is_empty(), "and a printed entry read back carries none of them")
