extends RefCounted

enum State { IDLE, FUSE, CLOUD, SPENT }

const OFFSETS: Array[Vector2] = [Vector2(-248, -117), Vector2(-155, -96), Vector2(-56, -168)]
const TRIGGER_RADIUS: float = 32.0
const CLOUD_RADIUS: float = 44.0
const FUSE_DURATION: float = 0.45
const CLOUD_DURATION: float = 5.0
const DAMAGE_INTERVAL: float = 0.9
const DAMAGE: float = 8.0

class Trap:
	var position: Vector2
	var state: State = State.IDLE
	var remaining: float = 0.0

	func _init(at: Vector2) -> void:
		position = at

var traps: Array[Trap] = []
var damage_left: float = 0.0


func _init(garden_center: Vector2) -> void:
	for offset: Vector2 in OFFSETS:
		traps.append(Trap.new(garden_center + offset))


func advance(delta: float, player: Vector2, active: bool, can_hurt: bool) -> bool:
	damage_left = maxf(0.0, damage_left - delta)
	var in_cloud: bool = false
	for trap: Trap in traps:
		var distance_squared: float = player.distance_squared_to(trap.position)
		match trap.state:
			State.IDLE:
				if active and distance_squared <= TRIGGER_RADIUS * TRIGGER_RADIUS:
					trap.state = State.FUSE
					trap.remaining = FUSE_DURATION
			State.FUSE:
				trap.remaining -= delta
				if trap.remaining <= 0.0:
					trap.state = State.CLOUD
					trap.remaining = CLOUD_DURATION
			State.CLOUD:
				trap.remaining -= delta
				if trap.remaining <= 0.0:
					trap.state = State.SPENT
		if active and trap.state == State.CLOUD and distance_squared <= CLOUD_RADIUS * CLOUD_RADIUS:
			in_cloud = true
	if not in_cloud or not can_hurt or damage_left > 0.0:
		return false
	damage_left = DAMAGE_INTERVAL
	return true
