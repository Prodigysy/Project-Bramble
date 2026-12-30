extends RefCounted

const Kit = preload("res://game/wake_kit.gd")
const Map = Kit.Map
const Form = Kit.Form
const Region = Map.Region
const Site = Map.Site
const UP: Vector3 = Vector3.UP
const X: Vector3 = Vector3.RIGHT

var kit: Kit
var map: Map
var arch_height: float


func build(scene: Kit) -> void:
	kit = scene
	map = kit.map
	arch_height = -kit.waterline + 0.19
	for index: int in map.districts.size():
		_district(index)
	for road: Map.Road in map.roads:
		_bridge(road)


func _passage(index: int, point: Vector2) -> bool:
	for road: Map.Road in map.roads:
		if road.start != index and road.finish != index:
			continue
		var distance: float = road.half + 22.0
		for i: int in range(1, road.path.size()):
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(point, road.path[i - 1], road.path[i])
			if point.distance_squared_to(near) < distance * distance:
				return true
	return false


func _district(index: int) -> void:
	var shape: Map.District = map.districts[index]
	var surface: Form = Form.new()
	var ids: PackedInt32Array = Geometry2D.triangulate_polygon(shape.rim)
	for tri: int in range(0, ids.size(), 3):
		var a: Vector3 = Map.world(shape.rim[ids[tri]])
		var b: Vector3 = Map.world(shape.rim[ids[tri + 1]])
		var c: Vector3 = Map.world(shape.rim[ids[tri + 2]])
		surface._tri(a, b, c, Color.WHITE)
	surface.attach(kit, kit.floor_material(index), "Ground%d" % index, false)
	var marks: int = 0
	var stone: Form = Form.new()
	var iron: Form = Form.new()
	var batch: int = 0
	var left: float = 0.0
	var clockwise: bool = Geometry2D.is_polygon_clockwise(shape.rim)
	var base: Vector3 = UP * (kit.waterline - 0.73)
	for edge: int in shape.rim.size():
		var p: Vector2 = shape.rim[edge - 1]
		var q: Vector2 = shape.rim[edge]
		var normal: Vector2 = p.direction_to(q).orthogonal() * (-1.0 if clockwise else 1.0)
		var outward: Vector3 = Map.world(normal).normalized()
		var count: int = maxi(1, ceili(p.distance_to(q) / 137.0))
		for i: int in count:
			var first: Vector2 = p.lerp(q, float(i) / count)
			var last: Vector2 = p.lerp(q, float(i + 1) / count)
			var a: Vector3 = Map.world(first)
			var b: Vector3 = Map.world(last)
			var length: float = a.distance_to(b)
			stone.face(a, b, b + base, a + base, kit.slab)
			if _passage(index, first) or _passage(index, last) or _passage(index, first.lerp(last, 0.5)):
				left = 0.0
				continue
			var shift: Vector3 = outward * 0.139
			stone.beam(a + shift, b + shift, 0.43, 0.216, kit.curb.darkened(kit.rng.randf()*0.16))
			stone.beam(a - UP * 0.317, b - UP * 0.317, 0.45, 0.162, kit.slab.lightened(0.13))
			stone.beam(a - shift + UP * 0.106, b - shift + UP * 0.106, 0.035, 0.023, Kit.BRONZE)
			var height: float = 0.78 if outward.z < 0.1 else 0.51
			var low: bool = length < 1.04
			if not low and marks % 7 != 6:
				_rail(iron, a, b, height)
			if left <= 0.0 or not low:
				_post(iron, a, height, marks % 5 == 0 and length > 1.24, true)
				stone.rod(a + shift + base, a + shift - UP * 0.09, 0.32, 0.24, kit.slab.lightened(0.04), 7)
				marks += 1
				left = 1.81
			if length > 1.55 and map.region != Region.HARBOR:
				stone.viaduct(a + shift, b + shift, arch_height, kit.curb, kit.slab)
			left -= length
			batch += 1
			if batch >= 14:
				kit.masonry(stone, "Shore")
				kit.masonry(iron, "Footlights")
				stone = Form.new()
				iron = Form.new()
				batch = 0
	kit.masonry(stone, "Shore")
	kit.masonry(iron, "Footlights")


func _post(batch: Form, point: Vector3, height: float, light: bool, cap: bool) -> void:
	var stone: bool = map.region == Region.ARCHIVE or light
	var foot: Color = kit.slab if stone else Kit.IRON
	var size: float = 0.18 if stone else 0.091
	batch.rod(point,point+UP*height,size,size*0.87,foot,8,true)
	if cap:
		batch.rod(point+UP*0.08,point+UP*0.145,size*1.41,size*1.31,Kit.BRONZE,8,true)
	var top: Vector3 = point+UP*height
	batch.rod(top-UP*0.074,top+UP*0.04,size*1.23,size*1.26,Kit.TRIM,8,true)
	if light:
		kit.lantern(batch,top,0.938)
	elif stone:
		batch.ellipsoid(top+UP*0.133,Vector3(0.108,0.166,0.108),Kit.BRONZE,6,4)


func _rail(batch: Form, a: Vector3, b: Vector3, height: float) -> void:
	var t: Vector3 = UP*(height-0.093)
	if map.region == Region.HARBOR:
		batch.chain(a+t,b+t,height*0.40,0.037,Kit.IRON)
		batch.chain(a+t*0.77,b+t*0.77,height*0.36,0.021,Kit.BRONZE)
		return
	batch.beam(a+t,b+t,0.074,0.071,Kit.BRONZE)
	batch.beam(a+t*0.29,b+t*0.29,0.037,0.043,Kit.IRON)
	var steps: int = maxi(2,roundi(a.distance_to(b)/0.31))
	for i: int in range(1,steps):
		var spot: Vector3 = a.lerp(b,float(i)/steps)
		batch.rod(spot,spot+t,0.031,0.023,Kit.IRON,4)
		if i%2 == 0:
			batch.rod(spot+t*0.51,spot+t*0.78,0.066,0.015,Kit.TRIM,5)


func _edge(road: Map.Road, from_start: bool) -> float:
	var land: Map.District = map.districts[road.start if from_start else road.finish]
	var low: float = 0.0
	var high: float = 1.0
	for step: int in 10:
		var mid: float = (low+high)*0.5
		if land.contains(road.at(mid if from_start else 1.0 - mid)):
			low = mid
		else:
			high = mid
	return low if from_start else 1.0-low


func _holder(label: String) -> Node3D:
	var group: Node3D = Node3D.new()
	group.name = label + str(kit.roadways.size())
	kit.add_child(group)
	return group


func _bridge(road: Map.Road) -> void:
	var deck: Node3D = _holder("Walk")
	var barricade: Node3D = _holder("Lock")
	var seal: Node3D = _holder("Barrier")
	kit.roadways.append(deck)
	kit.barriers.append(barricade)
	kit.seals.append(seal)
	var t0: float = _edge(road,true)
	var t1: float = _edge(road,false)
	var width: float = road.half*Map.SCALE
	var long: float = road.length*Map.SCALE
	var low: float = 0.0
	var high: float = 1.0
	var count: int = maxi(6,ceili(long*(high-low)/0.64))
	var top: Form = Form.new()
	var body: Form = Form.new()
	var rails: Form = Form.new()
	var a: Vector3
	var side: Vector3
	for step: int in count+1:
		var t: float = lerpf(low,high,float(step)/count)
		var b: Vector3 = Map.world(road.at(t),-0.025)
		var lateral: Vector3 = Map.world(road.tangent(t).orthogonal()).normalized()*width
		if step > 0:
			var previous: float = lerpf(low,high,float(step-1)/count)
			top.panel(a-side,a+side,b+lateral,b-lateral,Color.WHITE,Rect2(-width,previous*long,width*2,(t-previous)*long))
			for signum: float in [-1.0,1.0]:
				var p: Vector3 = a+side*signum
				var q: Vector3 = b+lateral*signum
				body.beam(p-UP*0.122,q-UP*0.122,0.34,0.245,kit.curb)
				body.beam(p-UP*0.341,q-UP*0.341,0.29,0.17,kit.slab)
				if previous>t0 and t<t1:
					body.beam(p+UP*0.042,q+UP*0.042,0.125,0.096,Kit.BRONZE)
			if road.deck == Map.Deck.TIMBER:
				body.beam(b-lateral,b+lateral,0.051,0.036,Kit.WOOD.darkened(0.31))
		a = b
		side = lateral
	top.attach(deck,kit.floor_material(-1,road),"Floor",false)
	_sides(road,t0,t1,rails,body)
	kit.masonry(body,"Arch",deck)
	kit.masonry(rails,"Rails",deck)
	if road.gate != Map.Gate.OPEN:
		_gate(road,t0+0.011,barricade,false)
		if road.gate == Map.Gate.FINAL:
			_gate(road,t1-0.022,seal,true)


func _sides(road: Map.Road, t0: float, t1: float, rails: Form, body: Form) -> void:
	var spans: int = maxi(1,roundi(road.length*Map.SCALE*(t1-t0)/3.96))
	var width: float = road.half*Map.SCALE
	for signum: float in [-1.0,1.0]:
		var last: Vector3
		for i: int in spans+1:
			var t: float = lerpf(t0,t1,float(i)/spans)
			var ray: Vector3 = Map.world(road.tangent(t).orthogonal()).normalized()*signum
			var pos: Vector3 = Map.world(road.at(t))+ray*width
			if map.ground(Vector2(pos.x, pos.z) / Map.SCALE, 8.0) >= 0:
				last = pos
				continue
			var level: float = 0.81 if ray.z<0.24 else 0.47
			if road.deck == Map.Deck.MIRROR:
				body.rod(pos-UP*0.52,pos+UP*0.29,0.11,0.095,Kit.BRONZE,6,true)
				body.ellipsoid(pos+UP*0.38,Vector3.ONE*0.12,Color("#89dbff23"))
			else:
				var light: bool = (i%2 == 0) and road.gate == Map.Gate.OPEN and signum<0.0
				_post(rails,pos,level,light,true)
			if i>0 and map.ground(Vector2(last.x, last.z) / Map.SCALE, 8.0) < 0:
				if road.deck == Map.Deck.TIMBER:
					body.rod(pos+UP*kit.waterline,pos,0.19,0.146,Kit.WOOD,8,true)
					body.beam(last+UP*kit.waterline,pos,0.13,0.173,Kit.WOOD)
				elif road.deck != Map.Deck.MIRROR:
					if signum>0.0:
						body.viaduct(last-UP*0.36,pos-UP*0.36,arch_height,kit.curb,kit.slab)
					else:
						body.viaduct(pos-UP*0.36,last-UP*0.36,arch_height,kit.curb,kit.slab)
				if road.deck == Map.Deck.MIRROR:
					body.chain(last+UP*0.24,pos+UP*0.24,0.18,0.026,Color("#87cfff2c"))
				else:
					_rail(rails,last,pos,level)
			last = pos


func _gate(road: Map.Road, t: float, group: Node3D, rear: bool) -> void:
	var pos: Vector3 = Map.world(road.at(t))
	var dir: Vector3 = Map.world(road.tangent(t)).normalized()
	var side: Vector3 = dir.cross(UP)
	var width: float = road.half*Map.SCALE
	var body: Form = Form.new()
	var color: Color = Color("#ff56351b") if rear else Map.TINT[map.region]
	color.a = 0.22
	if map.region == Region.HARBOR and not rear:
		for i: int in 17:
			var base: Vector3 = pos+side*width*(i/8.0-1.0)-UP*0.55
			var tip: Vector3 = base+UP*kit.rng.randf_range(1.37,2.52)+dir*kit.rng.randf_range(-0.2,0.45)
			body.blade(base,base.lerp(tip,0.64),tip,side*0.43,Color("#bfdbef"))
	else:
		var low: Vector3 = pos - side*width
		var high: Vector3 = pos + side*width
		for post: Vector3 in [low,high]:
			body.column(post-UP*0.92,2.98,0.19,kit.slab,Kit.BRONZE)
			body.ellipsoid(post+UP*2.28,Vector3(0.13,0.28,0.13),color)
		for n: int in 3:
			var height: float = 0.48+n*0.55
			body.chain(low+UP*height,high+UP*height,0.27,0.044,color)
		body.ring(pos+UP*0.07,0.46,0.049,0.048,Kit.BRONZE)
	kit.masonry(body,"Sealed",group)
