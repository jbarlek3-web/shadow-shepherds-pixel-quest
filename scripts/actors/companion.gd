class_name Companion
extends Node2D
## The off-duty dog. Trots along the player's breadcrumb trail one step behind,
## drawn just behind the lead and slightly dimmed so the lead always reads first.
## Purely visual.

const DELAY_FRAMES := 16
const BEHIND := 1.1

var player: Player
var rig: DogSprite
var _vel := Vector2.ZERO
var _face := 1.0


func setup(p: Player) -> void:
	player = p
	z_index = 9
	rig = DogSprite.new(Dogs.get_spec(Dogs.other(p.lead_id)))
	add_child(rig)
	rig.modulate = Color(0.86, 0.86, 0.9)
	global_position = p.global_position + Vector2(-BEHIND * Tuning.PX, 0)
	p.swapped.connect(_on_swapped)


func _on_swapped(lead_id: String) -> void:
	rig.apply_spec(Dogs.get_spec(Dogs.other(lead_id)))
	rig.kick_squash(0.3)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var idx := player.trail_sample(DELAY_FRAMES)
	var face: float = player.trail_face[idx]
	var target: Vector2 = player.trail_pos[idx] + Vector2(-face * BEHIND * Tuning.PX, 0)
	if player.state == Player.State.DEAD:
		target = global_position
	var prev := global_position
	global_position = global_position.lerp(target, 1.0 - exp(-10.0 * delta))
	_vel = Tuning.m(global_position - prev) / maxf(delta, 0.0001)
	var on_floor := player.trail_floor[idx] == 1 and absf(_vel.y) < 2.0
	if absf(_vel.x) > 0.5:
		_face = signf(_vel.x)
	else:
		_face = face
	rig.facing = _face
	rig.pose = "sit" if (absf(_vel.x) < 0.2 and on_floor and player.v.length() < 0.2) else "normal"
	rig.animate(delta, _vel, on_floor)


func bark() -> void:
	rig.bark()
