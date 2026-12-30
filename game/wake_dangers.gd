extends RefCounted

enum Shape { DISK, LANE, FAN, RING }

const Combat = preload("res://game/bramble.gd")
const Kit = preload("res://game/wake_kit.gd")
const Map = Kit.Map
const WARN: Shader = preload("res://game/wake_warning.gdshader")
const DANGER: Color = Color("#ff522d")
const BELL: Color = Color("#ff6b41")
const FIRE: Color = Color("#ff7b26")
const STARS: Color = Color("#f354a0")
const LIGHT: Color = Color("#75eed2")


class Mark:
	var type: Shape
	var center: Vector2
	var end: Vector2
	var radius: float
	var inner: float
	var half_angle: float
	var windup: float
	var age: float = 0.0
	var lifetime: float
	var damage: float
	var source: String
	var caster: Combat.Enemy
	var fired: bool = false
	var visual: MeshInstance3D
	var material: ShaderMaterial
	var color: Color
	var next_hit: float = 0.0

	func contains(point: Vector2) -> bool:
		if type == Shape.LANE:
			return Geometry2D.get_closest_point_to_segment(point,center,end).distance_squared_to(point) <= radius*radius
		var distance: float = center.distance_squared_to(point)
		if distance > radius*radius or distance < inner*inner:
			return false
		return type != Shape.FAN or absf((end-center).angle_to(point-center)) <= half_angle


var kit: Kit
var marks: Array[Mark] = []
var clock: float
var geometry: ArrayMesh
var flares: Array[MeshInstance3D] = []
var duration: Array[float] = []


func _init(world: Kit) -> void:
	kit = world
	var tile: Kit.Form = Kit.Form.new()
	tile.panel(Vector3.ZERO,Vector3.RIGHT,Vector3(1,0,1),Vector3.BACK,Color.WHITE)
	geometry = tile.build(null)


func disk(point: Vector2, width: float, delay: float, power: float, label: String, tint: Color, linger: float = 0.0, caster: Combat.Enemy = null) -> void:
	_mark(Shape.DISK,point,point,width,0.0,delay,power,label,tint,linger,caster)


func lane(a: Vector2, b: Vector2, width: float, delay: float, power: float, label: String, tint: Color, caster: Combat.Enemy = null) -> void:
	_mark(Shape.LANE,a,b,width,0.0,delay,power,label,tint,0.0,caster)


func fan(a: Vector2, b: Vector2, reach: float, angle: float, delay: float, power: float, label: String, caster: Combat.Enemy) -> void:
	_mark(Shape.FAN,a,b,reach,deg_to_rad(angle)*0.5,delay,power,label,DANGER,0.0,caster)


func ring(point: Vector2, near: float, far: float, delay: float, power: float, label: String, tint: Color, caster: Combat.Enemy = null) -> void:
	_mark(Shape.RING,point,point,far,near,delay,power,label,tint,0.0,caster)


func _mark(shape: Shape, a: Vector2, b: Vector2, radius: float, extra: float, delay: float, power: float, label: String, tint: Color, linger: float, caster: Combat.Enemy) -> void:
	var entry: Mark = Mark.new()
	entry.type = shape
	entry.center = a
	entry.end = b
	entry.radius = radius
	entry.inner = extra if shape == Shape.RING else 0.0
	entry.half_angle = extra if shape == Shape.FAN else 0.0
	entry.windup = maxf(delay,0.001)
	entry.damage = power
	entry.source = label
	entry.color = tint
	entry.lifetime = linger
	entry.caster = caster
	var outer: Vector2 = Vector2.ONE*(radius+17.0)
	var far: Vector2 = b if shape == Shape.LANE else a
	var corner: Vector2 = a.min(far)-outer
	var extent: Vector2 = (far-a).abs()+outer*2.0
	var shader: ShaderMaterial = ShaderMaterial.new()
	shader.shader = WARN
	shader.set_shader_parameter("shape",shape)
	shader.set_shader_parameter("axis",Vector2.RIGHT if a.is_equal_approx(b) else a.direction_to(b))
	shader.set_shader_parameter("origin",(a-corner)*Map.SCALE)
	shader.set_shader_parameter("bounds",extent*Map.SCALE)
	shader.set_shader_parameter("span",a.distance_to(b)*Map.SCALE)
	shader.set_shader_parameter("radius",radius*Map.SCALE)
	shader.set_shader_parameter("inner",entry.inner*Map.SCALE)
	shader.set_shader_parameter("cone",entry.half_angle)
	shader.set_shader_parameter("tint",tint)
	shader.set_shader_parameter("harmful",power>0.0)
	var plane: MeshInstance3D = MeshInstance3D.new()
	plane.mesh = geometry
	plane.material_override = shader
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.scale = Vector3(extent.x*Map.SCALE,1,extent.y*Map.SCALE)
	plane.position = Map.world(corner,0.128+marks.size()*0.001)
	kit.add_child(plane)
	entry.visual = plane
	entry.material = shader
	marks.append(entry)


func flash(point: Vector2, hue: Color, width: float) -> void:
	var spray: Kit.Form = Kit.Form.new()
	for i: int in 10:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP,TAU*i/10.0+clock)
		var offset: Vector3 = ray*width*kit.rng.randf_range(0.17,0.75)
		var tip: Vector3 = offset+Vector3.UP*kit.rng.randf_range(0.52,1.78)
		spray.blade(offset*0.1,offset*0.61+Vector3.UP*0.24,tip,ray.cross(Vector3.UP)*0.133,Color(hue,0.14))
	var flare: MeshInstance3D = kit.masonry(spray,"Splash",kit,false)
	flare.layers = 1
	flare.position = Map.world(point,0.07)
	flares.append(flare)
	duration.append(0.0)


func advance(game: Combat, dt: float) -> void:
	clock += dt
	for i: int in range(flares.size()-1,-1,-1):
		duration[i] += dt
		var t: float = clampf(duration[i]/0.36,0.0,1.0)
		flares[i].scale = Vector3(0.38+t,0.05+sin(t*PI),0.38+t)
		flares[i].position.y = 0.088+t*t*0.52
		if t >= 1.0:
			flares[i].queue_free()
			flares.remove_at(i)
			duration.remove_at(i)
	for index: int in range(marks.size()-1,-1,-1):
		var entry: Mark = marks[index]
		entry.age += dt
		var after: float = entry.age-entry.windup
		if after > entry.lifetime+0.32 or (not entry.fired and entry.caster != null and entry.caster.hp<=0.0):
			entry.visual.queue_free()
			marks.remove_at(index)
			continue
		entry.material.set_shader_parameter("clock",clock)
		entry.material.set_shader_parameter("progress",minf(1.0,entry.age/entry.windup))
		if after < 0.0:
			continue
		entry.material.set_shader_parameter("persistent",after<entry.lifetime)
		entry.material.set_shader_parameter("blast",clampf((after-entry.lifetime)/0.32,0.0,1.0))
		if not entry.fired and entry.damage>0.0 and entry.radius>60.0:
			flash(entry.center,entry.color,minf(2.42,entry.radius*Map.SCALE))
		if entry.damage>0.0 and (not entry.fired or (after<entry.lifetime and after>=entry.next_hit)) and entry.contains(game.player):
			entry.next_hit = after+0.87
			game._hurt(entry.damage,entry.source)
		entry.fired = true


func clear() -> void:
	for entry: Mark in marks:
		entry.visual.queue_free()
	marks.clear()
	for flare: MeshInstance3D in flares:
		flare.queue_free()
	flares.clear()
	duration.clear()
