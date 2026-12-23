class_name UpdatePage
extends VBoxContainer

## The UPDATE sheet (the title's UPDATE, on a phone build; Updater): which build this is, the newest
## on GitHub and what it changes, and at the foot the one thing to do next, DOWNLOAD and then INSTALL.
## It follows the updater while it stands. A download that ends under it opens Android's installer at
## once, since that is what it was tapped for; one that ends with the sheet shut waits for INSTALL.

var _up: Updater
var _sheet: HudSheet
var _was := Updater.CURRENT   # what the sheet last showed


static func open(host: Control, up: Updater) -> HudSheet:
	var page := UpdatePage.new()
	page._up = up
	page._sheet = HudSheet.open(host, "UPDATE", "THIS BUILD  ·  %s" % Updater.called(up.build))
	page.add_theme_constant_override("separation", 12)
	page._sheet.add(page)
	up.changed.connect(page._show)
	page._show()
	up.check()
	return page._sheet


func _show() -> void:
	for host in [self, _sheet.acts]:
		for c in (host as Node).get_children():
			host.remove_child(c)
			c.queue_free()
	_sheet.acts.visible = false
	var state := _up.state()
	var again := not _up.why.is_empty()
	match state:
		Updater.CHECKING:
			_say("Asking GitHub for its newest build.")
		Updater.CURRENT:
			_say("GitHub has nothing newer.")
			_sheet.act("CHECK AGAIN", _up.check)
		Updater.FAILED:
			_sheet.act("TRY AGAIN", _up.check, true)
		Updater.NEWER:
			_sheet.act("TRY AGAIN" if again else "DOWNLOAD", _up.fetch, true).under = "%d MB" % _up.megabytes()
		Updater.FETCHING:
			var g := Gauge.new()
			g.up = _up
			add_child(g)
			_sheet.act("STOP", _up.stop).sound = "ui_back"
		Updater.READY:
			_say("It is on the phone. Android asks before it installs, and shuts the game to do it.")
			_sheet.act("INSTALL", _up.install, true)
	if again:
		_say(_up.why)
	if _up.is_newer():
		_what_changed()
	Hud.pass_touches(self)
	_sheet._fit()
	_sheet._fit.call_deferred()   # again once a wrapped line knows its height
	var landed := state == Updater.READY and _was == Updater.FETCHING
	_was = state   # first: an installer that does not open says so by `changed`, which comes back here
	if landed:
		_up.install()


## The newest build, and its commits this one lacks.
func _what_changed() -> void:
	add_child(RunCards.section("A NEWER BUILD"))
	add_child(RunCards.plain(Updater.called(_up.newest)))
	for line in _up.changes():
		_say(line)


func _say(text: String) -> void:
	add_child(RunCards.plain(text, Palette.INK, 20))


## A download under way: the gauge, and the megabytes down of all there are.
class Gauge extends Control:
	const TALL := 26.0
	const EDGE := 3.0   # a label's own margin (Hud.label), so the two stand in line

	var up: Updater

	func _init() -> void:
		custom_minimum_size = Vector2(0, TALL + 32.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		Hud.gauge(self, Rect2(EDGE, 2.0, size.x - EDGE * 2.0, TALL), up.fetched(), Palette.HUD, 8.0)
		draw_string(Hud.display_bold(), Vector2(EDGE, TALL + 26.0), "%d OF %d MB" % [roundi(up.fetched() * up.megabytes()), up.megabytes()], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Palette.INK)
