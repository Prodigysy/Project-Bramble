shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 ink : source_color;
uniform vec4 animation;
uniform vec4 shape;

varying vec2 tile;

float random(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.103, 0.097, 0.113));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(random(cell), random(cell + vec2(1, 0)), f.x),
		mix(random(cell + vec2(0, 1)), random(cell + vec2(1, 1)), f.x), f.y);
}

float stroke(float d, float width, float feather) {
	return 1.0 - smoothstep(width, width + feather, abs(d));
}

#include "res://game/skill_floor.gdshaderinc"

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += surface_lift(world);
	tile = VERTEX.xz;
}

void fragment() {
	float phase = animation.x;
	float t = animation.y;
	float seed = animation.z;
	float charging = animation.w;
	int style = int(shape.x + 0.5);
	float span = shape.y;
	float hole = shape.z;
	float opacity = shape.w;
	vec2 p = tile * vec2(1.0 + span, 1.0);
	vec2 q = vec2(p.x - clamp(p.x, -span, span), p.y);
	float d = length(q);
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float aa = max(0.006, fwidth(d));
	float bloom = 1.0 - smoothstep(0.04, 0.95, d);
	float life = 1.0 - smoothstep(0.32, 1.0, phase);
	float impact = (1.0 - charging) * (1.0 - smoothstep(0.06, 0.44, phase));
	float expansion = 1.0 - pow(1.0 - phase, 3.0);
	float ring = mix(0.50 + expansion * 0.39, 0.59 + phase * 0.22, charging);
	float base = 0.0;
	float fine = 0.0;
	float shine = 0.0;
	float n = cloud(p * 4.7 + seed);
	float detail = cloud(p * 13.0 - seed);
	float rough = n * 0.67 + detail * 0.33 - 0.50;
	float edge = 1.0 - smoothstep(0.79, 0.99, d - rough * 0.15);
	if (style == 0) {
		float grit = cloud(p * 34.0 + seed * 3.0);
		float offset = rough * (0.28 + 0.34 * d) + (grit - 0.5) * 0.045;
		float cut = sin(a * 3.0 + seed + offset * 3.0) * max(0.10, r);
		float split = sin(7.0 * a + seed + n * 2.4) * max(0.2, r);
		if (span > 0.02) {
			cut = (p.y - offset) * 0.55;
			split = sin(p.x * 5.0 + p.y * 3.8 + n * 2.1) * 0.33;
		}
		float branch = smoothstep(0.19, 0.51, n) * (1.0 - smoothstep(0.34, 0.85, d));
		float fissure = max(stroke(cut, 0.047, aa * 1.8), stroke(split, 0.027, aa) * branch);
		float cracks = max(stroke(cut, 0.009, aa * 1.32), stroke(split, 0.005, aa) * branch);
		float wake = 1.0 - smoothstep(0.43 + 0.46 * phase, 0.78 + 0.39 * phase, d + rough * 0.36);
		float heat = (0.42 + phase * 0.53 + impact * 0.81) * (0.55 + 0.67 * grit);
		base = wake * (0.18 + fissure * 0.96 + 0.37 * n);
		fine = (0.11 * detail + cracks * heat + 0.16 * fissure * grit) * wake;
		shine = cracks * heat * (0.57 + 0.57 * impact) * wake + 0.14 * impact * stroke(d + rough * 0.34 - ring, 0.013, 0.06);
	} else if (style == 1 && span > 0.02) {
		float travel = clamp((p.x + span) / (2.0 * span), 0.0, 1.0);
		float blade = p.y + sin(travel * PI) * (0.38 + rough * 0.16);
		float smear = stroke(blade, 0.08, 0.49) * (0.35 + detail * 0.57);
		float gouge = stroke(blade, 0.029, aa * 1.32);
		float chips = stroke(blade - 0.24 - rough * 0.33, 0.018, aa) * smoothstep(0.41, 0.74, n);
		base = smear * 0.92 + 0.23 * bloom;
		fine = (0.58 * gouge + chips * 0.78 + 0.26 * smear) * (0.48 + 0.50 * travel);
		shine = (gouge * 0.82 + chips * 0.72) * (0.48 + 0.42 * impact);
	} else if (style == 1) {
		float angle = a * 2.0 - t * 9.0 + seed - d * 6.0;
		float arc = fract(angle / TAU);
		float inner = fract(angle / TAU + 0.4);
		float curl = d + rough * 0.055 + 0.32 * impact * phase;
		float sweep = stroke(curl - 0.84 + 0.27 * arc, 0.012, aa * 1.6) * pow(arc, 1.5);
		float thread = stroke(curl - 0.63 + 0.36 * inner, 0.005, aa * 1.3) * inner * inner;
		float dust = smoothstep(0.18, 0.93, n * 0.6 + detail * 0.3 + sin(angle * 2.0) * 0.36);
		base = (0.23 + 0.37 * dust) * smoothstep(0.08, 0.53, d);
		fine = dust * 0.52 + 0.12 + impact * bloom * 0.52;
		shine = (sweep + thread) * (0.32 + detail * 0.62);
	} else if (style == 2) {
		float turbid = cloud(p * 3.4 + vec2(t * 0.25, -t * 0.42) + seed);
		float motes = cloud(p * 6.4 + turbid * 1.7 + t * 0.5);
		float radius = d + rough * 0.24 + (motes - 0.5) * 0.14;
		float foam = stroke(radius - ring, 0.012, aa * 1.4 + 0.040);
		float growth = 1.0 - smoothstep(ring - 0.23, ring + 0.14, radius);
		base = growth * (0.49 + turbid * 0.39);
		fine = (motes * 0.48 + 0.11 + impact * 0.15) * growth + foam * detail * 0.57;
		shine = foam * (0.17 + motes * 0.51) + smoothstep(0.71, 0.94, turbid) * growth * (0.32 + impact * 0.43);
		if (span > 0.02) {
			float front = mix(-span - 0.45, span + 0.66, 1.0 - (1.0 - phase) * (1.0 - phase));
			float bend = p.x - front + p.y * p.y * 0.73 + rough * 0.56;
			float foam_line = stroke(bend, 0.04, 0.14 + aa) * growth * (1.0 - charging);
			float scum = stroke(bend + 0.21 + detail * 0.23, 0.012, 0.08) * growth * (1.0 - charging);
			fine += foam_line * 0.52 + scum * 0.26;
			shine = shine * (0.38 + detail * 0.46) + foam_line * (0.25 + 0.53 * detail) + scum * 0.42;
		}
	} else if (style == 3) {
		float spin = a * 4.0 + seed + sin(t * 3.0) * 0.19;
		float flare = abs(sin(spin));
		float star = stroke(flare * max(r, 0.06), 0.005, aa * 1.25) * (1.0 - smoothstep(0.24, 0.91, r));
		float band = stroke(d + rough * 0.05 - ring, 0.006, aa) * smoothstep(0.42, 0.96, flare);
		if (span > 0.02) {
			star = stroke(d - rough * 0.13, 0.02, aa * 1.5);
			band = stroke(d - 0.65 + rough * 0.11, 0.008, aa) * smoothstep(0.24, 0.63, detail);
		}
		base = bloom * (0.66 + rough) + 0.31 * (star + band);
		fine = 0.16 * bloom + (band + star) * (0.47 + detail * 0.39);
		shine = (star * 0.61 + band * 0.57) * (0.55 + detail * 0.5) + impact * 0.31 * bloom;
	} else if (style == 4) {
		float branch = sin(a * 4.0 + d * 3.7 + seed + 0.87 * rough + 0.08 * sin(t * 3.0 + a * 2.0));
		float vine = abs(branch) * max(0.15, d);
		float twig = stroke(vine, 0.048 * (1.0 - d), aa * 1.45);
		float leaf = stroke(vine - 0.085, 0.012, aa * 1.35) * smoothstep(0.10, 0.84, sin(d * 41.0 + a * 4.0));
		base = (twig * 0.75 + bloom * (0.35 + n * 0.43)) * (0.60 + phase);
		fine = leaf * 0.84 + twig * 0.6 + n * 0.32;
		shine = (leaf * 0.86 + twig * 0.48) * (0.54 + 0.42 * sin(d * 9.0 - t * 5.0)) + impact * bloom * 0.45;
	} else if (span > 0.02) {
		float travel = clamp((p.x + span) / (2.0 * span), 0.0, 1.0);
		float track = p.y + rough * 0.16 + sin(travel * PI) * 0.12;
		float reach = 1.0 - smoothstep(span - 0.12, span + 0.72, abs(p.x) - rough * 0.56);
		float cut = abs(track) - (0.25 + 0.39 * sin(PI * travel));
		float grooves = stroke(cut, 0.022, aa * 1.7) + stroke(cut + 0.14, 0.010, aa) * detail;
		float gouge = stroke(cut, 0.12, 0.19) + stroke(track, 0.06, 0.23) * detail;
		float debris = smoothstep(0.39, 0.77, detail * 0.56 + n * 0.44);
		base = (0.21 * bloom + gouge * (0.67 + 0.25 * detail)) * reach;
		fine = (0.13 * bloom + 0.46 * grooves + 0.31 * debris) * reach;
		shine = grooves * (0.28 + debris * 0.60) * (0.51 + impact * 0.51) * reach;
	} else {
		float rad = d + rough * 0.18;
		float sweep = smoothstep(0.0, 0.83, sin(a * 5.0 + t * 1.3 + n * 3.2));
		float swash = stroke(rad - ring, 0.018, 0.063) * (0.32 + sweep * 0.68);
		base = bloom * (n * 0.5 + 0.32);
		fine = bloom * (n * 0.75 + 0.1) + swash * 0.61;
		shine = swash + impact * max(0.0, 0.57 - d);
	}
	float cutout = smoothstep(hole - 0.12, hole + 0.015, d);
	float fade = opacity * mix(life, 1.0, charging) * edge * cutout;
	vec3 dark = mix(vec3(0.048, 0.038, 0.046), ink.rgb, 0.075);
	vec3 mid = mix(dark, ink.rgb, clamp(fine, 0.0, 1.0));
	vec3 light = mix(ink.rgb, vec3(0.97, 0.88, 0.71), 0.21 + impact * 0.35);
	ALBEDO = mix(mid, light, smoothstep(0.16, 0.95, shine));
	ALPHA = clamp(fade * (base * 0.79 + fine * 0.41 + shine * 0.80), 0.0, 0.94);
}
