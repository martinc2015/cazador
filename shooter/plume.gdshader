shader_type spatial;
render_mode cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
uniform bool vapor = false;
uniform bool stain = false;
uniform bool flame = false;
uniform bool blood = false;
varying vec3 seed;
void vertex(){
	seed = MODEL_MATRIX[3].xyz;
	if(!stain){
		vec2 size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
		VERTEX.xy*=size;
	}
}
void fragment(){
	vec2 p=UV-.5;
	vec2 uv=p*.61+seed.xz*.35+seed.y*.09;
	if(!stain) uv.y+=TIME*(flame?.48:.095);
	float f=texture(turbulence,uv).r;
	float g=texture(turbulence,uv*2.6+f*.18).r;
	float d=1.-length(p)*2.35+(f-.5)*.86+(g-.5)*.42;
	float hot=smoothstep(.22,1.13,d+g*.42);
	ROUGHNESS=1.;
	SPECULAR=0.;
	ALBEDO=stain?(blood?vec3(.19,.002,.004):vec3(.009,.007,.006)):vec3(.019+.085*g)*COLOR.rgb;
	if(vapor) ALBEDO=vec3(.38,.34,.31)*(.6+g);
	if(flame){
		EMISSION=mix(vec3(.68,.016,.001),vec3(3.8,.52,.008),hot)+vec3(3.,2.1,.56)*pow(hot,6.);
	}
	ALPHA=smoothstep(.04,stain?.48:.67,d)*(stain?.93:COLOR.a*(vapor?.33:1.));
}
