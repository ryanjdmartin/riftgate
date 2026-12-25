class_name RunPlace
extends SubViewport

## A place that stands behind the run's pages: the briefing room's table (HoloTable), the maintenance
## bay (MechBay), the showroom (Showroom). Each builds its own room and says where its eye stands
## (`_frame`); what they share is here: the glass and what a page covers of it (`cover`), the eye and
## its lens, where a point lands on the glass, and the crew.

const NEAR := 0.3             # a shifting lens's near plane (_shift_lens)

var _db: ContentDB
var _clock := 0.0
var _view := Vector2(720.0, 1280.0)   # the glass, in design pixels
var _window := Vector2.ZERO   # what covers it, in design pixels from its top and from its foot
var _fov := 60.0              # degrees across the glass's width
var _camera: Camera3D
var _eye := Vector3.ZERO      # where the eye stands, eased to where the framing puts it,
var _eye_goal := Vector3.ZERO
var _aim := Vector3.ZERO      # what it looks at,
var _shift := 0.0             # and how far its lens is shifted down the glass, in design pixels
var _shift_goal := 0.0
var _techs: Array = []        # the crew, each a Tech


func _process(delta: float) -> void:
	tick(delta)


## A frame of the place.
func tick(_delta: float) -> void:
	pass


## What covers the glass, in design pixels from its top and from its foot: the eye moves to stand
## the place's subject in what is left.
func cover(top: float, bottom: float) -> void:
	if _window.is_equal_approx(Vector2(top, bottom)):
		return
	_window = Vector2(top, bottom)
	_frame()


## Where the eye stands for the glass as it is covered now (_eye_goal, _aim, _shift_goal).
func _frame() -> void:
	pass


## Dress a camera in a lens that shifts up and down the glass as a view camera's does, rather than
## turning the eye (`_place_eye`): the subject stands in the middle of what is left of the glass with
## the eye at its own height.
func _shift_lens(c: Camera3D, far: float) -> void:
	c.projection = Camera3D.PROJECTION_FRUSTUM
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.near = NEAR
	c.far = far
	c.size = 2.0 * NEAR * tan(deg_to_rad(_fov * 0.5))   # the near plane's width


## The eye a frame nearer where the framing puts it, `rate` a second.
func _ease_eye(delta: float, rate: float) -> void:
	var ease := 1.0 - exp(-delta * rate)
	_eye = _eye.lerp(_eye_goal, ease)
	_shift = lerpf(_shift, _shift_goal, ease)
	_place_eye()


func _place_eye() -> void:
	_camera.transform = Transform3D(Basis.looking_at(_aim - _eye, Vector3.UP), _eye)
	_camera.frustum_offset = Vector2(0.0, _shift / _view.x * _camera.size)


## Where a point of the place lands on the glass, in design pixels, seen from `eye` looking at `to`
## through a lens shifted `shift` pixels down the glass.
func _project(eye: Vector3, to: Vector3, point: Vector3, shift: float = 0.0) -> Vector2:
	var basis := Basis.looking_at(to - eye, Vector3.UP)
	var local := basis.inverse() * (point - eye)
	var k := maxf(1e-4, -local.z) * tan(deg_to_rad(_fov * 0.5))
	return Vector2((local.x / k * 0.5 + 0.5) * _view.x, _view.y * 0.5 - local.y / k * _view.x * 0.5 + shift)


## One of the crew at `at`; `look` tells it from the others (Tech.make).
func _tech(role: String, at: Vector3, look: int) -> Tech:
	var t := Tech.make(role, look)
	t.position = at
	add_child(t)
	_techs.append(t)
	return t
