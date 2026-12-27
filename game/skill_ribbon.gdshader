shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

uniform float cue_time;
varying vec4 pigment;
varying vec3 stroke;

void vertex() {
	float form = INSTANCE_CUSTOM.x;
	float t = (cue_time - INSTANCE_CUSTOM.y) / max(INSTANCE_CUSTOM.z, 0.001);
	float curve = INSTANCE_CUSTOM.w;
	pigment = COLOR;
	float u = UV.x;
	float v = UV.y * 2.0 - 1.0;
	float progress = clamp(t, 0.0, 1.0);
	float ease = progress * (2.0 - progress);
	float reach = length(MODEL_MATRIX[0].xyz);
	float width = length(MODEL_MATRIX[1].xyz);
	vec3 forward = MODEL_MATRIX[0].xyz / max(0.001, reach);
	vec3 side = vec3(-forward.z, 0.0, forward.x);
	vec3 center = MODEL_MATRIX[3].xyz;
	float arch = 4.0 * u * (1.0 - u);
	float profile = 0.24 + 0.76 * arch;
	vec3 tangent = forward * reach + vec3(0.0, MODEL_MATRIX[2].y, 0.0);
	vec3 pos = center + tangent * u;
	float slope = 4.0 - 8.0 * u;
	if (form < 0.5) {
		pos += side * curve * arch;
		pos.y += 0.12 * arch;
		tangent += side * curve * slope;
		tangent.y += 0.12 * slope;
	} else if (form < 1.5) {
		pos += side * curve * arch;
		tangent += side * curve * slope;
		profile = 0.05 + min(4.5 * u, 1.25 * (1.0 - u));
		pos.y += 0.16 * ease;
	} else if (form < 4.5) {
		float angle = curve * (u + 0.14 * ease);
		float radius = 1.0;
		if (form > 3.5) {
			radius = 1.0 - 0.78 * u;
		} else if (form > 2.5) {
			radius = 0.22 + 0.78 * u;
		}
		vec3 radial = forward * cos(angle) + side * sin(angle);
		vec3 circumferential = side * cos(angle) - forward * sin(angle);
		float dr = form > 3.5 ? -0.78 : (form > 2.5 ? 0.78 : 0.0);
		tangent = (circumferential * radius * curve + radial * dr) * reach;
		tangent.y = slope * (0.09 + 0.20 * progress);
		pos = center + radial * reach * radius;
		pos.y += arch * (0.09 + 0.20 * progress);
	} else if (form < 5.5) {
		pos += side * sin(u * TAU * 2.0) * curve * arch;
		pos.y += 0.17 * arch;
		tangent += side * curve * (slope * sin(u * TAU * 2.0) + TAU * 2.0 * arch * cos(u * TAU * 2.0));
		tangent.y += 0.17 * slope;
	} else if (form < 6.5) {
		pos += side * curve * arch;
		pos.y += (0.55 + width) * arch;
		tangent += side * curve * slope;
		tangent.y += (0.55 + width) * slope;
		profile = 0.20 + 0.80 * u;
	} else if (form < 7.5) {
		pos.y += curve * (1.0 - u);
		tangent.y -= curve;
		profile = 0.07 + min(4.0 * u, 1.4 * (1.0 - u));
	} else {
		float step_index = u * 16.0;
		float shift = mix(fract(floor(step_index) * 0.618), fract((floor(step_index) + 1.0) * 0.618), fract(step_index));
		pos += side * curve * arch * (shift - 0.5) * 2.0;
	}
	vec3 across = cross(tangent, INV_VIEW_MATRIX[2].xyz);
	pos += across / max(length(across), 0.001) * width * profile * v;
	stroke = vec3(u, t, form);
	VERTEX = t < 0.0 || t >= 1.0 ? center : pos;
}

void fragment() {
	float u = stroke.x;
	float t = stroke.y;
	float v = abs(UV.y * 2.0 - 1.0);
	float head = t * 2.65 + 0.12;
	float front = 1.0 - smoothstep(head - 0.20, head, u);
	float tail = smoothstep(t * 1.7 - 0.86, t * 1.7 - 0.30, u);
	float fade = (1.0 - smoothstep(0.42, 1.0, t)) * front * tail;
	float edge = clamp(fwidth(UV.y) * 0.78, 0.045, 0.35);
	float core = 1.0 - smoothstep(0.06, 0.17 + edge, v);
	float halo = pow(max(1.0 - v, 0.0), 2.0);
	float hot = 1.0 - smoothstep(0.05, 0.36, abs(head - u - 0.19));
	float ridge = 0.0;
	if (stroke.z > 0.5 && stroke.z < 1.5) {
		ridge = (1.0 - smoothstep(0.26, 0.47 + edge, v)) * 0.44;
	}
	vec3 light = mix(pigment.rgb, vec3(1.0, 0.96, 0.82), core * (0.24 + 0.56 * hot));
	ALBEDO = light;
	ALPHA = clamp(core * 0.58 + halo * 0.72 + ridge, 0.0, 1.0) * fade * pigment.a * smoothstep(0.0, 0.09, u) * (1.0 - smoothstep(0.91, 1.0, u));
}
