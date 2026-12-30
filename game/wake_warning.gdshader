shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

uniform vec2 origin;
uniform vec2 axis;
uniform vec2 bounds;
uniform float span;
uniform float radius;
uniform float inner;
uniform float cone;
uniform float progress;
uniform float blast = -1.0;
uniform float clock;
uniform int shape;
uniform vec3 tint : source_color;
uniform bool harmful = true;
uniform bool persistent = false;

void fragment() {
	vec2 v = UV*bounds-origin;
	float x = dot(v,axis);
	float y = dot(v,vec2(axis.y,-axis.x));
	float d = length(v);
	float angular = atan(y,x+0.00001);
	float edge = d-radius;
	float fill = d/max(0.01,radius);
	if (shape == 1) {
		edge = length(vec2(x-clamp(x,0.0,span),y))-radius;
		fill = clamp((x+radius)/(span+2.0*radius),0.0,1.0);
	} else if (shape == 2) {
		edge = max(edge,d*(abs(angular)-cone));
	} else if (shape == 3) {
		edge = max(edge,inner-d);
		fill = (d-inner)/(radius-inner);
	}
	float aa = max(fwidth(edge)*0.82,0.013);
	float rim = 1.0-smoothstep(0.025,0.039+aa,abs(edge));
	float inside = 1.0-smoothstep(-aa,aa,edge);
	float hot = 1.0-smoothstep(0.015,0.032,abs(fill-progress));
	float moving = 1.0-smoothstep(progress-0.01,progress+0.01,fill);
	float teeth = 1.0-smoothstep(0.064,0.123,abs(fract((x+y)*1.32-clock*0.18)-0.5));
	float falloff = exp(-abs(edge)*7.0);
	float strength = 0.13+0.22*moving+0.17*progress+0.08*teeth;
	vec3 line = mix(tint,vec3(1.0,0.894,0.69),progress*0.84);
	vec3 color = mix(tint*0.65,tint,hot*0.56+teeth*0.08+progress*0.27);
	float alpha = max(inside*(strength+hot*0.29),falloff*0.29);
	if (blast >= 0.0) {
		float fire = sin(x*13.15+cos(y*8.01+clock*5.3)*2.1-clock*6.4)*0.5+0.5;
		float glow = 1.0-smoothstep(0.0,0.67,blast);
		line = mix(tint,vec3(1.0,0.913,0.76),glow);
		color = mix(tint,vec3(1.0,0.89,0.64),glow*0.78);
		alpha = (inside*(0.39+0.18*fire)+falloff*0.47)*(1.0-blast);
		if (persistent) {
			alpha = max(alpha,inside*(0.37+0.26*fire));
			color = mix(tint*0.82,tint+vec3(0.0,0.2,0.0),fire);
		}
	}
	float border = max(0.0,rim*0.95);
	if (!harmful) {
		alpha *= 0.46;
		border *= 0.85;
		color = tint;
		line = tint;
	}
	if (blast >= 0.0 && !persistent) {
		border *= 1.0-blast;
	}
	ALBEDO = mix(color,line,rim);
	ALPHA = clamp(max(border,alpha),0.0,1.0);
}
