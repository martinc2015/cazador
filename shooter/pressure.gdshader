shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture,filter_linear;
void vertex(){
	float size=length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=size;
}
void fragment(){
	vec2 p=UV-.5;
	float front=1.-smoothstep(.0,.105,abs(length(p)-.32));
	ALBEDO=texture(screen_tex,SCREEN_UV+p*.024*front*sin(UV.y*72.+TIME*27.)).rgb;
	ALPHA=front*.58;
}
