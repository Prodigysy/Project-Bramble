extends Node3D

const SporeTraps = preload("res://game/spore_traps.gd")
const GroveEncounters = preload("res://game/grove_encounters.gd")
const MUSHROOM: PackedScene = preload("res://art/environment/grove/spore-garden/spore-amber-trap.glb")
const WARNING_SHADER: Shader = preload("res://game/spore_warning.gdshader")
const CLOUD_SHADER: Shader = preload("res://game/spore_cloud.gdshader")

class Emitter extends Node3D:
	var mushroom: Node3D
	var warning: MeshInstance3D
	var cloud: MeshInstance3D
	var warning_material: ShaderMaterial
	var cloud_material: ShaderMaterial

	func _init(radius: float, duration: float, seed_value: float) -> void:
		mushroom = MUSHROOM.instantiate() as Node3D
		add_child(mushroom)

		warning = MeshInstance3D.new()
		var ground: PlaneMesh = PlaneMesh.new()
		ground.size = Vector2.ONE * radius * 2.12
		warning.mesh = ground
		warning.position.y = 0.035
		warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		warning_material = ShaderMaterial.new()
		warning_material.shader = WARNING_SHADER
		warning.material_override = warning_material
		add_child(warning)

		cloud = MeshInstance3D.new()
		var vapor: QuadMesh = QuadMesh.new()
		vapor.size = Vector2(radius * 2.40, radius * 2.04)
		cloud.mesh = vapor
		cloud.position.y = radius * 0.48
		cloud.custom_aabb = AABB(Vector3(-radius, -radius, -radius), Vector3.ONE * radius * 2.0)
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud_material = ShaderMaterial.new()
		cloud_material.shader = CLOUD_SHADER
		cloud_material.render_priority = 1
		cloud_material.set_shader_parameter("duration", duration)
		cloud_material.set_shader_parameter("drift_seed", seed_value)
		cloud.material_override = cloud_material
		add_child(cloud)
		set_state(false)

	func set_state(visible_mushroom: bool, charge: float = -1.0, age: float = -1.0) -> void:
		mushroom.visible = visible_mushroom
		warning.visible = charge >= 0.0
		var fume_hint: float = smoothstep(0.24, 1.0, charge)
		cloud.visible = age >= 0.0 or fume_hint > 0.0
		if warning.visible:
			warning_material.set_shader_parameter("charge", charge)
			var beat: float = sin(charge * TAU * (1.0 + 1.8 * charge))
			var swell: float = charge * 0.29
			mushroom.scale = Vector3(1.0 + swell + beat * 0.07, 1.0 + swell * 1.35 - beat * 0.13, 1.0 + swell + beat * 0.07)
		elif visible_mushroom:
			mushroom.scale = Vector3.ONE
		if cloud.visible:
			cloud_material.set_shader_parameter("fume_hint", fume_hint)
			cloud_material.set_shader_parameter("age", age if age >= 0.0 else charge * 0.11)


var traps: Array[Emitter] = []
var garden_warning: Emitter
var garden_cloud: Emitter
var world_scale: float


func setup(trap_state: SporeTraps, scale_factor: float) -> void:
	world_scale = scale_factor
	for index: int in trap_state.traps.size():
		var emitter: Emitter = Emitter.new(SporeTraps.CLOUD_RADIUS * world_scale, SporeTraps.CLOUD_DURATION, float(index) * 1.31)
		add_child(emitter)
		emitter.position = _ground(trap_state.traps[index].position)
		traps.append(emitter)
	garden_warning = Emitter.new(GroveEncounters.PULSE_RADIUS * world_scale, GroveEncounters.PULSE_CLOUD_DURATION, 2.37)
	garden_cloud = Emitter.new(GroveEncounters.PULSE_RADIUS * world_scale, GroveEncounters.PULSE_CLOUD_DURATION, 3.21)
	add_child(garden_warning)
	add_child(garden_cloud)


func sync(trap_state: SporeTraps, encounters: GroveEncounters, garden_center: Vector2, garden_open: bool) -> void:
	for index: int in traps.size():
		var trap: SporeTraps.Trap = trap_state.traps[index]
		match trap.state:
			SporeTraps.State.IDLE:
				traps[index].set_state(true)
			SporeTraps.State.FUSE:
				traps[index].set_state(true, clampf(1.0 - trap.remaining / SporeTraps.FUSE_DURATION, 0.0, 1.0))
			SporeTraps.State.CLOUD:
				traps[index].set_state(false, -1.0, SporeTraps.CLOUD_DURATION - trap.remaining)
			SporeTraps.State.SPENT:
				traps[index].set_state(false)
	var garden_active: bool = garden_open and encounters.remaining[GroveEncounters.District.GARDEN] > 0
	if garden_active and encounters.pulse_timer <= GroveEncounters.PULSE_WARNING:
		var center: Vector2 = garden_center + GroveEncounters.PULSE_OFFSETS[encounters.pulse_index]
		garden_warning.position = _ground(center)
		garden_warning.set_state(true, clampf(1.0 - encounters.pulse_timer / GroveEncounters.PULSE_WARNING, 0.0, 1.0))
	else:
		garden_warning.set_state(false)
	if garden_open and encounters.cloud_left > 0.0:
		garden_cloud.position = _ground(encounters.cloud_position)
		garden_cloud.set_state(false, -1.0, GroveEncounters.PULSE_CLOUD_DURATION - encounters.cloud_left)
	else:
		garden_cloud.set_state(false)


func _ground(point: Vector2) -> Vector3:
	return Vector3(point.x * world_scale, 0.012, point.y * world_scale)
