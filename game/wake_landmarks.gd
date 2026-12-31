extends RefCounted

const Kit = preload("res://game/wake_kit.gd")
const Route = preload("res://game/wake_route.gd")
const Map = Kit.Map
const Form = Kit.Form
const Site = Map.Site
const Region = Map.Region
const UP: Vector3 = Vector3.UP
const X: Vector3 = Vector3.RIGHT
const Z: Vector3 = Vector3.BACK
const BRONZE: Color = Kit.BRONZE
const GOLD: Color = Kit.TRIM
const EBONY: Color = Color("#282533")
const JADE: Color = Color("#46eec355")
const KEYS: Array[Site] = [Site.LOCK, Site.WATCH, Site.HUNT, Site.ALTAR, Site.SANCTUARY, Site.MARKET, Site.RUINS, Site.COVE]

var kit: Kit
var map: Map
var accent: Color
var light: Color
var hanging: Node3D
var lock_angle: float = 0.0
var lift: float = 0.0
var keys: Dictionary[Site, MeshInstance3D] = {}
var petals: Array[Node3D] = []
var opened: Array[Site] = []


func build(scene: Kit) -> void:
	kit = scene
	map = kit.map
	accent = [Color("#8ab9d4"), Color("#f27d32"), Color("#9882c7")][map.region]
	light = [Color("#ffb65025"), Color("#ff762035"), Color("#a6cfff23")][map.region]
	var points: Array[Site] = KEYS.duplicate()
	if map.leg in [1, 2]:
		points.append(Site.ARENA)
	for site: Site in points:
		var pos: Vector3 = Map.world(map.features[site])
		var base: Form = Form.new()
		var tint: Color = light
		var height: float = 2.25
		match site:
			Site.ARENA:
				height = 2.85
				tint = Color("#ffc36880")
			Site.LOCK:
				_lock(base, pos)
				height = 4.31
			Site.WATCH:
				_watch(base, pos)
				height = 3.27
			Site.HUNT:
				_hunt(base, pos)
				height = 2.98
				tint = Color("#ff554335")
			Site.SANCTUARY:
				_spring(base, pos)
				tint = JADE
			Site.ALTAR:
				_altar(base, pos)
				height = 2.76
				tint = Color("#fd5b6629")
			_:
				_casket(base, pos)
				height = 1.53
				tint = Color("#d7a4ff28")
		kit.masonry(base, "Station" + str(site))
		var charm: Form = Form.new()
		for signum: int in [-1, 1]:
			charm.blade(X * -0.164, UP * 0.24 * signum, UP * 0.42 * signum, Z * 0.13, tint)
			charm.blade(X * 0.164, UP * 0.24 * signum, UP * 0.42 * signum, Z * 0.13, tint)
		charm.ellipsoid(Vector3.ZERO, Vector3(0.13, 0.31, 0.13), tint, 7, 4)
		var talisman: MeshInstance3D = kit.masonry(charm, "Shard")
		talisman.position = pos + UP * height
		keys[site] = talisman
		var halo: Form = Form.new()
		kit.halo(Vector3.ZERO, 1.43, Color(tint, 0.33), halo)
		halo.attach(talisman, kit.vfx[0], "Nimbus", false)
		talisman.set_meta("height", height)
		kit.light_at(pos + Vector3(0, 1.92, 0.81), Color(tint, 1.0), 1.81, 5.38)


func _plinth(batch: Form, point: Vector3, size: float) -> void:
	batch.rod(point, point + UP*0.163, size, size - 0.11, kit.curb, 12, true)
	batch.ring(point + UP * 0.142, size - 0.18, 0.08, 0.059, GOLD)
	batch.rod(point + UP*0.163, point + UP*0.32, size * 0.72, size * 0.69, EBONY, 12, true)
	batch.ring(point + UP*0.314, size * 0.62, 0.066, 0.03, BRONZE)
	for i: int in 8:
		var dir: Vector3 = X.rotated(UP, TAU * i / 8.0)
		batch.beam(point + dir * (size + 0.12), point + dir * (size + 0.53), 0.079, 0.033, GOLD)
	batch.ring(point + UP*0.018, size + 0.71, 0.031, 0.019, BRONZE, 48)


func _lock(base: Form, pos: Vector3) -> void:
	_plinth(base, pos, 1.41)
	var detail: Form = Form.new()
	if map.region == Region.HARBOR:
		for side: int in [-1, 1]:
			var foot: Vector3 = pos + X*side*1.04
			base.column(foot, 3.61, 0.149, Kit.WOOD, BRONZE)
			base.rod(foot + UP*3.48, foot + UP*4.29, 0.194, 0.01, GOLD, 8)
			for k: int in [-1, 1]:
				base.beam(foot + X*0.16*side + Z*k, foot + UP*2.15, 0.139, 0.134, Kit.WOOD)
			base.beam(foot + UP*2.91, pos + UP*3.56 + X*side*0.36, 0.102, 0.105, GOLD)
		base.beam(pos + UP*3.55 - X*1.41, pos + UP*3.55 + X*1.41, 0.33, 0.28, Kit.WOOD)
		detail.hoop(-UP*0.24, Z, 0.246, 0.059, GOLD, 16, 5)
		var radii: Array[float] = [0.20,0.42,0.49,0.61,0.82,0.83]
		var y: Array[float] = [0.42,0.52,0.71,1.42,1.73,1.84]
		for i: int in range(1, radii.size()):
			detail.rod(-UP*y[i-1], -UP*y[i], radii[i-1], radii[i], BRONZE.lightened(0.06*i), 24, true)
			detail.hoop(-UP*y[i], UP, radii[i], 0.043, GOLD, 24, 5)
		detail.rod(-UP*1.81,-UP*2.09,0.153,0.146,EBONY,10,true)
		detail.ellipsoid(-UP*2.09, Vector3.ONE*0.18, GOLD)
	elif map.region == Region.KILNS:
		for signum: int in [-1,1]:
			var stack: Vector3 = pos + X * signum * 1.14
			base.column(stack, 3.58, 0.18, EBONY, BRONZE)
			base.beam(stack + UP*0.61 + Z*0.72, stack + UP*2.16, 0.22, 0.24, GOLD)
			base.rod(stack + UP*3.62 - Z*1.21, stack + UP*3.62 + Z*0.41, 0.21, 0.21, BRONZE, 10, true)
		base.beam(pos + UP*3.6 - X*1.33, pos + UP*3.6 + X*1.33, 0.34, 0.28, BRONZE)
		base.rod(pos + UP*0.32, pos + UP*0.71, 0.93, 0.69, EBONY, 14, true)
		detail.rod(Vector3.ZERO, -UP*0.87, 0.213, 0.245, GOLD, 9)
		for i: int in 8:
			var r: float = 0.87 if i%2 == 0 else 0.635
			var to: float = 1.49 - r
			detail.rod(-UP*(0.77 + i*0.23), -UP*(1.0 + i*0.23), r, to, Color("#854330") if i%2 else BRONZE, 12, true)
		detail.rod(-UP*2.6,-UP*2.75,0.98,0.84,EBONY,14,true)
	else:
		base.column(pos, 1.28, 0.39, kit.slab, BRONZE)
		var axis: Vector3 = pos + UP*2.32
		base.hoop(axis, Z, 1.25, 0.087, GOLD, 48, 6)
		for i: int in 24:
			var dir: Vector3 = X.rotated(Z,i*TAU/24)
			base.rod(axis+dir*1.24,axis+dir*(1.36 if i%3 else 1.54),0.076,0.018,GOLD,6)
		detail.ellipsoid(-UP*1.2, Vector3.ONE * 0.58, Color("#8286df45"), 20, 12)
		detail.hoop(-UP*1.2, Vector3(1,0.35,0.48).normalized(),0.89,0.037,BRONZE)
		detail.hoop(-UP*1.2, Vector3(-1,0.64,0.14).normalized(),0.97,0.023,GOLD)
	hanging = kit.masonry(detail, "GateKey")
	hanging.position = pos + UP * 3.54


func _watch(batch: Form, at: Vector3) -> void:
	_plinth(batch, at, 1.26)
	batch.column(at, 2.18, 0.28, kit.slab, BRONZE)
	batch.rod(at + UP*2.14, at + UP*2.62, 0.34, 0.81, EBONY, 12, true)
	batch.ring(at + UP*2.59, 0.78, 0.083, 0.11, GOLD)
	for i: int in 6:
		var petal: Form = Form.new()
		petal.blade(Vector3.ZERO, X*0.23 + UP*0.62, X*0.02 + UP*1.41, Z*0.31, BRONZE)
		petal.rod(Z*0.2+UP*0.03, Z*0.24+UP*0.67+X*0.18,0.064,0.034,GOLD,6)
		petal.blade(X*0.04, X*0.16+UP*0.74, X*0.02+UP*1.23, Z*0.116, light)
		var leaf: Node3D = kit.masonry(petal, "ShardCrown")
		leaf.position = at + UP*2.62 + X.rotated(UP,i*TAU/6)*0.63
		leaf.rotation.y = TAU*i/6.0
		petals.append(leaf)
	for i: int in 12:
		var ray: Vector3 = X.rotated(UP,i*TAU/12)
		batch.beam(at+ray*2.13,at+ray*(3.74 if i%3==0 else 2.86),0.07,0.035,GOLD)


func _hunt(batch: Form, point: Vector3) -> void:
	_plinth(batch, point, 1.17)
	batch.column(point, 1.48, 0.27, EBONY, BRONZE)
	var o: Vector3 = point + UP * 1.93
	batch.ellipsoid(o, Vector3(0.52,0.68,0.37), Color("#e6d5aa"), 12, 8)
	batch.ellipsoid(o - UP*0.34 + Z*0.27, Vector3(0.29,0.34,0.24), Color("#d0b181"))
	for side: int in [-1,1]:
		var brow: Vector3 = o + X*side*0.24 + Z*0.31
		batch.ellipsoid(brow, Vector3(0.16,0.11,0.093), EBONY)
		batch.ellipsoid(brow + Z*0.058, Vector3(0.077,0.08,0.068), Color("#ff442010"))
		var horn: Vector3 = o + X*side*0.39
		for i: int in 10:
			var t: float = float(i+1)*0.1
			var tip: Vector3 = o + X * side * (0.39 + 0.78*sin(t*2.39)) + UP*(1.46*t*t - 0.3*t)
			batch.rod(horn, tip, 0.17*(1.1-t), 0.17*(1.0-t), EBONY if i%4 != 1 else GOLD, 7)
			horn = tip
		var butt: Vector3 = point - X*side*1.27
		var end: Vector3 = point + UP*3.1 + X*side*1.46
		batch.beam(butt+UP*0.26, end, 0.09, 0.116, Kit.WOOD)
		batch.blade(end, end+UP*0.24+X*side*0.21, end+UP*0.56+X*side*0.4, Z*0.17, GOLD)


func _spring(batch: Form, point: Vector3) -> void:
	_plinth(batch, point, 1.15)
	batch.rod(point+UP*0.32, point+UP*1.15, 0.47, 0.33, kit.curb, 12, true)
	batch.rod(point+UP,point+UP*1.47,0.33,1.14,EBONY,20,true)
	batch.ring(point+UP*1.42,1.11,0.108,0.111,GOLD)
	batch.rod(point+UP*1.46,point+UP*1.5,1.01,1.06,JADE,20,true)
	for i: int in 9:
		var ray: Vector3 = X.rotated(UP, TAU*i/9)
		var prev: Vector3 = point + UP*1.53 + ray*1.05
		for k: int in 7:
			var t: float = (k+1)/7.0
			var next: Vector3 = point + UP*(1.53-1.42*t*t) + ray*(1.041+0.283*t)
			batch.rod(prev,next,0.018,0.024,JADE,4)
			prev = next
		batch.blade(point+UP*0.16+ray,point+UP*0.43+ray*1.35,point+UP*0.64+ray*1.77,ray.cross(UP)*0.12,Color("#4a9178"))


func _altar(batch: Form, point: Vector3) -> void:
	_plinth(batch, point, 1.37)
	batch.rod(point+UP*0.31, point+UP*1.11, 0.75, 0.59, Color("#553244"), 8, true)
	batch.rod(point+UP*1.11, point+UP*1.51, 0.57, 1.11, EBONY, 12, true)
	batch.ring(point+UP*1.45,1.07,0.099,0.123,GOLD)
	batch.rod(point+UP*1.5,point+UP*1.54,1.031,1.07,Color("#701626a6"),16,true)
	batch.ring(point+UP*1.551,0.817,0.041,0.033,BRONZE,24)
	for i: int in 6:
		var jewel: Vector3 = X.rotated(UP,TAU*i/6.0)
		batch.blade(point+UP*1.571+jewel*0.14,point+UP*1.603+jewel*0.51,point+UP*1.578+jewel*0.91,jewel.cross(UP)*0.067,Color("#cb694c76"))
	for n: int in 8:
		var ray: Vector3 = X.rotated(UP, n * TAU / 8.0)
		var start: Vector3 = point + ray * 0.42 + UP*0.34
		var elbow: Vector3 = point + ray*1.29 + UP*1.47
		batch.blade(start, elbow, point + ray*0.93 + UP*2.26, ray.cross(UP)*0.249, BRONZE)
		batch.rod(start,elbow,0.081,0.043,EBONY,5)
		for j: int in 2:
			var wax: Vector3 = point + ray*(1.61+j*0.19) + ray.cross(UP)*j*0.14
			var wick: Vector3 = wax + UP * kit.rng.randf_range(0.12,0.49)
			batch.rod(wax,wick,0.074,0.066,Color("#f5d2a3"),6,true)
			batch.ellipsoid(wick+UP*0.08,Vector3(0.042,0.097,0.04),Kit.FLAME,5,3)


func _casket(batch: Form, p: Vector3) -> void:
	batch.rod(p, p+UP*0.17, 0.84, 0.77, kit.slab, 8, true)
	batch.box(p + UP * 0.48, Vector3(1.05,0.59,0.86), EBONY)
	batch.box(p + UP * 0.81, Vector3(1.08,0.11,0.88), GOLD)
	batch.rod(p + UP * 0.86, p + UP * 0.94, 0.51, 0.43, accent, 8, true)
	for i: int in [-1, 1]:
		batch.box(p + X*i*0.42 + UP*0.46, Vector3(0.096,0.63,0.923), BRONZE)
		batch.ellipsoid(p + UP*0.58+Z*0.453+X*i*0.42,Vector3.ONE*0.037, GOLD, 6, 3)


func advance(route: Route, delta: float) -> void:
	var clock: float = kit.clock
	lock_angle = move_toward(lock_angle, 1.0 if map.started else 0.0, delta*0.77)
	lift = move_toward(lift, 1.0 if map.vigil else 0.0, delta*0.83)
	if map.region == Region.HARBOR:
		hanging.rotation.x = sin(clock*2.96)*(0.04 + lock_angle*0.33)
	elif map.region == Region.KILNS:
		hanging.scale.y = 0.96 - (sin(clock*3.65)+1.0)*(0.028+0.115*lock_angle)
	else:
		hanging.rotation.y = clock*0.48 + lock_angle*TAU
	for p: Node3D in petals:
		p.rotation.z = -smoothstep(0.0,1.0,lift)*1.43
	for site: Site in keys:
		var talisman: MeshInstance3D = keys[site]
		var taken: bool = site in route.complete
		if taken and site not in opened:
			opened.append(site)
			talisman.hide()
		if not taken:
			talisman.position.y = float(talisman.get_meta("height")) + sin(clock*2.14 + site)*0.138
			talisman.rotation.y = clock * 1.42
			(talisman.get_child(0) as MeshInstance3D).rotation.y = -talisman.rotation.y
