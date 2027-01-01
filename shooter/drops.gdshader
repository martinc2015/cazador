shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float t=VERTEX.y/.06;
	VERTEX.xz*=1.-.32*t;
	VERTEX.x+=.006*t*t;
}
void fragment(){
	ALBEDO=mix(vec3(.092,.001,.003),vec3(.33,.002,.006),COLOR.r);
	SPECULAR=.12;
	ROUGHNESS=.42;
}