shader_type spatial;
render_mode cull_disabled;
varying float depth;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float flex=smoothstep(1.,5.2,VERTEX.y);
	float breeze=sin(TIME*1.43+p.x*.68+p.z*.5)+.48*sin(TIME*2.26+p.z*1.8);
	VERTEX.xz+=flex*(vec2(.061,.023)*breeze+UV.y*.019*sin(TIME*3.1+p.y*4.));
	depth=smoothstep(1.85,5.6,VERTEX.y);
}
void fragment(){
	ALBEDO=COLOR.rgb*mix(.69,1.38,depth);
	ROUGHNESS=.84;
	SPECULAR=.16;
	EMISSION=COLOR.rgb*depth*.19;
}
