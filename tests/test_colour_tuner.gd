extends TestCase

## The colour tuner (ColourTuner) and its page (a debug build's COLOURS, under SETTINGS): every
## slot names a colour its script declares, a pick lands in the script and comes off again, a
## HUD choice's pick reaches the HUD, and a headless run keeps no picks. Nothing here writes the settings file: a headless
## run never saves a pick.


func test_every_slot_names_a_colour() -> void:
	var keys := {}
	for s in ColourTuner.SLOTS:
		var key: String = s[0]
		assert_false(keys.has(key), "%s is one slot" % key)
		keys[key] = true
		assert_ne(ColourTuner.value(key), Color.MAGENTA, "%s reads a colour from %s" % [key, s[2]])
	assert_eq(ColourTuner.value("ENEMY"), Color("c8a4ff"), "the violet as the palette declares it")
	assert_eq(ColourTuner.value("hud_green"), Color("60ffb0"), "the green preset, minty (30 October)")


func test_a_pick_lands_and_comes_off() -> void:
	ColourTuner.reset_all(false)
	var violet := Palette.ENEMY
	var heat := Palette.HEAT
	ColourTuner.set_colour("ENEMY", Color("ffff00"), false)
	assert_eq(Palette.ENEMY, Color("ffff00"), "the pick is the palette's violet")
	ColourTuner.set_colour("HEAT", Color("00ffff"), false)
	assert_eq(Palette.HEAT, Color("00ffff"), "and a second pick lands beside it")
	assert_true(ColourTuner.export_text().contains("ENEMY #ffff00") and ColourTuner.export_text().contains("HEAT #00ffff"), "the copy lists both picks")
	ColourTuner.reset("ENEMY", false)
	assert_eq(Palette.ENEMY, violet, "a reset puts the declared violet back")
	assert_eq(Palette.HEAT, Color("00ffff"), "and leaves the other pick standing")
	ColourTuner.reset_all(false)
	assert_eq(Palette.HEAT, heat, "RESET ALL clears it")
	assert_eq(ColourTuner.export_text(), "No colours changed.", "and the copy says so")


func test_a_hud_choice_pick_reaches_the_hud() -> void:
	ColourTuner.reset_all(false)
	var was := Settings.hud
	Settings.hud = "green"
	var green: Color = Settings.HUD_OPTIONS["green"]
	ColourTuner.set_colour("hud_green", Color("ffffff"), false)
	assert_eq(Settings.HUD_OPTIONS["green"], Color("ffffff"), "the choice's colour is the pick")
	assert_eq(Palette.HUD, Color("ffffff"), "and the HUD wears it while green is chosen")
	ColourTuner.reset_all(false)
	assert_eq(Settings.HUD_OPTIONS["green"], green, "a reset puts the choice back")
	Settings.hud = was
	ColourTuner.apply()


func test_the_maps_violets_take_their_picks() -> void:
	ColourTuner.reset_all(false)
	var hot := BattleMapView.ENEMY_HOT
	var deep := BattleMapView.ENEMY_DEEP
	ColourTuner.set_colour("ENEMY_HOT", Color("ffff00"), false)
	ColourTuner.set_colour("ENEMY_DEEP", Color("00ff00"), false)
	assert_eq(BattleMapView.ENEMY_HOT, Color("ffff00"), "the map's bright")
	assert_eq(BattleMapView.ENEMY_DEEP, Color("00ff00"), "the intent field's deep")
	ColourTuner.reset_all(false)
	assert_true(BattleMapView.ENEMY_HOT == hot and BattleMapView.ENEMY_DEEP == deep, "both come off")


func test_the_page_holds_only_what_is_in_play() -> void:
	# Ryan, 30 October: "Make sure the colours tab is simplified to only what we need": the HUD
	# presets, the enemy's four violets and the meanings, and nothing that draws nothing (the
	# weapons' flares carry no meaning in play and are never tuned: Ryan, 2 November). The White
	# Rhino's field joined the meanings on 30 November: its tether says which Sprite is held by which Frame.
	# The chip roles' five joined on 2 December, a chip coloured by what it is for (Ryan: "if we had a
	# standard colour for Buff, Debuff, Ability, Intent, and Danger"), Danger Death alone since 4
	# December ("So that just leaves Death"), with the darker red of its solid trial ("If filled it
	# also probably wants to be a little darker, even"). The map's engage red joined on 5 December, its
	# own once heat's colour went on trial.
	var keys: Array = []
	for s in ColourTuner.SLOTS:
		keys.append(str(s[0]))
	assert_eq(keys, ["hud_green", "hud_amber", "hud_blue", "ENEMY", "ENEMY_HOT", "ENEMY_DEEP", "ENEMY_EDGE", "HEAT", "ENGAGE", "LOSS", "LOSS_DIM", "SHIELD", "HULL", "GAIN", "FIELD", "LIGHTS",
		"ROLE_BUFF", "ROLE_DEBUFF", "ROLE_ABILITY", "ROLE_INTENT", "ROLE_DEATH", "ROLE_DEATH_SOLID"], "the page's rows")


## The chip roles' sets (Ryan, 2 December: "Let's mock up a few options. I will be the judge of
## colour"): a preset lays the buff's, the debuff's and the Ability's colours at once and reads as
## laid, E the game's own (4 December, off his "D works the best by far"); the intent's swatches stand
## apart from them, the map's deep violet brightened and his red with heat at two oranges (5 December:
## "I'd like to see intent red at the current ff2000, with both heat ff5000 and ff6000 as options"),
## and the DEBUFF row the violet with the debuff and heat a red and an orange each way round ("Debuffs
## to ff2000 heat ff6000 / Debuffs ff6000 heat ff2000"), each laying the debuff and heat beside it
## and never a map violet ("we should definitely not be setting the map intent colours
## to anything we're changing here"), so one undoes another; and the page shows the intent's and the
## debuff's swatches, Death's fill and the presets.
func test_a_preset_lays_its_three_a_swatch_the_intent_and_the_page_shows_them() -> void:
	ColourTuner.reset_all(false)
	for k in (ColourTuner.ROLE_PRESETS["e"] as Dictionary).keys():
		assert_eq(ColourTuner.defaults()[k], Color(str(ColourTuner.ROLE_PRESETS["e"][k])), "E is the game's %s" % k)
	var b: Dictionary = ColourTuner.ROLE_PRESETS["d"]
	ColourTuner.lay(b, false)
	for k in b.keys():
		assert_eq(ColourTuner.value(str(k)), Color(str(b[k])), "the preset lays %s" % k)
	assert_true(ColourTuner.laid(b), "and reads as laid")
	for id in ColourTuner.ROLE_PRESETS.keys():
		var keys: Array = (ColourTuner.ROLE_PRESETS[id] as Dictionary).keys()
		keys.sort()
		assert_eq(keys, ["ROLE_ABILITY", "ROLE_BUFF", "ROLE_DEBUFF"], "preset %s lays the three, the intent and Death apart" % id)
	assert_false(ColourTuner.laid(ColourTuner.ROLE_PRESETS["e"]), "another does not")
	ColourTuner.lay(ColourTuner.ROLE_PRESETS["e"], false)
	assert_eq(ColourTuner.export_text(), "No colours changed.", "E laid again, nothing is picked")
	var swatches := ColourTuner.intent_swatches()
	assert_eq(swatches.keys(), ["violet", "red50", "red60"], "the intent's three")
	var base := ColourTuner.defaults()
	ColourTuner.lay(swatches["violet"], false)
	assert_eq(Palette.ROLE_INTENT, Color(ColourTuner.BRIGHT_VIOLET), "the violet lays the bright violet on the intent")
	assert_true(Palette.ROLE_INTENT.get_luminance() > (base["ENEMY_DEEP"] as Color).get_luminance(), "brighter than the map's deep violet")
	for k in ["ENEMY", "ENEMY_DEEP", "ENEMY_EDGE", "ENEMY_HOT"]:
		assert_eq(ColourTuner.value(k), base[k], "and leaves the map's %s as it is" % k)
	assert_false(ColourTuner.laid(swatches["red50"]) or ColourTuner.laid(swatches["red60"]), "one swatch at a time")
	for id in ["red50", "red60"]:
		ColourTuner.lay(swatches[id], false)
		assert_eq(Palette.ROLE_INTENT, Color(ColourTuner.RED_INTENT), "%s lays the red" % id)
		assert_eq(Palette.HEAT, Color(str(ColourTuner.RED_HEATS[id])), "and its heat")
	assert_eq(Palette.HEAT, Color("ff6000"), "RED 60's heat")
	ColourTuner.lay(swatches["violet"], false)
	assert_eq(Palette.HEAT, base["HEAT"], "the violet puts heat's red back")
	var pairs := ColourTuner.debuff_swatches()
	assert_eq(pairs.keys(), ["debuff20", "debuff60"], "the debuff's two")
	ColourTuner.lay(pairs["debuff20"], false)
	assert_eq([Palette.ROLE_INTENT, Palette.ROLE_DEBUFF, Palette.HEAT], [Color(ColourTuner.BRIGHT_VIOLET), Color("ff2000"), Color("ff6000")], "20 / 60: the violet intent, the debuff red, heat orange")
	assert_false(ColourTuner.laid(swatches["violet"]), "and the intent's violet swatch is not laid")
	ColourTuner.lay(pairs["debuff60"], false)
	assert_eq([Palette.ROLE_DEBUFF, Palette.HEAT], [Color("ff6000"), Color("ff2000")], "60 / 20 the other way round")
	ColourTuner.lay(swatches["red50"], false)
	assert_eq(Palette.ROLE_DEBUFF, base["ROLE_DEBUFF"], "an intent swatch puts the debuff back")
	for k in ["ENEMY", "ENEMY_DEEP", "ENEMY_EDGE", "ENEMY_HOT"]:
		assert_eq(ColourTuner.value(k), base[k], "no swatch moves the map's %s" % k)
	ColourTuner.reset_all(false)
	assert_eq(Palette.ROLE_INTENT, Color.WHITE, "none laid, the game's white")
	var menu := PauseMenu.new()
	menu._show_page("colours")
	var labels: Array = []
	var nodes: Array = [menu._list]
	while not nodes.is_empty():
		var n: Node = nodes.pop_back()
		if n is HudButton:
			labels.append(str(n.text))
		nodes.append_array(n.get_children())
	for want in ["VIOLET", "RED 50", "RED 60", "20 / 60", "60 / 20", "EDGED", "SOLID", "D", "E"]:
		assert_true(labels.has(want), "the page offers %s: %s" % [want, str(labels)])
	for gone in ["WHITE", "RED", "OFF-WHITE", "CYAN", "WHOLE", "FILLED", "FRAME", "HEAT", "TODAY", "ROUND", "OCTAGON", "POINTY", "FLAT", "F", "G", "OWN", "ABILITY'S"]:
		assert_false(labels.has(gone), "the retired look %s is gone: %s" % [gone, str(labels)])
	menu.free()


func test_a_headless_run_keeps_no_picks() -> void:
	assert_false(ColourTuner.enabled(), "headless, the tuner keeps nothing")
	var cf := ConfigFile.new()
	cf.set_value(ColourTuner.SECTION, "ENEMY", "ffff00")
	ColourTuner.load_saved(cf)
	assert_true(ColourTuner.picks().is_empty(), "a saved pick is not read")
	assert_eq(Palette.ENEMY, Color("c8a4ff"), "the declared violet stands")


func test_the_page_lists_every_colour_and_a_pick_rebuilds() -> void:
	ColourTuner.reset_all(false)
	var menu := PauseMenu.new()
	var rebuilt: Array = []
	menu.hud_changed.connect(func() -> void: rebuilt.append(true))
	menu._show_page("colours")
	assert_eq(_count(menu._list, "ColorPickerButton"), ColourTuner.SLOTS.size(), "a swatch a colour")
	menu._pick("ENEMY", Color("ffff00"))
	assert_eq(Palette.ENEMY, Color("ffff00"), "a pick from the page lands")
	assert_eq(rebuilt.size(), 1, "and the host rebuilds once")
	menu._pick("ENEMY", Color("ffff00"))
	assert_eq(rebuilt.size(), 1, "the same colour again rebuilds nothing")
	menu._peek(true)
	assert_false(menu._panel.visible, "PEEK clears the menu away")
	assert_true(menu._peek_tag.visible, "and says how to come back")
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	menu._scrim.gui_input.emit(tap)
	assert_true(menu._panel.visible and not menu._peeking, "a tap brings it back")
	menu._recolour(func() -> void: ColourTuner.reset_all(false))
	assert_eq(Palette.ENEMY, Color("c8a4ff"), "RESET ALL from the page")
	menu.free()


func _count(node: Node, cls: String) -> int:
	var n := 1 if node.get_class() == cls else 0
	for c in node.get_children():
		n += _count(c, cls)
	return n


## A fight to engage on the map wears the skirmish's approved red (Ryan, 24 November: "I mean the
## approved red we use in the skirmish, not pure ff0000"), its own since heat's colour went on trial
## (5 December), so it stays red whatever heat wears; it has a row of its own on the page.
func test_the_engage_marks_keep_the_approved_red_whatever_heat_wears() -> void:
	ColourTuner.reset_all(false)
	assert_eq(Palette.ENGAGE, Color("ff4000"), "the approved red")
	assert_ne(Palette.ENGAGE, Palette.LOSS, "never harm's pure red")
	ColourTuner.lay(ColourTuner.intent_swatches()["red60"], false)
	assert_eq(Palette.HEAT, Color("ff6000"), "under a RED swatch heat moves")
	assert_eq(Palette.ENGAGE, Color("ff4000"), "and the engage marks keep the red")
	ColourTuner.set_colour("ENGAGE", Color("ff3000"), false)
	assert_eq(Palette.ENGAGE, Color("ff3000"), "a pick for ENGAGE moves them")
	ColourTuner.reset_all(false)
	assert_eq(Palette.ENGAGE, Color("ff4000"), "and back")
