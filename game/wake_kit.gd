extends Node3D

const Map = preload("res://game/wake_map.gd")
const Form = preload("res://game/wake_form.gd")
const Region = Map.Region
const Site = Map.Site
const MASONRY: Shader = preload("res://game/wake_masonry.gdshader")
const PAVING: Shader = preload("res://game/wake_paving.gdshader")
const WATER: Shader = preload("res://game/wake_depths.gdshader")
const GLOW: Shader = preload("res://game/wake_light.gdshader")
const SKIN: Shader = preload("res://game/wake_model.gdshader")
const ROCK: Texture2D = preload("res://art/environment/refuge/canal-bank-schist.png")
const STONE: Texture2D = preload("res://art/environment/refuge/canal-flagstone.png")
const OAK: Texture2D = preload("res://art/environment/refuge/aged-oak-boards.png")
const UP: Vector3 = Vector3.UP
const X: Vector3 = Vector3.RIGHT
const Z: Vector3 = Vector3.BACK
const BRONZE: Color = Color("#93633b")
const TRIM: Color = Color("#d1a462")
const IRON: Color = Color("#302f39")
const WOOD: Color = Color("#835239")
const FLAME: Color = Color("#ffb64610")
const COAST: int = 1 << 14
const LAMPS: int = 7
const MODELS: String = "res://art/models/in-the-wake/%s.glb"


class Lamp:
	var pos: Vector3
	var color: Color
	var power: float
	var reach: float
	var distance: float = 0.0


var map: Map
var region: Region
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var clock: float
var contact: ShaderMaterial = ShaderMaterial.new()
var main: ShaderMaterial = ShaderMaterial.new()
var sea: ShaderMaterial = ShaderMaterial.new()
var grain: ImageTexture
var slab: Color
var curb: Color
var waterline: float
var lamps: Array[Lamp] = []
var lights: Array[OmniLight3D] = []
var nearest: Array[Lamp] = []
var light_origin: Vector3 = Vector3.INF
var roadways: Array[Node3D] = []
var barriers: Array[Node3D] = []
var seals: Array[Node3D] = []
var skins: Array[ShaderMaterial] = []
var floors: Array[ShaderMaterial] = []
var vfx: Array[ShaderMaterial] = []
var cache: Dictionary[String, PackedScene] = {}
var _pending: Array[String] = []
var reflection: SubViewport
var glass_eye: Camera3D
var last_eye: Vector3 = Vector3.INF
var reflect_wait: float = 0.0
var breeze: CPUParticles3D
var static_halos: Form = Form.new()
var static_rays: Form = Form.new()


func prepare(layout: Map, light: DirectionalLight3D, environment: Environment) -> void:
	map = layout
	region = map.region
	_request_models()
	contact.shader = preload("res://game/wake_contact.gdshader")
	rng.seed = 184096 + region * 17819 + map.map_seed
	slab = [Color("#54566a"),Color("#534646"),Color("#484361")][region]
	curb = [Color("#858396"),Color("#75645b"),Color("#8e869f")][region]
	waterline = [-1.76,-4.56,-1.34][region]
	light.rotation_degrees = [Vector3(-47, -38, 0), Vector3(-43, -32, 0), Vector3(-51, -32, 0)][region]
	light.light_color = [Color("#f2e7d6"), Color("#dceaff"), Color("#d8e3ff")][region]
	light.light_energy = [0.76, 0.89, 0.81][region]
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 51.0
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = [Color("#23374c"),Color("#251117"),Color("#21223d")][region]
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = [Color("#8194b8"), Color("#9785ab"), Color("#8187b2")][region]
	environment.ambient_light_energy = [0.46, 0.40, 0.46][region]
	_bounce_light(environment)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 267178
	noise.frequency = 0.031
	noise.fractal_octaves = 5
	var cloud: Image = noise.get_seamless_image(342,342)
	cloud.generate_mipmaps()
	grain = ImageTexture.create_from_image(cloud)
	main.shader = MASONRY
	main.set_shader_parameter("schist",ROCK)
	main.set_shader_parameter("blocks",STONE)
	main.set_shader_parameter("noise_tex",grain)
	main.set_shader_parameter("abyss",environment.background_color)
	main.set_shader_parameter("deep",-waterline+0.58)
	for mode: int in 4:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = GLOW
		material.set_shader_parameter("noise_tex",grain)
		material.set_shader_parameter("effect",mode)
		vfx.append(material)
	_depths()
	for index: int in LAMPS:
		var bulb: OmniLight3D = OmniLight3D.new()
		bulb.omni_attenuation = 1.36
		bulb.shadow_enabled = false
		bulb.light_specular = 0.74
		add_child(bulb)
		lights.append(bulb)


func _depths() -> void:
	sea.shader = WATER
	sea.set_shader_parameter("region",region)
	sea.set_shader_parameter("noise_tex",grain)
	var tide: Form = Form.new()
	var level: Vector3 = UP*waterline
	tide.face(level+Vector3(-49,0,-49),level+Vector3(229,0,-49),level+Vector3(229,0,214),level+Vector3(-49,0,214),Color.WHITE)
	tide.attach(self,sea,"Depths",false)
	if region == Region.KILNS or DisplayServer.get_name() == "headless":
		return
	reflection = SubViewport.new()
	reflection.name = "StillWater"
	reflection.size = Vector2i(544,306)
	reflection.render_target_update_mode = SubViewport.UPDATE_DISABLED
	reflection.handle_input_locally = false
	reflection.gui_disable_input = true
	reflection.positional_shadow_atlas_size = 0
	reflection.world_3d = get_world_3d()
	add_child(reflection)
	glass_eye = Camera3D.new()
	glass_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	glass_eye.cull_mask = COAST
	glass_eye.far = 69.0
	reflection.add_child(glass_eye)
	glass_eye.current = true
	sea.set_shader_parameter("mirror",reflection.get_texture())
	sea.set_shader_parameter("reflected",0.86)


func _bounce_light(environment: Environment) -> void:
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-19, 147, 0)
	rim.light_color = [Color("#ffdd9e"), Color("#ff9941"), Color("#ae9aff")][region]
	rim.light_energy = [0.43, 0.71, 0.54][region]
	add_child(rim)
	var sky: Sky = Sky.new()
	var gradient: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	gradient.sky_top_color = [Color("#33527b"), Color("#3b588b"), Color("#282955")][region]
	gradient.sky_horizon_color = [Color("#b2bac9"), Color("#dbab80"), Color("#9598ce")][region]
	gradient.ground_horizon_color = [Color("#39556c"), Color("#775454"), Color("#5b477c")][region]
	gradient.ground_bottom_color = Color("#201824")
	gradient.sun_angle_max = 8.0
	sky.sky_material = gradient
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.sky = sky
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.05
	environment.adjustment_contrast = 1.035


func reflect_scene(eye: Camera3D, delta: float) -> void:
	if glass_eye == null or not visible:
		return
	reflect_wait -= delta
	if reflect_wait > 0.0 and last_eye.distance_squared_to(eye.position) < 0.04 and absf(eye.size-glass_eye.size)<0.075:
		return
	last_eye = eye.position
	reflect_wait = 0.20
	glass_eye.size = eye.size
	var point: Vector3 = eye.global_position
	point.y = waterline*2.0-point.y
	var dir: Vector3 = -eye.global_basis.z
	dir.y = -dir.y
	glass_eye.look_at_from_position(point,point+dir)
	reflection.render_target_update_mode = SubViewport.UPDATE_ONCE


func ground_shadows() -> void:
	var resolution: Vector2i = Vector2i(1050, 858)
	var scale: float = resolution.x / Map.BOUNDS.size.x
	var viewport: Rect2i = Rect2i(Vector2i.ZERO,resolution)
	var density: PackedByteArray = PackedByteArray()
	density.resize(resolution.x * resolution.y)
	for solid: Vector3 in map.solids:
		var center: Vector2 = Vector2(solid.x,solid.y) * scale
		var radius: float = solid.z * scale
		var reach: float = radius + 5.7 + minf(0.82 * radius, 11.0)
		var box: Rect2i = Rect2i(Vector2i(center.floor()),Vector2i.ONE).grow(ceili(reach)).intersection(viewport)
		for y: int in range(box.position.y,box.end.y):
			var dy: float = y+0.5-center.y
			for x: int in range(box.position.x,box.end.x):
				var dx: float = x+0.5-center.x
				var shade: float = 1.0-smoothstep(radius*0.49,reach,sqrt(dx*dx+dy*dy))
				var index: int = y * resolution.x + x
				density[index] = maxi(density[index],roundi(shade*255.0))
	var field: Image = Image.create_from_data(resolution.x,resolution.y,false,Image.FORMAT_L8,density)
	field.generate_mipmaps()
	var contact: Texture2D = ImageTexture.create_from_image(field)
	for shader: ShaderMaterial in floors:
		shader.set_shader_parameter("contact_tex",contact)
		shader.set_shader_parameter("field_span",Vector2(resolution) * (Map.SCALE/scale))


func floor_material(site: int, road: Map.Road = null) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = PAVING
	material.set_shader_parameter("stone",ROCK)
	material.set_shader_parameter("blocks",STONE)
	material.set_shader_parameter("timber",OAK)
	material.set_shader_parameter("noise_tex",grain)
	material.set_shader_parameter("region",region)
	material.set_shader_parameter("is_road",road != null)
	if road != null:
		material.set_shader_parameter("span",road.half * Map.SCALE)
		material.set_shader_parameter("deck",road.deck)
	else:
		var areas: PackedVector4Array = PackedVector4Array()
		for index: int in map.places.size():
			var base: Map.Plaza = map.places[index]
			if base.land == site:
				areas.append(Vector4(base.center.x * Map.SCALE, base.center.y * Map.SCALE, base.size.x * Map.SCALE, float(index)))
		material.set_shader_parameter("count", areas.size())
		areas.resize(12)
		material.set_shader_parameter("areas", areas)
	floors.append(material)
	return material


func masonry(batch: Form, label: String, parent: Node3D = self, shadows: bool = true) -> MeshInstance3D:
	if batch.vertices.is_empty():
		return null
	var piece: MeshInstance3D = batch.attach(parent,main,label,shadows)
	piece.layers |= COAST
	return piece


func _request_models() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var prefix: String = "%02d" % (4 + region)
	for file: String in ResourceLoader.list_directory(MODELS.get_base_dir()):
		if not file.begins_with(prefix) or file.get_extension() != "glb":
			continue
		var key: String = file.get_basename()
		if ResourceLoader.load_threaded_request(MODELS % key, "PackedScene") == OK:
			_pending.append(key)


func finish_loading() -> void:
	while not _pending.is_empty():
		resource(_pending.back())


func resource(key: String) -> PackedScene:
	if key in _pending:
		_pending.erase(key)
		var loaded: PackedScene = ResourceLoader.load_threaded_get(MODELS % key) as PackedScene
		if loaded != null:
			cache[key] = loaded
	if not cache.has(key):
		cache[key] = load(MODELS % key) as PackedScene
	return cache[key]


static func dress(mesh: MeshInstance3D, power: float, hue: Color = Color.WHITE) -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	for index: int in mesh.mesh.get_surface_count():
		var old: StandardMaterial3D = mesh.mesh.surface_get_material(index) as StandardMaterial3D
		if old == null or old.albedo_texture == null:
			continue
		var shader: ShaderMaterial = ShaderMaterial.new()
		shader.shader = SKIN
		shader.set_shader_parameter("surface",old.albedo_texture)
		shader.set_shader_parameter("gloss",old.roughness)
		shader.set_shader_parameter("metal",old.metallic)
		shader.set_shader_parameter("tint",hue)
		if old.emission_texture != null:
			shader.set_shader_parameter("hot",old.emission_texture)
			shader.set_shader_parameter("fire",1.3+power*0.7)
		shader.set_shader_parameter("local_light",power)
		mesh.set_surface_override_material(index,shader)
		materials.append(shader)
	return materials


func model(key: String, pos: Vector3, yaw: float = 0.0, size: float = 1.0, power: float = 0.14, parent: Node3D = self) -> Node3D:
	var scene: Node3D = resource(key).instantiate() as Node3D
	parent.add_child(scene)
	scene.position = pos
	scene.rotation.y = yaw
	scene.scale = Vector3.ONE*size
	for child: Node in scene.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D = child as MeshInstance3D
		mesh.layers |= COAST
		skins.append_array(dress(mesh,power))
	return scene


func mechanism(mode: int) -> ShaderMaterial:
	var material: ShaderMaterial = skins.back()
	material.set_shader_parameter("mechanism",mode)
	return material


func light_at(pos: Vector3, color: Color, power: float, reach: float) -> void:
	var source: Lamp = Lamp.new()
	source.pos = pos
	source.color = color
	source.power = power
	source.reach = reach
	lamps.append(source)


func halo(pos: Vector3, radius: float, tint: Color, batch: Form = static_halos) -> void:
	var up: Vector3 = Vector3(0,0.64,-0.77) * radius
	var side: Vector3 = X*radius
	batch.panel(pos-side+up,pos+side+up,pos+side-up,pos-side-up,tint)


func ray(pos: Vector3, shift: Vector3, width: float, color: Color) -> void:
	var edge: Vector3 = (Vector3(0.0,0.77,0.64).cross(shift)).normalized()*width
	static_rays.panel(pos+shift-edge*0.44,pos+shift+edge*0.44,pos+edge,pos-edge,color)


func lantern(batch: Form, point: Vector3, size: float = 1.0, lit: bool = true) -> void:
	if lit:
		for source: Lamp in lamps:
			if point.distance_squared_to(source.pos)<4.41:
				return
	var base: Vector3 = point+UP*size*0.46
	batch.rod(point,base,0.124*size,0.094*size,IRON,6)
	batch.rod(base-UP*size*0.11,base,0.112*size,0.242*size,BRONZE,6,true)
	var crown: Vector3 = base+UP*size*0.43
	batch.rod(base,crown,0.131*size,0.157*size,FLAME,6,true)
	for i: int in 4:
		var arm: Vector3 = X.rotated(UP,PI*0.5*i+0.74)*0.188*size
		batch.rod(base+arm*0.82,crown+arm,0.021*size,0.019*size,BRONZE,4)
	batch.rod(crown,crown+UP*size*0.22,0.267*size,0.036*size,BRONZE,6,true)
	batch.rod(crown+UP*size*0.21,crown+UP*size*0.37,0.078*size,0.007*size,TRIM,5)
	if lit:
		var flame: Vector3 = base.lerp(crown,0.48)
		halo(flame+Vector3(0,0.156,0.188)*size,1.31*size,Color("#ff923b88"))
		light_at(flame+UP*0.12,Color("#ffac57"),2.28*size,4.44*size)


func _rank(a: Lamp, b: Lamp) -> bool:
	return a.distance < b.distance


func _illuminate(at: Vector3) -> void:
	if light_origin.distance_squared_to(at) > 0.61:
		light_origin = at
		for source: Lamp in lamps:
			source.distance = source.pos.distance_squared_to(at) / (source.reach*0.24+0.9)
		lamps.sort_custom(_rank)
		nearest = lamps.slice(0, LAMPS)
		var ribbons: PackedVector3Array = PackedVector3Array()
		for item: Lamp in nearest:
			var weight: float = 0.6 if item.color.r > item.color.b else 0.0
			ribbons.append(Vector3(item.pos.x, item.pos.z + 0.839*(item.pos.y-waterline), weight))
		ribbons.resize(8)
		sea.set_shader_parameter("lamps",ribbons)
	for index: int in lights.size():
		var lamp: OmniLight3D = lights[index]
		if index >= nearest.size():
			lamp.visible = false
			continue
		var source: Lamp = nearest[index]
		lamp.visible = true
		lamp.position = source.pos
		lamp.omni_range = source.reach
		lamp.light_color = source.color
		lamp.light_energy = source.power * (1.0+0.068*sin(clock*7.1+source.pos.x*5.39)+0.048*cos(clock*4.85+source.pos.z))


func weather() -> void:
	if not static_halos.vertices.is_empty():
		static_halos.attach(self,vfx[0],"Firelight",false)
	if not static_rays.vertices.is_empty():
		static_rays.attach(self,vfx[1],"Shafts",false)
	breeze = CPUParticles3D.new()
	breeze.name = "Embers" if region == Region.KILNS else "Rain"
	breeze.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	breeze.emission_box_extents = Vector3(18,3,14)
	breeze.amount = [442,284,678][region]
	breeze.lifetime = 1.6
	breeze.preprocess = 1.6
	breeze.randomness = 0.27
	var ember: bool = region == Region.KILNS
	breeze.direction = Vector3(0.32,1,0) if ember else Vector3(-0.15,-1,0)
	breeze.spread = 27.0 if ember else 3.7
	breeze.gravity = Vector3(0.76,1.12,-0.83) if ember else Vector3(-0.71,-3.0,0)
	breeze.initial_velocity_min = 1.17 if ember else 7.72
	breeze.initial_velocity_max = 3.01 if ember else 12.21
	breeze.scale_amount_min = 0.49
	breeze.scale_amount_max = 1.31
	breeze.particle_flag_align_y = true
	var flake: QuadMesh = QuadMesh.new()
	flake.size = Vector2(0.041,0.072) if ember else Vector2(0.019,0.38)
	var shine: StandardMaterial3D = StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	shine.albedo_color = [Color("#99cfff4a"),Color("#ff9138db"),Color("#c1ddff61")][region]
	flake.material = shine
	breeze.mesh = flake
	breeze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(breeze)


func advance(at: Vector2, elapsed: float) -> void:
	clock = elapsed
	var hero: Vector3 = Map.world(at,0.93)
	_illuminate(hero)
	breeze.position = hero + UP * (-1.71 if region == Region.KILNS else 6.29)
	sea.set_shader_parameter("clock",clock)
	main.set_shader_parameter("hero",hero)
	main.set_shader_parameter("clock",clock)
	for shader: ShaderMaterial in skins:
		shader.set_shader_parameter("hero",hero)
	for shader: ShaderMaterial in floors:
		shader.set_shader_parameter("clock",clock)
		if region == Region.KILNS:
			shader.set_shader_parameter("charge",1.0 if map.first and map.second else 0.0)
	for shader: ShaderMaterial in vfx:
		shader.set_shader_parameter("clock",clock)
	for index: int in map.roads.size():
		var road: Map.Road = map.roads[index]
		var open: bool = map.opened(road.gate) and (not map.sealed or road.gate != Map.Gate.FINAL)
		roadways[index].visible = open
		barriers[index].visible = not open
		if index < seals.size():
			seals[index].visible = map.sealed and road.gate == Map.Gate.FINAL
