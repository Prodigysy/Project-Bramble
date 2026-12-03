shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform vec4 amber : source_color = vec4(0.95, 0.67, 0.32, 1.0);

void fragment() {
    vec3 surface_normal = normalize(NORMAL);
    vec3 world_up_in_view = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
    float shell = smoothstep(0.2, 0.9, dot(surface_normal, world_up_in_view));
    float edge = 1.0 - clamp(dot(surface_normal, VIEW), 0.0, 1.0);
    ALBEDO = amber.rgb;
    ALPHA = shell * 0.40 + edge * edge * 0.14;
}
