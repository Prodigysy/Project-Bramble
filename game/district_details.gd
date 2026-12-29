extends RefCounted

const Form = preload("res://game/cradle_mesh.gd")
const COPPER: Color = Color("#a16e41")
const GOLD: Color = Color("#deb46a")
const IRON: Color = Color("#304143")
const PATINA: Color = Color("#568171")
const INK: Color = Color("#1a2628")
const FIRE: Color = Color("#ffcf6a")
const ICE: Color = Color("#74e0ce")

enum Glow { FLOOR, LIGHT, MOTE }

var form: Form = Form.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var finish: ShaderMaterial = ShaderMaterial.new()
var glow: ShaderMaterial = ShaderMaterial.new()
var centres: PackedVector3Array = PackedVector3Array()
var colours: PackedColorArray = PackedColorArray()
var styles: PackedVector2Array = PackedVector2Array()


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	finish.shader = preload("res://game/district_finish.gdshader")
	finish.set_shader_parameter(&"grain", preload("res://art/environment/refuge/canal-bank-schist.png"))
	glow.shader = preload("res://game/district_glow.gdshader")


func glow_at(pos: Vector3, radius: float, tint: Color, strength: float, kind: Glow = Glow.LIGHT) -> void:
	centres.append(pos)
	colours.append(Color(tint, strength))
	styles.append(Vector2(radius, float(kind)))


func glade(pos: Vector3, radius: Vector2, tint: Color, count: int) -> void:
	for i: int in count:
		var step: Vector2 = Vector2.RIGHT.rotated(rng.randf() * TAU) * radius * sqrt(rng.randf())
		var spot: Vector3 = pos + Vector3(step.x, rng.randf_range(0.06, 0.6), step.y)
		glow_at(spot, rng.randf_range(0.041, 0.089), tint, rng.randf_range(0.57, 0.94), Glow.MOTE)


func finish_group(parent: Node3D, label: String) -> void:
	if not form.vertices.is_empty():
		form.attach(parent, finish, label, false)
		form = Form.new()
	if centres.is_empty():
		return
	var quads: SurfaceTool = SurfaceTool.new()
	quads.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in centres.size():
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			quads.set_color(colours[i])
			quads.set_uv(corner)
			quads.set_uv2(styles[i])
			quads.add_vertex(centres[i])
		for index: int in [0, 1, 2, 0, 2, 3]:
			quads.add_index(i * 4 + index)
	var sprite: MeshInstance3D = MeshInstance3D.new()
	sprite.name = label + "Glow"
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.material_override = glow
	sprite.mesh = quads.commit()
	sprite.extra_cull_margin = 3.2
	parent.add_child(sprite)
	centres.clear()
	colours.clear()
	styles.clear()


func lamp(foot: Vector3, height: float, tint: Color, width: float = 1.0) -> void:
	var head: Vector3 = foot + Vector3.UP * height
	var hub: Vector3 = head - Vector3.UP * 0.24 * width
	form.rod(foot, hub, 0.103 * width, 0.052 * width, IRON, 8)
	form.rod(foot, foot + Vector3.UP * 0.14, 0.176 * width, 0.154 * width, COPPER, 8, true)
	form.rod(hub - Vector3.UP * 0.18 * width, hub, 0.072 * width, 0.212 * width, COPPER, 8, true)
	form.ellipsoid(head, Vector3(0.141, 0.246, 0.141) * width, Color(tint.lerp(Color.WHITE, 0.45), 0.04), 8, 5)
	for i: int in 4:
		var edge: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, PI * (float(i) * 0.5 + 0.25)) * width
		var point: Vector3 = head + edge * 0.206
		form.tube([hub + edge * 0.145, point, head + edge * 0.137 + Vector3.UP * 0.24 * width],
			[0.032 * width, 0.021 * width, 0.026 * width], IRON, 4)
		form.blade(point - Vector3.UP * 0.091, point, point + Vector3.UP * 0.08, edge * 0.035, GOLD)
	var lid: Vector3 = head + Vector3.UP * 0.22 * width
	form.rod(lid, lid + Vector3.UP * 0.14 * width, 0.207 * width, 0.057 * width, PATINA, 8, true)
	form.hoop(lid, Vector3.UP, 0.193 * width, 0.022 * width, GOLD, 12, 4)
	form.rod(lid + Vector3.UP * 0.105 * width, lid + Vector3.UP * 0.32 * width, 0.064 * width, 0.005, GOLD, 6)
	glow_at(head, 0.97 * width, tint, 0.54)
	glow_at(foot + Vector3.UP * 0.045, 1.85 * width, tint, 0.205, Glow.FLOOR)


func foliage(at: Vector3, size: float, low: Color, high: Color, leaves: int) -> void:
	var twist: float = rng.randf() * TAU
	for i: int in leaves:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, twist + float(i) * 2.4)
		var length: float = rng.randf_range(0.48, 1.0) * size
		var tilt: float = rng.randf_range(0.2, 1.0)
		var middle: Vector3 = at + (ray * tilt * 0.55 + Vector3.UP * 0.56) * length
		var tip: Vector3 = at + (ray * tilt + Vector3.UP * (1.1 - tilt * 0.85)) * length
		form.blade(at, middle, tip, ray.cross(Vector3.UP) * length * 0.103, low.lerp(high, rng.randf()))
