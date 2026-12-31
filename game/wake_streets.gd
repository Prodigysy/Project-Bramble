extends RefCounted

const Kit = preload("res://game/wake_kit.gd")
const Form = Kit.Form
const Map = Kit.Map
const Region = Map.Region
const Site = Map.Site
const X: Vector3 = Vector3.RIGHT
const Y: Vector3 = Vector3.UP
const Z: Vector3 = Vector3.BACK
const DARK: Color = Color("#282731")
const OAK: Color = Color("#673c28")
const BRASS: Color = Color("#a16c38")
const GILT: Color = Color("#d8aa69")
const LINEN: Color = Color("#c0a789")
const INK: Color = Color("#1e1724")
const STRAW: Color = Color("#a6824b")
const TEAL: Color = Color("#2d9c8d")
const CLOTH: Array[Color] = [Color("#8c2841"), Color("#2e7168"), Color("#4c437c")]
const FLOWER: Array[Color] = [Color("#b28fd0"), Color("#603780"), Color("#c5a6cf"), Color("#9c6cbd")]

var kit: Kit
var map: Map
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var turners: Array[Node3D] = []
var pendulums: Array[Node3D] = []
var entrance: Node3D
var ink: Color
var copper: Color
var relic: Color
var reserved: Array[Vector3] = []
var frontage: Dictionary[Vector3, PackedVector2Array] = {}


func build(scene: Kit) -> void:
	kit = scene
	map = kit.map
	rng.seed = 713873 + int(map.region) * 389 + map.map_seed
	ink = kit.slab.darkened(0.26)
	copper = [Color("#66635c"), Color("#925330"), Color("#b38451")][map.region]
	relic = [Color("#73bed168"), Color("#51d29624"), Color("#a98aff39")][map.region]
	reserved.assign(map.solids)
	for road: Map.Road in map.roads:
		_threshold(road)
	_basin()
	for id: Site in Site.values():
		if id != Site.ARENA:
			_square(id)
	_floor_detail()
	_entrance()


func _plot(site: Site, radius: float, shift: Vector2, edge: bool = false) -> Vector3:
	var root: Vector2 = map.center(site)
	var desired: Vector2 = root + shift / Map.SCALE
	var district: Map.District = map.districts[map.places[site].land]
	var r: float = radius / Map.SCALE
	var margin: float = r * (0.50 if edge else 1.02)
	var score: float = 1520.0 * 1520.0
	var best: Vector2 = Vector2.INF
	for spot: Vector2 in _frontage(district, margin):
		var cost: float = spot.distance_squared_to(desired) + spot.distance_squared_to(root) * 0.39
		if cost >= score or root.distance_to(spot) < r + 231.0:
			continue
		if map.passage(spot, r + 71.0) or map.spawn.distance_to(spot) < r + 234.0:
			continue
		var taken: bool = false
		for center: Vector2 in map.features:
			if center.distance_to(spot) < r + 218.0:
				taken = true
				break
		if taken:
			continue
		for disk: Vector3 in reserved:
			if spot.distance_to(Vector2(disk.x, disk.y)) < disk.z + r + 26.0:
				taken = true
				break
		if not taken:
			best = spot
			score = cost
	if best == Vector2.INF:
		return Vector3.INF
	reserved.append(Vector3(best.x, best.y, r))
	return Map.world(best)


func _frontage(district: Map.District, margin: float) -> PackedVector2Array:
	var key: Vector3 = Vector3(district.bounds.position.x, district.bounds.position.y, margin)
	if not frontage.has(key):
		var samples: PackedVector2Array = PackedVector2Array()
		var shapes: Array[PackedVector2Array] = Geometry2D.offset_polygon(district.rim, -margin, Geometry2D.JOIN_MITER)
		for rim: PackedVector2Array in shapes:
			for i: int in rim.size():
				var count: int = ceili(rim[i - 1].distance_to(rim[i]) / 72.0)
				for k: int in count:
					samples.append(rim[i - 1].lerp(rim[i], float(k) / count))
		frontage[key] = samples
	return frontage[key]


func _solid(point: Vector3, radius: float) -> void:
	map.block(Vector2(point.x,point.z) / Map.SCALE, radius / Map.SCALE)


func _wall(point: Vector3, turn: float, length: float, half_depth: float, count: int) -> void:
	for i: int in count:
		var offset: float = length * ((i+0.5)/count - 0.5)
		_solid(point + X.rotated(Y, turn)*offset, half_depth)


func _square(id: Site) -> void:
	var cluster: Form = Form.new()
	var which: int = int(id)
	var stamp: int = (which * 7 + map.region * 2) % 5
	var yaw: float = -0.07 + (which%4 - 1.5)*0.167
	var ray: Vector2 = Vector2(-7.3 if which % 2 == 0 else 7.1, -6.73 + 1.19*(which % 3))
	if id == Site.LANDING:
		ray = [Vector2(-6.43, -4.46), Vector2(-2.41, -7.29), Vector2(-6.41, -6.54)][map.region]
	if id in [Site.MARKET, Site.VAULT, Site.SANCTUARY, Site.COVE, Site.FORT]:
		ray = Vector2(-9.04 if which%2 else 8.82, -4.61)
	var at: Vector3 = _plot(id, 3.08, ray)
	if at != Vector3.INF:
		match map.region:
			Region.HARBOR:
				if id in [Site.WEST, Site.LINK, Site.NORTH, Site.HUNT, Site.SANCTUARY, Site.COVE]:
					_derrick(cluster, at, yaw, id == Site.COVE)
				elif id in [Site.LANDING, Site.ENTRY, Site.PASS, Site.EAST, Site.SOUTH, Site.VAULT]:
					_awning(cluster, at, yaw, id == Site.ENTRY or id == Site.SOUTH)
				elif id in [Site.RUINS, Site.ALTAR, Site.REST, Site.WATCH]:
					_wreck(cluster, at, yaw)
				else:
					_lodge(cluster, at, yaw, stamp)
			Region.KILNS:
				if id in [Site.LANDING, Site.LOCK, Site.MARKET, Site.NORTH, Site.FOCUS, Site.ALTAR, Site.LINK, Site.WATCH]:
					_pistons(cluster, at, yaw)
				elif id in [Site.ENTRY, Site.HEIGHTS, Site.SOUTH, Site.WEST, Site.COVE, Site.HUNT, Site.RUINS, Site.EAST]:
					_forge(cluster, at, yaw)
				else:
					_lodge(cluster, at, yaw, stamp)
			Region.ARCHIVE:
				if id in [Site.LANDING, Site.ENTRY, Site.FORT, Site.NORTH, Site.COVE, Site.HUNT, Site.ALTAR]:
					_reading(cluster, at, yaw)
				elif id in [Site.PASS,Site.SANCTUARY, Site.FOCUS, Site.REST, Site.MARKET, Site.LINK]:
					_orchard(cluster, at, stamp)
				else:
					_gallery(cluster, at, yaw)
	var corner: Vector3 = _plot(id, 1.62, Vector2(-ray.x*1.23, -2.73))
	if corner != Vector3.INF:
		if map.region == Region.HARBOR:
			_cargo(cluster, corner, yaw + 0.34, which)
		elif map.region == Region.KILNS:
			_product(cluster, corner, yaw - 0.41, which)
		else:
			_candles(cluster, corner, yaw - 0.19)
	var edge: Vector3 = _plot(id, 1.31, Vector2(-7.3+which%3*7.04, 7.28), true)
	if edge != Vector3.INF:
		_brazier(cluster, edge, which%3!=1)
		if map.region == Region.ARCHIVE:
			_climber(cluster, edge + Y*1.88, 0.81, 11)
	var shard: Vector3 = _plot(id, 1.09, Vector2(8.7, 5.19))
	if shard != Vector3.INF:
		_cache(cluster, shard, which)
	kit.masonry(cluster, "Ward" + str(id))


func _threshold(road: Map.Road) -> void:
	var from: Map.District = map.districts[road.start]
	var ends: Array[Map.District] = [from, map.districts[road.finish]]
	for k: int in 2:
		var port: Form = Form.new()
		var t: float = 0.0
		for n: int in 101:
			t = n*0.01 if k==0 else 1.0-n*0.01
			if not ends[k].contains(road.at(t)):
				break
		var center: Vector3 = Map.world(road.at(t))
		var dir: Vector3 = Map.world(road.tangent(t)).normalized()
		var side: Vector3 = dir.cross(Y)
		var width: float = road.half*Map.SCALE
		for m: int in [-1,1]:
			var foot: Vector3 = center + side * m * (width + 0.19)
			foot.y = kit.waterline - 0.62
			var h: float = 3.86 if road.gate == Map.Gate.FINAL else 2.69
			var head: Vector3 = Vector3(foot.x, h, foot.z)
			port.column(foot,h-foot.y,0.44,ink,copper)
			port.rod(head,head+Y*0.27,0.79,0.67,GILT,8,true)
			if map.region == Region.ARCHIVE:
				port.hoop(head+Y*0.81,Z,0.57,0.052,GILT)
				_climber(port,head + Y*0.28, 0.77, 9)
			elif map.region == Region.HARBOR:
				port.chain(head, head-Y*1.89+dir*m*2.18,0.31,0.044,BRASS)
				port.rod(foot-Y*0.21,head+Y*1.13,0.18,0.12,OAK,9)
			else:
				port.rod(head+Y*0.22, head+Y*0.46, 0.59, 0.49, DARK, 8, true)
				port.rod(head+Y*0.46, head+Y*0.57, 0.52, 0.44, relic, 8, true)
			kit.lantern(port,head+Y*0.36,1.31)
			if map.ground(Vector2(foot.x,foot.z)/Map.SCALE) >= 0:
				_solid(foot,0.41)
		kit.masonry(port,"Gateway")


func _brazier(batch: Form, point: Vector3, tall: bool) -> void:
	var h: float = 2.19 if tall else 1.13
	batch.column(point, h, 0.26, ink, BRASS)
	batch.rod(point+Y*(h-0.18),point+Y*(h+0.23),0.22,0.62,DARK,10,true)
	batch.ring(point+Y*(h+0.18),0.61,0.081,0.093,GILT,10)
	for i: int in 7:
		var d: Vector3 = X.rotated(Y, TAU*i/7)
		var p: Vector3 = point+d*0.34+Y*(h+0.24)
		batch.blade(p, p+Y*0.24-d*0.07,p+Y*rng.randf_range(0.44,0.97)-d*0.26,d.cross(Y)*0.16,Kit.FLAME if i%2 else relic)
	var center: Vector3 = point+Y*(h+0.71)
	kit.halo(center, 1.64, Color("#ffa34873"))
	kit.light_at(center,Color("#ffaf54"),3.64,6.18)
	_solid(point, 0.39)


func _cache(batch: Form, p: Vector3, id: int) -> void:
	var turn: float = id*1.17
	var side: Vector3 = X.rotated(Y,turn)
	var dark: Color = OAK.darkened(id%3*0.087)
	match map.region:
		Region.HARBOR:
			batch.barrel(p,0.45,1.16,dark,BRASS)
			batch.crate(p+side*0.93,0.419,turn,Kit.WOOD,DARK)
			batch.hoop(p+Y*1.211,Y,0.304,0.038,LINEN,15,4)
		Region.KILNS:
			batch.box(p+Y*0.15, Vector3(1.94,0.29,1.01),DARK,Basis(Y,turn))
			for i: int in 9:
				var pos: Vector3 = p + side*(i%3-1)*0.56 + Y*(0.39+floori(i/3.0)*0.231)
				batch.box(pos, Vector3(0.52,0.224,0.96), copper.lightened(0.2*rng.randf()),Basis(Y,turn))
		Region.ARCHIVE:
			_books(batch,p,turn,6)
			_books(batch,p+side*0.77,turn*0.9,3)
			kit.lantern(batch,p-side*0.52,0.96)
	_solid(p + side*0.23,0.71)


func _derrick(b: Form, point: Vector3, turn: float, collapsed: bool) -> void:
	var right: Vector3 = X.rotated(Y,turn)
	var forward: Vector3 = Z.rotated(Y,turn)
	for s: int in [-1,1]:
		var post: Vector3 = point + right*s*1.65
		b.column(post,3.98,0.177,OAK,BRASS)
		b.beam(post+forward*1.18,post+Y*2.15,0.17,0.21,Kit.WOOD)
		b.beam(post-forward*0.91,post+Y*1.61,0.14,0.19,OAK)
		b.rod(post+Y*3.93,post+Y*4.68,0.24,0.071,BRASS,8,true)
		kit.lantern(b,post+forward*0.46+Y*0.927,1.08)
		b.beam(post+Y*2.87,post+Y*3.97-right*0.84*s,0.11,0.21,Kit.WOOD)
	b.beam(point+Y*3.98-right*2.21,point+Y*3.98+right*2.21,0.34,0.41,OAK)
	var at: Vector3 = point+Y*3.47+forward*0.18
	var roll: Form = Form.new()
	roll.rod(-X*1.41,X*1.41,0.38,0.38,OAK,12,true)
	for j: int in [-1,1]:
		roll.rod(X*j*1.43,X*j*1.32,0.69,0.69,copper,16,true)
		roll.rod(X*j*1.44,X*j*1.65,0.184,0.152,BRASS,10,true)
		roll.hoop(X*j*1.51,X,0.72,0.053,GILT,24,5)
	for j: int in 10:
		roll.hoop(X*(j*0.101-0.464),X,0.399,0.048,STRAW,16,5)
	var drum: Node3D = kit.masonry(roll,"TimberDrum")
	drum.position = at
	drum.rotation.y = turn
	turners.append(drum)
	if collapsed:
		kit.model("04g-wreck",point-Y*0.35-forward*0.72,turn,0.382,0.113)
	else:
		var net: Form = Form.new()
		var root: Vector3 = at + forward*0.39
		net.chain(Vector3.ZERO,-Y*0.64,0,0.042,BRASS)
		for j: int in 12:
			var q: Vector3 = X.rotated(Y,TAU*j/12)
			net.tube(PackedVector3Array([-Y*0.59,q*0.72-Y*1.74,q*0.716-Y*2.31,-Y*2.59]),PackedFloat32Array([0.026,0.037,0.033,0.023]),STRAW,4)
		for j: int in 4:
			net.hoop(-Y*(1.71+0.19*j),Y,0.718,0.022,STRAW,16,4)
		net.ellipsoid(-Y*1.94, Vector3(0.657,0.555,0.657),DARK)
		for j: int in 9:
			net.ellipsoid(-Y*1.63 + X.rotated(Y,j*2.4)*0.43,Vector3(0.18,0.316,0.21),kit.curb,6,4)
		var load_mesh: Node3D = kit.masonry(net,"HoistedSalt")
		load_mesh.position = root
		pendulums.append(load_mesh)
	_wall(point,turn,4.0,1.07,3)


func _awning(b: Form, p: Vector3, yaw: float, fish: bool) -> void:
	var right: Vector3 = X.rotated(Y,yaw)
	var outward: Vector3 = Z.rotated(Y,yaw)
	var tint: Color = Color("#306a71") if fish else CLOTH[0]
	var wood: Color = OAK.lightened(0.13)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var foot: Vector3 = p + right * 2.19*s + outward * t*1.04
			b.rod(foot,foot + Y*3.36,0.11,0.082,OAK,7,true)
			b.rod(foot + Y*3.37,foot + Y*3.81,0.127,0.008,GILT,7,true)
			b.rod(foot + Y*0.19,foot + Y*0.34,0.14,0.138,DARK,8)
		b.beam(p+right*2.46+Y*2.88+outward*s, p-right*2.46+Y*2.88+outward*s,0.19,0.139,wood)
	kit.lantern(b,p-right*2.19+Z*1.16+Y*0.82,1.13)
	for n: int in 12:
		var a: float = n/12.0
		var m: float = a + 1.0/12.0
		var left: Vector3 = p + right*(a*5.0-2.5) + Y*(2.93 - 0.21*sin(a*PI))
		var next: Vector3 = p + right*(m*5.0-2.5) + Y*(2.93 - 0.21*sin(m*PI))
		var cloth: Color = (tint if n%4<2 else LINEN).darkened(0.22*rng.randf())
		for j: int in [-1,1]:
			var skirt: Vector3 = outward*1.31*j
			var hem: float = 0.34 + 0.093*(n%2)
			b.face(left+Y*0.62, next+Y*0.62, next+skirt, left+skirt, cloth)
			b.face(left+skirt,next+skirt,next+skirt-Y*hem,left+skirt-Y*hem,cloth.darkened(0.14))
			b.beam(left+skirt-Y*hem,next+skirt-Y*hem,0.036,0.043,BRASS)
	b.box(p+Y*0.44+outward*0.83,Vector3(3.66,0.86,0.83),OAK,Basis(Y,yaw))
	b.box(p+Y*0.91+outward*0.79,Vector3(3.96,0.14,1.03),wood,Basis(Y,yaw))
	for i: int in 4:
		var loc: Vector3 = p + right*(i-1.5)*0.911+outward*0.76+Y*1.01
		b.rod(loc,loc+Y*0.166,0.33,0.42,BRASS,8,true)
		for j: int in 6:
			var v: Vector3 = loc+Y*(0.223+0.055*(j%3))+right*rng.randf_range(-0.219,0.216)+outward*rng.randf_range(-0.166,0.168)
			var hue: Color = [Color("#7395a1"), Color("#e9bf7f"), Color("#ba743b"), Color("#784e56")][i]
			b.ellipsoid(v,Vector3(0.125,0.094,0.225 if fish else 0.12),hue,6,4,Basis(Y,yaw+j*1.19))
	b.barrel(p+right*2.71,0.47,1.21,OAK,BRASS)
	_wall(p,yaw,4.87,1.24,3)


func _wreck(b: Form, p: Vector3, yaw: float) -> void:
	var at: Vector3 = p+Y*0.07
	kit.model("04c-anchor",at,yaw,1.14,0.41)
	for i: int in 18:
		var angle: float = rng.randf()*TAU
		var pos: Vector3 = at+X.rotated(Y,angle)*rng.randf_range(0.84,1.76)
		var size: float = rng.randf_range(0.31,0.82)
		b.box(pos,Vector3(0.46,size,0.36),kit.curb.lightened(i%3*0.19),Basis(Y,angle)*Basis(Z,i*0.23))
	_solid(p,1.74)


func _cargo(b: Form, p: Vector3, yaw: float, n: int) -> void:
	var dir: Vector3 = X.rotated(Y,yaw)
	var side: Vector3 = Z.rotated(Y,yaw)
	if n%3 == 0:
		kit.model("04b-capstan", p, yaw, 1.04, 0.23)
		b.ring(p,0.91,0.12,0.089,BRASS)
	else:
		b.crate(p+dir*0.25,0.73,yaw,Kit.WOOD,DARK)
		b.crate(p+dir*0.39+Y*1.46,0.41,yaw+0.27,OAK,copper)
		b.barrel(p-dir*1.09,0.48,1.17,OAK,DARK)
	b.barrel(p-dir*0.67+side*1.08,0.395,0.86,Kit.WOOD,BRASS)
	for i: int in 5:
		b.hoop(p+dir*0.46+side*1.21+Y*(0.054+0.071*i),Y,0.48-i*0.024,0.053,STRAW,16,4)
	_solid(p,1.331)


func _lodge(batch: Form, point: Vector3, turn: float, stamp: int) -> void:
	var x: Vector3 = X.rotated(Y, turn)
	var out: Vector3 = Z.rotated(Y, turn)
	var harbor: bool = map.region == Region.HARBOR
	var span: float = 2.73 if harbor else 3.02
	var deep: float = 1.94 if harbor else 1.29
	var foot: Vector3 = point + out * deep
	var tint: Color = Color("#d69a58") if harbor else Color("#77cdae")
	var scale: float = 0.79 + 0.019 * stamp
	if harbor:
		kit.model("04h-customs", point - x*(1.04*scale) + out*0.12, turn, scale, 0.23)
		kit.halo(point + out*1.52 + Y*5.61*scale, 1.21, Color("#ffb35751"))
		kit.light_at(point+out*2.35+Y*4.76*scale, tint, 1.73, 4.1)
	else:
		kit.model("05g-gallery", point, turn, 0.46, 0.26)
		for j: int in 4:
			var pipe: Vector3 = point - out*0.98 + x*(j*0.46-1.42)
			var top: Vector3 = pipe + Y*(5.72+sin(j*3.86+stamp)*1.32)
			batch.rod(pipe,top,0.19,0.168,copper,9)
			for k: int in 3:
				var collar: Vector3 = top - Y * (0.25+k*0.86)
				batch.rod(collar,collar+Y*0.12,0.223,0.208,DARK,9)
		var grate: Vector3 = foot + Y*1.59
		batch.ring(foot + Y*0.256, 1.07,0.078,0.06,BRASS)
		kit.ray(grate+out*3.83-Y*1.53,Y*5.3-out*4.14,1.66,Color("#92e1d43d"))
		kit.light_at(grate + out, tint, 2.31, 5.18)
	for i: int in 3:
		batch.box(foot + Y*(0.183-i*0.071) + out*(i*0.245-0.18), Vector3(2.24+i*0.48,0.156,0.477), ink.lightened(0.074*i), Basis(Y,turn))
	for i: int in [-1,1]:
		var sill: Vector3 = foot + x*(span-0.64)*i
		batch.column(sill, 1.31, 0.192, ink, BRASS)
		batch.rod(sill+Y*1.13,sill+Y*1.39,0.28,0.25,GILT,8,true)
		batch.chain(sill+Y*1.26,sill+Y*1.46-out*1.14+x*0.59*i,0.37,0.026,copper)
		if i<0:
			kit.lantern(batch,sill+Y*1.39,1.14)
		else:
			var crest: Vector3 = sill+Y*1.73
			batch.hoop(crest,out,0.38,0.062,BRASS)
			batch.rod(crest-Y*0.41,crest+Y*0.49,0.071,0.047,GILT,7)
			batch.beam(crest-x*0.24,crest+x*0.24,0.076,0.071,BRASS)
	_wall(point,turn,span*1.91,deep,3)


func _pistons(b: Form, point: Vector3, yaw: float) -> void:
	var side: Vector3 = X.rotated(Y, yaw)
	var face: Vector3 = Z.rotated(Y, yaw)
	b.box(point+Y*0.19,Vector3(5.41,0.42,2.4),ink,Basis(Y,yaw))
	b.box(point+Y*0.39,Vector3(5.56,0.103,2.51),BRASS,Basis(Y,yaw))
	for i: int in [-1,1]:
		var chamber: Vector3 = point + side*i*1.72
		b.column(chamber,3.8,0.37,DARK,BRASS)
		b.rod(chamber+Y*0.55,chamber+Y*2.85,0.761,0.761,copper,16,true)
		for j: int in 6:
			var at: Vector3 = chamber+Y*(0.6+j*0.437)
			b.rod(at,at+Y*0.107,0.81,0.81,ink,16,true)
		var neck: Vector3 = chamber+Y*3.71
		var tip: Vector3 = chamber + Y*5.04 + face*0.91
		b.tube(PackedVector3Array([neck,neck+Y*1.03,neck+Y*1.33+face*0.24,tip]),PackedFloat32Array([0.25,0.25,0.25,0.22]),BRASS,8)
		b.rod(tip,tip+face*0.11,0.34,0.32,DARK,12,true)
		kit.ray(tip+face*0.32,Vector3(-1.16,4.76,-1.7),1.01,Color("#d2b88e85"))
		b.beam(neck+Y*0.43,neck-side*i*1.72+Y*0.43,0.33,0.39,BRASS)
		for k: int in 2:
			var port: Vector3 = chamber+face*0.754+Y*(1.09+k*1.07)
			b.rod(port,port+face*0.15,0.283,0.27,DARK,12,true)
			b.rod(port+face*0.15,port+face*0.175,0.18,0.18,Kit.FLAME,12,true)
	var rotor: Form = Form.new()
	for i: int in 24:
		var angle: float = i*TAU/24
		var r: Vector3 = X.rotated(Z,angle)
		rotor.box(r*1.13, Vector3(0.231,0.156,0.25),GILT,Basis(Z,angle))
		if i%4 == 0:
			rotor.rod(Vector3.ZERO, r*1.042,0.119,0.073,BRASS,6)
	rotor.hoop(Vector3.ZERO,Z,1.027,0.133,copper,36,6)
	rotor.rod(-Z*0.94,Z*0.3,0.23,0.23,DARK,12,true)
	rotor.rod(Z*0.31,Z*0.48,0.196,0.149,GILT,8,true)
	var wheel: MeshInstance3D = kit.masonry(rotor,"Flywheel")
	wheel.position = point+Y*1.92+face*1.11
	wheel.rotation.y = yaw
	wheel.set_meta("wheel",true)
	turners.append(wheel)
	kit.light_at(point+Y*1.86+face*1.71,Color("#ff7b32"),2.66,6.11)
	_wall(point,yaw,5.25,1.19,4)


func _forge(b: Form, point: Vector3, yaw: float) -> void:
	var dir: Vector3 = Z.rotated(Y,yaw)
	kit.model("05a-kiln", point, yaw, 0.896, 0.24)
	var base: Vector3 = point + dir*2.6
	for i: int in 3:
		b.rod(point+Y*(1.19+0.4*i),point+Y*(1.26+0.4*i),2.93,2.91,BRASS if i==0 else DARK,20)
	for i: int in [-1,1]:
		var post: Vector3 = base+dir.cross(Y)*1.31*i
		b.column(post,1.71,0.17,ink,copper)
		b.hoop(post+Y*1.97,dir,0.264,0.042,BRASS)
	b.rod(point+Y*6.8,point+Y*6.94,1.07,1.1,DARK,16,true)
	b.rod(point+Y*6.95,point+Y*6.99,0.89,0.89, Color("#ae461887"), 16,true)
	for j: int in 5:
		var arm: Vector3 = X.rotated(Y, yaw+j*PI/5.0)
		b.beam(point+Y*7.04+arm*0.97,point+Y*7.04-arm*0.97,0.071,0.043,DARK)
	b.ring(point+Y*7.01,0.89,0.083,0.072,BRASS,24)
	kit.ray(point+Y*6.93,Vector3(-1.11,5.36,0.86),1.57,Color("#ff7e4277"))
	kit.halo(base+Y*1.39,2.69,Color("#ff521189"))
	kit.light_at(base+Y*1.86,Color("#ff8031"),4.04,7.61)
	_solid(point,2.94)


func _product(b: Form, p: Vector3, yaw: float, n: int) -> void:
	var dir: Vector3 = X.rotated(Y,yaw)
	if n%3 == 2:
		kit.model("05c-crucible",p,yaw,0.773,0.18)
		kit.halo(p+Y*1.55,1.67,Color("#ff5e1175"))
		kit.light_at(p+Y*1.61,Color("#ff8e27"),2.72,4.8)
	elif n%3 == 1:
		kit.model("05h-bench",p,yaw,1.18,0.32)
		b.crate(p+dir*1.5,0.38,yaw,OAK,DARK)
		kit.light_at(p+Y*1.85+Z*0.42,Color("#46cd9d"),1.38,4.32)
	else:
		var side: Vector3 = Z.rotated(Y,yaw)
		b.box(p+Y*0.46, Vector3(2.84,0.91,1.48),OAK,Basis(Y,yaw))
		b.box(p+Y*0.71, Vector3(2.97,0.184,1.61),copper,Basis(Y,yaw))
		for i: int in 9:
			var at: Vector3 = p+Y*0.9 + dir*(0.81 - (i%3)*0.81) + side*(floori(i/3.0)-1)*0.41
			var upper: Vector3 = at + Y*rng.randf_range(0.31,1.05)
			var hue: Color = relic if i%2 else Color("#7299ce68")
			b.rod(at,upper,0.19,0.183,hue,8)
			b.rod(upper,upper+Y*0.18,0.181,0.07,hue,8,true)
			b.rod(upper+Y*0.18,upper+Y*0.23,0.091,0.097,BRASS,6,true)
	_solid(p,1.22)


func _books(b: Form, point: Vector3, yaw: float, n: int) -> void:
	var offsets: Array[Color] = [Color("#8e3137"), Color("#355659"), OAK, Color("#403561"), Color("#856334")]
	var base: Vector3 = point
	for i: int in n:
		var turn: float = yaw + rng.randf_range(-0.4,0.43)
		var size: Vector3 = Vector3(0.488,rng.randf_range(0.094,0.158),0.646)
		var leather: Color = offsets[i%5]
		var binding: Vector3 = X.rotated(Y,turn)
		var axis: Basis = Basis(Y,turn)
		b.box(base+Y*size.y*0.52,size,LINEN,axis)
		b.box(base+Y*size.y,Vector3(0.521,0.025,0.679),leather,axis)
		b.box(base+Y*size.y*0.53-binding*0.23,Vector3(0.073,size.y,0.671),leather,axis)
		base += Y*(size.y+0.021)


func _reading(b: Form, at: Vector3, yaw: float) -> void:
	var outward: Vector3 = Z.rotated(Y,yaw)
	var side: Vector3 = X.rotated(Y,yaw)
	var origin: Vector3 = at-outward*0.61
	kit.model("06g-stacks", origin, yaw, 0.867, 0.24)
	_wall(origin, yaw, 5.32, 1.116, 4)
	_climber(b, origin + side*1.75 + Y*6.27 + outward*0.98, 1.44, 21)
	var desk: Vector3 = at+outward*1.36
	b.box(desk+Y*0.51,Vector3(3.43,1.11,1.04),OAK,Basis(Y,yaw))
	b.box(desk+Y*1.11,Vector3(3.67,0.124,1.36),BRASS,Basis(Y,yaw))
	b.box(desk+Y*1.19,Vector3(3.68,0.06,1.34),Kit.WOOD,Basis(Y,yaw))
	_books(b,desk+Y*1.23-side*1.16,yaw,5)
	_books(b,desk+Y*1.23+side*0.66,yaw,2)
	_wall(desk,yaw,3.37,0.73,3)
	kit.lantern(b, desk+Y*1.24+side*1.43, 0.8)
	for i: int in [-1,1]:
		var rail: Vector3 = origin+side*(1.51+i*0.38)+outward*2.34
		b.beam(rail,rail+Y*5.46-outward*1.46,0.081,0.09,Kit.WOOD)
		if i==1:
			for j: int in range(1,13):
				var r: Vector3 = rail + (Y*5.46-outward*1.46)*(j/12.0)
				b.beam(r-side*0.78,r,0.07,0.066,GILT if j%4==0 else OAK)


func _climber(b: Form, pos: Vector3, scale: float, count: int) -> void:
	for i: int in count:
		var origin: Vector3 = pos+X.rotated(Y,i*2.4)*scale*rng.randf_range(0.11,1.38)
		var down: Vector3 = Vector3(rng.randf_range(-0.34,0.34),-rng.randf_range(0.48,1.71),rng.randf_range(-0.21,0.16))*scale
		var moss: Color = Color("#405433") if i%2 else Color("#3d604c")
		var hue: Color = FLOWER[i%4]
		b.ellipsoid(origin,Vector3(0.57,0.36,0.528)*scale,moss,6,4)
		b.rod(origin,origin+down,0.044,0.009,moss,5)
		for k: int in 6:
			var angle: float = 2.4*(i+k)
			var radial: Vector3 = X.rotated(Y,angle)
			var spot: Vector3 = origin+down*((k+0.75)/6.0)+radial*0.13
			var size: float = scale*(1-k*0.123)
			b.ellipsoid(spot, Vector3(0.211,0.32,0.185)*size, hue.darkened(rng.randf_range(0.0,0.176)),6,3)
			b.blade(spot,spot+radial*0.13,spot+radial*(0.23*size)-Y*0.198,radial.cross(Y)*0.088*size,hue.lightened(0.18))


func _orchard(b: Form, point: Vector3, stamp: int) -> void:
	b.rod(point,point+Y*0.38,2.32,2.38,kit.slab,12,true)
	b.ring(point+Y*0.37,2.28,0.17,0.12,GILT,24)
	b.rod(point+Y*0.46,point+Y*0.49,2.17,2.17,Color("#284967"),18,true)
	var oak: Color = Color("#463034")
	var a: Vector3 = point+X*0.28+Y*2.14
	var tip: Vector3 = point-X*0.28+Y*3.67
	b.tube(PackedVector3Array([point,a,tip,point+Y*5.12]),PackedFloat32Array([0.62,0.377,0.29,0.131]),oak,8,0.09)
	for i: int in 6:
		var dir: Vector3 = X.rotated(Y,stamp+i*2.4)
		var start: Vector3 = a.lerp(tip,i*0.196)
		var end: Vector3 = start + dir*rng.randf_range(1.7,2.82)+Y*rng.randf_range(1.2,2.43)
		var middle: Vector3 = start.lerp(end,0.53)+Y*0.47
		b.tube(PackedVector3Array([start,middle,end]),PackedFloat32Array([0.226,0.164,0.055]),oak,7,0.05)
		b.tube(PackedVector3Array([a-Y*0.94,point+dir*0.96+Y*0.67,point+dir*2.14+Y*0.46]),PackedFloat32Array([0.296,0.18,0.031]),oak,7,0.06)
		_climber(b,end,1.19,7)
		if i%2==1:
			var lamp: Vector3 = middle-Y*1.26
			b.chain(middle,lamp,0.04,0.021,BRASS)
			kit.lantern(b,lamp-Y*0.9,0.67)
	_solid(point,2.19)


func _gallery(b: Form, p: Vector3, yaw: float) -> void:
	var side: Vector3 = X.rotated(Y,yaw)
	for signum: int in [-1,1]:
		var foot: Vector3 = p+side*1.67*signum
		b.column(foot,5.1,0.39,kit.curb,GILT)
		b.column(foot+Y*5.55,1.31,0.21,ink,BRASS)
		b.rod(foot+Y*6.74,foot+Y*7.52,0.24,0.008,GILT,7,true)
		var origin: Vector3 = foot+Y*4.44
		var last: Vector3 = origin
		for i: int in range(1,13):
			var t: float = i*PI/24
			var to: Vector3 = p+Y*(4.44+1.86*sin(t))+side*signum*1.67*cos(t)
			b.beam(last,to,0.49,0.418,ink)
			b.rod(last+Z*0.29,to+Z*0.29,0.068,0.068,GILT,5)
			last=to
		_solid(foot,0.73)
	b.chain(p+Y*6.28,p+Y*4.3,0.06,0.031,GILT)
	kit.lantern(b,p+Y*3.04,1.046)
	_climber(b,p+Y*5.56-side*1.51,1.19,16)
	kit.ray(p+Y*2.67,Vector3(1.29,9.42,-3.22),2.12,Color("#9ab6ef69"))


func _candles(b: Form, p: Vector3, yaw: float) -> void:
	var side: Vector3 = X.rotated(Y,yaw)
	b.rod(p,p+Y*0.29,1.2,1.063,kit.curb,8,true)
	b.rod(p+Y*0.27,p+Y*1.21,0.81,0.61,ink,10,true)
	b.ring(p+Y*1.06,0.736,0.132,0.121,BRASS,10)
	b.rod(p+Y*1.13,p+Y*1.24,0.71,0.97,kit.slab,12,true)
	for j: int in 5:
		var base: Vector3 = p+Y*1.238+side*(j-2.0)*0.282
		var wick: Vector3 = base + Y*rng.randf_range(0.22,0.74)
		b.rod(base,wick,0.084,0.071,LINEN,8,true)
		b.ellipsoid(wick+Y*0.104,Vector3(0.048,0.139,0.048),Kit.FLAME,7,4)
	kit.halo(p+Y*1.85,1.34,Color("#ffc45c65"))
	kit.light_at(p+Y*1.92, Color("#ffb557"), 2.66, 4.81)
	_solid(p,1.04)


func _basin() -> void:
	var center: Vector3 = Map.world(map.center(Site.ARENA))
	var seal: Form = Form.new()
	var radius: float = [14.08,13.01,13.92][map.region]
	seal.ring(center + Y*0.018, radius, 0.091, 0.017, BRASS, 144)
	seal.ring(center + Y*0.014, radius - 0.31, 0.033, 0.016, GILT, 144)
	for i: int in 24:
		var dir: Vector3 = X.rotated(Y, i*TAU/24)
		var at: Vector3 = center + dir*radius
		var point: Vector2 = Vector2(at.x,at.z)/Map.SCALE
		if not map.districts[4].contains(point, 26.0):
			continue
		var end: Vector3 = at-dir*(1.68 if i%3==0 else 0.68)
		seal.blade(at + dir*0.44 + Y*0.027,at+Y*0.027,end+Y*0.027,dir.cross(Y)*(0.27 if i%3==0 else 0.14),GILT)
		if i%2==1 or map.passage(point, 126.0):
			continue
		var post: Vector3 = at + dir * 2.45
		var feet: Vector2 = Vector2(post.x,post.z)/Map.SCALE
		if map.passage(feet, 107.0) or feet.distance_to(map.features[Site.ARENA]) < 227:
			continue
		if not map.districts[4].contains(feet):
			post.y = kit.waterline
			seal.rod(post-Y*0.72,post-Y*kit.waterline,1.34,1.229,ink,10,true)
			post.y = 0.0
		if map.region == Region.HARBOR:
			seal.column(post,3.21,0.27,OAK,copper)
			seal.rod(post+Y*3.13,post+Y*5.31,0.184,0.08,copper,7,true)
			seal.beam(post+Y*4.68-dir*0.69,post+Y*4.68+dir*0.69,0.106,0.09,GILT)
			kit.lantern(seal,post+Y*2.08-dir*0.42,1.12)
		elif map.region == Region.KILNS:
			_brazier(seal,post,true)
		else:
			seal.column(post,4.76,0.416,ink,copper)
			_climber(seal,post+Y*4.88,1.14,12)
			kit.lantern(seal,post+Y*3.14-dir*0.53,1.19)
		_solid(post,0.56)
	kit.masonry(seal,"TidalBasin")


func _floor_detail() -> void:
	for index: int in map.places.size():
		var plaza: Map.Plaza = map.places[index]
		var pattern: Form = Form.new()
		var dye: Color = Color("#628586") if map.region == Region.HARBOR else Color("#4b423d") if map.region == Region.KILNS else Color("#516957")
		for n: int in 17:
			var spot: Vector2 = plaza.center + Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(plaza.size.x*0.71,plaza.size.x*1.52)
			if not map.districts[plaza.land].contains(spot,47.0) or map.passage(spot,41.0):
				continue
			var at: Vector3 = Map.world(spot,0.011)
			var heading: float = rng.randf_range(-1,1)
			match map.region:
				Region.HARBOR:
					if n%3 == 0:
						for j: int in 4:
							var start: Vector3 = at + X.rotated(Y,heading)*j*0.182
							pattern.box(start,Vector3(0.168,0.039,rng.randf_range(0.52,1.63)),OAK.lightened(rng.randf()*0.16),Basis(Y,heading + 0.024*j))
					else:
						for j: int in 9:
							var drop: Vector3 = at + X.rotated(Y,j*2.4)*rng.randf_range(0.22,0.998)
							var tint: Color = Color("#927a64") if j%3 else kit.curb.lightened(0.26)
							pattern.box(drop,Vector3(0.144,0.159,0.176)*rng.randf_range(0.36,1.24),tint,Basis(Y,j)*Basis(Z,0.149*j))
				Region.KILNS:
					for j: int in 11:
						var drop: Vector3 = at+X.rotated(Y,j*2.4)*rng.randf_range(0.11,1.16)
						var tint: Color = DARK.lightened(0.047*rng.randf()) if j%4 else Color("#443227")
						if n%4==0 and j%2==1:
							tint = Color("#b14c2b8a")
						pattern.ellipsoid(drop,Vector3(0.27,0.14,0.24)*rng.randf_range(0.38,1.17),tint,5,3)
				Region.ARCHIVE:
					if n%3 == 1:
						for j: int in 5:
							var pos: Vector3 = at + X.rotated(Y,heading+j)*rng.randf()*0.94
							pattern.box(pos,Vector3(0.227,0.024,0.31),LINEN.darkened(j*0.096),Basis(Y,j*2.31))
						continue
					for j: int in 8:
						var v: Vector3 = X.rotated(Y,j*2.4)
						var leaf: Vector3 = at+v*rng.randf_range(0.33,1.13)
						var hue: Color = dye if j%3 else FLOWER[j%4].darkened(0.11)
						pattern.blade(leaf, leaf+v*0.136+Y*0.054, leaf+v*0.31+Y*0.013, v.cross(Y)*0.103, hue)
		kit.masonry(pattern,"Trace",kit,false)


func _entrance() -> void:
	var stamp: Form = Form.new()
	var pos: Vector3 = Map.world(map.spawn)
	stamp.ring(pos+Y*0.018,1.73,0.042,0.011,GILT,42)
	stamp.ring(pos+Y*0.015,2.06,0.094,0.017,BRASS,42)
	for i: int in 16:
		var ray: Vector3 = X.rotated(Y,TAU*i/16)
		stamp.blade(pos+ray*1.57+Y*0.019,pos+ray*1.94+Y*0.023,pos+ray*(3.46 if i%4==0 else 2.45)+Y*0.022,ray.cross(Y)*0.131,GILT)
	kit.masonry(stamp,"Descent",kit,false)
	var loop: Form = Form.new()
	for i: int in 17:
		var ray: Vector3 = X.rotated(Y,TAU*i/17)
		kit.halo(ray*1.79+Y*0.14,0.427,Color(relic,0.81),loop)
	entrance = loop.attach(kit,kit.vfx[0],"Gleam",false)
	entrance.position = pos


func advance(clock: float, delta: float) -> void:
	for n: int in turners.size():
		var node: Node3D = turners[n]
		if node.has_meta("wheel"):
			node.rotate_object_local(Z,delta*(0.39 + 0.23*sin(clock+n)))
		else:
			node.rotate_object_local(X,delta*cos(clock*0.56+n)*0.64)
	for n: int in pendulums.size():
		pendulums[n].rotation.z = 0.14*sin(clock*1.47+n)
		pendulums[n].rotation.y = 0.35*cos(clock*0.43+n)
	entrance.rotation.y = clock*0.41
	entrance.visible = clock<15.0
