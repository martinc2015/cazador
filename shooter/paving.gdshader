shader_type spatial;
uniform sampler2D mineral : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base : source_color;
uniform int kind;
uniform vec2 courses;
uniform float gloss;
varying vec3 world;
varying vec3 face;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
float hash(vec2 a) {return fract(52.982*fract(dot(a,vec2(.06711,.00584))));}
void fragment(){
	bool up=abs(face.y)>.7;
	bool side=abs(face.x)>.7;
	vec2 p=up?world.xz:(side?world.zy:world.xy);
	vec4 grit=texture(mineral,p*.179);
	vec4 patina=texture(mineral,p.yx*.037);
	float damp=smoothstep(.46,.68,.75*patina.a+.25*grit.a);
	vec3 tint=base.rgb;
	float tone=.76+.52*patina.a;
	float rough=gloss;
	vec2 bump=(grit.rg-.5);
	float ao=1.;
	float variation=grit.b-.5;
	if(kind==0 || kind==3){
		vec2 lane=abs(mod(p+24.,48.)-24.);
		float road=min(lane.x,lane.y);
		float track=1.-smoothstep(.08,.63,abs(abs(road-2.86)-.85));
		float shoulder=smoothstep(5.1,6.4,road);
		float water=smoothstep(.565,.74,patina.a*.60+grit.a*.40+shoulder*.13);
		float cracks=1.-smoothstep(.0,.012,abs(sin((p.x+p.y)*1.7+patina.a*5.))-.985)*.08;
		tone*=1.+variation*1.89+.19*shoulder-.13*track-.41*water-cracks;
		rough=mix(.83-.12*track,.32,water)+.28*variation+.12*cracks;
		bump*=.66-.54*water;
		ao=1.-.43*smoothstep(6.07,6.4,road)-.08*cracks;
		if(kind==3){
			float worn=smoothstep(.27,.42,grit.b*.75+.25*patina.a);
			tint=mix(vec3(.09,.095,.103),tint,worn);
			tone=mix(tone,1.+variation*.8,worn);
			rough-=.08;
		}
	}else{
		vec2 st=p*courses;
		if(kind==2) st.x+=mod(floor(st.y),2.)*.5;
		vec2 f=fract(st)-.5;
		vec2 edge=(.5-abs(f))/courses;
		float width=max(.0004,min(.07,length(fwidth(p))*.45));
		float d=min(edge.x,edge.y)+variation*.009;
		float seam=1.-smoothstep(.003-width,.008+width,d);
		float bevel=1.-smoothstep(.002,.019+width,d);
		float block=hash(floor(st));
		float fade=1.-smoothstep(.016,.07,width);
		tone*=.82+block*.29+variation*(kind==1?.95:.63)-.12*damp;
		tone*=1.-fade*(.52*seam+.13*bevel);
		bump=bump*.32+sign(f)*(edge.x<edge.y?vec2(1.,0.):vec2(0.,1.))*bevel*.39*fade;
		rough+=.17*seam-.23*damp+.18*variation;
		ao=.61+.39*smoothstep(.14,.83,world.y);
		if(up) ao=1.;
	}
	vec3 dir=up?vec3(bump.x,0.,bump.y):(side?vec3(0.,bump.y,bump.x):vec3(bump,0.));
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*dir);
	ALBEDO=tint*max(.15,tone);
	ROUGHNESS=clamp(rough,.18,.96);
	SPECULAR=.39;
	AO=ao;
}
