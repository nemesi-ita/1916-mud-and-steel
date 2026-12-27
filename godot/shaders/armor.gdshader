shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// lamiera chiodata: vernice scheggiata ai bordi, colature di ruggine, fango dal basso, fuliggine quando brucia
// COLOR.a: 1 vernice, .5 legno, 0 acciaio nudo. UV2 = misure della lastra in metri
uniform sampler2D tr : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tw : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int camo=0; // 1 schema Solomon inglese, 2 chiazze francesi, 3 grigio tedesco
uniform vec3 mud=vec3(.10,.075,.045);uniform float wet=.2;uniform float mudh=1.1;
instance uniform float burnt=0.0;
instance uniform float brace=1.0; // le braci si spengono
varying vec3 p;varying vec3 on;varying vec4 vc;
float h3(vec3 q){q=fract(q*.3183099+.1);q*=17.0;return fract(q.x*q.y*q.z*(q.x+q.y+q.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){p=VERTEX;on=NORMAL;vc=COLOR;}
void fragment(){
	vec3 an=abs(on);vec2 uv=an.y>.7?p.xz:(an.x>an.z?p.zy:p.xy);
	vec3 rt=texture(tr,uv*.9).rgb;float rl=dot(rt,vec3(.33));
	float a=n3(p*2.1),b=n3(p*7.3),c=n3(p*31.0),d=n3(p*120.0);
	vec3 pa=vc.rgb;
	if(vc.a>.75&&camo>0){
		float q=n3(p*vec3(.95,1.25,.80)+3.0)*.72+n3(p*2.3+9.0)*.28;
		if(camo==1){vec3 c1=vec3(.125,.112,.048),c2=vec3(.155,.072,.036),c3=vec3(.30,.215,.150),c4=vec3(.066,.082,.044);
			pa=q<.36?c1:(q<.50?c2:(q<.62?c4:c3));float l=min(min(abs(q-.36),abs(q-.50)),abs(q-.62));pa=mix(vec3(.014),pa,smoothstep(.006,.011,l));}
		else if(camo==2){vec3 c1=vec3(.085,.105,.098),c2=vec3(.150,.120,.062),c3=vec3(.070,.082,.040);pa=q<.40?c1:(q<.56?c2:c3);float l=min(abs(q-.40),abs(q-.56));pa=mix(vec3(.012),pa,smoothstep(.005,.010,l));}
		else pa=mix(vec3(.105,.112,.090),vec3(.082,.090,.074),smoothstep(.4,.6,q));
		pa*=vc.r/.10;
	}
	pa*=.78+.30*a+.14*c;
	// bordi della lastra: vernice saltata, ruggine che cola
	vec2 sz=max(UV2,vec2(.001));vec2 e2=min(UV,1.0-UV)*sz;float e=min(e2.x,e2.y);float ed=smoothstep(.030,.0,e+(b-.5)*.030+(c-.5)*.018);
	float chip=max(ed*.85,smoothstep(.735,.80,b*.55+c*.45));
	float drip=smoothstep(.50,.80,n3(vec3(p.x*19.0,p.y*1.3,p.z*19.0)))*smoothstep(.40,.72,a)*step(an.y,.7);
	vec3 o=pa;float r=.72-.14*c,m=0.0;
	if(vc.a>.75){vec3 ru=rt*vec3(1.05,.72,.50)*.9;o=mix(o,ru,clamp(drip*.55+chip*.55,0.0,.9));float br=chip*smoothstep(.45,.62,d)*.8;o=mix(o,vec3(.20,.19,.18),br);m=br*.85;r=mix(r,.42,br);r=mix(r,.88,drip*.5);
		o*=1.0-.42*smoothstep(.05,.0,e); }
	else if(vc.a>.3){o=texture(tw,uv*1.1).rgb*pa*3.4;r=.82;}
	else{o=mix(pa,rt*vec3(.95,.70,.52)*.7,smoothstep(.42,.70,b*.6+c*.4)*.75);m=.82*(1.0-smoothstep(.42,.70,b*.6+c*.4));r=.40+.25*c;}
	// fango
	float mh=1.0-smoothstep(.10,mudh,p.y+(a-.5)*.9+(b-.5)*.5);float sp=smoothstep(.70,.78,b*.45+c*.55)*(1.0-smoothstep(.4,2.0,p.y));float up=smoothstep(.6,.95,on.y)*smoothstep(.35,.7,a)*.55;
	float md=clamp(max(max(mh,sp),up)*.95,0.0,.95);o=mix(o,mud*(.55+.75*c)*(1.0+.3*b),md);r=mix(r,mix(.95,.55,wet*b),md);m*=1.0-md;
	o*=mix(1.0,.78,wet);r=clamp(r-.18*wet*(1.0-md),.2,1.0);
	if(burnt>0.0){float q=smoothstep(1.05-burnt*1.1,1.25-burnt*1.1,n3(p*1.7)*.6+p.y*.16+.2*b);o=mix(o,vec3(.014,.012,.011)*(.6+d),q);r=mix(r,.95,q);m*=1.0-q;float g=smoothstep(.60,.82,n3(p*17.0)*.62+n3(p*5.0+vec3(0.0,-TIME*.12,0.0))*.42)*q*burnt*brace;EMISSION=vec3(1.0,.17,.02)*g*g*.5*(.8+.2*sin(TIME*3.0+p.x*5.0+p.z*9.0));}
	vec3 nt=texture(tn,uv*.9).xyz*2.0-1.0;vec3 N=NORMAL;vec3 wn=on+vec3(0.0);
	vec3 T=an.y>.7?vec3(1,0,0):(an.x>an.z?vec3(0,0,1):vec3(1,0,0)),B=an.y>.7?vec3(0,0,1):vec3(0,1,0);float k=vc.a>.3&&vc.a<.75?.25:(.38+.5*md);
	NORMAL=normalize(N+(VIEW_MATRIX*(MODEL_MATRIX*vec4(T*nt.x*k+B*nt.y*k,0.0))).xyz);
	ALBEDO=o;ROUGHNESS=r;METALLIC=m;SPECULAR=.38;AO=mix(.55,1.0,smoothstep(0.0,.05,e));AO_LIGHT_AFFECT=.2;
}
