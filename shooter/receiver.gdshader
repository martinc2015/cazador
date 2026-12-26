shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 rest;
varying vec3 axis;
void vertex(){
	rest=VERTEX;
	axis=abs(NORMAL);
}
void fragment(){
	vec2 uv=axis.y>.66?rest.xz:(axis.x>.66?rest.zy:rest.xy);
	vec4 grain=texture(wear,uv*3.4);
	float brush=texture(wear,uv*vec2(.81,16.)).b-.5;
	float metal=clamp(UV.x,0.,1.);
	float edge=UV.y;
	vec3 tint=COLOR.rgb;
	if(OUTPUT_IS_SRGB) tint=sqrt(tint);
	float scratch=smoothstep(.62,.82,grain.b+brush*.42);
	tint*=.89+.22*grain.a+.43*brush+.29*(grain.b-.5);
	tint+=metal*scratch*.061+edge*(.043+.26*scratch);
	if(UV.x<0.){
		float weave=sin(uv.x*2220.)*sin(uv.y*1980.);
		tint*=1.+weave*.18*(1.-smoothstep(.0005,.002,length(fwidth(uv))));
		tint+=vec3(.028)*pow(1.-abs(dot(NORMAL,VIEW)),3.);
	}
	ALBEDO=tint;
	METALLIC=metal;
	ROUGHNESS=clamp(.82-.42*metal+brush*.39+.2*(grain.a-.5)-.17*edge,.35,.93);
	SPECULAR=.27+.11*metal;
	EMISSION=tint*(.045+max(0.,UV.x-1.));
}
