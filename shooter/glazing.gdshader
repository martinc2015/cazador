shader_type spatial;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D fractures : filter_nearest, repeat_disable;
varying flat vec4 strikes;
varying flat vec2 damage;
varying flat vec3 info;
varying vec3 local_ray;
varying flat vec2 pane_size;
varying vec3 ray;
varying vec3 world;
varying flat vec3 front;
void vertex(){
	float code=round(INSTANCE_CUSTOM.g*5.);
	info=vec3(INSTANCE_CUSTOM.r,step(3.,code),mod(code,3.)*.5);
	ivec2 cell=ivec2(round(INSTANCE_CUSTOM.ba*255.));
	strikes=texelFetch(fractures,ivec2(cell.x*2,cell.y),0);
	damage=vec2(round(texelFetch(fractures,ivec2(cell.x*2+1,cell.y),0).r*3.),mod(float(cell.x+cell.y*256),13.));
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pane_size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	front=normalize(MODEL_MATRIX[2].xyz);
	ray=world-CAMERA_POSITION_WORLD;
	local_ray=vec3(dot(ray,normalize(MODEL_MATRIX[0].xyz)),ray.y,dot(ray,front));
}
float random(vec2 a){return fract(52.982*fract(dot(a,vec2(.06711,.00584))));}
float line(float x,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(x));}
// Broken spokes, short branching cracks and a scalloped penetration edge.
vec3 fracture(vec2 p,float width,float seed){
	float radius=length(p);
	float angle=atan(p.y,p.x+.000001);
	float cut=(1.+.17*sin(7.*angle+damage.y)+.12*sin(11.*angle))*(damage.x<1.5?.034:.137);
	float torn=radius-cut;
	float spoke=angle*1.91+seed*13.+.12*sin(angle*5.+radius*18.)+.045*sin(radius*71.);
	float d=abs(fract(spoke)-.5)*radius*.52;
	float branch=abs(fract(8.*radius+.27*sin(spoke*3.)+seed)-.5)*.125;
	float extent=.18+.29*fract(sin(floor(spoke)*57.+seed)*255.);
	float cracks=line(min(d,branch+max(0.,d-.015)),.0015,width)* (1.-smoothstep(extent*.65,extent,radius));
	return vec3(step(torn,0.),cracks,line(torn,.004,width));
}
void fragment(){
	float seed=info.x;
	bool shop=info.y>.5;
	vec2 uv=vec2(UV.x,1.-UV.y);
	vec2 aa=clamp(fwidth(uv)*.52,vec2(.0001),vec2(.17));
	vec2 inner=abs(uv-.5);
	float rim=max(smoothstep(.453-aa.x,.47+aa.x,inner.x),smoothstep(.44-aa.y,.47+aa.y,inner.y));
	float mullion=max(line(uv.x-(shop?.65:.5),.011,aa.x),line(uv.y-.77,.013,aa.y));
	float frame=max(rim,mullion);
	vec3 facing=normalize(local_ray/vec3(pane_size,1.));
	// Intersect a recessed box per window to reveal the ceiling and side walls in motion.
	vec3 inv=1./max(abs(facing),vec3(.001));
	vec3 hit=(vec3(.5,.5,shop?1.3:.7)-vec3(uv-.5,0.)*sign(facing))*inv;
	float dist=min(hit.z,min(hit.x,hit.y));
	vec3 room=vec3(uv,0.)+dist*facing;
	float side=step(hit.x,hit.z)*step(hit.x,hit.y);
	float wall=mix(.65,1.,smoothstep(.01,.27,room.y))*(1.-side*.48);
	float shade=1.-.83*smoothstep(.43,.5,max(inner.x,inner.y));
	float blinds=smoothstep(.25,.7,seed)*smoothstep(.86-seed*.38-aa.y,.86-seed*.38+aa.y,uv.y);
	float slat=.58+.33*sin(uv.y*109.)*(1.-smoothstep(.008,.025,aa.y));
	float lamps=line(room.y-.81,.024,aa.y)*line(room.x-.5,.22,aa.x);
	lamps+=step(.98,room.y)*line(room.z+.41,.042,aa.x)*line(room.x-.5,.29,aa.x);
	float shelf=step(.04,room.y)*step(room.y,.48)*smoothstep(.08,.19,fract(room.y*7.));
	float detail=1.-smoothstep(.007,.034,max(aa.x,aa.y));
	// On a side wall room.x sits exactly on the cell boundary. Use depth
	// there so round-off cannot toggle shelf colours as the camera moves.
	vec2 shelf_uv=vec2(mix(room.x,abs(room.z),side),min(room.y,.999));
	float boxes=.31+.62*random(floor(shelf_uv*vec2(16.,7.)));
	vec3 warm=mix(vec3(1.,.58,.27),vec3(.47,.78,.92),step(.75,info.z));
	float power=shop?.48+.58*seed:step(.26,info.z)*(.26+.5*seed);
	vec3 inside=warm*power*shade*mix(wall*(.19+lamps*1.9),slat*.7,blinds);
	if(shop){
		float rack=step(.12,fract(shelf_uv.x*4.))*detail;
		inside*=.42+.3*seed;
		inside+=shelf*boxes*mix(vec3(.38,.16,.046),vec3(.09,.21,.16),seed)*(.15+.85*rack);
		inside+=warm*lamps*.34;
	}else{
		float curtain=smoothstep(.24,.48,inner.x+seed*.12)*step(.37,seed);
		inside=mix(inside,warm*(.085+.046*sin(uv.x*78.)*detail),curtain*.82);
	}
	// Reflected street canyon, in world space so adjacent panes agree.
	vec3 r=reflect(normalize(ray),front);
	vec2 axis=abs(front.x)>.5?r.zy:r.xy;
	float t=19./max(.035,dot(r,front));
	vec2 other=vec2(abs(front.x)>.5?world.z:world.x,world.y)+axis*t;
	vec2 st=other/vec2(2.7,2.55);
	float silhouette=step(21.+floor(random(vec2(floor(st.x/6.),1.))*8.)*2.55,other.y);
	vec2 edge=abs(fract(st)-.5);
	float clarity=1.-smoothstep(.18,.65,length(fwidth(st)));
	float windows=mix(.39,1.-smoothstep(.26,.36,max(edge.x,edge.y)),clarity);
	vec3 mirror=mix(vec3(.145,.19,.23)*(.62+.3*seed),vec3(.035,.065,.092),windows);
	mirror+=clarity*windows*step(.84,random(floor(st)))*vec3(.2,.152,.086);
	mirror*=1.-clarity*.25*smoothstep(.39,.46,edge.y);
	mirror=mix(mirror,mix(vec3(.72,.79,.85),vec3(.17,.41,.74),smoothstep(.03,.58,r.y)),silhouette);
	// Below the reflected horizon the ray reaches pavement before the opposite building.
	mirror=mix(vec3(.048,.056,.064),mirror,smoothstep(-.12,.0,other.y));
	float fresnel=pow(1.-abs(dot(normalize(ray),front)),3.);
	float dust=texture(mineral,uv*vec2(1.8,.21)+seed).a;
	float sediment=(1.-smoothstep(.035,.18,uv.y))*smoothstep(.3,.7,dust);
	vec3 light=mix(inside,mirror,.22+.66*fresnel+.09*seed)*(.87+.24*dust);
	float gap=0.;
	float split=0.;
	float glint=0.;
	if(damage.x>0.){
		float width=max(aa.x,aa.y);
		if(damage.x>2.5){
			// Thin remnants held in the frame seal, beyond the ballistic opening.
			vec2 band=abs(uv-.5);
			float side=max(band.x,band.y+.005);
			float s=(band.x>band.y?uv.y:uv.x)*25.+seed*13.;
			float point=1.-abs(2.*fract(s)-1.);
			float depth=.065*pow(random(vec2(floor(s),seed+step(.5,uv.x))),3.);
			float chip=.464-depth*point;
			glint=line(side-chip,.002,width)*smoothstep(.004,.022,depth);
			gap=1.-smoothstep(chip-width,chip+width,side);
		}else{
			vec3 marks=fracture(uv-strikes.xy,width,seed);
			if(damage.x>1.5) marks=max(marks,fracture(uv-strikes.zw,width,seed+.49));
			gap=marks.x;
			split=marks.y;
			glint=marks.z;
		}
		light=mix(light,inside*.83+vec3(.008,.012,.016)*wall,gap);
		light+=vec3(.5,.84,.78)*(.36*split*(1.-gap)+.47*glint);
	}
	light+=vec3(.024,.078,.062)*rim*(1.-gap);
	ALBEDO=mix(vec3(.009,.019,.025)+sediment*.039,vec3(.12,.137,.14)*(.7+.55*dust),frame);
	METALLIC=.75*frame;
	ROUGHNESS=mix(mix(.064+.11*dust+.31*sediment,.88,gap),.32+.11*dust,frame);
	SPECULAR=mix(.26,.03,gap*(1.-frame));
	EMISSION=(OUTPUT_IS_SRGB?sqrt(max(light,vec3(0.))):light)*(1.-frame);
}
