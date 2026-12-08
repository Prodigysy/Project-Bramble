extends Node3D

const Combat = preload("res://game/bramble.gd")
const WORLD_SCALE: float = preload("res://game/bramble_3d_world.gd").WORLD_SCALE
const ACID_SHADER: Shader = preload("res://game/mira_acid.gdshader")
var glass: PackedVector2Array = [
	Vector2(-10, -3), Vector2(-4, -3), Vector2(0, -6), Vector2(8, -6),
	Vector2(11, -3), Vector2(11, 3), Vector2(8, 6), Vector2(0, 6),
	Vector2(-4, 3), Vector2(-10, 3),
]
var liquid: PackedVector2Array = [
	Vector2(-1, 1), Vector2(3, -1), Vector2(9, -1), Vector2(9, 3), Vector2(7, 4), Vector2(1, 4),
]

var surface: PlaneMesh = PlaneMesh.new()
var puddles: Array[MeshInstance3D] = []


func sync(pools: Array[Combat.AcidPool]) -> void:
	while puddles.size() < pools.size():
		var puddle: MeshInstance3D = MeshInstance3D.new()
		puddle.mesh = surface
		puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = ACID_SHADER
		puddle.material_override = material
		add_child(puddle)
		puddles.append(puddle)
	for index: int in puddles.size():
		var puddle: MeshInstance3D = puddles[index]
		puddle.visible = index < pools.size()
		if not puddle.visible:
			continue
		var pool: Combat.AcidPool = pools[index]
		var axis: Vector2 = pool.end - pool.pos
		var center: Vector2 = (pool.pos + pool.end) * 0.5
		var half_length: float = axis.length() * 0.5
		puddle.position = _world_point(center, 0.081)
		puddle.rotation.y = atan2(axis.x, axis.y)
		var half_width: float = pool.radius * 1.12
		puddle.scale = Vector3(half_width * WORLD_SCALE, 1.0, (half_width + half_length) * WORLD_SCALE)
		var material: ShaderMaterial = puddle.material_override as ShaderMaterial
		material.set_shader_parameter("age", pool.age)
		material.set_shader_parameter("remaining", pool.remaining)
		material.set_shader_parameter("half_span", half_length / pool.radius)
		material.set_shader_parameter("seed_value", fposmod(pool.pos.dot(Vector2(0.019, 0.037)), 71.0))


func draw_flasks(canvas: Node2D, camera: Camera3D, flasks: Array[Combat.Flask]) -> void:
	for flask: Combat.Flask in flasks:
		var progress: float = flask.age / flask.duration
		var arc_height: float = lerpf(0.55, 1.20, flask.origin.distance_to(flask.target) / Combat.MIRA_FLASK_RANGE)
		var point: Vector2 = _flask_point(camera, flask, progress, arc_height)
		var last: Vector2 = point
		for index: int in range(1, 7):
			var tail_progress: float = maxf(0.0, progress - float(index) * 0.048)
			var tail: Vector2 = _flask_point(camera, flask, tail_progress, arc_height)
			var fade: float = 1.0 - float(index) / 7.0
			canvas.draw_line(last, tail, Color(0.09, 0.43, 0.32, fade * 0.34), 5.0 * fade, true)
			canvas.draw_line(last, tail, Color(0.58, 0.93, 0.74, fade * 0.75), 2.0 * fade, true)
			last = tail
			if tail_progress <= 0.0:
				break
		var direction: Vector2 = camera.unproject_position(_world_point(flask.target, 0.0)) - point
		var angle: float = direction.angle() + 0.4 + progress * TAU
		canvas.draw_set_transform(point, angle, Vector2.ONE)
		canvas.draw_colored_polygon(glass, Color("#12352f"))
		canvas.draw_colored_polygon(liquid, Color("#62d9aa"))
		var outline: PackedVector2Array = glass.duplicate()
		outline.append(glass[0])
		canvas.draw_polyline(outline, Color("#9fe4cf"), 1.25, true)
		canvas.draw_rect(Rect2(-12.0, -2.7, 4.5, 5.4), Color("#b28756"))
		canvas.draw_line(Vector2(1, -3), Vector2(7, -3), Color("#e0ffed"), 1.0, true)
		canvas.draw_set_transform(Vector2.ZERO)


func _flask_point(camera: Camera3D, flask: Combat.Flask, progress: float, arc_height: float) -> Vector2:
	var hand: Vector2 = flask.origin.direction_to(flask.target).orthogonal() * 12.0
	var point: Vector2 = (flask.origin + hand).lerp(flask.target, progress)
	var height: float = lerpf(1.06, 0.08, progress) + sin(progress * PI) * arc_height
	return camera.unproject_position(_world_point(point, height))


func _world_point(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x * WORLD_SCALE, height, point.y * WORLD_SCALE)
