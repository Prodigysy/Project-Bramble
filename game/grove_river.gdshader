shader_type spatial;
render_mode unshaded;

uniform vec2 banks;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float near_bank = min(world.x - banks.x, banks.y - world.x);
	float shoal = 1.0 - smoothstep(0.05, 0.68, near_bank + sin(world.y * 3.2) * 0.13);
	float bridge = min(abs(world.y - 10.68), abs(world.y - 19.54));
	float current = world.y - TIME * 0.48;
	float stream = sin(world.x * 17.0 + current * 4.2 + sin(current * 2.8 - world.x) * 2.3);
	float cross = sin(world.x * 29.0 - current * 7.3 + sin(current * 6.4) * 2.1);
	float ripples = smoothstep(0.46, 0.93, stream * 0.73 + cross * 0.27);
	float broken = smoothstep(0.26, 0.76, 0.5 + 0.5 * sin(world.x * 8.6 - current * 13.0));
	vec3 water = mix(vec3(0.073, 0.149, 0.189), vec3(0.085, 0.173, 0.205), shoal * 0.77);
	water += vec3(0.12, 0.29, 0.40) * ripples * broken * (0.041 + shoal * 0.10);
	water *= 0.75 + 0.25 * smoothstep(-0.02, 0.26, near_bank);
	float mirror = sin(world.y * 41.0 + stream * 3.0 + TIME) + cross * 0.8;
	float leaves = smoothstep(-0.2, 0.93, sin(world.y * 3.74 + stream * 0.4) * cos(world.x * 4.64 + cross * 0.54));
	float foam = 1.0 - smoothstep(0.0, 0.26, abs(near_bank - 0.16 + 0.105 * stream + 0.12 * sin(world.y * 6.0)));
	foam += (1.0 - smoothstep(0.0, 0.38, abs(bridge - 1.06 + cross * 0.091))) * smoothstep(0.4, 1.0, broken);
	water *= (1.0 - leaves * 0.37) * (0.61 + 0.39 * smoothstep(0.92, 1.62, bridge));
	water += vec3(0.31, 0.45, 0.46) * foam * (0.25 + 0.50 * broken);
	water += vec3(0.35, 0.51, 0.64) * smoothstep(1.17, 1.78, mirror) * (0.07 + 0.24 * broken);
	ALBEDO = water;
}
