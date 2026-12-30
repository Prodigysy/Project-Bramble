shader_type canvas_item;
render_mode unshaded;

uniform vec2 span = vec2(268.0, 28.0);
uniform vec4 tint : source_color;
uniform bool experience = false;
uniform float amount : hint_range(0.0, 1.0);
uniform float trail : hint_range(0.0, 1.0);
uniform float flash = 0.0;

float edge(float d) {
	float aa = max(fwidth(d) * 0.62, 0.28);
	return 1.0 - smoothstep(-aa, aa, d);
}

float glimmer(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.103, 0.097, 0.109));
	v += dot(v, v.yxz + 31.7);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec2 pos = UV * span;
	float x = experience ? span.x - pos.x : pos.x;
	float y = pos.y - span.y * 0.5;
	float ay = abs(y);
	float from_tip = span.x - x;
	float grain = glimmer(floor(pos * 1.25));
	float beam = 0.5 + 0.5 * cos(x * 0.047 - y * 0.11);
	float spec = 0.52 + 0.28 * beam + 0.20 * grain;
	vec3 gilt = mix(vec3(0.38,0.215,0.121),vec3(1.0,0.843,0.555),spec);
	vec3 black = vec3(0.043,0.032,0.054);
	float point = (1.84 * ay - from_tip + 3.2) * 0.477;
	float base_edge = (7.4 - x + 0.29 * ay) * 0.96;
	float border = max(ay - 10.36, max(point,base_edge));
	float shadow = max(ay - 12.0, max(point-1.6,base_edge-2.0));
	float alpha = edge(shadow) * 0.86;
	vec3 col = black;
	float frame = edge(border);
	col = mix(col, gilt * (y < 0.0 ? 1.03 : 0.77), frame);
	col = mix(col, black, edge(border + 1.27));
	col = mix(col, gilt * 0.61, edge(border + 2.19));
	float inset = max(ay-7.03,max(point+3.12,base_edge+3.1));
	float body = edge(inset);
	float width = max(1.0,span.x-31.0);
	float u = x - 17.0;
	float progress = experience ? width - u : u;
	float boundary = progress - max(3.0, width * amount);
	float lip = 0.051 * y*y - 1.16;
	float cut = boundary + lip;
	float fill = amount >= 1.0 ? 1.0 : (amount <= 0.0 ? 0.0 : edge(cut));
	float lit = trail > amount ? edge(progress - width*trail + lip) : 0.0;
	vec3 idle = mix(black, vec3(0.139,0.105,0.139),0.83 - ay*0.075);
	idle += tint.rgb * 0.041;
	vec3 battery = mix(idle,vec3(0.94,0.53,0.214)*(1.02-0.045*ay+grain*0.057) + vec3(0.21,0.201,0.17)*exp(-abs(y+3.46)),lit);
	float vertical = y / 7.0;
	float lumen = 0.77 - vertical * 0.23 - vertical * vertical * 0.22;
	float cloud = sin(x*0.092+1.12*TIME+vertical*1.41) * sin(0.041*x - TIME * 0.83 - vertical);
	vec3 essence = tint.rgb * (lumen + 0.084*cloud + grain*0.043);
	essence += tint.rgb * (0.117 * exp(-abs(y-4.1)*0.63) + 0.11 * beam);
	float slant = sin(0.068*x + 0.61*TIME) * 0.33;
	float gleam = exp(-1.6*abs(y+4.72 + slant));
	essence += mix(tint.rgb,vec3(1.0),0.57)*gleam*(0.39+0.21*beam);
	float channel = smoothstep(0.4,1.0,sin(TIME*0.89 + x*0.028 - y*0.13));
	essence += tint.rgb * channel * exp(-0.49*abs(y-1.7*cloud))*0.185;
	vec2 dust = vec2(x*0.083 - TIME*0.34, (y+8.0)*0.225);
	float key = glimmer(floor(dust));
	float sparkle = 1.0-smoothstep(0.035,0.165,length((fract(dust)-0.50)*vec2(1.8,1.0)));
	essence += vec3(0.88,0.862,0.73)*sparkle*max(0.0,key-0.50)*(0.65+0.35*sin(TIME*2.7+key*29.0));
	float tip = step(0.0001, amount) * (1.0-step(0.9999,amount));
	essence += tint.rgb * tip * exp(-0.24 * abs(boundary)) * 0.56;
	float alarm = (!experience && amount > 0.0 && amount <= 0.25) ? 0.5-0.5*cos(5.2*TIME) : 0.0;
	battery = mix(battery,essence,fill);
	battery += tint.rgb*(0.18*flash + 0.16*alarm);
	battery += mix(tint.rgb,vec3(1.0),0.78)*tip*exp(-abs(cut)*1.12)*0.84;
	float ticks = abs(fract(4.0 * u / width + 0.5) - 0.5) * width*0.25;
	float mark = edge(ticks-0.44) * step(10.0,min(u,width-u));
	battery *= 1.0-0.31*mark;
	battery *= 1.0-0.41*smoothstep(-1.73,0.12,inset);
	col = mix(col,battery,body);
	float nick = edge(ticks + abs(ay-8.8)*0.7 - 1.50) * step(10.0,min(u,width-u));
	col = mix(col,gilt*1.21,nick);
	float strand = edge(abs(y)-0.63)*edge(from_tip-6.0);
	col = mix(col,gilt*1.21,strand);
	alpha = max(alpha,max(frame,nick));
	COLOR = vec4(col,alpha);
}
