class_name CameraRig
extends Camera2D
## Side-scrolling follow camera (world pixels, y down).
## - horizontal: exponential follow with a facing-based look-ahead
## - vertical: platform-snapping (re-centres when the dog lands or leaves a comfort
##   window), so jumps don't bob the whole screen
## - trauma-based shake, bounded by level extents, optional arena lock
## Gameplay values are in meters (Tuning); converted with PX here.

var target: Player
var backdrop: Backdrop
var min_x := -INF          ## meters
var max_x := INF
var lock_x := NAN
var lock_slack := 4.0
var title_mode := false

var _x := 0.0              ## meters, y up
var _y := 0.0
var _look := 0.0
var _floor_y := 0.0
var _trauma := 0.0
var _time := 0.0
var _cam_h := Tuning.CAM_HEIGHT   ## live: depends on viewport height + orientation


func _ready() -> void:
	enabled = true
	make_current()
	position_smoothing_enabled = false
	ignore_rotation = true


func snap() -> void:
	if target == null:
		return
	_update_frame()
	var p := target.pos_m()
	_floor_y = p.y
	_look = target.facing * Tuning.CAM_LOOK_AHEAD
	_x = clampf(p.x + _look, min_x, max_x)
	_y = _floor_y + _cam_h
	_apply(Vector2.ZERO)


func shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	_time += delta
	_update_frame()
	var p := target.pos_m()
	var look_goal := target.facing * Tuning.CAM_LOOK_AHEAD * (0.6 if Game.portrait else 1.0)
	if title_mode:
		look_goal = 2.5
	_look = lerpf(_look, look_goal, 1.0 - exp(-2.0 * delta))
	var want_x := p.x + _look
	if not is_nan(lock_x):
		want_x = clampf(p.x, lock_x - lock_slack, lock_x + lock_slack)
	want_x = clampf(want_x, min_x, max_x)

	if target.state == Player.State.DEAD:
		pass   # hold the frame while the dog tumbles away
	elif target.is_on_floor():
		_floor_y = p.y
	elif p.y > _floor_y + 4.0:
		_floor_y = p.y - 4.0
	elif p.y < _floor_y - 1.5:
		_floor_y = p.y + 1.5
	var want_y := _floor_y + _cam_h
	if not is_nan(lock_x):
		want_y += 1.2

	_x = lerpf(_x, want_x, 1.0 - exp(-Tuning.CAM_FOLLOW_X * delta))
	_y = lerpf(_y, want_y, 1.0 - exp(-Tuning.CAM_FOLLOW_Y * delta))

	_trauma = maxf(0.0, _trauma - delta * 1.6)
	var s := _trauma * _trauma * 14.0
	var off := Vector2(sin(_time * 47.0) + sin(_time * 23.0) * 0.5, cos(_time * 41.0) + sin(_time * 29.0) * 0.5) * s
	_apply(off)


func _apply(off: Vector2) -> void:
	position = Tuning.px(Vector2(_x, _y)).round()
	offset = off
	if backdrop:
		backdrop.track(position, -_cam_h * Tuning.PX, get_viewport_rect().size.y, _ground_frac())


## Where the floor line sits on screen (0 = top, 1 = bottom). Portrait keeps the
## action in the upper part and leaves the lower part for the touch controls.
func _ground_frac() -> float:
	if Game.portrait:
		return 0.6
	return 0.64 if Game.touch else 0.8


func _update_frame() -> void:
	_cam_h = (_ground_frac() - 0.5) * get_viewport_rect().size.y / Tuning.PX
