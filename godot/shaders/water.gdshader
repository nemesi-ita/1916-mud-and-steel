shader_type spatial;
// Acqua di fondo trincea e buche: torbida, poco profonda, con il fondo che traspare.
// Il sangue che vi finisce dentro si stempera in nubi rosse, piu' dense dove la macchia e' fresca.
uniform vec3 col=vec3(.045,.035,.022);uniform float rain=0.0;uniform int det=0;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform vec3 sky=vec3(.52,.55,.58);
uniform vec2 size=vec2(200.0,400.0);
// onde mosse da colpi, passi e corpi: x, z, istante, forza. Spente dalle impostazioni della grafica restano a zero
uniform vec4 onde[24];uniform int nonde=0;uniform float ora=0.0;
varying vec3 wp;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.55+n2(p*2.3+7.0)*.3+n2(p*5.1)*.15;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=wp.xz;float e=.05,t=TIME*.35;
	// increspature lente piu' onde di pioggia
	float a=f2(p*3.0+vec2(t,t*.6)),b=f2((p+vec2(e,0))*3.0+vec2(t,t*.6)),c=f2((p+vec2(0,e))*3.0+vec2(t,t*.6));
	vec3 n=normalize(vec3((a-b)*.6,1.0,(a-c)*.6));
	vec2 k=floor(p*4.0);float ph=fract(TIME*1.2+h2(k)*7.0);vec2 q=fract(p*4.0)-.5;float d=length(q);
	n.xz+=normalize(q+1e-4)*sin((d-ph*.5)*55.0)*smoothstep(.08,.0,abs(d-ph*.5))*(1.0-ph)*.3*rain;
	float schiuma=0.0;
	for(int i=0;i<nonde;i++){
		vec4 u=onde[i];float et=ora-u.z;vec2 r=p-u.xy;float dd=length(r);
		if(et<0.0||et>3.6||dd>4.2)continue;
		float fr2=dd-et*(.75+.18*u.w),lg=mix(46.0,24.0,clamp(u.w*.6,0.0,1.0));
		float en=exp(-fr2*fr2*(30.0/(1.0+et*3.0)))*exp(-et*1.25)*u.w*smoothstep(0.0,.06,dd)/(1.0+dd*.8);
		n.xz+=r/max(dd,.01)*sin(fr2*lg)*en*.85;
		schiuma+=smoothstep(.16*u.w+et*.5,.05*u.w,dd+.06*f2(p*22.0))*exp(-et*5.0)*min(u.w,1.4);
	}
	// profondita' stimata dal disegno della pozza: niente copia dello schermo, costa molto meno
	float dw=wp.y-textureLod(hmap,(((p+size*.5)*4.0)+.5)/(size*4.0+1.0),0.0).r;float dep=clamp(dw*4.0+.25*f2(p*.6+3.0),0.0,1.6);
	vec4 sp=texture(splat,vec2(p.x/size.x+.5,p.y/size.y+.5));
	// sangue: si allarga in nubi e si schiarisce diluendosi
	float bl=clamp(sp.g*1.5*(.6+.8*f2(p*2.2+vec2(t*.4,-t*.3)))-.04,0.0,1.6);
	float fr=smoothstep(.15,.9,sp.a);
	vec3 bc=mix(vec3(.115,.014,.011),vec3(.038,.007,.006),clamp(dep*.6,0.0,1.0));
	// vicino alla riva traspare il fondo e il bordo e' irregolare
	vec3 base=mix(col*vec3(1.35,1.18,1.0),col*.62,smoothstep(.0,1.1,dep))*(.7+.6*f2(p*1.5));
	// riva: da alta in su l'ultimo velo si scioglie nel fango invece di finire con un taglio
	if(det>0){float lim=.004+.034*f2(p*7.0);if(dw<lim*fract(52.9829189*fract(dot(FRAGCOORD.xy+fract(TIME*60.0)*5.588,vec2(.06711056,.00583715)))))discard;}
	else if(dw<.012*f2(p*7.0))discard;
	base=mix(base,bc,clamp(bl*(.55+.45*fr),0.0,.92));
	// riflesso del cielo: cresce quando si guarda di sbieco
	float fres=pow(1.0-clamp(dot(normalize(-VERTEX),normalize((VIEW_MATRIX*vec4(n,0.0)).xyz)),0.0,1.0),4.0);
	vec3 o=mix(base*1.25,sky*(.45+.3*a),clamp(.22*fres,0.0,.22)*(1.0-.5*clamp(bl,0.0,1.0)));
	float ro=mix(.09,.25,clamp(bl,0.0,1.0)),sc=.22;
	if(det>0){
		// limo in sospensione, patina e bolle ferme lungo il bordo; il riflesso e' quello vero del cielo
		float silt=f2(p*.9+vec2(t*.05,-t*.04)+f2(p*2.0)),sh=smoothstep(.10,.0,dw);
		o=mix(col*vec3(.95,.84,.70),col*.26,smoothstep(0.0,.9,dep*.8+silt*.5))*(.75+.5*silt);
		o=mix(o,col*1.25,sh*.6);o=mix(o,bc,clamp(bl*(.55+.45*fr),0.0,.92));
		float sc1=smoothstep(.60,.72,f2(p*2.6+vec2(t*.03))+sh*.16);o=mix(o,col*1.9,sc1*.22);
		float bz=h2(floor(p*34.0)),bd=length(fract(p*34.0)-.5);float bub=step(.90,bz)*smoothstep(.36,.26,bd)*smoothstep(.09,.02,dw)*sc1;o=mix(o,vec3(.16,.14,.11),bub*.6);
		ro=mix(mix(.035,.30,sc1*.7),.22,clamp(bl*.7,0.0,1.0));sc=.55;
	}
	o=mix(o,vec3(.30,.285,.25),clamp(schiuma*.6,0.0,.65));
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n),0.0)).xyz);
	ALBEDO=o;ROUGHNESS=ro;SPECULAR=sc;
}
