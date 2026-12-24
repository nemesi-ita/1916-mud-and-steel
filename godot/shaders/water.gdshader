shader_type spatial;
// Acqua di fondo trincea e buche: torbida, poco profonda, con il fondo che traspare.
// Il sangue che vi finisce dentro si stempera in nubi rosse, piu' dense dove la macchia e' fresca.
uniform vec3 col=vec3(.045,.035,.022);uniform float rain=0.0;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform vec3 sky=vec3(.52,.55,.58);
uniform vec2 size=vec2(200.0,400.0);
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
	// profondita' stimata dal disegno della pozza: niente copia dello schermo, costa molto meno
	float dw=wp.y-textureLod(hmap,(((p+size*.5)*4.0)+.5)/(size*4.0+1.0),0.0).r;float dep=clamp(dw*4.0+.25*f2(p*.6+3.0),0.0,1.6);
	vec4 sp=texture(splat,vec2(p.x/size.x+.5,p.y/size.y+.5));
	// sangue: si allarga in nubi e si schiarisce diluendosi
	float bl=clamp(sp.g*1.5*(.6+.8*f2(p*2.2+vec2(t*.4,-t*.3)))-.04,0.0,1.6);
	float fr=smoothstep(.15,.9,sp.a);
	vec3 bc=mix(vec3(.115,.014,.011),vec3(.038,.007,.006),clamp(dep*.6,0.0,1.0));
	// vicino alla riva traspare il fondo e il bordo e' irregolare
	vec3 base=mix(col*vec3(1.35,1.18,1.0),col*.62,smoothstep(.0,1.1,dep))*(.7+.6*f2(p*1.5));
	if(dw<.012*f2(p*7.0))discard;
	base=mix(base,bc,clamp(bl*(.55+.45*fr),0.0,.92));
	// riflesso del cielo: cresce quando si guarda di sbieco
	float fres=pow(1.0-clamp(dot(normalize(-VERTEX),normalize((VIEW_MATRIX*vec4(n,0.0)).xyz)),0.0,1.0),4.0);
	vec3 o=mix(base*1.25,sky*(.45+.3*a),clamp(.22*fres,0.0,.22)*(1.0-.5*clamp(bl,0.0,1.0)));
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n),0.0)).xyz);
	ALBEDO=o;ROUGHNESS=mix(.09,.25,clamp(bl,0.0,1.0));SPECULAR=.22;
}
