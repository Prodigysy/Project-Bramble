extends RefCounted

const Game = preload("res://game/bramble.gd")
const Heroes = preload("res://game/heroes.gd")
const Build = preload("res://game/class_build.gd")
const FX = preload("res://game/class_effects.gd")
const Branch = Build.Branch
const Fusion = Build.Fusion
const Art = FX.Art
const Kind = Heroes.Kind
const LYNX_ALERT: float = Heroes.LYNX_ALERT
const LYNX_LEASH: float = 660.0
const LYNX_SWITCH: float = 44.0

var companion: Vector2 = Vector2.INF
var animal_facing: Vector2 = Vector2.DOWN
var stride: float = 0.0
var bite_left: float = 0.0
var bite_contact: float = 0.0
var bite_target: Game.Enemy
var recall_left: float = 0.0
var hunt_left: float = 0.0
var quarry: Game.Enemy
var patrol_target: Game.Enemy
var blocked_target: Game.Enemy
var blocked_left: float = 0.0
var first_bite: bool = false
var guarding: bool = false
var return_heal: float = 0.0
var route: PackedVector2Array = []
var retry: float = 0.0
var stalled: float = 0.0
var rage: int = 0
var charged: int = 0
var guard_left: float = 0.0
var combo_time: float = 0.0
var swings: int = 0
var marked: Game.Enemy
var cuts: int = 0
var opening: int = 0
var recovery: float = 0.0
var echo_ready: bool = false
var echo_left: float = 0.0
var echo_origin: Vector2
var echo_direction: Vector2
var echo_strike: bool = false


func status(kind: Heroes.Kind) -> String:
	match kind:
		Kind.LON:
			return "Рысь на охоте" if hunt_left > 0.0 else ("Охота" if guarding else "Рысь на пути")
		Kind.SWORDSMAN:
			return "Натиск ×%d" % charged if charged > 0 else "Прорыв %d/5" % rage
		Kind.ASSASSIN:
			return "Крит ×%d" % opening if opening > 0 else "Подмена"
	return ""


func stats(g: Game) -> void:
	var r: PackedInt32Array = g.class_build.ranks
	match g.hero:
		Kind.LON:
			if r[Branch.BRIAR] >= 2:
				g.combat_stats.radius += 50.0
			if r[Branch.TRACK] == 3:
				g.combat_stats.dash -= 1.0
		Kind.SWORDSMAN:
			if r[Branch.ARC] > 0:
				g.combat_stats.radius += 26.0 if r[Branch.ARC] == 3 else 12.0
			if r[Branch.ARC] >= 2:
				g.combat_stats.angle += 30
		Kind.ASSASSIN:
			if r[Branch.CROSSCUT] > 0:
				g.combat_stats.radius += 12.0
			if r[Branch.CROSSCUT] >= 2:
				g.combat_stats.angle += 36
			if r[Branch.PRECISION] > 0:
				g.combat_stats.crit_multiplier += 0.45
			if r[Branch.VEIL] > 0:
				g.combat_stats.dash -= 0.5


func reach(g: Game) -> float:
	return g.combat_stats.radius + (30.0 if charged > 0 and g.class_build.fusion == Fusion.BREACH else 0.0)


func incoming(g: Game, power: float) -> float:
	if g.hero == Kind.LON and guarding:
		var bark: int = g.class_build.active_rank(Branch.BARK)
		if bark > 0:
			g._branch_cue(Branch.BARK, g.player, companion, 53.0)
		return power * (0.68 if bark == 3 else (0.76 if bark > 0 else 0.82))
	if g.hero == Kind.SWORDSMAN and guard_left > 0.0:
		return power - (6.0 if g.class_build.active_rank(Branch.PARRY) == 3 else 3.0)
	return power


func dash(g: Game) -> void:
	var r: PackedInt32Array = g.class_build.ranks
	var end: Vector2 = g.player + g.dash_direction * 68.0
	match g.hero:
		Kind.LON:
			g.class_effects.pulse(Art.HUNT, g.player, end, 34.0, 0.54)
			quarry = _focus(g, 495.0, g.aim, true)
			if quarry != null:
				if r[Branch.TRACK] > 0:
					g._branch_cue(Branch.TRACK, g.player, quarry.pos, 37.0)
				patrol_target = null
				recall_left = 0.0
				bite_target = null
				bite_left = 0.0
				hunt_left = 5.0 if r[Branch.TRACK] >= 2 else 4.0
				guarding = false
				first_bite = true
				route.clear()
		Kind.SWORDSMAN:
			g.class_effects.pulse(Art.ADVANCE, g.player, end, 30.0 + rage * 3.0, 0.49)
			charged = rage + (rage >> 1 if r[Branch.FURY] == 3 else 0) + (2 if g.mutated else 0)
			rage = rage >> 1 if g.class_build.fusion == Fusion.TORCH else 0
			if rage > 0 and g.class_build.fusion == Fusion.TORCH:
				g.class_effects.cues.fusion(Fusion.TORCH, g.player, end, 56.0)
			if r[Branch.PARRY] > 0:
				g._branch_cue(Branch.PARRY, g.player, end, 58.0)
				guard_left = 3.0 if r[Branch.PARRY] >= 2 else 2.0
			if charged > 0:
				g.fire_cooldown = 0.0
		Kind.ASSASSIN:
			g.class_effects.pulse(Art.SLIP, g.player, end, 42.0, 0.63)
			if r[Branch.VEIL] > 0:
				g._branch_cue(Branch.VEIL, g.player, end, 25.0)
			echo_origin = g.player
			echo_direction = g.dash_direction
			echo_ready = g.mutated
			echo_strike = false
			echo_left = 0.38
			opening = 2 if r[Branch.VEIL] == 3 else 1
			combo_time = 3.0 if r[Branch.VEIL] >= 2 else 2.0
			g.fire_cooldown = 0.0


func tick(g: Game, delta: float) -> void:
	echo_left = maxf(0.0, echo_left - delta)
	combo_time = maxf(0.0, combo_time - delta)
	guard_left = maxf(0.0, guard_left - delta)
	recovery = maxf(0.0, recovery - delta)
	if combo_time <= 0.0:
		rage = 0
		opening = 0
		echo_ready = false
		swings = 0
	if marked != null and (marked.hp <= 0.0 or not g.enemies.has(marked)):
		marked = null
		cuts = 0
	if g.hero == Kind.LON:
		_lynx(g, delta)


func _focus(g: Game, limit: float, forward: Vector2, hunt: bool = false) -> Game.Enemy:
	var chosen: Game.Enemy
	var best: float = INF
	for enemy: Game.Enemy in g.enemies:
		if not g._can_hit_enemy(enemy) or (hunt and enemy.kind in [Game.Foe.BARREL, Game.Foe.ROOT]):
			continue
		var offset: Vector2 = enemy.pos - g.player
		var distance: float = offset.length()
		if distance > limit + enemy.radius:
			continue
		var angle: float = forward.dot(offset.normalized())
		if angle < 0.82 and not hunt and distance > enemy.radius:
			continue
		var score: float = distance + (1.0 - angle) * limit * 1.8
		if score < best:
			best = score
			chosen = enemy
	return chosen


func _return(g: Game) -> void:
	recall_left = 0.62
	if not first_bite:
		return_heal = (7.0 if g.mutated else 0.0) + (10.0 if g.class_build.fusion == Fusion.HEARTH else 0.0)
	quarry = null
	hunt_left = 0.0
	route.clear()


func heel(g: Game) -> Vector2:
	var forward: Vector2 = g.aim if not g.aim.is_zero_approx() else Vector2.DOWN
	var best: Vector2 = g.player
	for side: int in [1, -1, 0]:
		var offset: Vector2 = forward.orthogonal() * (43.0 * side) - forward * (13.0 if side != 0 else 43.0)
		var point: Vector2 = g.player
		for i: int in 6:
			point = g._companion_walk(point, point + offset / 6.0)
		if point.distance_squared_to(g.player) > best.distance_squared_to(g.player):
			best = point
		if best.distance_squared_to(g.player) >= 37.0 * 37.0:
			break
	return best


func _watch(g: Game) -> Game.Enemy:
	var area: Rect2 = g.get_viewport().get_visible_rect()
	var chosen: Game.Enemy
	var best: float = INF
	for enemy: Game.Enemy in g.enemies:
		if enemy == blocked_target:
			continue
		var retained: bool = enemy == patrol_target
		var limit: float = LYNX_LEASH if retained else LYNX_ALERT
		var distance: float = enemy.pos.distance_squared_to(g.player)
		if distance > limit * limit or not g._class_hittable(enemy):
			continue
		if not area.has_point(g._project_position(enemy.pos)):
			continue
		var score: float = sqrt(distance) - (LYNX_SWITCH if retained else 0.0)
		if score < best:
			best = score
			chosen = enemy
	return chosen


func _lynx(g: Game, delta: float) -> void:
	var r: PackedInt32Array = g.class_build.ranks
	var fusion: Build.Fusion = g.class_build.fusion
	recall_left = maxf(0.0, recall_left - delta)
	if blocked_target != null:
		blocked_left -= delta
		if blocked_left <= 0.0 or blocked_target.hp <= 0.0:
			blocked_target = null
	if not companion.is_finite() or companion.distance_squared_to(g.player) > 760.0 * 760.0:
		companion = heel(g)
		animal_facing = g.aim
		route.clear()
	if hunt_left > 0.0:
		hunt_left -= delta
		if hunt_left <= 0.0 or quarry == null or not g.enemies.has(quarry) or not g._class_hittable(quarry):
			_return(g)
	var hunting: bool = hunt_left > 0.0
	var target: Game.Enemy = quarry
	if not hunting:
		if recall_left <= 0.0 and return_heal <= 0.0 and g.stage != Game.Stage.THRONE_EXIT and g.queen_intro_left <= 0.0:
			target = _watch(g)
		if target != patrol_target:
			route.clear()
			stalled = 0.0
			patrol_target = target
	var destination: Vector2 = g.player + g.aim.orthogonal() * 43.0 - g.aim * 13.0
	if target != null:
		var direction: Vector2 = target.pos.direction_to(g.player)
		if direction == Vector2.ZERO:
			direction = -g.aim
		destination = target.pos + direction.rotated(0.49) * (target.radius + 22.0)
	var speed: float = 348.0 if not hunting else (580.0 if r[Branch.TRACK] > 0 else 440.0)
	var before: Vector2 = companion
	var returning: bool = target == null and g.player.distance_squared_to(companion) > 135.0 * 135.0
	if not hunting and (returning or g.player.distance_squared_to(companion) > LYNX_LEASH * LYNX_LEASH):
		speed = 490.0
		destination = g.player
	_move(g, destination, speed, delta)
	stride = before.distance_to(companion) / maxf(delta, 0.0001)
	if stride > 6.0:
		animal_facing = before.direction_to(companion)
	elif target == null:
		animal_facing = g.aim
	var protection: float = 141.0 if r[Branch.BARK] >= 2 else 102.0
	guarding = not hunting and companion.distance_squared_to(g.player) <= protection * protection
	if guarding and return_heal > 0.0:
		if fusion == Fusion.HEARTH:
			g.class_effects.cues.fusion(Fusion.HEARTH, companion, g.player, 54.0)
		g._heal_with_feedback(return_heal)
		return_heal = 0.0
	bite_left = maxf(0.0, bite_left - delta)
	if bite_target != null:
		bite_contact -= delta
		if bite_contact > 0.0:
			return
		var foe: Game.Enemy = bite_target
		bite_target = null
		if g.enemies.has(foe) and g._class_hittable(foe) and companion.distance_to(foe.pos) <= foe.radius + 44.0:
			_bite(g, foe)
		return
	if target == null or (hunting and hunt_left <= 0.0) or companion.distance_to(target.pos) > target.radius + 35.0:
		return
	animal_facing = companion.direction_to(target.pos)
	if bite_left > 0.0 or (stride > 145.0 and companion.distance_to(target.pos) > target.radius + 25.0):
		return
	bite_target = target
	bite_contact = 0.14
	bite_left = 0.47 if (hunting and r[Branch.FANG] >= 2) or (guarding and fusion == Fusion.TWIN) else 0.73


func _bite(g: Game, target: Game.Enemy) -> void:
	var r: PackedInt32Array = g.class_build.ranks
	var fusion: Build.Fusion = g.class_build.fusion
	var hunting: bool = hunt_left > 0.0 and target == quarry
	var boost: bool = hunting and first_bite and fusion == Fusion.QUARRY
	var power: float = g.combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	power *= 1.24 if hunting else 0.78
	if hunting and (g._is_elite(target) or target.kind == Game.Foe.HEALER):
		power *= 1.5
	power *= 1.45 if r[Branch.FANG] == 3 else (1.2 if r[Branch.FANG] > 0 else 1.0)
	if boost:
		g.class_effects.cues.fusion(Fusion.QUARRY, companion, target.pos, 65.0)
		power *= 2.0
	first_bite = false
	g.class_effects.pulse(Art.CLAW, companion, target.pos, 24.0, 0.27)
	if guarding and fusion == Fusion.TWIN:
		g.class_effects.cues.fusion(Fusion.TWIN, companion, target.pos, 51.0)
	elif r[Branch.FANG] > 0:
		g._branch_cue(Branch.FANG, companion, target.pos, 47.0)
	if fusion == Fusion.BRISTLE:
		g.class_effects.cues.fusion(Fusion.BRISTLE, target.pos, companion, 61.0)
		_thicket(g, target.pos)
	g._damage_enemy(g.enemies.find(target), power, "Рысь", false)


func _move(g: Game, destination: Vector2, speed: float, delta: float) -> void:
	retry = maxf(0.0, retry - delta)
	if not route.is_empty() and route[-1].distance_squared_to(destination) > 108.0 * 108.0:
		route.clear()
	while not route.is_empty() and route[0].distance_squared_to(companion) < 9.0:
		route.remove_at(0)
	var goal: Vector2 = destination if route.is_empty() else route[0]
	if goal.distance_squared_to(companion) < 4.0:
		stalled = 0.0
		return
	var step: Vector2 = companion.move_toward(goal, speed * delta)
	var next: Vector2 = g._companion_walk(companion, step)
	if next.distance_to(companion) < companion.distance_to(step) * 0.45:
		stalled += delta
		if retry <= 0.0 and g.stage in [Game.Stage.GROVE, Game.Stage.PORTAL] and destination.distance_to(companion) > 52.0:
			route = g.grove_navigation.route(companion, destination, Game.PLAYER_RADIUS)
			retry = 0.42
		if stalled > 0.6 and hunt_left > 0.0:
			_return(g)
		elif stalled > 0.56 and patrol_target != null and route.is_empty():
			blocked_target = patrol_target
			blocked_left = 1.6
			patrol_target = null
			stalled = 0.0
		if stalled > 0.9 and g.player.distance_to(companion) > 130.0:
			g.class_effects.pulse(Art.ROOTS, companion, companion, 29.0)
			next = heel(g)
			g.class_effects.pulse(Art.ROOTS, next, next, 29.0)
			stalled = 0.0
	else:
		stalled = 0.0
	companion = next


func _thicket(g: Game, point: Vector2) -> void:
	var r: int = g.class_build.active_rank(Branch.THICKET)
	if r == 0:
		return
	var fusion: Build.Fusion = g.class_build.fusion
	var radius: float = 61.0 if r >= 2 else 41.0
	if fusion == Fusion.RIND and guarding:
		radius += 49.0
		g.class_effects.cues.fusion(Fusion.RIND, point, g.player, radius)
	if fusion == Fusion.TRAIL and hunt_left > 0.0:
		g.class_effects.cues.fusion(fusion, point, point + g.aim, radius)
	else:
		g._branch_cue(Branch.THICKET, point, point + g.aim, radius)
	var power: float = g.combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR * (0.76 if fusion == Fusion.TRAIL and hunt_left > 0.0 else 0.38)
	for i: int in (2 if fusion == Fusion.CANOPY else 1):
		if fusion == Fusion.CANOPY:
			g.class_effects.cues.fusion(Fusion.CANOPY, point, point + g.aim, radius, 0.24 * i)
		g.class_effects.arm(point, point, radius, power, g._class_source(Branch.THICKET), 0.10 + 0.24 * i, 0.0, 0.62 if r == 3 else 0.0, Art.ROOTS)


func attack(g: Game) -> void:
	g.fire_cooldown = g.combat_stats.interval
	g._fire_thorn_volley()
	match g.hero:
		Kind.LON:
			_whip(g)
		Kind.SWORDSMAN:
			_sweep(g)
		Kind.ASSASSIN:
			_cut(g)


func _whip(g: Game) -> void:
	var r: int = g.class_build.active_rank(Branch.BRIAR)
	var fusion: Build.Fusion = g.class_build.fusion
	var target: Game.Enemy = _focus(g, reach(g), g.aim)
	var endpoint: Vector2 = target.pos if target != null else g.player + g.aim * reach(g)
	g.class_effects.pulse(Art.BRIAR, g.player, endpoint, 14.0, 0.31)
	if r > 0:
		g._branch_cue(Branch.BRIAR, g.player, endpoint, 14.0)
	if hunt_left > 0.0 and fusion == Fusion.SEEK:
		g.class_effects.cues.fusion(Fusion.SEEK, g.player, endpoint, 21.0)
		g.fire_cooldown *= 0.64
	if target != null:
		var base: float = g.combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
		var extra: float = base * (0.30 if r == 3 else (0.12 if r > 0 else 0.0))
		if fusion == Fusion.PACK and target == quarry:
			g.class_effects.cues.fusion(Fusion.PACK, g.player, endpoint, 48.0, 0.0, companion)
			extra += base * 0.7
		if guarding and fusion == Fusion.OLD_GROWTH:
			g.class_effects.cues.fusion(Fusion.OLD_GROWTH, g.player, endpoint, 52.0)
			target.frost_slow = maxf(target.frost_slow, 0.94)
		var joined: bool = (g._is_elite(target) or target.kind == Game.Foe.HEALER) and companion.distance_to(endpoint) <= target.radius + 53.0
		var nearby: Game.Enemy = g._nearest_class_target(endpoint, 79.0, target)
		g._damage_enemy(g.enemies.find(target), base * (1.85 if joined else 1.0) + extra, g.hero_data.attack, true, extra, g._class_source(Branch.BRIAR))
		if nearby != null and nearby in g.enemies and g.get_viewport().get_visible_rect().has_point(g._project_position(nearby.pos)):
			g.class_effects.pulse(Art.BRIAR, endpoint, nearby.pos, 9.0, 0.23)
			g._damage_enemy(g.enemies.find(nearby), base * 0.65, g.hero_data.attack, false)
	_thicket(g, endpoint)


func _sweep(g: Game) -> void:
	var r: PackedInt32Array = g.class_build.ranks
	var fusion: Build.Fusion = g.class_build.fusion
	var radius: float = reach(g)
	var surge: bool = charged > 0
	var third: bool = swings % 3 == 2
	var circle: bool = third and fusion == Fusion.DUSK
	var strength: float = 1.0
	var base: float = g.combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	if r[Branch.TEMPER] > 0:
		strength += 0.12
	if third and r[Branch.TEMPER] == 3:
		strength += 0.35
	if surge:
		strength += 0.50 if r[Branch.TEMPER] >= 2 else 0.35
		g.fire_cooldown *= 0.51 if fusion == Fusion.BANNER else 0.69
	elif rage == 5 and fusion == Fusion.LION:
		strength += 0.45
	if r[Branch.CADENCE] > 0 and swings > 0:
		g.fire_cooldown *= 0.92
	if r[Branch.CADENCE] >= 2 and rage == 5:
		g.fire_cooldown *= 0.85
	if r[Branch.CADENCE] == 3:
		g.fire_cooldown *= 0.90
	var hits: int = 0
	var contact: Vector2 = g.player + g.aim * radius
	var best: float = INF
	var limit: float = cos(deg_to_rad(g.combat_stats.angle * 0.5))
	for i: int in range(g.enemies.size() - 1, -1, -1):
		if i >= g.enemies.size():
			continue
		var enemy: Game.Enemy = g.enemies[i]
		var offset: Vector2 = enemy.pos - g.player
		if offset.length() > radius + enemy.radius or (not circle and offset.length() > enemy.radius and offset.normalized().dot(g.aim) < limit):
			continue
		var distance: float = offset.length() - offset.normalized().dot(g.aim) * 55.0
		if distance < best:
			contact = enemy.pos
			best = distance
		if guard_left > 0.0 and fusion == Fusion.GATE:
			if hits == 0:
				g.class_effects.cues.fusion(Fusion.GATE, g.player, g.player + g.aim, radius)
			enemy.frost_slow = maxf(enemy.frost_slow, 0.68)
		var hp: float = enemy.hp
		var finisher: float = 1.93 if third and (g._is_elite(enemy) or enemy.kind == Game.Foe.HEALER) else 1.0
		g._damage_enemy(i, base * strength * finisher, g.hero_data.attack, true, base * finisher * (strength - 1.0), g._class_source(Branch.TEMPER) if r[Branch.TEMPER] > 0 else g.hero_data.skill)
		if enemy.hp < hp and enemy.kind not in [Game.Foe.BARREL, Game.Foe.ROOT]:
			hits += 1
	var sign_value: float = -1.0 if g.primary_serial % 2 == 0 else 1.0
	if best < INF:
		g.class_effects.pulse(Art.COURT if not surge else Art.FURY, g.player, contact, radius * sign_value, 0.28 if not surge else 0.23, 0.0, circle)
	if hits == 0 or g.stage == Game.Stage.THRONE_EXIT:
		return
	if fusion == Fusion.NONE:
		if r[Branch.TEMPER] > 0:
			g._branch_cue(Branch.TEMPER, g.player, contact, radius)
		if r[Branch.ARC] > 0:
			g._branch_cue(Branch.ARC, g.player, g.player + g.aim, radius)
		if r[Branch.FURY] > 0 and not surge and rage == 4:
			g._branch_cue(Branch.FURY, g.player, contact, 56.0)
		if r[Branch.CADENCE] > 0 and swings > 0:
			g._branch_cue(Branch.CADENCE, g.player, contact, radius)
	elif circle or (not surge and rage == 5 and fusion == Fusion.LION) or (surge and fusion in [Fusion.BREACH, Fusion.BANNER]):
		g.class_effects.cues.fusion(fusion, g.player, g.player + g.aim, radius)
	if fusion == Fusion.REPLY and guard_left > 0.0:
		g.class_effects.cues.fusion(Fusion.REPLY, g.player, g.player + g.aim * radius, 34.0)
		g.class_effects.arm(g.player, g.player + g.aim * radius, 34.0, base * 0.56, g._class_source(Branch.PARRY), 0.14, 0.0, 0.0, Art.RAM)
	if fusion == Fusion.BEAT and third:
		var point: Vector2 = g.player + g.aim * radius * 0.65
		g.class_effects.cues.fusion(Fusion.BEAT, point, point + g.aim, 64.0)
		g.class_effects.arm(point, point, 64.0, base * 1.4, g._class_source(Branch.CADENCE), 0.12, 0.0, 0.0, Art.GUARD)
	if hits >= 2 and fusion == Fusion.DANCE:
		g.class_effects.cues.fusion(Fusion.DANCE, g.player, g.player + g.aim, radius)
		g.fire_cooldown *= 0.67
	if fusion == Fusion.CHIME:
		if g.dash_cooldown > 0.0:
			g.class_effects.cues.fusion(Fusion.CHIME, g.player, contact, radius)
		g.dash_cooldown = maxf(0.0, g.dash_cooldown - 0.32)
	if surge:
		charged -= 1
	else:
		rage = mini(5, rage + (2 if r[Branch.FURY] >= 2 and rage == 0 else 1))
	swings += 1
	combo_time = 5.0 if r[Branch.FURY] > 0 else 3.0


func _cut(g: Game) -> void:
	var r: PackedInt32Array = g.class_build.ranks
	var fusion: Build.Fusion = g.class_build.fusion
	var after_dash: bool = opening > 0
	var circle: bool = after_dash and fusion == Fusion.MIRAGE
	var radius: float = reach(g)
	var limit: float = cos(deg_to_rad(g.combat_stats.angle * 0.5))
	var target: Game.Enemy
	var score: float = INF
	var victims: Array[Game.Enemy] = []
	for enemy: Game.Enemy in g.enemies:
		var offset: Vector2 = enemy.pos - g.player
		var distance: float = offset.length()
		var alignment: float = offset.normalized().dot(g.aim)
		if distance > radius + enemy.radius or (not circle and distance > enemy.radius and alignment < limit):
			continue
		victims.append(enemy)
		var cost: float = distance - alignment * 38.0 - (32.0 if enemy == marked else 0.0)
		if not g._class_hittable(enemy):
			cost += 300.0
		if cost < score:
			score = cost
			target = enemy
	var first: bool = marked != target
	if first:
		marked = target
		cuts = 0
	var crit: bool = after_dash or cuts >= (1 if r[Branch.PRECISION] == 3 else 2)
	var sign_value: float = -1.0 if g.primary_serial % 2 == 0 else 1.0
	if target == null:
		return
	g.class_effects.pulse(Art.EXPOSE if crit else Art.CUT, g.player, target.pos, radius * sign_value, 0.21, 0.0, circle)
	if crit and r[Branch.PRECISION] > 0:
		g._branch_cue(Branch.PRECISION, g.player, target.pos, 50.0)
	if r[Branch.CROSSCUT] > 0:
		g._branch_cue(Branch.CROSSCUT, g.player, g.player + g.aim, radius)
	if circle or (crit and fusion == Fusion.SHEARS):
		g.class_effects.cues.fusion(fusion, g.player, g.player + g.aim, radius)
	cuts = 0 if crit else cuts + 1
	if after_dash:
		opening -= 1
	var base: float = g.combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	var power: float = base * (g.combat_stats.crit_multiplier if crit else 1.0)
	if first and r[Branch.PRECISION] >= 2:
		power *= 1.25
	if after_dash and fusion == Fusion.MIST:
		g.class_effects.cues.fusion(Fusion.MIST, g.player, target.pos, 55.0)
		power *= 1.45
	var healed: bool = false
	var killed: bool = false
	for enemy: Game.Enemy in victims:
		var index: int = g.enemies.find(enemy)
		if index < 0:
			continue
		var critical: bool = crit and (enemy == target or fusion == Fusion.SHEARS)
		var hit: float = power if enemy == target or critical else base * (1.0 if r[Branch.CROSSCUT] == 3 else 0.53)
		if critical and (g._is_elite(enemy) or enemy.kind == Game.Foe.HEALER):
			hit *= 1.76
		var before: float = enemy.hp
		g._damage_enemy(index, hit, g.hero_data.attack, true, 0.0, "", critical)
		if enemy.hp >= before or enemy.kind in [Game.Foe.BARREL, Game.Foe.ROOT]:
			continue
		if enemy.hp <= 0.0:
			killed = true
			healed = healed or critical or r[Branch.VOW] >= 2
		elif critical and recovery <= 0.0 and enemy.kind in [Game.Foe.QUEEN, Game.Foe.GOLEM, Game.Foe.GUARDIAN]:
			healed = true
			recovery = 1.6 if r[Branch.VOW] == 3 else 3.2
	if healed:
		if r[Branch.VOW] > 0:
			g._branch_cue(Branch.VOW, target.pos, g.player, 43.0)
		g._heal_with_feedback(7.0 if r[Branch.VOW] > 0 else 4.0)
		if fusion == Fusion.OATH:
			g.class_effects.cues.fusion(Fusion.OATH, target.pos, g.player, 50.0)
			opening = 1
			combo_time = 2.0
		if fusion == Fusion.PARDON:
			g.class_effects.cues.fusion(Fusion.PARDON, target.pos, g.player, 47.0)
			g.dash_cooldown = maxf(0.0, g.dash_cooldown - 1.0)
	if killed and fusion == Fusion.RITUAL:
		g.class_effects.cues.fusion(Fusion.RITUAL, g.player, g.player + g.aim, 114.0)
		g.class_effects.arm(g.player, g.player, 114.0, base, g._class_source(Branch.VOW), 0.06, 0.0, 0.0, Art.SHADE)
	if after_dash and echo_ready and g.stage != Game.Stage.THRONE_EXIT:
		echo_ready = false
		echo_direction = g.aim.rotated(0.75 * sign_value)
		echo_origin = g.player + (target.pos - g.player).limit_length(radius) - echo_direction * 43.0
		echo_strike = true
		echo_left = 0.38
		g.class_effects.arm(target.pos, target.pos, 40.0, power * 0.8, g.hero_data.skill, 0.15, 0.0, 0.0, Art.SHADE)
	if r[Branch.VENOM] > 0 and (crit or (healed and fusion == Fusion.TITHE)):
		for i: int in (2 if fusion == Fusion.BRAND else 1):
			if fusion in [Fusion.BRAND, Fusion.CANDLE] or (fusion == Fusion.TITHE and healed):
				g.class_effects.cues.fusion(fusion, target.pos, g.player, 86.0 if fusion == Fusion.CANDLE else 43.0, 0.14 + i * 0.19)
			else:
				g._branch_cue(Branch.VENOM, target.pos, g.player, 43.0, 0.14)
			g.class_effects.arm(target.pos, target.pos, 86.0 if fusion == Fusion.CANDLE else 43.0, base * (1.1 if r[Branch.VENOM] >= 2 else 0.65), g._class_source(Branch.VENOM), 0.20 + i * 0.19, 0.0, 0.68 if r[Branch.VENOM] == 3 else 0.0, Art.SHADE)
