extends RefCounted

const Build = preload("res://game/class_build.gd")
const Cues = preload("res://game/skill_cues.gd")

# Pitch, turn and bank followed by the two hand directions at the crest of the gesture.
const CHEST: Array[Vector3] = [
	Vector3(4, -8, 2), Vector3(-7, 4, -4), Vector3(7, -13, -8), Vector3(-1, 15, 5), Vector3(10, 4, -3),
	Vector3(-9, -15, 5), Vector3(-4, 17, -6), Vector3(12, -6, 3), Vector3(13, 9, -5), Vector3(3, -12, 4),
	Vector3(-6, 5, 3), Vector3(2, 14, -5), Vector3(-8, -9, 3), Vector3(6, -12, -5), Vector3(11, 3, 5),
	Vector3(5, 7, 3), Vector3(9, -13, -7), Vector3(-4, -8, 4), Vector3(2, 15, -3), Vector3(-9, 3, 4),
	Vector3(-6, -10, -3), Vector3(5, 17, -6), Vector3(10, -11, 4), Vector3(0, -16, 5), Vector3(7, 5, -2),
	Vector3(8, 8, 2), Vector3(4, -18, 6), Vector3(-5, 11, 4), Vector3(8, -6, -5), Vector3(12, 13, 8),
]
const LEFT: Array[Vector3] = [
	Vector3.ZERO, Vector3.ZERO, Vector3(-0.2, -0.5, 1), Vector3.ZERO, Vector3.ZERO,
	Vector3(0.35, -0.3, 1), Vector3(1, 0.1, 0.3), Vector3(0.5, -0.2, 1), Vector3(0.7, -1, 0.3), Vector3(0.1, 0.2, 1),
	Vector3(0.7, 0.7, 0.6), Vector3(1, -0.14, 0.4), Vector3(0.1, 0.74, 1), Vector3(0.3, -0.2, 1), Vector3(0.2, -1, 0.6),
	Vector3(0.56, -0.61, 1), Vector3(0.77, -0.38, -0.6), Vector3(-0.1, 0.37, 1), Vector3(0.2, 0.13, 1), Vector3(1, 0.82, 0.14),
	Vector3(0.4, -0.6, 1), Vector3(0.8, -0.5, -0.7), Vector3(1, 0.37, 0.5), Vector3(0.12, 0.45, 1), Vector3(0.33, -0.8, -0.4),
	Vector3(0.54, -0.7, -0.7), Vector3(-0.15, 0.04, 1), Vector3(0.46, 0.56, 1), Vector3(0.1, 0.1, 1), Vector3(1, 0.14, -0.74),
]
const RIGHT: Array[Vector3] = [
	Vector3(-0.92, -0.14, 0.42), Vector3(-0.39, 0.67, 1), Vector3(-0.7, -0.22, -1), Vector3(-0.23, 0.18, 1), Vector3(-0.57, -1, 0.68),
	Vector3(-0.76, -0.41, 0.4), Vector3(-1, 0.16, 0.41), Vector3(-0.48, -0.3, -0.7), Vector3(-0.32, -0.83, 1), Vector3(-0.52, -0.61, 0.76),
	Vector3(-0.65, 0.33, 1), Vector3(-0.47, -0.33, 1), Vector3(-0.76, 0.94, 0.6), Vector3(-0.27, -0.24, 1), Vector3(-0.71, -0.87, 0.33),
	Vector3(-0.46, -0.65, 1), Vector3(-0.52, 0.16, 1), Vector3(0.06, 0.25, 1), Vector3(-1, -0.26, 0.3), Vector3(-1, 0.63, 0.48),
	Vector3(-0.36, 0.78, 1), Vector3(-0.7, -0.14, 1), Vector3(-0.14, 0.35, 1), Vector3(0.27, 0.31, 1), Vector3(-0.45, -0.6, 1),
	Vector3(-0.22, -0.13, 1), Vector3(0.1, -0.2, 1), Vector3(-0.22, 0.1, 1), Vector3(-0.95, 0.12, -0.1), Vector3(-0.67, -0.76, -0.7),
]

var source: Cues
var first: int = -1
var second: int = -1
var start: float = -1.0
var chest: Vector3 = Vector3.ZERO
var left: Vector3 = Vector3.ZERO
var right: Vector3 = Vector3.ZERO
var flinch: float = 0.0
var contact: float = 0.0
var contact_power: float = 0.0
var last_swing: int = -1
var side: float = 1.0


func clear() -> void:
	source = null
	start = -1.0
	first = -1
	second = -1
	flinch = 0.0
	contact = 0.0
	last_swing = -1
	chest = Vector3.ZERO
	left = Vector3.ZERO
	right = Vector3.ZERO


func connect_hit(serial: int, heavy: bool) -> void:
	if serial == last_swing:
		return
	last_swing = serial
	contact = 0.19
	contact_power = 1.32 if heavy else 0.88
	side = 1.0 if serial % 2 == 1 else -1.0


func advance(cues: Cues, dt: float) -> void:
	if source != cues:
		start = -1.0
		first = -1
		second = -1
		source = cues
	chest = Vector3.ZERO
	left = Vector3.ZERO
	right = Vector3.ZERO
	if cues.clock - start >= (0.45 if second != -1 else 0.29):
		_pick(cues)
	if first != -1:
		var age: float = cues.clock - start
		if second == -1:
			_pose(first, age / 0.34, 1.0)
		else:
			_pose(first, age / 0.32, 0.91)
			_pose(second, (age - 0.166) / 0.344, 1.04)
	contact = maxf(0.0, contact - dt)
	flinch = maxf(0.0, flinch - dt)
	if contact > 0.0:
		var grip: float = _pulse(0.19 - contact, 0.034, 0.13) - _pulse(0.19 - contact, 0.12, 0.19) * 0.26
		chest += Vector3(3.6, 5.2 * side, -1.7 * side) * (grip * contact_power)
	if flinch > 0.0:
		var recoil: float = _pulse(0.28 - flinch, 0.057, 0.28)
		chest += Vector3(-10.0, -4.6, 4.7) * recoil
		left += Vector3(0.0, -0.08, 0.17) * recoil


func _pick(cues: Cues) -> void:
	var pick: Cues.Cue
	for cue: Cues.Cue in cues.active:
		if cue.start <= start or cue.start > cues.clock or cue.start < cues.clock - 0.093:
			continue
		if pick == null or (pick.fusion == Build.Fusion.NONE and cue.fusion != Build.Fusion.NONE):
			pick = cue
	if pick == null:
		return
	start = pick.start
	if pick.fusion == Build.Fusion.NONE:
		first = pick.branch
		second = -1
	else:
		var count: int = Build.PAIRS.size()
		var pair: Vector2i = Build.PAIRS[pick.fusion % count]
		var offset: int = floori(float(pick.fusion) / count) * Build.BRANCHES_PER_HERO
		first = offset + pair.x
		second = offset + pair.y


func _pose(branch: int, t: float, power: float) -> void:
	if t < 0.0 or t >= 1.0:
		return
	var turn: float = _pulse(t, 0.34, 0.94)
	var arms: float = _pulse(t, 0.42, 1.0)
	var gather: float = _pulse(t, 0.115, 0.29)
	var settle: float = _pulse(t, 0.81, 1.0)
	chest += CHEST[branch] * ((turn - 0.26 * gather - 0.14 * settle) * power)
	var weight: float = arms * power
	left += LEFT[branch].normalized() * (weight * 0.57)
	right += RIGHT[branch].normalized() * (weight * 0.48)


func _pulse(t: float, peak: float, end: float) -> float:
	return smoothstep(0.0, peak, t) * (1.0 - smoothstep(peak, end, t))
