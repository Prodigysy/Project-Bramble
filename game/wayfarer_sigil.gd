extends Node3D

const GROUND: Shader = preload("res://game/wayfarer_sigil.gdshader")


static func grove_lift(point: Vector2, altar: Vector2, bridges: Array) -> float:
	for bridge: Rect2 in bridges:
		if bridge.grow(18.0).has_point(point):
			return 0.20
	return (1.0 - smoothstep(55.0, 96.0, point.distance_to(altar))) * 0.29


static func attach(parent: Node3D, in_refuge: bool = false) -> Node3D:
	var anchor: Node3D = Node3D.new()
	anchor.name = "Wayfarer"
	parent.add_child(anchor)
	var mark: MeshInstance3D = MeshInstance3D.new()
	var disc: PlaneMesh = PlaneMesh.new()
	disc.size = Vector2.ONE * (1.68 if in_refuge else 1.39)
	var enamel: ShaderMaterial = ShaderMaterial.new()
	enamel.shader = GROUND
	enamel.set_shader_parameter("intensity", 1.20 if in_refuge else 0.94)
	disc.material = enamel
	mark.mesh = disc
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position.y = 0.049
	anchor.add_child(mark)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("#d9fff6")
	light.light_energy = 1.24 if in_refuge else 1.05
	light.omni_range = 2.42
	light.omni_attenuation = 1.55
	light.light_specular = 0.21
	light.position = Vector3(0.16, 1.89, 0.73)
	anchor.add_child(light)
	return anchor
