extends TestCase

## The one reading of an entry in a fight (Skirmish.entry_in_use): the use, the die, the screen and
## the bot read an entry through it and nowhere else, so what the die shows, what the bot weighs and
## what lands are one entry; and a reading of an entry already read is the first, never the first
## applied twice (Face.printed). Run over every chassis, every branch build it may hold and its stock
## die, at a Sprite in each rank, with a last use behind it for the carries.

const READERS := ["res://sim/skirmish.gd", "res://sim/policy.gd"]
const SCREENS := "res://game"
## The pipeline's own steps, called by entry_in_use alone in a fight.
const PIPELINE := ["Effects.effective_face(", "Effects.rewritten(", "Effects.piece_form("]


func test_the_fight_reads_an_entry_through_one_function() -> void:
	var offenders: Array[String] = []
	var files: Array[String] = []
	files.append_array(READERS)
	_gd_files(SCREENS, files)
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var lines := text.split("\n")
		var inside := ""
		for i in range(lines.size()):
			var line: String = lines[i]
			if line.begins_with("func ") or line.begins_with("static func "):
				var head := line.get_slice("(", 0).split(" ")
				inside = head[head.size() - 1]
			var code := line.get_slice("#", 0)
			for step in PIPELINE:
				if code.contains(step) and not (path == "res://sim/skirmish.gd" and inside == "entry_in_use"):
					offenders.append("%s:%d %s" % [path, i + 1, line.strip_edges()])
	assert_eq(offenders, [] as Array[String], "every reading in a fight goes through Skirmish.entry_in_use")


func test_a_second_reading_is_the_first() -> void:
	var db := ContentDB.load_default()
	var checked := 0
	for cid in db.chassis.keys():
		if str(db.chassis[cid].get("status", "")) == "planned":
			continue
		for build in db.branch_builds(cid):
			var u := db.make_mech(cid, 0, Vector2i.ZERO, null, [], build)
			var sk := Skirmish.new(3, 3)
			sk.add_mech(u)
			sk.add_foes([Foe.make("revenant", 40, 0, false), Foe.make("revenant", 40, 0, false), Foe.make("revenant", 40, 0, true)])
			sk.begin()
			sk.start_round()
			var ms: Skirmish.MechState = sk.mechs[0]
			var front: Foe = sk.field_foes()[0]
			var back: Foe = sk.field_foes()[2]
			for last in range(-1, ms.die.faces.size()):
				ms.last_entry = last   # each entry as the last used, for what a use carries
				for at in range(ms.die.faces.size()):
					var raw: Face = ms.die.faces[at]
					for target in [null, front, back]:
						var once := sk.entry_in_use(ms, raw, target)
						var twice := sk.entry_in_use(ms, once, target)
						if once == null:
							continue
						checked += 1
						if _read(once) != _read(twice):
							assert_eq(_read(twice), _read(once), "%s %s, %s at %s after %d: a second reading is the first" % [cid, str(build), raw.component, "nothing" if target == null else "rank %d" % (target as Foe).rank, last])
							return
	assert_true(checked > 1000, "every chassis's entries read (%d)" % checked)


## What a reading says: its words (every line, its gates and rules) and the numbers the use fires with.
static func _read(f: Face) -> Array:
	return [f.describe(), f.power, f.heat, f.strikes, f.split, f.reach, f.pierces, f.bare_bonus, f.to_dict()]


static func _gd_files(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while not name.is_empty():
		var path := dir.path_join(name)
		if d.current_is_dir():
			_gd_files(path, out)
		elif name.ends_with(".gd"):
			out.append(path)
		name = d.get_next()
