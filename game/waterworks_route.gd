extends Node3D

signal healing_requested(amount: float)
signal cargo_dropped(at: Vector3)
signal hive_flushed
signal ward_found
signal shoal_lost
signal crossings_changed

enum Route { UNDECIDED, UPPER, LOWER }
enum Action { TRAINING, UPPER, LOWER, CARGO, FRUIT, BELL_HINT, BELL_LOW, BELL_HIGH, BELL_MID, EEL_FIRST, EEL_SECOND, EEL_THIRD, HIVE, FERRY_FIRST, FERRY_SECOND, EXIT }

const CELL_SCALE: float = 2.0
const FittedModel = preload("res://game/fitted_model.gd")
const FERRY_MODEL: PackedScene = preload("res://art/environment/waterworks/ferry-deck.glb")
const BLADE_MODEL: PackedScene = preload("res://art/environment/waterworks/sluice-blade.glb")
const ROOTS: PackedScene = preload("res://art/environment/grove/roots/roots-fork.glb")
const EEL_SHADER: Shader = preload("res://game/waterworks_eel.gdshader")
const WaterworksWater = preload("res://game/waterworks_water.gd")
const TRAINING_FLOW_DURATION: float = 0.85
const TRAINING_FLOW_LENGTH: float = 3.8
const INTERACT_RANGE: float = 1.65
const BELL_ORDER: Array[Action] = [Action.BELL_LOW, Action.BELL_HIGH, Action.BELL_MID]

class Station:
	var action: Action
	var caption: String
	var point: Vector3
	var marker: MeshInstance3D

	func _init(kind: Action, label: String, at: Vector3, visual: MeshInstance3D) -> void:
		action = kind
		caption = label
		point = at
		marker = visual

var training_open: bool = false
var chosen_route: Route = Route.UNDECIDED
var bell_progress: int = 0
var bells_complete: bool = false
var eel_progress: int = 0
var eel_survivors: int = 7
var shoal_arrived: bool = false
var ward: bool = false
var ferry_hooks: int = 0
var warden_down: bool = false
var completed: bool = false
var resin: bool = false
var fruit_taken: bool = false
var hive_cooldown: float = 0.0
var hive_cleared: bool = false
var pump_secure: bool = false
var stations: Array[Station] = []
var training_gate: StaticBody3D
var upper_gate: StaticBody3D
var lower_gate: StaticBody3D
var ferry_west: StaticBody3D
var ferry_east: StaticBody3D
var descent_gate: StaticBody3D
var closed_gates: Dictionary[StaticBody3D, Array] = {}
var eel_roots: Array[Node3D] = []
var eels: Node3D = Node3D.new()
var ferry_deck: Node3D
var cargo: Node3D
var fruit_cluster: Node3D
var bell_visuals: Dictionary[Action, Node3D] = {}
var bell_swings: Dictionary[Action, Tween] = {}
var flow: MeshInstance3D
var flow_left: float = 0.0
var bell_tones: Dictionary[Action, AudioStreamWAV] = {}
var bell_player: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	training_gate = _gate([Rect2(5.95, 15, 0.28, 12)], true)
	upper_gate = _gate([Rect2(5.92, 16.8, 5.18, 0.23), Rect2(10.88, 16.8, 0.23, 5.2)])
	lower_gate = _gate([Rect2(2, 22.02, 9.10, 0.24)])
	ferry_west = _gate([Rect2(46.08, 20, 0.30, 4)])
	ferry_east = _gate([Rect2(48.65, 20, 0.30, 4)])
	descent_gate = _gate([Rect2(53, 9.65, 6, 0.32)], false, true)
	ferry_deck = Node3D.new()
	ferry_deck.position = Vector3(95.0, 0.0, 44.0)
	add_child(ferry_deck)
	FittedModel.add(ferry_deck, FERRY_MODEL, Vector3(0, -0.29, 0), Vector3(9.75, 1.06, 7.72))
	ferry_deck.rotation.y = 0.11
	cargo = Node3D.new()
	cargo.position = Vector3(43.6, 2.4, 27.1)
	add_child(cargo)
	_build_cargo_basket()
	flow = WaterworksWater.flood(self, 0.48, TRAINING_FLOW_LENGTH, true)
	add_child(bell_player)
	bell_player.volume_db = -13.0
	bell_tones[Action.BELL_LOW] = _bell_tone(205.0)
	bell_tones[Action.BELL_HIGH] = _bell_tone(358.0)
	bell_tones[Action.BELL_MID] = _bell_tone(273.0)
	_station(Action.TRAINING, "Поднять учебный затвор", Vector2(5.28, 21.3))
	_station(Action.UPPER, "Поднять настил к грузовым дворам", Vector2(8.7, 18.4))
	_station(Action.LOWER, "Осушить нижний путь", Vector2(8.7, 21.25))
	_station(Action.CARGO, "Сбросить груз и забрать Смолу", Vector2(21.3, 13.65))
	_station(Action.FRUIT, "Собрать лечебные плоды", Vector2(24.6, 32.0))
	_station(Action.BELL_HINT, "Послушать сигнал мерщиков", Vector2(21.3, 6.85))
	_station(Action.BELL_HIGH, "Ударить в высокий колокол", Vector2(16.6, 6.0))
	_station(Action.BELL_LOW, "Ударить в низкий колокол", Vector2(20.85, 6.0))
	_station(Action.BELL_MID, "Ударить в средний колокол", Vector2(25.1, 6.0))
	_station(Action.EEL_FIRST, "Расчистить первый плёс", Vector2(33.1, 28.5))
	_station(Action.EEL_SECOND, "Расчистить второй плёс", Vector2(37.25, 28.5))
	_station(Action.EEL_THIRD, "Расчистить последний плёс", Vector2(41.3, 28.5))
	_station(Action.HIVE, "Пустить воду в соты", Vector2(41.2, 10.1))
	_station(Action.FERRY_FIRST, "Освободить первую скобу", Vector2(44.6, 21.4))
	_station(Action.FERRY_SECOND, "Освободить вторую скобу", Vector2(48.06, 21.4))
	_station(Action.EXIT, "Забрать реактив Миры", Vector2(56, 8.15))
	add_child(eels)
	eels.position = Vector3(65, -0.31, 62)
	for index: int in 3:
		var roots: Node3D = Node3D.new()
		roots.position = Vector3(69.7 + index * 8.0, -0.43, 64.0)
		add_child(roots)
		for section: int in [-1, 0, 1]:
			var segment: Node3D = FittedModel.add(roots, ROOTS, Vector3(section * 0.10, 0.0, section * 3.65), Vector3(4.05, 0.95, 1.05))
			segment.rotation.y = PI * (0.48 if section % 2 == 0 else -0.48)
		eel_roots.append(roots)
	var eel_mesh: ArrayMesh = _make_eel()
	for index: int in 7:
		var eel: MeshInstance3D = MeshInstance3D.new()
		eel.mesh = eel_mesh
		eel.position = Vector3(float(index % 3) * 0.64, float(index % 2) * -0.07, float(index) * 0.41)
		eel.rotation.y = PI * 0.5 + float(index % 3 - 1) * 0.17
		eel.scale = Vector3.ONE * (0.83 + float(index % 4) * 0.11)
		eel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eels.add_child(eel)


func advance(delta: float) -> void:
	hive_cooldown = maxf(0.0, hive_cooldown - delta)
	flow_left = maxf(0.0, flow_left - delta)
	flow.visible = flow_left > 0.0
	if flow.visible:
		var elapsed: float = TRAINING_FLOW_DURATION - flow_left
		var front: float = lerpf(31.9, 53.9, elapsed / TRAINING_FLOW_DURATION)
		WaterworksWater.surge(flow, 12.1, front, TRAINING_FLOW_LENGTH, TRAINING_FLOW_LENGTH, elapsed)
	eels.position.x = move_toward(eels.position.x, 65.0 + eel_progress * 7.8, delta * 9.0)
	if eel_progress == 3 and not shoal_arrived and eels.position.x >= 88.39:
		shoal_arrived = true
		if eel_survivors > 0:
			ward = true
			ward_found.emit()
	for station: Station in stations:
		station.marker.visible = _available(station.action)


func nearby(player: Vector3) -> Station:
	var closest: Station
	var distance: float = INTERACT_RANGE * INTERACT_RANGE
	for station: Station in stations:
		var squared: float = station.point.distance_squared_to(player)
		if squared < distance and _available(station.action):
			closest = station
			distance = squared
	return closest


func interact(station: Station) -> String:
	var action: Action = station.action
	if not _available(action):
		return ""
	match action:
		Action.TRAINING:
			training_open = true
			_open_gate(training_gate)
			flow_left = TRAINING_FLOW_DURATION
			return "Поток смыл корни. Выбери, куда пустить воду на развилке."
		Action.UPPER, Action.LOWER:
			chosen_route = Route.UPPER if action == Action.UPPER else Route.LOWER
			_open_gate(upper_gate if chosen_route == Route.UPPER else lower_gate)
			return "Настил к грузовым дворам поднят." if chosen_route == Route.UPPER else "Вода ушла. Пойма открыта."
		Action.CARGO:
			resin = true
			create_tween().tween_property(cargo, "position:y", 0.40, 0.30)
			cargo_dropped.emit(Vector3(cargo.position.x, 0, cargo.position.z))
			return "Груз сброшен. Смола усиливает атаку до конца прохода."
		Action.FRUIT:
			fruit_taken = true
			if fruit_cluster != null:
				fruit_cluster.hide()
			healing_requested.emit(45.0)
			return "Лечебные плоды восстанавливают здоровье."
		Action.BELL_HINT:
			var chime: Tween = create_tween()
			for note: Action in BELL_ORDER:
				chime.tween_callback(_ring_bell.bind(note))
				chime.tween_interval(0.52)
			return "Сигнал смены — низкий, высокий, средний."
		Action.BELL_LOW, Action.BELL_HIGH, Action.BELL_MID:
			_ring_bell(action)
			if action != BELL_ORDER[bell_progress]:
				bell_progress = 0
				return "Сигнал сбился. Последовательность можно посмотреть у стойки."
			bell_progress += 1
			if bell_progress == BELL_ORDER.size():
				bells_complete = true
				return "Сигнал смены принят. Дозор покинул двор насосной."
			return "Сигнал мерщиков · %d из %d" % [bell_progress, BELL_ORDER.size()]
		Action.EEL_FIRST, Action.EEL_SECOND, Action.EEL_THIRD:
			eel_roots[eel_progress].hide()
			eel_progress += 1
			if eel_progress == 3:
				return "Последняя перемычка открыта. Проводи угрей до тайника."
			return "Угри прошли через брешь."
		Action.HIVE:
			hive_cooldown = 5.2
			hive_flushed.emit()
			return "Вода пробила соты. Матриарх открыт для атаки."
		Action.FERRY_FIRST:
			ferry_hooks = 1
			_open_gate(ferry_west)
			create_tween().tween_property(ferry_deck, "rotation:y", -0.11, 0.30)
			return "Паром подтянулся к ближнему берегу."
		Action.FERRY_SECOND:
			ferry_hooks = 2
			_open_gate(ferry_east)
			create_tween().tween_property(ferry_deck, "rotation:y", 0.0, 0.30)
			return "Паром лёг поперёк канала. Арена открыта."
		Action.EXIT:
			completed = true
			return "Реактив Миры найден. Проход в Колыбель открыт."
	return ""


func open_descent() -> void:
	warden_down = true
	_open_gate(descent_gate)


func shoal_target() -> Vector3:
	if eel_progress == 0 or shoal_arrived or eel_survivors <= 0:
		return Vector3.INF
	return Vector3(eels.position.x + 0.55, 0.0, eels.position.z + 1.15)


func damage_shoal() -> void:
	if shoal_arrived or eel_survivors <= 0:
		return
	var previous: int = eel_survivors
	eel_survivors = maxi(0, eel_survivors - 2)
	for index: int in range(eel_survivors, previous):
		var eel: Node3D = eels.get_child(index) as Node3D
		eel.hide()
	if eel_survivors == 0:
		shoal_lost.emit()


func objective() -> String:
	if not training_open:
		return "Открой учебный затвор."
	if chosen_route == Route.UNDECIDED:
		return "На развилке выбери грузовые дворы или сухую пойму."
	if not pump_secure:
		return "Доберись до двора насосной и разберись с дозором."
	if ferry_hooks == 0:
		return "Доберись до двора насосной и освободи паром."
	if ferry_hooks == 1:
		return "Перейди на паром и освободи вторую скобу."
	if not warden_down:
		return "Победи Смотрителя шлюзов."
	return "Водоводы пройдены." if completed else "Забери реактив Миры за затвором."


func waypoint() -> Vector2:
	if not training_open:
		return Vector2(5.28, 21.3)
	if chosen_route == Route.UNDECIDED:
		return Vector2(8.7, 20.0)
	if not pump_secure:
		return Vector2(39.2, 20.0)
	if ferry_hooks == 0:
		return Vector2(44.6, 21.4)
	if ferry_hooks == 1:
		return Vector2(48.06, 21.4)
	if not warden_down:
		return Vector2(56.0, 20.0)
	return Vector2(-1.0, -1.0) if completed else Vector2(56.0, 8.15)


func map_barriers() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for areas: Array in closed_gates.values():
		result.append_array(areas)
	return result


func _available(action: Action) -> bool:
	match action:
		Action.TRAINING:
			return not training_open
		Action.UPPER, Action.LOWER:
			return training_open and chosen_route == Route.UNDECIDED
		Action.CARGO:
			return not resin
		Action.FRUIT:
			return not fruit_taken
		Action.BELL_HINT, Action.BELL_LOW, Action.BELL_HIGH, Action.BELL_MID:
			return not bells_complete
		Action.EEL_FIRST, Action.EEL_SECOND, Action.EEL_THIRD:
			return action == Action.EEL_FIRST + eel_progress and eel_progress < 3 and eel_survivors > 0
		Action.HIVE:
			return not hive_cleared and hive_cooldown <= 0.0
		Action.FERRY_FIRST:
			return chosen_route != Route.UNDECIDED and pump_secure and ferry_hooks == 0
		Action.FERRY_SECOND:
			return ferry_hooks == 1
		Action.EXIT:
			return warden_down and not completed
	return false


func _station(action: Action, caption: String, cell: Vector2) -> void:
	var point: Vector3 = Vector3(cell.x * CELL_SCALE, 0.0, cell.y * CELL_SCALE)
	var marker: MeshInstance3D = _block(self, point + Vector3.UP * 0.15, Vector3(0.30, 0.30, 0.30), Color("#e5be78"))
	var material: StandardMaterial3D = marker.material_override as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.rotation.y = PI / 4.0
	marker.visible = _available(action)
	stations.append(Station.new(action, caption, point, marker))


func _gate(rects: Array[Rect2], timber: bool = false, main_gate: bool = false) -> StaticBody3D:
	var gate: StaticBody3D = StaticBody3D.new()
	add_child(gate)
	closed_gates[gate] = rects
	for rect: Rect2 in rects:
		var center: Vector2 = rect.get_center() * CELL_SCALE
		var at: Vector3 = Vector3(center.x, 0.68, center.y)
		var size: Vector3 = Vector3(rect.size.x * CELL_SCALE, 1.36, rect.size.y * CELL_SCALE)
		if main_gate:
			_descent_panels(gate, at, size)
		else:
			_gate_panels(gate, at, size, timber)
		var collider: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		collider.position = at
		gate.add_child(collider)
	return gate


func _gate_panels(gate: StaticBody3D, at: Vector3, size: Vector3, timber: bool) -> void:
	var along_x: bool = size.x > size.z
	var axis: Vector3 = Vector3.RIGHT if along_x else Vector3.BACK
	var span: float = size.x if along_x else size.z
	var count: int = maxi(1, ceili(span / 2.3))
	var width: float = span / count
	var base: Color = Color("#514333") if timber else Color("#35443d")
	var trim: Color = Color("#7d6347")
	for index: int in count:
		var offset: float = ((float(index) + 0.5) * width) - span * 0.5
		var panel_center: Vector3 = at + axis * offset
		if index == floori(count * 0.5) and not timber:
			var leaf: Node3D = FittedModel.add(gate, BLADE_MODEL, panel_center - Vector3.UP * 0.61, Vector3(width, 1.55, maxf(0.32, minf(size.x, size.z))))
			leaf.rotation.y = 0.0 if along_x else PI * 0.5
			continue
		var tone: Color = base.lightened(float(index % 3) * 0.026)
		var planks: Vector3 = Vector3(width - 0.065, 1.25, size.z * 0.76) if along_x else Vector3(size.x * 0.76, 1.25, width - 0.065)
		_block(gate, panel_center, planks, tone)
		_block(gate, panel_center + Vector3.UP * 0.52, Vector3(planks.x * 1.025, 0.15, planks.z * 1.16), trim.darkened(0.20))
		_block(gate, panel_center - Vector3.UP * 0.42, Vector3(planks.x * 1.025, 0.14, planks.z * 1.12), Color("#494b45"))
		var brace: Vector3 = Vector3(0.14, 1.42, size.z) if along_x else Vector3(size.x, 1.42, 0.14)
		_block(gate, panel_center - axis * (width * 0.43), brace, trim.darkened(0.22))
		if timber and index % 2 == 0:
			var roots: Node3D = FittedModel.add(gate, ROOTS, panel_center - Vector3.UP * 0.68, Vector3(width + 0.46, 1.64, 0.83))
			roots.rotation.y = 0.0 if along_x else PI * 0.5


func _descent_panels(gate: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var width: float = size.x / 3.0
	for index: int in [-1, 0, 1]:
		var center: Vector3 = Vector3(at.x + index * width, 0.03, at.z)
		FittedModel.add(gate, BLADE_MODEL, center, Vector3(width - 0.07, 2.86, 0.54))
		for side: int in [-1, 1]:
			var rib: Vector3 = center + Vector3(side * (width * 0.5 - 0.16), 1.50, 0.29)
			_block(gate, rib, Vector3(0.13, 2.78, 0.11), Color("#815d39"))
			for y: float in [0.31, 0.86, 1.41, 1.96, 2.52]:
				_block(gate, Vector3(rib.x, y, rib.z + 0.07), Vector3(0.11, 0.105, 0.058), Color("#b18454")).rotation.z = PI / 4.0
	_block(gate, Vector3(at.x, 2.86, at.z), Vector3(size.x + 0.09, 0.23, 0.65), Color("#604a35"))


func _make_eel() -> ArrayMesh:
	var mesh: SurfaceTool = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = EEL_SHADER
	mesh.set_material(skin)
	for ring: int in 11:
		for side: int in 8:
			var a: Vector2i = Vector2i(side, ring)
			var b: Vector2i = a + Vector2i.RIGHT
			var c: Vector2i = a + Vector2i.ONE
			var d: Vector2i = a + Vector2i.DOWN
			for point: Vector2i in [a, b, d, b, c, d]:
				var uv: Vector2 = Vector2(point) / Vector2(8.0, 11.0)
				var angle: float = uv.x * TAU
				var radius: float = lerpf(0.009, 0.082, sin(uv.y * PI * 0.84)) * (1.0 - smoothstep(0.88, 1.0, uv.y) * 0.79)
				mesh.set_uv(uv)
				mesh.set_normal(Vector3(cos(angle), sin(angle), 0.0))
				mesh.add_vertex(Vector3(cos(angle) * radius, sin(angle) * radius * 0.72, uv.y * 1.07 - 0.61))
	return mesh.commit()


func _build_cargo_basket() -> void:
	var iron: Color = Color("#715a42")
	for index: int in 10:
		var angle: float = float(index) * TAU / 10.0
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var stave: MeshInstance3D = _block(cargo, side * 0.37 - Vector3.UP * 0.14, Vector3(0.11, 0.52, 0.22), Color("#695038"))
		stave.rotation.y = -angle
		_block(cargo, side * 0.405 + Vector3.UP * 0.105, Vector3(0.14, 0.11, 0.28), iron).rotation.y = -angle
	_block(cargo, Vector3(0.0, -0.35, 0.0), Vector3(0.64, 0.10, 0.64), Color("#4b3b2c"))
	for index: int in 6:
		var angle: float = float(index) * TAU / 6.0
		var resin: BoxMesh = BoxMesh.new()
		resin.size = Vector3(0.19, 0.23 + float(index % 3) * 0.085, 0.17)
		var gem: MeshInstance3D = MeshInstance3D.new()
		gem.mesh = resin
		var amber: StandardMaterial3D = StandardMaterial3D.new()
		amber.albedo_color = Color("#b96c2d").lerp(Color("#eaa54b"), float(index % 3) * 0.32)
		amber.emission_enabled = true
		amber.emission = Color("#bd6c30")
		amber.emission_energy_multiplier = 0.20
		gem.material_override = amber
		gem.position = Vector3(cos(angle) * 0.19, 0.03, sin(angle) * 0.19)
		gem.rotation = Vector3(0.47 * cos(angle), angle, 0.52 * sin(angle))
		cargo.add_child(gem)
	for side: float in [-1.0, 1.0]:
		var hanger: MeshInstance3D = _block(cargo, Vector3(side * 0.18, 0.26, 0.0), Vector3(0.034, 0.41, 0.042), iron)
		hanger.rotation.z = side * 0.79


func _open_gate(gate: StaticBody3D) -> void:
	gate.collision_layer = 0
	closed_gates.erase(gate)
	crossings_changed.emit()
	var tween: Tween = create_tween()
	tween.tween_property(gate, "position:y", -1.42, 0.40)
	tween.tween_callback(gate.hide)


func _ring_bell(note: Action) -> void:
	bell_player.stream = bell_tones[note]
	bell_player.play()
	if not bell_visuals.has(note):
		return
	var pending: Tween = bell_swings.get(note)
	if pending != null and pending.is_running():
		pending.kill()
	var bell: Node3D = bell_visuals[note]
	var swing: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	bell_swings[note] = swing
	swing.tween_property(bell, "rotation:z", 0.20, 0.12).set_ease(Tween.EASE_OUT)
	swing.tween_property(bell, "rotation:z", -0.15, 0.21).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(bell, "rotation:z", 0.07, 0.25).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(bell, "rotation:z", 0.0, 0.29).set_ease(Tween.EASE_OUT)


func _bell_tone(frequency: float) -> AudioStreamWAV:
	var rate: int = 22050
	var frames: int = roundi(rate * 0.47)
	var samples: PackedByteArray = PackedByteArray()
	samples.resize(frames * 2)
	for index: int in frames:
		var time: float = float(index) / rate
		var blend: float = sin(TAU * frequency * time) * 0.58
		blend += sin(TAU * frequency * 2.71 * time) * 0.24
		blend += sin(TAU * frequency * 4.13 * time) * 0.13
		var envelope: float = minf(1.0, time * 220.0) * exp(-time * 9.0) * (1.0 - smoothstep(0.40, 0.47, time))
		samples.encode_s16(index * 2, roundi(blend * envelope * 29000.0))
	var tone: AudioStreamWAV = AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = rate
	tone.data = samples
	return tone


func _block(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	var item: MeshInstance3D = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	item.position = at
	parent.add_child(item)
	return item
