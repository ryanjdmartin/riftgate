class_name FramePace
extends Node

## A screen's claim on the frame rate. The player sets one for the menus, one for the battle map
## and one for the skirmish (Ryan, 17 December: "30fps should be a setting, not a force. Can we
## give different settings for fps on menu, map, and skirmish?"), and the screen on top is the one
## whose setting runs: each screen holds one of these as a child, the last to enter the tree
## rules, and as it leaves the one under it rules again. With no screen up the menus' setting
## runs. The cap is the whole game's (Engine.max_fps), panels and touches included, so a frame
## that is never drawn costs the battery nothing.

static var _claims: Array = []

var kind := Settings.PACE_KINDS[0]


func _init(of: String = Settings.PACE_KINDS[0]) -> void:
	kind = of if Settings.PACE_KINDS.has(of) else Settings.PACE_KINDS[0]


func _enter_tree() -> void:
	_claims.append(self)
	apply()


func _exit_tree() -> void:
	_claims.erase(self)
	apply()


## The kind of screen on top now.
static func ruling() -> String:
	return str(_claims.back().kind) if not _claims.is_empty() else str(Settings.PACE_KINDS[0])


## Put the ruling screen's setting on the engine: its frames a second, or none for the glass's own.
static func apply() -> void:
	Engine.max_fps = Settings.frame_cap(ruling())
