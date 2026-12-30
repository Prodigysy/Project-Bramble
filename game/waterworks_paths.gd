extends RefCounted

const SUBDIVISIONS: int = 4
const STEP: float = 0.5
var nav: AStarGrid2D = AStarGrid2D.new()
var fixed: Array[Rect2] = []
var start: Vector2i = Vector2i(-1, -1)
var end: Vector2i = Vector2i(-1, -1)
var trail: PackedVector2Array = PackedVector2Array()


func build(size: Vector2i, bodies: Array[StaticBody3D]) -> void:
	nav.region = Rect2i(Vector2i.ZERO, size * SUBDIVISIONS)
	nav.cell_size = Vector2.ONE / SUBDIVISIONS
	nav.offset = nav.cell_size * 0.5
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for body: StaticBody3D in bodies:
		for node: Node in body.get_children():
			var collider: CollisionShape3D = node as CollisionShape3D
			if collider == null or not collider.shape is BoxShape3D:
				continue
			var box: BoxShape3D = collider.shape as BoxShape3D
			var span: Vector2 = Vector2(box.size.x, box.size.z)
			fixed.append(Rect2(Vector2(collider.position.x, collider.position.z) - span * 0.5, span))


func gates(closed: Array[Rect2]) -> void:
	nav.fill_solid_region(nav.region, false)
	for area: Rect2 in fixed:
		_block(area)
	for area: Rect2 in closed:
		_block(Rect2(area.position * 2.0, area.size * 2.0))
	start = Vector2i(-1, -1)


func _block(area: Rect2) -> void:
	var padded: Rect2 = area.grow(0.35)
	var first: Vector2i = Vector2i((padded.position / STEP - Vector2.ONE * 0.5).ceil())
	var last: Vector2i = Vector2i((padded.end / STEP - Vector2.ONE * 0.5).floor())
	nav.fill_solid_region(Rect2i(first, last - first + Vector2i.ONE).intersection(nav.region))


func _nearest(at: Vector2) -> Vector2i:
	var cell: Vector2i = Vector2i((at * SUBDIVISIONS).floor())
	if nav.is_in_boundsv(cell) and not nav.is_point_solid(cell):
		return cell
	var best: Vector2i = Vector2i(-1, -1)
	var distance: float = INF
	for x: int in range(cell.x - 4, cell.x + 5):
		for y: int in range(cell.y - 4, cell.y + 5):
			var id: Vector2i = Vector2i(x, y)
			if nav.is_in_boundsv(id) and not nav.is_point_solid(id):
				var gap: float = nav.get_point_position(id).distance_squared_to(at)
				if gap < distance:
					distance = gap
					best = id
	return best


func trace(at: Vector2, goal: Vector2) -> PackedVector2Array:
	var a: Vector2i = _nearest(at)
	var b: Vector2i = _nearest(goal) if goal.x >= 0.0 else Vector2i(-1, -1)
	if a != start or b != end:
		start = a
		end = b
		trail = nav.get_point_path(a, b) if a.x >= 0 and b.x >= 0 else PackedVector2Array()
	return trail
