shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 footprint = vec2(1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float cuts = 3.0;
uniform bool ranged = false;
#include "res://game/strike_trace.gdshaderinc"

void fragment() {
	vec4 trace = strike_trace(UV, footprint, progress, ranged, cuts);
	ALBEDO = trace.rgb;
	ALPHA = trace.a;
}
