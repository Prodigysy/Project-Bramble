shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float intensity = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float px = max(fwidth(r), 0.006);
	float pulse = 0.5 + 0.5 * sin(TIME * 2.4);
	float arc = (1.0 - smoothstep(0.008, 0.009 + px, abs(r - 0.70))) * smoothstep(0.03, 0.13, abs(p.x * p.y));
	float rim = (1.0 - smoothstep(0.002, 0.004 + px, abs(r - 0.79))) * smoothstep(0.58, 0.79, abs(p.x));
	float d = abs(abs(p.x) - 0.704) + abs(p.y) * 1.45;
	float gem = 1.0 - smoothstep(0.102, 0.109 + px, d);
	float glow = exp(-12.0 * abs(r - 0.70));
	float contact = (1.0 - smoothstep(0.22, 0.81, r)) * 0.35;
	vec3 ink = vec3(0.012, 0.024, 0.030);
	vec3 teal = vec3(0.32, 0.88, 0.76);
	vec3 enamel = mix(teal, vec3(1.0, 0.77, 0.38), max(gem, rim));
	ALBEDO = mix(ink, enamel, clamp(glow * 0.94 + arc + gem + rim, 0.0, 1.0));
	ALPHA = clamp(contact + intensity * (0.62 * arc + 0.58 * rim + gem + glow * (0.23 + pulse * 0.13)), 0.0, 1.0);
}
