extends Node3D

const Lights = preload("res://game/refuge_lights.gd")
const World = preload("res://game/refuge_world.gd")
const Furnishings = preload("res://game/refuge_furnishings.gd")
const RefugeDancers = preload("res://game/refuge_dancers.gd")
const Heroes = preload("res://game/heroes.gd")
const GarrukVisual = preload("res://game/garruk_3d_visual.gd")
const HeroVisual = preload("res://game/quaternius_hero_visual.gd")
const RefugeAvatar = preload("res://game/refuge_avatar.gd")
const Resident = preload("res://game/refuge_resident.gd")
const WitnessVisual = preload("res://game/witness_visual.gd")
const RefugeProgress = preload("res://game/refuge_progress.gd")
const CELL: float = 0.48
const PLAYER_RADIUS: float = 0.31
const SPEED: float = 4.65
const LYNX_SPOT: Vector2 = Vector2(13.71, 15.87)
const SPOTS: Dictionary[int, Vector2] = {
	Station.MAP: Vector2(5.18, 16.23),
	Station.DOOR: Vector2(3.20, 19.25),
	Station.BENCH: Vector2(4.0, 6.61),
	Station.ALTAR: Vector2(15.15, 7.72),
	Station.DANCERS: Vector2(24.68, 11.62),
	Station.RECORDS: Vector2(26.82, 13.28),
	Station.DANCER_WINDOW: Vector2(27.27, 4.52),
	Station.DANCER_BENCH: Vector2(27.52, 9.28),
	Station.VESPER: Vector2(7.23, 14.56),
	Station.GARRUK: Vector2(18.86, 6.69),
	Station.MIRA: Vector2(5.96, 6.21),
	Station.LON: Vector2(12.64, 15.18),
	Station.SWORDSMAN: Vector2(10.21, 10.86),
	Station.ASSASSIN: Vector2(3.82, 8.44),
}
const CAPTIONS: Dictionary[int, String] = {
	Station.MAP: "Карта выхода",
	Station.DOOR: "Выйти в Рощу",
	Station.BENCH: "Верстак Миры",
	Station.ALTAR: "Алтарь Корней",
	Station.DANCERS: "Танцовщицы",
	Station.RECORDS: "Граммофон",
}
const RESIDENT_STATIONS: Dictionary[int, Heroes.Kind] = {
	Station.VESPER: Heroes.Kind.VESPER, Station.GARRUK: Heroes.Kind.GARRUK, Station.MIRA: Heroes.Kind.MIRA,
	Station.LON: Heroes.Kind.LON, Station.SWORDSMAN: Heroes.Kind.SWORDSMAN, Station.ASSASSIN: Heroes.Kind.ASSASSIN,
}
const RESIDENTS: Dictionary[Heroes.Kind, Vector2] = {
	Heroes.Kind.VESPER: Vector2(7.16, 15.43), Heroes.Kind.GARRUK: Vector2(18.74, 5.88), Heroes.Kind.MIRA: Vector2(5.91, 5.24),
	Heroes.Kind.LON: Vector2(12.64, 16.08), Heroes.Kind.SWORDSMAN: Vector2(9.46, 10.27), Heroes.Kind.ASSASSIN: Vector2(2.94, 8.44),
}
const TASK_FACING: Dictionary[Heroes.Kind, Vector2] = {
	Heroes.Kind.VESPER: Vector2(-0.74, 0.62), Heroes.Kind.GARRUK: Vector2(0.95, -0.32), Heroes.Kind.MIRA: Vector2(-0.96, 0.15),
	Heroes.Kind.LON: Vector2(0.82, -0.37), Heroes.Kind.SWORDSMAN: Vector2(0.67, 0.83), Heroes.Kind.ASSASSIN: Vector2(-0.89, -0.46),
}

enum Station { NONE, MAP, DOOR, BENCH, ALTAR, DANCERS, RECORDS, DANCER_WINDOW, DANCER_BENCH, VESPER, GARRUK, MIRA, LON, SWORDSMAN, ASSASSIN }

var world: World = World.new()
var lights: Lights = Lights.new()
var furnishings: Furnishings = Furnishings.new()
var dancers: RefugeDancers = RefugeDancers.new()
var camera: Camera3D = Camera3D.new()
var player: CharacterBody3D = CharacterBody3D.new()
var avatar: Node3D = Node3D.new()
var garruk: GarrukVisual
var female: HeroVisual
var witness: WitnessVisual
var lynx: WitnessVisual
var lynx_body: StaticBody3D
var hero: Heroes.Kind = Heroes.Kind.MIRA
var first_visit: bool = true
var stage_view: float = 0.0
var stage_shift: float = 0.0
var stage_reply: float = 0.0
var stage_focus: bool = false
var footlights: OmniLight3D = OmniLight3D.new()
var stage_rim: OmniLight3D = OmniLight3D.new()
var playing_lesson: bool = false
var navigation: AStarGrid2D = AStarGrid2D.new()
var route: PackedVector2Array = PackedVector2Array()
var route_cursor: int = 0
var station: Station = Station.NONE
var atlas_open: bool = false
var residents: Dictionary[Heroes.Kind, Resident] = {}
var resident_bodies: Dictionary[Heroes.Kind, StaticBody3D] = {}


func _ready() -> void:
	world.name = "WingAboveTheCanal"
	add_child(world)
	furnishings.build(world)
	world.batch_static_primitives()
	add_child(lights)
	lights.build(world)
	_build_pathfind()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 20.25
	camera.position = Vector3(15.15, 37.2, 55.65)
	add_child(camera)
	camera.look_at(Vector3(15.15, 0.0, 9.75))
	camera.make_current()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.position = World.SPAWN
	player.name = "RefugeGuest"
	add_child(player)
	preload("res://game/wayfarer_sigil.gd").attach(player, true)
	var capsule: CollisionShape3D = CollisionShape3D.new()
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = PLAYER_RADIUS
	body.height = 1.42
	capsule.position.y = 0.70
	capsule.shape = body
	player.add_child(capsule)
	player.add_child(avatar)
	dancers.position = world.point(World.DANCE, 0.013)
	add_child(dancers)
	footlights.position = dancers.position + Vector3(-0.67, 2.44, 1.64)
	footlights.omni_range = 4.7
	footlights.light_color = Color("#ffcf99")
	footlights.light_energy = 0.0
	footlights.hide()
	add_child(footlights)
	stage_rim.position = dancers.position + Vector3(1.13, 2.11, -1.22)
	stage_rim.omni_range = 3.62
	stage_rim.light_color = Color("#b2ccff")
	stage_rim.light_specular = 0.64
	stage_rim.hide()
	add_child(stage_rim)


func visit(as_hero: Heroes.Kind, found: bool, traced: bool, arriving: bool, available: Array[Heroes.Kind] = RefugeProgress.STARTING_ROSTER) -> void:
	stage_focus = false
	playing_lesson = false
	stage_view = 0.0
	stage_shift = 0.0
	stage_reply = 0.0
	_frame_stage()
	if first_visit or hero != as_hero:
		_make_hero(as_hero)
		hero = as_hero
		first_visit = false
		arriving = true
	if arriving:
		player.position = World.SPAWN
		avatar.rotation.y = RefugeAvatar.facing(Vector2.UP)
	_sync_residents(available)
	furnishings.set_evidence(found, traced)
	if dancers.dancer_index == -1:
		dancers.select_dancer.call_deferred(0)
	reset_route()
	_update_station()


func return_to_map() -> void:
	var cell: Vector2i = _near_cell(SPOTS[Station.MAP])
	if cell.x < 0:
		return
	var spot: Vector2 = navigation.get_point_position(cell)
	player.position = Vector3(spot.x, World.SPAWN.y, spot.y)
	player.velocity = Vector3.ZERO
	avatar.rotation.y = RefugeAvatar.facing(Vector2.DOWN)
	reset_route()
	_update_station()


func _make_hero(kind: Heroes.Kind) -> void:
	for node: Node in avatar.get_children():
		avatar.remove_child(node)
		node.queue_free()
	var model: Node3D = RefugeAvatar.create(avatar, kind)
	garruk = model as GarrukVisual
	female = model as HeroVisual
	witness = model as WitnessVisual


func _resident_body(parent: Node3D, radius: float, height: float) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var collider: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collider.shape = shape
	collider.position.y = height * 0.5
	body.add_child(collider)
	parent.add_child(body)
	return body


func _sync_residents(available: Array[Heroes.Kind]) -> void:
	var guest_height: float = Resident.eye_level(avatar)
	if available.has(Heroes.Kind.LON) and lynx == null:
		lynx = WitnessVisual.new()
		add_child(lynx)
		lynx.setup(Heroes.Kind.LON, true, true)
		lynx.position = world.point(LYNX_SPOT)
		lynx.rotation.y = RefugeAvatar.facing(Vector2(-0.87, 0.22))
		lynx_body = _resident_body(lynx, 0.35, 0.62)
	if lynx != null:
		lynx.visible = available.has(Heroes.Kind.LON)
		lynx_body.collision_layer = 1 if lynx.visible else 0
		lynx.process_mode = Node.PROCESS_MODE_INHERIT if lynx.visible else Node.PROCESS_MODE_DISABLED
	for kind: Heroes.Kind in RESIDENTS:
		if available.has(kind) and kind != hero and not residents.has(kind):
			var person: Resident = Resident.new()
			person.position = world.point(RESIDENTS[kind])
			add_child(person)
			person.setup(kind, TASK_FACING[kind])
			residents[kind] = person
			resident_bodies[kind] = _resident_body(person, 0.32, 1.35)
		if residents.has(kind):
			var attending: bool = available.has(kind) and kind != hero
			residents[kind].guest_height = guest_height
			residents[kind].visible = attending
			resident_bodies[kind].collision_layer = 1 if attending else 0
			residents[kind].process_mode = Node.PROCESS_MODE_INHERIT if attending else Node.PROCESS_MODE_DISABLED
	_build_pathfind()


func _frame_stage() -> void:
	var focus: float = smoothstep(0.0, 1.0, stage_view)
	footlights.visible = focus > 0.0
	footlights.light_energy = focus * 1.16
	stage_rim.visible = focus > 0.0
	stage_rim.light_energy = focus * 1.32
	var offset: float = smoothstep(0.0, 1.0, stage_shift)
	var home: Vector3 = Vector3(15.15, 0.0, 9.75)
	var subject: Vector3 = dancers.position + Vector3(-0.90 * offset, 0.72 + 0.20 * offset, 0.0)
	var portrait: float = smoothstep(0.0, 1.0, stage_reply) * offset
	subject += Vector3(0.31, 0.22, 0.0) * portrait
	var target: Vector3 = home.lerp(subject, focus)
	var eye: Vector3 = Vector3(15.15, 37.2, 55.65) - home
	var front: Vector3 = Vector3(-0.94, 3.62, 9.35).lerp(Vector3(-0.64, 3.76, 5.55), offset)
	front = front.lerp(Vector3(-0.16, 2.36, 3.34), portrait)
	var radius: float = exp(lerpf(log(eye.length()), log(front.length()), focus))
	camera.position = target + eye.normalized().slerp(front.normalized(), focus) * radius
	camera.look_at(target)


func _process(delta: float) -> void:
	var goal: float = 1.0 if stage_focus else 0.0
	var move: float = 1.0 if stage_focus and not playing_lesson else 0.0
	dancers.focus_stage = stage_focus
	dancers.lesson = playing_lesson
	dancers.visitor = camera.global_position if stage_focus else player.global_position + Vector3.UP * 1.36
	var reply: float = 0.0
	if stage_focus and not playing_lesson and dancers.poses.has(dancers.dancer_index):
		reply = smoothstep(0.0, 1.48, dancers.poses[dancers.dancer_index].talking)
	if stage_view != goal or stage_shift != move or stage_reply != reply:
		stage_reply = move_toward(stage_reply, reply, delta * (1.24 if move > 0.0 else 2.8))
		stage_view = move_toward(stage_view, goal, delta * (1.32 if stage_focus else 2.2))
		stage_shift = move_toward(stage_shift, move, delta * 2.8)
		_frame_stage()
	for kind: Heroes.Kind in residents:
		var actor: Resident = residents[kind]
		if actor.visible:
			actor.follow_guest(player.position, delta)


func caption(id: Station) -> String:
	if id == Station.MAP and atlas_open:
		return "Карта биомов"
	if RESIDENT_STATIONS.has(id):
		return Heroes.profile(RESIDENT_STATIONS[id]).name
	var dancer: int = dancer_at(id)
	if dancer >= 0 and id != Station.DANCERS:
		return RefugeDancers.TITLES[dancer]
	return CAPTIONS.get(id, "")


func dancer_at(id: Station) -> int:
	if id == Station.DANCERS:
		return dancers.dancer_index
	var slot: int = id - Station.DANCER_WINDOW
	return dancers.resting[slot] if slot >= 0 and slot < dancers.resting.size() else -1


func _station_available(id: int) -> bool:
	if RESIDENT_STATIONS.has(id):
		var kind: Heroes.Kind = RESIDENT_STATIONS[id]
		return residents.has(kind) and residents[kind].visible
	if id in [Station.DANCER_WINDOW, Station.DANCER_BENCH]:
		return dancer_at(id as Station) >= 0
	return true


func step(heading: Vector2, delta: float) -> void:
	var before: Vector3 = player.position
	var speed: float = SPEED
	if not heading.is_zero_approx():
		var right: Vector3 = camera.global_basis.x
		var rear: Vector3 = camera.global_basis.z
		var walk: Vector3 = Vector3(right.x, 0.0, right.z).normalized() * heading.x + Vector3(rear.x, 0.0, rear.z).normalized() * heading.y
		heading = Vector2(walk.x, walk.z)
		reset_route()
	elif route_cursor < route.size():
		var here: Vector2 = Vector2(before.x, before.z)
		while route_cursor < route.size() and here.distance_squared_to(route[route_cursor]) < 0.0081:
			route_cursor += 1
		if route_cursor < route.size():
			var next_point: Vector2 = route[route_cursor]
			heading = here.direction_to(next_point)
			speed = minf(SPEED, here.distance_to(next_point) / delta)
	player.velocity = Vector3(heading.x, 0.0, heading.y) * speed
	player.move_and_slide()
	if not world.on_floor(Vector2(player.position.x, player.position.z), 0.025):
		player.position = before
	var moving: bool = player.position.distance_squared_to(before) > 0.00002
	if moving:
		var movement: Vector3 = player.position - before
		avatar.rotation.y = rotate_toward(avatar.rotation.y, RefugeAvatar.facing(Vector2(movement.x, movement.z)), delta * 14.0)
	if female != null and female.animator != null:
		female.sync_pose(moving, false, false, false)
	if garruk != null:
		garruk.sync_pose(moving, false, false, false)
	if witness != null:
		witness.sync_room(moving)
	furnishings.update_door(player.position, delta)
	_update_station()


func _update_station() -> void:
	var closest: float = 2.0 * 2.0
	var now: Station = Station.NONE
	var here: Vector2 = Vector2(player.position.x, player.position.z)
	for id: int in SPOTS:
		if not _station_available(id):
			continue
		var at: Vector2 = SPOTS[id]
		if here.distance_squared_to(at) <= closest:
			closest = here.distance_squared_to(at)
			now = id as Station
	station = now


func marker(id: Station) -> Vector2:
	var at: Vector2 = SPOTS[id]
	return camera.unproject_position(world.point(at, 0.65))


func request_route(screen_point: Vector2) -> void:
	var origin: Vector3 = camera.project_ray_origin(screen_point)
	var ray: Vector3 = camera.project_ray_normal(screen_point)
	var ground: Vector3 = origin - ray * (origin.y / ray.y)
	var target: Vector2 = Vector2(ground.x, ground.z)
	var marker_radius: float = get_viewport().get_visible_rect().size.y * (23.0 / 720.0)
	for id: int in SPOTS:
		if not _station_available(id):
			continue
		if marker(id as Station).distance_squared_to(screen_point) <= marker_radius * marker_radius:
			target = SPOTS[id]
			break
	var from: Vector2i = _near_cell(Vector2(player.position.x, player.position.z))
	var to: Vector2i = _near_cell(target)
	if from.x < 0 or to.x < 0:
		return
	route = navigation.get_point_path(from, to)
	route_cursor = 0


func reset_route() -> void:
	if not route.is_empty():
		route.clear()
	route_cursor = 0


func _build_pathfind() -> void:
	navigation.region = Rect2i(0, 0, 64, 49)
	navigation.cell_size = Vector2.ONE * CELL
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for z: int in navigation.region.size.y:
		for x: int in navigation.region.size.x:
			var id: Vector2i = Vector2i(x, z)
			var here: Vector2 = navigation.get_point_position(id)
			var blocked: bool = not world.on_floor(here)
			if lynx != null and lynx.visible and LYNX_SPOT.distance_squared_to(here) < 0.77 * 0.77:
				blocked = true
			for area: Rect2 in world.walk_obstacles:
				if area.grow(PLAYER_RADIUS + 0.11).has_point(here):
					blocked = true
					break
			for kind: Heroes.Kind in residents:
				if residents[kind].visible and RESIDENTS[kind].distance_squared_to(here) < 0.74 * 0.74:
					blocked = true
					break
			navigation.set_point_solid(id, blocked)


func _near_cell(at: Vector2) -> Vector2i:
	var center: Vector2i = Vector2i((at / CELL).round())
	var best: Vector2i = Vector2i(-1, -1)
	var nearest: float = 1.78
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			var option: Vector2i = center + Vector2i(x, y)
			if not navigation.region.has_point(option) or navigation.is_point_solid(option):
				continue
			var distance: float = at.distance_squared_to(navigation.get_point_position(option))
			if distance < nearest:
				nearest = distance
				best = option
	return best
