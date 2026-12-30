extends Node3D

const GroveLife = preload("res://game/grove_life.gd")
const TRAILS: Texture2D = preload("res://art/environment/grove/terrain/trail-mask.png")
const TERRAIN_SIZE: Vector2 = Vector2(49.28, 27.72)
const MOSS_COLOR: Color = Color("#52634d")
const FERN_COLOR: Color = Color("#31534c")

var cover: ShaderMaterial = ShaderMaterial.new()
var grass_wind: ShaderMaterial = ShaderMaterial.new()
var life: GroveLife
var restored: float = 0.0
var step_at: Vector2 = Vector2(-100.0, -100.0)
var age: float = 1.0


func setup(map_model: Node3D, altar: Vector2, garden: Vector2, portal: Vector2, roots: Vector2, channel: Rect2, clearings: Array[Rect2], crossings: Array[Rect2]) -> void:
	var origin: Vector3 = map_model.global_position
	grass_wind.shader = preload("res://game/grove_grass.gdshader")
	cover.shader = preload("res://game/grove_terrain.gdshader")
	cover.set_shader_parameter("trail_mask", TRAILS)
	cover.set_shader_parameter("silt", preload("res://art/environment/waterworks/materials/floodplain-silt.png"))
	cover.set_shader_parameter("shale", preload("res://art/environment/refuge/canal-bank-schist.png"))
	cover.set_shader_parameter("banks", Vector2(channel.position.x + 0.16, channel.end.x - 0.16))
	cover.set_shader_parameter("shade", _contact_shade(map_model, origin))
	cover.set_shader_parameter("terrain_origin", Vector2(origin.x, origin.z))
	cover.set_shader_parameter("altar_center", altar)
	cover.set_shader_parameter("garden_center", garden)
	cover.set_shader_parameter("portal_center", portal)
	cover.set_shader_parameter("roots_center", roots)
	for floor_node: Node in map_model.find_children("Forest floor*", "MeshInstance3D", true, false):
		var floor_tile: MeshInstance3D = floor_node as MeshInstance3D
		floor_tile.material_override = cover
	for trail: Node in map_model.find_children("Packed trail*", "MeshInstance3D", true, false):
		(trail as MeshInstance3D).hide()
	var plaza: MeshInstance3D = map_model.find_child("Weathered altar plaza*", true, false) as MeshInstance3D
	if plaza != null:
		plaza.hide()
	_add_grass(origin, channel, clearings, map_model, crossings)
	life = GroveLife.new()
	add_child(life)
	life.setup(altar, garden, portal, roots)


func sync(hero: Vector3, remaining: Array[int], altar: bool, portal: bool, delta: float) -> void:
	var at: Vector2 = Vector2(hero.x, hero.z)
	restored = minf(1.0, restored + delta * 0.48) if altar and remaining.max() == -1 else 0.0
	age += delta
	if at.distance_squared_to(step_at) > 0.21:
		step_at = at
		age = 0.0
	cover.set_shader_parameter("footstep", Vector3(step_at.x, step_at.y, minf(age, 1.0)))
	grass_wind.set_shader_parameter("hero", at)
	life.sync(at, remaining, altar, portal, delta)
	cover.set_shader_parameter("progress", Vector4(life.gold, life.cured, restored, life.gateway))
	cover.set_shader_parameter("drained", life.drained)


func _contact_shade(model: Node3D, origin: Vector3) -> ImageTexture:
	var mask: Image = Image.create(512, 288, false, Image.FORMAT_R8)
	var radii: Dictionary[String, int] = {"Forest tree*": 14, "spore-plum-cap*": 15, "roots-split-stump*": 23, "roots-fork*": 12, "greenhouse-pier*": 9, "harvest-altar": 25, "East_Throne_Portal": 20}
	for pattern: String in radii:
		var radius: int = radii[pattern]
		for item: Node in model.find_children(pattern, "Node3D", true, false):
			var offset: Vector3 = (item as Node3D).global_position - origin
			var center: Vector2i = Vector2i((Vector2(offset.x, offset.z) / TERRAIN_SIZE + Vector2.ONE * 0.5) * Vector2(mask.get_size()))
			for y: int in range(maxi(0, center.y - radius), mini(mask.get_height(), center.y + radius + 1)):
				for x: int in range(maxi(0, center.x - radius), mini(mask.get_width(), center.x + radius + 1)):
					var value: float = 1.0 - smoothstep(0.0, float(radius), Vector2i(x, y).distance_to(center))
					mask.set_pixel(x, y, Color(maxf(value, mask.get_pixel(x, y).r), 0.0, 0.0))
	return ImageTexture.create_from_image(mask)


func _add_grass(origin: Vector3, channel: Rect2, clearings: Array[Rect2], model: Node3D, crossings: Array[Rect2]) -> void:
	var atlas: Image = TRAILS.get_image()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 72613
	var points: Array[Transform3D] = []
	var colors: PackedColorArray = []
	var ferns: Array[Transform3D] = []
	var fern_colors: PackedColorArray = []
	for index: int in 2860:
		var uv: Vector2 = Vector2(random.randf_range(0.012, 0.988), random.randf_range(0.015, 0.985))
		var pixel: Vector2i = Vector2i(uv * Vector2(atlas.get_size()))
		var world: Vector2 = Vector2(origin.x, origin.z) + (uv - Vector2.ONE * 0.5) * TERRAIN_SIZE
		if atlas.get_pixelv(pixel).r > 0.068 or channel.has_point(world):
			continue
		var in_clearing: bool = false
		for clearing: Rect2 in clearings:
			if clearing.has_point(world):
				in_clearing = true
				break
		if in_clearing:
			continue
		var size: Vector3 = Vector3(1.0, random.randf_range(0.45, 1.25), 1.0) * random.randf_range(0.72, 1.64)
		var basis: Basis = Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(size)
		var patch: Transform3D = Transform3D(basis, Vector3(world.x, origin.y + 0.015, world.y))
		var tint: Color = FERN_COLOR.lerp(MOSS_COLOR, random.randf_range(0.0, 0.86))
		if index % 13 == 0:
			patch.basis = patch.basis.scaled(Vector3(0.71, 0.72, 0.71))
			ferns.append(patch)
			var leaf: Color = tint.lerp(Color("#683b37"), 0.76) if index % 65 == 0 else tint
			fern_colors.append(leaf.srgb_to_linear().lerp(leaf, 0.17))
		else:
			points.append(patch)
			colors.append(tint)
	for pattern: String in ["Forest tree*", "spore-plum-cap*", "roots-split-stump*", "greenhouse-planter*", "roots-fork*"]:
		for item: Node in model.find_children(pattern, "Node3D", true, false):
			var center: Vector3 = (item as Node3D).global_position
			var planter: bool = pattern == "greenhouse-planter*"
			var tree: bool = pattern == "Forest tree*"
			for clump: int in (12 if planter else (3 if tree else 5)):
				var offset: Vector2 = Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.23, 0.59 if tree else 0.86)
				var spot: Vector3 = Vector3(center.x + offset.x, origin.y + 0.015, center.z + offset.y)
				if planter:
					spot = (item as Node3D).to_global(Vector3(random.randf_range(-0.88, 0.88), 0.36, offset.y * 0.23))
				var scale_factor: float = random.randf_range(0.65, 1.02 if tree else 1.4)
				ferns.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * scale_factor), spot))
				fern_colors.append(Color("#2b1d1b") if (clump == 1 and not tree) or (planter and clump % 4 == 0) else Color("#1c2a23").lerp(Color("#364430"), random.randf()))
	_add_litter(origin, atlas, random, channel)
	_add_banks(origin, channel, random, points, colors, crossings)
	_scatter(_grass_mesh(false), points, colors)
	_scatter(_grass_mesh(true), ferns, fern_colors)


func _add_litter(origin: Vector3, atlas: Image, random: RandomNumberGenerator, channel: Rect2) -> void:
	var blade: SurfaceTool = SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 6:
		var angle: float = random.randf() * TAU
		var axis: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var across: Vector3 = axis.cross(Vector3.UP) * 0.041
		var start: Vector3 = axis * random.randf_range(0.01, 0.23)
		var mid: Vector3 = start + axis * 0.057
		var tip: Vector3 = start + axis * 0.143 + Vector3.UP * 0.012
		for vertex: Vector3 in [start, mid + across, tip, tip, mid - across, start]:
			blade.set_normal(Vector3.UP)
			blade.add_vertex(vertex)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	blade.set_material(material)
	var places: Array[Transform3D] = []
	var palette: PackedColorArray = []
	for i: int in 1110:
		var uv: Vector2 = Vector2(random.randf(), random.randf())
		var route: float = atlas.get_pixelv(Vector2i(uv * Vector2(atlas.get_size() - Vector2i.ONE))).r
		if (route < 0.02 or route > 0.83) and i % 11 != 0:
			continue
		var at: Vector2 = Vector2(origin.x, origin.z) + (uv - Vector2.ONE * 0.5) * TERRAIN_SIZE
		if channel.has_point(at):
			continue
		var size: float = random.randf_range(0.39, 0.77)
		places.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, 0.009, at.y)))
		palette.append(Color("#70473c").lerp(Color("#af7045"), random.randf()))
	_scatter(blade.commit(), places, palette)


func _add_banks(origin: Vector3, channel: Rect2, random: RandomNumberGenerator, reeds: Array[Transform3D], colors: PackedColorArray, crossings: Array[Rect2]) -> void:
	var stones: Array[Transform3D] = []
	var hues: PackedColorArray = []
	var rock: SphereMesh = SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 3
	var arrays: Array = rock.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in vertices.size():
		var vertex: Vector3 = vertices[index]
		vertex.y = minf(vertex.y, 0.35) + vertex.x * 0.21
		vertices[index] = vertex * (1.0 + 0.13 * sin(vertex.x * 11.0 + vertex.z * 7.0))
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var boulder: ArrayMesh = ArrayMesh.new()
	boulder.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.93
	boulder.surface_set_material(0, material)
	for side: float in [-1.0, 1.0]:
		var edge: float = channel.get_center().x + side * (channel.size.x * 0.5 - 0.16)
		for index: int in 156:
			var z: float = random.randf_range(channel.position.y, channel.end.y)
			var on_bridge: bool = false
			for bridge: Rect2 in crossings:
				if absf(z - bridge.get_center().y) < bridge.size.y * 0.5 + 0.21:
					on_bridge = true
					break
			if on_bridge:
				continue
			var distance: float = sin(z * 2.75) * 0.13 + random.randf_range(-0.16, 0.26)
			var anchor: Vector3 = Vector3(edge + side * distance, origin.y - 0.074, z)
			var size: float = random.randf_range(0.23, 0.77)
			var basis: Basis = Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * 0.69, size * 1.19))
			stones.append(Transform3D(basis, anchor))
			hues.append(Color("#131718").lerp(Color("#313324"), random.randf()))
			if index % 3 == 0:
				for blade: int in 5:
					var cluster: Vector3 = anchor + Vector3(side * random.randf_range(0.08, 0.33), 0.06, random.randf_range(-0.15, 0.15))
					var stalk: Basis = Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(1.3, random.randf_range(1.22, 3.4), 1.3))
					reeds.append(Transform3D(stalk, cluster))
					colors.append(Color("#393d24").lerp(Color("#1c291e"), random.randf()))
	_scatter(boulder, stones, hues)


func _scatter(geometry: Mesh, points: Array[Transform3D], colors: PackedColorArray) -> void:
	var groups: Dictionary[Vector2i, Array] = {}
	for index: int in points.size():
		var at: Vector3 = points[index].origin
		var cell: Vector2i = Vector2i(floori(at.x / 9.0), floori(at.z / 9.0))
		if not groups.has(cell):
			groups[cell] = []
		groups[cell].append(index)
	for indices: Array in groups.values():
		var grass: MultiMesh = MultiMesh.new()
		grass.transform_format = MultiMesh.TRANSFORM_3D
		grass.use_colors = true
		grass.mesh = geometry
		grass.instance_count = indices.size()
		for i: int in indices.size():
			grass.set_instance_transform(i, points[indices[i]])
			grass.set_instance_color(i, colors[indices[i]])
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.multimesh = grass
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)


func _grass_mesh(fern: bool) -> ArrayMesh:
	var blade: SurfaceTool = SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in (7 if fern else 4):
		var angle: float = index * 2.4
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var width: Vector3 = Vector3(-direction.z, 0.0, direction.x) * 0.026
		var base: Vector3 = direction * (0.025 + index * 0.017)
		var tip: Vector3 = base + direction * 0.08 + Vector3.UP * (0.13 + index * 0.019)
		var vertices: PackedVector3Array = [base - width, base + width, tip]
		if fern:
			var left: Vector3 = base
			var right: Vector3 = base
			var middle: Vector3 = base
			for segment: int in range(1, 6):
				var t: float = segment * 0.2
				var next: Vector3 = base + direction * (0.32 * t) + Vector3.UP * ((0.15 + index * 0.013) * t + sin(t * PI) * 0.17)
				var spread: Vector3 = width * sin(t * PI) * 2.43
				var fold: Vector3 = Vector3.DOWN * spread.length() * 0.48
				var a: Vector3 = next - spread + fold
				var b: Vector3 = next + spread + fold
				vertices = [left, a, middle, a, next, middle, middle, b, right, middle, next, b]
				for i: int in vertices.size():
					var side: float = -1.0 if i < 6 else 1.0
					var ridge: float = 1.17 if vertices[i] == middle or vertices[i] == next else 0.74
					var tone: float = ridge * (0.53 + t * 0.58)
					blade.set_color(Color(tone, tone, tone))
					blade.set_normal((Vector3.UP + width.normalized() * 0.47 * side + direction * (t - 0.52)).normalized())
					blade.add_vertex(vertices[i])
				left = a
				right = b
				middle = next
		else:
			for vertex: Vector3 in vertices:
				blade.set_normal(Vector3.UP)
				blade.add_vertex(vertex)
	blade.set_material(grass_wind)
	return blade.commit()
