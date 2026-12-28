extends Control

const Room = preload("res://game/refuge_room.gd")
const SERIF: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const INK: Color = Color("#11131cee")
const GOLD: Color = Color("#f0c986")
const SEA: Color = Color("#8de6d4")

var room: Room
var hover: Room.Station = Room.Station.NONE
var previous: Room.Station = Room.Station.NONE
var drawing_path: bool = false


func attach(view: Room, parent: Control, picture: TextureRect) -> void:
	room = view
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.mouse_exited.connect(clear)


func clear() -> void:
	hover = Room.Station.NONE
	queue_redraw()


func focus_at(point: Vector2) -> void:
	hover = Room.Station.NONE
	var nearest: float = 26.0 * size.y / 720.0
	for id: Room.Station in Room.SPOTS:
		if not room._station_available(id):
			continue
		var distance: float = point.distance_to(_anchor(id))
		if distance < nearest:
			nearest = distance
			hover = id
	queue_redraw()


func go_to(point: Vector2) -> void:
	focus_at(point)
	var ray: Vector2 = room.marker(hover) if hover != Room.Station.NONE else point / size * room.get_viewport().get_visible_rect().size
	room.request_route(ray)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var moving: bool = room.route_cursor < room.route.size()
	if room.station != previous or moving or drawing_path:
		previous = room.station
		drawing_path = moving
		queue_redraw()


func _project(location: Vector3) -> Vector2:
	return room.camera.unproject_position(location) * size / room.get_viewport().get_visible_rect().size


func _anchor(id: Room.Station) -> Vector2:
	if Room.RESIDENT_STATIONS.has(id):
		var actor: Node3D = room.residents[Room.RESIDENT_STATIONS[id]]
		return _project(actor.position + Vector3.UP * 0.94)
	return room.marker(id) * size / room.get_viewport().get_visible_rect().size


func _draw() -> void:
	if not is_instance_valid(room) or not room.is_node_ready():
		return
	if room.route_cursor < room.route.size():
		var marker: Vector2 = _project(room.player.position)
		for index: int in range(room.route_cursor, room.route.size()):
			var destination: Vector2 = _project(room.world.point(room.route[index], 0.06))
			if destination.distance_squared_to(marker) > 85.0 or index == room.route.size() - 1:
				marker = destination
				draw_circle(marker, 2.8, INK, true, -1.0, true)
				draw_circle(marker, 1.65, SEA, true, -1.0, true)
		draw_arc(marker, 8.0, 0.0, TAU, 28, SEA, 1.6, true)
	var id: Room.Station = hover if hover != Room.Station.NONE else room.station
	if id == Room.Station.NONE or not room._station_available(id):
		return
	var text: String = room.caption(id)
	var pos: Vector2 = _anchor(id)
	var width: float = SERIF.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 29.0
	var center: Vector2 = Vector2(clampf(pos.x, width * 0.5 + 6.0, size.x - width * 0.5 - 6.0), maxf(34.0, pos.y - 46.0))
	var bounds: Rect2 = Rect2(center - Vector2(width * 0.5, 14), Vector2(width, 28))
	draw_rect(bounds, INK)
	draw_rect(bounds, Color(GOLD, 0.64), false, 1.0)
	draw_string(SERIF, bounds.position + Vector2(0, 19), text, HORIZONTAL_ALIGNMENT_CENTER, width, 17, GOLD)
	var pin: Vector2 = center + Vector2.DOWN * 19.0
	draw_colored_polygon(PackedVector2Array([pin + Vector2.UP * 5, pin + Vector2.RIGHT * 4, pin + Vector2.DOWN * 5, pin + Vector2.LEFT * 4]), SEA)
