extends TestCase

## A phone build's way to the next one (Updater): which build is a newer one and what it changes, an
## APK kept only when it came whole, and what the game reads against what writes it: the preset, the
## stamp's script and GitHub's own build (tools/build_stamp.py, .github/workflows/phone.yml). The
## title's UPDATE and its sheet are the menu's tests.

const FOLDER := "user://test_update"
const WORKFLOW := "res://.github/workflows/phone.yml"


## The updater of a build made at minute 100 of the commit "c", with a folder of the test's own.
func _updater() -> Updater:
	var up := Updater.new({"code": 100, "commit": "c", "branch": "main", "feed": "http://127.0.0.1:9/build.json"})
	up.folder = FOLDER
	up._clear()
	return up


## GitHub's answer: its newest build made at minute `code` of `commit`, its APK five bytes long.
func _told(up: Updater, code: int, commit: String, commits: Array = []) -> void:
	var said := {"code": code, "commit": commit, "branch": "main", "apk": "http://127.0.0.1:9/riftgate-%d.apk" % code, "size": 5, "log": commits}
	up._answered(HTTPRequest.RESULT_SUCCESS, 200, [], JSON.stringify(said).to_utf8_buffer())


## A file of `bytes` in the folder.
func _lay(file: String, bytes: int) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	FileAccess.open(FOLDER.path_join(file), FileAccess.WRITE).store_string("x".repeat(bytes))


func test_only_a_stamped_build_has_an_updater() -> void:
	var was := OS.get_environment("RIFTGATE_STAMP")
	var lent := "user://test_stamp.json"
	var host := Node.new()
	OS.unset_environment("RIFTGATE_STAMP")
	assert_true(Updater.start(host) == null, "a run from the project has none")
	OS.set_environment("RIFTGATE_STAMP", lent)
	FileAccess.open(lent, FileAccess.WRITE).store_string('{"code": 100, "commit": "c", "branch": "main"}')
	assert_true(Updater.start(host) == null, "nor has a stamp that does not say where its feed is")
	FileAccess.open(lent, FileAccess.WRITE).store_string('{"code": 100, "commit": "c", "branch": "main", "feed": "http://127.0.0.1:9/build.json"}')
	var up := Updater.start(host)
	assert_true(up != null and up.get_parent() == host, "a whole one lends a run an updater")
	assert_eq([int(up.build["code"]), up.state()], [100, Updater.CURRENT], "of the build it says")
	host.free()
	if was.is_empty():
		OS.unset_environment("RIFTGATE_STAMP")
	else:
		OS.set_environment("RIFTGATE_STAMP", was)


func test_a_newer_build_is_a_later_one_of_another_commit() -> void:
	var up := _updater()
	_told(up, 101, "d")
	assert_eq(up.state(), Updater.NEWER, "later, of another commit")
	_told(up, 101, "c")
	assert_eq(up.state(), Updater.CURRENT, "GitHub's build of the very commit the desk put on is no newer")
	_told(up, 99, "b")
	assert_eq(up.state(), Updater.CURRENT, "nor is one made before it")
	up.free()


## A build is told what is new to it, whichever branch it came in by, and a merge says nothing its
## own commits do not.
func test_what_is_new_is_what_this_build_does_not_stand_on() -> void:
	var commits := [["f", ["e", "d"], "Merge the branch"], ["e", ["c"], "On main"], ["d", ["b"], "On the branch"], ["c", ["b"], "This build's"], ["b", ["a"], "Before it"]]
	var up := _updater()
	_told(up, 101, "f", commits)
	assert_eq(up.changes(), PackedStringArray(["On main", "On the branch"]), "the commits it lacks, newest first")
	up.build["commit"] = "z"
	assert_eq(up.changes(), PackedStringArray(["On main", "On the branch", "This build's", "Before it"]), "all of them, for a build of work GitHub never saw")
	up.free()


func test_what_went_wrong_is_said_and_what_was_known_is_kept() -> void:
	var up := _updater()
	up._answered(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])
	assert_eq([up.state(), up.why], [Updater.FAILED, "GitHub could not be reached."], "no line")
	up._answered(HTTPRequest.RESULT_SUCCESS, 404, [], "Not Found".to_utf8_buffer())
	assert_eq([up.state(), up.why], [Updater.FAILED, "GitHub has no build yet."], "no feed")
	up._answered(HTTPRequest.RESULT_SUCCESS, 200, [], "<!DOCTYPE html>".to_utf8_buffer())
	assert_eq([up.state(), up.why], [Updater.FAILED, "GitHub's answer could not be read (200)."], "a page in its place")
	up.why = ""
	_told(up, 101, "d")
	up._answered(HTTPRequest.RESULT_TIMEOUT, 0, [], [])
	assert_eq([up.state(), up.why], [Updater.NEWER, "GitHub could not be reached."], "a newer build once heard of can still be had")
	up.free()


func test_an_apk_is_kept_only_whole() -> void:
	var up := _updater()
	var opened: Array = []
	up.opener = func(path: String) -> int:
		opened.append(path)
		return OK if opened.size() == 1 else ERR_CANT_OPEN
	_told(up, 101, "d")
	for fault in [[HTTPRequest.RESULT_SUCCESS, 200, 4, "The download was cut off."], [HTTPRequest.RESULT_CONNECTION_ERROR, 200, 5, "The download was cut off."],
			[HTTPRequest.RESULT_SUCCESS, 404, 5, "The download was cut off."], [HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR, 200, 3, "The phone has no room for it."]]:
		_lay("riftgate-101.part", fault[2])
		up._fetching = true
		up._fetched(fault[0], fault[1], [], [])
		assert_eq([up.state(), up.why], [Updater.NEWER, fault[3]], "%s" % [fault])
		assert_eq(DirAccess.get_files_at(FOLDER).size(), 0, "nothing is left of it")
	_lay("riftgate-101.part", 5)
	up._fetching = true
	up._fetched(HTTPRequest.RESULT_SUCCESS, 200, [], [])
	assert_eq([up.state(), up.why, DirAccess.get_files_at(FOLDER)], [Updater.READY, "", PackedStringArray(["riftgate-101.apk"])], "every byte of it, and it is an APK to install")
	up.install()
	assert_eq(opened, [ProjectSettings.globalize_path(FOLDER.path_join("riftgate-101.apk"))], "Android is handed the file where it stands on the phone")
	assert_eq(up.why, "", "and opens it")
	up.install()
	assert_eq([up.state(), up.why], [Updater.READY, "Android's installer did not open."], "or the player is told")
	up._clear()
	up.free()


## Android shuts the game to install, and may to ask whether it can: the APK fetched is there for the
## launch after, until the game has caught up with it.
func test_a_launch_finds_the_apk_fetched_before_it() -> void:
	var up := _updater()
	for f in [["riftgate-99.apk", 5], ["riftgate-100.apk", 5], ["riftgate-101.apk", 5], ["riftgate-102.part", 3]]:
		_lay(f[0], f[1])
	up.tidy()
	assert_eq(DirAccess.get_files_at(FOLDER), PackedStringArray(["riftgate-101.apk"]), "the one still to install is all that is kept")
	assert_eq(up.state(), Updater.READY, "and can be with no line to GitHub")
	_told(up, 101, "d")
	assert_eq(up.state(), Updater.READY, "while it is the newest")
	_told(up, 103, "e")
	assert_eq(up.state(), Updater.NEWER, "and is passed over once it is not")
	up._clear()
	up.free()


## In the tree, where a request is made: a download that stands still is given up, however long a
## frame the phone slept through, and one stopped leaves nothing behind.
func live_test_a_download_that_stands_still_is_given_up() -> void:
	var up := _updater()
	(Engine.get_main_loop() as SceneTree).root.add_child(up)
	_told(up, 101, "d")
	up.fetch()
	assert_eq(up.state(), Updater.FETCHING, "under way")
	up._process(600.0)
	assert_eq(up.state(), Updater.FETCHING, "ten minutes in the player's pocket are one frame")
	for i in range(int(Updater.STALLED)):
		up._process(1.0)
	assert_eq([up.state(), up.why], [Updater.NEWER, "The download stalled."], "%d seconds without a byte are the end of it" % int(Updater.STALLED))
	up.fetch()
	_lay("riftgate-101.part", 3)
	up.stop()
	assert_eq([up.state(), up.why, DirAccess.get_files_at(FOLDER).size()], [Updater.NEWER, "", 0], "a tap on STOP says nothing went wrong, and keeps nothing")
	up.free()


func test_a_build_is_called_by_the_phones_own_clock() -> void:
	var code := int(Time.get_unix_time_from_datetime_string("2026-12-02T05:09:00")) / 60 - int(Time.get_time_zone_from_system()["bias"])
	assert_eq(Updater.called({"code": code, "commit": "e3a5b87c01", "branch": "main"}), "2 DEC 05:09  ·  main e3a5b87", "the minute it was made, its branch and its commit")


# ---------------------------------------------------------------- what writes what it reads

## What stands after `key` on the first line of a file that opens with it, its quotes and comment off.
func _set_in(path: String, key: String) -> String:
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges().begins_with(key):
			return line.strip_edges().trim_prefix(key).get_slice(" #", 0).strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""


func test_githubs_build_writes_what_the_game_reads() -> void:
	var feed := _set_in("res://tools/build_stamp.py", "FEED = ")
	assert_true(feed.ends_with("/releases/download/%s/build.json" % _set_in(WORKFLOW, "RELEASE: ")), "the feed is asked for on the release the workflow puts it on (%s)" % feed)
	assert_eq(_set_in("res://tools/build_stamp.py", "LOG = "), _set_in(WORKFLOW, "fetch-depth: "), "as many commits are fetched as the feed lists")
	assert_eq(_set_in(WORKFLOW, "GODOT: "), _set_in("res://.claude/hooks/session-start.sh", "VERSION="), "built by the Godot a cloud session tests on")


func test_the_phones_preset_lets_a_build_fetch_the_next() -> void:
	var preset := ConfigFile.new()
	assert_eq(preset.load("res://export_presets.cfg"), OK, "the presets are read")
	var android := ""
	for section in preset.get_sections():
		if str(preset.get_value(section, "platform", "")) == "Android":
			android = section + ".options"
	assert_true(bool(preset.get_value(android, "permissions/internet", false)), "it may reach GitHub")
	assert_true(Array(preset.get_value(android, "permissions/custom_permissions", [])).has("android.permission.REQUEST_INSTALL_PACKAGES"), "and ask Android to install")
	assert_eq(preset.get_value(android, "version/code", 0), 1, "and Android numbers every build alike, so any goes over any other (tools/build_stamp.py)")
