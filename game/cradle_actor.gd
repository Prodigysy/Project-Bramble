extends Node3D

const ImpactPivot = preload("res://game/impact_pivot.gd")

enum Kind { BITER, MOTH, GARDENER, KNOT, CYST, HEART }

const Form = preload("res://game/cradle_mesh.gd")
const Relics = preload("res://game/cradle_relics.gd")
const MODELS: Array[PackedScene] = [
	preload("res://art/enemies/cradle/biter.glb"),
	preload("res://art/enemies/cradle/moth.glb"),
	preload("res://art/enemies/cradle/gardener.glb"),
	preload("res://art/environment/cradle/node.glb"),
	Relics.POD,
	preload("res://art/enemies/cradle/heart.glb")
]
const UP: Vector3 = Vector3.UP
const FORWARD: Vector3 = Vector3.BACK
const RIGHT: Vector3 = Vector3.RIGHT
const EYE: Color = Color("#ffd38609")
const BEAK: Color = Color("#ecce96")
const TIP: Color = Color("#a3efc759")
const GOLD: Color = Color("#faab3b40")
const CROWNS: Array[float] = [0.83, 1.24, 3.17, 1.95, 2.24, 5.12]

var recoil: ImpactPivot = ImpactPivot.new()
var kind: Kind
var material: ShaderMaterial
var body: Node3D = Node3D.new()
var core: MeshInstance3D
var guard: MeshInstance3D
var animator: AnimationPlayer
var direction: Vector2 = Vector2.DOWN
var stride: float = 0.0
var strike: float = 0.0
var attack: StringName = &"Strike"
var recovering: bool = false
var shielded: bool = false
var raised: bool = false
var elite: bool = false
var opening: float = 0.0
var risen: float = 0.0
var age: float = 0.0
var last_flash: float = 0.0


func make(type: Kind, finish: ShaderMaterial, enraged: bool = false) -> void:
	kind = type
	elite = enraged
	add_child(recoil)
	recoil.add_child(body)
	var model: Node3D = MODELS[kind].instantiate() as Node3D
	body.add_child(model)
	var shell: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	material = Relics.skin(shell.mesh)
	material.set_shader_parameter("living", 1.0)
	shell.material_override = material
	if kind == Kind.KNOT:
		_knot(finish)
	if kind in [Kind.HEART, Kind.CYST]:
		_ward(finish)
	if kind != Kind.KNOT and kind != Kind.CYST:
		animator = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for loop: StringName in [&"Idle", &"Travel"]:
			animator.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
		animator.play(&"Idle")
		animator.advance(fposmod(position.x * 0.41 + position.z * 0.29, 2.4))
	if kind == Kind.GARDENER and elite:
		attack = &"Overgrow"
	if enraged:
		var crown: Form = Form.new()
		crown.hoop(Vector3.ZERO, UP, 0.26, 0.046, Color("#713417"), 18)
		crown.hoop(UP * 0.053, UP, 0.275, 0.02, Color("#e5a84ab8"), 18)
		for j: int in 6:
			var dir: Vector3 = RIGHT.rotated(UP, TAU * j / 6.0)
			var tip: Vector3 = dir * 0.37 + UP * (0.43 if j % 2 == 0 else 0.3)
			var base: Vector3 = dir * 0.28 + UP * 0.17
			crown.blade(dir * 0.24, base, tip, dir.cross(UP) * 0.102, Color("#e8a648b0"))
			crown.ellipsoid(base + dir * 0.04, Vector3(0.038, 0.056, 0.038), Color("#ff522832"), 6, 4)
		crown.attach(body, finish, "Crown", false).position = Vector3(0, CROWNS[kind], -0.07)


func _knot(finish: ShaderMaterial) -> void:
	var shard: Form = Form.new()
	shard.blade(-UP * 0.57, Vector3.ZERO, UP * 0.82, RIGHT * 0.32, EYE)
	shard.blade(-UP * 0.46, Vector3.ZERO, UP * 0.73, FORWARD * 0.28, GOLD)
	shard.hoop(Vector3.ZERO, UP, 0.47, 0.039, GOLD)
	shard.hoop(Vector3.ZERO, FORWARD, 0.56, 0.029, BEAK)
	core = shard.attach(body, finish, "Thread")


func _ward(finish: ShaderMaterial) -> void:
	var veil: Form = Form.new()
	veil.hoop(Vector3.ZERO, UP, 1.96, 0.041, Relics.JADE, 42)
	veil.hoop(UP * 0.16, UP, 1.91, 0.022, TIP, 42)
	for i: int in 9:
		var dir: Vector3 = RIGHT.rotated(UP, TAU * i / 9.0)
		var at: Vector3 = dir * 1.965
		veil.blade(at - UP * 0.29, at, at + UP * 0.29, dir.cross(UP) * 0.14, TIP)
	guard = veil.attach(body, finish, "Ward", false)
	if kind == Kind.CYST:
		guard.scale = Vector3.ONE * 0.58


func _animate(delta: float) -> void:
	if strike > 0.0:
		if animator.current_animation != attack:
			animator.play(attack, 0.12)
		animator.advance(maxf(0.0, strike - animator.current_animation_position))
		recovering = strike >= 1.0
		return
	if recovering:
		var speed: float = 1.0 if animator.current_animation == &"Overgrow" else (2.35 if kind == Kind.BITER else 1.38)
		var remaining: float = animator.current_animation_length - animator.current_animation_position
		if remaining > delta * speed + 0.074:
			animator.advance(delta * speed)
			return
		recovering = false
	var moving: bool = stride > (0.18 if animator.current_animation == &"Travel" else 0.32)
	var next: StringName = &"Travel" if moving else &"Idle"
	if animator.current_animation != next:
		animator.play(next, 0.115 if kind == Kind.BITER else 0.18)
	animator.advance(delta * (lerpf(0.66, 1.0, stride) if moving else 1.0))


func pose(delta: float, flash: float, dying: float = 0.0) -> void:
	age += delta
	var pulse: float = 0.5 + 0.5 * sin(age * 4.7)
	var size: float = (1.22 if elite else 1.0) * (1.0 - dying * dying * 0.86)
	size *= lerpf(0.31, 1.0, smoothstep(0.0, 0.32, age))
	if flash != last_flash:
		last_flash = flash
		material.set_shader_parameter("scorch", flash * 0.7)
	if not direction.is_zero_approx():
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.y), 1.0 - exp(-10.0 * delta))
	if animator != null:
		_animate(delta)
		material.set_shader_parameter("charge", smoothstep(0.34, 1.0, strike))
	match kind:
		Kind.MOTH:
			body.position.y = (0.78 + 0.069 * sin(age * 3.3)) * size
		Kind.KNOT:
			core.position.y = 1.34 + 0.15 * pulse
			core.rotation.y = age * 1.79
			core.scale = Vector3.ONE * (0.83 + pulse * 0.18)
			material.set_shader_parameter("bloom", 0.55 + pulse * 0.28)
		Kind.CYST, Kind.HEART:
			opening = move_toward(opening, 0.0 if shielded else 1.0, delta * 2.9)
			risen = move_toward(risen, 1.0 if raised else 0.0, delta * 1.4)
			var bud: bool = kind == Kind.CYST
			var beat: float = pow(pulse, 3.0) + 0.42 * pow(1.0 - pulse, 5.0)
			size *= 1.33 + 0.053 * beat if bud else 0.88 + 0.066 * risen
			material.set_shader_parameter("ward", 1.0 - opening)
			material.set_shader_parameter("bloom", opening * (1.06 + beat * 0.41 if bud else 0.24 + 0.38 * risen))
			guard.visible = shielded
			guard.rotation.y = -age * 0.49
			guard.position.y = (1.03 if bud else 2.32) + 0.34 * sin(age * 2.38)
	body.scale = Vector3(size, size * (1.0 - dying * 0.68), size)
	body.rotation.z = dying * 0.39
