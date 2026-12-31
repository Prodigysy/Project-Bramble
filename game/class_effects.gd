extends RefCounted

const SkillCues = preload("res://game/skill_cues.gd")
const HIT_FLASH: float = 0.24
const MAX_FIELDS: int = 56
const MAX_ANCHORS: int = 4
const MAX_PULSES: int = 88
enum Art {
	DEFAULT, FEATHER, AMBER, SHADE, REBOUND, PINS, HOOK, VORTEX, RAM, RIFT, GUARD,
	POD, STRIP, RETORT, VENOM, SLUDGE, VOLLEY, GLASS, SPORES, LEECH, BOLT, THORN,
	ROOTS, GALE, BREAK, ICE, RUSH, BOIL, SEAL,
	BRIAR, CLAW, COURT, FURY, CUT, EXPOSE, HUNT, ADVANCE, SLIP, POPPY, FAN, BELLS,
}
enum Seed { PIN, CRACK, STONE, FAULT, CONCENTRATE, FUSE }


class Pulse:
	var art: Art
	var start: Vector2
	var end: Vector2
	var size: float
	var life: float
	var age: float
	var seed: int
	var full_sweep: bool = false

	func _init(style: Art, origin: Vector2, finish: Vector2, radius: float, duration: float, wait: float, serial: int) -> void:
		art = style
		start = origin
		end = finish
		size = radius
		life = duration
		age = -wait
		seed = serial



class Anchor:
	var point: Vector2
	var end: Vector2
	var remaining: float
	var strength: float
	var seed: Seed
	var lifetime: float
	var target_id: int = 0

	func _init(origin: Vector2, finish: Vector2, duration: float, scale: float, type: Seed) -> void:
		point = origin
		end = finish
		remaining = duration
		strength = scale
		lifetime = duration
		seed = type


class Field:
	var start: Vector2
	var end: Vector2
	var radius: float
	var inner_radius: float = 0.0
	var damage: float
	var source: String
	var delay: float
	var push: float
	var slow: float
	var residue: bool = false
	var flash: float = -1.0
	var art: Art
	var initial_delay: float
	var once: bool = false
	var struck: Dictionary[int, bool] = {}
	var gather: bool = false
	var primed: bool = false

	func _init(origin: Vector2, finish: Vector2, width: float, power: float, skill: String, wait: float, force: float, slow_time: float) -> void:
		start = origin
		end = finish
		radius = width
		damage = power
		source = skill
		delay = wait
		initial_delay = wait
		push = force
		slow = slow_time

	func matches_splash(other: Field) -> bool:
		return art == other.art and source == other.source and damage == other.damage and radius == other.radius and slow == other.slow \
			and start == end and other.start == other.end and inner_radius == 0.0 and other.inner_radius == 0.0 \
			and push == 0.0 and other.push == 0.0 and not (once or other.once or gather or other.gather or residue or other.residue)

	func splash_damage(now: float, last: float, hits: int = 1) -> float:
		var full: int = 1 if now - last >= 0.21 else 0
		var repeat_factor: float = 0.24 if art == Art.SLUDGE else 0.38
		return damage * (full + (hits - full) * repeat_factor)


var pulses: Array[Pulse] = []
var serial: int = 0
var time: float = 0.0
var leech_left: float = 0.0
var sundering_left: float = 0.0
var shadow_shots: int = 0
var shadow_next: float = 0.0
var shadow_aim: Vector2 = Vector2.RIGHT
var shadow_cast: int = 0
var swings: int = 0
var vortex_left: float = 0.0
var vortex_center: Vector2
var cues: SkillCues = SkillCues.new()
var anchors: Array[Anchor] = []
var fields: Array[Field] = []
var charge: float = 0.0
var reserve_left: float = 0.0
var stored_residue: float = 0.0
var reaper_left: float = 0.0
var orbit_center: Vector2
var dash_origin: Vector2
var dash_charged: bool = false
var dash_tracked: bool = false
var shadow_ready: bool = false
var shadow_left: float = 0.0
var shots_land: int = 0


func pulse(art: Art, origin: Vector2, finish: Vector2, size: float, duration: float = 0.42, delay: float = 0.0, full_sweep: bool = false) -> void:
	if art in [Art.THORN, Art.VORTEX]:
		for recent: Pulse in pulses:
			if recent.art == art and recent.age < 0.065 and recent.end.distance_squared_to(finish) < 18.0 * 18.0:
				return
	if pulses.size() >= MAX_PULSES:
		pulses.pop_front()
	serial += 1
	var effect: Pulse = Pulse.new(art, origin, finish, size, duration, delay, serial)
	effect.full_sweep = full_sweep
	pulses.append(effect)


func place(origin: Vector2, finish: Vector2, duration: float, strength: float = 1.0, seed: Seed = Seed.PIN) -> void:
	if anchors.size() >= MAX_ANCHORS:
		anchors.pop_front()
	anchors.append(Anchor.new(origin, finish, duration, strength, seed))


func arm(origin: Vector2, finish: Vector2, radius: float, damage: float, source: String, delay: float = 0.0, push: float = 0.0, slow: float = 0.0, art: Art = Art.DEFAULT) -> Field:
	var field: Field = Field.new(origin, finish, radius, damage, source, delay, push, slow)
	field.art = art
	if fields.size() >= MAX_FIELDS:
		var oldest: int = 0
		for i: int in fields.size():
			if fields[i].flash >= 0.0:
				oldest = i
				break
		fields.remove_at(oldest)
	fields.append(field)
	return field


func advance(delta: float) -> Array[Field]:
	cues.advance(delta)
	var triggered: Array[Field] = []
	time += delta
	reserve_left = maxf(0.0, reserve_left - delta)
	leech_left = maxf(0.0, leech_left - delta)
	sundering_left = maxf(0.0, sundering_left - delta)
	shadow_next = maxf(0.0, shadow_next - delta)
	for i: int in range(pulses.size() - 1, -1, -1):
		var fx: Pulse = pulses[i]
		fx.age += delta
		if fx.age >= fx.life:
			pulses.remove_at(i)
	reaper_left = maxf(0.0, reaper_left - delta)
	shadow_left = maxf(0.0, shadow_left - delta)
	if shadow_left <= 0.0:
		shadow_ready = false
	for index: int in range(anchors.size() - 1, -1, -1):
		anchors[index].remaining -= delta
		if anchors[index].remaining <= 0.0:
			anchors.remove_at(index)
	for field: Field in fields:
		if field.flash >= 0.0:
			field.flash = maxf(0.0, field.flash - delta)
		else:
			field.delay -= delta
			if field.delay <= 0.0:
				field.flash = HIT_FLASH
				triggered.append(field)
	for index: int in range(fields.size() - 1, -1, -1):
		if fields[index].flash == 0.0:
			fields.remove_at(index)
	return triggered
