extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Art = Combat.Art
const Bonds = Combat.RootProfile.Bonds
const Step = Bonds.Step
const GUARD: float = 0.62

var shield: float = 0.0
var echoes: int = 0
var next: float = 0.0
var source: Vector2


func clear() -> void:
	shield = 0.0
	echoes = 0


func leave(game: Combat) -> void:
	var kit: Combat.RootRun = game.root_run
	if kit.step != Step.POPPY:
		return
	var radius: float = 116.0 if kit.lesson >= 2 else 88.0
	var bud: Combat.ClassEffects.Field = game.class_effects.arm(game.player, game.player, radius, game.combat_stats.damage * 1.65, Bonds.MOVES[kit.step], 0.48, 0.0, 0.0, Art.POPPY)
	bud.gather = kit.lesson >= 2


func land(game: Combat) -> void:
	var kit: Combat.RootRun = game.root_run
	match kit.step:
		Step.POPPY:
			if kit.lesson == 3:
				game.class_effects.arm(game.player, game.player, 100.0, game.combat_stats.damage * 1.25, Bonds.MOVES[kit.step], 0.68, 0.0, 0.0, Art.POPPY)
		Step.FAN:
			shield = GUARD
			game.class_effects.pulse(Art.FAN, game.player, game.player + game.dash_direction, 49.0, GUARD)
		Step.BELLS:
			source = game.player
			echoes = kit.lesson - 1
			next = 1.0
			_ring(game, 129.0)


func advance(game: Combat, dt: float) -> void:
	shield = maxf(0.0, shield - dt)
	if echoes == 0:
		return
	next -= dt
	if next > 0.0:
		return
	echoes -= 1
	next += 1.0
	if echoes == 0 and game.root_run.lesson == 3:
		game.class_effects.arm(source, source, 189.0, game.combat_stats.damage * 1.55, Bonds.MOVES[Step.BELLS], 0.0, 0.0, 0.0, Art.BELLS)
	else:
		_ring(game, 171.0)


func _ring(game: Combat, radius: float) -> void:
	game.class_effects.pulse(Art.BELLS, source, source, radius, 0.69)
	for enemy: Combat.Enemy in game.enemies:
		if enemy.kind != Combat.Foe.QUEEN and game._class_hittable(enemy) and source.distance_to(enemy.pos) <= radius + enemy.radius:
			enemy.frost_slow = maxf(enemy.frost_slow, 2.0)


func parry(game: Combat) -> bool:
	if shield <= 0.0 or not game._can_take_damage():
		return false
	shield = 0.0
	game.invulnerable = 0.65
	var kit: Combat.RootRun = game.root_run
	game.class_effects.pulse(Art.AMBER, game.player, game.player, 52.0, 0.36)
	if kit.lesson >= 2:
		game.class_effects.arm(game.player, game.player, 137.0, game.combat_stats.damage * 1.2, Bonds.MOVES[Step.FAN], 0.0, 68.0, 0.0, Art.FAN)
	if kit.lesson == 3:
		game.dash_cooldown *= 0.5
	return true
