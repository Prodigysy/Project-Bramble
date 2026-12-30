shader_type spatial;
render_mode cull_disabled;

uniform sampler2D schist : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D blocks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 hero = vec3(-1000.0);
uniform vec3 abyss : source_color;
uniform float clock;
uniform float deep = 2.4;
varying vec3 world;
varying vec3 norm;
varying vec3 hero_view;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	norm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	hero_view = (VIEW_MATRIX * vec4(hero,1.0)).xyz;
}

void fragment() {
	vec3 delta = VERTEX - hero_view;
	if (delta.z > -0.46 && world.y > 0.39) {
		float gap = length(delta.xy*vec2(1.0,0.87));
		if (gap < 1.86 && smoothstep(0.63,1.86,gap) < fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.0058388))))) {
			discard;
		}
	}
	vec2 uv = abs(norm.y)>0.68 ? world.xz : vec2(abs(norm.x)>0.69 ? world.z : world.x,world.y);
	float stone = texture(schist,uv*0.39).g;
	float brick = texture(blocks,uv*vec2(0.205,0.295)).g;
	float grain = texture(noise_tex,uv*0.987).r;
	float glow = clamp(1.0-COLOR.a,0.0,1.0);
	float bronze = smoothstep(0.03,0.33,COLOR.r - COLOR.b);
	float mixin = smoothstep(0.0,0.28,-world.y);
	float wet = smoothstep(deep-0.7,deep+0.12,-world.y);
	vec3 base = COLOR.rgb * (0.50 + mix(stone,brick,mixin)*0.82 + 0.31*grain);
	base *= 0.90+0.13*max(0.0,norm.y);
	base = mix(base,COLOR.rgb,glow);
	base = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.0)),vec3(2.2));
	ALBEDO = base * (1.0-wet);
	ROUGHNESS = clamp(0.78 - bronze*0.29 - glow*0.43 + grain*0.095,0.18,1.0);
	METALLIC = bronze*0.38;
	EMISSION = abyss.rgb*wet + base*glow*(0.84+0.082*sin(4.5*clock+world.x+world.y));
}
