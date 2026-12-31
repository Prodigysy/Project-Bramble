extends RefCounted

const Kit = preload("res://game/wake_kit.gd")
const Map = Kit.Map
const Form = Kit.Form
const Site = Map.Site
const X: Vector3 = Vector3.RIGHT
const UP: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const SALT: Array[Color] = [Color("#bfd6e8"),Color("#e7e2db"),Color("#99b0c9"),Color("#aebcd1")]

var kit: Kit
var map: Map
var eye: Vector3
var beacon: Node3D
var drums: Array[ShaderMaterial] = []
var salt: Node3D
var spindle: Node3D
var turns: Vector2 = Vector2.ZERO
var dissolve: float = 0.0


func build(scene: Kit) -> void:
	kit = scene
	map = kit.map
	for index: int in map.places.size():
		_coast(index as Site)
	_docks()
	_lightkeeper()
	_waterfront()
	_wreckage()
	_winch()
	_tackle()
	_rigging()


func _crystal(batch: Form, point: Vector3, height: float, radius: float, lean: Vector3) -> void:
	var turn: float = kit.rng.randf()*TAU
	var axis: Vector3 = point+UP*height+lean
	var edge: Vector3 = point.lerp(axis,0.74)
	var tip: Vector3 = axis+Vector3(0.13,0,0.16)*radius
	for n: int in 5:
		var a: Vector3 = X.rotated(UP,turn-TAU*n/5.0)*radius
		var b: Vector3 = X.rotated(UP,turn-TAU*(n+1)/5.0)*radius
		var hue: Color = SALT[(n+1)%SALT.size()].darkened(0.041*kit.rng.randf())
		hue.a = 0.92 if n%2==0 else 0.77
		batch.face(point+a,point+b,edge+b*0.68,edge+a*0.68,hue)
		batch._tri(edge+a*0.68,edge+b*0.68,tip,hue.lightened(0.14))


func _outcrop(batch: Form, point: Vector3, size: float, number: int) -> void:
	var basis: Basis = Basis(UP,kit.rng.randf_range(-0.4,0.42))
	for i: int in number+4:
		var side: Vector3 = X.rotated(UP,kit.rng.randf()*TAU)
		var center: Vector3 = point+side*kit.rng.randf_range(0.39,1.04)*size
		var width: float = size*kit.rng.randf_range(0.21,0.48)
		batch.box(center-UP*0.24,Vector3(width,width*1.78,width*1.17),SALT[i%4].darkened(0.12),basis)
	for i: int in number:
		var side: Vector3 = X.rotated(UP,kit.rng.randf()*TAU)
		var reach: float = (0.18 if i==0 else kit.rng.randf_range(0.17,0.75))*size
		var height: float = (1.84 if i==0 else kit.rng.randf_range(0.39,1.29))*size
		_crystal(batch,point+side*reach-UP*0.21,height,kit.rng.randf_range(0.12,0.27)*size,side*reach*0.72+X*height*0.18)


func _coast(id: Site) -> void:
	var saltbank: Form = Form.new()
	var place: Map.Plaza = map.places[id]
	var base: Vector3 = Map.world(place.center)
	var angle: float = kit.rng.randf()*TAU
	for i: int in 34:
		var ray: Vector2 = Vector2.from_angle(angle+TAU*i/34.0)
		var pos: Vector2 = map.near_shore(place.center,ray)+ray*kit.rng.randf_range(29,57)
		var rare: bool = i%11==0 and ray.y<0.44
		if map.ground(pos) >= 0 or map.ground(pos+ray*83.0) >= 0 or map.passage(pos, 105 if rare else 43):
			continue
		var point: Vector3 = Map.world(pos,kit.waterline)
		if rare:
			_outcrop(saltbank,point+Map.world(ray)*105.0,kit.rng.randf_range(1.11,2.24),7)
		elif sin(i*0.94+id)>0.0:
			var size: float = kit.rng.randf_range(0.36,1.08)
			saltbank.ellipsoid(point,Vector3(1.24,0.65,0.91)*size,kit.slab,7,4,Basis(Z,angle))
			for n: int in 6:
				var spread: Vector3 = Vector3(kit.rng.randf_range(-0.74,0.74),kit.rng.randf_range(0.0,0.26),kit.rng.randf_range(-0.78,0.78))
				var axis: Basis = Basis(UP,angle+i*0.41)*Basis(X,kit.rng.randf_range(-0.33,0.39))
				var shade: Color = SALT[n%4].darkened(0.15+kit.rng.randf_range(0.0,0.24))
				saltbank.box(point+spread*size,Vector3(0.47,kit.rng.randf_range(0.53,1.28),0.49)*size,shade,axis)
			_crystal(saltbank,point,size*1.28,size*0.39,X*(sin(i)*0.46))
		elif i%3==0:
			saltbank.ellipsoid(point,Vector3(0.8,0.49,0.61),kit.slab,6,3)
	kit.masonry(saltbank,"SaltShelf%d"%id)
	var grit: Form = Form.new()
	for i: int in 41:
		var ray: Vector2 = Vector2.from_angle(kit.rng.randf()*TAU)
		var point: Vector3 = Map.world(map.near_shore(place.center, ray),0.0).move_toward(base,kit.rng.randf_range(0.16,1.25))
		grit.box(point,Vector3(0.086,0.09,0.115)*kit.rng.randf_range(0.43,1.62),SALT[i%4].darkened(0.13),Basis(UP,angle))
	kit.masonry(grit,"Grains%d"%id,kit,false)


func _close_to_lane(at: Vector2, width: float) -> bool:
	for road: Map.Road in map.roads:
		for i: int in range(1,road.path.size()):
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at,road.path[i-1],road.path[i])) < road.half+width:
				return true
	return false


func _docks() -> void:
	for id: Site in [Site.WEST,Site.EAST]:
		var point: Vector3 = Map.world(map.features[id])
		kit.model("04b-capstan",point,0.15 if id==Site.WEST else -0.57,1.04)
		drums.append(kit.mechanism(1))
		var gears: Form = Form.new()
		gears.ring(point,1.06,0.17,0.13,Kit.BRONZE)
		gears.ring(point,1.36,0.046,0.024,Kit.TRIM)
		for n: int in 12:
			var dir: Vector3 = X.rotated(UP,n*TAU/12.0)
			gears.beam(point+dir*1.15,point+dir*1.31,0.06,0.047,Kit.BRONZE)
		kit.masonry(gears,"Mooring")
	var point: Vector3 = Map.world(map.features[Site.REST])
	kit.model("04c-anchor",point,-0.41,1.06)
	salt = Node3D.new()
	salt.position = point
	kit.add_child(salt)
	var shell: Form = Form.new()
	_outcrop(shell,Vector3(0.68,0.13,0.21),1.26,6)
	_outcrop(shell,Vector3(-1.07,0.12,-0.06),0.96,4)
	kit.masonry(shell,"SaltCrust",salt)
	kit.light_at(point+Z*0.56+UP*1.62,Color("#8ee7fb"),2.8,5.21)


func _lightkeeper() -> void:
	var base: Vector3 = Map.world(map.features[Site.FOCUS])
	kit.model("04a-lightkeeper",base,0.0,0.646,0.69)
	eye = base+UP*6.86
	kit.light_at(eye,Color("#ffac47"),5.85,9.21)
	kit.light_at(base+Z*2.7+UP*1.48,Color("#ffc561"),3.12,4.75)
	kit.halo(eye+Z*1.29,3.8,Color("#ffa63697"))
	beacon = Node3D.new()
	beacon.position = eye
	kit.add_child(beacon)
	var shaft: Form = Form.new()
	for n: int in 3:
		var side: Vector3 = X.rotated(Z,n*PI/3.0)*0.46
		shaft.panel(Z*0.64-side,Z*0.64+side,Z*31.0-UP*8.01+side*8.2,Z*31.0-UP*8.01-side*8.2,Color("#ffbc5f42"))
	shaft.attach(beacon,kit.vfx[2],"BeaconLight",false)
	var arch: Form = Form.new()
	arch.ring(base,2.92,0.21,0.12,Kit.BRONZE,36)
	for n: int in 4:
		var step: Vector3 = base+Z*(3.46-n*0.266)
		arch.box(step+UP*(0.048*n),Vector3(1.89,0.07+n*0.087,0.34),kit.slab.lightened(0.11))
	kit.masonry(arch,"KeeperSteps")


func _waterfront() -> void:
	var base: Vector3 = Map.world(map.center(Site.LANDING))
	var works: Form = Form.new()
	for loc: Vector3 in [base+Vector3(6.96,0,-5.18), Map.world(map.center(Site.EAST))+Vector3(-6.24,0,-8.45),
			Map.world(map.center(Site.MARKET))+Vector3(0,0,-7.41), Map.world(map.center(Site.PASS))+Vector3(10.49,0,-6.29),
			Map.world(map.center(Site.FORT))+Vector3(0,0,-8.93), Map.world(map.center(Site.SANCTUARY))+Vector3(-4.84,0,-8.89)]:
		if map.leg > 0 and not map.room_for(loc, 188.0):
			continue
		works.box(loc-UP*1.29,Vector3(6.96,2.26,5.83),kit.slab)
		works.box(loc-UP*0.17,Vector3(7.11,0.19,6.12),kit.curb)
		for n: int in 20:
			var row: Vector3 = loc+Z*(n*0.325-3.08)-UP*0.058
			works.box(row,Vector3(7.13,0.062,0.303),Kit.WOOD.darkened((n%3)*0.079))
		for side: int in [-1,1]:
			var stem: Vector3 = loc+X*3.46*side+Z*3.26
			works.rod(stem-UP*2.08,stem+UP*0.63,0.127,0.11,Kit.WOOD,8,true)
			works.rod(stem+UP*0.51,stem+UP*0.58,0.14,0.144,Kit.BRONZE,8,true)
		var turn: float = -0.12 if loc.x>base.x+8.32 else 0.085
		kit.model("04h-customs",loc,turn,1.05,0.61)
		kit.halo(loc+UP*4.29+Z*2.88,2.83,Color("#ff91284f"))
		kit.light_at(loc+UP*2.56+Z*3.13,Color("#ff9d45"),3.59,6.81)
		var point: Vector2 = Vector2(loc.x,loc.z)/Map.SCALE
		map.block(point+Vector2(-61,0),99.0)
		map.block(point+Vector2(66,0),99.0)
		map.block(point+Vector2(-173,163),18.0)
		map.block(point+Vector2(173,163),18.0)
	kit.masonry(works,"Waterfront")
	var post: Vector3 = Map.world(map.features[Site.HALL])
	var scale: Form = Form.new()
	scale.column(post,3.55,0.21,Kit.IRON,Kit.TRIM)
	scale.rod(post+UP*3.61,post+UP*4.33,0.177,0.0,Kit.TRIM,8)
	var crossbar: Vector3 = post+UP*3.51
	scale.beam(crossbar-X*2.24,crossbar+X*2.24,0.09,0.141,Kit.BRONZE)
	for side: int in [-1,1]:
		var origin: Vector3 = crossbar+X*(2.03*side)
		var pan: Vector3 = origin-UP*(1.71+0.22*side)
		scale.rod(pan,pan+UP*0.28,0.191,0.747,Kit.BRONZE,15,true)
		scale.hoop(pan+UP*0.28,UP,0.746,0.043,Kit.TRIM)
		for n: int in 3:
			scale.rod(origin,pan+X.rotated(UP,n*TAU/3.0)*0.748+UP*0.28,0.02,0.02,Kit.TRIM,5)
		kit.halo(pan+UP*0.41,1.14,Color("#ffa54457"))
	kit.masonry(scale,"HarborScales")


func _wreckage() -> void:
	var water: Vector3 = Vector3(0,kit.waterline,0)
	var positions: Array[Vector3] = [
		Map.world(map.center(Site.VAULT))+Vector3(-12.43,0,-8.1),
		Map.world(map.center(Site.WEST))+Vector3(2.42,0,-12.24),
		Map.world(map.center(Site.ARENA))+Vector3(-18.42,0,-6.58),
		Map.world(map.center(Site.LANDING))+Vector3(-17.72,0,-2.16),
		Vector3(105.4,0,85.26), Vector3(80.7,0,34.87), Vector3(129.43,0,68.44),
	]
	for i: int in positions.size():
		var spot: Vector3 = positions[i]+water
		if map.leg > 0:
			var feet: Vector2 = Vector2(spot.x, spot.z) / Map.SCALE
			if map.ground(feet) >= 0 or map.passage(feet, 254.0):
				continue
		var wreck: Node3D = kit.model("04g-wreck",spot-UP*1.53,[-0.41,0.48,-0.28,-1.34][i%4],0.83+(i%4)*0.064)
		wreck.rotation.z = -0.18 if i%2==0 else 0.24
		var ice: Form = Form.new()
		_outcrop(ice,spot+Vector3(-3.2,0,2.64),1.85,7)
		_outcrop(ice,spot+Vector3(4.13,0,1.91),2.74,7)
		kit.masonry(ice,"FrozenHull")
	for loc: Vector3 in [Vector3(39.1,0,48.3),Vector3(54.7,0,17.1),Vector3(83.2,0,12.41),Vector3(15.22,0,79.8),Vector3(54.1,0,44.38),Vector3(25.3,0,21.9),Vector3(53.8,0,69.7)]:
		if map.ground(Vector2(loc.x, loc.z) / Map.SCALE) >= 0 or map.passage(Vector2(loc.x, loc.z) / Map.SCALE, 201.0):
			continue
		var bank: Form = Form.new()
		_outcrop(bank,loc+water,kit.rng.randf_range(1.81,3.69),9)
		kit.masonry(bank,"SaltFangs")


func _winch() -> void:
	var frame: Form = Form.new()
	var base: Vector3 = Map.world(map.features[Site.ARENA])
	for side: int in [-1,1]:
		map.block(map.features[Site.ARENA]+Vector2(95.5*side,0),17.0)
	for side: int in [-1,1]:
		var x: Vector3 = X*1.91*side
		frame.column(base+x,4.06,0.238,Kit.WOOD,Kit.BRONZE)
		frame.beam(base+x+UP*2.76,base+x*0.55+UP*4.0,0.22,0.31,Kit.WOOD)
		frame.chain(base+x*0.71+UP*3.79,base+x*0.71+UP*0.18,0.0,0.042,Kit.IRON)
		frame.beam(base+x*0.71-UP*0.23,base+x*0.71+UP*0.14,0.137,0.245,Kit.IRON)
	frame.beam(base-X*2.44+UP*4.11,base+X*2.44+UP*4.11,0.36,0.31,Kit.WOOD)
	for i: int in 11:
		frame.box(base+Z*(i*0.27-1.35),Vector3(3.12,0.133,0.244),Kit.WOOD.darkened((i%3)*0.07))
	kit.masonry(frame,"CargoLift")
	spindle = Node3D.new()
	spindle.position = base+UP*4.11+Z*0.27
	kit.add_child(spindle)
	var pulley: Form = Form.new()
	pulley.hoop(Vector3.ZERO,Z,0.76,0.094,Kit.BRONZE)
	for i: int in 4:
		var ray: Vector3 = UP.rotated(Z,i*PI/4)*0.86
		pulley.rod(-ray,ray,0.049,0.049,Kit.TRIM,6)
	kit.masonry(pulley,"Pulley",spindle)


func _tackle() -> void:
	for id: Site in [Site.LANDING,Site.HALL,Site.WEST,Site.EAST,Site.REST,Site.VAULT]:
		var debris: Form = Form.new()
		var plaza: Map.Plaza = map.places[id]
		var point: Vector2 = plaza.edge(Vector2.from_angle(2.68+id*1.53)).move_toward(plaza.center,48.0)
		if _close_to_lane(point,28):
			continue
		var pos: Vector3 = Map.world(point)
		if id not in [Site.REST,Site.EAST]:
			debris.crate(pos,0.46,id*0.27+0.32,Kit.WOOD,Kit.IRON)
		else:
			debris.barrel(pos,0.43,1.29,Kit.WOOD.darkened(0.26),Kit.IRON)
		debris.barrel(pos+X*1.14,0.37,1.13,Kit.WOOD,Kit.IRON)
		if id%2==0:
			debris.barrel(pos+Z*1.11,0.32,0.88,Kit.WOOD.darkened(0.13),Kit.IRON)
		else:
			debris.crate(pos+Z*1.08,0.43,-0.23,Kit.WOOD,Kit.BRONZE)
		for i: int in 3:
			debris.hoop(pos+X*1.0+Z+UP*(0.042+i*0.061),UP,0.32,0.045,Kit.TRIM.darkened(0.16),16,4)
		kit.masonry(debris,"Cargo")
		map.block(point+Vector2(19,18),48.0)


func _rigging() -> void:
	var market: Vector3 = Map.world(map.center(Site.HALL))
	var quay: Form = Form.new()
	var frame: Vector3 = market+Vector3(10.38,0.04,-8.62)
	for i: int in 17:
		quay.box(frame+Z*(i*0.306-2.45),Vector3(6.11,0.118,0.297),Kit.WOOD.darkened((i%5)*0.043))
	for i: int in [-1,1]:
		for j: int in [-1,1]:
			var pos: Vector3 = frame+Vector3(i*2.85,0,j*2.29)
			quay.rod(pos-UP*2.51,pos+UP*0.65,0.172,0.151,Kit.WOOD,8,true)
			quay.rod(pos+UP*0.45,pos+UP*0.58,0.184,0.17,Kit.IRON,8)
	var foot: Vector3 = frame+X*0.68
	var end: Vector3 = foot+UP*5.36-X*4.29
	map.block(Vector2(foot.x,foot.z)/Map.SCALE,61)
	quay.column(foot,5.51,0.33,Kit.WOOD,Kit.IRON)
	quay.beam(foot+UP*5.34+X*2.18,end,0.32,0.34,Kit.WOOD)
	quay.beam(foot+UP*2.02,foot+UP*5.29-X*3.13,0.211,0.24,Kit.WOOD)
	quay.hoop(end,Z,0.381,0.064,Kit.BRONZE)
	var load_point: Vector3 = end-UP*2.72
	quay.chain(end,load_point,0.0,0.038,Kit.BRONZE)
	quay.crate(load_point-UP*1.14,0.587,0.083,Kit.WOOD,Kit.IRON)
	for i: int in [-1,1]:
		quay.chain(load_point,load_point-UP*0.58+X*0.48*i,0.0,0.041,Kit.IRON)
	for i: int in 3:
		quay.barrel(frame+Vector3(1.71,0,i*1.16-1.11),0.435,1.26,Kit.WOOD,Kit.IRON)
	kit.lantern(quay,foot+Z*0.48+UP*1.74,1.07)
	kit.masonry(quay,"CustomsCrane")
	var moorings: Form = Form.new()
	for id: Site in [Site.LANDING,Site.VAULT,Site.REST,Site.ARENA]:
		var place: Map.Plaza = map.places[id]
		var angle: float = -2.72 if id==Site.LANDING else [-2.57,-1.38,0.18,-0.62][id%4]
		var edge: Vector2 = map.near_shore(place.center, Vector2.from_angle(angle))
		if _close_to_lane(edge,35):
			continue
		var point: Vector3 = Map.world(edge)
		var shift: Vector3 = point.direction_to(Map.world(place.center)).cross(UP)
		var pin: Vector3 = point+UP*3.32
		moorings.rod(point-UP*1.94,pin+UP*0.49,0.138,0.072,Kit.WOOD,8,true)
		moorings.rod(pin+UP*0.45,pin+UP*0.74,0.128,0.0,Kit.TRIM,6)
		moorings.beam(pin-shift*1.12,pin+shift*1.12,0.098,0.091,Kit.BRONZE)
		var cloth: Color = Color("#802f45")
		for n: int in 12:
			var a: Vector3 = pin-shift*0.85+shift*n*0.141
			var b: Vector3 = a+shift*0.141
			var left: Vector3 = a-UP*(1.71+0.29*cos(n*0.53))+Z*(0.39+0.18*cos(n*0.81))
			var right: Vector3 = b-UP*(1.71+0.29*cos((n+1)*0.53))+Z*(0.39+0.18*cos((n+1)*0.81))
			moorings.face(a,b,right,left,Kit.BRONZE if n in [0,11] else cloth.lightened(0.048*absf(sin(n))))
		moorings.chain(pin+UP*0.23,point+shift*2.06,0.42,0.025,Kit.TRIM)
	kit.masonry(moorings,"PortStandard")


func advance(delta: float) -> void:
	var direction: float = sin(kit.clock*0.47)*0.79
	if map.first or map.second:
		var target: Vector3 = Map.world(map.features[Site.WEST if map.first else Site.REST])-eye
		direction = atan2(target.x,target.z)+sin(kit.clock*0.8)*0.12
	beacon.rotation.y = lerp_angle(beacon.rotation.y,direction,1.0-exp(-delta*2.31))
	turns.x = move_toward(turns.x,1.0 if map.first else 0.0,delta*0.86)
	turns.y = move_toward(turns.y,1.0 if map.second else 0.0,delta*0.86)
	for i: int in 2:
		drums[i].set_shader_parameter("angle",TAU*smoothstep(0.0,1.0,turns[i]))
	dissolve = move_toward(dissolve,1.0 if map.second else 0.0,delta*0.45)
	salt.position.y = -2.93*dissolve
	salt.visible = dissolve < 1.0
	spindle.rotation.z = kit.clock*0.47
