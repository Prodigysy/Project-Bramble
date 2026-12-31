extends "res://game/wake_map.gd"

const TILE: Vector2 = Vector2(2940.0, 2400.0)
const SIZES: Array[int] = [2, 3, 2, 1, 1]
const STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _trail: Array[Vector2i] = []
var _lands: Dictionary[Vector2i, int] = {}
var _phase: Vector2
var _bend: Vector2


func _init(area: Region, roll: int, step: int) -> void:
	super(area)
	map_seed = roll
	leg = step
	_dice.seed = roll
	_phase = Vector2(_dice.randf() * TAU, _dice.randf() * TAU)
	_bend = Vector2(_dice.randf_range(270.0, 445.0), _dice.randf_range(240.0, 375.0))
	var starts: Array[Vector2i] = [Vector2i.ZERO, Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i.ONE]
	_trace(starts[_dice.randi_range(0, starts.size() - 1)])
	var k: int = 0
	for land: int in SIZES.size():
		for count: int in SIZES[land]:
			_lands[_trail[k]] = land
			k += 1
	districts.clear()
	roads.clear()
	var obstructions: Array[Vector3] = solids.duplicate()
	solids.clear()
	_blocks.clear()
	for land: int in SIZES.size():
		var tiles: Array[Vector2i] = []
		for tile: Vector2i in _trail:
			if _lands[tile] == land:
				tiles.append(tile)
		_coast(tiles)
		_relocate(land, tiles, obstructions)
	_bridges()
	if region == Region.HARBOR:
		places[Site.WEST].title = "Судовой шпиль"
		places[Site.EAST].title = "Якорный шпиль"
	elif region == Region.KILNS:
		places[Site.WEST].title = "Медный ковш"
		places[Site.EAST].title = "Чугунный ковш"
	elif region == Region.ARCHIVE:
		features[Site.ARENA] = near_shore(center(Site.ARENA), Vector2.DOWN) - Vector2(0, 90)
	if leg in [1, 2]:
		places[Site.ARENA].title = ["Казна флота", "Казна цеха", "Казна архива"][region]
	if leg == 2:
		started = true
		first = true
		second = true
	_frame_map()


func _trace(tile: Vector2i) -> bool:
	_trail.append(tile)
	if _trail.size() == 9:
		return true
	var directions: Array[Vector2i] = STEPS.duplicate()
	_shuffle(directions)
	for offset: Vector2i in directions:
		var next: Vector2i = tile + offset
		if next.x in range(3) and next.y in range(3) and next not in _trail and _trace(next):
			return true
	_trail.pop_back()
	return false


func _shuffle(list: Array) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = _dice.randi_range(0, i)
		var temp: Variant = list[i]
		list[i] = list[j]
		list[j] = temp


func _warp(point: Vector2) -> Vector2:
	var s: Vector2 = point / BOUNDS.size * PI
	return point + _bend * Vector2(sin(s.x) * sin(1.9 * s.y + _phase.x), sin(s.y) * cos(2.2 * s.x + _phase.y))


func _coast(tiles: Array[Vector2i]) -> void:
	var edges: Dictionary[Vector2i, Vector2i] = {}
	for tile: Vector2i in tiles:
		var point: Vector2i = tile
		for side: int in 4:
			var end: Vector2i = point + STEPS[side]
			if tile + STEPS[(side + 3) % 4] not in tiles:
				edges[point] = end
			point = end
	var coords: Array[int] = []
	var corner: Vector2i = edges.keys()[0]
	var before: Vector2i = edges.find_key(corner)
	var pad: float = _dice.randf_range(158.0, 241.0)
	for i: int in edges.size():
		var next: Vector2i = edges[corner]
		var ahead: Vector2 = Vector2(next - corner)
		var inward: Vector2 = -ahead.orthogonal()
		var former: Vector2 = -Vector2(corner - before).orthogonal()
		var axis: Vector2 = former if former == inward else former + inward
		var point: Vector2 = Vector2(corner) * TILE + axis * (pad + _dice.randf_range(12.0, 124.0))
		point = _warp(point)
		coords.append(roundi(point.x))
		coords.append(roundi(point.y))
		for j: int in range(1, 5):
			var t: float = (j + _dice.randf_range(-0.13, 0.13)) / 5.0
			point = (Vector2(corner) + ahead * t) * TILE + inward * (pad + _dice.randf_range(-136.0, 178.0))
			point = _warp(point)
			coords.append(roundi(point.x))
			coords.append(roundi(point.y))
		before = corner
		corner = next
	_shore([2, 1, 2][region] if tiles.size() > 1 else 2, coords)


func _relocate(land: int, tiles: Array[Vector2i], obstructions: Array[Vector3]) -> void:
	var ids: Array[int] = []
	for id: int in places.size():
		if places[id].land == land:
			ids.append(id)
	_shuffle(ids)
	_shuffle(tiles)
	for index: int in tiles.size():
		var base: Vector2 = (Vector2(tiles[index]) + Vector2(0.5, 0.5)) * TILE
		var count: int = ceili(float(ids.size()) / (tiles.size() - index))
		var slots: Array[Vector2] = []
		match count:
			1:
				slots = [Vector2.ZERO]
			2:
				var spread: Vector2 = Vector2(644.0, _dice.randf_range(140.0, 385.0))
				slots = [spread, -spread]
			3:
				slots = [Vector2(-661, -427), Vector2(661, -427), Vector2(0, 455)]
			4:
				slots = [Vector2(-653, -485), Vector2(653, -485), Vector2(-653, 485), Vector2(653, 485)]
		var flip: float = -1.0 if _dice.randf() < 0.5 else 1.0
		for slot: Vector2 in slots:
			var id: int = ids.pop_back()
			var old: Vector2 = features[id]
			var delta: Vector2 = old - places[id].center
			var offset: Vector2 = Vector2(slot.x, slot.y * flip)
			if land != 4:
				offset += Vector2(_dice.randf_range(-98.0, 98.0), _dice.randf_range(-41.0, 41.0))
			places[id].center = _warp(base + offset)
			features[id] = places[id].center + delta
			for disk: Vector3 in obstructions:
				if Vector2(disk.x, disk.y).is_equal_approx(old):
					block(features[id], disk.z)


func _bridges() -> void:
	var deck: Deck = [Deck.TIMBER, Deck.GRATE, Deck.MIRROR][region]
	for land: int in 4:
		var joins: Array[Vector2i] = []
		for tile: Vector2i in _trail:
			if _lands[tile] != land:
				continue
			for dir: Vector2i in STEPS:
				if _lands.get(tile + dir, -1) == land + 1:
					joins.append(tile * 2 + dir)
		_shuffle(joins)
		if land != 1:
			var gate: Gate = [Gate.START, Gate.OPEN, Gate.ASCENT, Gate.FINAL][land]
			_link(joins[0], land, _dice.randf_range(-336, 336), gate, deck)
			if joins.size() > 1 and _dice.randf() < 0.65:
				_link(joins[1], land, _dice.randf_range(-300, 300), gate, deck)
			continue
		var pair: Array[Gate] = [Gate.FIRST, Gate.SECOND]
		if region == Region.KILNS:
			pair = [Gate.EITHER, Gate.BOTH]
			if joins.size() > 1:
				pair.append(Gate.BOTH)
		for index: int in pair.size():
			var span: int = index % joins.size()
			var shift: float = _dice.randf_range(-131, 131)
			if index + joins.size() < pair.size():
				shift -= 553.0
			elif index >= joins.size():
				shift += 553.0
			var floor_type: Deck = Deck.GLASS if pair[index] == Gate.EITHER else deck
			_link(joins[span], land, shift, pair[index], floor_type)


func _link(join: Vector2i, land: int, shift: float, gate: Gate, deck: Deck) -> void:
	var seam: Vector2 = (Vector2(join) + Vector2.ONE) * TILE * 0.5
	var cross: Vector2 = Vector2.RIGHT if join.x % 2 == 1 else Vector2.DOWN
	if _lands[Vector2i(((seam + cross * 300.0) / TILE).floor())] == land:
		cross *= -1.0
	seam += cross.orthogonal() * shift
	var reach: Vector2 = cross * _dice.randf_range(590.0, 690.0)
	var width: float = _dice.randf_range(356, 421)
	_lane(land, land + 1, _warp(seam - reach), _warp(seam + reach), width, _dice.randf_range(-41, 41), gate, deck)
