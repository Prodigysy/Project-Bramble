shader_type spatial;
render_mode cull_disabled;

uniform sampler2D surface : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D hot : source_color, hint_default_black, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 hero = vec3(-1000.0);
uniform float gloss = 0.5;
uniform float metal = 0.0;
uniform float fire = 0.0;
uniform float glint = 0.0;
uniform float flash = 0.0;
uniform float fade = 0.0;
uniform float cutaway = 1.0;
uniform vec2 clearance = vec2(0.69, 2.1);
uniform int mechanism = 0;
uniform float angle = 0.0;
uniform float local_light = 0.0;
uniform vec3 edge : source_color = vec3(1.0,0.54,0.19);
varying vec3 hero_view;
varying float height;

void vertex() {
	if (mechanism != 0) {
		float moving = smoothstep(0.245,0.338,VERTEX.y);
		if (mechanism == 2) {
			moving = smoothstep(0.94,1.28,VERTEX.y);
		}
		if (mechanism == 3) {
			moving = smoothstep(0.79,1.47,VERTEX.y)*(1.0-smoothstep(0.68,0.93,abs(VERTEX.x)));
		}
		float a = angle * moving;
		mat2 spin = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		if (mechanism == 3) {
			VERTEX.yz = spin*(VERTEX.yz-vec2(1.47,0.0))+vec2(1.47,0.0);
			NORMAL.yz = spin*NORMAL.yz;
		} else {
			VERTEX.xz = spin*VERTEX.xz;
			NORMAL.xz = spin*NORMAL.xz;
		}
	}
	height = (MODEL_MATRIX * vec4(VERTEX,1.0)).y;
	hero_view = (VIEW_MATRIX * vec4(hero,1.0)).xyz;
}

void fragment() {
	vec3 delta = VERTEX - hero_view;
	float hide = fade;
	if (delta.z > -0.44 && height > 0.22) {
		float gap = length(delta.xy * vec2(1.075,0.87));
		hide = max(hide,(1.0-smoothstep(clearance.x,clearance.y,gap))*cutaway);
	}
	float grain = fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.0058388))));
	if (hide > grain) {
		discard;
	}
	vec3 ink = texture(surface,UV).rgb * tint.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float mask = clamp((max(ink.g-ink.r,ink.r-ink.b) - 0.185)*2.9,0.0,1.0);
	vec3 fringe = edge*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.75)*glint;
	vec3 bloom = texture(hot,UV).rgb * fire + fringe + ink*local_light*mask;
	ALBEDO = mix(ink,vec3(1.0,0.81,0.67),flash*0.68);
	float brass = smoothstep(0.068, 0.23, ink.r - ink.b) * smoothstep(0.022, 0.12, ink.g - ink.b);
	float polished = brass * smoothstep(0.079, 0.245, metal);
	float wear = smoothstep(0.09, 0.58, dot(ink, vec3(0.24, 0.65, 0.11)));
	ROUGHNESS = clamp(gloss + (0.50 - wear) * 0.13 - polished * 0.084, 0.23, 0.93);
	METALLIC = mix(metal, 0.59, polished);
	EMISSION = bloom + vec3(0.9,0.52,0.22)*flash*0.44 + ink*0.085;
}
