extends MultiMeshInstance3D

const Build = preload("res://game/class_build.gd")
const Cues = preload("res://game/skill_cues.gd")
const Branch = Build.Branch
const Fusion = Build.Fusion
const AMBER: Color = Color("#ffb453")
const IVORY: Color = Color("#ffebc4")
const SHADE: Color = Color("#be8afb")
const STEEL: Color = Color("#bce5ef")
const COPPER: Color = Color("#ec8650")
const LIME: Color = Color("#bbdf59")
const MINT: Color = Color("#56e2b2")
const VENOM: Color = Color("#df9ada")
const PIECES_PER_CUE: int = 16

enum Form { RIBBON, BLADE, ARC, UNFURL, COIL, BRAID, LEAP, SPIRE, CRACK }

var ink: ShaderMaterial = ShaderMaterial.new()
var source: Cues
var revision: int = -1
var epoch: float = 0.0
var surface: Callable
var unit: float
var count: int = 0
var start: float
var duration: float
var strength: float


func _ready() -> void:
	ink.shader = preload("res://game/skill_ribbon.gdshader")
	ink.render_priority = 2
	var strip: PlaneMesh = PlaneMesh.new()
	strip.size = Vector2.ONE
	strip.subdivide_width = 31
	strip.material = ink
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = strip
	multimesh.instance_count = Cues.MAX_ACTIVE * PIECES_PER_CUE
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 8.0


func sync(cues: Cues, project: Callable, world_scale: float) -> void:
	if source != cues or revision != cues.revision:
		source = cues
		revision = cues.revision
		epoch = floorf(cues.clock)
		surface = project
		unit = world_scale
		count = 0
		for cue: Cues.Cue in cues.active:
			start = cue.start - epoch
			duration = cue.duration
			var heading: Vector2 = cue.origin.direction_to(cue.end)
			if heading.is_zero_approx():
				heading = Vector2.RIGHT
			if cue.fusion == Fusion.NONE:
				strength = 0.68
				_branch(cue.branch, cue.origin, cue.end, heading, cue.radius)
			else:
				strength = 0.96
				_fusion(cue.fusion, cue.origin, cue.end, heading, cue.radius, cue.other)
		multimesh.visible_instance_count = count
	if count > 0:
		ink.set_shader_parameter(&"cue_time", cues.clock - epoch)


func _stroke(form: Form, point: Vector2, vector: Vector2, tint: Color, width: float, curve: float = 0.0, height: float = 0.30, delay: float = 0.0) -> void:
	if count >= multimesh.instance_count or vector.length_squared() < 1.0:
		return
	var position_3d: Vector3 = surface.call(point, height)
	var forward: Vector3 = Vector3(vector.x, 0.0, vector.y) * unit
	var side: Vector3 = Vector3(-forward.z, 0.0, forward.x).normalized()
	var circular: bool = form >= Form.ARC and form <= Form.COIL
	if not circular:
		var finish: Vector3 = surface.call(point + vector, height)
		side.y = finish.y - position_3d.y
	var basis_3d: Basis = Basis(forward, Vector3.UP * width * unit, side)
	multimesh.set_instance_transform(count, Transform3D(basis_3d, position_3d))
	multimesh.set_instance_color(count, Color(tint, tint.a * strength))
	# Keep shader times relative to the last rebuild for half-float instance data.
	multimesh.set_instance_custom_data(count, Color(form, start + delay, duration - delay, curve if circular else curve * unit))
	count += 1


func _fan(point: Vector2, span: Vector2, rays: int, step: float, tint: Color, width: float, bend: float = 0.0, height: float = 0.56) -> void:
	for i: int in rays:
		var lane: float = i - (rays - 1) * 0.5
		var vector: Vector2 = span.rotated(lane * step)
		_stroke(Form.BLADE, point + vector * 0.16, vector * 0.84, tint, width, lane * bend, height, absf(lane) * 0.017)


func _whorl(form: Form, point: Vector2, span: Vector2, arms: int, sweep: float, tint: Color, width: float) -> void:
	for i: int in arms:
		_stroke(form, point, span.rotated(TAU * i / arms), tint, width, sweep, 0.23, (i % 2) * 0.04)


func _crown(point: Vector2, span: Vector2, spikes: int, tint: Color, height: float, inward: bool = false) -> void:
	for i: int in spikes:
		var vector: Vector2 = span.rotated(TAU * i / spikes)
		var offset: Vector2 = vector * (1.0 if inward else 0.45)
		_stroke(Form.SPIRE, point + offset, vector * (-0.55 if inward else 0.55), tint, 9.0, height * (1.0 if i % 2 == 0 else 0.68), 0.24, i * 0.012)


func _rails(form: Form, a: Vector2, b: Vector2, gap: float, tint: Color, width: float, curve: float = 0.0) -> void:
	var side: Vector2 = a.direction_to(b).orthogonal()
	for sign_value: float in [-1.0, 1.0]:
		_stroke(form, a + side * gap * sign_value, b - a, tint, width, curve * sign_value, 0.46)


func _branch(id: Build.Branch, a: Vector2, b: Vector2, d: Vector2, r: float) -> void:
	var span: Vector2 = d * r
	match id:
		Branch.FEATHER:
			_fan(a, span, 3, 0.23, IVORY, 6.0, 5.0, 0.84)
		Branch.AMBER:
			_crown(a, span, 5, AMBER, 41.0)
		Branch.SHADOW:
			_rails(Form.RIBBON, a, b, 5.0, SHADE, 8.0, 20.0)
		Branch.RICOCHET:
			if a.is_equal_approx(b):
				_stroke(Form.ARC, a, span, STEEL, 6.0, 5.40, 0.57)
			else:
				_stroke(Form.RIBBON, a, b - a, STEEL, 6.0, -minf(54.0, a.distance_to(b) * 0.24), 0.53)
		Branch.PINS:
			_crown(a, span, 4, IVORY, 32.0, true)
		Branch.HOOK:
			_stroke(Form.COIL, a, span.rotated(-0.88), COPPER, 11.0, 1.9, 0.51)
		Branch.SWORDS:
			_stroke(Form.ARC, a, span.rotated(-0.37), STEEL, 11.0, 1.05, 0.72)
		Branch.RAM:
			_stroke(Form.ARC, b, span.rotated(-1.35), COPPER, 14.0, 2.7)
		Branch.RIFT:
			for i: int in 3:
				_stroke(Form.CRACK, a, span.rotated(TAU * i / 3.0), AMBER, 8.0, 11.0, 0.19)
		Branch.STANCE:
			_whorl(Form.ARC, a, span, 3, 1.67, STEEL, 9.0)
		Branch.MYCELIUM:
			_whorl(Form.UNFURL, a, span, 3, 1.75, LIME, 6.0)
		Branch.STRIP:
			_stroke(Form.BRAID, a, b - a, MINT, 7.0, r * 0.48)
		Branch.RETORT:
			for i: int in 4:
				_stroke(Form.LEAP, a, span.rotated(TAU * i / 4.0), LIME, 7.0, 12.0)
		Branch.PLAGUE:
			_stroke(Form.LEAP, a, b - a, VENOM, 8.0, 16.0)
		Branch.SLUDGE:
			_whorl(Form.COIL, a, span, 3, 1.55, MINT, 10.0)


func _fusion(id: Build.Fusion, a: Vector2, b: Vector2, d: Vector2, r: float, other: Vector2) -> void:
	var span: Vector2 = d * r
	var side: Vector2 = d.orthogonal()
	match id:
		Fusion.NEEDLES:
			_fan(a, span, 5, 0.18, AMBER, 8.0)
			_stroke(Form.ARC, a, span.rotated(-0.60) * 0.56, IVORY, 6.0, 1.20, 0.54)
		Fusion.CROSSFIRE:
			_stroke(Form.RIBBON, a, b - a, SHADE, 10.0, -17.0, 0.68)
			_stroke(Form.RIBBON, other, b - other, IVORY, 9.0, 17.0, 0.68)
			_fan(b - span * 0.5, span, 3, 0.81, AMBER, 7.0, 0.0, 0.62)
		Fusion.FLANKS:
			_stroke(Form.BLADE, a, b - a, STEEL, 10.0, -r, 0.58)
			_stroke(Form.BLADE, a, (b - a) * 0.79, IVORY, 6.0, r * 0.52, 0.67, 0.06)
		Fusion.SCREEN:
			_stroke(Form.RIBBON, a, b - a, AMBER, 8.0)
			for i: int in 6:
				_stroke(Form.SPIRE, a.lerp(b, (i + 0.5) / 6.0) - side * r, side * r * 2.0, IVORY, 9.0, 48.0, 0.23, i * 0.021)
		Fusion.EXECUTION:
			_stroke(Form.RIBBON, a, b - a, SHADE, 9.0, 22.0, 0.61)
			for sign_value: float in [-1.0, 1.0]:
				_stroke(Form.SPIRE, b + side * r * sign_value, -side * r * 1.35 * sign_value, AMBER, 14.0, 88.0, 0.38, 0.08)
		Fusion.CLOSED_LOOP:
			if a.is_equal_approx(b):
				_whorl(Form.ARC, a, span, 2, 3.50, AMBER, 8.0)
			else:
				_stroke(Form.RIBBON, a, b - a, STEEL, 8.0, -r, 0.57)
				_stroke(Form.RIBBON, b, a - b, AMBER, 8.0, -r, 0.57, 0.16)
		Fusion.ANCHOR:
			_crown(a, span, 6, AMBER, 55.0, true)
			_whorl(Form.COIL, a, span, 2, 2.41, IVORY, 8.0)
		Fusion.CORRIDOR:
			_rails(Form.BLADE, a, b, r, SHADE, 12.0)
			_stroke(Form.RIBBON, b, a - b, STEEL, 7.0, 0.0, 0.55, 0.06)
		Fusion.SEAM:
			_rails(Form.BRAID, a, b, 0.0, SHADE, 8.0, r)
			if other.is_finite():
				_stroke(Form.BRAID, a, other - a, IVORY, 7.0, 14.0, 0.41, 0.11)
				_stroke(Form.BRAID, b, other - b, IVORY, 7.0, -14.0, 0.41, 0.11)
		Fusion.RELAY:
			_stroke(Form.LEAP, a, b - a, AMBER, 8.0, -12.0)
			_crown(b, span, 3, STEEL, 39.0)
		Fusion.REAPER:
			_whorl(Form.COIL, b, span, 3, 2.42, STEEL, 13.0)
			_stroke(Form.BLADE, a, b - a, COPPER, 12.0, 20.0, 0.60)
		Fusion.REVERSE_HOOK:
			_rails(Form.RIBBON, a, b, r * 0.6, COPPER, 11.0, r * 0.47)
			_whorl(Form.COIL, b, span, 2, 2.13, IVORY, 12.0)
		Fusion.JAWS:
			_crown(a, span, 8, COPPER, 58.0, true)
			_whorl(Form.COIL, a, span, 2, 1.32, AMBER, 14.0)
		Fusion.IRON_GRIP:
			for sign_value: float in [-1.0, 1.0]:
				_stroke(Form.COIL, b, side * r * sign_value, STEEL, 14.0, 2.06 * sign_value, 0.68)
				_stroke(Form.BLADE, b + side * r * sign_value, -side * r * sign_value, AMBER, 8.0, 0.0, 0.56, 0.11)
		Fusion.STEEL_CHARGE:
			_rails(Form.BLADE, a, b, r, STEEL, 15.0)
			_rails(Form.RIBBON, a, b, r * 0.75, IVORY, 6.0, 9.0)
		Fusion.MILL:
			_whorl(Form.UNFURL, a, span, 4, 1.82, STEEL, 12.0)
			_whorl(Form.ARC, a, span * 0.65, 2, -2.80, COPPER, 8.0)
		Fusion.BASTION:
			for i: int in 3:
				_stroke(Form.ARC, a.lerp(b, i * 0.30), span.rotated(-1.25), STEEL if i != 1 else AMBER, 11.0, 2.50, 0.34 + i * 0.24, i * 0.052)
		Fusion.FAULT:
			_stroke(Form.CRACK, a, b - a, COPPER, 13.0, r * 0.47)
			for i: int in 5:
				_stroke(Form.SPIRE, a.lerp(b, i * 0.24), side * r * (-1.0 if i % 2 else 1.0), AMBER, 10.0, 40.0, 0.24, i * 0.045)
		Fusion.SIEGE_RAM:
			_fan(a, span, 5, 0.27, COPPER, 13.0, 5.0)
			_stroke(Form.ARC, a, span.rotated(-0.86) * 0.62, IVORY, 11.0, 1.72, 0.59)
		Fusion.KEYSTONE:
			_rails(Form.CRACK, a, b, r * 0.50, AMBER, 8.0, 9.0)
			_stroke(Form.SPIRE, a, b - a, STEEL, 15.0, 56.0, 0.33, 0.08)
		Fusion.SPREAD:
			_rails(Form.BRAID, a, b, r * 0.6, LIME, 9.0, r * 0.45)
			_whorl(Form.UNFURL, b, span, 4, 1.43, MINT, 8.0)
		Fusion.BOIL:
			_whorl(Form.ARC, a, span, 3, 2.01, LIME, 11.0)
			for i: int in 6:
				var ray: Vector2 = span.rotated(TAU * i / 6.0)
				_stroke(Form.LEAP, a + ray * 0.4, ray * 1.20, MINT, 9.0, 14.0, 0.32, 0.14)
		Fusion.CARRIER:
			_crown(a, span, 5, MINT, 53.0)
			_whorl(Form.UNFURL, a, span, 2, 3.10, LIME, 9.0)
		Fusion.BOG:
			_whorl(Form.COIL, a, span, 5, 2.24, MINT, 10.0)
			_whorl(Form.ARC, a, span * 0.66, 2, -2.64, LIME, 7.0)
		Fusion.FUSE:
			_stroke(Form.CRACK, a, b - a, LIME, 12.0, 11.0)
			_stroke(Form.BRAID, a, b - a, IVORY, 7.0, 15.0, 0.34, 0.09)
		Fusion.QUARANTINE:
			_rails(Form.RIBBON, a, b, r, VENOM, 10.0)
			for i: int in 5:
				_stroke(Form.BLADE, a.lerp(b, (i + 0.5) / 5.0) - side * r, side * r * 2.0, LIME, 9.0, 8.0, 0.31, i * 0.03)
		Fusion.SURGE:
			for i: int in 3:
				_stroke(Form.ARC, a.lerp(b, 0.20 + i * 0.33), span.rotated(-1.45), MINT, 14.0, 2.90, 0.26, i * 0.072)
			_stroke(Form.LEAP, a, b - a, LIME, 10.0, 0.0)
		Fusion.LIVING_FLASK:
			_whorl(Form.UNFURL, a, span, 3, -2.38, VENOM, 11.0)
			_crown(a, span * 0.74, 3, LIME, 72.0)
		Fusion.PRESS:
			_whorl(Form.COIL, a, span, 6, 1.10, MINT, 9.0)
			_crown(a, span * 0.52, 4, IVORY, 61.0, true)
		Fusion.FEVER:
			if a.is_equal_approx(b):
				_whorl(Form.ARC, a, span, 3, -1.60, VENOM, 10.0)
			else:
				_stroke(Form.BRAID, a, b - a, VENOM, 10.0, 18.0, 0.52)
				_stroke(Form.LEAP, a, b - a, LIME, 8.0, -12.0, 0.52, 0.08)
			_crown(b, span * 0.60, 3, VENOM, 44.0)
