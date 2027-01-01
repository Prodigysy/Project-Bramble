extends Node3D

const ImpactPivot = preload("res://game/impact_pivot.gd")

signal damage_requested(amount: float, flood: bool)
signal defeated

enum State { DORMANT, REST, MOVE, WARNING, FLOOD, RECOVERY, SWEEP_WARNING, SWEEP, DEFEATED }

const SWEEP_SHADER: Shader = preload("res://game/waterworks_sweep.gdshader")
const FittedModel = preload("res://game/fitted_model.gd")
const WaterworksWater = preload("res://game/waterworks_water.gd")
const WARDEN_MODEL: PackedScene = preload("res://art/enemies/waterworks/warden.glb")
const HAND_BLADE: PackedScene = preload("res://art/enemies/waterworks/warden-hand-blade.glb")
const IDLE_CLIP: StringName = &"Idle_InPlace"
const FLOOD_CLIP: StringName = &"FloodLever_Planted"
const SWEEP_CLIP: StringName = &"BladeSweep_Planted"
const FLOOD_CONTACT: float = 0.79
const SWEEP_CONTACT: float = 0.86
const SWEEP_FOLLOW_THROUGH: float = 1.24
const REST_TIME: float = 0.50
const HEALTH: float = 300.0
const LANE_X: Array[float] = [103.35, 111.95, 120.55]
const HEAD_Z: float = 23.1
const END_Z: float = 59.0
const WAVE_HALF_WIDTH: float = 2.2
const WAVE_LENGTH: float = 3.6
const WARNING_TIME: float = 1.09
const FLOOD_TIME: float = 0.94
const REACH: float = 3.75
const SWEEP_HALF_WIDTH: float = REACH * 0.675
const SWEEP_WARNING_TIME: float = 0.72
const SWEEP_TIME: float = 0.24
const JET_LENGTH: float = 15.0
const JET_HALF_WIDTH: float = 1.45
const JET_WARNING: float = 0.83
const VENT_RADIUS: float = 2.08
const VENT_WARNING: float = 0.86
const VENT_BURST: float = 0.42
const JET_TIME: float = 0.48

var recoil: ImpactPivot = ImpactPivot.new()
var hp: float = HEALTH
var max_hp: float = HEALTH
var state: State = State.DORMANT
var remaining: float = 0.0
var lane: int = 1
var releases: int = 0
var cycles: int = 0
var hit_this_attack: bool = false
var wave_head: float = HEAD_Z
var jet: bool = false
var sweep_facing: Vector3 = Vector3.BACK
var used_levers: Array[bool] = [false, false]
var body: StaticBody3D = StaticBody3D.new()
var presentation: Node3D = Node3D.new()
var blade: Node3D = Node3D.new()
var figure: Node3D
var animator: AnimationPlayer
var idle_length: float
var flood_length: float
var sweep_length: float
var bellows: MeshInstance3D
var bellows_plates: Array[MeshInstance3D] = []
var pressure: StandardMaterial3D = StandardMaterial3D.new()
var furnace: OmniLight3D = OmniLight3D.new()
var warning: MeshInstance3D
var wave: MeshInstance3D
var sweep: MeshInstance3D
var warning_water: ShaderMaterial
var sweep_material: ShaderMaterial = ShaderMaterial.new()
var vent: MeshInstance3D = MeshInstance3D.new()
var vent_material: ShaderMaterial = ShaderMaterial.new()
var vent_left: float = 0.0
var animation_clock: float = 0.0


func _ready() -> void:
	position = Vector3(LANE_X[1], 0.0, HEAD_Z - 1.1)
	var iron: Color = Color("#263638")
	var copper: Color = Color("#af7846")
	add_child(body)
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(1.65, 2.8, 1.05)
	collision.shape = shape
	collision.position.y = 1.4
	body.add_child(collision)
	body.add_child(presentation)
	presentation.add_child(recoil)
	figure = FittedModel.add(recoil, WARDEN_MODEL, Vector3.ZERO, Vector3(2.84, 3.04, 1.70), true)
	_bind_figure()
	bellows = _block(presentation, Vector3(0.0, 1.80, -0.83), Vector3(0.68, 0.70, 0.19), copper)
	pressure.albedo_color = Color("#cf893e")
	pressure.emission_enabled = true
	pressure.emission = Color("#ffc276")
	bellows.material_override = pressure
	furnace.position = Vector3(0.55, 3.15, 1.48)
	furnace.light_specular = 0.56
	furnace.omni_range = 4.65
	furnace.omni_attenuation = 1.46
	furnace.light_color = Color("#a6e6e2")
	furnace.light_energy = 1.9
	body.add_child(furnace)
	for x: float in [-0.30, 0.30]:
		var plate: MeshInstance3D = _block(presentation, Vector3(x, 1.80, -0.92), Vector3(0.55, 0.77, 0.17), iron)
		bellows_plates.append(plate)
		for y: float in [-0.28, 0.0, 0.28]:
			_block(plate, Vector3(0.0, y, -0.08), Vector3(0.56, 0.055, 0.08), copper)
		_block(plate, Vector3(0.0, 0.385, 0.0), Vector3(0.54, 0.025, 0.18), copper)
		_block(presentation, Vector3(x, 1.25, -0.46), Vector3(0.42, 0.19, 0.21), copper)
	warning = WaterworksWater.flood(self, WAVE_HALF_WIDTH, END_Z - HEAD_Z, false)
	warning.top_level = true
	warning_water = warning.material_override as ShaderMaterial
	wave = WaterworksWater.flood(self, WAVE_HALF_WIDTH, WAVE_LENGTH, true)
	wave.top_level = true
	var sweep_plane: PlaneMesh = PlaneMesh.new()
	sweep_plane.size = Vector2(SWEEP_HALF_WIDTH * 2.0, REACH)
	sweep = MeshInstance3D.new()
	sweep.mesh = sweep_plane
	sweep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sweep_material.shader = SWEEP_SHADER
	sweep_material.set_shader_parameter("footprint", sweep_plane.size)
	sweep.material_override = sweep_material
	add_child(sweep)
	var disk: PlaneMesh = PlaneMesh.new()
	disk.size = Vector2.ONE * VENT_RADIUS * 2.24
	disk.subdivide_width = 28
	disk.subdivide_depth = 28
	vent.mesh = disk
	vent_material.shader = preload("res://game/waterworks_vent.gdshader")
	vent_material.render_priority = 3
	vent.material_override = vent_material
	vent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vent.extra_cull_margin = 1.8
	vent.top_level = true
	vent.hide()
	add_child(vent)
	_sync_visuals(0.0)


func start() -> void:
	if state == State.DORMANT:
		_set_state(State.REST, 0.75)


func advance(delta: float, player: Vector3) -> void:
	if state in [State.DORMANT, State.DEFEATED]:
		return
	if vent_left > 0.0:
		_advance_vent(delta, player)
	remaining = maxf(0.0, remaining - delta)
	match state:
		State.REST:
			if remaining <= 0.0:
				cycles += 1
				var offset: Vector3 = player - position
				var dry: bool = true
				for x: float in LANE_X:
					if absf(x - player.x) <= WAVE_HALF_WIDTH:
						dry = false
				jet = (dry or player.z < HEAD_Z) and offset.length() > REACH and offset.length() <= JET_LENGTH
				if cycles % 2 == 0 and (jet or offset.length() <= REACH):
					sweep_facing = offset.normalized() if offset.length_squared() > 0.01 else Vector3.BACK
					var length: float = JET_LENGTH if jet else REACH
					var width: float = JET_HALF_WIDTH if jet else SWEEP_HALF_WIDTH
					sweep.scale = Vector3(width / SWEEP_HALF_WIDTH, 1.0, length / REACH)
					sweep_material.set_shader_parameter("footprint", Vector2(width * 2.0, length))
					sweep_material.set_shader_parameter("jet", jet)
					_set_state(State.SWEEP_WARNING, JET_WARNING if jet else SWEEP_WARNING_TIME)
				else:
					releases = 2 if hp <= max_hp * 0.70 else 1
					_move_to_lane(clampi(roundi((player.x - LANE_X[0]) / (LANE_X[1] - LANE_X[0])), 0, 2))
		State.MOVE:
			position.x = move_toward(position.x, LANE_X[lane], delta * 14.0)
			if is_equal_approx(position.x, LANE_X[lane]):
				_set_state(State.WARNING, WARNING_TIME)
		State.WARNING:
			if remaining <= 0.0:
				if absf(player.x - LANE_X[lane]) > WAVE_HALF_WIDTH or player.z < HEAD_Z or player.z > END_Z:
					_prime_vent(player)
				wave_head = HEAD_Z
				_set_state(State.FLOOD, FLOOD_TIME)
		State.FLOOD:
			var previous_head: float = wave_head
			wave_head = lerpf(HEAD_Z, END_Z, 1.0 - remaining / FLOOD_TIME)
			if not hit_this_attack and absf(player.x - LANE_X[lane]) <= WAVE_HALF_WIDTH and player.z >= maxf(HEAD_Z, previous_head - WAVE_LENGTH) and player.z <= wave_head:
				hit_this_attack = true
				damage_requested.emit(24.0, true)
			if remaining <= 0.0:
				releases -= 1
				if releases > 0:
					var next_lane: int = lane + 1 if lane < 2 else lane - 1
					if lane == 1 and player.x < LANE_X[1]:
						next_lane = 0
					_move_to_lane(next_lane)
				else:
					_set_state(State.RECOVERY, 1.55 if hp <= max_hp * 0.35 else 2.1)
		State.SWEEP:
			if jet and not hit_this_attack:
				var front: float = JET_LENGTH * (1.0 - remaining / JET_TIME)
				var depth: float = (player - position).dot(sweep_facing)
				var side: float = absf((player - position).dot(Vector3(sweep_facing.z, 0.0, -sweep_facing.x)))
				if side <= JET_HALF_WIDTH and depth >= maxf(0.0, front - maxf(1.6, delta * JET_LENGTH / JET_TIME)) and depth <= front:
					hit_this_attack = true
					damage_requested.emit(18.0, true)
			if remaining <= 0.0:
				_set_state(State.REST, REST_TIME)
		State.RECOVERY:
			if remaining <= 0.0:
				_set_state(State.REST, REST_TIME)
		State.SWEEP_WARNING:
			if remaining <= 0.0:
				if hp <= max_hp * 0.35:
					_prime_vent(player)
				_set_state(State.SWEEP, JET_TIME if jet else SWEEP_TIME)
				var offset: Vector3 = player - position
				var depth: float = offset.dot(sweep_facing)
				var breadth: float = absf(offset.dot(Vector3(sweep_facing.z, 0.0, -sweep_facing.x)))
				if not jet and depth >= 0.0 and depth <= REACH and breadth <= SWEEP_HALF_WIDTH:
					damage_requested.emit(17.0, false)
	_sync_visuals(delta)


func _prime_vent(player: Vector3) -> void:
	vent.global_position = Vector3(player.x, 0.057, player.z)
	vent_left = VENT_WARNING + VENT_BURST
	vent_material.set_shader_parameter("charge", 0.0)
	vent_material.set_shader_parameter("burst", 0.0)
	vent.show()


func _advance_vent(delta: float, player: Vector3) -> void:
	var primed: bool = vent_left > VENT_BURST
	vent_left = maxf(0.0, vent_left - delta)
	vent.visible = vent_left > 0.0
	vent_material.set_shader_parameter("charge", clampf(1.0 - (vent_left - VENT_BURST) / VENT_WARNING, 0.0, 1.0))
	vent_material.set_shader_parameter("burst", maxf(0.0, 1.0 - vent_left / VENT_BURST))
	if primed and vent_left <= VENT_BURST:
		var offset: Vector3 = player - vent.global_position
		if Vector2(offset.x, offset.z).length_squared() <= VENT_RADIUS * VENT_RADIUS:
			damage_requested.emit(21.0, true)


func attack_from(player: Vector3, direction: Vector3, reach: float, damage: float) -> bool:
	if state in [State.DORMANT, State.DEFEATED]:
		return false
	var offset: Vector3 = position - player
	var along: float = offset.dot(direction)
	if along < 0.0 or along > reach or (offset - direction * along).length_squared() > 1.5 * 1.5:
		return false
	set_health(hp - damage * damage_factor(player))
	return true


func damage_factor(source_position: Vector3) -> float:
	if state == State.RECOVERY:
		return 1.75 if source_position.z < position.z - 0.25 else 1.0
	return 0.58


func set_health(value: float) -> void:
	hp = clampf(value, 0.0, max_hp)
	if hp <= 0.0 and state != State.DEFEATED:
		_set_state(State.DEFEATED, 0.0)
		vent_left = 0.0
		vent.hide()
		body.hide()
		body.collision_layer = 0
		_sync_visuals(0.0)
		defeated.emit()


func can_use_lever(index: int) -> bool:
	return state == State.RECOVERY and not used_levers[index]


func use_lever(index: int) -> void:
	if can_use_lever(index):
		used_levers[index] = true
		remaining += 1.0


func _move_to_lane(index: int) -> void:
	lane = index
	_set_state(State.MOVE, 0.0)


func _set_state(next_state: State, duration: float) -> void:
	state = next_state
	remaining = duration
	hit_this_attack = false


func _sync_visuals(delta: float) -> void:
	animation_clock += delta
	warning.visible = state == State.WARNING
	wave.visible = state == State.FLOOD
	sweep.visible = state in [State.SWEEP_WARNING, State.SWEEP]
	if warning.visible:
		warning.global_position = Vector3(LANE_X[lane], 0.035, (HEAD_Z + END_Z) * 0.5)
		warning_water.set_shader_parameter("lane_x", LANE_X[lane])
		warning_water.set_shader_parameter("clock", animation_clock)
		warning_water.set_shader_parameter("warning_progress", clampf(1.0 - remaining / WARNING_TIME, 0.0, 1.0))
	if wave.visible:
		var front: float = minf(END_Z, maxf(HEAD_Z, wave_head))
		var span: float = minf(front - HEAD_Z, WAVE_LENGTH)
		WaterworksWater.surge(wave, LANE_X[lane], front, span, WAVE_LENGTH, animation_clock)
	sweep.position = sweep_facing * (JET_LENGTH if jet else REACH) * 0.5 + Vector3.UP * 0.034
	sweep.rotation.y = atan2(sweep_facing.x, sweep_facing.z)
	var facing: float = sweep.rotation.y if sweep.visible else 0.0
	presentation.rotation.y = lerp_angle(presentation.rotation.y, facing, 1.0 - exp(-delta * (11.0 if sweep.visible else 5.3)))
	if sweep.visible:
		var striking: bool = state == State.SWEEP
		var duration: float = (JET_TIME if striking else JET_WARNING) if jet else (SWEEP_TIME if striking else SWEEP_WARNING_TIME)
		sweep_material.set_shader_parameter("striking", striking)
		sweep_material.set_shader_parameter("progress", clampf(1.0 - remaining / duration, 0.0, 1.0))
	_sync_pose(delta)
	for index: int in bellows_plates.size():
		var side: float = -1.0 if index == 0 else 1.0
		var opened: float = 1.0 if state == State.RECOVERY else 0.0
		var plate: MeshInstance3D = bellows_plates[index]
		plate.position.x = move_toward(plate.position.x, side * (0.30 + opened * 0.36), delta * 3.8)
		plate.rotation.y = move_toward(plate.rotation.y, side * opened * 0.68, delta * 6.0)
	furnace.light_color = furnace.light_color.lerp(Color("#ffb85b") if state == State.RECOVERY else Color("#a6e6e2"), 1.0 - exp(-10.0 * delta))
	furnace.light_energy = 2.8 + sin(animation_clock * 8.0) * 0.36 if state == State.RECOVERY else 1.9
	pressure.emission_energy_multiplier = lerpf(1.05, 2.25, 0.5 + sin(animation_clock * 10.0) * 0.5) if state == State.RECOVERY else 0.08


func _bind_figure() -> void:
	animator = figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	idle_length = animator.get_animation(IDLE_CLIP).length
	flood_length = animator.get_animation(FLOOD_CLIP).length
	sweep_length = animator.get_animation(SWEEP_CLIP).length
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var skeleton: Skeleton3D = figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var grip: BoneAttachment3D = BoneAttachment3D.new()
	grip.bone_name = "RightHand"
	skeleton.add_child(grip)
	grip.add_child(blade)
	var hand: int = skeleton.find_bone(grip.bone_name)
	var hand_rest: Basis = skeleton.get_bone_global_rest(hand).basis.orthonormalized()
	blade.basis = hand_rest.inverse() * Basis.from_euler(Vector3(-0.18, 0.0, -0.24))
	FittedModel.add(blade, HAND_BLADE, Vector3(0, -1.18, 0) / figure.scale, Vector3(0.96, 1.33, 0.27) / figure.scale)


func _sync_pose(delta: float) -> void:
	var clip: StringName = IDLE_CLIP
	var frame: float = fposmod(animation_clock, idle_length)
	match state:
		State.WARNING:
			clip = FLOOD_CLIP
			frame = FLOOD_CONTACT * (1.0 - remaining / WARNING_TIME)
		State.FLOOD:
			clip = FLOOD_CLIP
			frame = lerpf(FLOOD_CONTACT, flood_length, 1.0 - remaining / FLOOD_TIME)
		State.SWEEP_WARNING:
			clip = SWEEP_CLIP
			frame = SWEEP_CONTACT * (1.0 - remaining / (JET_WARNING if jet else SWEEP_WARNING_TIME))
		State.SWEEP:
			clip = SWEEP_CLIP
			frame = lerpf(SWEEP_CONTACT, SWEEP_FOLLOW_THROUGH, 1.0 - remaining / (JET_TIME if jet else SWEEP_TIME))
		State.REST:
			if animator.current_animation == SWEEP_CLIP:
				clip = SWEEP_CLIP
				frame = lerpf(SWEEP_FOLLOW_THROUGH, sweep_length, clampf(1.0 - remaining / REST_TIME, 0.0, 1.0))
	if animator.current_animation != clip:
		animator.play(clip, 0.13 if clip == IDLE_CLIP else 0.095, 0.0)
	animator.seek(frame)
	animator.advance(delta)


func _block(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.87
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var item: MeshInstance3D = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	item.position = at
	parent.add_child(item)
	return item
