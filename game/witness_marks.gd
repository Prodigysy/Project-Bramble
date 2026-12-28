extends "res://game/skill_marks.gd"

const BARK: Color = Color("#d3ad70")
const LEAF: Color = Color("#8ddb87")
const WAX: Color = Color("#d777ab")


func _branch(id: Build.Branch, a: Vector2, b: Vector2, d: Vector2, r: float) -> void:
	var span: Vector2 = d * r
	match id:
		Branch.BRIAR:
			_stroke(Form.BRAID, a, b - a, LEAF, 7.0, 15.0, 0.63)
		Branch.FANG:
			_fan(a, span, 2, 0.49, IVORY, 8.0, -6.0)
		Branch.BARK:
			_whorl(Form.ARC, a, span, 4, 1.15, BARK, 11.0)
		Branch.TRACK:
			_stroke(Form.RIBBON, a, b - a, BARK, 7.0, -21.0, 0.25)
			_whorl(Form.ARC, b, span, 2, 2.26, LEAF, 6.0)
		Branch.THICKET:
			_crown(a, span, 4, LEAF, 36.0)
		Branch.TEMPER:
			_stroke(Form.BLADE, a, span, AMBER, 13.0, 11.0, 0.64)
		Branch.ARC:
			_stroke(Form.ARC, a, span.rotated(-1.32), STEEL, 9.0, 2.64, 0.59)
		Branch.FURY:
			_crown(a, span, 5, COPPER, 48.0, true)
		Branch.PARRY:
			_stroke(Form.ARC, a, span.rotated(-1.40), IVORY, 12.0, 2.80, 0.85)
		Branch.CADENCE:
			_whorl(Form.ARC, a, span * 0.55, 3, 1.38, AMBER, 7.0)
		Branch.PRECISION:
			_stroke(Form.SPIRE, b - span * 0.55, span, IVORY, 10.0, 64.0, 0.56)
		Branch.CROSSCUT:
			_stroke(Form.ARC, a, span.rotated(1.09), WAX, 10.0, -2.18, 0.58)
		Branch.VENOM:
			_whorl(Form.COIL, a, span, 3, 2.15, WAX, 8.0)
		Branch.VOW:
			_stroke(Form.LEAP, a, b - a, WAX, 8.0, 17.0, 0.55)
		Branch.VEIL:
			_rails(Form.RIBBON, a, b, 11.0, SHADE, 9.0, -18.0)
		_:
			super._branch(id, a, b, d, r)


func _fusion(id: Build.Fusion, a: Vector2, b: Vector2, d: Vector2, r: float, other: Vector2) -> void:
	var span: Vector2 = d * r
	var side: Vector2 = d.orthogonal()
	match id:
		Fusion.PACK:
			_stroke(Form.RIBBON, a, b - a, LEAF, 9.0, 15.0, 0.61)
			if other.is_finite():
				_stroke(Form.LEAP, other, b - other, BARK, 9.0, -13.0)
			_fan(b - span * 0.45, span, 3, 0.57, IVORY, 7.0)
		Fusion.OLD_GROWTH:
			_stroke(Form.BRAID, a, b - a, BARK, 10.0, 22.0)
			_whorl(Form.COIL, b, span, 3, -2.35, LEAF, 10.0)
		Fusion.SEEK:
			_rails(Form.RIBBON, a, b, 7.0, LEAF, 9.0, -21.0)
			_stroke(Form.BLADE, a, b - a, IVORY, 6.0, 0.0, 0.6, 0.06)
		Fusion.CANOPY:
			_crown(a, span, 5, LEAF, 49.0)
			_crown(a, span.rotated(PI / 5.0), 5, BARK, 35.0, true)
		Fusion.TWIN:
			for sign_value: float in [-1.0, 1.0]:
				_fan(a + side * 11.0 * sign_value, span.rotated(sign_value * 0.36), 2, 0.35, BARK if sign_value > 0 else IVORY, 9.0)
		Fusion.QUARRY:
			_fan(a, span, 3, 0.38, IVORY, 10.0, 12.0)
			_whorl(Form.COIL, b, span * 0.72, 2, 2.4, LEAF, 9.0)
		Fusion.BRISTLE:
			_crown(a, span, 7, LEAF, 39.0)
			_fan(a - span * 0.52, span, 3, 0.57, IVORY, 8.0)
		Fusion.HEARTH:
			_stroke(Form.LEAP, a, b - a, LEAF, 10.0, -18.0)
			_whorl(Form.UNFURL, b, span, 3, 2.60, BARK, 9.0)
		Fusion.RIND:
			_whorl(Form.ARC, a, span, 5, 1.15, BARK, 13.0)
			_crown(a, span, 5, LEAF, 42.0)
		Fusion.TRAIL:
			_whorl(Form.UNFURL, a, span, 4, 1.95, LEAF, 10.0)
			_fan(a - span * 0.35, span, 3, 0.75, BARK, 8.0)
		Fusion.DUSK:
			_whorl(Form.ARC, a, span, 2, 3.42, COPPER, 16.0)
			_whorl(Form.ARC, a, span * 0.82, 3, -2.14, IVORY, 8.0)
		Fusion.LION:
			_fan(a, span, 5, 0.35, AMBER, 13.0, -7.0)
			_crown(a, span * 0.57, 5, COPPER, 60.0, true)
		Fusion.REPLY:
			_rails(Form.BLADE, a, b, 18.0, STEEL, 11.0, -12.0)
			_stroke(Form.ARC, b, side * r, IVORY, 10.0, 3.14, 0.65, 0.11)
		Fusion.BEAT:
			_whorl(Form.ARC, a, span, 3, 1.92, AMBER, 11.0)
			_crown(a, span * 0.58, 3, IVORY, 67.0)
		Fusion.BREACH:
			_stroke(Form.BLADE, a, span, AMBER, 16.0, 0.0, 0.72)
			_stroke(Form.ARC, a, span.rotated(-1.03), STEEL, 13.0, 2.06, 0.49, 0.08)
		Fusion.GATE:
			_stroke(Form.ARC, a, span.rotated(-1.31), STEEL, 13.0, 2.62, 0.55)
			for i: int in 5:
				var ray: Vector2 = span.rotated((i - 2) * 0.49)
				_stroke(Form.SPIRE, a + ray * 0.74, ray * 0.22, IVORY, 8.0, 53.0)
		Fusion.DANCE:
			for i: int in 3:
				var sign_value: float = -1.0 if i == 1 else 1.0
				_stroke(Form.ARC, a, span.rotated(-1.24 * sign_value) * (1.0 - i * 0.16), COPPER if i == 1 else STEEL, 10.0, 2.48 * sign_value, 0.38 + i * 0.20, i * 0.073)
		Fusion.TORCH:
			_whorl(Form.COIL, a, span, 3, 1.61, COPPER, 11.0)
			_stroke(Form.LEAP, a, b - a, AMBER, 10.0, 7.0)
		Fusion.BANNER:
			for i: int in 3:
				_stroke(Form.BLADE, a + side * (i - 1) * 17.0, span * (1.0 if i == 1 else 0.77), IVORY if i == 1 else AMBER, 10.0, 12.0, 0.66, i * 0.044)
		Fusion.CHIME:
			for i: int in 2:
				_stroke(Form.ARC, a, span.rotated(-1.35) * (1.0 - i * 0.37), STEEL if i == 0 else AMBER, 10.0, 2.70, 0.28, 0.10 * i)
			_stroke(Form.RIBBON, b, a - b, IVORY, 7.0, 13.0)
		Fusion.SHEARS:
			for sign_value: float in [-1.0, 1.0]:
				_stroke(Form.BLADE, a + side * r * 0.38 * sign_value, span - side * r * 0.84 * sign_value, WAX if sign_value > 0 else IVORY, 13.0, 0.0, 0.66)
		Fusion.BRAND:
			_whorl(Form.COIL, a, span, 3, 2.40, WAX, 10.0)
			_whorl(Form.UNFURL, a, span.rotated(PI / 3.0), 3, -1.90, SHADE, 8.0)
		Fusion.OATH:
			_stroke(Form.LEAP, a, b - a, WAX, 10.0, 22.0, 0.53)
			_crown(b, span, 4, IVORY, 51.0, true)
		Fusion.MIST:
			_rails(Form.BRAID, a, b, 10.0, SHADE, 11.0, 19.0)
			_stroke(Form.SPIRE, b - span * 0.42, span, IVORY, 11.0, 65.0, 0.47, 0.07)
		Fusion.CANDLE:
			_whorl(Form.ARC, a, span, 4, 1.48, WAX, 9.0)
			_crown(a, span * 0.63, 4, SHADE, 76.0)
		Fusion.RITUAL:
			_whorl(Form.UNFURL, a, span, 6, 1.23, WAX, 11.0)
			_whorl(Form.ARC, a, span * 0.74, 3, -1.86, IVORY, 7.0)
		Fusion.MIRAGE:
			_whorl(Form.ARC, a, span, 3, -2.22, SHADE, 13.0)
			_whorl(Form.COIL, a, span * 0.82, 3, 2.72, WAX, 10.0)
		Fusion.TITHE:
			_whorl(Form.COIL, a, span, 2, 3.25, SHADE, 9.0)
			_stroke(Form.BRAID, a, b - a, WAX, 9.0, 13.0, 0.55, 0.06)
		Fusion.WICK:
			_rails(Form.BRAID, a, b, r * 0.5, WAX, 9.0, -11.0)
			for i: int in 4:
				_stroke(Form.SPIRE, a.lerp(b, (i + 0.5) * 0.25), side * 14.0, SHADE, 9.0, 44.0, 0.21, i * 0.045)
		Fusion.PARDON:
			_stroke(Form.RIBBON, a, b - a, IVORY, 8.0, 20.0)
			_whorl(Form.UNFURL, b, span, 2, -3.1, SHADE, 11.0)
		_:
			super._fusion(id, a, b, d, r, other)
