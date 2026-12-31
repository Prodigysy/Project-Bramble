extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Crown = preload("res://game/cradle_crown.gd")
const Map = preload("res://game/cradle_map.gd")
const Form = preload("res://game/cradle_mesh.gd")
const Relics = preload("res://game/cradle_relics.gd")
const World = preload("res://game/cradle_world.gd")
const INK: Color = Color("#241423e5")
const SCARLET: Color = Color("#ff6742")
const SOUR: Color = Color("#c1f75d")
const PALE: Color = Color("#ffe695")


class Bloom:
	var at: Vector2
	var radius: float
	var power: float
	var source: String
	var delay: float
	var age: float = 0.0
	var toxic: bool
	var next_tick: float = 0.0
	var spikes: MeshInstance3D


var zones: Array[Bloom] = []
var crown: Crown
var stage: World
var spikes_mesh: ArrayMesh


func _init(area: World) -> void:
	stage = area
	var form: Form = Form.new()
	for i: int in 18:
		var dir: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var base: Vector3 = dir * (0.17 + i * 0.042)
		var tip: Vector3 = dir + Vector3.UP * (0.34 + 0.38 * sin(i * 0.73) + 0.31)
		form.tube([base,base + Vector3.UP * 0.24,tip], [0.115,0.077,0.003], Relics.TWIG, 6)
		form.rod((base + Vector3.UP * 0.24).lerp(tip,0.43),tip,0.054,0.001,Relics.AMBER,5)
	spikes_mesh = form.build(area.finish)


func bloom(point: Vector2, width: float, warning: float, power: float, name: String, toxic: bool = false) -> void:
	var zone: Bloom = Bloom.new()
	zone.at = point
	zone.radius = width
	zone.power = power
	zone.source = name
	zone.delay = warning
	zone.toxic = toxic
	zones.append(zone)


func advance(game: Combat, delta: float) -> void:
	if crown != null and crown.advance(game, delta):
		crown = null
	for i: int in range(zones.size() - 1, -1, -1):
		var zone: Bloom = zones[i]
		var before: float = zone.age
		zone.age += delta
		if zone.age < zone.delay:
			continue
		var elapsed: float = zone.age - zone.delay
		if elapsed > (4.4 if zone.toxic else 0.48):
			if zone.spikes != null:
				zone.spikes.queue_free()
			zones.remove_at(i)
			continue
		var first: bool = before < zone.delay
		if first and not zone.toxic:
			zone.spikes = MeshInstance3D.new()
			zone.spikes.mesh = spikes_mesh
			stage.add_child(zone.spikes)
			zone.spikes.position = Map.world(zone.at, -0.02)
		if zone.spikes != null:
			var size: float = zone.radius * Map.SCALE
			var height: float = 1.0 - smoothstep(0.11, 0.48, elapsed)
			zone.spikes.scale = Vector3(size, maxf(0.01, height * 1.46), size)
		if (first or (zone.toxic and elapsed >= zone.next_tick)) and game.player.distance_to(zone.at) <= zone.radius:
			game._hurt(zone.power, zone.source)
			zone.next_tick = elapsed + 0.92


func clear() -> void:
	crown = null
	for zone: Bloom in zones:
		if zone.spikes != null:
			zone.spikes.queue_free()
	zones.clear()


func draw(canvas: Node2D, project: Callable) -> void:
	if crown != null:
		crown.draw(canvas, project)
	for zone: Bloom in zones:
		var progress: float = zone.age / zone.delay
		var tint: Color = SOUR if zone.toxic else SCARLET
		var centre: Vector2 = project.call(zone.at)
		if progress < 1.0:
			circle(canvas, project, zone.at, zone.radius, tint, 0.093 + 0.13 * progress)
			circle(canvas, project, zone.at, zone.radius * maxf(0.012, progress), PALE, 0.047, 1.3)
			for i: int in 4:
				var point: Vector2 = project.call(zone.at + Vector2.from_angle(PI * 0.5 * i) * zone.radius)
				var axis: Vector2 = centre.direction_to(point)
				var wing: Vector2 = axis.orthogonal() * 5.0
				canvas.draw_colored_polygon([point - wing, point - axis * 10.0, point + wing], PALE)
		elif zone.toxic:
			circle(canvas, project, zone.at, zone.radius, SOUR, 0.27)
			for i: int in 14:
				var pos: Vector2 = zone.at + Vector2.from_angle(i * 2.4 + zone.age * 0.31) * (0.12 + i * 0.051) * zone.radius
				var spot: Vector2 = project.call(pos)
				var age: float = fmod(zone.age + i * 0.46, 1.0)
				canvas.draw_circle(spot + Vector2.UP * age * 32.0, 2.0 + age * 2.3, Color(SOUR, 0.61 * (1.0 - age)), true, -1.0, true)
		else:
			var part: float = clampf((zone.age - zone.delay) / 0.48, 0.0, 1.0)
			circle(canvas, project, zone.at, zone.radius * (1.0 + 0.07 * part), Color(PALE,1.0-part), 0.13 * (1.0 - part))


static func circle(canvas: Node2D, project: Callable, at: Vector2, radius: float, tint: Color, fill: float, width: float = 2.1) -> void:
	var path: PackedVector2Array = PackedVector2Array()
	for i: int in 48:
		path.append(project.call(at + Vector2.from_angle(TAU * i / 48.0) * radius))
	if fill > 0.0:
		canvas.draw_colored_polygon(path, Color(tint, fill))
	path.append(path[0])
	if width > 1.4:
		canvas.draw_polyline(path, Color(INK, 0.83 * tint.a), width + 2.4, true)
	canvas.draw_polyline(path, tint, width, true)


static func lane(canvas: Node2D, project: Callable, start: Vector2, end: Vector2, half: float, ratio: float) -> void:
	if start.distance_squared_to(end) < 1.0:
		return
	var edge: Vector2 = start.direction_to(end).orthogonal() * half
	var points: PackedVector2Array = []
	for v: Vector2 in [start + edge, end + edge, end - edge, start - edge]:
		points.append(project.call(v))
	canvas.draw_colored_polygon(points, Color(SCARLET, 0.11 + 0.23 * ratio))
	for signum: int in [-1, 1]:
		var a: Vector2 = project.call(start + edge * signum)
		var b: Vector2 = project.call(end + edge * signum)
		canvas.draw_line(a, b, INK, 4.0, true)
		canvas.draw_line(a, b, SCARLET, 2.1, true)
		canvas.draw_line(a, a.lerp(b, ratio), PALE, 2.0, true)
	var length: float = start.distance_to(end)
	var count: int = maxi(1, floori(length / 56.0))
	for i: int in count:
		var at: Vector2 = start.lerp(end, (i + 0.32 + ratio * 0.47) / count)
		var tip: Vector2 = at + start.direction_to(end) * 10.0
		canvas.draw_polyline([project.call(at - edge * 0.33), project.call(tip), project.call(at + edge * 0.33)], PALE, 1.8, true)
