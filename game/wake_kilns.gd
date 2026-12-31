extends RefCounted

const Kit = preload("res://game/wake_kit.gd")
const Map = Kit.Map
const Form = Kit.Form
const Site = Map.Site
const GLASS: Shader = preload("res://game/wake_glass.gdshader")
const X: Vector3 = Vector3.RIGHT
const UP: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const HEAT: Color = Color("#ff601d")
const JADE: Color = Color("#38eead")
const GREEN: Color = Color("#4eedb628")

var kit: Kit
var map: Map
var stream: ShaderMaterial = ShaderMaterial.new()
var mechanisms: Array[ShaderMaterial] = []
var falls: Array[Node3D] = []
var lens: Node3D
var shutters: Array[Node3D] = []
var beams: MeshInstance3D
var rotation: Vector3 = Vector3.ZERO
var revealed: float = 0.0
var lift: float = 0.0
var doors: Array[Node3D] = []
var moonlight: MeshInstance3D


func build(scene: Kit) -> void:
	kit = scene
	map = kit.map
	stream.shader = GLASS
	stream.set_shader_parameter("noise_tex",kit.grain)
	_cathedral()
	_ovens()
	_crucibles()
	_runners()
	_frame()
	_stock()
	_gallery()
	_archive_gate()


func _cathedral() -> void:
	var vault: Form = Form.new()
	for i: int in range(-2,3):
		var pos: Vector3 = Vector3(81.1+i*12.37,-4.75,0.12)
		kit.model("05g-gallery",pos,0,1.04,0.12)
		kit.ray(pos+Z*6.92+UP*3.59,Vector3(3.1,14.4,-5.7),2.75,Color("#b2e2f451"))
	for side: int in [-1,1]:
		var x: float = 83.2+side*82.26
		for i: int in 9:
			var pos: Vector3 = Vector3(x,-4.63,12.14+i*12.69)
			kit.model("05g-gallery",pos,-side*PI*0.5,1.02,0.27)
			var column: Vector3 = pos-X*3.6*side-Z*6.21
			vault.column(column,13.4,0.87,kit.slab,Kit.BRONZE)
			vault.rod(column+X*side*1.04,column+UP*10.0+X*side*1.04,0.244,0.237,Kit.BRONZE,12)
		var frames: Array[Vector3] = [Vector3(14.03,0,35.81),Vector3(26.5,0,63.14),Vector3(24.87,0,108.31), Vector3(44,0,110.62)]
		for center: Vector3 in frames:
			var origin: Vector3 = Vector3(82.5+center.x*side,-4.66,center.z)
			if map.passage(Vector2(origin.x, origin.z) / Map.SCALE, 291.0) or map.ground(Vector2(origin.x, origin.z) / Map.SCALE) >= 0:
				continue
			kit.model("05g-gallery",origin,-side*0.132,0.94)
			vault.column(origin+Z*2.36+X*4.86*side,13.1,0.631,kit.slab,Kit.BRONZE)
			kit.ray(origin+UP*4.39+Z*7.8,Vector3(-3.7*side,13.83,-5.0),2.95,Color("#bdedf254"))
			kit.light_at(origin+UP*10.07+Z*3.44,Color("#aad9dd"),3.12,9.18)
	kit.masonry(vault,"CastIronPiers")


func _oven(point: Vector3, yaw: float, size: float) -> void:
	var base: Form = Form.new()
	var front: Vector3 = Z.rotated(UP,yaw)
	base.rod(point-UP*4.89,point-UP*0.18,3.54*size,3.47*size,kit.slab,20,true)
	base.rod(point-UP*0.18,point,3.66*size,3.63*size,kit.curb,20,true)
	base.ring(point-UP*0.28,3.61*size,0.113,0.19,Kit.BRONZE)
	kit.model("05a-kiln",point,yaw,size,0.61)
	var mouth: Vector3 = point+(front*3.06+UP*2.65)*size
	kit.halo(mouth,3.48*size,Color("#ff6b229e"))
	kit.light_at(mouth+front*0.9,HEAT,5.1*size,7.77*size)
	var top: Vector3 = point+UP*7.71*size
	base.rod(top-UP*0.42,top-UP*0.32,0.87*size,0.87*size,Color("#bf482217"),20,true)
	base.ring(top-UP*0.087,1.04*size,0.15,0.18,Kit.IRON)
	for i: int in 6:
		var ray: Vector3 = X.rotated(UP,TAU*i/6.0)*size
		var bridge: Vector3 = point+ray*3.17
		base.rod(bridge-UP*4.86,bridge,0.47*size,0.35*size,Kit.IRON,8)
		base.rod(bridge-UP*0.815,bridge-UP*0.539,0.54*size,0.61*size,Kit.BRONZE,8,true)
	base.ring(point-UP*0.917,3.54*size,0.22,0.1,Kit.BRONZE)
	base.ring(point-UP*2.35,3.54*size,0.23,0.168,Kit.IRON)
	kit.halo(top,2.4*size,Color("#ff4d163e"))
	var center: Vector2 = Vector2(point.x,point.z)/Map.SCALE
	map.block(center, 162.0 * size)
	kit.masonry(base,"Firebox")


func _ovens() -> void:
	var locations: Array[Vector3] = [
		Vector3(73.15,0,128.75), Vector3(70.71,0,78.4), Vector3(93.76,0,77.16),
		Vector3(53.08,0,105.49), Vector3(41.8,0,118.3), Vector3(131.23,0,61.76),
		Vector3(11.92,0,48.26), Vector3(152.28,0,56.82), Vector3(19.2,0,89.01),
		Vector3(37.4,0,35.28), Vector3(66.09,0,57.85), Vector3(110.66,0,114.72),
		Vector3(113.62,0,31.72), Vector3(152.16,0,113.1), Vector3(75.31,0,36.89),
		Vector3(22.7,0,11.02), Vector3(98.13,0,57.44),
	]
	for i: int in locations.size():
		var p: Vector3 = locations[i]
		var point: Vector2 = Vector2(p.x, p.z) / Map.SCALE
		if map.passage(point, 185.0) or (map.leg > 0 and not map.room_for(p, 188.0)):
			continue
		_oven(p, 0.79 if i%2 == 0 else -0.61, 0.89 + 0.075 * (i%4))
	for i: int in [-1,1]:
		_oven(Map.world(map.center(Site.ARENA))+Vector3(i*19.97,0,-13.6),-i*0.97,1.18)
		_oven(Map.world(map.center(Site.ARENA))+Vector3(i*23.52,0,11.28),-i*1.72,1.02)


func _crucibles() -> void:
	for id: Site in [Site.HALL,Site.WEST,Site.EAST]:
		var point: Vector3 = Map.world(map.features[id])
		var turn: float = 0.0 if id == Site.HALL else (0.63 if id == Site.WEST else -0.63)
		kit.model("05c-crucible",point,turn,1.0,0.56)
		mechanisms.append(kit.mechanism(3))
		kit.light_at(point+UP*2.21+Z*0.26,HEAT,3.7,5.3)
		kit.halo(point+UP*2.28,1.92,Color("#ff6e2480"))
		var base: Form = Form.new()
		base.ring(point,1.64,0.12,0.073,Kit.BRONZE)
		base.ring(point,1.79,0.044,0.033,kit.curb)
		kit.masonry(base,"FlaskBase")
		var fall: Form = Form.new()
		for n: int in 7:
			var start: float = n/7.0
			var end: float = (n+1)/7.0
			var a: Vector3 = Vector3(0,1.76*(1.0-start*start),0.89+0.82*start)
			var b: Vector3 = Vector3(0,1.76*(1.0-end*end),0.89+0.82*end)
			fall.panel(a-X*0.163,a+X*0.163,b+X*0.163,b-X*0.163,Color.WHITE,Rect2(0,start,1,1.0/7))
		var pour: MeshInstance3D = fall.attach(kit,stream,"Pour",false)
		pour.position = point
		pour.rotation.y = turn
		falls.append(pour)


func _channel(batch: Form, flow: Form, a: Vector3, b: Vector3, width: float, index: int) -> void:
	var right: Vector3 = UP.cross(a.direction_to(b)).normalized()
	batch.beam(a-UP*0.3,b-UP*0.3,width*2.76,0.44,kit.slab)
	for signum: int in [-1,1]:
		var offset: Vector3 = right*(width+0.045)*signum
		batch.beam(a+offset,b+offset,0.168,0.25,Kit.BRONZE)
		batch.beam(a+offset+UP*0.13,b+offset+UP*0.13,0.104,0.051,Kit.TRIM)
	flow.panel(a-right*width,a+right*width,b+right*width,b-right*width,Color.WHITE,Rect2(0,index*2,1,2))
	var pos: Vector3 = (a+b)*0.5
	if index%2==0:
		batch.column(pos-UP*5.32,4.94,0.357,kit.slab,Kit.BRONZE)
		kit.halo(pos+UP*0.14,2.39,Color("#ff53183b"))
		kit.light_at(pos+UP*0.46,HEAT,2.67,4.18)


func _runners() -> void:
	for i: int in [-1,1]:
		var batch: Form = Form.new()
		var flow: Form = Form.new()
		var hall: Vector3 = Map.world(map.center(Site.HALL))
		var core: Vector3 = hall + X * i * 10.77 - Z * 6.72
		for k: int in 5:
			_channel(batch,flow,core - Z*(k * 3.78),core - Z*((k + 1) * 3.78),0.44,k)
		for gate: Site in [Site.EAST, Site.WEST]:
			var arm: Vector3 = Map.world(map.center(gate)) + X * i * 7.83
			for k: int in 3:
				_channel(batch,flow,arm - Z*(k*3.2+4.1),arm - Z*(k*3.2+7.3),0.45,k)
		var rim: Vector3 = Map.world(map.center(Site.ARENA))+X*20.78*i
		_channel(batch,flow,rim-Z*9,rim+Z*9,0.63,0)
		kit.masonry(batch,"HeatChannels")
		flow.attach(kit,stream,"LiquidGlass",false)


func _frame() -> void:
	var point: Vector3 = Map.world(map.features[Site.FOCUS])
	lens = kit.model("05b-lens",point,0.64,0.826,0.38)
	var floor_batch: Form = Form.new()
	floor_batch.ring(point,2.184,0.23,0.076,Kit.BRONZE)
	for i: int in 10:
		var ray: Vector3 = X.rotated(UP,TAU*i/10.0)
		floor_batch.rod(point+ray*2.39,point+ray*2.76,0.029,0.026,GREEN,5)
	kit.light_at(point+UP*2.46+Z*1.41,JADE,5.56,6.52)
	kit.halo(point+Vector3(0,2.72,1.33),3.22,Color("#4de9b75e"))
	kit.masonry(floor_batch,"Lapidary")
	var focus: Vector3 = Map.world(map.center(Site.FOCUS))
	var shaft: Form = Form.new()
	var a: Vector3 = point+UP*2.76
	var b: Vector3 = focus-Z*8.15+UP*1.89
	for n: int in 4:
		var span: Vector3 = Z.rotated(a.direction_to(b),n*PI/4.0)
		shaft.panel(a-span*1.07,a+span*1.07,b+span*0.17,b-span*0.17,Color("#45ef9e64"))
	beams = shaft.attach(kit,kit.vfx[2],"Refraction",false)
	_doors(focus+Vector3(0,0,-8.34))


func _doors(at: Vector3) -> void:
	var span: Form = Form.new()
	for i: int in [-1,1]:
		var edge: Vector3 = at+X*i*3.54
		span.column(edge-UP*4.29,8.35,0.506,kit.slab,Kit.BRONZE)
		kit.lantern(span,edge+UP*2.119+Z*0.74,1.28)
		var door: Form = Form.new()
		door.box(Vector3.ZERO,Vector3(3.43,4.42,0.44),Kit.IRON)
		for index: int in 7:
			door.box(Vector3(0.47*(index-3),0,0.24),Vector3(0.39,4.22,0.152),kit.slab.lightened(index%2*0.035))
		for y: float in [1.84,0.0,-1.84]:
			door.box(Vector3(0,y,0.329),Vector3(3.42,0.14,0.189),Kit.BRONZE)
		door.hoop(Vector3(0,0,0.41),Z,0.946,0.078,Kit.TRIM)
		door.ellipsoid(Vector3(0,0,0.49),Vector3(0.19,0.63,0.17),GREEN)
		var wing: MeshInstance3D = kit.masonry(door,"CopperDoor")
		wing.position = edge-X*i*1.81+UP*2.12
		shutters.append(wing)
	kit.masonry(span,"CastGateway")


func _stock() -> void:
	var equipment: Form = Form.new()
	for index: int in 4:
		var place: Site = [Site.LANDING,Site.WEST,Site.EAST,Site.VAULT][index]
		var point: Vector3 = Map.world(map.center(place))
		var off: Vector3 = [Vector3(4.44,0,-2.14),Vector3(-5.96,0,2.88),Vector3(5.96,0,2.74),Vector3(0,0,-5.24)][index]
		var pos: Vector3 = point+off
		if map.leg > 0 and not map.room_for(pos, 108.0):
			continue
		var turn: float = [-1.12,1.63,-1.55,0.0][index]
		var desk: Node3D = kit.model("05h-bench",pos,turn,1.11,0.34)
		desk.scale.x *= 1.36
		map.block(Vector2(pos.x,pos.z)/Map.SCALE,65.0)
		kit.light_at(pos+UP*2.32+Z*0.53,JADE,2.16,4.0)
		for i: int in 2:
			var stack: Vector3 = pos+X.rotated(UP,turn)*(i*0.79+1.98)
			map.block(Vector2(stack.x,stack.z)/Map.SCALE,19.5)
			equipment.crate(stack,0.367,turn,Kit.WOOD,Kit.IRON)
			for j: int in 3:
				var base: Vector3 = stack+UP*0.74+X.rotated(UP,turn)*(j-1)*0.225
				equipment.rod(base,base+UP*0.32,0.089,0.097,GREEN,7)
				equipment.rod(base+UP*0.32,base+UP*0.45,0.097,0.034,GREEN,7)
				equipment.rod(base+UP*0.45,base+UP*0.55,0.033,0.029,Kit.TRIM,7,true)
	var vat: Vector3 = Map.world(map.features[Site.REST])
	equipment.rod(vat,vat+UP*0.97,1.055,1.14,kit.slab,14,true)
	equipment.ring(vat+UP*0.89,1.09,0.24,0.235,Kit.BRONZE)
	equipment.rod(vat+UP*0.954,vat+UP*1.04,1.02,1.02,GREEN,26,true)
	kit.light_at(vat+UP*1.53,JADE,3.8,5.31)
	kit.masonry(equipment,"GlassblowerTools")


func _gallery() -> void:
	for site: Site in [Site.LANDING,Site.HALL,Site.ARENA]:
		var center: Vector3 = Map.world(map.center(site))
		var iron: Form = Form.new()
		var width: float = 22.72 if site == Site.ARENA else map.places[site].size.x*Map.SCALE+1.23
		for i: int in [-1,1]:
			var thick: Vector3 = center+X*width*i
			if site == Site.ARENA:
				for n: int in 4:
					var pole: Vector3 = thick+Z*(n-1.42)*2.65
					iron.column(pole-UP*5.04,5.80,0.29,Kit.IRON,Kit.BRONZE)
				for k: int in 3:
					var base: Vector3 = thick+UP*(0.43*k-0.18)
					iron.rod(base-Z*4.79,base+Z*5.24,0.176,0.176,Kit.BRONZE,12)
					for n: int in 5:
						var point: Vector3 = base+Z*(n-2.0)*2.04
						iron.rod(point,point+Z*0.184,0.231,0.231,Kit.IRON,12,true)
			var gable: Vector3 = thick+Z*(4.4 if site==Site.HALL else -4.46)
			map.block(Vector2(gable.x,gable.z)/Map.SCALE,22.0)
			iron.column(gable-UP*4.94,10.36,0.34,Kit.IRON,Kit.BRONZE)
			kit.ray(gable-X*i*3.81,Vector3(i*3.47,11.0,-4.21),2.82,Color("#bde5f25a"))
			iron.hoop(gable+UP*3.52,Z,1.32,0.11,Kit.BRONZE)
			for n: int in 6:
				var ray: Vector3 = X.rotated(Z,n*PI/6)*1.41
				iron.rod(gable+UP*3.52+ray,gable+UP*3.52-ray,0.037,0.037,Kit.TRIM,5)
		kit.masonry(iron,"SteamLines")


func _archive_gate() -> void:
	var gate: Form = Form.new()
	var at: Vector3 = Map.world(map.features[Site.ARENA]) - Z*1.94
	var crest: Vector3 = at + UP*3.41
	for i: int in 5:
		var step: Vector3 = at + Z*(1.34-i*0.273)
		gate.box(step,Vector3(5.81-i*0.28,0.158+i*0.218,0.46),kit.curb.darkened(i*0.057))
		gate.box(step + Z*0.197 + UP*(0.084+i*0.109),Vector3(4.29-i*0.17,0.051,0.062),Kit.TRIM)
	for side: int in [-1,1]:
		var post: Vector3 = at + X*side*2.15
		gate.column(post,4.32,0.446,kit.slab,Kit.BRONZE)
		gate.rod(post+UP*4.14,post+UP*6.41,0.43,0.042,Kit.IRON,7)
		gate.hoop(post+UP*4.92,Z,0.641,0.072,Kit.TRIM)
		gate.chain(post+UP*5.31,crest+UP*2.27,0.813,0.048,Kit.BRONZE)
		kit.lantern(gate, post+UP*2.63+Z*0.51, 1.26)
		var bar: Form = Form.new()
		for j: int in 6:
			var blade: Vector3 = X*side*(0.151+j*0.29)
			var top: Vector3 = blade+UP*(3.46+sqrt(3.21-blade.x*blade.x))
			bar.beam(blade,top,0.283,0.13,kit.slab.darkened(0.27+j%2*0.12))
			bar.rod(blade,top,0.032,0.044,Kit.TRIM,5)
		for y: float in [1.01,2.88,3.54]:
			var rail: Vector3 = UP*y+Z*0.107
			bar.beam(rail,rail+X*side*1.73,0.125,0.17,Kit.BRONZE)
		var door: Node3D = kit.masonry(bar,"ArchiveDoor")
		door.position = at
		doors.append(door)
	for j: int in 19:
		var start: Vector3 = X.rotated(Z,PI*j/19.0)
		var end: Vector3 = X.rotated(Z,PI*(j+1)/19.0)
		gate.beam(crest+start*2.19,crest+end*2.19,0.69,0.79,kit.curb.darkened((j%3)*0.07))
		gate.rod(crest+start*1.79+Z*0.411,crest+end*1.79+Z*0.411,0.088,0.088,Kit.TRIM,7)
	gate.hoop(crest+UP*2.26+Z*0.51,Z,0.679,0.126,Kit.BRONZE)
	gate.ellipsoid(crest+UP*2.26+Z*0.52,Vector3(0.55,0.55,0.219),GREEN)
	for j: int in 5:
		map.block(Vector2(at.x+j*1.11-2.22,at.z)/Map.SCALE,35.0)
	kit.masonry(gate,"CoolingGate")
	var curtain: Form = Form.new()
	kit.halo(Vector3.ZERO,3.61,Color("#82c7ffb5"),curtain)
	moonlight = curtain.attach(kit,kit.vfx[0],"LightFromArchive",false)
	moonlight.position = at+UP*1.76+Z*0.27


func advance(delta: float, victory: bool) -> void:
	lift = move_toward(lift,1.0 if victory else 0.0,delta*0.86)
	var delta_x: float = smoothstep(0.0,1.0,lift) * 1.46
	moonlight.visible = lift > 0.01
	moonlight.scale = Vector3.ONE * maxf(0.001,delta_x)
	for i: int in 2:
		doors[i].position.x = Map.world(map.features[Site.ARENA]).x + delta_x*(i*2-1)
	var cold: bool = map.first and map.second
	stream.set_shader_parameter("clock",kit.clock)
	stream.set_shader_parameter("temper",1.0 if cold else 0.0)
	for i: int in 3:
		var live: bool = [map.direct,map.first,map.second][i]
		rotation[i] = move_toward(rotation[i],1.0 if live else 0.0,delta*0.96)
		mechanisms[i].set_shader_parameter("angle",0.86*smoothstep(0.0,1.0,rotation[i]))
		falls[i].visible = rotation[i] > 0.53
	revealed = move_toward(revealed,1.0 if map.final_open else 0.0,delta*0.74)
	var turn: float = smoothstep(0.0,1.0,revealed)
	lens.rotation.y = 0.64+turn*1.63
	beams.visible = revealed > 0.44
	for i: int in 2:
		shutters[i].position.x = Map.world(map.center(Site.FOCUS)).x+(i*2-1)*(1.73+turn*3.89)
