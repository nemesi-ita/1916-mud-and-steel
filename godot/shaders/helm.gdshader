shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// elmo: vernice opaca data a pennello, scrostata sul bordo e sulle ammaccature, fango secco, pioggia o neve
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint=vec3(1.0);uniform vec3 mud=vec3(.10,.075,.05);uniform float wet=.2;uniform float snow=0.0;
varying vec3 p;varying flat float v;varying vec3 wn;
float h3(vec3 q){q=fract(q*.3183099+.1);q*=17.0;return fract(q.x*q.y*q.z*(q.x+q.y+q.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){mat3 M=mat3(MODEL_MATRIX);float s=length(M[0]);p=VERTEX*s;v=fract(float(INSTANCE_ID)*.377+dot(floor(MODEL_MATRIX[1].xyz),vec3(0.0)));wn=normalize(M*NORMAL);}
void fragment(){
	vec3 c=texture(ta,UV).rgb;float l=dot(c,vec3(.33));c=mix(vec3(l),c,.6)*tint*1.15;float d=length(VERTEX),nr=smoothstep(5.0,1.0,d);
	float a=n3(p*24.0),b=n3(p*70.0),f=n3(p*240.0);
	// graffi corti in ogni verso, scrostature dove la lamiera gira
	float cu=length(fwidth(wn))/max(length(fwidth(p)),1e-5)*.012;float sc=smoothstep(.73,.77,n3(vec3(p.x*40.0+p.y*170.0,p.y*36.0,p.z*50.0)))*smoothstep(.42,.6,a);
	float ch=max(sc*nr,smoothstep(.60,.72,b*.45+a*.25+clamp(cu,0.0,1.0)*.42));
	c*=.80+.34*f*nr+.16*a;c=mix(c,mix(vec3(.17,.165,.16),vec3(.14,.062,.028),b),ch*.75);
	float r=mix(mix(.66,.88,b),.44,ch*.7);float md=smoothstep(.56,.74,a*.6+b*.3+f*.1+max(-wn.y,0.0)*.12);c=mix(c,mud*(.6+.8*f),md*.75);r=mix(r,.93,md);
	r-=wet*.22*(1.0-md);
	if(snow>0.0){float s=smoothstep(.62,.9,wn.y+(b-.5)*.5)*snow;c=mix(c,vec3(.72,.76,.82),s);r=mix(r,.9,s);}
	vec3 n=texture(tn,UV).xyz;n.xy+=(vec2(f,n3(p*240.0+5.0))-.5)*.20*nr;
	ALBEDO=c;ROUGHNESS=clamp(r,.1,1.0);METALLIC=ch*.4*(1.0-md);SPECULAR=.34;NORMAL_MAP=n;NORMAL_MAP_DEPTH=1.0;
}
