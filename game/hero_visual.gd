extends Sprite2D

enum Facing { DOWN, RIGHT, UP, LEFT }

const STEP_DURATION := 0.14

var facing := Facing.DOWN
var walk_time := 0.0


func update_walk(movement: Vector2, delta: float) -> void:
	if movement.is_zero_approx():
		walk_time = 0.0
		frame_coords = Vector2i(facing, 0)
		return

	if absf(movement.x) > absf(movement.y):
		facing = Facing.RIGHT if movement.x > 0.0 else Facing.LEFT
	else:
		facing = Facing.DOWN if movement.y > 0.0 else Facing.UP
	walk_time = fposmod(walk_time + delta, 2.0 * STEP_DURATION)
	frame_coords = Vector2i(facing, 1 + int(walk_time / STEP_DURATION))
