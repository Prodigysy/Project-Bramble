shader_type spatial;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D blocks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D contact_tex : repeat_disable, filter_linear_mipmap;
uniform vec2 field_span = vec2(176.4,144.2);
uniform vec4 areas[12];
uniform int count = 0;
uniform float span = 5.0;
uniform int region = 0;
uniform bool is_road = false;
uniform int deck = 0;
uniform float clock = 0.0;
uniform float charge = 0.0;
varying vec2 world;
varying vec2 along;

float band(float d, float width) {
	return 1.0 - smoothstep(width, width + 0.019, abs(d));
}

float seed(vec2 x) {
	vec3 v = fract(x.xyx * vec3(0.103, 0.113, 0.137));
	v += dot(v, v.yzx + 33.3);
	return fract((v.x + v.y) * v.z);
}

float drop(vec2 pos, float time) {
	vec2 cell = floor(pos);
	float rnd = seed(cell);
	vec2 local = fract(pos) - 0.5 + vec2(fract(27.5*rnd),fract(11.9*rnd)) * 0.37 - 0.185;
	float t = fract(time + rnd);
	return band(length(local)-t*0.326, 0.005) * (1.0-t) * step(0.55,rnd);
}

float motif(vec2 p, float radius, float angle, float size) {
	float r = size * 0.80;
	float ring = max(band(radius - r, 0.042),band(radius - r + 0.134,0.011));
	ring = max(ring, band(radius - r*0.64, 0.014));
	ring = max(ring, band(radius - r*0.23, 0.024));
	ring = max(ring, band(radius - r*0.18, 0.009));
	float ticks = abs(fract(angle * 15.278875 + 0.5)-0.5);
	ring = max(ring,band(ticks*r,0.23)*band(radius-r+0.235,0.083));
	float arms = region == 0 ? 8.0 : (region == 1 ? 6.0 : 12.0);
	float sector = TAU/arms;
	float a = mod(angle + 0.5*sector,sector)-0.5*sector;
	float tip = 0.82 - 0.19 * step(0.0,cos(angle * arms * 0.5));
	vec2 local = vec2(cos(a),sin(a))*radius;
	float boundary = local.x + abs(local.y)*(tip-0.155)*9.1;
	float star = max(band(boundary-tip*r, 0.048),band(local.y, 0.017)) * step(0.209*r,radius) * step(boundary,tip*r+0.048);
	star = max(star,step(0.0,a)*step(boundary,tip*r)*step(0.232*r,radius)*0.63);
	if (region == 1) {
		float loop = length(local-vec2(r*0.39,0.0));
		star = max(band(loop-r*0.38,0.034),band(loop-r*0.35,0.012));
		star = max(star,band(local.y,0.021)*band(radius-r*0.84,0.11*r));
	}
	if (region == 2) {
		float arc = length(p - vec2(size*0.22, -size*0.14));
		ring = max(ring,band(arc-size*0.57,0.014));
		star = max(star,1.0-smoothstep(0.055,0.08,length(local-vec2(0.55*r,0.0))));
	}
	return max(ring,star);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	along = UV;
}

void fragment() {
	int site = -1;
	vec2 p = along;
	float sector_size = span;
	float nearest = 100000.0;
	for (int i = 0; i < count; i++) {
		vec4 v = areas[i];
		vec2 delta = world - v.xy;
		float dist = dot(delta, delta);
		if (dist < nearest) {
			p = delta;
			nearest = dist;
			site = int(v.w);
			sector_size = v.z;
		}
	}
	float radius = length(p);
	float angle = atan(p.y,p.x+0.00001);
	float shade = texture(contact_tex, world / field_span).r;
	float cloud = texture(noise_tex, world * 0.082).r;
	float shadow = texture(noise_tex, world*0.019+vec2(clock*0.0021,0.0)).r;
	float patina = texture(noise_tex,world*vec2(0.041,0.073)+0.4).r;
	float grain = texture(noise_tex, world * 0.312).r;
	float fine = texture(noise_tex, world * 1.49).r;
	vec2 warp = vec2(grain,fine)-0.5;
	vec2 grid = (is_road ? p : world) + warp * 0.037;
	if (region == 2 && site >= 0) {
		grid = vec2(grid.x+grid.y,grid.x-grid.y)*0.707107;
	}
	grid *= region == 1 ? vec2(0.77,0.85) : vec2(0.89,0.98);
	grid.x += region == 0 ? mod(floor(grid.y),2.0)*0.5 : 0.0;
	vec2 cell = floor(grid);
	vec2 box = abs(fract(grid)-0.5);
	float gap = 0.5 - max(box.x,box.y);
	float edge = smoothstep(0.004,0.041,gap+warp.x*0.038);
	float low = smoothstep(0.019,0.075,gap);
	float hash = seed(cell);
	vec2 sample_at = world * 0.26 + vec2(hash,fract(hash*19.07));
	vec3 slab = texture(stone,sample_at).rgb;
	vec3 old = texture(blocks,world * 0.165).rgb;
	vec3 hue = region == 0 ? vec3(0.684,0.812,0.999) : (region == 1 ? vec3(0.78,0.74,0.71) : vec3(0.56,0.72,1.0));
	vec3 base = hue * mix(slab,old,region==0 ? 0.34 : 0.16) * (0.76 + hash*0.18 + grain*0.15 + fine*0.10);
	base *= 0.56 + 0.44 * edge + (edge-low) * 0.26;
	float metal = 0.06;
	float wet = smoothstep(0.40,0.67,cloud + warp.y*0.15 + warp.x*0.41);
	float brass = 0.0;
	float spark = 0.0;
	if (site >= 0) {
		float limit = 1.0 - smoothstep(sector_size * 0.76,sector_size * 0.95,radius);
		float border = radius/sector_size;
		if (site == 1 || site == 5 || (site == 4 && region != 2)) {
			brass = motif(p,radius,angle,sector_size*(site==5 ? 0.90 : 0.78));
			base *= 1.0 - 0.122 * band(radius-sector_size*0.65,sector_size*0.07);
		}
		if (region == 0) {
			float salt = smoothstep(0.634,0.903,cloud*0.49+grain*0.26+fine*0.12+smoothstep(0.54,1.22,border)*0.156+shade*0.26);
			vec3 streak = vec3(0.76,0.84,0.89)*(0.86+fine*0.16);
			base = mix(base,streak, salt*edge*0.59);
			float tide = smoothstep(0.53,0.64,patina+warp.x*0.13+warp.y*0.044);
			base = mix(base,base*0.52+vec3(0.032,0.065,0.092),tide);
			wet = max(wet,tide);
			float plank = texture(noise_tex,world*0.031).r;
			float timber_weight = smoothstep(0.56,0.67,plank + warp.x*0.21);
			float wood_block = 1.0 - smoothstep(0.02,0.075,abs(fract(world.y*0.194)-0.5));
			vec3 oak = texture(timber,world * vec2(0.157,0.165)).rgb * vec3(0.93,1.08,1.26);
			base = mix(base,oak*(1.0-wood_block*0.21),timber_weight*0.62);
			base *= 0.82 + smoothstep(0.25,0.8,cloud)*0.18;
		}
		if (region == 1) {
			float plates = max(abs(p.x),abs(p.y));
			float tracks = abs(fract((world.x - 0.91)*0.082) - 0.5)*12.2;
			float line = band(tracks-0.939,0.034);
			float soot = smoothstep(0.33,0.68,patina+0.12*warp.y+shade*0.31);
			float wash = smoothstep(0.54,0.68,cloud+warp.y*0.093-0.09*soot);
			base = mix(base,base*vec3(0.54,0.61,0.64)+vec3(0.021,0.053,0.055),wash);
			base *= mix(vec3(1.0,0.98,0.93),vec3(0.76,0.65,0.58),soot);
			metal = 0.16 + wash*0.19;
			wet = max(wet,wash);
			float paver = step(0.13,fract(world.y*1.1))*band(tracks,1.15);
			base *= 0.83 + edge*0.11 + cloud*0.186 - paver*0.21;
			brass = max(brass,line*(0.15+0.49*patina));
			float forge = band(plates - sector_size*0.66,0.042)*limit;
			brass = max(brass,forge*(site<=5 ? 0.72 : 0.19));
			spark = (forge + line)*0.11*cloud;
		}
		if (region == 2) {
			base *= 1.0 - 0.14 * mod(cell.x+cell.y,2.0);
			base *= mix(vec3(0.62,0.73,0.78),vec3(1.14,1.08,1.04),smoothstep(0.29,0.59,patina));
			float spread = smoothstep(0.54,0.71,cloud+patina*0.25+warp.y*0.14);
			base = mix(base,base*0.56+vec3(0.087,0.07,0.11),spread);
			wet = max(wet,spread);
			if (site != 1 && site != 5) {
				float orb = length(p + vec2(sector_size*0.25,sector_size*0.12));
				float tier = site == 6 ? 0.52 : 0.688;
				float etching = band(radius-sector_size*tier,0.021)+band(radius-sector_size*(tier+0.03),0.012);
				if (site == 2 || site == 4) {
					etching = max(etching,band(orb-0.58*sector_size,0.025));
					float dot_r = length(vec2(radius-sector_size*tier,fract(14.0*angle/TAU+0.5)-0.5));
					etching = max(etching,1.0-smoothstep(0.045,0.067,dot_r));
				} else {
					etching = max(etching,band(p.x,0.012)*band(abs(p.y)-tier*sector_size+0.34,0.3));
				}
				float depth = site < 7 || site == 17 ? 0.90 : (site == 11 || site == 21 ? 0.50 : 0.0);
				brass = clamp(etching*limit*depth,0.0,1.0);
				float pane = smoothstep(0.45,0.69,cloud + 0.32*warp.y);
				base = mix(base,vec3(0.098,0.144,0.269) * (0.63+edge*0.36),pane*0.49);
				float stars = smoothstep(0.925,0.974,hash)*band(length(box),0.018);
				spark += stars*(0.6+0.38*cos(clock*2.7+hash*40.0));
			}
		}
	} else {
		float rim = abs(p.x);
		if (deck == 1) {
			base = texture(timber,p*vec2(0.142,0.21)).rgb * vec3(0.97,1.1,1.21);
			brass = band(rim-span+0.32,0.044);
		} else if (deck == 2) {
			float slot = min(abs(fract(p.x*3.2)-0.5),abs(fract(p.y*3.2)-0.5));
			float hole = smoothstep(0.093,0.175,slot);
			float beam = band(fract(p.y*0.47)-0.5,0.046);
			base *= 0.38 + 0.42*beam + 0.65*(1.0-hole);
			brass = max(beam*0.63,band(rim-span+0.25,0.065));
			spark = (1.0-beam)*hole*0.19*(0.55+0.49*cloud);
			metal = 0.43;
		} else if (deck == 3 || deck == 4) {
			float flow = texture(noise_tex,p*vec2(0.19,0.064)-vec2(0.0,clock*0.107)).r;
			float bar = abs(fract(p.y*1.6)-0.5);
			base = mix(base,hue*vec3(0.26,0.51,0.62),0.36);
			brass = max(band(rim-span+0.31,0.033),band(bar,0.024)*0.58);
			spark = 0.14*flow + band(rim-span+0.19,0.084)*(0.58+flow) + band(bar,0.009)*0.37;
			wet = 0.86;
		} else {
			brass = max(band(rim-span+0.27,0.023),band(rim-span+0.33,0.016));
		}
		base *= 0.75 + 0.25*smoothstep(0.0,0.57,span-rim);
	}
	float inlay = brass * (0.49 + grain*0.58) * (0.77 + edge*0.23);
	vec3 gilt = mix(vec3(0.61,0.35,0.14),vec3(1.0,0.80,0.43),fine);
	base = mix(base,gilt,inlay);
	vec3 light = region == 1 ? mix(vec3(1.0,0.29,0.035),vec3(0.20,1.0,0.62),charge) : vec3(0.39,0.75,1.0);
	vec3 shine = light * spark + gilt*inlay*0.135;
	if (region != 1) {
		float wave = drop(world*1.72,clock*1.16);
		float stripe = pow(max(0.0,sin(world.x*0.69+world.y*0.37+cloud*2.7)),6.0);
		shine += vec3(0.48,0.66,0.94) * wet * (stripe*0.17+0.036+wave*0.34);
	} else {
		wet *= 0.64;
	}
	float occlusion = 1.0 - shade * (0.49+0.11*grain);
	float overcast = smoothstep(0.27,0.63,shadow + 0.17*(cloud-0.5));
	base *= occlusion * mix(vec3(0.85,0.88,0.94),vec3(1.12,1.11,1.08),overcast);
	shine *= occlusion * (0.74 + overcast*0.39);
	float bump = ((edge - 1.0) * 0.073 + grain*0.04 + fine*0.009 + (slab.g - 0.42)*0.023) * (1.0 - 0.68*wet);
	vec3 du = dFdx(VERTEX);
	vec3 dv = dFdy(VERTEX);
	vec3 ru = cross(dv,NORMAL);
	vec3 rv = cross(NORMAL,du);
	float det = dot(du,ru);
	NORMAL = normalize(NORMAL - sign(det)*(dFdx(bump)*ru + dFdy(bump)*rv) / max(abs(det),0.0001));
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.0)),vec3(2.2));
	METALLIC = mix(metal,0.47,inlay);
	ROUGHNESS = clamp(0.82-wet*0.43-inlay*0.29+warp.x*0.21,0.29,0.97);
	EMISSION = OUTPUT_IS_SRGB ? shine : shine*0.37;
}
