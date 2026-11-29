shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 deep_color : source_color = vec4(0.13, 0.025, 0.27, 1.0);
uniform vec4 energy_color : source_color = vec4(0.48, 0.14, 0.75, 1.0);
uniform vec4 rim_color : source_color = vec4(0.75, 0.32, 1.0, 1.0);
uniform float flow_speed : hint_range(0.0, 2.0, 0.01) = 0.32;
uniform float opacity : hint_range(0.0, 1.0, 0.01) = 0.60;
uniform float glow_strength : hint_range(0.0, 6.0, 0.05) = 2.2;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float value_noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(cell);
    float b = hash21(cell + vec2(1.0, 0.0));
    float c = hash21(cell + vec2(0.0, 1.0));
    float d = hash21(cell + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float n = 0.0;
    float weight = 0.5;
    for (int i = 0; i < 4; i++) {
        n += weight * value_noise(p);
        p = p * 2.03 + vec2(17.2, 9.1);
        weight *= 0.5;
    }
    return n;
}

void fragment() {
    // The glTF UV is 1 at the floor and 0 at the arch's tip.
    vec2 uv = UV;
    vec2 p = vec2(uv.x * 3.0, (1.0 - uv.y) * 4.5);
    float time = TIME * flow_speed;
    float slow_clouds = fbm(p + vec2(0.12 * time, -0.48 * time));
    vec2 warp = vec2(slow_clouds * 1.15, -slow_clouds * 0.65);
    float fine_clouds = fbm(p * 1.7 + warp + vec2(-0.30 * time, 0.22 * time));
    float energy = smoothstep(0.22, 0.72, slow_clouds * 0.60 + fine_clouds * 0.55);
    float veins = pow(abs(sin((p.x + slow_clouds * 2.1 - time * 0.18) * 3.2)), 18.0);
    veins *= smoothstep(0.25, 0.8, fine_clouds) * 0.15;

    // U runs from one side of the opening to the other at every height.
    float side_distance = min(uv.x, 1.0 - uv.x);
    float side_glow = 1.0 - smoothstep(0.012, 0.075, side_distance);
    float floor_glow = 1.0 - smoothstep(0.0, 0.025, abs(1.0 - uv.y));
    float rim = clamp(max(side_glow, floor_glow), 0.0, 1.0);

    vec3 color = mix(deep_color.rgb, energy_color.rgb, clamp(energy + veins, 0.0, 1.0));
    ALBEDO = color;
    EMISSION = color * 0.55 + rim_color.rgb * rim * glow_strength;
    ALPHA = mix(opacity, 1.0, rim * 0.35);
}
