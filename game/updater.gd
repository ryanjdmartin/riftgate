class_name Updater
extends Node

## A phone build's way to the next one, from inside the game (Ryan, 22 December: "Can we get GitHub
## builds going so that I can download updates to my phone from in-game?"). GitHub makes the phone's
## APK of what main holds at every push and keeps it on the release `phone`, with a feed, build.json,
## that says what the newest one is (.github/workflows/phone.yml). A build knows which it is, and
## where its feed stands, by the stamp packed in it (tools/build_stamp.py). The updater asks the feed
## as the game starts and as the UPDATE sheet opens (UpdatePage); it fetches the APK only when told
## to, and hands it to Android's own installer. A run from the project carries no stamp and has no
## updater; RIFTGATE_STAMP=<a stamp's path> lends it one, to see the sheet on the desk.
##
## The installer lays a build over the one on the phone, its saves kept, where both are signed with
## one key and the new one is numbered no lower, so every build wears the desk's debug key and the
## number 1 (tools/build_stamp.py). Android refuses any other; what is checked here is that the APK
## came whole.

signal changed   # what state() answers, or what goes with it

enum { CURRENT, CHECKING, FAILED, NEWER, FETCHING, READY }

const STAMP := "res://build_stamp.json"
const ANSWER_IN := 15.0   # seconds the feed is given to answer
const STALLED := 30.0     # seconds a download may stand still
const CHUNK := 1 << 20    # the most of it read in a frame
const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

var build: Dictionary       # this build's stamp: its code (the minute it was made), commit, branch and feed
var newest: Dictionary = {} # the feed's last answer: the newest build's code, commit, branch, apk, size and log
var why := ""               # what went wrong last, "" for nothing
var folder := "user://update"                       # where an APK waits to be installed,
var opener := Callable(OS, "shell_open")            # and what opens it: Android's installer, by the file's kind

var _checking := false
var _fetching := false
var _held := 0        # the code of the whole APK in the folder, 0 for none
var _got := 0         # the bytes of the one on its way,
var _still := 0.0     # and the seconds since the last of them
var _feed := HTTPRequest.new()
var _apk := HTTPRequest.new()


## The updater of the build that is running, under `host`; null for a run that is no build.
static func start(host: Node) -> Updater:
	var lent := OS.get_environment("RIFTGATE_STAMP")
	var at := STAMP if lent.is_empty() else lent
	if (lent.is_empty() and OS.has_feature("editor")) or not FileAccess.file_exists(at):
		return null
	var stamp := parsed(FileAccess.get_file_as_string(at), ["code", "commit", "branch", "feed"])
	if stamp.is_empty():
		return null
	var up := Updater.new(stamp)
	host.add_child(up)
	return up


func _init(stamp: Dictionary = {}) -> void:
	build = stamp
	# Neither is given a thread of its own (HTTPRequest.use_threads): the engine's waits in its read
	# for as long as a line hangs, and calling one off waits for it, the game stopped with it.
	for r in [_feed, _apk]:
		add_child(r)
	_feed.timeout = ANSWER_IN
	_apk.accept_gzip = false
	_apk.download_chunk_size = CHUNK
	_feed.request_completed.connect(_answered)
	_apk.request_completed.connect(_fetched)


func _ready() -> void:
	set_process(false)
	tidy()
	check()


## A stamp's or a feed's text read, {} unless every one of `keys` is in it.
static func parsed(text: String, keys: Array) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or not (json.data as Dictionary).has_all(keys):
		return {}
	return json.data


# ---------------------------------------------------------------- where it stands

## One of the states above, from what is known: a download under way, then a newer build, waiting on
## the phone or still on GitHub, then how the last question went.
func state() -> int:
	if _fetching:
		return FETCHING
	if is_newer():
		return READY if _held == int(newest["code"]) else NEWER
	if _held > 0 and newest.is_empty():
		return READY   # fetched before this launch, the feed not heard from yet
	if _checking:
		return CHECKING
	return CURRENT if why.is_empty() else FAILED


## Whether the feed's build is one to have: made later than this one, of another commit. A build of
## work that GitHub has not seen is the later one until GitHub builds again.
func is_newer() -> bool:
	return not newest.is_empty() and int(newest["code"]) > int(build["code"]) and str(newest["commit"]) != str(build["commit"])


## What the newest build has that this one has not, a line a commit, newest first: every commit in
## the feed's log but those this build's own stands on, and but the merges, whose commits are here
## themselves. All of the log where it does not reach back that far, or never held this build's.
func changes() -> PackedStringArray:
	var parents := {}
	for c in newest.get("log", []):
		parents[str(c[0])] = c[1]
	var held := {}
	var walk: Array = [str(build["commit"])]
	while not walk.is_empty():
		var at := str(walk.pop_back())
		if parents.has(at) and not held.has(at):
			held[at] = true
			walk.append_array(parents[at])
	var out: PackedStringArray = []
	for c in newest.get("log", []):
		if not held.has(str(c[0])) and (c[1] as Array).size() < 2:
			out.append(str(c[2]))
	return out


## A build in a line: when it was made, by this phone's clock, and what of.
static func called(b: Dictionary) -> String:
	var t := Time.get_datetime_dict_from_unix_time((int(b["code"]) + int(Time.get_time_zone_from_system()["bias"])) * 60)
	return "%d %s %02d:%02d  ·  %s %s" % [t["day"], MONTHS[int(t["month"]) - 1], t["hour"], t["minute"], b["branch"], str(b["commit"]).left(7)]


## The newest build's megabytes, and how many of them are down.
func megabytes() -> int:
	return roundi(float(newest.get("size", 0)) / 1e6)


func fetched() -> float:
	return clampf(_got / maxf(1.0, float(newest.get("size", 0))), 0.0, 1.0)


# ---------------------------------------------------------------- asking, fetching, installing

## Ask the feed what the newest build is.
func check() -> void:
	if _checking or _fetching or not is_inside_tree():
		return
	why = ""
	_checking = true
	if _feed.request(str(build["feed"])) != OK:
		_answered(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])
	changed.emit()


func _answered(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		why = "GitHub could not be reached."
	elif code == 404:
		why = "GitHub has no build yet."
	else:
		var said := parsed(body.get_string_from_utf8(), ["code", "commit", "branch", "apk", "size", "log"])
		if said.is_empty():
			why = "GitHub's answer could not be read (%d)." % code
		else:
			newest = said
	changed.emit()


## Fetch the newest build's APK. It goes on with the sheet shut, and behind a fight.
func fetch() -> void:
	if _fetching or not is_newer() or not is_inside_tree():
		return
	why = ""
	_feed.cancel_request()   # an answer still to come could name another build than the one on its way
	_checking = false
	_clear()
	DirAccess.make_dir_recursive_absolute(folder)
	_got = 0
	_still = 0.0
	_fetching = true
	set_process(true)
	_apk.download_file = _path("part")
	if _apk.request(str(newest["apk"])) != OK:
		_fetched(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])
	changed.emit()


func stop(because: String = "") -> void:
	_apk.cancel_request()
	_done(because)


func _process(delta: float) -> void:
	var got := _apk.get_downloaded_bytes()
	_still = _still + minf(delta, 1.0) if got == _got else 0.0   # a frame spans however long the phone had the game asleep
	_got = got
	if _still > STALLED:
		stop("The download stalled.")


func _fetched(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var part := _path("part")
	if result == HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN or result == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
		_done("The phone has no room for it.")
	elif result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(part) or FileAccess.get_size(part) != int(newest["size"]):
		_done("The download was cut off.")
	elif DirAccess.rename_absolute(part, _path("apk")) != OK:
		_done("The phone would not keep it.")
	else:
		_held = int(newest["code"])
		_done("")


## The download over, `because` of what, "" for its APK whole on the phone or a tap on STOP.
func _done(because: String) -> void:
	_fetching = false
	set_process(false)
	why = because
	if _held == 0:
		_clear()
	changed.emit()


## Hand the APK to Android's installer, which asks, and shuts the game to lay the new one over it.
func install() -> void:
	if int(opener.call(ProjectSettings.globalize_path("%s/riftgate-%d.apk" % [folder, _held]))) != OK:
		why = "Android's installer did not open."
		changed.emit()


# ---------------------------------------------------------------- the folder

## Where the newest build's APK stands, whole ("apk") or on its way ("part").
func _path(kind: String) -> String:
	return "%s/riftgate-%d.%s" % [folder, int(newest["code"]), kind]


## The folder as a launch finds it: an APK fetched and not installed yet is kept, one this build has
## caught up with goes, and what was left of a download with it.
func tidy() -> void:
	_held = 0
	if not DirAccess.dir_exists_absolute(folder):
		return
	for f in DirAccess.get_files_at(folder):
		var code := int(f.trim_prefix("riftgate-").trim_suffix(".apk")) if f.ends_with(".apk") else 0
		if code > int(build["code"]):
			_held = code
		else:
			DirAccess.remove_absolute(folder.path_join(f))


func _clear() -> void:
	_held = 0
	if DirAccess.dir_exists_absolute(folder):
		for f in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(f))
