extends RefCounted

const Combat = preload("res://game/bramble.gd")
const MIN_GROUP: int = 28
const CELL: float = 144.0

var cells: Dictionary[Vector2i, Array] = {}
var shortlist: Array[Combat.Enemy] = []
var extent: float = 0.0
var enabled: bool = false


func rebuild(actors: Array[Combat.Enemy]) -> void:
	enabled = actors.size() >= MIN_GROUP and _spread(actors)
	shortlist.clear()
	if not enabled and cells.is_empty():
		return
	cells.clear()
	extent = 0.0
	if enabled:
		for actor: Combat.Enemy in actors:
			extent = maxf(extent, actor.radius)
			_insert(actor, Vector2i((actor.pos / CELL).floor()))


func _spread(actors: Array[Combat.Enemy]) -> bool:
	var middle: Vector2 = actors[0].pos
	var far: int = 0
	var min_gap: float = 270.0 if actors.size() > 59 else 412.0
	for i: int in range(1, actors.size(), maxi(1, floori(actors.size() / 12.0))):
		if actors[i].pos.distance_squared_to(middle) > min_gap * min_gap:
			far += 1
			if far >= 3:
				return true
	return false


func _insert(actor: Combat.Enemy, cell: Vector2i) -> void:
	if not cells.has(cell):
		var bin: Array[Combat.Enemy] = []
		cells[cell] = bin
	cells[cell].append(actor)


func moved(actor: Combat.Enemy, old: Vector2) -> void:
	var cell: Vector2i = Vector2i((old / CELL).floor())
	var next: Vector2i = Vector2i((actor.pos / CELL).floor())
	if cell != next and cells.has(cell) and cells[cell].has(actor):
		cells[cell].erase(actor)
		_insert(actor, next)


func avoid(actor: Combat.Enemy, group: Array[Combat.Enemy], gap: float, weight: float) -> Vector2:
	if not enabled:
		return _push(actor, group, gap, weight)
	var border: Vector2 = Vector2.ONE * (actor.radius + gap + extent)
	var first: Vector2i = Vector2i(((actor.pos - border) / CELL).floor())
	var last: Vector2i = Vector2i(((actor.pos + border) / CELL).floor())
	shortlist.clear()
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if cells.has(cell):
				shortlist.append_array(cells[cell])
	return _push(actor, shortlist, gap, weight)


static func _push(actor: Combat.Enemy, group: Array[Combat.Enemy], gap: float, weight: float) -> Vector2:
	var force: Vector2 = Vector2.ZERO
	for other: Combat.Enemy in group:
		if actor == other:
			continue
		var diff: Vector2 = actor.pos - other.pos
		var width: float = other.radius + actor.radius + gap
		if diff.length_squared() < width * width:
			force += diff.normalized() * (1.0 - diff.length() / width) * weight
	return force
