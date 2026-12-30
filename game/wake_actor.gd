extends Node3D

const Catalog = preload("res://game/wake_bestiary.gd")
const Kit = preload("res://game/wake_kit.gd")
const Kind = Catalog.Kind
const Map = Kit.Map
const UP: Vector3 = Vector3.UP
const STRIKE_TIME: float = 1.0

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


func prepare(kit: Kit, type: Kind, elite: bool) -> void:
	kind = type
	champion = elite
	crown = Catalog.is_chief(type)
	edge = Catalog.CREST[kit.region] if not elite else Color("#ffb852")
	clock = kit.rng.randf()*TAU
	model = kit.resource(Catalog.KEYS[kind]).instantiate() as Node3D
	add_child(model)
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


func strike() -> void:
	state = &"Strike"
	animation.play(state,0.06)


func pose(dt: float, point: Vector2, hero: Vector2, face: Vector2, moving: bool, cast: float, release: float, flash: float, death: float) -> void:
	clock += dt
	position = Map.world(point)
	if face.length_squared() > 0.001:
		var yaw: float = atan2(face.x,face.y)
		facing = yaw if initial else lerp_angle(facing,yaw,1.0-exp(-dt*(6.6 if crown else 13.8)))
	initial = false
	var hovering: bool = Catalog.HEIGHT[kind] > 0.1
	var bob: float = sin(clock*3.1)*(0.091 if hovering else (0.023 if moving else 0.009))
	var charge: float = smoothstep(0.0,1.0,cast)
	var recoil: float = maxf(0.0,1.0-release/0.33) if release >= 0.0 else 0.0
	var vector: Vector3 = Vector3(sin(facing),0,cos(facing))
	model.position = UP*(Catalog.HEIGHT[kind]+bob+charge*(0.26 if hovering else 0.031))
	model.position += vector*(recoil*0.42-charge*0.18)*(1.77 if crown else 0.74)
	model.scale = Vector3.ONE*maxf(0.001,scale_factor*(1.0-0.8*death*death))
	model.rotation.y = facing
	model.rotation.x = lerpf(model.rotation.x,(0.15 if moving and hovering else 0.0)+charge*0.14-recoil*0.23,1.0-exp(-dt*11.0))
	if death > 0.0:
		model.rotation.z = death*(0.72 if crown else 1.11)
		model.position.y -= death*(0.94 if crown else 0.49)
	crest.visible = death < 0.14
	shadow.visible = death < 0.47
	crest.rotation.y = clock*0.49
	var clip: StringName = &"Strike" if cast > 0.0 or recoil > 0.0 else (&"Travel" if moving else &"Idle")
	if state != clip:
		state = clip
		animation.play(state,0.098)
	if state == &"Strike":
		animation.seek(STRIKE_TIME + release if release >= 0.0 else STRIKE_TIME*cast,true)
		animation.advance(0.0)
	else:
		animation.advance(dt*(1.17 if champion else 1.0))
	var rim: float = (0.49 if champion else 0.18)+charge*0.68+intensity
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("flash",flash)
		material.set_shader_parameter("fade",death*death)
		material.set_shader_parameter("glint",rim)
		if crown:
			material.set_shader_parameter("hero",Map.world(hero,0.97))
			material.set_shader_parameter("edge",Color("#93ffcf") if vulnerable else edge)
