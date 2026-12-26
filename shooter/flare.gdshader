shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float energy=0.;
uniform float angle=0.;
void fragment(){
	vec2 p=UV*2.-1.;
	float a=atan(p.y,p.x)+angle;
	float rays=pow(.5+.5*cos(7.*a+sin(3.*a)),6.);
	float spike=.56+.35*rays+.13*cos(5.*a);
	float d=length(p);
	float fire=1.-smoothstep(.0,spike,d);
	vec3 tint=mix(vec3(2.6,.57,.067),vec3(6.,4.2,2.),smoothstep(.62,.95,fire));
	ALBEDO=tint;
	ALPHA=energy*(fire*fire+.16*(1.-smoothstep(.0,.96,d)));
}
