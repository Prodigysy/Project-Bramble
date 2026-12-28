extends RefCounted

const GroveMap = preload("res://game/grove_map.gd")
const CELL: float = 16.0
const ORIGIN: Vector2 = GroveMap.BOUNDS.position + Vector2.ONE * (CELL * 0.5)
const INVALID_CELL: Vector2i = Vector2i(-1, -1)
const SECTOR_SIZE: float = 96.0
const INDEX_RADIUS: float = 32.0


class Sector:
	var circles: Array[Vector3] = []
	var walls: Array[Rect2] = []

var circles: Array[Vector3] = []
var walls: Array[Rect2] = []
var grids: Dictionary[float, AStarGrid2D] = {}
var sectors: Dictionary[Vector2i, Sector] = {}
var empty_sector: Sector = Sector.new()


func set_obstacles(round_obstacles: Array[Vector3], rectangular_obstacles: Array[Rect2]) -> void:
	circles = round_obstacles
	walls = rectangular_obstacles
	grids.clear()
	sectors.clear()
	for circle: Vector3 in circles:
		var box: Rect2 = Rect2(Vector2(circle.x, circle.y), Vector2.ZERO).grow(circle.z)
		for sector: Sector in _overlap(box):
			sector.circles.append(circle)
	for wall: Rect2 in walls:
		for sector: Sector in _overlap(wall):
			sector.walls.append(wall)


func _overlap(area: Rect2) -> Array[Sector]:
	var padded: Rect2 = area.grow(INDEX_RADIUS + 0.02)
	var first: Vector2i = Vector2i((padded.position / SECTOR_SIZE).floor())
	var last: Vector2i = Vector2i((padded.end / SECTOR_SIZE).floor())
	var result: Array[Sector] = []
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if not sectors.has(cell):
				sectors[cell] = Sector.new()
			result.append(sectors[cell])
	return result


func walk(start: Vector2, target: Vector2, radius: float) -> Vector2:
	if start == target:
		return start
	if radius <= INDEX_RADIUS and start.distance_squared_to(target) <= radius * radius:
		var cell: Vector2i = Vector2i((target / SECTOR_SIZE).floor())
		var sector: Sector = sectors.get(cell, empty_sector)
		if GroveMap.can_stand(target, radius + 0.03, sector.circles, sector.walls):
			return target
	return GroveMap.walk(start, target, radius, circles, walls)


func route(start: Vector2, target: Vector2, radius: float) -> PackedVector2Array:
	var grid: AStarGrid2D = _grid(radius)
	var from: Vector2i = _near_cell(grid, start, radius, true)
	var to: Vector2i = _near_cell(grid, target, radius, false)
	if from == INVALID_CELL or to == INVALID_CELL:
		return PackedVector2Array()
	return grid.get_point_path(from, to)


func spawn_position(position: Vector2, radius: float) -> Vector2:
	if GroveMap.can_stand(position, radius, circles, walls):
		return position
	var grid: AStarGrid2D = _grid(radius)
	var cell: Vector2i = _near_cell(grid, position, radius, false)
	if cell != INVALID_CELL:
		return grid.get_point_position(cell)
	return position


func _grid(radius: float) -> AStarGrid2D:
	if grids.has(radius):
		return grids[radius]
	var grid: AStarGrid2D = AStarGrid2D.new()
	var usable: Rect2 = GroveMap.BOUNDS.grow(-radius)
	var first: Vector2i = Vector2i(((usable.position - ORIGIN) / CELL).ceil())
	var last: Vector2i = Vector2i(((usable.end - ORIGIN) / CELL).floor())
	grid.region = Rect2i(first, last - first + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = ORIGIN
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for wall: Rect2 in walls:
		var box: Rect2 = wall.grow(radius)
		var region: Rect2i = _cells_for(box).intersection(grid.region)
		for y: int in range(region.position.y, region.end.y):
			for x: int in range(region.position.x, region.end.x):
				var id: Vector2i = Vector2i(x, y)
				if box.grow(-0.02).has_point(grid.get_point_position(id)):
					grid.set_point_solid(id)
	for circle: Vector3 in circles:
		var center: Vector2 = Vector2(circle.x, circle.y)
		var clearance: float = circle.z + radius
		var extent: Vector2 = Vector2.ONE * clearance
		var region: Rect2i = _cells_for(Rect2(center - extent, extent * 2.0)).intersection(grid.region)
		for y: int in range(region.position.y, region.end.y):
			for x: int in range(region.position.x, region.end.x):
				var id: Vector2i = Vector2i(x, y)
				if center.distance_squared_to(grid.get_point_position(id)) < clearance * clearance:
					grid.set_point_solid(id)
	grids[radius] = grid
	return grid


func _cells_for(area: Rect2) -> Rect2i:
	var first: Vector2i = Vector2i(((area.position - ORIGIN) / CELL).floor())
	var last: Vector2i = Vector2i(((area.end - ORIGIN) / CELL).ceil())
	return Rect2i(first, last - first + Vector2i.ONE)


func _near_cell(grid: AStarGrid2D, point: Vector2, radius: float, reachable: bool) -> Vector2i:
	var middle: Vector2i = Vector2i(((point - ORIGIN) / CELL).round())
	var reach: int = 2 if reachable else 6
	var area: Rect2i = Rect2i(middle - Vector2i.ONE * reach, Vector2i.ONE * (reach * 2 + 1)).intersection(grid.region)
	var best: Vector2i = INVALID_CELL
	var best_distance: float = INF
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var id: Vector2i = Vector2i(x, y)
			if grid.is_point_solid(id):
				continue
			var position: Vector2 = grid.get_point_position(id)
			var distance: float = point.distance_squared_to(position)
			if distance >= best_distance:
				continue
			if reachable and walk(point, position, radius).distance_squared_to(position) > 0.04:
				continue
			best = id
			best_distance = distance
	return best
