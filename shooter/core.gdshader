shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never;
uniform sampler2D turbulence : repeat_enable,filter_linear_mipmap;
uniform float age = 0.;
varying vec3 local;
void vertex(){
	local = NORMAL;
	vec2 q = local.xy*.36 + local.z*.25 + vec2(.13,-.75)*age;
	float billow = textureLod(turbulence,q,0.).r;
	float curl = textureLod(turbulence,q*2.7+billow*.21,0.).r;
	VERTEX *= .58 + .65*billow + .46*curl;
	VERTEX.y += .33*age + .14*curl;
}
void fragment(){
	vec2 q = local.xy*.36 + local.z*.25 + vec2(.13,-.75)*age;
	float f = texture(turbulence,q).r;
	float g = texture(turbulence,q*3.2+f*.36).r;
	float hot = smoothstep(.18,.78,f*.53+g*.62-age*.92);
	ALBEDO=mix(vec3(.21,.005,.001),vec3(4.,.95,.04),hot);
	ALBEDO+=vec3(5.,4.8,3.7)*(1.-smoothstep(.01,.08,age));
	ALPHA=(1.-smoothstep(.12,.51,age))*smoothstep(.02,.5,g+f*.33);
}
