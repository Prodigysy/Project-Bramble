extends RefCounted

signal summon(count: int)
signal warning(text: String)

const Unit = preload("res://game/wake_unit.gd")
const Danger = Unit.Danger
const Map = Unit.Map
const Combat = Unit.Combat
const Catalog = Unit.Catalog
const Kind = Unit.Kind
const Pattern = Catalog.Pattern
const BREAKS: Array[float] = [0.67,0.33]
const CAPTIONS: Array[String] = [
	"Взмах клешней","Звон прилива","Бортовой залп",
	"Двойной удар","Ливень стекла","Горячие желоба",
	"Взмах крыльев","Отзвук шагов","Затмение",
]
const STEPS: Array[float] = [0.94,1.29,1.02,1.16,1.28,1.06,1.0,1.41,1.32]
const HAND: Array[int] = [0,1,2,0,2,1]

var body: Unit
var map: Map
var danger: Danger
var stage: int = 1
var sequence: int = 0
var pressure: int = 0
var pattern: Pattern
var stagger: float = 0.0
var wind_down: float = 0.0
var open: float = 0.0
var start: Vector2
var history: PackedVector2Array = PackedVector2Array()
var sample: float = 0.0
var cooler: bool
var harbor_safety: bool
var starlight: bool
var swells: int = 0
var health_floor: float


func _init(unit: Unit, layout: Map, hazards: Danger, refuge: bool, blessing: bool) -> void:
	body = unit
	map = layout
	danger = hazards
	harbor_safety = refuge
	cooler = map.first and map.second
	starlight = blessing
	start = layout.center(Map.Site.ARENA)
	body.cooldown = 1.65
	health_floor = unit.target.max_hp*BREAKS[0]
	body.face = Vector2.DOWN


func alive() -> bool:
	return body.target.hp > 0.0


func limit(amount: float) -> float:
	if stagger > 0.0 or not alive():
		return 0.0
	return minf(amount,maxf(0.0,body.target.hp-health_floor))


func multiplier() -> float:
	if stagger>0.0:
		return 0.0
	if open>0.0:
		return 1.56 if body.kind == Kind.FOUNDER else 1.34
	return 0.94


func caption() -> String:
	if stagger>0.0:
		return "Фаза %d · подкрепление" % stage
	if body.windup>0.0:
		return CAPTIONS[pattern] + (" · дважды" if _has_follow_up() else "")
	if open>0.0:
		return "Уязвимость · %.1f с" % open
	return ["Солёный панцирь","Тяжёлая броня","Крылья ночи"][map.region]


func _phase(game: Combat) -> void:
	stage += 1
	health_floor = body.target.max_hp*BREAKS[1] if stage==2 else 0.0
	body.windup = 0.0
	body.release = -1.0
	body.cooldown = 1.84
	sequence = 1 if stage==2 else 2
	open = 0.0
	stagger = 1.41
	wind_down = 0.0
	danger.clear()
	for i: int in range(game.shots.size()-1,-1,-1):
		if game.shots[i].hostile:
			game.shots.remove_at(i)
	danger.flash(body.target.pos,Catalog.CREST[map.region],3.71)
	summon.emit(2 if stage==2 else 3)
	warning.emit(["Удар колокола зовёт обитателей дна.","Вспыхнули боковые печи. Не стой у краёв.","Страницы атласа оживают. Следи за метками."][map.region])


func advance(game: Combat, dt: float) -> void:
	if not alive():
		return
	body.tick(dt)
	if stage < 3 and body.target.hp<=health_floor+0.001:
		_phase(game)
	stagger = maxf(0.0,stagger-dt)
	wind_down = maxf(0.0,wind_down-dt)
	open = maxf(0.0,open-dt)
	body.model.vulnerable = open>0.0
	body.model.intensity = 0.82 if stagger>0.0 else (0.53 if open>0.0 else 0.08)
	sample -= dt
	if sample<=0.0:
		sample = 0.38
		history.append(game.player)
		if history.size()>9:
			history.remove_at(0)
	if stagger>0.0:
		return
	if body.windup>0.0:
		if body.cast_done(dt):
			_commit(game)
		return
	if wind_down>0.0:
		return
	var direction: Vector2 = body.target.pos.direction_to(game.player)
	var distance: float = body.target.pos.distance_to(game.player)
	body.face = direction
	if body.cooldown<=0.0 and game.get_viewport().get_visible_rect().grow(-23.0).has_point(game._project_position(body.target.pos)):
		var action: int = HAND[sequence%HAND.size()]
		if distance>314.0 and action==0 and body.kind==Kind.PILOT:
			action = 2
		pattern = (int(map.region)*3+action) as Pattern
		sequence += 1
		body.start_cast(game.player,STEPS[pattern]-(stage-1)*0.064)
		_cast(game.player)
		return
	var motion: Vector2 = direction
	if distance < (176.0 if body.kind==Kind.PILOT else 230.0):
		motion = direction.orthogonal()*(0.66 if sequence%2==0 else -0.66)
		if distance < 139.0:
			motion -= direction*0.49
	var speed: float = body.speed(game)*(1.0+0.08*stage)
	var spot: Vector2 = body.target.pos+motion*speed*dt
	body.target.pos = map.walk(body.target.pos,spot,body.target.radius+4.0)
	body.moving = true


func _cast(player: Vector2) -> void:
	body.model.pattern = pattern
	body.model.delay = Catalog.ECLIPSE_DELAY if pattern == Pattern.ECLIPSE else 0.0
	body.model.follow_up = Catalog.HAMMER_RETURN if pattern == Pattern.HAMMER else 0.0
	if pattern == Pattern.CLAWS and stage >= 2:
		body.model.follow_up = Catalog.CLAW_RETURN
	var here: Vector2 = body.target.pos
	var caster: Combat.Enemy = body.target
	var delay: float = body.length
	var dir: Vector2 = body.face
	var side: Vector2 = dir.orthogonal()
	match pattern:
		Pattern.CLAWS:
			danger.fan(here,player,331.0,132.0,delay,25.0,"Клешни Лоцмана",caster)
			if stage>=2:
				danger.fan(here,here-dir,251.0,98.0,delay+Catalog.CLAW_RETURN,20.0,"Обратный удар Лоцмана",caster)
		Pattern.TIDE:
			swells += 1
			var width: float = 91.0 if harbor_safety else 126.0
			for i: int in 2+(1 if stage==3 else 0):
				var r: float = 141.0+i*177.0
				danger.ring(here,r-width*0.41,r+width*0.59,delay+i*0.63,19.0,"Прилив Лоцмана",Danger.BELL,caster)
			if stage==3 and not harbor_safety:
				danger.disk(here,88.0,delay+0.41,19.0,"Звон колокола",Danger.BELL,0.0,caster)
		Pattern.BROADSIDE:
			for n: int in range(-1,2):
				var muzzle: Vector2 = here+side*n*73.0
				danger.lane(muzzle,muzzle+dir.rotated(n*0.26)*681.0,34.0,delay,18.0,"Бортовой залп",Danger.BELL,caster)
		Pattern.HAMMER:
			for n: int in 2:
				var p: Vector2 = player+side*(-68.0 if n==0 else 68.0)
				danger.disk(p,144.0,delay+n*Catalog.HAMMER_RETURN,23.0,"Молот плавильщика",Danger.FIRE,0.0,caster)
			if stage==3:
				danger.ring(player,171.0,278.0,delay+1.06,18.0,"Трещина в форме",Danger.FIRE,caster)
		Pattern.SMELT:
			for i: int in stage+2:
				var spread: Vector2 = Vector2.from_angle(sequence*1.1+TAU*i/(stage+1))
				var p: Vector2 = player if i==0 else player+spread*216.0
				danger.disk(p,91.0,delay+i*0.25,18.0,"Ливень стекла",Danger.FIRE,1.39 if cooler else 3.28,caster)
		Pattern.JETS:
			for i: int in range(-2,3):
				var line: Vector2 = player+side*i*195.0
				danger.lane(line-dir*841.0,line+dir*841.0,49.0,delay+absf(i)*0.21,21.0,"Прорыв жёлоба",Danger.FIRE,caster)
		Pattern.WINGS:
			for n: int in range(-1,2):
				var ray: Vector2 = dir.rotated(n*0.68)
				danger.lane(here,here+ray*786.0,54.0,delay,21.0,"Перо Архивариуса",Danger.STARS,caster)
		Pattern.ECHO:
			var last: Vector2 = Vector2.INF
			var order: int = 0
			for n: int in range(history.size()-1,-1,-1):
				var point: Vector2 = history[n]
				if point.distance_squared_to(last)<83.0*83.0:
					continue
				last = point
				danger.disk(point,95.0,delay+0.214*order,18.0,"Отзвук шагов",Danger.STARS,0.0,caster)
				order += 1
			danger.disk(player,103.0,delay+0.18*order,19.0,"Печать памяти",Danger.STARS,0.0,caster)
		Pattern.ECLIPSE:
			var safe: float = 171.0 if starlight else 139.0
			danger.ring(here,safe,458.0,delay+Catalog.ECLIPSE_DELAY,26.0,"Затмение",Danger.STARS,caster)
			danger.disk(here,safe-7.0,delay+Catalog.ECLIPSE_DELAY,0.0,"",Danger.LIGHT,0.0,caster)
			if stage>=2:
				danger.disk(here,180.0,delay+1.69,21.0,"Крах звезды",Danger.STARS,0.0,caster)


func _commit(game: Combat) -> void:
	var point: Vector2 = body.target.pos
	var aim: float = body.face.angle()
	var pause: float = 1.27
	wind_down = 0.43
	match pattern:
		Pattern.TIDE,Pattern.HAMMER,Pattern.ECLIPSE:
			open = 2.24
			wind_down = 1.45
			pause = 2.47
		Pattern.BROADSIDE:
			game._enemy_burst(point,aim,5+stage*2,0.31,225.0,14.0,"Осколки соли")
		Pattern.SMELT:
			game._enemy_burst(point,aim,8+stage*2,TAU/(8+stage*2),186.0,14.0,"Стеклянная дробь")
			pause = 2.15
		Pattern.WINGS:
			for i: int in 2:
				game._enemy_burst(point+body.face.orthogonal()*(i*2-1)*89.0,aim,3+stage,0.27,247.0,13.0,"Перо Архивариуса")
		Pattern.ECHO:
			pause = 1.94
		Pattern.JETS:
			pause = 1.79
	if _has_follow_up():
		_return_strike(game.player)
		pause = maxf(pause, 1.76)
	body.cooldown = pause-(stage-1)*0.143


func _has_follow_up() -> bool:
	return stage + pressure > 3 and pattern in [Pattern.BROADSIDE, Pattern.JETS, Pattern.WINGS]


func _return_strike(player: Vector2) -> void:
	var caster: Combat.Enemy = body.target
	match pattern:
		Pattern.BROADSIDE:
			warning.emit("Отлив · встань между кольцами")
			danger.ring(caster.pos, 312.0, 423.0, 1.07, 20.0, "Отлив", Danger.BELL, caster)
			danger.ring(caster.pos, 157.0, 238.0, 1.88, 20.0, "Отлив", Danger.BELL, caster)
		Pattern.JETS:
			warning.emit("Обратный жар · перейди в погасший жёлоб")
			var side: Vector2 = body.face.orthogonal()
			for i: int in range(-2, 2):
				var center: Vector2 = body.dest + side * (i + 0.5) * 195.0
				danger.lane(center - body.face * 841.0, center + body.face * 841.0, 42.0, 1.19, 20.0, "Обратный жар", Danger.FIRE, caster)
		Pattern.WINGS:
			warning.emit("Росчерк · выйди из перекрестия")
			for turn: int in [-1, 1]:
				var diagonal: Vector2 = body.face.rotated(turn * PI * 0.25) * 406.0
				danger.lane(player - diagonal, player + diagonal, 42.0, 1.09, 21.0, "Росчерк Архивариуса", Danger.STARS, caster)
