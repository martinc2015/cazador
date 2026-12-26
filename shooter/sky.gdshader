shader_type sky;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 v=EYEDIR;
	float h=max(v.y,0.);
	float sun=max(0.,dot(v,LIGHT0_DIRECTION));
	vec3 upper=mix(vec3(1.08,.93,.81),vec3(.045,.20,.49),pow(smoothstep(.0,.59,h),.34));
	vec2 uv=v.xz/(h+.06)*vec2(.13,.24);
	float vapor=texture(mineral,uv).a*.68+texture(mineral,uv*2.31).a*.25+texture(mineral,uv*5.35).a*.07;
	float cloud=smoothstep(.46,.63,vapor)*smoothstep(.03,.32,h);
	upper=mix(upper,vec3(1.53,1.42,1.33)*(.54+vapor),cloud*.86);
	upper+=vec3(1.,.72,.4)*(.13*pow(sun,7.)+1.6*pow(sun,120.)+9.*smoothstep(.99988,.99997,sun));
	vec3 bounce=mix(vec3(.23,.215,.21),vec3(.73,.74,.78),smoothstep(-.75,0.,v.y));
	COLOR=mix(bounce,upper,smoothstep(-.03,.02,v.y));
}
