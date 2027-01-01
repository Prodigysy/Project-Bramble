extends MultiMeshInstance3D

const ImpactPivot = preload("res://game/impact_pivot.gd")
const Combat = preload("res://game/bramble.gd")
const Numbers = preload("res://game/combat_numbers.gd")
const Foe = Combat.Foe
const CAPACITY: int = 224
const DEATH_SLOTS: int = 72
const DETAIL_SLOTS: int = CAPACITY - DEATH_SLOTS
const ASH_TIME: float = 0.35
const GOLD: Color = Color("#f5c242")
const IVORY: Color = Color("#ffe4bb")
const COPPER: Color = Color("#cf7845")
const BLOOD: Color = Color("#87232a")
const WARD: Color = Color("#b4b8ff")
const SOOT: Color = Color("#43303a")
const CHEST: Dictionary[int, float] = {
	Foe.CRAWLER: 0.32, Foe.SHOOTER: 0.69, Foe.GOLEM: 1.53, Foe.QUEEN: 1.36,
	Foe.GUARDIAN: 0.76, Foe.BARREL: 0.40, Foe.ROOT: 0.43, Foe.ROGACH: 0.67, Foe.HEALER: 0.85,
}

enum Form { FLASH, DROP, ASH, SPARK, SMOKE, STAIN, SHIELD, WOUND }

var reactions: Array[ImpactPivot] = []
var numbers: Numbers = Numbers.new()
var ink: ShaderMaterial = ShaderMaterial.new()
var clock: float = 0.0
var expires: float = 0.0
var cursor: int = 0
var death_cursor: int = 0
var deaths_this_step: int = 0
var noise: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	ink.shader = preload("res://game/combat_contact.gdshader")
	ink.render_priority = 4
	var quad: QuadMesh = QuadMesh.new()
	quad.material = ink
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.5


func clear() -> void:
	numbers.clear()
	for pivot: ImpactPivot in reactions:
		if is_instance_valid(pivot):
			pivot.clear()
	reactions.clear()
	clock = maxf(clock, expires + 0.01)
	deaths_this_step = 0
	_reset_slots()
	ink.set_shader_parameter(&"combat_time", clock)


func _reset_slots() -> void:
	multimesh.visible_instance_count = 0
	cursor = 0
	death_cursor = 0


func advance(delta: float) -> void:
	numbers.advance(delta)
	for i: int in range(reactions.size() - 1, -1, -1):
		var pivot: ImpactPivot = reactions[i]
		if not is_instance_valid(pivot):
			reactions.remove_at(i)
			continue
		pivot.advance(delta)
		if pivot.duration <= 0.0:
			reactions.remove_at(i)
	deaths_this_step = 0
	if multimesh.visible_instance_count == 0:
		return
	clock += delta
	if clock >= expires:
		_reset_slots()
	ink.set_shader_parameter(&"combat_time", clock)


func react(pivot: ImpactPivot, enemy: Combat.Enemy, direction: Vector2, amount: float, critical: bool, guarded: bool) -> void:
	if pivot == null:
		return
	var finish: bool = enemy.hp <= 0.0
	var mass: float = clampf(19.0 / maxf(enemy.radius, 1.0), 0.27, 1.14)
	var power: float = 0.52 + minf(0.61, 2.8 * amount / maxf(1.0, enemy.max_hp))
	var heavy: bool = critical or amount >= 0.32 * enemy.max_hp
	if critical:
		power += 0.45
	if guarded:
		power *= 0.42
	pivot.kick(direction, power * mass, heavy, finish)
	if pivot not in reactions:
		reactions.append(pivot)


func _emit(form: Form, point: Vector3, angle: float, height: float, size: float, travel: float, tint: Color, life: float) -> void:
	var slot: int = cursor
	if form == Form.SMOKE:
		slot = DETAIL_SLOTS + death_cursor
		death_cursor = (death_cursor + 1) % DEATH_SLOTS
	else:
		cursor = (cursor + 1) % DETAIL_SLOTS
	var axes: Basis = Basis(Vector3.UP, -angle).scaled_local(Vector3(size, height, travel))
	multimesh.set_instance_transform(slot, Transform3D(axes, point))
	multimesh.set_instance_color(slot, tint)
	# Compatibility packs each channel as FP16. Keep sub-frame precision over long runs.
	var epoch: float = floorf(clock / 4.0) * 4.0
	multimesh.set_instance_custom_data(slot, Color(float(form), epoch, life, clock - epoch))
	expires = maxf(expires, clock + life)
	if slot >= multimesh.visible_instance_count:
		multimesh.visible_instance_count = slot + 1


func hit(enemy: Combat.Enemy, point: Vector3, direction: Vector2, amount: float, critical: bool, direct: bool, guarded: bool, elapsed: float) -> void:
	var prop: bool = enemy.kind == Foe.BARREL or enemy.kind == Foe.ROOT
	var dead: bool = enemy.hp <= 0.0
	var flesh: bool = not prop and enemy.kind not in [Foe.GOLEM, Foe.GUARDIAN]
	var height: float = CHEST[enemy.kind]
	var angle: float = direction.angle()
	var scale_factor: float = clampf(enemy.radius / 21.0, 0.76, 1.62)
	var opacity: float = 0.5 if elapsed >= 480.0 else 0.65
	if not prop:
		var rank: Numbers.Rank = Numbers.Rank.DIRECT if direct or dead else Numbers.Rank.TICK
		if critical:
			rank = Numbers.Rank.CRITICAL
		numbers.add(enemy.get_instance_id(), point + Vector3.UP * (height * 1.53 + 0.26), amount, rank)
	if dead:
		deaths_this_step += 1
		var life: float = 0.76 if enemy.kind == Foe.QUEEN else ASH_TIME
		var ash: Color = Color("#805392") if enemy.kind == Foe.QUEEN else SOOT
		_emit(Form.SMOKE, point, angle, height, scale_factor * 1.64, 0.21, Color(ash, opacity), life)
		if deaths_this_step > 8 and enemy.kind != Foe.QUEEN:
			return
	var tint: Color = GOLD if critical else (WARD if guarded else IVORY)
	var flash: float = 1.18 if critical else (0.64 if direct or dead else 0.32)
	var front: float = maxf(0.36, scale_factor * scale_factor * 0.49)
	if guarded and not critical and not dead:
		_emit(Form.SHIELD, point, angle, height, 0.94 * scale_factor, front, Color(tint, opacity), 0.17)
	else:
		_emit(Form.FLASH, point, angle, height, flash * sqrt(scale_factor), front, Color(tint, opacity), 0.18 if critical else 0.105)
	if guarded or not flesh or critical:
		_sparks(point, angle, height, tint if critical or guarded else COPPER, 5 if critical else 3, opacity)
	if flesh and (dead or (not guarded and (direct or critical))):
		_bleed(point, angle, height, scale_factor, dead or critical, opacity)
	if dead:
		_break_apart(point, angle, height, scale_factor, enemy.kind, opacity)


func _sparks(point: Vector3, angle: float, height: float, tint: Color, count: int, opacity: float) -> void:
	for i: int in count:
		var ray: float = angle + (float(i) / count - 0.5) * 4.7 + noise.randf_range(-0.25, 0.25)
		_emit(Form.SPARK, point, ray, height, noise.randf_range(0.13, 0.27), noise.randf_range(0.34, 0.76), Color(tint, opacity), noise.randf_range(0.14, 0.24))


func _bleed(point: Vector3, angle: float, height: float, size: float, heavy: bool, opacity: float) -> void:
	var reach: float = size * (1.24 if heavy else 0.90)
	for i: int in (7 if heavy else 4):
		var ray: float = angle + noise.randf_range(-0.90, 0.90)
		var drop: float = noise.randf_range(0.092, 0.21) * (1.15 if heavy else 1.0)
		var tint: Color = BLOOD.lerp(Color("#c94232"), noise.randf() * 0.80)
		_emit(Form.DROP, point, ray, height, drop, reach * noise.randf_range(0.58, 1.08), Color(tint, opacity), noise.randf_range(0.21, 0.34))
	if heavy:
		_emit(Form.STAIN, point, angle, height, 1.20 * size, reach * 0.34, Color(BLOOD, opacity), ASH_TIME)


func _break_apart(point: Vector3, angle: float, height: float, size: float, kind: Combat.Foe, opacity: float) -> void:
	var queen: bool = kind == Foe.QUEEN
	var life: float = 0.76 if queen else ASH_TIME
	var accent: Color = Color("#ccb2ed") if queen or kind == Foe.HEALER else COPPER
	if kind == Foe.GUARDIAN or kind == Foe.ROOT:
		accent = Color("#acb469")
	elif kind == Foe.GOLEM:
		accent = Color("#bfa893")
	var count: int = 24 if queen else (13 if size > 1.0 else 9)
	for i: int in count:
		var ray: float = angle + i * 2.39996 + noise.randf_range(-0.22, 0.22)
		var tint: Color = accent if i % 3 == 0 else SOOT.lerp(accent, noise.randf() * 0.47)
		var chip: float = size * noise.randf_range(0.13, 0.31)
		_emit(Form.ASH, point, ray, height, chip, size * noise.randf_range(0.32, 0.88), Color(tint, opacity), life * noise.randf_range(0.71, 1.0))


func hurt(point: Vector3, amount: float) -> void:
	numbers.add(0, point + Vector3.UP * 1.58, amount, Numbers.Rank.PLAYER)
	_emit(Form.WOUND, point, 0.0, 0.78, 1.38, 0.61, Color("#ff774c"), 0.22)
	_sparks(point, noise.randf() * TAU, 0.76, Color("#f07048"), 6, 1.0)
