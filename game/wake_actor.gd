extends Node3D

const ImpactPivot = preload("res://game/impact_pivot.gd")

const Catalog = preload("res://game/wake_bestiary.gd")
const Kit = preload("res://game/wake_kit.gd")
const Kind = Catalog.Kind
const Pattern = Catalog.Pattern
const Map = Kit.Map
const UP: Vector3 = Vector3.UP
const STRIKE_TIME: float = 1.0

var recoil: ImpactPivot = ImpactPivot.new()
var kind: Kind
var model: Node3D
var animation: AnimationPlayer
var materials: Array[ShaderMaterial] = []
var clock: float
var champion: bool
var scale_factor: float
var facing: float = 0.0
var state: StringName
var crest: Node3D
var shadow: MeshInstance3D
var edge: Color
var crown: bool
var vulnerable: bool = false
var intensity: float = 0.0
var initial: bool = true
var pattern: Pattern = Pattern.CLAWS
var delay: float = 0.0
var follow_up: float = 0.0


func prepare(kit: Kit, type: Kind, elite: bool) -> void:
	kind = type
	champion = elite
	crown = Catalog.is_chief(type)
	edge = Catalog.CREST[kit.region] if not elite else Color("#ffb852")
	clock = kit.rng.randf()*TAU
	model = kit.resource(Catalog.KEYS[kind]).instantiate() as Node3D
	add_child(recoil)
	recoil.add_child(model)
	animation = model.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip: StringName in [&"Idle",&"Travel"]:
		animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	scale_factor = Catalog.SIZE[kind] * (1.29 if champion else 1.0)
	for child: Node in model.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D = child as MeshInstance3D
		materials.append_array(Kit.dress(mesh,0.42 if crown else 0.29))
		mesh.extra_cull_margin = 2.8
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("cutaway", 0.82 if crown else 0.0)
		if crown:
			material.set_shader_parameter("clearance", Vector2(0.43, 1.19))
		material.set_shader_parameter("edge",edge)
	crest = Node3D.new()
	add_child(crest)
	var disc: Kit.Form = Kit.Form.new()
	var reach: float = Catalog.HITBOX[kind]*Map.SCALE*(1.22 if champion else 1.0)
	disc.ring(Vector3(0,0.021,0),reach*1.04,0.054 if crown else 0.032,0.022,Color("#4c212b"),32)
	if crown or champion:
		disc.ring(Vector3(0,0.049,0),reach*1.10,0.026,0.032,Color(edge,0.18),40)
		for i: int in 8:
			var dir: Vector3 = Vector3.RIGHT.rotated(UP,TAU*i/8)
			disc.blade(dir*reach+UP*0.08,dir*(reach+0.12)+UP*0.124,dir*(reach+0.22)+UP*0.058,dir.cross(UP)*0.07,Color(edge,0.27))
	kit.masonry(disc,"Mark",crest,false).layers = 1
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.54
	plane.material = kit.contact
	shadow = MeshInstance3D.new()
	shadow.mesh = plane
	shadow.position.y = 0.018
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)


func _attack_pose(dt: float, phase: float, release: float, moving: bool, down: float) -> void:
	var airborne: bool = Catalog.HEIGHT[kind] > 0.1
	var wind: float = smoothstep(0.0, 0.78, phase) * (1.0 - smoothstep(0.78, 1.0, phase))
	var impact: float = smoothstep(0.8, 1.0, phase) * (1.0 - smoothstep(1.025, 1.33, phase))
	var offset: float = 0.17 * impact - 0.103 * wind
	var elevation: float = 0.13 * wind - 0.074 * impact if airborne else 0.0
	var twist: float = 0.0
	var tilt: float = 0.0
	if crown:
		match pattern:
			Pattern.CLAWS:
				var returning: float = smoothstep(0.05, Catalog.CLAW_RETURN, release)
				twist = (-0.3 * wind + 0.29 * impact) * (1.0 - 2.0 * returning)
				offset *= 1.0 - 1.73 * returning
			Pattern.TIDE:
				elevation = 0.16 * wind - 0.03 * impact
				offset = 0.0
			Pattern.BROADSIDE:
				offset = 0.083 * wind - 0.21 * impact
				tilt = 0.064 * impact
			Pattern.HAMMER:
				var other: float = smoothstep(0.025, Catalog.HAMMER_RETURN, release)
				twist = (0.25 * wind - 0.24 * impact) * (1.0 - 2.0 * other)
				tilt = twist * 0.45
				elevation = 0.19 * wind - 0.29 * impact
				offset *= 1.35
			Pattern.SMELT:
				tilt = 0.119 * wind - 0.12 * impact
				elevation = 0.34 * wind - 0.08 * impact
			Pattern.JETS:
				offset = 0.14 * wind - 0.23 * impact
			Pattern.WINGS:
				offset *= 1.63
				elevation = 0.27 * wind - 0.23 * impact
			Pattern.ECHO:
				tilt = 0.17 * wind - 0.15 * impact
				twist = -0.216 * wind + 0.181 * impact
			Pattern.ECLIPSE:
				offset = 0.0
				elevation = 0.52 * wind - 0.33 * impact
	elif kind == Kind.LOUSE:
		offset *= 1.28
	elif kind == Kind.BORER:
		offset = 0.08 * impact - 0.13 * wind
	elif kind == Kind.FOLIO:
		tilt = -0.18 * wind + 0.12 * impact
		elevation = 0.176 * wind - 0.17 * impact
	elif kind == Kind.RAY:
		tilt = 0.135 * wind - 0.08 * impact
	else:
		offset = 0.063 * wind - 0.091 * impact
	var bob: float = sin(clock * 3.1) * (0.091 if airborne else (0.019 if moving else 0.009))
	model.position = UP * (Catalog.HEIGHT[kind] + bob + elevation)
	model.position += Vector3(sin(facing), 0.0, cos(facing)) * offset
	model.rotation.y = facing + twist
	model.rotation.z = tilt
	var pitch: float = 0.12 if moving and airborne else 0.0
	model.rotation.x = lerpf(model.rotation.x, pitch + wind * 0.067 - impact * 0.09, 1.0 - exp(-dt * 14.0))
	if down > 0.0:
		model.rotation.z += down * (0.72 if crown else 1.11)
		model.position.y -= down * (0.94 if crown else 0.49)


func _phase(cast: float, release: float) -> float:
	if release < 0.0:
		return cast * (0.776 if delay > 0.0 else STRIKE_TIME)
	if delay > 0.0 and release < delay:
		return lerpf(0.776, STRIKE_TIME, smoothstep(0.0, delay, release))
	if follow_up > 0.0 and release < follow_up:
		var ratio: float = release / follow_up
		return STRIKE_TIME - 0.245 * sin(PI * ratio) * sin(PI * ratio)
	return STRIKE_TIME + release - delay - follow_up


func pose(dt: float, point: Vector2, hero: Vector2, face: Vector2, moving: bool, cast: float, release: float, flash: float, death: float) -> void:
	clock += dt
	position = Map.world(point)
	if face.length_squared() > 0.001:
		var yaw: float = atan2(face.x,face.y)
		var max_turn: float = dt * (5.0 if crown else 9.5)
		var heading: float = lerp_angle(facing, yaw, 1.0 - exp(-dt * (6.6 if crown else 13.8)))
		facing = yaw if initial else rotate_toward(facing, heading, max_turn)
	initial = false
	var casting: bool = cast > 0.0 or release >= 0.0
	var phase: float = _phase(cast, release) if casting else 0.0
	_attack_pose(dt, phase, release, moving, death)
	model.scale = Vector3.ONE * maxf(0.001, scale_factor * (1.0 - 0.8 * death * death))
	crest.visible = death < 0.14
	shadow.visible = death < 0.47
	crest.rotation.y = clock * 0.49
	var clip: StringName = &"Strike" if casting else (&"Travel" if moving else &"Idle")
	if state != clip:
		state = clip
		animation.play(state, 0.098)
	if casting:
		var frame: float = minf(phase, animation.current_animation_length - 0.001)
		if frame < animation.current_animation_position:
			animation.seek(frame, true)
		else:
			animation.advance(frame - animation.current_animation_position)
	else:
		animation.advance(dt * (1.17 if champion else 1.0))
	var charge: float = smoothstep(0.0, 0.89, phase) * (1.0 - smoothstep(1.0, 1.29, phase))
	var rim: float = (0.49 if champion else 0.18)+charge*0.68+intensity
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("flash",flash)
		material.set_shader_parameter("fade",death*death)
		material.set_shader_parameter("glint",rim)
		if crown:
			material.set_shader_parameter("hero",Map.world(hero,0.97))
			material.set_shader_parameter("edge",Color("#93ffcf") if vulnerable else edge)
