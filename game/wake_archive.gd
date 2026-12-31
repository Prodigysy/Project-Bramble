extends RefCounted

const Kit = preload("res://game/wake_kit.gd")
const Map = Kit.Map
const Form = Kit.Form
const Site = Map.Site
const X: Vector3 = Vector3.RIGHT
const UP: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const STARS: Color = Color("#99dfff28")
const VIOLET: Array[Color] = [Color("#703d8c"),Color("#67439c"),Color("#a671c7"),Color("#c790e1")]
const LEAF: Array[Color] = [Color("#234134"),Color("#31634c"),Color("#406345")]

var kit: Kit
var map: Map
var orrery: ShaderMaterial
var track: Node3D
var satellite: Node3D
var reflection: Node3D
var stair: Node3D
var angle: float = 0.0
var lower: float = 0.0
var fireflies: Array[MeshInstance3D] = []


func build(scene: Kit) -> void:
	kit = scene
	map = kit.map
	_sky()
	_scriptorium()
	_observatory()
	_pool()
	_balcony()
	_stacks()
	_lilies()
	_pier()


func _sky() -> void:
	var vaults: Array[Vector3] = []
	for index: int in map.districts.size():
		var land: Map.District = map.districts[index]
		for i: int in land.rim.size():
			var p: Vector2 = land.rim[i]
			var dir: Vector2 = land.rim[i - 1].direction_to(land.rim[(i+1)%land.rim.size()]).orthogonal()
			if land.contains(p + dir * 62.0):
				dir = -dir
			if dir.y > -0.28:
				continue
			p += dir * 178.0
			if map.ground(p) >= 0 or map.passage(p, 290.0):
				continue
			var pos: Vector3 = Map.world(p,-1.74)
			var clear: bool = true
			for prev: Vector3 in vaults:
				if prev.distance_to(pos) < 14.32:
					clear = false
					break
			if clear:
				vaults.append(pos)
	for i: int in vaults.size():
		var pos: Vector3 = vaults[i]
		var size: float = 0.83 + (i%3)*0.084
		var yaw: float = (i%3-1)*0.28
		kit.model("06h-arcade",pos,yaw,size)
		var gold: Form = Form.new()
		for signum: int in [-1,1]:
			var foot: Vector3 = pos+X.rotated(UP,yaw)*signum*4.86*size
			gold.rod(foot-UP*0.49,foot+UP*1.63,1.63*size,1.56*size,kit.slab,8,true)
			gold.ring(foot+UP*1.51,1.45*size,0.224,0.122,Kit.BRONZE)
			_wisteria(gold,foot+UP*(8.54*size)+Z*1.31,1.25*size,18)
		kit.masonry(gold,"Capitals")
		var base: Vector3 = pos+Vector3(0,0.28,1.34)
		kit.ray(base,Vector3(2.31,13.33,-4.04),2.64,Color("#88baff63"))
		kit.ray(base+X*2.39,Vector3(2.41,12.1,-3.94),1.69,Color("#9acaff32"))
		kit.light_at(base+UP*4.79,Color("#83bafa"),2.66,9.21)


func _wisteria(batch: Form, point: Vector3, size: float, count: int) -> void:
	for i: int in count:
		var root: Vector3 = point+Vector3(kit.rng.randf_range(-1,1),kit.rng.randf_range(-0.15,0.42),kit.rng.randf_range(-0.44,0.45))*size
		var span: float = kit.rng.randf_range(0.5,2.32)*size
		var bud: Vector3 = root-UP*span+Z*0.21
		batch.rod(root,bud,0.029,0.018,LEAF[i%3],5)
		batch.ellipsoid(root,Vector3(0.29,0.21,0.26)*size,LEAF[i%3],7,4)
		for j: int in 8:
			var start: Vector3 = root.lerp(bud,(j+1)/8.0)
			var direction: Vector3 = X.rotated(UP,TAU*(j*0.41+i*0.54))
			var width: float = size*(1.0-j*0.082)
			start += direction*width*0.128
			batch.ellipsoid(start,Vector3(0.161,0.249,0.184)*width,VIOLET[(i+j)%4],5,3)


func _scriptorium() -> void:
	var point: Vector3 = Map.world(map.features[Site.HALL])
	kit.model("06a-atlas",point,0.28,1.27,0.12)
	kit.light_at(point+UP*2.81+Z*0.53,Color("#ffcc8f"),3.71,5.67)
	kit.halo(point+UP*1.97+Z*0.318,1.48,Color("#ffd77957"))
	kit.ray(point+UP*0.92,Vector3(4.13,11.13,-2.61),1.79,Color("#add5fc88"))
	var book: Form = Form.new()
	book.ring(point,1.46,0.056,0.043,Kit.TRIM)
	for n: int in [-1,1]:
		var desk: Vector3 = point+X*n*1.34+Z*0.332
		book.rod(desk,desk+UP*0.94,0.082,0.057,Kit.BRONZE,5)
		kit.lantern(book,desk+UP*0.94,0.63,false)
	var index: Vector3 = Map.world(map.features[Site.EAST])
	kit.model("06a-atlas",index,-0.5,1.08)
	book.ring(index,1.14,0.087,0.039,Kit.BRONZE)
	kit.light_at(index+UP*2.69,Color("#e79bd7"),2.71,5.94)
	kit.masonry(book,"PageLight")


func _observatory() -> void:
	var point: Vector3 = Map.world(map.features[Site.WEST])
	kit.model("06b-armillary",point,-0.19,1.04,0.21)
	orrery = kit.mechanism(2)
	track = Node3D.new()
	track.position = point+UP*3.23
	kit.add_child(track)
	satellite = Node3D.new()
	track.add_child(satellite)
	var rings: Form = Form.new()
	var stars: Form = Form.new()
	rings.hoop(Vector3.ZERO,Vector3(0.17,0.83,0.46).normalized(),2.861,0.033,Kit.TRIM,64)
	rings.hoop(Vector3.ZERO,Vector3(-0.36,0.379,0.46).normalized(),2.714,0.029,STARS,64)
	for n: int in 11:
		var ray: Vector3 = X.rotated(UP,TAU*n/11)*2.917
		stars.ellipsoid(ray,Vector3.ONE*(0.053 if n%2==0 else 0.092),STARS,8,4)
	kit.masonry(rings,"Orrery",track)
	kit.masonry(stars,"Moons",satellite)
	var circle: Form = Form.new()
	for i: int in 3:
		circle.ring(point,2.48+i*0.124,0.046,0.074,Kit.BRONZE if i!=1 else STARS,44)
	kit.masonry(circle,"InstrumentDial")
	kit.light_at(point+UP*3.86+Z*1.26,Color("#6cbcff"),4.81,8.05)
	kit.halo(point+UP*4.84,2.54,Color("#79b7ff42"))
	kit.ray(point,Vector3(4.06,14.18,-5.24),3.29,Color("#92bfff78"))


func _pool() -> void:
	var point: Vector3 = Map.world(map.features[Site.FOCUS])
	kit.model("06c-font",point,-0.22,1.23)
	var spot: Vector3 = point+UP*2.03
	var water: Form = Form.new()
	water.rod(spot-UP*0.058,spot,1.11,1.128,Color("#4f90bb86"),32,true)
	kit.masonry(water,"StillPool")
	reflection = Node3D.new()
	reflection.position = spot+UP*0.016
	kit.add_child(reflection)
	var glyph: Form = Form.new()
	glyph.hoop(Vector3.ZERO,UP,0.871,0.013,STARS,44)
	glyph.hoop(Vector3.ZERO,UP,0.609,0.021,Kit.TRIM)
	for i: int in 8:
		var d: Vector3 = X.rotated(UP,TAU*i/8)
		glyph.rod(d*0.16,d*(0.79 if i%2==0 else 0.53),0.065,0,STARS,5)
	kit.masonry(glyph,"Reflection",reflection,false)
	kit.halo(spot,1.79,Color("#67cffe67"))
	kit.light_at(spot+UP*0.81,Color("#86cfff"),3.2,6.87)


func _balcony() -> void:
	var pos: Vector3 = Map.world(map.features[Site.REST])
	var basin: Form = Form.new()
	basin.column(pos,1.08,0.42,kit.slab,Kit.TRIM)
	basin.rod(pos+UP*1.11,pos+UP*1.52,0.54,0.87,Kit.BRONZE,12,true)
	basin.rod(pos+UP*1.54,pos+UP*1.59,0.81,0.81,STARS,16,true)
	kit.light_at(pos+UP*1.81,Color("#eda4ff"),3.73,6.42)
	kit.masonry(basin,"MoonBasin")
	var frame: Form = Form.new()
	var root: Vector3 = Map.world(map.center(Site.REST))+Vector3(0,kit.waterline,-7.2)
	frame.column(root,8.85,0.77,kit.slab,Kit.BRONZE)
	var last: Vector3
	for i: int in 38:
		var turn: float = i*0.201
		var ray: Vector3 = Z.rotated(UP,turn)
		var step: Vector3 = root+ray*1.79+UP*(0.206*i)
		frame.box(step,Vector3(0.65,0.207,2.13),kit.curb.darkened((i%3)*0.043),Basis(UP,turn))
		var post: Vector3 = step+ray*1.016
		frame.rod(post,post+UP,0.058,0.039,Kit.BRONZE,6,true)
		if i>0:
			frame.rod(last,post+UP,0.065,0.065,Kit.TRIM)
		last = post+UP
	_wisteria(frame,root+UP*8.15,1.63,21)
	kit.masonry(frame,"SpiralStairs")


func _stacks() -> void:
	var ids: Array[Site] = [Site.LANDING,Site.HALL,Site.HALL,Site.WEST,Site.EAST,Site.VAULT,Site.VAULT,Site.FOCUS,Site.ARENA,Site.ARENA]
	var offsets: Array[Vector3] = [
		Vector3(6.99,0,-0.41),Vector3(-8.1,0,0.0),Vector3(5.96,0,-6.73),Vector3(-3.94,0,-8.78),
		Vector3(-0.15,0,-6.84),Vector3(-6.48,0,-0.94),Vector3(0.08,0,-6.93),
		Vector3(7.78,0,-1.62),Vector3(21.86,0,2.37),Vector3(-21.29,0,-1.84),
	]
	var turns: Array[float] = [-1.34,1.47,-0.75,0.46,0.0,1.35,0.05,-1.37,-1.74,1.49]
	for i: int in ids.size():
		var origin: Vector3 = Map.world(map.center(ids[i]))+offsets[i]
		if map.leg > 0 and not map.room_for(origin, 180.0):
			continue
		var desk: Form = Form.new()
		var turn: float = turns[i]
		var outward: Vector3 = Z.rotated(UP,turn)
		var side: Vector3 = X.rotated(UP,turn)
		var scale: float = 1.0+0.12*(i%3)
		desk.box(origin-UP*1.21,Vector3(6.66,2.35,2.72)*Vector3(scale,1.0,scale),kit.slab,Basis(UP,turn))
		desk.box(origin-UP*0.15,Vector3(6.82,0.219,2.94)*Vector3(scale,1.0,scale),kit.curb,Basis(UP,turn))
		kit.model("06g-stacks",origin,turn,scale,0.119)
		for j: int in [-1,0,1]:
			var base: Vector3 = origin+side*j*2.08*scale
			map.block(Vector2(base.x,base.z)/Map.SCALE,59*scale)
		var start: Vector3 = origin+outward*1.39*scale
		var lamp: Vector3 = start+side*2.43*scale+UP*1.58
		kit.lantern(desk,lamp,0.84)
		kit.light_at(start+UP*3.94,Color("#ffb459"),1.53,4.87)
		_wisteria(desk,start-side*1.91+UP*6.92*scale,1.25,15)
		for k: int in 7:
			var size: Vector3 = Vector3(0.57,0.117,0.42)*(0.84+kit.rng.randf()*0.32)
			var corner: Vector3 = start+side*1.53+UP*(k*0.119+0.069)
			desk.box(corner,size,Color("#d4ba91"),Basis(UP,turn+k*0.135))
			desk.box(corner+UP*0.047,size*Vector3(1.05,0.28,1.07),Color("#8e3530") if k%2==0 else Kit.IRON,Basis(UP,turn+k*0.135))
		kit.masonry(desk,"Scriptorium")


func _lilies() -> void:
	for id: int in map.places.size():
		var patch: Form = Form.new()
		var halos: Form = Form.new()
		var plaza: Map.Plaza = map.places[id]
		for i: int in 16:
			var ray: Vector2 = Vector2.from_angle(kit.rng.randf()*TAU)
			var at: Vector2 = map.near_shore(plaza.center, ray)+ray*kit.rng.randf_range(37,156)
			if map.passage(at, 52.0) or map.ground(at) >= 0:
				continue
			var center: Vector3 = Map.world(at,kit.waterline+0.064)
			for k: int in 6:
				var pos: Vector3 = center+X.rotated(UP,kit.rng.randf()*TAU)*kit.rng.randf_range(0.11,1.16)
				var size: float = kit.rng.randf_range(0.19,0.49)
				var color: Color = LEAF[k%3].darkened(0.17)
				patch.ellipsoid(pos,Vector3(size,0.048,size*0.83),color,9,3)
				if k>1:
					continue
				for n: int in 6:
					var petal: Vector3 = X.rotated(UP,TAU*n/6.0)
					patch.blade(pos,pos+petal*0.079+UP*0.128,pos+petal*0.168+UP*0.21,petal.cross(UP)*0.069,Color("#daaee7ae"))
				patch.ellipsoid(pos+UP*0.151,Vector3.ONE*0.079,Kit.FLAME,6,3)
			kit.halo(center+UP*0.57,0.46,Color("#76ddff9a"),halos)
			if i%3==0:
				for n: int in 8:
					var float_pos: Vector3 = center+X.rotated(UP,TAU*n/8.0)*0.36
					patch.blade(float_pos,float_pos+UP*0.39,float_pos+UP*kit.rng.randf_range(0.79,1.28)+X*0.24,Z*0.076,LEAF[n%3])
		kit.masonry(patch,"Lilies",kit,false)
		if not halos.vertices.is_empty():
			fireflies.append(halos.attach(kit,kit.vfx[0],"Fireflies",false))


func _pier() -> void:
	var at: Vector3 = Map.world(map.features[Site.ARENA])
	stair = Node3D.new()
	stair.position = at
	kit.add_child(stair)
	var jetty: Form = Form.new()
	for i: int in 19:
		jetty.box(Z*i*0.353,Vector3(3.83,0.168,0.328),Kit.WOOD.darkened((i%4)*0.069))
	for signum: int in [-1,1]:
		var last: Vector3
		for i: int in 4:
			var post: Vector3 = X*1.88*signum+Z*i*2.1
			jetty.rod(post-UP*2.68,post+UP*1.15,0.136,0.114,Kit.WOOD,8,true)
			if i>0:
				jetty.chain(last,post+UP,0.295,0.034,Kit.TRIM)
			if i==0:
				kit.lantern(jetty,post+UP*1.14,1.0,false)
			last = post+UP
	kit.masonry(jetty,"Landing",stair)
	kit.light_at(at+UP*2.11,Color("#ebb363"),3.15,5.57)
	var hull: Form = Form.new()
	var boat: Vector3 = at+Z*7.26-UP*1.47
	var last_p: Vector3
	for i: int in 21:
		var a: float = TAU*i/20.0
		var next: Vector3 = boat+Vector3(cos(a)*3.47,0.77+0.22*absf(cos(a)),sin(a)*0.97)
		if i>0:
			hull.face(last_p,next,next.lerp(boat,0.51)-UP*0.49,last_p.lerp(boat,0.51)-UP*0.49,Kit.WOOD)
			hull.rod(last_p,next,0.066,0.066,Kit.TRIM,5)
		last_p = next
	for i: int in [-1,0,1]:
		hull.box(boat+X*i*1.39+UP*0.64,Vector3(0.41,0.16,1.64),Kit.WOOD)
	kit.masonry(hull,"Ferry")


func advance(delta: float) -> void:
	angle = lerp_angle(angle,-1.81 if map.second else (1.51 if map.first else 0.0),1.0-exp(-delta*2.1))
	orrery.set_shader_parameter("angle",angle+kit.clock*0.104)
	track.rotation.y = -angle+kit.clock*0.31
	track.rotation.x = sin(kit.clock*0.59)*0.17
	satellite.rotation.z = 0.66
	satellite.rotation.y = kit.clock*0.41
	reflection.rotation.y = -kit.clock*0.49
	lower = move_toward(lower,1.0 if map.final_open else 0.0,delta*0.42)
	stair.position.y = -2.97*(1.0-smoothstep(0.0,1.0,lower))
	for i: int in fireflies.size():
		fireflies[i].position.y = 0.1+sin(kit.clock*1.44+i)*0.23
		fireflies[i].position.x = cos(kit.clock*0.91+i)*0.35
