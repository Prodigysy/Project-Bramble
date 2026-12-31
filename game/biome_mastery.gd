extends RefCounted

const Game = preload("res://game/bramble.gd")
const Journey = preload("res://game/biome_journey.gd")
const Art = Game.Art
const Path = Journey.Path

var route: Journey
var marks: Dictionary[Game.Enemy, int] = {}
var rupture_left: float = 0.0
var unharmed: float = 0.0
var guarded: bool = false


func _init(voyage: Journey) -> void:
	route = voyage


func advance(game: Game, delta: float) -> void:
	rupture_left = maxf(0.0, rupture_left - delta)
	var grade: int = route.grade(Path.ARMOR)
	if grade == 0 or guarded:
		return
	unharmed += delta
	if unharmed >= Journey.SHIELD_TIME[grade]:
		guarded = true
		game.class_effects.pulse(Art.AMBER, game.player, game.player, 48.0, 0.63)


func hurt(game: Game) -> void:
	unharmed = 0.0
	if guarded:
		guarded = false
		game.class_effects.pulse(Art.GUARD, game.player, game.player + game.aim * 44.0, 69.0, 0.41)


func impact(game: Game, enemy: Game.Enemy) -> void:
	var grade: int = route.grade(Path.POWER)
	if grade == 0:
		return
	var hits: int = marks.get(enemy, 0) + 1
	if enemy.hp <= 0.0:
		marks.erase(enemy)
	if rupture_left > 0.0:
		return
	if hits < 3:
		if enemy.hp > 0.0:
			marks[enemy] = hits
		return
	marks.erase(enemy)
	rupture_left = Journey.RUPTURE_INTERVAL
	game.class_effects.pulse(Art.BREAK, enemy.pos, enemy.pos, 104.0, 0.48)
	game.class_effects.arm(enemy.pos, enemy.pos, 104.0, Journey.RUPTURE_DAMAGE[grade], Journey.TRAITS[Path.POWER], 0.10, 0.0, 0.0, Art.RIFT)


func land(game: Game) -> void:
	var grade: int = route.grade(Path.TEMPO)
	if grade == 0:
		return
	var origin: Vector2 = game.class_effects.dash_origin
	game.class_effects.pulse(Art.GALE, origin, game.player, 44.0, 0.48)
	game.class_effects.arm(origin, game.player, 44.0, Journey.TRAIL_DAMAGE[grade], Journey.TRAITS[Path.TEMPO], 0.17, 0.0, 0.8, Art.RAM)
