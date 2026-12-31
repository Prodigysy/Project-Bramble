extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Heroes = Combat.Heroes
const PIVOT_LIMIT: float = 38.0
const TURN_SPEED: Array[float] = [10.8, 8.9, 9.6, 9.0, 10.1, 12.5]

var held: float = 0.0
var turn: float = 0.0
var look: float = 0.0
var speed: float = 0.0
var travel: Vector3 = Vector3.ZERO
var reset: bool = true
var _rate: float = 0.0
var _last: int = -1
var _target: float = 0.0
var _recovery: float = 0.0
var _winding: bool = false


func advance(game: Combat, current: float, shift: Vector3, dt: float) -> float:
	var hero: int = game.hero
	var moving: bool = shift.length_squared() > 0.00001
	var rushing: bool = game.dash_time > 0.0
	var winding: bool = game.primary_windup > 0.0
	var swinging: bool = hero == Heroes.Kind.GARRUK and game.slash_time > 0.0
	reset = _last != hero or shift.length_squared() >= 1.0 or dt <= 0.0
	if reset:
		_last = hero
		_winding = false
		_rate = 0.0
		turn = 0.0
		held = 0.0
		_recovery = 0.0
		look = 0.0
		speed = 0.0
		travel = Vector3.ZERO
		_target = atan2(-game.aim.x, -game.aim.y) if not game.aim.is_zero_approx() else current
		return _target
	if game.hp <= 0.0:
		return current
	var released: bool = _winding and not winding and game.fire_cooldown > 0.0 and not rushing
	_winding = winding
	held = maxf(0.0, held - dt)
	_recovery = maxf(0.0, _recovery - dt)
	var forward: Vector2 = game.aim
	if rushing:
		held = 0.0
		_recovery = 0.16
		forward = game.dash_direction
		if hero == Heroes.Kind.LON and game.witness.quarry != null:
			forward = game.player.direction_to(game.witness.quarry.pos)
	elif winding or released or swinging:
		held = clampf(game.combat_stats.interval + 0.09, 0.48, 1.40)
		if swinging and not winding:
			forward = game.slash_aim
	elif held <= 0.0:
		if moving and (game.auto_aim or game.touch_controls or forward.is_zero_approx()):
			forward = Vector2(shift.x, shift.z)
		elif game.auto_aim or game.touch_controls or _recovery > 0.0:
			forward = Vector2.ZERO
	if not forward.is_zero_approx():
		_target = atan2(-forward.x, -forward.y)
	var gap: float = angle_difference(current, _target)
	if absf(gap) > PI - 0.14 and gap * _rate < -0.6:
		gap -= signf(gap) * TAU
	var top: float = TURN_SPEED[hero]
	var arrival: float = absf(gap) / (game.primary_windup + dt)
	if rushing:
		top = 16.0
	elif winding or released:
		top = clampf(arrival * 1.14, 17.0, PIVOT_LIMIT)
	elif held > 0.0:
		top *= 1.16
	var response: float = 24.0 if winding or rushing else 15.0
	var desired: float = clampf(gap * response, -top, top)
	if winding:
		var required: float = (absf(gap) - PIVOT_LIMIT * game.primary_windup) / dt
		var ramp: float = move_toward(_rate, desired, (380.0 + top * 24.0) * dt)
		_rate = signf(gap) * clampf(ramp * signf(gap), clampf(required, 0.0, top), top)
	elif released:
		_rate = clampf(gap / dt, -PIVOT_LIMIT, PIVOT_LIMIT)
	else:
		_rate = move_toward(_rate, desired, 169.0 * dt)
	var step: float = clampf(_rate * dt, -absf(gap), absf(gap))
	if absf(gap) < 0.001:
		step = gap
		_rate = 0.0
	turn = lerpf(turn, clampf(step / (dt * top), -1.0, 1.0), 1.0 - exp(-13.0 * dt))
	look = move_toward(look, clampf(gap - step, -0.43, 0.43), 3.2 * dt)
	if released:
		_rate = 0.0
	var yaw: float = current + step
	var local: Vector3 = shift.normalized().rotated(Vector3.UP, PI - yaw) if moving else Vector3.ZERO
	travel = travel.lerp(local, 1.0 - exp(-17.0 * dt))
	speed = lerpf(speed, 1.0 if moving and not rushing else 0.0, 1.0 - exp(-16.0 * dt))
	return yaw
