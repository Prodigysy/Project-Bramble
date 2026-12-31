extends Node3D

const Combat = preload("res://game/bramble.gd")
const Heroes = preload("res://game/heroes.gd")
const World = preload("res://game/bramble_3d_world.gd")
const Grove = preload("res://game/grove_map.gd")
const WaterworksRoute = preload("res://game/waterworks_route.gd")
const Effects = preload("res://game/class_effects.gd")
const Build = preload("res://game/class_build.gd")
const Skills = preload("res://game/run_skills.gd")
const Model = preload("res://game/quaternius_hero_visual.gd")
const Healer = preload("res://game/sylvaria_healer_visual.gd")
const Forms = preload("res://game/skill_meshes.gd")
const Form = Forms.Form
const Art = Effects.Art
const Seed = Effects.Seed
const INK: Shader = preload("res://game/skill_ground.gdshader")
const MOTES: Shader = preload("res://game/skill_motes.gdshader")
const SPECTER: Shader = preload("res://game/skill_shade.gdshader")
const FEATHER: Shader = preload("res://game/skill_feather.gdshader")
const SCALE: float = World.WORLD_SCALE
const MAX_MOTES: int = 384
const MAX_ZONES: int = 42
const MAX_FORMS: int = 72
const COLORS: Array[Color] = [
	Color("#b7adab"), Color("#c7c7c2"), Color("#ce8854"), Color("#a65861"), Color("#91a4ab"), Color("#ba7773"),
	Color("#b4805e"), Color("#c7b498"), Color("#ca7348"), Color("#cf6239"), Color("#c3a576"),
	Color("#b4b070"), Color("#869758"), Color("#b69354"), Color("#a6ad54"), Color("#778857"),
	Color("#b5aa84"), Color("#a1b7bb"), Color("#b1a45a"), Color("#b84f53"), Color("#9aadb8"), Color("#b09467"),
	Color("#88965b"), Color("#96aaa0"), Color("#b77958"), Color("#96b8c2"), Color("#ceb38e"), Color("#9ca452"), Color("#c49d68"),
	Color("#8fa469"), Color("#d1b993"), Color("#d6b582"), Color("#cd7244"), Color("#ab91a3"), Color("#c26669"),
	Color("#849565"), Color("#d09959"), Color("#92677b"),
	Color("#ea4f6b"), Color("#f7b755"), Color("#a6beff"),
]

enum Ground { CRACK, WHIRL, ACID, SIGIL, ROOTS, WAVE }
enum Sprite { GLINT, LEAF, BUBBLE, STREAK, HAZE, SMOKE, CHIP }

static var shaders_ready: bool = false

var plane: PlaneMesh = PlaneMesh.new()
var zones: Array[MeshInstance3D] = []
var solids: Array[MeshInstance3D] = []
var models: Dictionary[int, ArrayMesh] = {}
var feathers: Dictionary[int, ShaderMaterial] = {}
var motes: MultiMesh = MultiMesh.new()
var zone_count: int = 0
var form_count: int = 0
var mote_count: int = 0
var shade: Model
var shade_material: ShaderMaterial = ShaderMaterial.new()
var last_cast: int = 0
var shade_pulse: float = 0.0
var clock: float
var last_hero: Vector2
var tail: PackedVector2Array = []
var tail_time: float = -1.0
var volley_offset: Vector3
var focus: Vector2
var raised: Vector4
var route: WaterworksRoute
var deck_transform: Vector4
var platforms: PackedVector4Array = []
var splashes: Array[Effects.Field] = []


func fit_floors(greenhouse: Rect2) -> void:
	platforms.clear()
	for floor_area: Rect2 in [greenhouse, Grove.BRIDGES[0], Grove.BRIDGES[1]]:
		var units: float = 1.0 if platforms.is_empty() else SCALE
		var center: Vector2 = floor_area.get_center() * units
		var extent: Vector2 = floor_area.size * units * 0.5
		platforms.append(Vector4(center.x, center.y, extent.x, extent.y))


func _ready() -> void:
	plane.subdivide_width = 12
	plane.subdivide_depth = 12
	var emitter: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var sprite: QuadMesh = QuadMesh.new()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = MOTES
	mat.render_priority = 6
	sprite.material = mat
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.use_colors = true
	motes.use_custom_data = true
	motes.mesh = sprite
	motes.instance_count = MAX_MOTES
	motes.visible_instance_count = 0
	emitter.multimesh = motes
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
	for type: Forms.Form in Form.values():
		models[type] = Forms.new().build(type)
	for art: Effects.Art in [Art.FEATHER, Art.AMBER, Art.SHADE, Art.REBOUND]:
		var feather: ShaderMaterial = ShaderMaterial.new()
		feather.shader = FEATHER
		feather.set_shader_parameter("tint", COLORS[art])
		feathers[art] = feather
	_prepare_shaders()


func _prepare_shaders() -> void:
	if shaders_ready or DisplayServer.get_name() == "headless":
		return
	shaders_ready = true
	var preview: SubViewport = SubViewport.new()
	preview.size = Vector2i(16, 16)
	preview.own_world_3d = true
	preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(preview)
	var eye: Camera3D = Camera3D.new()
	eye.position = Vector3(0, 3, 4)
	preview.add_child(eye)
	eye.look_at(Vector3.ZERO)
	for shader: Shader in [
		INK, FEATHER, SPECTER, preload("res://game/mira_acid.gdshader"),
		preload("res://game/sylvaria_thorn.gdshader"), preload("res://game/waterworks_flood.gdshader"),
		preload("res://game/waterworks_sweep.gdshader"), preload("res://game/waterworks_vent.gdshader"),
	]:
		var surface: MeshInstance3D = MeshInstance3D.new()
		var ink: ShaderMaterial = ShaderMaterial.new()
		ink.shader = shader
		surface.mesh = plane
		surface.material_override = ink
		preview.add_child(surface)
	var particles: MultiMeshInstance3D = MultiMeshInstance3D.new()
	particles.multimesh = motes.duplicate() as MultiMesh
	particles.multimesh.visible_instance_count = 1
	particles.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	preview.add_child(particles)
	preview.add_child(Healer.new())
	RenderingServer.frame_post_draw.connect(preview.queue_free, CONNECT_ONE_SHOT)


static func dart_offset(shot: Combat.Shot, point: Vector2) -> Vector3:
	if shot.cast_offset.is_zero_approx() or shot.returning:
		return Vector3.ZERO
	return shot.cast_offset * (1.0 - smoothstep(0.0, 128.0, point.distance_to(shot.source_position)))


static func projectile_style(shot: Combat.Shot) -> Effects.Art:
	if shot.returning:
		return Art.REBOUND
	if shot.art == Art.DEFAULT or shot.critical:
		return Art.AMBER
	return shot.art


func bind_shadow(path: String, clips: Dictionary[String, String], fit: float) -> void:
	if shade != null:
		return
	shade = Model.new()
	if not shade.load_model(path, clips, fit, 0.043):
		shade.free()
		shade = null
		return
	shade_material.shader = SPECTER
	if shade.motion != null:
		shade.motion.spectral = true
	for child: Node in shade.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = child as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface: int in part.get_surface_override_material_count():
			part.set_surface_override_material(surface, null)
		part.material_override = shade_material
	add_child(shade)
	shade.visible = false
	shade.set_animating(false)


func set_animating(enabled: bool) -> void:
	if shade != null:
		shade.set_animating(shade.visible and enabled)


func apply_floor(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"shelf", raised)
	if route != null:
		material.set_shader_parameter(&"deck_transform", deck_transform)


func surface_point(point: Vector2, height: float = 0.0) -> Vector3:
	var position_3d: Vector3 = World.ground_point(point, height)
	if route != null:
		position_3d.y += route.deck_lift(position_3d)
	return position_3d


func sync(game: Combat, delta: float, crossings: WaterworksRoute = null) -> void:
	var fx: Effects = game.class_effects
	clock = fx.time
	focus = game.player
	route = crossings
	raised = Vector4(Combat.ALTAR.x * SCALE, Combat.ALTAR.y * SCALE, 0.12 if game.stage in [Combat.Stage.GROVE, Combat.Stage.PORTAL] else 0.0, 0.0)
	if route != null:
		var deck: Node3D = route.ferry_deck
		deck_transform = Vector4(deck.position.x, deck.position.z, deck.basis.x.x, deck.basis.x.z)
		raised = Vector4(WaterworksRoute.FERRY_SIZE.x * 0.5, WaterworksRoute.FERRY_SIZE.z * 0.5, WaterworksRoute.DECK_HEIGHT, 1.0)
	mote_count = 0
	var old_zones: int = zone_count
	var old_forms: int = form_count
	zone_count = 0
	form_count = 0
	_shadow(fx, delta)
	_orbits(game)
	_hero_status(game, fx)
	for item: Effects.Anchor in fx.anchors:
		_anchor(item)
	splashes.clear()
	for field: Effects.Field in fx.fields:
		if field.art in [Art.SLUDGE, Art.RETORT] and field.start == field.end and _covered_splash(field):
			continue
		_field(field)
	for event: Effects.Pulse in fx.pulses:
		if event.age >= 0.0:
			_burst(event)
	for pool: Combat.AcidPool in game.acid_pools:
		if mote_count >= MAX_MOTES:
			break
		_vapor(pool)
	for i: int in range(zone_count, old_zones):
		zones[i].visible = false
	for i: int in range(form_count, old_forms):
		solids[i].visible = false
	motes.visible_instance_count = mote_count
	last_hero = focus


func _node(pool: Array[MeshInstance3D], index: int) -> MeshInstance3D:
	if index == pool.size():
		var created: MeshInstance3D = MeshInstance3D.new()
		created.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(created)
		pool.append(created)
	var body: MeshInstance3D = pool[index]
	body.visible = true
	return body


func _form(model: Forms.Form, point: Vector2, height: float, size: float, facing: Vector3 = Vector3.ZERO) -> void:
	if form_count >= MAX_FORMS or size < 0.6:
		return
	var piece: MeshInstance3D = _node(solids, form_count)
	form_count += 1
	piece.mesh = models[model]
	piece.position = surface_point(point, height)
	piece.rotation = facing
	piece.scale = Vector3.ONE * (size * SCALE)


func _zone(start: Vector2, end: Vector2, radius: float, rule: Ground, tint: Color, phase: float, warm: bool, alpha: float = 1.0, inner: float = 0.0) -> void:
	if zone_count >= MAX_ZONES or radius < 0.9 or alpha < 0.02:
		return
	var patch: MeshInstance3D = _node(zones, zone_count)
	zone_count += 1
	if patch.mesh == null:
		patch.mesh = plane
		var shader_mat: ShaderMaterial = ShaderMaterial.new()
		shader_mat.shader = INK
		shader_mat.set_shader_parameter(&"platforms", platforms)
		shader_mat.render_priority = 2
		patch.material_override = shader_mat
	var axis: Vector2 = end - start
	var half_span: float = axis.length() * 0.5
	patch.position = World.ground_point((start + end) * 0.5, 0.096 + zone_count * 0.00028)
	patch.rotation.y = -axis.angle()
	patch.scale = Vector3((radius + half_span) * SCALE, 1.0, radius * SCALE)
	var mat: ShaderMaterial = patch.material_override as ShaderMaterial
	apply_floor(mat)
	mat.set_shader_parameter(&"ink", tint)
	mat.set_shader_parameter(&"animation", Vector4(clampf(phase, 0.0, 1.0), clock, fposmod(start.dot(Vector2(0.013, 0.081)), 31.0), 1.0 if warm else 0.0))
	mat.set_shader_parameter(&"shape", Vector4(rule, half_span / radius, inner / radius, alpha))


func _spark(type: Sprite, point: Vector2, height: float, size: float, color: Color, opacity: float, angle: float = 0.0, ratio: float = 1.0) -> void:
	if mote_count >= MAX_MOTES or opacity <= 0.015 or size <= 0.6:
		return
	var transform_3d: Transform3D = Transform3D(Basis.from_scale(Vector3(size * SCALE, size * ratio * SCALE, 1.0)), surface_point(point, height))
	motes.set_instance_transform(mote_count, transform_3d)
	motes.set_instance_color(mote_count, Color(color, clampf(opacity, 0.0, 1.0)))
	motes.set_instance_custom_data(mote_count, Color(float(type), angle, clock, height))
	mote_count += 1


func _plume(point: Vector2, height: float, width: float, color: Color, strength: float, age: float, seed_value: float) -> void:
	var sway: float = sin(seed_value + age * 2.8)
	var offset: Vector2 = Vector2(sway, cos(seed_value)) * (width * age * 0.16)
	_spark(Sprite.SMOKE, point + offset, maxf(height, width * SCALE * 0.10) + age * 0.34, width * (0.58 + 0.51 * age), color, strength, sway * 0.52, 0.78 + age * 0.29)


func _vapor(pool: Combat.AcidPool) -> void:
	var opacity: float = smoothstep(0.0, 0.47, pool.remaining) * smoothstep(0.0, 0.24, pool.age)
	var seed_value: float = pool.pos.dot(Vector2(0.03, 0.07))
	for i: int in (4 if pool.end == pool.pos else 6):
		var phase: float = seed_value + i * 2.4
		var age: float = fposmod(pool.age * 0.87 + i * 0.37, 1.0)
		var at: Vector2 = pool.pos.lerp(pool.end, i * 0.2) + Vector2.from_angle(phase) * pool.radius * (0.41 + 0.19 * cos(phase))
		_plume(at, 0.09 + age * 0.37, pool.radius * 0.86, COLORS[Art.POD], 0.38 * sin(age * PI) * opacity, age, phase)


func _shadow(fx: Effects, delta: float) -> void:
	if shade == null:
		return
	if fx.shadow_left <= 0.0:
		if shade.visible:
			shade.hide()
			shade.set_animating(false)
		last_cast = fx.shadow_cast
		return
	var position_2d: Vector2 = fx.dash_origin
	var strength: float = smoothstep(0.0, 0.52, fx.shadow_left) * smoothstep(0.0, 0.19, 3.40 - fx.shadow_left)
	var heading: float = atan2(-fx.shadow_aim.x, -fx.shadow_aim.y)
	var casting: bool = last_cast != fx.shadow_cast
	shade_pulse = 1.0 if casting else maxf(0.0, shade_pulse - delta * 3.7)
	shade.rotation.y = rotate_toward(shade.rotation.y, heading, delta * 28.0) if shade.visible else heading
	shade.position = surface_point(position_2d, 0.026 + 0.032 * sin(clock * 4.3))
	shade.show()
	shade.set_animating(true)
	shade.sync_pose(false, casting, false, false)
	if casting and shade.motion != null:
		shade.motion.shot_time = 0.083
	last_cast = fx.shadow_cast
	shade_material.set_shader_parameter(&"elapsed", clock)
	shade_material.set_shader_parameter(&"pulse", shade_pulse)
	shade_material.set_shader_parameter(&"opacity", strength)
	_zone(position_2d, position_2d, 43.0, Ground.WHIRL, COLORS[Art.SHADE], 0.6, true, strength * 0.78)
	for i: int in 8:
		var step: float = fposmod(clock * 0.62 + i * 0.383, 1.0)
		var heading_2d: Vector2 = Vector2.from_angle(2.4 * i + step * 2.4)
		var location: Vector2 = position_2d + heading_2d * (11.0 + 13.0 * step)
		var drift: float = sin(step * PI) * strength
		if i % 2 == 0:
			_plume(location, step * 0.25, 50.0, Color("#18141f"), drift * 0.64, step, i)
		_spark(Sprite.LEAF, location, step * 1.38, 6.0, COLORS[Art.SHADE] if i % 3 == 0 else COLORS[Art.FEATHER], drift, step * 1.7 + i, 1.9)


func _orbits(game: Combat) -> void:
	if game.combat_stats.sword_radius > 0.0:
		var origin: Vector2 = game._sword_origin()
		var radius: float = game._sword_radius()
		for i: int in 2:
			var dir: Vector2 = game._sword_direction(i)
			var tip: Vector2 = origin + dir * radius
			var h: float = 0.39 + 0.085 * sin(clock * 8.0 + i * PI)
			_form(Form.CRESCENT, tip, h, 49.0, Vector3(0.28 + 0.3 * sin(clock * 7.0), -dir.angle(), 0.12))
			_spark(Sprite.GLINT, tip, h + 0.08, 20.0, COLORS[Art.VORTEX], 0.42 + 0.30 * dir.y)
			for k: int in 7:
				var age: float = float(k) / 7.0
				var trail: Vector2 = origin + dir.rotated(-age * 0.98) * (radius + 12.0)
				_spark(Sprite.STREAK, trail, h - 0.04, 6.6, COLORS[Art.HOOK], (1.0 - age) * 0.63, -dir.angle() + age, 2.45)
	for i: int in game.run_skills.ranks[Skills.Kind.ORBIT]:
		var orb: Vector2 = game._orbit_point(i)
		_form(Form.THORN, orb, 0.38, 28.0, Vector3(clock * 3.2, -clock * 8.5, 0.45))
		_spark(Sprite.GLINT, orb, 0.49, 23.0, COLORS[Art.THORN], 0.86)
		for j: int in 6:
			var a: float = j * 0.14
			_spark(Sprite.LEAF, focus + (orb - focus).rotated(-a), 0.36, 7.0, COLORS[Art.THORN], (1.0 - a) * 0.72, -clock * 4.25 + a, 1.8)


func _hero_status(game: Combat, fx: Effects) -> void:
	if game.hero >= Heroes.Kind.LON and game.dash_time > 0.0:
		var wake: Vector2 = focus - fx.dash_origin
		var length: float = minf(114.0, wake.length())
		var axis: Vector2 = wake.normalized()
		var tint: Color = COLORS[Art.HUNT] if game.hero == Heroes.Kind.LON else (COLORS[Art.ADVANCE] if game.hero == Heroes.Kind.SWORDSMAN else COLORS[Art.SLIP])
		var veil: bool = game.hero == Heroes.Kind.ASSASSIN
		for i: int in 15:
			var age: float = (i + 1.0) / 16.0
			var drift: float = sin(clock * 10.1 + i * 0.83)
			var at: Vector2 = focus - axis * length * age + axis.orthogonal() * drift * (13.0 + age * 10.0)
			var opacity: float = sin(PI * age) * smoothstep(0.0, 0.06, game.dash_time)
			if veil and i % 2 == 0:
				_plume(at, 0.21, 54.0, Color("#2a192b"), 0.84 * opacity, age, i)
			else:
				_spark(Sprite.LEAF if game.hero == Heroes.Kind.LON else Sprite.STREAK, at, 0.17 + age * 0.56 + drift * 0.14, 6.7, tint, opacity, PI * 0.5 - axis.angle() + 0.08 * drift, 1.54 if veil else 2.8)
	if game.hero == Heroes.Kind.LON and game.witness.hunt_left > 0.0:
		var cat: Vector2 = game.witness.companion
		if cat.is_finite() and game.witness.stride > 40.0:
			for i: int in 7:
				var f: float = fposmod(clock * 2.7 + i * 0.37, 1.0)
				var dir: Vector2 = game.witness.animal_facing.rotated(sin(i * 5.2) * 0.36)
				_spark(Sprite.LEAF, cat - dir * (13.0 + f * 47.0), 0.06 + f * 0.31, 7.7, COLORS[Art.HUNT], sin(f * PI) * 0.87, i + f * 3.28)
	elif game.hero == Heroes.Kind.SWORDSMAN and (game.witness.charged > 0 or game.witness.rage >= 4):
		var surge: bool = game.witness.charged > 0
		for i: int in (7 if surge else 4):
			var f: float = fposmod(clock * 1.53 + i * 0.31, 1.0)
			var at: Vector2 = focus + Vector2.from_angle(2.40 * i - f) * (15.0 + f * 7.0)
			_spark(Sprite.STREAK, at, f * 0.97, 3.7, COLORS[Art.FURY], sin(PI * f) * 0.89, 0.29, 1.84)
	elif game.hero == Heroes.Kind.ASSASSIN and game.witness.opening > 0:
		for side: int in [-1, 1]:
			var at: Vector2 = focus + game.aim.orthogonal() * side * 16.0
			_plume(at, 0.07, 31.0, Color("#281622"), 0.64, fposmod(clock * 1.8 + side * 0.25, 1.0), side)
	if fx.vortex_left > 0.0:
		var age: float = 1.0 - fx.vortex_left / 1.75
		var point: Vector2 = fx.vortex_center
		_zone(point, point, 122.0, Ground.WHIRL, COLORS[Art.VORTEX], age, true, smoothstep(0.0, 0.10, age))
		for i: int in 18:
			var swirl: float = fposmod(clock * 0.93 + i * 0.159, 1.0)
			var angle: float = i * 2.4 + swirl * 4.3
			var offset: Vector2 = Vector2.from_angle(angle) * (112.0 - 57.0 * swirl)
			if i % 4 == 0:
				_plume(point + offset, 0.10, 78.0, Color("#897460"), sin(swirl * PI) * 0.48, swirl, i)
			else:
				_spark(Sprite.CHIP if i % 3 else Sprite.STREAK, point + offset, 0.09 + 0.53 * swirl, 7.3, COLORS[Art.VORTEX], sin(swirl * PI), -angle, 1.67)
	if game.amber_target != null and game.amber_hits > 0:
		var target: Combat.Enemy = game.amber_target
		var ready: bool = game.amber_hits >= (3 if game.class_build.active_rank(Build.Branch.AMBER) == 1 else 2)
		if ready:
			_zone(target.pos, target.pos, target.radius + 31.0, Ground.SIGIL, COLORS[Art.AMBER], 0.68 + 0.2 * sin(clock * 8.0), true)
			_spark(Sprite.HAZE, target.pos, 0.42, 51.0, COLORS[Art.AMBER], 0.52)
		if game.class_build.fusion == Build.Fusion.ANCHOR:
			_form(Form.PIN, target.pos, 1.10 + 0.055 * sin(clock * 6.0), 30.0, Vector3(0, clock, 0.27))
	if game.mine_left > 0.0:
		var active: float = 1.0 - clampf((game.mine_left - 5.0) / Skills.MINE_ARM, 0.0, 1.0)
		var pulse: float = sin(clock * 6.4)
		_zone(game.mine_pos, game.mine_pos, 41.0, Ground.ROOTS, COLORS[Art.ROOTS], active, true, 0.94)
		_form(Form.POD, game.mine_pos, 0.19, 16.0 + 17.0 * active + 2.3 * pulse, Vector3(0.0, clock * 0.65, 0.12))
		_spark(Sprite.GLINT, game.mine_pos, 0.39, 38.0 + 8.0 * pulse, COLORS[Art.ROOTS], 0.36 + active * 0.58)
	if game.roots_left > 0.0:
		var fade: float = smoothstep(0.0, 0.50, game.roots_left)
		_zone(game.roots_pos, game.roots_pos, Skills.MINE_RADIUS, Ground.ROOTS, COLORS[Art.ROOTS], 0.91, true, fade)
		for i: int in 7:
			var angle: float = 2.4 * i
			var offset: Vector2 = Vector2.from_angle(angle) * (32.0 + (i % 3) * 17.0)
			_form(Form.THORN, game.roots_pos + offset, 0.13, (18 + i * 2) * fade, Vector3(0.65, -angle, 0.48))
	if game.run_skills.gale_left > 0.0 and last_hero.distance_squared_to(focus) < 70.0 * 70.0:
		if clock - tail_time >= 0.016:
			tail.append(focus)
			tail_time = clock
			if tail.size() > 13:
				tail.remove_at(0)
		for i: int in tail.size():
			if tail[i].distance_squared_to(focus) < 4.0:
				continue
			var age: float = 1.0 - float(i) / tail.size()
			var fade: float = smoothstep(0.0, 0.24, game.run_skills.gale_left) * sin(age * PI)
			var tangent: Vector2 = tail[i].direction_to(focus)
			var drift: float = sin(clock * 10.0 - age * 4.6)
			var offset: Vector2 = tangent.orthogonal() * (9.0 + age * 11.0 + drift * 3.0)
			var side: float = 1.0 if i % 2 else -1.0
			_spark(Sprite.STREAK, tail[i] + offset * side, 0.12 + age * 0.24, 6.4, COLORS[Art.GALE], 0.81 * fade, PI * 0.5 - tangent.angle() - side * 0.33, 3.0)
			if i % 3 == 0:
				_spark(Sprite.LEAF, tail[i] - offset * side, 0.19 + age * 0.41, 9.5, COLORS[Art.VOLLEY], fade, clock * 6.3 + i, 1.82)
	else:
		tail.clear()
		tail_time = -1.0
	if game.run_skills.spore_kills >= Skills.SPORE_KILLS:
		for i: int in 3:
			var orbit: Vector2 = Vector2.from_angle(clock * 1.9 + TAU * i / 3.0)
			_spark(Sprite.BUBBLE, focus + orbit * 21.0, 0.58 + 0.10 * orbit.x, 11.0, COLORS[Art.SPORES], 0.92)
	for enemy: Combat.Enemy in game.enemies:
		if enemy.pos.distance_squared_to(focus) > 730.0 * 730.0:
			continue
		if enemy.frost_mark:
			for i: int in 3:
				var turn: float = i * TAU / 3.0 + clock * 1.65
				var shard: Vector2 = enemy.pos + Vector2.from_angle(turn) * (enemy.radius + 7.0)
				_form(Form.QUARTZ, shard, 0.31, 26.0, Vector3(0.25, -turn, -0.43))
				_spark(Sprite.GLINT, shard, 0.51, 15.0, COLORS[Art.ICE], 0.8)
		if enemy.venom_left > 0.0:
			for i: int in enemy.venom_stacks:
				var u: float = fposmod(clock * 1.17 + i * 0.33 + enemy.pos.y * 0.009, 1.0)
				var dir: Vector2 = Vector2.from_angle(i * 2.4 + u * 1.9 + float(enemy.get_instance_id() % 15))
				_spark(Sprite.BUBBLE, enemy.pos + dir * (enemy.radius + 4.0), 0.12 + u * 0.82, 9.0 + u * 5.0, COLORS[Art.VENOM], sin(u * PI))
		if enemy.residue > 0.0:
			var fill: float = minf(1.0, enemy.residue / 3.0)
			for i: int in 3:
				var offset: Vector2 = Vector2.from_angle(i * 2.09 - clock * 1.97) * (enemy.radius + 3.0)
				_spark(Sprite.LEAF, enemy.pos + offset, 0.10 + 0.31 * fill, 5.5 + 6.0 * fill, COLORS[Art.SLUDGE], 0.69, -clock + i, 1.37)


func _anchor(item: Effects.Anchor) -> void:
	var age: float = 1.0 - item.remaining / item.lifetime
	var scale_in: float = smoothstep(0.0, 0.20, item.lifetime - item.remaining)
	var fade: float = smoothstep(0.0, 0.33, item.remaining)
	var pos: Vector2 = item.point
	match item.seed:
		Seed.CRACK, Seed.STONE, Seed.FAULT:
			var size: float = 50.0 if item.seed == Seed.FAULT else 86.0
			_zone(pos, item.end, size, Ground.CRACK, COLORS[Art.RIFT], age, true, 0.64 + 0.32 * scale_in)
			for i: int in 6:
				var u: float = fposmod(clock * 1.5 + i * 0.31, 1.0)
				var at: Vector2 = pos.lerp(item.end, float(i) / 5.0) + Vector2.from_angle(i * 2.4) * size * 0.39
				if i % 3 == 0:
					_plume(at, 0.08, size, Color("#685544"), 0.54 * sin(u * PI), u, i)
				else:
					_spark(Sprite.STREAK, at, u * 0.72, 5.2, COLORS[Art.RAM], sin(u * PI), 0.13 + u * 0.4, 1.75)
			if item.seed == Seed.STONE:
				_form(Form.ROCK, pos, 0.12, 39.0 * scale_in, Vector3(0.27, 0.63, -0.21))
		Seed.CONCENTRATE:
			var pulse: float = sin(clock * 5.9)
			_form(Form.CHARGE, pos, 0.39 + 0.04 * pulse, 33.0 * scale_in * fade, Vector3(0.17, clock * 1.6, 0))
			_zone(pos, pos, 42.0, Ground.SIGIL, COLORS[Art.RETORT], age, true, fade)
			_spark(Sprite.GLINT, pos, 0.63 + 0.04 * pulse, 32.0 + 6.0 * pulse, COLORS[Art.RETORT], fade * 0.92)
		Seed.PIN:
			var count: int = 1 if pos == item.end else 5
			for i: int in count:
				var p: Vector2 = pos.lerp(item.end, i * 0.25)
				var turn: float = clock * 1.52 + i * 1.7
				_form(Form.PIN, p, 0.38 + 0.26 * (1.0 - scale_in), 42.0 * fade, Vector3(0.0, turn, 0.22))
				_spark(Sprite.GLINT, p, 0.66, 22.0 + sin(turn * 3.0) * 5.0, COLORS[Art.PINS], fade)
			_zone(pos, item.end, 29.0, Ground.SIGIL, COLORS[Art.PINS], age, true, 0.92)
		Seed.FUSE:
			_zone(pos, item.end, 24.0, Ground.ACID, COLORS[Art.STRIP], age, true, fade)


func _covered_splash(field: Effects.Field) -> bool:
	var spacing: float = field.radius * 0.47
	for splash: Effects.Field in splashes:
		if splash.art != field.art or splash.radius != field.radius or splash.flash != field.flash or splash.delay != field.delay:
			continue
		if splash.start.distance_squared_to(field.start) < spacing * spacing:
			return true
	splashes.append(field)
	return false


func _field(field: Effects.Field) -> void:
	var art: Effects.Art = Art.PINS if field.art == Art.DEFAULT else field.art
	var tint: Color = COLORS[art]
	var warm: bool = field.flash < 0.0
	var u: float = 1.0 - (field.delay / maxf(field.initial_delay, 0.01) if warm else field.flash / Effects.HIT_FLASH)
	var start: Vector2 = field.start
	var end: Vector2 = field.end
	if art == Art.POPPY:
		_zone(start, start, field.radius, Ground.WHIRL, tint, u, warm, 0.3 + 0.5 * u if warm else 0.9)
		var bloom: float = 0.14 * u if warm else lerpf(0.14, 1.0, 1.0 - pow(1.0 - u, 3.0))
		for k: int in 10:
			var theta: float = TAU * k / 10.0 + bloom
			var petal: Vector2 = start + Vector2.from_angle(theta) * field.radius * bloom * (0.62 if k % 2 == 0 else 0.91)
			_spark(Sprite.LEAF, petal, 0.12 + 0.38 * sin(bloom * PI), 9 + bloom * 7, tint, 1.0 - bloom, -theta, 1.75)
		_spark(Sprite.GLINT, start, 0.32, 14.0 + 29.0 * bloom, Color("#ffd391"), 1.0 - bloom)
		return
	if art == Art.ROOTS:
		_thicket(start, field.radius, u, warm)
		return
	var style: Ground = Ground.SIGIL
	match art:
		Art.RIFT, Art.RAM:
			style = Ground.CRACK
		Art.SLUDGE, Art.VENOM, Art.STRIP, Art.POD, Art.BOIL, Art.RETORT:
			style = Ground.ACID
		Art.VORTEX, Art.SHADE:
			style = Ground.WHIRL
		Art.GUARD, Art.HOOK, Art.FAN, Art.BELLS:
			style = Ground.WAVE
	if warm and art == Art.POD:
		var ratio: float = 0.68 + 0.32 * u + 0.069 * sin(clock * 10.0)
		var rise: float = smoothstep(0.0, 0.25, u)
		_form(Form.POD, start, 0.24, 34.0 * ratio * rise, Vector3(0, clock * 0.7, 0.26 * sin(clock * 2.8)))
		_spark(Sprite.HAZE, start, 0.28, 44.0, tint, u * 0.71)
		_spark(Sprite.GLINT, start, 0.49, 18.0 + u * 7.0, tint, 0.44 + u * 0.51)
		return
	if warm:
		_zone(start, end, field.radius, style, tint, u, true, 0.27 + 0.46 * u, field.inner_radius)
		if end == start:
			for i: int in 5:
				var pos: Vector2 = start + Vector2.from_angle(2.4 * i + u * 0.52) * field.radius * (1.0 - u)
				_spark(Sprite.GLINT, pos, 0.14 + (1.0 - u) * 0.26, 13.0, tint, u)
		return
	_zone(start, end, field.radius * 1.12, style, tint, u, false, 1.0, field.inner_radius)
	var amount: int = 14 if field.radius > 58.0 else 8
	if style == Ground.ACID:
		amount = 7 if field.radius > 58.0 else 4
	var mid: Vector2 = (start + end) * 0.5
	var shard: bool = art in [Art.PINS, Art.AMBER]
	for i: int in amount:
		var ratio: float = fposmod(i * 0.618 + mid.y * 0.019, 1.0)
		var angle: float = i * 2.40 + mid.x * 0.12 + ratio * 0.7
		var point: Vector2 = start.lerp(end, ratio)
		var dist: float = lerpf(field.inner_radius, field.radius, (0.25 + 0.86 * u) * (0.26 + 0.75 * ratio))
		var pos: Vector2 = point + Vector2.from_angle(angle) * dist
		var y: float = 0.13 + sin(PI * pow(u, 0.77)) * (0.23 + ratio * 0.67)
		if style == Ground.WAVE:
			if i % 3 == 0:
				_plume(pos, 0.10, field.radius * 1.37, Color("#947861"), 0.59 * sin(PI * u), u, angle)
			else:
				var drag: Vector2 = pos.lerp(end, u * 0.43) if field.gather else pos
				var debris: Sprite = Sprite.CHIP if i % 3 == 1 else Sprite.STREAK
				_spark(debris, drag, y * 0.62, 6.0 + 5.0 * ratio, tint, 1.0 - u * u, angle + u * 3.4, 1.54)
			continue
		if style == Ground.CRACK:
			if i % 5 == 0:
				var flight: float = minf(1.0, u * (1.34 - 0.34 * ratio))
				var lift: float = 4.0 * flight * (1.0 - flight) * (0.18 + 0.34 * ratio)
				var spin: float = flight * (1.9 + ratio * 3.2)
				var size: float = (10.0 + 15.0 * ratio) * (1.0 - smoothstep(0.67, 1.0, u))
				_form(Form.ROCK, pos, lift + 0.055, size, Vector3(angle + spin, angle, spin * 0.57))
				_plume(pos, 0.09, field.radius * 0.98, Color("#907561"), 0.53 * sin(u * PI), u, angle)
			elif i % 2 == 0:
				_spark(Sprite.CHIP, pos, y, (9.0 + ratio * 6.0) * (1.0 - u * u), Color("#85674e"), 0.96, angle + 4.2 * u, 1.33)
			else:
				_spark(Sprite.STREAK, pos, y * 0.71, 6.0, COLORS[Art.RAM], 1.0 - u * u, -angle + PI * 0.5, 2.7 - u)
			continue
		if style == Ground.ACID and i % 3 == 0:
			_plume(pos, 0.09, field.radius, tint, 0.48 * sin(u * PI), u, angle)
		if style == Ground.ACID and start != end:
			var dir: Vector2 = start.direction_to(end)
			var lateral: float = ratio * 1.54 - 0.77
			var crest: Vector2 = start.lerp(end, 1.0 - (1.0 - u) * (1.0 - u))
			crest += (dir.orthogonal() * lateral - dir * lateral * lateral * 0.73) * field.radius
			_spark(Sprite.BUBBLE, crest, y * 0.63, 12.0 + ratio * 8.0, tint, 0.96 * (1.0 - u * u))
			continue
		var type: Sprite = Sprite.STREAK if shard else (Sprite.BUBBLE if i % 3 == 0 else Sprite.LEAF)
		_spark(type, pos, y, (5.0 + 7.0 * ratio) * (1.0 - u * 0.46), tint, 0.79 * (1.0 - u * u), angle + u, 2.45 if shard else 1.0)
	_spark(Sprite.HAZE, mid, 0.16, field.radius * 1.18, tint, 0.37 * (1.0 - smoothstep(0.0, 0.46, u)))


func _thicket(at: Vector2, radius: float, phase: float, warm: bool) -> void:
	var age: float = phase * 0.25 if warm else 0.25 + phase * 0.75
	var fade: float = smoothstep(0.0, 0.31, age) * (1.0 - smoothstep(0.61, 1.0, age))
	var count: int = clampi(ceili(radius * 0.13), 5, 10)
	_zone(at, at, radius, Ground.ROOTS, COLORS[Art.BRIAR], age, warm, fade * 0.57)
	for i: int in count:
		var angle: float = TAU * i / count + at.y * 0.14
		var position_2d: Vector2 = at + Vector2.from_angle(angle) * radius * (0.44 + 0.27 * sin(i * 2.40 + 0.5))
		var growth: float = fade * (24.0 + 13.0 * sin(i * 4.26) + radius * 0.21)
		_form(Form.BRAMBLE, position_2d, 0.01, growth, Vector3(0.12 * sin(i), -angle, 0.24 * age))
		_spark(Sprite.LEAF, position_2d, growth * SCALE + 0.28 * age, 7.0, COLORS[Art.BRIAR], fade, angle + age * 4.3)


func _dash_burst(event: Effects.Pulse, u: float, phase: float) -> void:
	var tint: Color = COLORS[event.art]
	var veil: bool = event.art == Art.SLIP
	var steel: bool = event.art == Art.ADVANCE
	var axis: Vector2 = event.start.direction_to(event.end)
	var rush: float = 1.0 - pow(1.0 - u, 3.0)
	var fade: float = 1.0 - smoothstep(0.13, 1.0, u)
	for i: int in (15 if veil else 12):
		var angle: float = phase + 2.4 * i
		var dir: Vector2 = Vector2.from_angle(angle)
		var amount: float = 0.46 + fposmod(i * 0.381, 0.73)
		var at: Vector2 = event.start + (dir - axis * 0.38) * event.size * amount * rush
		var y: float = 0.05 + sin(u * PI) * (0.13 + amount * 0.38)
		if veil and i % 2 == 0:
			_plume(at, 0.13 + 0.29 * amount, 60.0 + amount * 20.0, Color("#251a29"), 0.93 * fade, u, angle)
		elif steel:
			_spark(Sprite.STREAK, at, y, 4.9, tint, fade, phase - dir.angle() + u, 2.73)
		else:
			_spark(Sprite.LEAF, at, y + u * 0.41, 9.0, tint, fade, angle + u * 5.2, 1.57)
	if not veil:
		_plume(event.start, 0.06, 67.0, Color("#715339") if steel else Color("#404832"), fade * 0.73, u, phase)


func _burst(event: Effects.Pulse) -> void:
	var u: float = event.age / event.life
	var fade: float = 1.0 - u * u
	var kick: float = 1.0 - pow(1.0 - u, 2.5)
	var tint: Color = COLORS[event.art]
	var start: Vector2 = event.start
	var end: Vector2 = event.end
	var radius: float = event.size
	var phase: float = event.seed * 2.4
	match event.art:
		Art.FAN:
			var open: float = smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.81, 1.0, u))
			var heading: float = start.direction_to(end).angle()
			for i: int in 11:
				var yaw: float = heading + (i - 5) * 0.275 * open
				var at: Vector2 = focus + Vector2.from_angle(yaw) * radius
				_spark(Sprite.STREAK, at, 0.37 + 0.45 * cos((i - 5) * 0.275), 4.7, tint, open, -yaw, 3.2)
				_spark(Sprite.GLINT, at, 0.51 + 0.45 * cos((i - 5) * 0.275), 8.0, tint, open * 0.91)
		Art.BELLS:
			_zone(start, start, radius * kick, Ground.WAVE, tint, u, false, fade)
			for i: int in 12:
				var yaw: float = phase + TAU * i / 12.0
				var at: Vector2 = start + Vector2.from_angle(yaw) * radius * kick
				_spark(Sprite.GLINT, at, 0.24 + 0.31 * sin(PI * u), 10.0, tint, fade * 0.85)
		Art.HUNT, Art.ADVANCE, Art.SLIP:
			_dash_burst(event, u, phase)
		Art.BRIAR, Art.CLAW, Art.COURT, Art.FURY, Art.CUT, Art.EXPOSE:
			var nature: bool = event.art in [Art.BRIAR, Art.CLAW]
			var center: Vector2 = end
			if not nature:
				_spark(Sprite.GLINT, center, 0.49, 36.0 if event.art in [Art.FURY, Art.EXPOSE] else 22.0, tint, 1.0 - smoothstep(0.0, 0.43, u), phase)
			for i: int in 6:
				var a: float = phase + 2.40 * i
				var p: Vector2 = center + Vector2.from_angle(a) * kick * (14.0 + 4.0 * i)
				_spark(Sprite.LEAF if nature else Sprite.STREAK, p, 0.42 + 0.37 * sin(PI * u), 6.0, tint, fade * 0.74, a + u, 1.8)
		Art.LEECH:
			var side: Vector2 = start.direction_to(focus).orthogonal()
			for i: int in 10:
				var step: float = maxf(0.0, u - i * 0.033)
				var arch: float = sin(step * PI)
				var at: Vector2 = start.lerp(focus, step) + side * arch * (18.0 * sin(phase) + 6.0 * sin(step * TAU))
				var strength: float = (1.0 - i * 0.09) * (1.0 - smoothstep(0.74, 1.0, u))
				var y: float = 0.46 + arch * 0.65
				_spark(Sprite.BUBBLE, at, y, radius * (1.35 - i * 0.087), tint, strength)
				if i % 3 == 0:
					_plume(at, y - 0.11, 33.0, Color("#832738"), 0.76 * strength, step, phase + i)
			_spark(Sprite.GLINT, focus, 0.64, 34.0, tint, smoothstep(0.67, 0.89, u) * fade * 3.0)
		Art.VENOM, Art.RETORT, Art.SLUDGE:
			var normal: Vector2 = start.direction_to(end).orthogonal()
			for i: int in 8:
				var step: float = maxf(0.0, u - i * 0.037)
				var arc: float = sin(step * PI)
				var at: Vector2 = start.lerp(end, step) + normal * arc * sin(phase) * 26.0
				var y: float = 0.45 + arc * (0.78 if event.art == Art.RETORT else 0.44)
				if i == 0:
					_spark(Sprite.GLINT, at, y, radius * 1.36, tint, fade)
				elif i % 2:
					_spark(Sprite.BUBBLE, at, y, radius * (0.88 - i * 0.07), tint, fade)
				else:
					_plume(at, y - 0.08, radius * 1.65, tint, (0.52 - i * 0.05) * fade, u, phase + i)
		Art.BOLT, Art.BREAK, Art.VORTEX, Art.THORN:
			_spark(Sprite.GLINT, end, 0.54, radius * 1.6, tint, 1.0 - smoothstep(0.07, 0.48, u))
			for i: int in 5:
				var at: Vector2 = end + Vector2.from_angle(phase + i * 2.40) * kick * 24.0
				_spark(Sprite.CHIP if event.art == Art.BREAK else Sprite.LEAF, at, 0.32 + sin(u * PI) * (0.25 + i * 0.11), 8.5, tint, fade, phase + i + u * 3.7, 1.84)
		Art.HOOK, Art.FEATHER, Art.VOLLEY, Art.GUARD, Art.SHADE:
			var direction: Vector2 = start.direction_to(end)
			var hook: bool = event.art == Art.HOOK
			if event.art == Art.SHADE and start == end:
				_zone(start, start, radius, Ground.WHIRL, tint, u, false)
			for i: int in 8:
				var spread: float = (i - 3.5) * 0.20
				var offset: Vector2 = direction.rotated(spread) * start.distance_to(end) * kick
				if hook:
					offset = (end - start) * kick + direction.orthogonal() * sin(u * PI) * spread * 15.0
				var at: Vector2 = start + offset + Vector2.from_angle(phase + 2.4 * i) * 7.0
				var lift: float = 0.0
				if event.art == Art.FEATHER:
					at += Vector2(volley_offset.x, volley_offset.z) / SCALE
					lift = volley_offset.y * (1.0 - kick)
				if event.art == Art.SHADE and i % 2 == 0:
					_plume(at + Vector2.from_angle(phase + i * 2.4) * kick * 32.0, 0.12, radius * 1.65, Color("#1c1820"), 0.78 * fade, u, phase + i)
					continue
				_spark(Sprite.LEAF, at, 0.32 + lift + (0.24 + i * 0.065) * sin(PI * u), 6.4, tint, fade, -direction.angle() + PI * 0.5 - spread, 2.46)
		_:
			var style: Ground = Ground.WAVE
			if event.art in [Art.SPORES, Art.BOIL]:
				style = Ground.ACID
			elif event.art == Art.ROOTS:
				style = Ground.ROOTS
			elif event.art in [Art.AMBER, Art.ICE]:
				style = Ground.SIGIL
			_zone(start, start, radius * 1.14, style, tint, u, false)
			var glass: bool = event.art in [Art.GLASS, Art.ICE]
			for i: int in (10 if style == Ground.ACID else 16):
				var angle: float = phase + 2.40 * i
				var part: float = fposmod(i * 0.62, 1.0)
				var pos: Vector2 = start + Vector2.from_angle(angle) * radius * (0.32 + 0.71 * part) * kick
				var h: float = sin(kick * PI) * (0.54 + 0.64 * part) + 0.12 + u * 0.40
				if glass and i % 2 == 0:
					_form(Form.QUARTZ, pos, h, (16.0 + 22.0 * part) * fade, Vector3(angle + 4.0 * u, angle, angle - 2.2 * u))
				var type: Sprite = Sprite.BUBBLE if style == Ground.ACID and i % 3 == 0 else Sprite.LEAF
				_spark(type, pos, h, 7.0 + 7.0 * part, tint, fade * 0.98, angle + u * 2.9, 1.0 if type == Sprite.BUBBLE else 1.65)
				if i % 3 == 0:
					_plume(pos, 0.12 + 0.22 * u, radius * 0.69, tint, (0.40 if style == Ground.ACID else 0.23) * fade, u, angle)
