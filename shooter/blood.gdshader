shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float seed = 0.;
uniform float dry = 0.;
uniform float runoff = 0.;
uniform float porous = 0.;
uniform bool mist = false;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(mist){
		float s=length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
		VERTEX*=s;
	}
	// Preserve the footprint while biasing depth past the raised lane paint.
	vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	if(!mist && world.y<.025 && world.y>=0. && MODEL_MATRIX[3].y<.025){
		vec3 eye=CAMERA_POSITION_WORLD-world;
		vec4 lifted=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world+eye*min(.09,.033/max(.01,eye.y)),1.);
		clip.z=lifted.z*clip.w/max(.001,lifted.w);
	}
	POSITION=clip;
}
void fragment(){
	vec2 p=UV-.5;
	vec2 st=p+vec2(seed,seed*.371);
	float f=texture(grain,st*.85).r;
	float g=texture(grain,st*3.+f*.12).r;
	float fine=texture(grain,world.xz*2.+world.y*.87).r;
	float wet=(1.-dry)*(1.-porous*.52);
	float r=length(p*vec2(1.,1.24));
	float edge=.24-r+(f-.5)*.31+(g-.5)*.17+(fine-.5)*.08;
	float film=smoothstep(-.018,.024,edge);
	vec2 grid=st*14.;
	vec2 id=floor(grid);
	vec2 jitter=fract(sin(vec2(dot(id,vec2(5.4,47.2)),dot(id,vec2(72.9,13.1))))*783.51);
	float speck=length(fract(grid)-.2-jitter*.6);
	float dots=1.-smoothstep(.032,.063+jitter.x*.175,speck);
	film=max(film,dots*step(.47,jitter.y));
	float streak=abs(p.x+.037*sin(seed)+.009*sin(22.*p.y+seed));
	film=max(film,(1.-smoothstep(.003,.015,streak))*step(.0,p.y)*(1.-smoothstep(.0,.47,p.y))*runoff);
	float depth=clamp(.26+edge*2.7+g*.35,0.,1.);
	vec3 tint=mix(vec3(.21,.0018,.0041),vec3(.059,.0006,.002),depth);
	ALBEDO=tint*(1.-dry*.62)*(.74+.24*fine);
	ROUGHNESS=mix(.91,.37+.17*g,wet);
	SPECULAR=.012+.086*wet*(.54+fine*.46);
	NORMAL=normalize(NORMAL+vec3(f-.5,g-.5,fine-.5)*.095);
	ALPHA=film*mix(.62,.97,depth)*(1.-smoothstep(.39,.49,length(p)));
	if(mist){
		ALBEDO=vec3(.21,.001,.004);
		SPECULAR=0.;
		ALPHA=COLOR.a*(1.-smoothstep(.02,.49,length(p)))*smoothstep(.23,.71,g)*.58;
	}
}