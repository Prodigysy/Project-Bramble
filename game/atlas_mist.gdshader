shader_type canvas_item;
render_mode unshaded;
uniform vec2 revealed[10];
uniform int count;

float hash2(vec2 uv) {
    vec3 p = fract(uv.xyx * vec3(0.1031,0.1030,0.0973));
    p += dot(p, p.yzx + 33.33);
    return fract((p.x+p.y)*p.z);
}
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
        mix(hash2(i+vec2(0,1)),hash2(i+vec2(1)),f.x),f.y);
}
void fragment() {
    vec2 p = UV * vec2(1280.0,720.0);
    float d = distance(p,vec2(640.0,354.0)) - 223.0;
    for (int i=0;i<count;i++) {
        d = min(d, distance(p,revealed[i])-155.0);
    }
    vec2 wind = vec2(0.024,-0.016)*TIME;
    vec2 q = p*0.012+wind;
    float n = noise(q) * 0.53 + noise(q * 2.4 - wind) * 0.28 + noise(q * 5.2) * 0.13 + noise(q * 11.0) * 0.06;
    float veil = smoothstep(-90.0, 68.0, d + (n-0.5)*168.0);
    float mist = smoothstep(0.27,0.82,n);
    vec3 fog = mix(vec3(0.019,0.049,0.067),vec3(0.26,0.33,0.37),mist);
    COLOR = vec4(mix(texture(TEXTURE,UV).rgb, fog, veil*0.965),1.0);
}
