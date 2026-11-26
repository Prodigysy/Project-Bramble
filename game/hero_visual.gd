extends Sprite2D

enum Facing { DOWN, RIGHT, UP, LEFT }
enum Pose { IDLE, FIRST_STEP, SECOND_STEP, SWING, FOLLOW_THROUGH }

const STEP_DURATION: float = 0.14

var facing: Facing = Facing.DOWN
var walk_time: float = 0.0


func update_pose(movement: Vector2, delta: float, swing_direction: Vector2, swing_remaining: float) -> void:
	var pose: Pose = Pose.IDLE
	if movement.is_zero_approx():
		walk_time = 0.0
	else:
		facing = _facing_for(movement)
		walk_time = fposmod(walk_time + delta, 2.0 * STEP_DURATION)
		pose = Pose.FIRST_STEP if walk_time < STEP_DURATION else Pose.SECOND_STEP

	if swing_remaining > 0.0:
		facing = _facing_for(swing_direction)
		pose = Pose.SWING if swing_remaining > 0.5 else Pose.FOLLOW_THROUGH
	frame_coords = Vector2i(facing, pose)


func _facing_for(direction: Vector2) -> Facing:
	if direction.is_zero_approx():
		return Facing.RIGHT
	if absf(direction.x) > absf(direction.y):
		return Facing.RIGHT if direction.x > 0.0 else Facing.LEFT
	return Facing.DOWN if direction.y > 0.0 else Facing.UP
