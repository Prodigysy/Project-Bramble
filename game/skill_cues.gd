extends RefCounted

const Build = preload("res://game/class_build.gd")
const MAX_ACTIVE: int = 12
const MAX_PER_SKILL: int = 4


class Cue:
	var branch: Build.Branch
	var fusion: Build.Fusion
	var origin: Vector2
	var end: Vector2
	var radius: float
	var other: Vector2
	var start: float
	var duration: float


var active: Array[Cue] = []
var clock: float = 0.0
var revision: int = 0


func advance(delta: float) -> void:
	clock += delta
	for index: int in range(active.size() - 1, -1, -1):
		var cue: Cue = active[index]
		if clock >= cue.start + cue.duration:
			active.remove_at(index)
			revision += 1


func branch(id: Build.Branch, origin: Vector2, end: Vector2, radius: float, delay: float = 0.0) -> void:
	_add(id, Build.Fusion.NONE, origin, end, radius, delay, Vector2.INF)


func fusion(id: Build.Fusion, origin: Vector2, end: Vector2, radius: float, delay: float = 0.0, other: Vector2 = Vector2.INF) -> void:
	_add(Build.Branch.NONE, id, origin, end, radius, delay, other)


func _add(skill: Build.Branch, mutation: Build.Fusion, origin: Vector2, end: Vector2, radius: float, delay: float, other: Vector2) -> void:
	var same: int = 0
	var oldest_branch: int = -1
	for index: int in active.size():
		var previous: Cue = active[index]
		if oldest_branch < 0 and previous.branch != Build.Branch.NONE:
			oldest_branch = index
		if previous.branch != skill or previous.fusion != mutation:
			continue
		same += 1
		if same >= MAX_PER_SKILL:
			return
		if absf(previous.start - clock - delay) < 0.09 and previous.origin.distance_squared_to(origin) < 32.0 * 32.0 and previous.end.distance_squared_to(end) < 32.0 * 32.0:
			return
	if active.size() >= MAX_ACTIVE:
		if oldest_branch < 0 and skill != Build.Branch.NONE:
			return
		active.remove_at(maxi(0, oldest_branch))
	var cue: Cue = Cue.new()
	cue.branch = skill
	cue.fusion = mutation
	cue.origin = origin
	cue.end = end
	cue.radius = radius
	cue.other = other
	cue.start = clock + delay
	cue.duration = 0.34 if skill != Build.Branch.NONE else 0.51
	active.append(cue)
	revision += 1
