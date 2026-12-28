extends MeshInstance3D

const STROKE: Shader = preload("res://game/witness_ribbon.gdshader")

var rig: Skeleton3D
var joint: int
var end: Vector3
var brush: ShaderMaterial = ShaderMaterial.new()
var strip: ImmediateMesh = ImmediateMesh.new()
var points: PackedVector3Array = []
var roots: PackedVector3Array = []
var stamps: PackedFloat32Array = []
var lifetime: float
var time: float = 0.0
var active: bool = false


func setup(skeleton: Skeleton3D, bone: StringName, edge: Vector3, short: bool) -> void:
	rig = skeleton
	joint = rig.find_bone(bone)
	end = edge
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = strip
	brush.shader = STROKE
	brush.render_priority = 3
	lifetime = 0.117 if short else 0.158
	brush.set_shader_parameter(&"ink", Color("#593849") if short else Color("#945730"))
	brush.set_shader_parameter(&"highlight", Color("#dec6ca") if short else Color("#f3d09c"))
	rig.skeleton_updated.connect(_sample)
	visibility_changed.connect(_clear)


func _clear() -> void:
	if not stamps.is_empty():
		stamps.clear()
		roots.clear()
		points.clear()
		strip.clear_surfaces()


func _sample() -> void:
	if not is_visible_in_tree() or not can_process() or (not active and stamps.is_empty()):
		return
	time += minf(get_process_delta_time(), 0.1)
	while not stamps.is_empty() and time - stamps[0] > lifetime:
		roots.remove_at(0)
		points.remove_at(0)
		stamps.remove_at(0)
	if active:
		var hand: Transform3D = rig.global_transform * rig.get_bone_global_pose(joint)
		var point: Vector3 = hand * end
		if not points.is_empty() and point.distance_squared_to(points[-1]) > 3.8:
			_clear()
		roots.append(hand.origin.lerp(point, 0.20))
		points.append(hand.origin.lerp(point, 1.04))
		stamps.append(time)
	strip.clear_surfaces()
	if points.size() < 2:
		return
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, brush)
	for i: int in points.size() - 1:
		var before: int = maxi(0, i - 1)
		var after: int = mini(points.size() - 1, i + 2)
		var steps: int = clampi(ceili(points[i].distance_to(points[i + 1]) * 6.0), 1, 6)
		for j: int in steps:
			var t: float = float(j) / steps
			var stamp: float = lerpf(stamps[i], stamps[i + 1], t)
			var root: Vector3 = roots[i].cubic_interpolate(roots[i + 1], roots[before], roots[after], t)
			var point: Vector3 = points[i].cubic_interpolate(points[i + 1], points[before], points[after], t)
			_slice(root, point, stamp)
	_slice(roots[-1], points[-1], stamps[-1])
	strip.surface_end()


func _slice(root: Vector3, point: Vector3, stamp: float) -> void:
	var age: float = (time - stamp) / lifetime
	var fade: float = smoothstep(0.0, 0.038, stamp - stamps[0])
	age = lerpf(1.0, age, fade)
	strip.surface_set_uv(Vector2(age, 0.0))
	strip.surface_add_vertex(root)
	strip.surface_set_uv(Vector2(age, 1.0))
	strip.surface_add_vertex(point)
