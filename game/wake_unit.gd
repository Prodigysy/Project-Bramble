extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Kit = preload("res://game/wake_kit.gd")
const Actor = preload("res://game/wake_actor.gd")
const Danger = preload("res://game/wake_dangers.gd")
const Catalog = Actor.Catalog
const Kind = Catalog.Kind
const Map = Kit.Map
const WAYPOINT_RADIUS: float = 30.0

var target: Combat.Enemy
var model: Actor
var kind: Kind
var site: Map.Site
var elite: bool
var chief: bool
var face: Vector2 = Vector2.DOWN
var dest: Vector2
var windup: float = 0.0
var length: float = 0.0
var release: float = -1.0
var dying: float = 0.0
var fading: bool = false
var cooldown: float
var recovery: float = 0.0
var moving: bool = false
var flank: float = 1.0
var rush: float = 0.0
var hit: bool = false
var count: int = 0
var route_timer: float = 0.0
var waypoint: Vector2
var age: float = 0.0
var start: Vector2


func _init(type: Kind, spot: Vector2, room: Map.Site, kit: Kit, strength: float, special: bool = false) -> void:
	kind = type
	site = room
	elite = special
	chief = Catalog.is_chief(type)
	var foe: Combat.Foe = Combat.Foe.SHOOTER if ranged() else Combat.Foe.ROGACH
	if special or chief:
		foe = Combat.Foe.GOLEM
	var life: float = Catalog.LIFE[type]*strength*(1.71 if special else 1.0)
	target = Combat.Enemy.new(foe,spot,life,Catalog.HITBOX[type]*(1.21 if special else 1.0),Catalog.PACE[type])
	model = Actor.new()
	kit.add_child(model)
	model.prepare(kit,type,special)
	model.position = Map.world(spot)
	cooldown = kit.rng.randf_range(0.82,1.72)
	flank = -1.0 if kit.rng.randf() < 0.5 else 1.0
	start = spot
	dest = spot
	waypoint = spot


func ranged() -> bool:
	return kind in [Kind.NAUTILUS,Kind.RETORT,Kind.RAY]


func pose(hero: Vector2, dt: float) -> void:
	if fading:
		dying = minf(1.0,dying+dt/(1.31 if chief else 0.43))
	var cast: float = 1.0-windup/length if windup > 0.0 else 0.0
	model.pose(dt,target.pos,hero,face,moving,cast,release,clampf(target.flash/Combat.ENEMY_HIT_TIME,0.0,1.0),dying)


func tick(delta: float) -> void:
	age += delta
	cooldown = maxf(0.0,cooldown-delta)
	recovery = maxf(0.0,recovery-delta)
	route_timer -= delta
	target.flash = maxf(0.0,target.flash-delta)
	target.slow_time = maxf(0.0,target.slow_time-delta)
	target.frost_slow = maxf(0.0,target.frost_slow-delta)
	if release >= 0.0:
		release += delta
		if release > model.delay + model.follow_up + 0.345:
			release = -1.0
	moving = false


func speed(game: Combat) -> float:
	var rate: float = 1.0-game.combat_stats.slow/100.0 if target.slow_time>0.0 else 1.0
	if target.frost_slow>0.0:
		rate = minf(rate,0.57)
	if chief:
		rate = maxf(0.78,rate)
	return target.speed*maxf(0.0,rate)*(1.13 if elite else 1.0)


func start_cast(point: Vector2, duration: float) -> void:
	length = duration
	windup = duration
	dest = point
	face = target.pos.direction_to(point)
	if face.is_zero_approx():
		face = Vector2.DOWN
	release = -1.0


func cast_done(dt: float) -> bool:
	if windup <= 0.0:
		return false
	windup = maxf(0.0,windup-dt)
	if windup > 0.0:
		return false
	release = 0.0
	count += 1
	return true


func advance(game: Combat, map: Map, danger: Danger, dt: float) -> void:
	tick(dt)
	if windup > 0.0:
		if cast_done(dt):
			_commit(game)
		return
	if rush>0.0:
		_dash(game,map,dt)
		return
	if recovery>0.0:
		model.vulnerable = true
		model.intensity = 0.59
		return
	model.intensity = 0.0
	model.vulnerable = false
	var distance: float = target.pos.distance_to(game.player)
	var to_player: Vector2 = target.pos.direction_to(game.player)
	var attack_range: float = [94.0,445.0,0.0,310.0,443.0,0.0,247.0,493.0,0.0][kind]
	var clear: bool = distance < attack_range and map.clear_path(target.pos,game.player,6.0)
	if clear and cooldown <= 0.0 and game.get_viewport().get_visible_rect().has_point(game._project_position(target.pos)):
		_warn(game,map,danger)
		return
	var dir: Vector2
	if clear and ranged():
		dir = to_player.orthogonal()*flank*0.61
		if distance < 201.0:
			dir -= to_player*0.84
		elif distance > 337.0:
			dir += to_player*0.48
	elif clear and distance<target.radius+22.0:
		dir = to_player.orthogonal()*flank*0.4
	else:
		dir = _follow(map,game.player)
	if dir.length_squared() > 0.02:
		face = to_player if ranged() and clear else dir.normalized()
	dir = (dir+_avoid(game)).limit_length(1.0)
	var pos: Vector2 = target.pos
	target.pos = map.walk(pos,pos+dir*speed(game)*dt)
	moving = target.pos.distance_squared_to(pos)>0.024
	if not moving:
		route_timer = minf(route_timer,0.067)


func _follow(map: Map, point: Vector2) -> Vector2:
	if route_timer <= 0.0 or target.pos.distance_squared_to(waypoint) < WAYPOINT_RADIUS * WAYPOINT_RADIUS:
		route_timer = 0.33
		var path: PackedVector2Array = map.route(target.pos, point, WAYPOINT_RADIUS)
		waypoint = point if path.is_empty() else path[0]
		if path.size() > 1 and target.pos.distance_to(waypoint) < WAYPOINT_RADIUS and map.clear_path(target.pos, path[1], Map.BODY):
			waypoint = path[1]
	return target.pos.direction_to(waypoint)


func _avoid(game: Combat) -> Vector2:
	var dir: Vector2 = Vector2.ZERO
	for other: Combat.Enemy in game.enemies:
		if other == target:
			continue
		var diff: Vector2 = target.pos-other.pos
		var width: float = other.radius+target.radius+9.0
		if diff.length_squared() < width*width:
			dir += diff.normalized()*(1.0-diff.length()/width)*2.28
	return dir


func _warn(game: Combat, map: Map, danger: Danger) -> void:
	var a: Vector2 = target.pos
	var p: Vector2 = game.player
	var duration: float = Catalog.CAST[kind]
	start_cast(p,duration)
	match kind:
		Kind.LOUSE:
			danger.fan(a,p,115.0,102.0,duration,15.0,"Укус солегрыза",target)
		Kind.NAUTILUS:
			if count%2==1:
				danger.disk(p,86.0,duration,16.0,"Соляные шипы",Danger.BELL,0.0,target)
			else:
				danger.lane(a,p,16.0,duration,0.0,"",Danger.BELL,target)
		Kind.BORER,Kind.FOLIO:
			var range_limit: float = 395.0 if kind == Kind.BORER else 316.0
			dest = a
			for i: int in 24:
				var pos: Vector2 = a+face*range_limit*(i+1)/24.0
				if not map.available(pos):
					break
				dest = pos
			danger.lane(a,dest,target.radius+12.0,duration,0.0,"",Danger.DANGER,target)
		Kind.RETORT:
			var cooled: bool = map.first and map.second
			danger.disk(p,79.0,duration,14.0,"Капля расплава",Danger.FIRE,1.24 if cooled else 3.24,target)
		Kind.RAY:
			danger.disk(p,93.0,duration,18.0,"След звезды",Danger.STARS,0.0,target)
			if count%2==1 or elite:
				danger.disk(p,81.0,duration+1.23,17.0,"Эхо звезды",Danger.STARS,0.0,target)


func _commit(game: Combat) -> void:
	cooldown = 2.26 if ranged() else 1.81
	if elite:
		cooldown *= 0.86
	flank *= -1.0
	match kind:
		Kind.NAUTILUS:
			if count%2 == 1:
				game._enemy_burst(target.pos,face.angle(),5 if elite else 3,0.21,263.0,13.0,"Иглы наутилуса")
		Kind.BORER,Kind.FOLIO:
			rush = 0.47 if kind==Kind.BORER else 0.34
			hit = false
		Kind.LOUSE:
			recovery = 0.29
		Kind.RETORT:
			if elite:
				game._enemy_burst(target.pos,face.angle(),3,0.24,207.0,11.0,"Осколки реторты")


func _dash(game: Combat, map: Map, dt: float) -> void:
	var a: Vector2 = target.pos
	target.pos = map.walk(a,a.lerp(dest,minf(1.0,dt/rush)))
	moving = true
	if not hit and game._hit_segment(game.player,a,target.pos,target.radius+12.0):
		game._hurt(21.0 if kind==Kind.BORER else 16.0,"Бурильщик" if kind==Kind.BORER else "Пикирование листокрыла")
		hit = true
	rush = maxf(0.0,rush-dt)
	if rush <= 0.0:
		recovery = 1.36 if kind == Kind.BORER else 0.39
		route_timer = 0.0


func multiplier(player: Vector2) -> float:
	if kind == Kind.LOUSE and recovery<=0.0 and face.dot(target.pos.direction_to(player)) > 0.49:
		return 0.67
	if kind == Kind.BORER and recovery > 0.0:
		return 1.65
	return 1.0
