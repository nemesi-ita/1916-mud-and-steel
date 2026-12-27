shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
// pioggia o neve in un cubo che segue la camera: ogni goccia rientra dal lato opposto
uniform bool snow=true;uniform vec3 col=vec3(.6);const float B=17.0;
varying float a;
void vertex(){
	vec4 o=INSTANCE_CUSTOM;vec3 c=CAMERA_POSITION_WORLD;
	vec3 vel=snow?vec3(.75+.5*o.w,-(.85+.65*o.w),.35):vec3(.9,-(8.0+2.0*o.w),.3);
	vec3 p=o.xyz*B+vel*TIME;if(snow)p+=vec3(sin(TIME*(.7+o.w)+o.x*20.0),0.0,cos(TIME*(.6+o.w)+o.y*20.0))*.28;
	p=mod(p-c+B*.5,B)-B*.5;float d=length(p);vec3 v=(VIEW_MATRIX*vec4(p,0.0)).xyz;
	// mai piu' sottile di mezzo pixel: si schiarisce invece di sfarfallare
	float px=-v.z/PROJECTION_MATRIX[1][1]*2.0/VIEWPORT_SIZE.y;
	if(snow){float s=mix(.0065,.0175,o.w*o.w),t=max(s,px*1.15);a=clamp(.95*(s*s)/(t*t),.38,.95);v+=vec3(VERTEX.xy*t,0.0);}
	else{vec3 dir=normalize((VIEW_MATRIX*vec4(vel,0.0)).xyz);vec3 sd=normalize(cross(dir,normalize(v)));float s=.0019,t=max(s,px*.95);a=clamp(.60*s/t,.24,.60);v+=sd*VERTEX.x*t+dir*VERTEX.y*(.16+.12*o.w);}
	a*=smoothstep(B*.5,B*.5-2.0,d)*smoothstep(.35,1.1,d);VERTEX=v;
}
void fragment(){float l=snow?smoothstep(1.0,.35,length(UV-.5)*2.0):1.0-abs(UV.x-.5)*2.0;ALBEDO=col;ALPHA=a*l;}
