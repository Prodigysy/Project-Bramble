extends RefCounted

enum Region { HARBOR, KILNS, ARCHIVE }
enum Site { LANDING, HALL, WEST, EAST, FOCUS, ARENA, REST, VAULT, ENTRY, LOCK, MARKET, HUNT, PASS, NORTH, SOUTH, LINK, FORT, WATCH, SANCTUARY, RUINS, COVE, ALTAR, HEIGHTS }
enum Gate { OPEN, FIRST, SECOND, EITHER, BOTH, START, ASCENT, FINAL }
enum Deck { STONE, TIMBER, GRATE, GLASS, MIRROR }

const TITLES: Array[String] = ["Соляная гавань", "Печи стеклодувов", "Библиотека дождя"]
const CHAPTERS: Array[String] = ["harbor", "kilns", "archive"]
const TINT: Array[Color] = [Color("#8fdfe9"), Color("#ffb158"), Color("#c4abff")]
const BOUNDS: Rect2 = Rect2(0, 0, 8820, 7210)
const SCALE: float = 0.02
const BODY: float = 16.0
const PATH_MARGIN: float = BODY + 8.0
const CELL: float = 51.0
const GRID: float = 352.0


class Plaza:
	var title: String
	var land: int
	var center: Vector2
	var size: Vector2
	var corner: float

	func _init(text: String, point: Vector2, half: Vector2, rounding: float) -> void:
		title = text
		center = point
		size = half
		corner = minf(rounding, minf(half.x, half.y))

	func distance(point: Vector2) -> float:
		var q: Vector2 = (point - center).abs() - size + Vector2.ONE * corner
		return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - corner

	func edge(dir: Vector2) -> Vector2:
		var low: float = 0.0
		var high: float = size.length()
		for step: int in 12:
			var mid: float = (low + high) * 0.5
			if distance(center + dir * mid) < 0.0:
				low = mid
			else:
				high = mid
		return center + dir * low


class District:
	var rim: PackedVector2Array
	var bounds: Rect2
	var inner: Dictionary[float, PackedVector2Array] = {}

	func _init(vertices: PackedVector2Array) -> void:
		rim = vertices
		bounds = Rect2(rim[0], Vector2.ZERO)
		for point: Vector2 in rim:
			bounds = bounds.expand(point)
		inner[0.0] = rim

	func contains(point: Vector2, margin: float = 0.0) -> bool:
		if not bounds.has_point(point):
			return false
		if not inner.has(margin):
			var shapes: Array[PackedVector2Array] = Geometry2D.offset_polygon(rim, -margin, Geometry2D.JOIN_MITER)
			inner[margin] = shapes.front() if not shapes.is_empty() else PackedVector2Array()
		var polygon: PackedVector2Array = inner[margin]
		if Geometry2D.is_point_in_polygon(point, polygon):
			return true
		# В вершине луч может дважды пересечь одно ребро из-за погрешности float.
		const EPSILON: Vector2 = Vector2(0.03125, 0.0)
		return Geometry2D.is_point_in_polygon(point + EPSILON, polygon) and Geometry2D.is_point_in_polygon(point - EPSILON, polygon)

	func edge_point(point: Vector2) -> Vector2:
		var result: Vector2 = rim[0]
		for i: int in rim.size():
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(point, rim[i - 1], rim[i])
			if point.distance_squared_to(near) < point.distance_squared_to(result):
				result = near
		return result


class Road:
	var start: int
	var finish: int
	var deck_area: District
	var gate: Gate
	var deck: Deck
	var half: float
	var path: PackedVector2Array
	var length: float = 0.0

	func at(t: float) -> Vector2:
		var remaining: float = length * clampf(t, 0.0, 1.0)
		for index: int in range(1, path.size()):
			var size: float = path[index - 1].distance_to(path[index])
			if remaining <= size:
				return path[index - 1].move_toward(path[index], remaining)
			remaining -= size
		return path[-1]

	func tangent(t: float) -> Vector2:
		return at(t - 0.005).direction_to(at(t + 0.005))


var region: Region
var map_seed: int = 0
var leg: int = 0
var places: Array[Plaza] = []
var districts: Array[District] = []
var roads: Array[Road] = []
var features: Array[Vector2] = []
var solids: Array[Vector3] = []
var spawn: Vector2
var started: bool = false
var direct: bool = false
var first: bool = false
var second: bool = false
var final_open: bool = false
var vigil: bool = false
var sealed: bool = false
var bounds: Rect2
var _blocks: Dictionary[Vector2i, Array] = {}
var _graph: AStarGrid2D = AStarGrid2D.new()
var _zones: PackedInt32Array = PackedInt32Array()
var _interior: PackedInt32Array = PackedInt32Array()
var _mask: int = -1


func _init(area: Region = Region.HARBOR) -> void:
	region = area
	match region:
		Region.HARBOR:
			_harbor()
		Region.KILNS:
			_kilns()
		Region.ARCHIVE:
			_archive()
	if region == Region.ARCHIVE:
		features[Site.ARENA] = near_shore(center(Site.ARENA), Vector2.DOWN) - Vector2(0, 90)
	_frame_map()


func _frame_map() -> void:
	spawn = center(Site.LANDING) + Vector2(0, 112)
	bounds = districts[0].bounds
	for district: District in districts:
		bounds = bounds.merge(district.bounds)
	bounds = bounds.grow(65.0)


static func world(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x * SCALE, height, point.y * SCALE)


func center(id: Site) -> Vector2:
	return places[id].center


func _shore(rounds: int, coords: Array[int]) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	var weight: float = 0.14 if region == Region.KILNS else 0.21
	for step: int in rounds:
		var next: PackedVector2Array = PackedVector2Array()
		for i: int in points.size():
			next.append(points[i - 1].lerp(points[i], weight))
			next.append(points[i - 1].lerp(points[i], 1.0 - weight))
		points = next
	districts.append(District.new(points))


func _place(title: String, x: int, y: int, district: int, radius: int, offset: Vector2 = Vector2.ZERO, obstacle: float = 0.0) -> void:
	var point: Vector2 = Vector2(x, y)
	var half: Vector2 = Vector2.ONE * radius
	var spot: Plaza = Plaza.new(title, point, half, radius)
	spot.land = district
	places.append(spot)
	features.append(point + offset)
	if obstacle > 0.0:
		block(point + offset, obstacle)


func block(point: Vector2, radius: float) -> void:
	var disk: Vector3 = Vector3(point.x, point.y, radius)
	solids.append(disk)
	var pad: Vector2 = Vector2.ONE * (radius + 150.0)
	var lo: Vector2i = Vector2i(((point - pad) / GRID).floor())
	var hi: Vector2i = Vector2i(((point + pad) / GRID).floor())
	for x: int in range(lo.x, hi.x + 1):
		for y: int in range(lo.y, hi.y + 1):
			var cell: Vector2i = Vector2i(x, y)
			if not _blocks.has(cell):
				_blocks[cell] = []
			_blocks[cell].append(disk)
	_mask = -1


func _harbor() -> void:
	_shore(1, [
		254, 5031, 105, 4839, 315, 3981, 569, 3981, 569, 3535, 1050, 3544, 1103, 3159,
		2266, 3159, 2258, 3754, 2590, 3824, 2459, 4541, 2056, 4611, 2231, 5049, 3246, 4935,
		3701, 5233, 3684, 5880, 3080, 6151, 2660, 6020, 1873, 5863, 1365, 5968, 315, 5959,
	])
	_shore(1, [
		411, 1908, 219, 1365, 490, 823, 1330, 788, 1339, 1033, 1575, 1033, 1680, 438,
		2345, 604, 2389, 910, 2721, 866, 2704, 341, 3701, 201, 4060, 586, 4051, 1138,
		3701, 1339, 3946, 1654, 3841, 2415, 3553, 2590, 3946, 2756, 3929, 3238, 4716, 3579,
		4743, 4541, 5583, 4620, 6186, 4900, 6169, 5915, 5434, 6108, 4883, 5933, 4121, 5950,
		3946, 5171, 4165, 4944, 3351, 4795, 2949, 4471, 3098, 3789, 2581, 3535, 2748, 3028,
		2371, 2730, 1881, 2756, 1216, 2756, 1234, 2389, 709, 2406, 691, 1986, 1260, 1846,
		1295, 1575, 893, 1523, 831, 1960,
	])
	_shore(2, [
		4314, 333, 5180, 219, 5618, 674, 6169, 551, 6589, 1015, 6431, 1715, 6781, 2013,
		6475, 2354, 6589, 2940, 6186, 3614, 4926, 3588, 5128, 2949, 4489, 2791, 4279, 2126,
		4716, 1566, 4436, 1348,
	])
	_shore(1, [
		7123, 271, 8374, 298, 8584, 1339, 8243, 1811, 8523, 2319, 8558, 2888, 8251, 3185,
		8444, 3701, 8243, 4174, 7053, 4174, 6781, 3631, 7166, 3054, 7411, 2923, 7271, 2433,
		6913, 2284, 6816, 1654, 7114, 1278,
	])
	_shore(3, [
		6423, 5320, 6694, 4646, 7464, 4393, 8356, 4629, 8593, 5355, 8295, 6143, 7446, 6309,
		6633, 6038,
	])
	_place("Таможня", 866, 5478, 0, 412)
	_place("Весовая", 2940, 2196, 1, 527, Vector2(-9, -210), 39.0)
	_place("Северный шпиль", 3386, 814, 1, 472, Vector2(-131, -79), 33.0)
	_place("Южный шпиль", 3859, 4174, 1, 494, Vector2(158, -131), 33.0)
	_place("Маяк отлива", 5836, 1811, 2, 537, Vector2(18, -289), 123.0)
	_place("Рейд Лоцмана", 7464, 5381, 4, 738, Vector2(564, -397))
	_place("Бухта якоря", 5723, 3106, 2, 423, Vector2(114, -114), 58.0)
	_place("Обломки", 796, 1181, 1, 452, Vector2(-114, -114), 31.0)
	_place("Рыбный торг", 858, 4218, 0, 506)
	_place("Сигнальная башня", 1759, 3763, 0, 499, Vector2(-105, -140), 53.0)
	_place("Пакгаузы", 1846, 5189, 0, 409, Vector2(131, 105), 35.0)
	_place("Залив рифов", 3054, 5653, 0, 460, Vector2(-35, -140), 35.0)
	_place("Двор лоцманов", 1680, 2266, 1, 427)
	_place("Верфи", 2083, 1199, 1, 426)
	_place("Рыбацкий мол", 3378, 3176, 1, 454)
	_place("Сухой док", 4830, 928, 2, 443)
	_place("Грозовая коса", 7980, 831, 3, 431)
	_place("Лоцманские врата", 7665, 3640, 3, 473, Vector2(-157, -79), 44.0)
	_place("Богадельня", 7411, 1811, 3, 380, Vector2(-131, -79), 35.0)
	_place("Соляные копи", 4874, 2135, 2, 374, Vector2(123, -114), 35.0)
	_place("Кладбище судов", 4638, 5198, 1, 407, Vector2(-131, 123), 35.0)
	_place("Присяга морю", 5635, 5443, 1, 431, Vector2(0, -157), 53.0)
	_place("Штормовой форт", 8033, 2616, 3, 456)
	_lane(0, 1, Vector2(1663, 3544), Vector2(1663, 2406), 420.0, 0.0, Gate.START, Deck.TIMBER)
	_lane(1, 2, Vector2(3386, 823), Vector2(4918, 823), 420.0, -26.0, Gate.FIRST, Deck.TIMBER)
	_lane(1, 2, Vector2(4253, 4104), Vector2(5723, 3124), 455.0, -35.0, Gate.SECOND, Deck.STONE)
	_lane(2, 3, Vector2(5933, 1803), Vector2(7438, 1803), 420.0, 0.0, Gate.ASCENT, Deck.STONE)
	_lane(3, 4, Vector2(7543, 3579), Vector2(7543, 5145), 464.0, 0.0, Gate.FINAL, Deck.TIMBER)


func _kilns() -> void:
	_shore(1, [
		1216, 5993, 2346, 6001, 2355, 5670, 3264, 5610, 3298, 5831, 4106, 5763, 4437, 5245,
		5491, 5245, 5534, 5704, 6826, 5704, 7183, 6239, 6979, 6707, 6324, 6783, 6146, 6596,
		5840, 6622, 5840, 7081, 3400, 7081, 3358, 6690, 2516, 6698, 2363, 6970, 1207, 6928,
	])
	_shore(1, [
		357, 2533, 1811, 2533, 1811, 3307, 2151, 3307, 2151, 3579, 3145, 3579, 3392, 3409,
		5024, 3409, 5245, 3630, 5440, 3630, 5440, 3196, 7013, 3196, 7013, 2856, 8058, 2856,
		8058, 5534, 7132, 5534, 7132, 4820, 6367, 4820, 6367, 4420, 5789, 4420, 5789, 4905,
		4386, 4905, 4242, 5066, 3545, 5066, 3468, 4939, 2533, 4939, 2533, 5398, 1768, 5398,
		1581, 5772, 1071, 5772, 1071, 5636, 298, 5636, 298, 4276, 672, 4276, 672, 3621,
		357, 3621,
	])
	_shore(1, [
		2576, 2865, 2618, 2304, 3137, 1972, 4930, 1972, 5415, 1615, 6647, 1615, 6647, 2644,
		5551, 2644, 5279, 3230, 3298, 3230,
	])
	_shore(1, [
		357, 1309, 1046, 1309, 1131, 561, 2431, 561, 2431, 1853, 2125, 2253, 680, 2253,
		357, 1887,
	])
	_shore(1, [
		3094, 230, 4905, 230, 5160, 570, 5160, 1343, 4709, 1743, 3196, 1743, 2967, 1428,
		2967, 485,
	])
	_place("Подача угля", 4029, 6639, 0, 412)
	_place("Разливочный двор", 4123, 4454, 1, 527, Vector2(9, -195), 48.0)
	_place("Западный ковш", 1352, 4012, 1, 472, Vector2(-161, -85), 48.0)
	_place("Восточный ковш", 6766, 4208, 1, 494, Vector2(162, -102), 48.0)
	_place("Зелёная линза", 4514, 2797, 2, 537, Vector2(-195, -85), 82.0)
	_place("Литейный зал", 4055, 986, 4, 738, Vector2(0, -599))
	_place("Закалка", 876, 2924, 1, 423, Vector2(-119, 68), 44.0)
	_place("Клеймо мастера", 7582, 3536, 1, 452, Vector2(119, -85), 32.0)
	_place("Угольная линия", 5296, 6486, 0, 506)
	_place("Большие мехи", 4930, 5670, 0, 499, Vector2(111, -68), 56.0)
	_place("Казармы", 2967, 6154, 0, 409, Vector2(-127, 68), 32.0)
	_place("Медный бык", 1794, 6469, 0, 460, Vector2(60, -110), 34.0)
	_place("Цех огранки", 5109, 4497, 1, 427)
	_place("Медные леса", 2856, 4276, 1, 426)
	_place("Кузница", 5993, 3825, 1, 454)
	_place("Коллектор", 5593, 2244, 2, 443)
	_place("Зал отжига", 3222, 2576, 2, 431)
	_place("Литейные врата", 1819, 1377, 3, 473, Vector2(-119, 77), 39.0)
	_place("Мастерская", 1190, 1845, 3, 380, Vector2(119, 77), 36.0)
	_place("Чёрный склад", 876, 5015, 1, 374, Vector2(-110, -85), 34.0)
	_place("Зола", 7642, 5024, 1, 407, Vector2(111, -93), 34.0)
	_place("Сделка с огнём", 6477, 6282, 0, 431, Vector2(-110, -68), 43.0)
	_place("Плавильный круг", 1819, 4854, 1, 456)
	_lane(0, 1, Vector2(4998, 5729), Vector2(4998, 4250), 374.0, 0.0, Gate.START, Deck.GRATE)
	_lane(1, 2, Vector2(4157, 4123), Vector2(4157, 2542), 442.0, 0.0, Gate.EITHER, Deck.GLASS)
	_lane(1, 2, Vector2(1394, 3009), Vector2(3375, 2618), 357.0, 0.0, Gate.BOTH, Deck.GRATE)
	_lane(1, 2, Vector2(6095, 3791), Vector2(6095, 2117), 442.0, 0.0, Gate.BOTH, Deck.GRATE)
	_lane(2, 3, Vector2(3256, 2627), Vector2(1513, 1785), 374.0, 85.0, Gate.ASCENT, Deck.GRATE)
	_lane(3, 4, Vector2(1819, 1182), Vector2(3791, 1182), 425.0, 0.0, Gate.FINAL, Deck.GLASS)


func _archive() -> void:
	_shore(2, [
		2040, 5092, 3664, 4913, 3783, 4259, 4718, 4242, 4769, 3528, 5381, 3137, 5950, 3400,
		6078, 4242, 5185, 4896, 5551, 6205, 4650, 6639, 3885, 6112, 2873, 6418, 2117, 6375,
	])
	_shore(3, [
		264, 1666, 1114, 1581, 1394, 1828, 2100, 1301, 2933, 1785, 2712, 2397, 3281, 2686,
		3043, 3757, 2873, 3808, 2780, 4692, 1726, 4828, 1879, 5704, 1598, 6222, 536, 5942,
		391, 5100, 799, 4684, 1114, 4420, 468, 3817, 595, 3230, 196, 2975,
	])
	_shore(2, [
		2797, 391, 3783, 306, 3944, 570, 4658, 255, 5330, 519, 6129, 119, 6749, 748,
		6477, 1250, 7081, 1666, 6817, 2584, 6171, 2805, 5440, 2380, 5041, 3256, 3987, 3273,
		3706, 2610, 3103, 2491, 3196, 1488, 2703, 1258,
	])
	_shore(2, [
		7310, 1182, 8356, 1122, 8296, 2448, 8084, 3239, 8449, 3859, 8254, 4709, 7455, 4548,
		6817, 4752, 6324, 4522, 6477, 3451, 7370, 3307, 7123, 2576,
	])
	_shore(3, [
		6205, 5151, 7438, 4981, 8109, 5245, 8220, 6078, 7727, 6860, 6605, 6860, 5993, 6494,
		5916, 5559,
	])
	_place("Вестибюль", 4514, 5865, 0, 412)
	_place("Звёздный атлас", 1343, 3698, 1, 527, Vector2(-144, -76), 36.0)
	_place("Небесная сфера", 2023, 2287, 1, 472, Vector2(-110, -85), 98.0)
	_place("Большой каталог", 4667, 884, 2, 494, Vector2(102, -85), 32.0)
	_place("Купель", 6324, 2142, 2, 537, Vector2(102, -76), 52.0)
	_place("Нижняя пристань", 7106, 5933, 4, 738, Vector2.ZERO)
	_place("Балкон", 4437, 2814, 2, 423, Vector2(43, -93), 38.0)
	_place("Запретная полка", 3196, 876, 2, 452, Vector2(-93, -85), 27.0)
	_place("Читальный зал", 3400, 5321, 0, 506)
	_place("Лунная печать", 2474, 5823, 0, 499, Vector2(102, -110), 55.0)
	_place("Приют писцов", 4624, 4701, 0, 409, Vector2(-110, -93), 35.0)
	_place("Забытый двор", 5483, 3842, 0, 460, Vector2(68, -93), 36.0)
	_place("Сад дождя", 1267, 5381, 1, 427)
	_place("Архив снов", 2669, 3162, 1, 426)
	_place("Летописная", 2227, 4199, 1, 454)
	_place("Зал созвездий", 5449, 1819, 2, 443)
	_place("Колоннада", 7735, 2941, 3, 431)
	_place("Зал затмения", 6936, 4106, 3, 473, Vector2(-127, -76), 43.0)
	_place("Гнездо ласточек", 7795, 1777, 3, 380, Vector2(60, -76), 34.0)
	_place("Хранилище звёзд", 6001, 672, 2, 374, Vector2(77, -102), 34.0)
	_place("Мокрые свитки", 757, 2440, 1, 407, Vector2(-42, -93), 34.0)
	_place("Обет тишины", 3647, 1964, 2, 431, Vector2(94, -76), 40.0)
	_place("Меридиан", 7829, 4114, 3, 456)
	_lane(0, 1, Vector2(2431, 5678), Vector2(1207, 5406), 374.0, 0.0, Gate.START, Deck.MIRROR)
	_lane(1, 2, Vector2(2457, 2890), Vector2(4293, 2652), 425.0, 43.0, Gate.FIRST, Deck.MIRROR)
	_lane(1, 2, Vector2(2032, 2006), Vector2(3239, 748), 391.0, 34.0, Gate.SECOND, Deck.MIRROR)
	_lane(2, 3, Vector2(6290, 1989), Vector2(7863, 2134), 374.0, 26.0, Gate.ASCENT, Deck.MIRROR)
	_lane(3, 4, Vector2(7089, 4021), Vector2(7089, 6044), 442.0, 0.0, Gate.FINAL, Deck.MIRROR)


func _lane(a: int, b: int, p: Vector2, q: Vector2, width: float, curve: float, gate: Gate, deck: Deck) -> void:
	var road: Road = Road.new()
	road.start = a
	road.finish = b
	road.half = width
	road.gate = gate
	road.deck = deck
	var offset: Vector2 = p.direction_to(q).orthogonal() * curve
	var count: int = ceili(p.distance_to(q) / 73.0)
	for index: int in count + 1:
		var t: float = float(index) / count
		var point: Vector2 = p.lerp(q, t) + offset * sin(PI * t)
		if index > 0:
			road.length += road.path[-1].distance_to(point)
		road.path.append(point)
	var edge_a: PackedVector2Array = PackedVector2Array()
	var edge_b: PackedVector2Array = PackedVector2Array()
	for i: int in count + 1:
		var side: Vector2 = road.path[maxi(0, i-1)].direction_to(road.path[mini(i+1, count)]).orthogonal() * width
		edge_a.append(road.path[i] + side)
		edge_b.append(road.path[i] - side)
	edge_b.reverse()
	edge_a.append_array(edge_b)
	road.deck_area = District.new(edge_a)
	roads.append(road)


func room_for(location: Vector3, radius: float) -> bool:
	var point: Vector2 = Vector2(location.x, location.z) / SCALE
	if passage(point, radius) or ground(point, radius * 0.58) < 0:
		return false
	if point.distance_to(spawn) < radius + 133.0 or not _free(point, radius):
		return false
	for i: int in features.size():
		if point.distance_to(features[i]) < radius + 130.0 or point.distance_to(places[i].center) < radius + 76.0:
			return false
	return true


func chapter_key() -> String:
	return CHAPTERS[region] if map_seed == 0 else "%s_%d" % [CHAPTERS[region], map_seed]


func campaign_title() -> String:
	return TITLES[region] if leg == 0 else "%s  ·  Карта %d/3" % [TITLES[region], leg]


func on_channel(point: Vector2) -> bool:
	for road: Road in roads:
		if road.gate == Gate.EITHER and road.deck_area.contains(point):
			return true
	return false


func opened(gate: Gate) -> bool:
	match gate:
		Gate.START:
			return started
		Gate.FIRST:
			return first
		Gate.SECOND:
			return second
		Gate.EITHER:
			return direct or (first and second)
		Gate.BOTH:
			return first and second
		Gate.ASCENT:
			return final_open
		Gate.FINAL:
			return vigil and not sealed
		_:
			return true


func active(land: int) -> bool:
	match land:
		1:
			return started
		2:
			return opened(Gate.EITHER) if region == Region.KILNS else first or second
		3:
			return final_open
		4:
			return vigil
		_:
			return true


func unlocked(site: Site) -> bool:
	return active(places[site].land)


func passage(point: Vector2, margin: float = 0.0) -> bool:
	for road: Road in roads:
		if not road.deck_area.bounds.grow(margin).has_point(point):
			continue
		if road.deck_area.contains(point) or road.deck_area.edge_point(point).distance_to(point) < margin:
			return true
	return false


func near_shore(point: Vector2, direction: Vector2) -> Vector2:
	var id: int = ground(point)
	if id < 0:
		return point
	var low: float = 0.0
	var high: float = 128.0
	while high < 12000.0 and districts[id].contains(point + direction * high):
		low = high
		high += 128.0
	for i: int in 10:
		var mid: float = (low + high) * 0.5
		if districts[id].contains(point + direction * mid):
			low = mid
		else:
			high = mid
	return point + direction * low


func ground(point: Vector2, margin: float = 0.0) -> int:
	for i: int in districts.size():
		if districts[i].contains(point, margin):
			return i
	return -1


func _free(point: Vector2, margin: float) -> bool:
	var cell: Vector2i = Vector2i((point / GRID).floor())
	if _blocks.has(cell):
		for disk: Vector3 in _blocks[cell]:
			var limit: float = disk.z + margin
			if point.distance_squared_to(Vector2(disk.x, disk.y)) < limit * limit:
				return false
	return true


func available(point: Vector2, margin: float = BODY) -> bool:
	if not _free(point, margin):
		return false
	if sealed:
		return districts[4].contains(point, margin)
	var land: int = ground(point, margin)
	if land >= 0:
		return active(land)
	for road: Road in roads:
		if opened(road.gate) and road.deck_area.contains(point, margin):
			return true
	return false


func walk(origin: Vector2, target: Vector2, margin: float = BODY) -> Vector2:
	var motion: Vector2 = target - origin
	var steps: int = maxi(1, ceili(motion.length() / 14.0))
	var step: Vector2 = motion / steps
	var pos: Vector2 = origin
	for index: int in steps:
		if available(pos + step, margin):
			pos += step
			continue
		var slid: bool = false
		for turn: float in [0.41, -0.41, 0.79, -0.79, 1.18, -1.18, 1.49, -1.49]:
			var along: Vector2 = pos + step.rotated(turn) * maxf(0.35, cos(turn))
			if available(along, margin):
				pos = along
				slid = true
				break
		if not slid:
			break
	return pos


func clear_path(start: Vector2, end: Vector2, margin: float = BODY) -> bool:
	var steps: int = ceili(start.distance_to(end) / 20.0)
	var columns: int = _graph.region.size.x
	var cached: bool = _mask >= 0 and margin <= PATH_MARGIN
	for index: int in range(1, steps):
		var point: Vector2 = start.lerp(end, float(index) / steps)
		if cached:
			var id: Vector2i = Vector2i((point / CELL).round())
			if _graph.is_in_boundsv(id) and (_interior[id.y * columns + id.x] & _mask) != 0:
				continue
		if not available(point, margin):
			return false
	return true


func _create_grid() -> void:
	var side: Vector2i = Vector2i((BOUNDS.size / CELL).ceil()) + Vector2i.ONE
	_graph.region = Rect2i(Vector2i.ZERO, side)
	_graph.cell_size = Vector2.ONE * CELL
	_graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_graph.update()
	_zones.resize(side.x * side.y)
	_interior.resize(_zones.size())
	_interior.fill(0)
	var clearance: float = PATH_MARGIN + ceilf(CELL * sqrt(0.5))
	for row: int in side.y:
		for col: int in side.x:
			var id: Vector2i = Vector2i(col, row)
			var point: Vector2 = _graph.get_point_position(id)
			var bits: int = 0
			if _free(point, PATH_MARGIN):
				var location: int = ground(point, PATH_MARGIN)
				if location >= 0:
					bits = 1 << location
					if _free(point, clearance) and districts[location].contains(point, clearance):
						_interior[row * side.x + col] = bits
				else:
					for k: int in roads.size():
						if roads[k].deck_area.contains(point, PATH_MARGIN):
							bits |= 1 << (districts.size() + k)
			_zones[row * side.x + col] = bits


func rebuild() -> void:
	if _mask < 0:
		_create_grid()
	var bits: int = 0
	for i: int in districts.size():
		if active(i) and (not sealed or i == 4):
			bits |= 1 << i
	if not sealed:
		for k: int in roads.size():
			if opened(roads[k].gate):
				bits |= 1 << (districts.size() + k)
	if _mask == bits:
		return
	var side: Vector2i = _graph.region.size
	var delta: int = bits ^ _mask
	for y: int in side.y:
		for x: int in side.x:
			var zone: int = _zones[y * side.x + x]
			if _mask < 0 or zone & delta:
				_graph.set_point_solid(Vector2i(x, y), (zone & bits) == 0)
	_mask = bits


func _node(point: Vector2) -> Vector2i:
	var cell: Vector2i = Vector2i((point / CELL).round())
	if _graph.is_in_boundsv(cell) and not _graph.is_point_solid(cell):
		return cell
	var best: Vector2i = Vector2i(-1, -1)
	var distance: float = INF
	for x: int in range(cell.x - 3, cell.x + 4):
		for y: int in range(cell.y - 3, cell.y + 4):
			var id: Vector2i = Vector2i(x, y)
			if not _graph.is_in_boundsv(id) or _graph.is_point_solid(id):
				continue
			var pos: Vector2 = _graph.get_point_position(id)
			var d: float = point.distance_squared_to(pos)
			if d < distance and clear_path(point, pos):
				distance = d
				best = id
	return best


func route(origin: Vector2, target: Vector2, waypoint_radius: float = 0.0) -> PackedVector2Array:
	if _mask < 0:
		rebuild()
	if clear_path(origin, target, BODY + 3.0) and available(target):
		return PackedVector2Array([target])
	var start: Vector2i = _node(origin)
	var finish: Vector2i = _node(target)
	if start.x < 0 or finish.x < 0:
		return PackedVector2Array()
	var points: PackedVector2Array = _graph.get_point_path(start, finish)
	if points.is_empty():
		return points
	if available(target):
		points.append(target)
	var result: PackedVector2Array = PackedVector2Array()
	var last: Vector2 = origin
	var offset: int = 0
	while offset < points.size():
		var index: int = offset
		var upper: int = mini(points.size() - 1, offset + 26)
		while upper > index:
			var probe: int = (index + upper + 1) >> 1
			if clear_path(last, points[probe], BODY + 2.0):
				index = probe
			else:
				upper = probe - 1
		last = points[index]
		if result.is_empty() or result[-1].distance_squared_to(last) > 1.0:
			result.append(last)
			if waypoint_radius > 0.0 and (result.size() == 2 or origin.distance_to(last) >= waypoint_radius):
				break
		offset = index + 1
	return result


func approach(id: Site) -> Vector2:
	var dest: Vector2 = features[id]
	var base: Vector2 = center(id)
	if id in [Site.ARENA, Site.LANDING]:
		return dest
	for disk: Vector3 in solids:
		if Vector2(disk.x, disk.y).is_equal_approx(dest):
			return dest.move_toward(base, disk.z + 53.0)
	return dest
