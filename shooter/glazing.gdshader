shader_type spatial;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
varying flat vec3 info;
varying vec3 local_ray;
varying vec3 ray;
varying vec3 world;
varying flat vec3 front;
void vertex(){
	info=INSTANCE_CUSTOM.rgb;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	front=normalize(MODEL_MATRIX[2].xyz);
	ray=world-CAMERA_POSITION_WORLD;
	local_ray=vec3(dot(ray,normalize(MODEL_MATRIX[0].xyz)),ray.y,dot(ray,front));
}
float random(vec2 a){return fract(52.982*fract(dot(a,vec2(.06711,.00584))));}
float line(float x,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(x));}
void fragment(){
	float seed=info.x;
	bool shop=info.y>.5;
	vec2 uv=vec2(UV.x,1.-UV.y);
	vec2 aa=clamp(fwidth(uv)*.52,vec2(.0001),vec2(.17));
	vec2 inner=abs(uv-.5);
	float rim=max(smoothstep(.453-aa.x,.47+aa.x,inner.x),smoothstep(.44-aa.y,.47+aa.y,inner.y));
	float mullion=max(line(uv.x-(shop?.65:.5),.011,aa.x),line(uv.y-.77,.013,aa.y));
	float frame=max(rim,mullion);
	vec3 facing=normalize(local_ray);
	// Intersect a recessed box per window to reveal the ceiling and side walls in motion.
	vec3 inv=1./max(abs(facing),vec3(.001));
	vec3 hit=(vec3(.5,.5,shop?1.3:.7)-vec3(uv-.5,0.)*sign(facing))*inv;
	float dist=min(hit.z,min(hit.x,hit.y));
	vec3 room=vec3(uv,0.)+dist*facing;
	float side=step(hit.x,hit.z)*step(hit.x,hit.y);
	float wall=mix(.65,1.,smoothstep(.01,.27,room.y))*(1.-side*.48);
	float shade=1.-.83*smoothstep(.43,.5,max(inner.x,inner.y));
	float blinds=smoothstep(.25,.7,seed)*step(.86-seed*.38,uv.y);
	float slat=.58+.33*sin(uv.y*109.)*(1.-smoothstep(.008,.025,aa.y));
	float lamps=line(room.y-.81,.024,aa.y)*line(room.x-.5,.22,aa.x);
	lamps+=step(.98,room.y)*line(room.z+.41,.042,aa.x)*line(room.x-.5,.29,aa.x);
	float shelf=step(.04,room.y)*step(room.y,.48)*step(.13,fract(room.y*7.));
	float boxes=.31+.62*random(floor(room.xy*vec2(16.,7.)));
	vec3 warm=mix(vec3(1.,.58,.27),vec3(.47,.78,.92),step(.75,info.z));
	float power=shop?.48+.58*seed:step(.26,info.z)*(.26+.5*seed);
	vec3 inside=warm*power*shade*mix(wall*(.19+lamps*1.9),slat*.7,blinds);
	if(shop) inside+=shelf*boxes*mix(vec3(.3,.13,.06),vec3(.12,.25,.18),seed);
	// Reflected street canyon, in world space so adjacent panes agree.
	vec3 r=reflect(normalize(ray),front);
	vec2 axis=abs(front.x)>.5?r.zy:r.xy;
	float t=19./max(.035,dot(r,front));
	vec2 other=vec2(abs(front.x)>.5?world.z:world.x,world.y)+axis*t;
	vec2 st=other/vec2(2.7,2.55);
	float silhouette=step(21.+floor(random(vec2(floor(st.x/6.),1.))*8.)*2.55,other.y);
	vec2 edge=abs(fract(st)-.5);
	float windows=1.-smoothstep(.29,.37,max(edge.x,edge.y));
	vec3 mirror=mix(vec3(.145,.19,.23)*(.62+.3*seed),vec3(.035,.065,.092),windows);
	mirror+=windows*step(.84,random(floor(st)))*vec3(.2,.152,.086);
	mirror=mix(mirror,vec3(.43,.65,.81),silhouette);
	float fresnel=pow(1.-abs(facing.z),3.);
	float dust=texture(mineral,uv*vec2(.53,.31)+seed).a;
	vec3 light=mix(inside,mirror,.36+.52*fresnel)*(.87+.24*dust);
	ALBEDO=mix(vec3(.029,.049,.061),vec3(.048,.052,.057),frame);
	METALLIC=.52*frame;
	ROUGHNESS=mix(.135+.105*dust,.47,frame);
	SPECULAR=.26;
	EMISSION=(OUTPUT_IS_SRGB?sqrt(max(light,vec3(0.))):light)*(1.-frame);
}
