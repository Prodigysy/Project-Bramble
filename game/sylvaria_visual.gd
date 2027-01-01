extends Node3D

const ImpactPivot = preload("res://game/impact_pivot.gd")

const MAGIC: Shader = preload("res://game/sylvaria_magic.gdshader")
const MODEL: PackedScene = preload("res://art/enemies/sylvaria/sylvaria.glb")
const SCALE: float = 3.0
const STRIDE: float = 87.85

var recoil: ImpactPivot = ImpactPivot.new()
var animator: AnimationPlayer
var surfaces: Array[Node]
var magic_parts: Array[MeshInstance3D] = []
var magic_material: ShaderMaterial = ShaderMaterial.new()
var contact_shadow: MeshInstance3D = MeshInstance3D.new()
var placed: bool = false


static func thorn_mesh() -> ArrayMesh:
	var body: SurfaceTool = SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	body.set_smooth_group(-1)
	var shoulder: PackedVector3Array = PackedVector3Array()
	for i: int in 6:
		var angle: float = TAU * float(i) / 6.0
		shoulder.append(Vector3(cos(angle) * 0.092, sin(angle) * 0.078, -0.12 + sin(angle * 2.0) * 0.048))
	body.set_uv(Vector2.ZERO)
	body.set_color(Color.WHITE)
	for i: int in shoulder.size():
		var a: Vector3 = shoulder[i]
		var b: Vector3 = shoulder[(i + 1) % shoulder.size()]
		for point: Vector3 in [a, b, Vector3(0.015, 0.006, 0.28), b, a, Vector3(-0.008, 0.022, -0.49)]:
			body.add_vertex(point)
	body.set_color(Color.BLACK)
	var path: Array[Vector3] = [Vector3(0, 0, 0.02), Vector3(0.017, 0.006, -0.29), Vector3(-0.039, 0.021, -0.62), Vector3(0.045, 0.055, -1.02)]
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		for row: int in range(path.size() - 1):
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var i: int = row + corner.x
				var width: float = lerpf(0.11, 0.041, float(i) / 3.0)
				body.set_uv(Vector2(corner.y, float(i) / 3.0))
				body.add_vertex(path[i] + axis * width * (float(corner.y) * 2.0 - 1.0))
	body.generate_normals()
	return body.commit()


func _ready() -> void:
	var figure: Node3D = MODEL.instantiate() as Node3D
	figure.scale = Vector3.ONE * SCALE
	add_child(recoil)
	recoil.add_child(figure)
	_build_contact_shadow()
	surfaces = figure.find_children("*", "MeshInstance3D", true, false)
	animator = figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator == null:
		return
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var skeletons: Array[Node] = figure.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
	magic_material.shader = MAGIC
	var light: QuadMesh = QuadMesh.new()
	light.size = Vector2.ONE * 0.31
	for hand: String in ["Hand.L", "Hand.R"]:
		var bone: int = skeleton.find_bone(hand)
		if bone < 0:
			bone = skeleton.find_bone(hand.replace(".", "_"))
		if bone < 0:
			continue
		var anchor: BoneAttachment3D = BoneAttachment3D.new()
		anchor.bone_idx = bone
		skeleton.add_child(anchor)
		var mote: MeshInstance3D = MeshInstance3D.new()
		mote.mesh = light
		mote.material_override = magic_material
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mote.position.y = 0.033
		mote.hide()
		anchor.add_child(mote)
		magic_parts.append(mote)


func _build_contact_shadow() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.32, 1.0])
	gradient.colors = PackedColorArray([Color(0.06, 0.04, 0.08, 0.46), Color(0.06, 0.04, 0.08, 0.35), Color(0.06, 0.04, 0.08, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var patch: PlaneMesh = PlaneMesh.new()
	patch.size = Vector2(1.91, 2.28)
	contact_shadow.mesh = patch
	contact_shadow.position = Vector3(0.0, 0.021, -0.25)
	contact_shadow.material_override = material
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact_shadow)


func reset() -> void:
	recoil.clear()
	placed = false
	hide()
	if animator != null:
		animator.stop()


func sync(at: Vector3, direction: Vector2, clip: StringName, progress: float, light: float, color: Color, clock: float, overlay: Material, delta: float) -> void:
	position = at
	var yaw: float = atan2(direction.x, direction.y)
	rotation.y = yaw if not placed else rotate_toward(rotation.y, yaw, delta * 11.0)
	placed = true
	contact_shadow.visible = at.y < 0.009
	show()
	if animator != null and animator.has_animation(clip):
		var animation: Animation = animator.get_animation(clip)
		if animator.current_animation != clip:
			var blend: float = 0.0 if animator.current_animation == &"ThroneStill" else 0.16
			animator.play(clip, blend, 0.0)
			animator.advance(0.0)
		animator.seek(animation.length * clampf(progress, 0.0, 0.99999), true)
		animator.advance(delta)
	for item: Node in surfaces:
		var surface: MeshInstance3D = item as MeshInstance3D
		if surface.material_overlay != overlay:
			surface.material_overlay = overlay
	if not magic_parts.is_empty():
		magic_material.set_shader_parameter("clock", clock)
		magic_material.set_shader_parameter("energy", light)
		magic_material.set_shader_parameter("spell_color", color)
		for mote: MeshInstance3D in magic_parts:
			mote.visible = light > 0.015
