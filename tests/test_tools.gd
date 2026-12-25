extends TestCase

## The tools under tools/: each is run by hand, so one that a change to sim/ or game/ breaks says
## nothing until somebody wants it.


## Every tool script compiles (the special probe's own reading of a move's condition stood a
## parameter short of Skirmish's, and the probe would not load: found 25 December).
func test_every_tool_script_compiles() -> void:
	var seen := 0
	for file in DirAccess.get_files_at("res://tools"):
		if file.get_extension() != "gd":
			continue
		seen += 1
		var script := load("res://tools/" + file) as GDScript
		assert_true(script != null and script.can_instantiate(), "%s compiles" % file)
	assert_true(seen > 0, "the tools are where this looks")
