class_name FramePace
extends Node

## The 3D's frame rate, the player's for each kind of screen: the menus, the battle map and the
## skirmish (Ryan, 17 December: "30fps should be a setting, not a force. Can we give different
## settings for fps on menu, map, and skirmish?"; "I'd like to keep the ui fps separate"). The
## panels, the text and the touches run at the glass's own rate always; a kind's setting is how
## often its 3D views are drawn again, each holding its last picture between.
##
## A view is handed over with `pace(view, kind, on)` in place of setting its update mode. Each
## screen holds one of these as a child, and the one on top (the last to enter the tree) ticks
## every paced view once a frame: a view of a kind with a cap draws when its kind's turn comes
## and holds otherwise. With no screen up nothing ticks and every paced view draws every frame,
## so a view made alone (a tool, a test) is as it was. A view that feeds another (a mirror's
## picture on a floor) is tied to it with `follow`, and draws on the frames its leader does.

static var _claims: Array = []
static var _views := {}   # a view's instance id -> {"view": WeakRef, "kind", "on"}
static var _owed := {}    # a kind -> the seconds since its views last drew
static var _tied := {}    # a following view's instance id -> {"view": WeakRef, "leader": WeakRef}

var kind := str(Settings.PACE_KINDS[0])


func _init(of: String = str(Settings.PACE_KINDS[0])) -> void:
	kind = of if Settings.PACE_KINDS.has(of) else str(Settings.PACE_KINDS[0])
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	_claims.append(self)


func _exit_tree() -> void:
	_claims.erase(self)
	if _claims.is_empty():
		tick(0.0, true)


func _process(delta: float) -> void:
	if not _claims.is_empty() and _claims.back() == self:
		tick(delta)


## The kind of screen on top now.
static func ruling() -> String:
	return str(_claims.back().kind) if not _claims.is_empty() else str(Settings.PACE_KINDS[0])


## Hand `view` to the pace of `kind`'s setting, drawn (`on`) or held still. It draws every frame
## until the next tick, so a view made mid-frame has a first picture.
static func pace(view: SubViewport, of: String, on: bool = true) -> void:
	if view == null:
		return
	_views[view.get_instance_id()] = {"view": weakref(view), "kind": of, "on": on}
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_lead()


## Tie `view` to `leader`: it draws on the frames its leader draws and holds when it holds.
static func follow(view: SubViewport, leader: SubViewport) -> void:
	if view == null or leader == null:
		return
	_tied[view.get_instance_id()] = {"view": weakref(view), "leader": weakref(leader)}
	_lead()


static func _lead() -> void:
	for id in _tied.keys():
		var view: SubViewport = (_tied[id]["view"] as WeakRef).get_ref()
		var leader: SubViewport = (_tied[id]["leader"] as WeakRef).get_ref()
		if view == null or leader == null:
			_tied.erase(id)
		elif view.render_target_update_mode != leader.render_target_update_mode or leader.render_target_update_mode == SubViewport.UPDATE_ONCE:
			view.render_target_update_mode = leader.render_target_update_mode


## Take `view` back from the pace: its update mode is its owner's again.
static func release(view: SubViewport) -> void:
	if view != null:
		_views.erase(view.get_instance_id())


## Whether `view` is paced and drawn.
static func running(view: SubViewport) -> bool:
	return view != null and _views.has(view.get_instance_id()) and bool(_views[view.get_instance_id()]["on"])


## A frame of `delta` seconds: each kind with a cap comes due once its interval has passed, and
## every paced view is set to draw this frame or hold. `free_run` has every view on draw, capped
## or not (the last screen leaving).
static func tick(delta: float, free_run: bool = false) -> Dictionary:
	var due := {}
	for k in Settings.PACE_KINDS:
		var cap := 0 if free_run else Settings.frame_cap(str(k))
		if cap <= 0:
			_owed[k] = 0.0
			continue
		var gap := 1.0 / float(cap)
		var owed := float(_owed.get(k, gap)) + delta
		due[k] = owed + delta * 0.25 >= gap   # a quarter frame's grace, so a 60 Hz glass draws every second frame and never every third
		if due[k]:
			owed = maxf(owed - gap, 0.0)
			if owed > gap:
				owed = 0.0   # a long frame owes one picture, never a run of them
		_owed[k] = owed
	for id in _views.keys():
		var entry: Dictionary = _views[id]
		var view: SubViewport = (entry["view"] as WeakRef).get_ref()
		if view == null:
			_views.erase(id)
			continue
		var mode := SubViewport.UPDATE_ALWAYS
		if not bool(entry["on"]):
			mode = SubViewport.UPDATE_DISABLED
		elif due.has(entry["kind"]):
			mode = SubViewport.UPDATE_ONCE if bool(due[entry["kind"]]) else SubViewport.UPDATE_DISABLED
		if view.render_target_update_mode != mode or mode == SubViewport.UPDATE_ONCE:
			view.render_target_update_mode = mode
	_lead()
	return due
