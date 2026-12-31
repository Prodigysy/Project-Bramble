extends Node3D

const Neighbors = preload("res://game/enemy_neighbors.gd")

const Combat = preload("res://game/bramble.gd")
const Unit = preload("res://game/wake_unit.gd")
const Chief = preload("res://game/wake_chief.gd")
const Kit = preload("res://game/wake_kit.gd")
const Quays = preload("res://game/wake_quays.gd")
const Streets = preload("res://game/wake_streets.gd")
const Landmarks = preload("res://game/wake_landmarks.gd")
const Harbor = preload("res://game/wake_harbor.gd")
const Kilns = preload("res://game/wake_kilns.gd")
const Archive = preload("res://game/wake_archive.gd")
const Chart = preload("res://game/wake_chart.gd")
const Route = preload("res://game/wake_route.gd")
const Layout = preload("res://game/biome_layout.gd")
const Mastery = preload("res://game/biome_mastery.gd")
const Journey = preload("res://game/biome_journey.gd")
const Meter = preload("res://game/encounter_meter.gd")
const Relics = Route.Relics
const Map = Kit.Map
const Region = Map.Region
const Site = Map.Site
const Danger = Unit.Danger
const Catalog = Unit.Catalog
const Kind = Unit.Kind

var map: Map
var region: Region
var depth: int = 0
var mastery: Mastery
var world: Kit = Kit.new()
var navigation: Chart = Chart.new()
var danger: Danger
var route: Route
var landmarks: Landmarks = Landmarks.new()
var streets: Streets = Streets.new()
var chief: Chief
var relics: Relics
var units: Dictionary[Combat.Enemy, Unit] = {}
var neighbors: Neighbors = Neighbors.new()
var harbor: Harbor
var kilns: Kilns
var archive: Archive
var lens: MeshInstance3D
var treasure: Node3D
var marker: Node3D
var hero: Vector2
var clock: float = 0.0
var strength: float = 1.0
var practice: bool
var lead: Vector3 = Vector3.ZERO
var extra_span: float = 2.92
var sync_left: float = 0.0
var notice_left: float = 0.0
var message: String = ""
var exit_timer: float = 0.0
var previous: Vector2


func enter(game: Combat, light: DirectionalLight3D, environment: Environment, area: Region, items: Relics, quick: bool, voyage: Journey = null) -> void:
	game.add_child(self)
	add_child(world)
	region = area
	relics = items
	practice = quick
	if voyage != null:
		depth = voyage.depth()
		mastery = Mastery.new(voyage)
		map = Layout.new(area, voyage.map_seed(), voyage.leg)
	else:
		map = Map.new(area)
	world.prepare(map,light,environment)
	var quays: Quays = Quays.new()
	quays.build(world)
	match area:
		Region.HARBOR:
			harbor = Harbor.new()
			harbor.build(world)
		Region.KILNS:
			kilns = Kilns.new()
			kilns.build(world)
		Region.ARCHIVE:
			archive = Archive.new()
			archive.build(world)
	landmarks.build(world)
	streets.build(world)
	world.ground_shadows()
	_props()
	world.weather()
	map.rebuild()
	world.finish_loading()
	danger = Danger.new(world)
	route = Route.new(map,relics)
	route.wave.connect(_wave.bind(game))
	route.fight.connect(_start_boss.bind(game))
	route.announce.connect(announce)
	navigation.attach(game.hud, map)
	navigation.marked.connect(_mark_goal)
	game.player = map.spawn
	hero = map.spawn
	previous = hero
	strength = clampf(0.13+0.0435*game.level,0.27,1.0)
	if voyage != null:
		strength *= voyage.life_scale()
	game.invulnerable = maxf(1.37,game.invulnerable)
	_sync(game,0.0)
	announce(map.campaign_title() if depth > 0 else Map.TITLES[region]+"  ·  "+("Пробный переход" if quick else "Глава %d" % (region+4)))


func _props() -> void:
	var box: Kit.Form = Kit.Form.new()
	var point: Vector3 = Map.world(map.features[Site.VAULT])
	treasure = Node3D.new()
	treasure.position = point
	world.add_child(treasure)
	box.box(Vector3.UP*0.39,Vector3(1.52,0.77,0.84),Kit.WOOD.darkened(0.12))
	box.box(Vector3.UP*0.88,Vector3(1.54,0.23,0.89),Kit.BRONZE.darkened(0.13))
	for i: int in [-1,1]:
		var at: Vector3 = Vector3.RIGHT*i*0.53
		box.box(at+Vector3.UP*0.54,Vector3(0.114,1.01,0.93),Kit.TRIM)
		box.box(Vector3(0,0.43,i*0.43),Vector3(1.59,0.105,0.083),Kit.BRONZE)
	box.box(Vector3(0,0.69,0.49),Vector3(0.22,0.29,0.073),Kit.FLAME)
	world.masonry(box,"Cache",treasure)
	world.light_at(point+Vector3(0,1.34,0.35),Color("#ffb756"),2.1,4.36)
	var sigil: Kit.Form = Kit.Form.new()
	for i: int in 8:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8.0)
		sigil.blade(ray*0.91,ray*1.07+Vector3.UP*0.087,ray*1.21,ray.cross(Vector3.UP)*0.082,Color("#ffd98241"))
	sigil.hoop(Vector3.ZERO,Vector3.UP,1.07,0.022,Color("#f8ce8257"))
	marker = world.masonry(sigil,"Wayfinder",world,false)
	marker.layers = 1
	var gem: Kit.Form = Kit.Form.new()
	for side: int in [-1,1]:
		gem.blade(Vector3.ZERO,Vector3.UP*side*0.175,Vector3.UP*side*0.66,Vector3.RIGHT*0.32,Color("#8af1dc23"))
	gem.hoop(Vector3.ZERO,Vector3.BACK,0.74,0.042,Kit.TRIM)
	lens = world.masonry(gem,"Key",world,false)
	lens.layers = 1


func leave() -> void:
	navigation.hide()
	navigation.queue_free()
	hide()
	queue_free()


func announce(text: String) -> void:
	message = text
	notice_left = 3.82


func _free_spot(center: Vector2, around: float, heading: float, margin: float, distance: float = 139.0) -> Vector2:
	var best: Vector2 = center
	var score: float = -INF
	for i: int in 32:
		var point: Vector2 = center+Vector2.from_angle(heading+i*2.399963)*(around*(1.0-i*0.027))
		if not map.available(point,margin):
			continue
		var quality: float = minf(distance,point.distance_to(hero))
		for target: Combat.Enemy in units:
			if target.hp>0.0:
				quality -= maxf(0.0,86.0-point.distance_to(target.pos))*2.0
		if quality>score:
			score = quality
			best = point
		if quality>=distance:
			break
	return best


func _spawn(game: Combat, kind: Kind, site: Site, at: Vector2, elite: bool = false) -> Unit:
	var unit: Unit = Unit.new(kind,at,site,world,strength,elite)
	game.enemies.append(unit.target)
	units[unit.target] = unit
	unit.face = at.direction_to(hero)
	unit.model.pose(0.0,at,hero,unit.face,false,0.0,-1.0,0.0,0.0)
	return unit


func _wave(site: Site, number: int, game: Combat) -> void:
	var total: int = 3 if number == 0 else 4
	if site in [Site.EAST,Site.WEST] and not (site==Site.WEST and region==Region.ARCHIVE):
		total = 5
	if site in [Site.PASS, Site.ENTRY, Site.LINK, Site.NORTH, Site.SOUTH, Site.FORT, Site.HEIGHTS]:
		total = 4 + (region % 2)
	elif site in [Site.LOCK, Site.WATCH, Site.HUNT]:
		total = 4 + number
	var formation: int = 0
	if depth > 0:
		formation = hash([map.map_seed, site, number]) % 108
		if formation % 4 == 1 or (depth >= 7 and formation % 3 == 2):
			total += 1
	var center: Vector2 = map.center(site)
	for i: int in total:
		var ranged: bool = ((i+site+number)%3==0) or (region==Region.ARCHIVE and i==1)
		if depth > 0:
			ranged = (i + formation) % (2 + formation % 3) == 0
		var type: Kind = (region*3+int(ranged)) as Kind
		var elite: bool = i == 0 and ((number == 1 and site in [Site.VAULT, Site.FOCUS, Site.WATCH]) or site == Site.EAST or (site == Site.HUNT and number == 2))
		if depth > 0 and i == 0:
			elite = elite or (site == Site.ARENA and number > 0) or (number == 1 and site in Route.STASHES) or (depth > 3 and formation % 5 == 0)
		var heading: float = TAU*i/total+site*0.48+number*0.39 + formation * 0.37
		var point: Vector2 = _free_spot(center,206.0 if ranged else 162.0,heading,35.0)
		_spawn(game,type,site,point,elite)
		route.left[site] += 1
		danger.flash(point,Map.TINT[region],0.74)


func _start_boss(game: Combat) -> void:
	danger.clear()
	for unit: Unit in units.values():
		unit.fading = true
		unit.target.hp = 0.0
	game.enemies.clear()
	game.shots.clear()
	gems_into_hero(game)
	var type: Kind = (region*3+2) as Kind
	var spot: Vector2 = _free_spot(map.center(Site.ARENA),92.0,-PI*0.5,121.0,230.0)
	var unit: Unit = _spawn(game,type,Site.ARENA,spot)
	chief = Chief.new(unit,map,danger,Site.REST in route.complete,Site.REST in route.complete)
	if mastery != null:
		chief.pressure = mastery.route.pressure()
	chief.summon.connect(_reinforce.bind(game))
	chief.warning.connect(announce)
	announce(["Звон колокола поднимет волну. Перешагни её рывком.","После двойного удара откроется топка.","Затмение · ищи светлый круг у Архивариуса."][region])
	game.invulnerable = maxf(game.invulnerable,1.21)
	danger.flash(spot,Map.TINT[region],2.41)


func gems_into_hero(game: Combat) -> void:
	for gem: Combat.Gem in game.gems:
		game._gain_experience(gem.value)
		if gem.healing>0.0:
			game._heal_with_feedback(gem.healing)
	game.gems.clear()


func _reinforce(count: int, game: Combat) -> void:
	for i: int in count:
		var point: Vector2 = _free_spot(map.center(Site.ARENA),324.0,i*TAU/count+clock,44.0,188.0)
		var type: Kind = (region*3+(i%2)) as Kind
		_spawn(game,type,Site.ARENA,point)
		danger.flash(point,Map.TINT[region],0.91)


func reward(game: Combat, enemy: Combat.Enemy) -> void:
	var unit: Unit = units.get(enemy)
	if unit == null or unit.fading:
		return
	unit.fading = true
	if unit.chief:
		game.invulnerable = maxf(game.invulnerable,4.0)
		game.root_run.reward(map.chapter_key()+"_boss",21+region*4,3+region)
		game._heal_with_feedback(game.max_hp*0.33)
		announce(Catalog.NAMES[unit.kind]+" повержен")
		return
	if unit.site != Site.ARENA or map.leg in [1, 2]:
		route.left[unit.site] = maxi(0,route.left[unit.site]-1)
	game._add_gem(enemy.pos,22 if unit.elite else 15,13.0 if unit.elite else 0.0)
	if unit.elite:
		game.root_run.reward("%s_elite_%d"%[map.chapter_key(),unit.site],4)
	danger.flash(enemy.pos,Catalog.CREST[region],0.77)


func multiplier(game: Combat, target: Combat.Enemy) -> float:
	var unit: Unit = units.get(target)
	var scale_effect: float = relics.damage(target.hp/target.max_hp,game.hp/game.max_hp)
	if unit == null:
		return scale_effect
	if map.leg in [1, 2] and route.bounty and unit.elite:
		scale_effect *= 1.18
	if unit.chief:
		return scale_effect * chief.multiplier() * (1.18 if route.bounty else 1.0) * (1.25 if route.blessing > 0 else 1.0)
	return scale_effect * unit.multiplier(game.player) * (1.25 if route.blessing > 0 else 1.0)


func limit(target: Combat.Enemy, amount: float) -> float:
	if chief != null and chief.body.target==target:
		return chief.limit(amount)
	return amount


func push(target: Combat.Enemy, step: Vector2) -> void:
	var unit: Unit = units.get(target)
	if unit != null and not unit.chief and unit.rush<=0.0 and unit.windup<=0.0:
		target.pos = map.walk(target.pos,target.pos+step)


func move_player(origin: Vector2, dest: Vector2) -> Vector2:
	var point: Vector2 = map.walk(origin,dest)
	if chief!=null and chief.alive():
		var delta: Vector2 = point-chief.body.target.pos
		if delta.length_squared()<69.0*69.0 and not delta.is_zero_approx():
			var edge: Vector2 = chief.body.target.pos+delta.normalized()*69.0
			if map.available(edge):
				point = edge
	return point


func _defeated(game: Combat, dt: float) -> void:
	if exit_timer==0.0:
		for enemy: Combat.Enemy in game.enemies:
			enemy.hp = 0.0
		for unit: Unit in units.values():
			unit.fading = true
		game.enemies.clear()
		game.shots.clear()
		danger.clear()
		danger.flash(chief.body.target.pos,Map.TINT[region],3.71)
	exit_timer += dt
	if exit_timer>=1.32 and not route.victory:
		route.victory = true
		route.refocus()
		announce("Босс повержен. Возвращение в убежище." if map.leg == 3 else ["Забери линзу на грузовом подъёмнике.","Страница с картой укажет дорогу к архиву.","Час отлива настал. Лодка ждёт."][region])


func advance(game: Combat, dt: float) -> void:
	clock += dt
	notice_left = maxf(0.0,notice_left-dt)
	hero = game.player
	relics.tick(dt,game.dash_cooldown)
	if mastery != null:
		mastery.advance(game, dt)
	route.advance(game,danger,dt,units)
	if chief!=null:
		if chief.alive():
			chief.advance(game,dt)
		else:
			_defeated(game,dt)
	neighbors.rebuild(game.enemies)
	for target: Combat.Enemy in units.keys():
		var unit: Unit = units[target]
		if not unit.fading and not unit.chief:
			var old: Vector2 = target.pos
			unit.advance(game,map,danger,dt, neighbors)
			if neighbors.enabled and target.pos != old:
				neighbors.moved(target, old)
		unit.pose(hero,dt)
		if unit.dying>=1.0:
			unit.model.queue_free()
			units.erase(target)
	danger.advance(game,dt)
	_sync(game,dt)


func _mark_goal(id: int) -> void:
	route.select_goal(id, units)
	_sync_chart()


func _sync_chart() -> void:
	navigation.pinned = route.pinned
	navigation.tracking = route.tracking
	navigation.route = route.path
	navigation.guide = route.objective() if navigation.boss else route.hint()
	if navigation.expanded:
		navigation.choices.clear()
		for id: int in map.places.size():
			if route.can_mark(id):
				navigation.choices[id] = route.describe(id as Site)
		if not navigation.choices.has(navigation.hovered):
			navigation._hover(-1)
	navigation.queue_redraw()


func toggle_chart() -> void:
	navigation.toggle()
	_sync_chart()


func _sync(game: Combat, dt: float) -> void:
	world.advance(hero,clock)
	landmarks.advance(route, dt)
	streets.advance(clock, dt)
	match region:
		Region.HARBOR:
			harbor.advance(dt)
		Region.KILNS:
			kilns.advance(dt, route.victory)
		Region.ARCHIVE:
			archive.advance(dt)
	var boss: bool = chief!=null and chief.alive()
	treasure.visible = Site.VAULT not in route.complete
	lens.visible = map.leg != 2 and Site.FOCUS in route.cleared and not map.final_open
	if lens.visible:
		lens.position = Map.world(map.approach(Site.FOCUS),1.81+0.16*sin(clock*2.7))
		lens.rotation.y = clock*1.41
	marker.visible = not boss and (route.focus_site != Site.ARENA or map.leg in [1, 2]) and route.focus_site in route.cleared
	if route.victory:
		marker.visible = true
	if marker.visible:
		marker.position = Map.world(map.features[route.focus_site],0.133)
		marker.rotation.y = clock*0.52
		marker.scale = Vector3.ONE*maxf(0.92,route.reach(route.focus_site)*0.016)
	var frame: float = 1.0-exp(-dt*3.32)
	var shift: Vector2 = (hero-previous).limit_length(4.0)*12.0
	var span: float = 2.82
	if boss:
		shift = ((chief.body.target.pos-hero)*0.375).limit_length(207.0)
		span = 5.84
	elif not route.victory and hero.distance_to(map.features[Site.FOCUS])<430.0:
		span = 3.86
		shift.y -= 73.0
	previous = hero
	lead = lead.lerp(Map.world(shift-Vector2(0,51)),frame)
	extra_span = lerpf(extra_span,span,frame)
	sync_left -= dt
	if sync_left<=0.0:
		sync_left = 0.082
		navigation.player = hero
		navigation.objectives = route.objectives
		navigation.visited = route.visited
		navigation.cleared = route.cleared
		navigation.done = route.complete
		navigation.finds = route.finds
		navigation.boss = boss
		navigation.threats.clear()
		for enemy: Combat.Enemy in game.enemies:
			navigation.threats.append(enemy.pos)
		_sync_chart()


func notice() -> String:
	var nearby: int = route.nearest()
	if nearby >= 0 and (nearby in route.cleared or route.victory):
		return route.hint()
	if route.trial_left > 0.0 and not map.sealed and notice_left <= 0.0:
		return route.hint()
	if notice_left>0.0:
		return message
	if map.sealed and not route.victory:
		if relics.empowered>0.0:
			return "Глубинный зуб   ·   +32% урона"
		if Relics.Gift.KNOT in relics.gifts and relics.guard<=0.0:
			return "Узел спасателя   ·   щит готов"
		if relics.surge>0.0:
			return "Тайник   ·   +12% урона"
	return route.hint()


func _text(canvas: Node2D, at: Vector2, text: String, tint: Color, size: int = 17) -> void:
	var start: Vector2 = (at-Vector2(137,0)).round()
	canvas.draw_string_outline(Meter.TYPE,start,text,HORIZONTAL_ALIGNMENT_CENTER,274,size,5,Meter.INK)
	canvas.draw_string(Meter.TYPE,start,text,HORIZONTAL_ALIGNMENT_CENTER,274,size,tint)


func _trail_tint() -> Color:
	if route.tracking:
		return Color("#ff926c")
	return Meter.JADE if route.pinned >= 0 else Meter.CREAM


func _trail(canvas: Node2D, project: Callable) -> void:
	if route.path.is_empty() or (map.sealed and not route.victory):
		return
	if route.tracking:
		var enemy: Vector2 = project.call(route.path[-1])
		if canvas.get_viewport_rect().grow(-46.0).has_point(enemy):
			return
	elif not route.victory and route.focus_site in route.visited and route.focus_site not in route.cleared:
		return
	var tint: Color = _trail_tint()
	var point: Vector2 = hero
	var near: float = 86.0 + fmod(clock*42.0,46.0)
	var total: float = 0.0
	for end: Vector2 in route.path:
		var dir: Vector2 = point.direction_to(end)
		var length: float = point.distance_to(end)
		while near <= total+length:
			if near > 431.0:
				return
			var pos: Vector2 = project.call(point + dir*(near-total))
			var next: Vector2 = project.call(point + dir*(near-total+12.0))
			var v: Vector2 = pos.direction_to(next)
			var side: Vector2 = v.orthogonal()
			var fade: float = smoothstep(86.0,137.0,near)*(1.0-smoothstep(263.0,431.0,near))
			canvas.draw_circle(pos,5.1,Color(tint,fade*0.127),true,-1.0,true)
			canvas.draw_colored_polygon(PackedVector2Array([pos+v*5.7,pos+side*2.35-v*1.72,pos-v*4.74,pos-side*2.35-v*1.72]),Color(tint,fade*0.83))
			near += 46.0
		point = end
		total += length


func draw(canvas: Node2D, project: Callable) -> void:
	if route == null or navigation.expanded:
		return
	var fighting: bool = chief!=null and chief.alive()
	for unit: Unit in units.values():
		if unit.chief or unit.fading:
			continue
		var point: Vector2 = project.call(unit.target.pos)
		point.y -= 62.0+(19.0 if unit.elite else 0.0)
		if point.y<(142.0 if fighting else 94.0):
			continue
		var width: float = 68.0 if unit.elite else 43.0
		var bar: Rect2 = Rect2(point.x-width*0.5,point.y,width,5 if unit.elite else 4)
		canvas.draw_rect(bar.grow(1.46),Meter.INK)
		bar.size.x *= clampf(unit.target.hp/unit.target.max_hp,0.0,1.0)
		canvas.draw_rect(bar,Meter.CREAM if unit.elite else Color("#dc5258"))
		if unit.elite:
			_text(canvas,point-Vector2(0,6),Catalog.NAMES[unit.kind],Meter.CREAM)
	if fighting:
		var ratio: float = chief.body.target.hp/chief.body.target.max_hp
		Meter.draw(canvas,Catalog.NAMES[chief.body.kind],ratio,Chief.BREAKS,chief.caption(),chief.open>0.0,1.0 if chief.stagger>0.0 else 0.0)
		return
	if exit_timer>0.0 and not route.victory:
		return
	var dest: Vector2 = project.call(route.goal)
	_trail(canvas,project)
	Meter.bearing(canvas,dest,_trail_tint())
	for i: int in map.features.size():
		var site: Site = i as Site
		if not route.interactable(site):
			continue
		var spot: Vector2 = project.call(map.features[i])
		var near: bool = hero.distance_to(map.features[i])<=route.reach(site)
		spot.y -= 83.0+2.7*sin(clock*3.1)
		if spot.y<107.0 or spot.y>canvas.get_viewport_rect().size.y-19:
			continue
		var can: bool = i in route.cleared or route.victory
		var mark: String = "E" if can else "×"
		var tint: Color = Meter.JADE if can else Meter.CREAM
		canvas.draw_circle(spot,14.4,Meter.INK,true,-1.0,true)
		canvas.draw_arc(spot,13.4,0,TAU,32,tint,1.62,true)
		_text(canvas,spot+Vector2(0,5.6),mark,tint,19)
		if can and (near or i in route.objectives):
			_text(canvas,spot-Vector2(0,22),route.label(site),tint)
