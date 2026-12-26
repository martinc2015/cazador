shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX*=length(MODEL_MATRIX[0].xyz);
}
void fragment(){
	vec2 p=UV-.5;
	float vapor=texture(grain,UV*.61+vec2(.0,TIME*.32)).a;
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a*(1.-smoothstep(.05,.48,length(p)))*smoothstep(.18,.61,vapor);
}
