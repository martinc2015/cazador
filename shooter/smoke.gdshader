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
	float soft=1.-smoothstep(.04,.49,length(p));
	ALBEDO=COLOR.rgb*mix(.92,1.08,vapor);
	ALPHA=COLOR.a*soft*smoothstep(.16,.62,vapor);
}
