extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Heroes = preload("res://game/heroes.gd")
const Skills = preload("res://game/run_skills.gd")
const Build = preload("res://game/class_build.gd")
const FX = preload("res://game/class_effects.gd")
const Palette = preload("res://game/skill_stage.gd")
const Art = FX.Art
const PAPER: Color = Color("#dfd5c1")
const INK: Color = Color("#19151a")

var canvas: Node2D
var projection: Transform2D
var ground: Palette
var up: Vector2
var zoom: float
var time: float
var casting_hand: Vector2 = Vector2.INF


func paint(surface: Node2D, game: Combat, floor_transform: Transform2D, vertical: Vector2, stage: Palette) -> void:
	canvas = surface
	ground = stage
	projection = floor_transform
	up = vertical
	zoom = clampf(projection.x.length(), 0.68, 2.2)
	time = game.class_effects.time
	if game.dash_time > 0.0:
		_wake(game)
	if game.amber_target != null and game.amber_hits > 0:
		_amber(game)
	if game.class_effects.charge > 0.0:
		_guard(game)
	for event: FX.Pulse in game.class_effects.pulses:
		if event.age >= 0.0:
			_pulse(event)
	for field: FX.Field in game.class_effects.fields:
		if field.start != field.end and field.flash > 0.0:
			_discharge(field)
	for shot: Combat.Shot in game.shots:
		if not shot.hostile:
			_projectile(shot)
	if game.combat_stats.sword_radius > 0.0:
		for i: int in 2:
			var origin: Vector2 = game._sword_origin()
			var radius: float = game._sword_radius()
			var current: float = game._sword_direction(i).angle()
			_arc(origin, radius + 14.0, current - 1.16, current, 0.43, Palette.COLORS[Art.RAM], 2.25, 0.76)
			_arc(origin, radius - 7.0, current - 0.73, current, 0.39, PAPER, 1.2, 0.68)
	if game.run_skills.ranks[Skills.Kind.MIRROR] > 0 and game.run_skills.mirror_left <= 0.0:
		var mid: float = game.aim.angle()
		for i: int in [-1, 1]:
			var facing: float = mid + i * (0.95 + sin(time * 2.1) * 0.061)
			var point: Vector2 = _at(game.player + Vector2.from_angle(facing) * 28.0, 0.61)
			_jewel(point, 3.9 * zoom, Palette.COLORS[Art.GLASS], 0.78, -0.22 * i)


func _at(point: Vector2, height: float = 0.0) -> Vector2:
	if ground.route != null:
		height += ground.surface_point(point).y
	return projection * point + up * height


func _silk(line: PackedVector2Array, tint: Color, width: float, opacity: float, spear: bool = false) -> void:
	if line.size() < 2 or opacity < 0.015:
		return
	var edge: PackedColorArray = []
	var core: PackedColorArray = []
	for i: int in line.size():
		var u: float = float(i) / (line.size() - 1)
		var gain: float = opacity * (u * u if spear else pow(maxf(0.0, sin(PI * u)), 0.64))
		edge.append(Color(INK.lerp(tint, 0.08), gain * 0.56))
		core.append(Color(tint.lerp(PAPER, 0.18 + 0.20 * gain), gain))
	canvas.draw_polyline_colors(line, edge, maxf(1.0, zoom * width * 2.45), true)
	canvas.draw_polyline_colors(line, core, maxf(1.0, zoom * width), true)


func _arc(origin: Vector2, radius: float, start: float, finish: float, height: float, tint: Color, width: float, opacity: float) -> void:
	var line: PackedVector2Array = []
	for i: int in 19:
		var t: float = i / 18.0
		var point: Vector2 = origin + Vector2.from_angle(lerpf(start, finish, t)) * radius
		line.append(_at(point, height))
	_silk(line, tint, width, opacity)


func _jewel(center: Vector2, size: float, tint: Color, alpha: float, angle: float = 0.0) -> void:
	var dir: Vector2 = Vector2.from_angle(angle) * size
	var normal: Vector2 = dir.orthogonal()
	var points: PackedVector2Array = [center - normal, center - 0.56 * dir, center + normal, center + 0.56 * dir]
	canvas.draw_colored_polygon(points, Color(INK, 0.81 * alpha))
	points.append(points[0])
	canvas.draw_polyline(points, Color(tint, alpha), 1.15 * zoom, true)
	canvas.draw_line(center - normal * 0.53, center + normal * 0.53, Color(PAPER, alpha), 1.40 * zoom, true)


func _amber(game: Combat) -> void:
	var target: Combat.Enemy = game.amber_target
	var needed: int = 3 if game.class_build.active_rank(Build.Branch.AMBER) == 1 else 2
	var ready: bool = game.amber_hits >= needed
	var gold: Color = Palette.COLORS[Art.AMBER]
	var spark: float = (0.87 + 0.13 * sin(time * 9.0)) if ready else 0.72
	var center: Vector2 = _at(target.pos, 1.03) + Vector2.UP * (9.0 + minf(target.radius, 36.0) * 0.40) * zoom
	for i: int in needed:
		var angle: float = i * 0.56 - 0.28 * (needed - 1)
		var point: Vector2 = center + Vector2.DOWN.rotated(angle) * 14.0 * zoom - Vector2.DOWN * 12.0 * zoom
		_jewel(point, 5.3 * zoom * (1.13 if ready else 0.87), gold if i < game.amber_hits else INK, spark if i < game.amber_hits else 0.48, angle)
	if ready:
		for side: int in [-1, 1]:
			var wing: PackedVector2Array = []
			for j: int in 9:
				var u: float = j / 8.0
				wing.append(center + Vector2(side * (4.0 + u * 13.0), -1.0 - 4.0 * sin(u * PI) - 5.0 * u) * zoom)
			_silk(wing, gold, 1.42, spark)


func _guard(game: Combat) -> void:
	var q: float = game.class_effects.charge / game._stance_threshold()
	var angle: float = game.aim.angle()
	var color: Color = Palette.COLORS[Art.GUARD]
	var size: float = 36.0 + 2.9 * sin(time * 5.0)
	_arc(game.player, size, angle - q * 1.06, angle + q * 1.06, 0.39, color, 2.0, q * 0.91)
	if q >= 0.98:
		_arc(game.player, size + 4.1, angle - 0.80, angle + 0.80, 0.40, PAPER, 1.06, 0.56)
		_jewel(_at(game.player + game.aim * size, 0.43), 6.7 * zoom, color, 0.98)


func _wake(game: Combat) -> void:
	var head: Vector2 = game.player
	var start: Vector2 = game.class_effects.dash_origin
	var offset: Vector2 = head - start
	if offset.length_squared() < 9.0:
		return
	var dir: Vector2 = offset.normalized()
	var broad: bool = game.hero == Heroes.Kind.GARRUK
	var tone: Color = Palette.COLORS[Art.RAM] if broad else (Palette.COLORS[Art.SHADE] if game.hero == Heroes.Kind.VESPER else Palette.COLORS[Art.STRIP])
	if game.hero >= Heroes.Kind.LON:
		return
	var length: float = minf(128.0, offset.length())
	var strength: float = smoothstep(0.0, 0.08, game.dash_time)
	for side: int in [-1, 1]:
		for branch: int in 2:
			var line: PackedVector2Array = []
			for i: int in 11:
				var u: float = i / 10.0
				var distance: float = (1.0 - u) * length * (1.0 - 0.29 * branch)
				var wave: float = sin(u * 5.3 + time * 10.0 + side) * (1.9 if broad else 5.4)
				var gap: float = (20.0 if broad else 14.0) * (0.23 + u) + wave
				var point: Vector2 = head - dir * distance + dir.orthogonal() * side * gap
				line.append(_at(point, 0.11 + 0.52 * branch + 0.22 * sin(PI * u)))
			_silk(line, tone, 2.0 if broad else 1.46, 0.81 * strength)
	if broad:
		_arc(head, 29.0, dir.angle() - 1.45, dir.angle() + 1.45, 0.52, tone, 3.0, 0.91 * strength)


func _briar(start: Vector2, end: Vector2, age: float, seed_value: int, tint: Color, strength: float) -> void:
	var forward: Vector2 = start.direction_to(end)
	var length: float = start.distance_to(end)
	if length < 4.0 or strength < 0.025:
		return
	var origin: Vector2 = start + forward * minf(22.0, length * 0.21)
	var axis: Vector2 = forward.orthogonal()
	var bend: float = minf(21.0, length * 0.105)
	var count: int = clampi(ceili(length / 8.0), 11, 42)
	var path: PackedVector2Array = []
	var phase: float = seed_value * 2.4 - age * 3.8
	var retreat: float = smoothstep(0.38, 1.0, age)
	var offset: Vector2 = casting_hand - _at(origin, 1.09) if casting_hand.is_finite() else Vector2.ZERO
	for i: int in count + 1:
		var t: float = float(i) / count
		var u: float = lerpf(0.0, 1.0 - 0.52 * retreat, t)
		var wave: float = sin(PI * u)
		var twist: float = sin(5.1 * u + phase) + sin(u * 13.0 + phase * 0.7) * 0.32
		var position: Vector2 = origin.lerp(end, u) + axis * (bend * wave * twist)
		var height: float = lerpf(1.09, 0.36, u) + wave * (0.25 - age * 0.34 + 0.17 * cos(phase + u * 7.3))
		var point: Vector2 = _at(position, height) + offset * (1.0 - u) * (1.0 - u)
		path.append(point)
		if i >= 2 and i < count and i % 3 == 2:
			var side: float = 1.0 if i % 2 == 0 else -1.0
			var dir: Vector2 = path[i - 1].direction_to(point)
			var span: float = (6.2 + wave * 6.7) * zoom * (1.0 - retreat)
			if span < 1.0 or dir.is_zero_approx():
				continue
			var elbow: Vector2 = point + dir.orthogonal() * side * span * 0.66
			var tip: Vector2 = elbow + dir.rotated(side * 0.23) * span
			var thorn: PackedVector2Array = [point - dir * span * 0.46, elbow, tip, point + dir * span * 0.16]
			canvas.draw_colored_polygon(thorn, Color(tint.darkened(0.34), strength * 0.9))
			canvas.draw_line(elbow, tip, Color(PAPER, strength * 0.76), zoom * 0.9, true)
	_silk(path, Color("#62523a"), 4.6, strength)
	_silk(path, tint, 1.85, strength)


func _stroke(edge: PackedVector2Array, base: PackedVector2Array, tone: Color, strength: float, thickness: float) -> void:
	if strength < 0.025:
		return
	var contour: PackedVector2Array = edge.duplicate()
	var colors: PackedColorArray = []
	var shadow: Color = INK.lerp(tone, 0.28)
	for i: int in edge.size():
		var u: float = float(i) / (edge.size() - 1)
		var sheen: float = smoothstep(0.0, 0.37, u) * (1.0 - smoothstep(0.78, 1.0, u))
		colors.append(Color(tone.lerp(PAPER, 0.22 * u), strength * sheen * 0.64))
	for i: int in range(base.size() - 1, -1, -1):
		contour.append(base[i])
		colors.append(Color(shadow, 0.02))
	if Geometry2D.triangulate_polygon(contour).size() > 0:
		canvas.draw_polygon(contour, colors)
	_silk(edge, tone, thickness, strength)


func _crescent(start: Vector2, axis: Vector2, hand: float, reach: float, age: float, tone: Color, strength: float, full: bool, charged: bool) -> void:
	if reach < 5.0 or strength < 0.025:
		return
	var drive: float = 1.0 - pow(1.0 - age, 2.45)
	var span: float = (2.12 if full else 1.54) * (0.87 + drive * 0.19)
	var angle: float = axis.angle() - hand * (drive * 3.92 if full else 0.26 + 0.99 * drive)
	var glow: float = (1.0 if charged else 0.82) * strength
	var size: float = reach * (0.82 + 0.195 * drive)
	var width: float = minf(size * 0.24, 21.0 if charged else 13.0) * (1.0 - age * 0.68)
	var edge: PackedVector2Array = []
	var base: PackedVector2Array = []
	var glint: PackedVector2Array = []
	for i: int in 24:
		var u: float = i / 23.0
		var theta: float = angle + hand * (1.0 - u) * span
		var normal: Vector2 = Vector2.from_angle(theta)
		var bend: float = sin(PI * u)
		var sweep: float = size * (0.82 + 0.14 * u + 0.092 * bend)
		var thickness: float = width * (0.013 + bend * (0.54 + 0.92 * u))
		var y: float = 0.61 + 0.34 * (1.0 - u) - drive * 0.25
		edge.append(_at(start + normal * sweep, y))
		base.append(_at(start + normal * (sweep - thickness), y))
		if i >= 5 and i <= 20:
			glint.append(_at(start + normal * (sweep - thickness * 0.57), y))
	_stroke(edge, base, tone, glow, 1.85 if charged else 1.2)
	_silk(glint, tone.lerp(PAPER, 0.27), 0.67, glow * 0.46)
	if not full and not charged:
		return
	for i: int in 5:
		var start_angle: float = angle + hand * (0.37 + 0.31 * i + drive * 0.93)
		var radius: float = size * (0.95 + 0.11 * sin(i * 5.68) + drive * 0.16)
		var point: Vector2 = start + Vector2.from_angle(start_angle) * radius
		var end: Vector2 = start + Vector2.from_angle(start_angle - hand * (0.067 + 0.031 * i)) * (radius + 2.0)
		var height: float = 0.34 + 0.27 * sin(age * PI + i)
		canvas.draw_line(_at(point, height), _at(end, height + 0.05), Color(tone.lerp(PAPER, 0.39), glow * 0.89), 1.15 * zoom, true)


func _incision(at: Vector2, orientation: float, age: float, crit: bool, tone: Color) -> void:
	if age >= 1.0:
		return
	var axis: Vector2 = Vector2(0.68, orientation * 0.74)
	var across: Vector2 = axis.orthogonal()
	var span: float = (37.0 if crit else 26.0) * zoom
	var cut: PackedVector2Array = []
	var inner: PackedVector2Array = []
	for i: int in 13:
		var t: float = i / 12.0
		var direction: float = lerpf(-1.0 + age, 0.47 + 0.86 * smoothstep(0.0, 0.52, age), t)
		var point: Vector2 = at + (axis * direction + across * (0.21 * direction * direction)) * span
		cut.append(point)
		inner.append(point + across * (0.01 + sin(t * PI) * (0.20 if crit else 0.13) * span))
	_stroke(cut, inner, tone, 1.0 - smoothstep(0.16, 1.0, age), 1.47)


func _pulse(event: FX.Pulse) -> void:
	var age: float = event.age / event.life
	var fade: float = 1.0 - smoothstep(0.14, 1.0, age)
	var start: Vector2 = event.start
	var end: Vector2 = event.end
	var tone: Color = Palette.COLORS[event.art]
	match event.art:
		Art.BRIAR:
			_briar(start, end, age, event.seed, tone, fade)
		Art.CLAW:
			var dir: Vector2 = start.direction_to(end)
			for i: int in [-1, 0, 1]:
				var tip: Vector2 = end + dir.orthogonal() * i * 6.5 + dir * 4.0
				_silk([_at(tip - dir * 19.0, 0.65), _at(tip, 0.48), _at(tip + dir * 6.0, 0.17)], tone, 1.6, fade)
		Art.COURT, Art.FURY, Art.CUT, Art.EXPOSE:
			var fast: bool = event.art in [Art.CUT, Art.EXPOSE]
			var full: bool = event.full_sweep
			var hand: float = signf(event.size)
			var reach: float = absf(event.size)
			var axis: Vector2 = start.direction_to(end)
			if full:
				for side: int in 2:
					_crescent(start, axis.rotated(PI * side), hand, reach, age, tone, fade, true, event.art == Art.FURY)
			if fast:
				var at: Vector2 = _at(end, 0.48)
				var critical: bool = event.art == Art.EXPOSE
				_incision(at, hand, age, critical, tone)
				if critical and age >= 0.12:
					_incision(at, -hand, (age - 0.12) / 0.88, true, tone)
			elif not full:
				_crescent(start, axis, hand, minf(reach, start.distance_to(end)), age, tone, fade, false, event.art == Art.FURY)
		Art.BOLT:
			_lightning(_at(start, 0.53), _at(end, 0.55), age, event.seed, tone)
		Art.HOOK:
			if start.distance_squared_to(end) < 16.0:
				return
			var offset: Vector2 = (end - start).orthogonal() * 0.22
			var cut: PackedVector2Array = []
			for i: int in 15:
				var u: float = lerpf(age * 0.60, minf(1.0, 0.30 + 2.4 * age), i / 14.0)
				var point: Vector2 = start.lerp(end, u) + offset * sin(PI * u) * (1.0 - age)
				cut.append(_at(point, 0.27 + sin(PI * u) * 0.17))
			_silk(cut, tone, 1.83, fade, true)
		Art.GLASS, Art.GUARD, Art.RUSH:
			var radius: float = event.size * (0.32 + 0.68 * (1.0 - pow(1.0 - age, 2.4)))
			var heading: float = (end - start).angle()
			for i: int in 2:
				var half_width: float = 1.33 - 0.31 * i
				_arc(start, radius - i * 7.0, heading - half_width, heading + half_width, 0.51, tone, 2.3 - i, fade)
		Art.ICE:
			for i: int in 6:
				var dir: Vector2 = Vector2.from_angle(PI / 3.0 * i + 0.18)
				var radius: float = event.size * (0.51 + age * 0.39)
				var tip: Vector2 = start + dir * radius
				var fork: Vector2 = start + dir * radius * 0.54
				var path: PackedVector2Array = [_at(start, 0.14), _at(fork, 0.15), _at(tip, 0.19)]
				_silk(path, tone, 1.53, fade)
				for side: int in [-1, 1]:
					var split: Vector2 = fork + dir.rotated(0.87 * side) * radius * 0.27
					canvas.draw_line(_at(fork, 0.15), _at(split, 0.16), Color(tone, 0.69 * fade), 1.06 * zoom, true)
		Art.BREAK:
			for side: int in [-1, 1]:
				var center: Vector2 = _at(end, 0.72) + Vector2(side * 16.0, -6.0) * zoom * age
				var path: PackedVector2Array = []
				for point: Vector2 in [Vector2(1, -8), Vector2(8, -5), Vector2(7, 3), Vector2(0, 9), Vector2(3, 0), Vector2(0, -3)]:
					path.append(center + Vector2(point.x * side, point.y).rotated(side * age * 0.6) * zoom)
				_silk(path, tone, 1.7, fade)
		Art.GALE:
			for i: int in 3:
				var angle: float = TAU * (i / 3.0 + age)
				_arc(start, (0.47 + age * 0.39) * event.size, angle, angle + 1.34, 0.17 + age * 0.58, tone, 1.8, fade)


func _lightning(a: Vector2, b: Vector2, age: float, seed_value: int, tint: Color) -> void:
	if a.distance_squared_to(b) < 4.0:
		return
	var flicker: float = minf(2.0, floorf(age * 6.0)) + seed_value * 1.25
	var normal: Vector2 = a.direction_to(b).orthogonal()
	var length: float = minf(a.distance_to(b) * 0.10, 12.0 * zoom)
	var arc: PackedVector2Array = []
	var opacity: float = (1.0 - age) * (0.88 + 0.12 * sin(flicker * 3.4))
	for i: int in 15:
		var ratio: float = i / 14.0
		var point: Vector2 = a.lerp(b, ratio)
		var offset: float = sin(i * 42.37 + flicker) * 0.73 + cos(i * 8.19 - flicker) * 0.40
		point += normal * sin(ratio * PI) * offset * length
		arc.append(point)
		if i in [4, 9]:
			var fork: Vector2 = point + normal * signf(offset) * length
			var branch: PackedVector2Array = [point, fork + (b - a) * 0.08, fork + normal * signf(offset) * length * 0.47, fork + (b - a) * 0.21 + normal * signf(offset) * length * 1.16]
			_silk(branch, tint, 0.87, opacity)
	_silk(arc, tint, 1.87, opacity)
	var flash: float = 1.0 - smoothstep(0.06, 0.34, age)
	if flash > 0.0:
		canvas.draw_polyline(arc, Color(Color("#dbe3e4"), flash), 1.02 * zoom, true)


func _seam(field: FX.Field, age: float, tint: Color) -> void:
	var along: Vector2 = field.start.direction_to(field.end)
	var across: Vector2 = along.orthogonal()
	var tension: float = 1.0 - smoothstep(0.0, 0.49, age)
	var fade: float = 1.0 - smoothstep(0.27, 1.0, age)
	var reach: float = minf(field.radius * 0.53, field.start.distance_to(field.end) * 0.08)
	var barbs: PackedVector2Array = []
	for side: int in [-1, 1]:
		var cord: PackedVector2Array = []
		for i: int in 25:
			var u: float = i / 24.0
			var kink: float = absf(fposmod(u * 6.0 + 0.25, 2.0) - 1.0) * 2.0 - 1.0
			var bend: float = kink * tension + 0.15 * sin(u * 11.0 + age * 6.0)
			var joint: Vector2 = field.start.lerp(field.end, u) + across * side * reach * sin(PI * u) * bend
			var at: Vector2 = _at(joint, 0.14 + 0.04 * sin(u * PI))
			cord.append(at)
			if i % 4 == 3:
				var tip: Vector2 = joint + (across * side * kink - along * 0.65) * reach * (0.53 + 0.46 * tension)
				barbs.append(at)
				barbs.append(_at(tip, 0.22))
		_silk(cord, tint if side == 1 else Palette.COLORS[Art.SHADE], 1.65, fade)
	canvas.draw_multiline(barbs, Color(PAPER, fade * 0.78), 1.16 * zoom, true)


func _discharge(field: FX.Field) -> void:
	var age: float = 1.0 - field.flash / FX.HIT_FLASH
	var dir: Vector2 = field.start.direction_to(field.end)
	var tint: Color = Palette.COLORS[Art.PINS if field.art == Art.DEFAULT else field.art]
	if field.art in [Art.DEFAULT, Art.PINS, Art.SHADE]:
		_seam(field, age, tint)
		return
	if field.art not in [Art.RIFT, Art.RAM, Art.SLUDGE, Art.STRIP, Art.VENOM, Art.BOIL, Art.RETORT]:
		for side: int in [-1, 1]:
			var line: PackedVector2Array = []
			for i: int in 13:
				var u: float = i / 12.0
				var reach: float = sin(u * PI) * field.radius * age * 0.82
				var p: Vector2 = field.start.lerp(field.end, u) + dir.orthogonal() * side * reach
				line.append(_at(p, 0.32 + sin(u * PI) * 0.13))
			if field.art in [Art.HOOK, Art.GUARD]:
				_silk(line, tint, 1.36, 0.74 * (1.0 - age))
			else:
				_silk(line, tint, 1.8, 1.0 - age)


func _shot_at(shot: Combat.Shot, point: Vector2) -> Vector2:
	var offset: Vector3 = Palette.dart_offset(shot, point)
	return _at(point, 0.37 + offset.y) + projection.basis_xform(Vector2(offset.x, offset.z) / Palette.SCALE)


func _projectile(shot: Combat.Shot) -> void:
	var tint: Color = Palette.COLORS[Palette.projectile_style(shot)]
	var head: Vector2 = _shot_at(shot, shot.pos)
	var tail: PackedVector2Array = []
	for p: Vector2 in shot.path:
		tail.append(_shot_at(shot, p))
	tail.append(head)
	_silk(tail, tint, 2.6 if shot.critical else 1.55, 0.71 if shot.dart_effect else 0.95, true)
	var direction: Vector2 = shot.velocity.normalized()
	match shot.art:
		Art.SEAL, Art.RAM:
			var angle: float = direction.angle()
			var radius: float = 29.0 if shot.art == Art.SEAL else 19.0
			var origin: Vector2 = shot.pos - direction * radius
			_arc(origin, radius, angle - 1.14, angle + 1.14, 0.37, tint, 3.0, 0.94)
			_arc(origin, radius - 4.0, angle - 0.85, angle + 0.85, 0.38, PAPER, 1.2, 0.73)
		Art.GLASS:
			_jewel(head, 9.0 * zoom, tint, 0.98, direction.angle() + PI * 0.5)
		_:
			if shot.critical or shot.returning or shot.art in [Art.AMBER, Art.SHADE, Art.REBOUND]:
				var pivot: Vector2 = head + projection.basis_xform(direction * 5.0)
				var axis: Vector2 = projection.basis_xform(direction).normalized() * zoom
				var feather: Vector2 = axis.orthogonal() * (2.1 + 0.45 * sin(shot.age * 14.0))
				canvas.draw_line(pivot - axis * 4.0, pivot + axis * 3.5, Color(PAPER, 0.86), 1.2 * zoom, true)
				canvas.draw_line(pivot - axis * 4.0 + feather, pivot + axis * 2.0, Color(tint, 0.88), 1.2 * zoom, true)
