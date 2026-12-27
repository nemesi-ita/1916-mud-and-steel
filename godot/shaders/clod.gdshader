shader_type spatial;
render_mode cull_back, diffuse_burley, skip_vertex_transform;
// zolle, sassi e schegge attorno alla camera, piantati sulla mappa delle altezze
uniform sampler2D hmap : filter_linear, repeat_disable;uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D td : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec2 cam;uniform float S=36.0;uniform float grass=0.0;uniform float chalk=0.0;uniform float snow=0.0;uniform float wet=.2;uniform vec2 size=vec2(200.0,400.0);
varying vec3 lp;varying float vr;varying float bl;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
void vertex(){
	vec4 o=INSTANCE_CUSTOM;vec2 w=MODEL_MATRIX[3].xz;o=fract(o+h2(w*3.7)*vec4(1.0,2.3,3.1,4.7));float h=H(w);float e=.25;
	vec2 g=vec2(H(w+vec2(e,0))-H(w-vec2(e,0)),H(w+vec2(0,e))-H(w-vec2(0,e)))/(2.0*e);float st=length(g);
	vec4 sp=textureLod(splat,vec2(w.x/size.x+.5,w.y/size.y+.5),0.0);
	// a gruppi, piu' fitte dove la terra e' smossa, rade nell'erba, niente sulle pareti
	float den=.18+.75*smoothstep(.45,.7,n2(w*.35))+1.1*sp.r;den*=mix(1.0,.35,grass)*smoothstep(1.5,.7,st);
	float k=step(o.w,den)*smoothstep(S*.5,S*.5-6.0,distance(w,cam))*step(max(abs(w.x)-size.x*.5+2.0,abs(w.y)-size.y*.5+2.0),0.0);
	float r=fract(o.w*37.7+o.z*3.1);float s=mix(.012,.050,r*r*r)*k;
	float a=o.z*6.283,a2=r*6.283;mat3 R=mat3(vec3(cos(a),0,-sin(a)),vec3(0,1,0),vec3(sin(a),0,cos(a)))*mat3(vec3(1,0,0),vec3(0,cos(a2),sin(a2)),vec3(0,-sin(a2),cos(a2)));
	lp=VERTEX+o.xyz*9.0;vec3 v=R*(VERTEX*vec3(1.0,.62+.5*r,.8+.5*o.z)*s);VERTEX=(VIEW_MATRIX*vec4(vec3(w.x,h+s*.12,w.y)+v,1.0)).xyz;NORMAL=normalize((VIEW_MATRIX*vec4(R*NORMAL,0.0)).xyz);vr=fract(o.w*91.7);bl=sp.g;
}
void fragment(){
	vec3 t=texture(td,lp.xy*.35+lp.z*.35).rgb;
	vec3 c=mix(t*vec3(.80,.72,.60),vec3(.27,.25,.20)*(.55+t*1.3),chalk*step(.45,vr));
	c*=(.65+.6*vr)*mix(1.1,.62,wet);c=mix(c,vec3(.64,.655,.69),snow*.5*step(.6,vr));
	c*=mix(vec3(1.0),vec3(.42,.05,.035),clamp(bl*1.4,0.0,1.0));
	// grana della terra anche sulle zolle: niente facce lisce
	vec2 tx=texture(tn,lp.xy*.35+lp.z*.35).xy-.5;NORMAL=normalize(NORMAL+vec3(tx*1.5,0.0));
	ALBEDO=c;ROUGHNESS=mix(.92,.55,wet);SPECULAR=.3;
}
