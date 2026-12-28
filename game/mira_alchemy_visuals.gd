extends Node3D

const Combat = preload("res://game/bramble.gd")
const SkillStage = preload("res://game/skill_stage.gd")
const WORLD_SCALE: float = preload("res://game/bramble_3d_world.gd").WORLD_SCALE
const ACID_SHADER: Shader = preload("res://game/mira_acid.gdshader")
var bottles: Array[MeshInstance3D] = []
var elixir: ArrayMesh
var surface: PlaneMesh = PlaneMesh.new()
var puddles: Array[MeshInstance3D] = []
var ground: SkillStage


func _ready() -> void:
	surface.subdivide_width = 12
	surface.subdivide_depth = 12
	var source: ArrayMesh = preload("res://art/heroes/mira/elixir.res")
	elixir = ArrayMesh.new()
	for i: int in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(i)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for j: int in colors.size():
			var c: Color = colors[j]
			var glass: float = smoothstep(0.03, 0.21, c.g - maxf(c.r, c.b))
			var liquid: Color = Color(c.g * 0.65 + c.r * 0.29, c.g * 0.84, c.b * 0.51, c.a)
			colors[j] = c.lerp(liquid, glass)
		arrays[Mesh.ARRAY_COLOR] = colors
		elixir.add_surface_from_arrays(source.surface_get_primitive_type(i), arrays)
		elixir.surface_set_material(i, source.surface_get_material(i))


func sync(pools: Array[Combat.AcidPool], flasks: Array[Combat.Flask]) -> void:
	while bottles.size() < flasks.size():
		var bottle: MeshInstance3D = MeshInstance3D.new()
		bottle.mesh = elixir
		bottle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bottle)
		bottles.append(bottle)
	for i: int in bottles.size():
		var bottle: MeshInstance3D = bottles[i]
		bottle.visible = i < flasks.size()
		if bottle.visible:
			var flask: Combat.Flask = flasks[i]
			var progress: float = flask.age / flask.duration
			var axis: Vector2 = flask.target - flask.origin
			var spin: Basis = Basis.from_euler(Vector3(progress * TAU + 0.42, atan2(axis.x, axis.y), 0.24)).scaled(Vector3.ONE * 0.34)
			var pose: Transform3D = Transform3D(spin, _flask_point(flask, progress))
			if flask.release_pose != Transform3D.IDENTITY and progress < 0.30:
				pose.basis = flask.release_pose.interpolate_with(pose, smoothstep(0.0, 0.30, progress)).basis
			bottle.transform = pose
	while puddles.size() < pools.size():
		var puddle: MeshInstance3D = MeshInstance3D.new()
		puddle.mesh = surface
		puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = ACID_SHADER
		material.set_shader_parameter(&"platforms", ground.platforms)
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
		ground.apply_floor(material)
		material.set_shader_parameter("age", pool.age)
		material.set_shader_parameter("remaining", pool.remaining)
		material.set_shader_parameter("half_span", half_length / pool.radius)
		material.set_shader_parameter("seed_value", fposmod(pool.pos.dot(Vector2(0.019, 0.037)), 71.0))


func draw_flasks(canvas: Node2D, camera: Camera3D, flasks: Array[Combat.Flask]) -> void:
	for flask: Combat.Flask in flasks:
		var progress: float = flask.age / flask.duration
		var point: Vector2 = camera.unproject_position(_flask_point(flask, progress))
		var last: Vector2 = point
		for index: int in range(1, 7):
			var tail_progress: float = maxf(0.0, progress - float(index) * 0.048)
			var tail: Vector2 = camera.unproject_position(_flask_point(flask, tail_progress))
			var fade: float = 1.0 - float(index) / 7.0
			canvas.draw_line(last, tail, Color(0.13, 0.13, 0.07, fade * 0.51), 5.0 * fade, true)
			canvas.draw_line(last, tail, Color(0.76, 0.73, 0.42, fade * 0.73), 1.75 * fade, true)
			if index % 2 == 0:
				var bead: Vector2 = tail + Vector2(sin(progress * 7.0 + index) * 3.0, index * index * 0.52)
				canvas.draw_circle(bead, 0.78 + fade * 1.2, Color(0.72, 0.71, 0.35, fade), true, -1.0, true)
			last = tail
			if tail_progress <= 0.0:
				break


func _flask_point(flask: Combat.Flask, progress: float) -> Vector3:
	var arc_height: float = lerpf(0.55, 1.20, flask.origin.distance_to(flask.target) / Combat.MIRA_FLASK_RANGE)
	if flask.release_pose != Transform3D.IDENTITY:
		var landing: Vector3 = ground.surface_point(flask.target, 0.08)
		return flask.release_pose.origin.lerp(landing, progress) + Vector3.UP * sin(progress * PI) * arc_height
	var hand: Vector2 = flask.origin.direction_to(flask.target).orthogonal() * 12.0
	var point: Vector2 = (flask.origin + hand).lerp(flask.target, progress)
	var height: float = lerpf(1.06, 0.08, progress) + sin(progress * PI) * arc_height
	return ground.surface_point(point, height)


func _world_point(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x * WORLD_SCALE, height, point.y * WORLD_SCALE)
