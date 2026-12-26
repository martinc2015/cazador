shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float energy=0.;
uniform float angle=0.;
void fragment(){
	vec2 p=UV*2.-1.;
	float a=atan(p.y,p.x)+angle;
	float rays=pow(.5+.5*cos(7.*a+sin(3.*a)),6.);
	float spike=.54+.38*rays+.14*cos(5.*a);
	float d=length(p);
	float fire=1.-smoothstep(.0,spike,d);
	float core=1.-smoothstep(.0,.22,d);
	vec3 tint=mix(vec3(2.8,.62,.08),vec3(7.,4.8,2.2),smoothstep(.55,.96,fire));
	tint+=vec3(1.2,.9,.5)*core;
	ALBEDO=tint;
	ALPHA=energy*(fire*fire+.18*(1.-smoothstep(.0,.98,d)));
}
