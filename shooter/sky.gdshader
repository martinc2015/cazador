shader_type sky;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 v=EYEDIR;
	float h=max(v.y,0.);
	float sun=max(0.,dot(v,LIGHT0_DIRECTION));
	vec3 upper=mix(vec3(1.10,.94,.82),vec3(.04,.19,.49),pow(smoothstep(.0,.62,h),.36));
	vec2 uv=v.xz/(h+.06)*vec2(.13,.24);
	float vapor=texture(mineral,uv).a*.68+texture(mineral,uv*2.31).a*.25+texture(mineral,uv*5.35).a*.07;
	float cloud=smoothstep(.44,.62,vapor)*smoothstep(.02,.34,h);
	float silver=pow(max(0.,dot(normalize(v.xz),normalize(LIGHT0_DIRECTION.xz))),8.)*cloud;
	upper=mix(upper,vec3(1.58,1.46,1.36)*(.56+vapor)+vec3(.22,.16,.10)*silver,cloud*.90);
	upper+=vec3(1.,.74,.42)*(.16*pow(sun,7.)+1.9*pow(sun,120.)+10.5*smoothstep(.99986,.99997,sun));
	upper+=vec3(.18,.11,.07)*pow(sun,2.5)*.12;
	vec3 bounce=mix(vec3(.22,.205,.20),vec3(.74,.76,.80),smoothstep(-.75,0.,v.y));
	COLOR=mix(bounce,upper,smoothstep(-.03,.02,v.y));
}
