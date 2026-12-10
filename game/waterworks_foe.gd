extends CharacterBody3D

signal damage_requested(amount: float, flood: bool)
signal defeated(kind: Kind)
signal shoal_hit

enum Kind { CLAW, SPITTER, MATRIARCH, CRAWLER }
enum State { READY, WINDUP, RECOVERY, DEAD }

const EnemyVisual = preload("res://game/bramble_enemy_visual.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const CRAWLER_MODEL: PackedScene = preload("res://art/enemies/crawler/crawler.glb")
const CLAW_MODEL: PackedScene = preload("res://art/enemies/waterworks/skrezhetnik.glb")
const SPITTER_MODEL: PackedScene = preload("res://art/enemies/waterworks/bryzgun.glb")
const MATRIARCH_MODEL: PackedScene = preload("res://art/enemies/waterworks/matriarch.glb")
const SPRAY_SHADER: Shader = preload("res://game/waterworks_spit.gdshader")
const WARNING_SHADER: Shader = preload("res://game/waterworks_strike_warning.gdshader")
const SPITTER_IDLE: StringName = &"Idle_InPlace"
const SPITTER_CAST: StringName = &"VocalCast_Planted"
const SPITTER_CONTACT: float = 0.65
const RECOVERY_TIME: float = 0.64
const HEALTH: Array[float] = [62.0, 44.0, 95.0, 31.0]
const REACH: Array[float] = [2.4, 8.5, 3.8, 1.10]
const WIDTH: Array[float] = [1.35, 0.53, 1.8, 0.65]
const DAMAGE: Array[float] = [11.0, 10.0, 16.0, 8.0]
const WINDUP: Array[float] = [0.72, 0.94, 0.86, 0.28]

var kind: Kind
var state: State = State.READY
var hp: float
var timer: float = 0.0
var exposure: float = 0.0
var heading: Vector3 = Vector3.BACK
var home: Vector3
var visual: Node3D = Node3D.new()
var warning: MeshInstance3D
var warning_tone: ShaderMaterial = ShaderMaterial.new()
var crawler: EnemyVisual
var figure: Node3D
var spitter_animator: AnimationPlayer
var spitter_idle_length: float
var spitter_cast_length: float
var claw: Node3D
var throat: MeshInstance3D
var matriarch_surfaces: Array[Node] = []
var exposed_glow: StandardMaterial3D
var motion_time: float = 0.0
var strike_left: float = 0.0
var spray: MeshInstance3D
var spray_material: ShaderMaterial


func setup(species: Kind, spawn_point: Vector3) -> void:
	kind = species
	hp = HEALTH[species]
	position = spawn_point
	home = spawn_point
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.37
	capsule.height = 1.18
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.59
	add_child(shape)
	add_child(visual)
	match kind:
		Kind.CLAW:
			claw = Node3D.new()
			visual.add_child(claw)
			figure = FittedModel.add(claw, CLAW_MODEL, Vector3.ZERO, Vector3(1.48, 1.13, 1.90), true)
		Kind.SPITTER:
			figure = FittedModel.add(visual, SPITTER_MODEL, Vector3.ZERO, Vector3(0.98, 1.55, 0.75), true)
			spitter_animator = figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
			spitter_idle_length = spitter_animator.get_animation(SPITTER_IDLE).length
			spitter_cast_length = spitter_animator.get_animation(SPITTER_CAST).length
			spitter_animator.speed_scale = 0.0
			spitter_animator.play(SPITTER_IDLE)
			spitter_animator.seek(0.0, true)
			throat = MeshInstance3D.new()
			var glow: SphereMesh = SphereMesh.new()
			glow.radius = 0.13
			glow.height = 0.21
			throat.mesh = glow
			var charge: StandardMaterial3D = StandardMaterial3D.new()
			charge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			charge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			charge.albedo_color = Color(0.55, 0.89, 0.78, 0.55)
			throat.material_override = charge
			throat.position = Vector3(0, 1.13, 0.22)
			throat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			visual.add_child(throat)
			throat.hide()
			spray = MeshInstance3D.new()
			var stream: CylinderMesh = CylinderMesh.new()
			stream.top_radius = 0.17
			stream.bottom_radius = 0.048
			stream.height = REACH[kind] - 0.22
			stream.radial_segments = 10
			stream.rings = 4
			stream.cap_top = false
			stream.cap_bottom = false
			spray.mesh = stream
			spray.position = Vector3(0.0, 1.13, (REACH[kind] + 0.22) * 0.5)
			spray.rotation.x = PI * 0.5
			spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spray_material = ShaderMaterial.new()
			spray_material.shader = SPRAY_SHADER
			spray.material_override = spray_material
			visual.add_child(spray)
			spray.hide()
		Kind.MATRIARCH:
			figure = FittedModel.add(visual, MATRIARCH_MODEL, Vector3.ZERO, Vector3(2.40, 1.65, 2.65), true)
			matriarch_surfaces = figure.find_children("*", "MeshInstance3D", true, false)
			exposed_glow = StandardMaterial3D.new()
			exposed_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			exposed_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Kind.CRAWLER:
			crawler = EnemyVisual.new()
			add_child(crawler)
			if crawler.setup(CRAWLER_MODEL, 1.0, &"run", &"bite", 0.12):
				crawler.spawn_at(Vector3.ZERO)
			else:
				crawler.queue_free()
				crawler = null
				_cube(visual, Vector3(0, 0.32, 0), Vector3(0.62, 0.58, 0.79), Color("#625b48"))
	var footprint: PlaneMesh = PlaneMesh.new()
	footprint.size = Vector2(WIDTH[kind] * 2.0, REACH[kind])
	warning = MeshInstance3D.new()
	warning.mesh = footprint
	warning.position = Vector3(0.0, 0.038, REACH[kind] * 0.5)
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warning_tone.shader = WARNING_SHADER
	warning_tone.set_shader_parameter("footprint", footprint.size)
	warning.material_override = warning_tone
	visual.add_child(warning)
	warning.hide()


func advance(delta: float, player: Vector3, shoal: Vector3 = Vector3.INF, pace: float = 1.0) -> void:
	if state == State.DEAD:
		return
	exposure = maxf(0.0, exposure - delta)
	timer = maxf(0.0, timer - delta)
	strike_left = maxf(0.0, strike_left - delta)
	motion_time += delta
	var moved: bool = false
	var offset: Vector3 = player - position
	var distance: float = offset.length()
	var target: Vector3 = shoal if distance > 4.0 and shoal.distance_squared_to(position) < REACH[kind] * REACH[kind] else player
	var track: Vector3 = target - position
	match state:
		State.READY:
			if track.length() <= REACH[kind] and track.length_squared() > 0.001:
				heading = track.normalized()
				visual.rotation.y = atan2(heading.x, heading.z)
				timer = WINDUP[kind]
				state = State.WINDUP
				warning_tone.set_shader_parameter("progress", 0.0)
				warning.show()
			elif kind in [Kind.CLAW, Kind.CRAWLER] and distance < 9.0 and home.distance_squared_to(player) < 14.0 * 14.0:
				visual.rotation.y = atan2(offset.x, offset.z)
				var speed: float = 3.65 if kind == Kind.CRAWLER else 2.75
				velocity = offset.normalized() * (speed * pace)
				move_and_slide()
				moved = get_position_delta().length_squared() > 0.000004
		State.WINDUP:
			var progress: float = 1.0 - timer / WINDUP[kind]
			warning_tone.set_shader_parameter("progress", progress)
			if timer <= 0.0:
				if _in_strike(player):
					damage_requested.emit(DAMAGE[kind], false)
				if shoal.is_finite() and _in_strike(shoal):
					shoal_hit.emit()
				timer = RECOVERY_TIME
				strike_left = 0.18
				state = State.RECOVERY
				warning.hide()
		State.RECOVERY:
			if timer <= 0.0:
				state = State.READY
	_sync_visuals(delta, moved)


func damage(amount: float, source_position: Vector3) -> void:
	if state == State.DEAD:
		return
	set_health(hp - amount * damage_factor(source_position))


func damage_factor(source_position: Vector3) -> float:
	var factor: float = 1.0
	if kind == Kind.MATRIARCH and exposure <= 0.0:
		factor = 0.32
	elif kind == Kind.CLAW and (source_position - position).dot(visual.basis.z) < -0.3:
		factor = 1.55
	return factor


func set_health(value: float) -> void:
	hp = maxf(0.0, value)
	if hp <= 0.0 and state != State.DEAD:
		dismiss()
		defeated.emit(kind)


func dismiss() -> void:
	state = State.DEAD
	if crawler != null:
		crawler.release()
	hide()


func _sync_visuals(delta: float, moved: bool) -> void:
	var windup: float = clampf(1.0 - timer / WINDUP[kind], 0.0, 1.0) if state == State.WINDUP else 0.0
	var strike: float = strike_left / 0.18
	match kind:
		Kind.CLAW:
			var pitch: float = -0.37 * windup + strike * 0.24
			claw.rotation.x = lerpf(claw.rotation.x, pitch, minf(1.0, delta * (38.0 if strike > 0.0 else 13.0)))
			claw.rotation.y = lerpf(claw.rotation.y, 0.30 * windup - 0.43 * strike, minf(1.0, delta * 21.0))
			figure.position.y = absf(sin(motion_time * 13.0)) * 0.055 if moved else 0.0
			figure.rotation.z = sin(motion_time * 13.0) * 0.055 if moved else 0.0
		Kind.SPITTER:
			_sync_spitter_pose(windup)
			throat.visible = windup > 0.08
			throat.scale = Vector3.ONE + Vector3(0.72, 0.94, 0.69) * windup
			throat.position.z = 0.22 + windup * 0.11
			spray.visible = strike > 0.0
			spray.scale = Vector3.ONE + Vector3(0.48, 0.0, 0.48) * (1.0 - strike)
			spray_material.set_shader_parameter("life", 1.0 - strike)
		Kind.MATRIARCH:
			var beat: float = sin(motion_time * 7.0)
			var pitch: float = -0.22 * windup + 0.27 * strike + beat * 0.025
			figure.rotation.x = lerpf(figure.rotation.x, pitch, minf(1.0, delta * 16.0))
			exposed_glow.albedo_color = Color(0.86, 0.51, 0.18, 0.16 + 0.055 * beat)
			for node: Node in matriarch_surfaces:
				var surface: MeshInstance3D = node as MeshInstance3D
				surface.material_overlay = exposed_glow if exposure > 0.0 else null
		Kind.CRAWLER:
			if crawler != null:
				var forward: Vector3 = visual.basis.z
				crawler.sync_pose(Vector3.ZERO, Vector2(forward.x, forward.z), timer if state == State.WINDUP else 0.0, 0.0, 0, moved)


func _sync_spitter_pose(windup: float) -> void:
	var clip: StringName = SPITTER_IDLE
	var frame: float = fposmod(motion_time, spitter_idle_length)
	if state == State.WINDUP:
		clip = SPITTER_CAST
		frame = SPITTER_CONTACT * windup
	elif state == State.RECOVERY:
		clip = SPITTER_CAST
		frame = lerpf(SPITTER_CONTACT, spitter_cast_length, 1.0 - timer / RECOVERY_TIME)
	if spitter_animator.current_animation != clip:
		spitter_animator.play(clip)
	spitter_animator.seek(frame, true)


func _in_strike(point: Vector3) -> bool:
	var offset: Vector3 = point - position
	var depth: float = offset.dot(heading)
	return depth >= 0.0 and depth <= REACH[kind] and (offset - heading * depth).length() <= WIDTH[kind]


func _cube(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	var block: MeshInstance3D = MeshInstance3D.new()
	block.mesh = mesh
	block.material_override = material
	block.position = at
	parent.add_child(block)
	return block
