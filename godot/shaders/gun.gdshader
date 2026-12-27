shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// armi: noce oliato con venatura e ammaccature, acciaio brunito consumato sugli spigoli, sporco nelle rientranze
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 chr=vec4(0,1,0,0);uniform vec4 chm=vec4(0,0,1,0);
uniform bool has_t=true;uniform bool has_n=true;uniform bool has_r=true;uniform bool has_m=true;
uniform vec3 flatc=vec3(.1);
uniform float wz=-9.0; // davanti a questa quota niente legno
uniform float wood_f=-1.0; // -1 da texture, 0 tutto metallo, 1 tutto legno
uniform vec3 wa=vec3(.040,.017,.0075);uniform vec3 wb=vec3(.225,.100,.040); // noce scuro e chiaro
uniform vec3 steel=vec3(.060,.066,.076);uniform float white=0.0; // acciaio brunito o lasciato lucido
uniform float mean=.18;uniform float rmin=.16;uniform float mk=1.0;uniform float wear=.5;uniform float mud=.18;uniform vec3 mudc=vec3(.10,.075,.045);uniform float wet=.2;
instance uniform float blood=0.0;
varying vec3 p;varying vec3 on;
float h3(vec3 q){q=fract(q*.3183099+.1);q*=17.0;return fract(q.x*q.y*q.z*(q.x+q.y+q.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;on=NORMAL;
	// coordinate dell'arma, in metri: servono a venatura e graffi, uguali per ogni modello
	mat3 M=mat3(MODEL_MATRIX);p=VERTEX*vec3(length(M[0]),length(M[1]),length(M[2]));}
void fragment(){
	vec3 c=has_t?texture(ta,UV).rgb:flatc;float ro=has_r?dot(texture(tr,UV),chr):.55;float me=has_m?dot(texture(tm,UV),chm):(wood_f>.5?0.0:1.0);
	float lu=dot(c,vec3(.3,.55,.15)),rel=clamp(lu/max(mean,.01),.25,2.6);
	float hu=smoothstep(.012,.060,c.r-c.b*1.28);float wd=wood_f<-1.5?hu:(wood_f<0.0?hu*(1.0-smoothstep(.35,.75,me)):wood_f);
	wd*=smoothstep(wz-.01,wz+.01,p.z);
	float dist=length(VERTEX),nr=1.0-smoothstep(.9,3.5,dist);
	float a=n3(p*vec3(23.0,23.0,23.0)),b=n3(p*71.0),d=n3(p*260.0);
	// spigolo: quanto gira la superficie in un millimetro
	float cu=length(fwidth(NORMAL))/max(length(fwidth(VERTEX)),1e-5);float ed=smoothstep(60.0,240.0,cu)*smoothstep(.30,.62,a*.6+b*.4);
	// asse lungo dell'arma: la venatura lo segue
	vec3 g=vec3(p.x*1.0,p.y*1.0,p.z*.055);vec3 ab=abs(on);if(ab.x+ab.y>0.0)g=p*vec3(1.0,1.0,.06);
	float fig=n3(g*vec3(46.0,46.0,46.0)+n3(p*vec3(6.0,6.0,3.0))*2.6),pore=n3(g*vec3(420.0,420.0,300.0)),band=.5+.5*sin((p.y*190.0+n3(p*vec3(14.0,14.0,3.0))*9.0));
	vec3 wc=mix(wa,wb,clamp(.18+.42*fig+.20*band*fig+.20*(rel-.8),0.0,1.0));wc*=mix(1.0,.62,smoothstep(.62,.80,pore)*nr);
	float grip=smoothstep(.10,.0,abs(p.z+.02))*.35;wc*=1.0-grip*.5; // unto delle mani
	float dent=smoothstep(.70,.80,n3(p*39.0+5.0));wc=mix(wc,wb*1.35,dent*.30*wear);wc=mix(wc,wb*1.5+.02,ed*.35);
	float wr=mix(.40,.66,fig)+.10*dent-.12*grip+.10*(pore-.5);
	// acciaio
	float scr=smoothstep(.80,.93,n3(vec3(p.x*330.0,p.y*330.0,p.z*9.0)))*.6+smoothstep(.84,.95,n3(vec3(p.x*40.0,p.y*300.0,p.z*220.0)))*.4;
	vec3 bare=vec3(.30,.29,.275);vec3 sc=mix(steel*(.55+.65*rel),bare*(.45+.4*rel),white);sc*=.80+.40*a;
	float wn=clamp(ed*.95*wear+scr*.40*wear*nr+smoothstep(1.7,2.6,rel)*.35,0.0,1.0);sc=mix(sc,bare,wn);
	float ru=smoothstep(.70,.88,a*.55+b*.45)*(.38-.25*white);sc=mix(sc,vec3(.115,.052,.022)*(.7+.6*d),ru*.75);
	float sr=mix(mix(.34,.52,b),mix(.30,.46,d),wn)+ru*.35+(ro-.5)*.12;float sm=mix(.92,.96,wn)*(1.0-ru*.85);
	vec3 o=mix(sc,wc,wd);float R=mix(sr,wr,wd),Me=sm*(1.0-wd);
	// polvere e fango nelle rientranze e sotto
	float cav=smoothstep(1.0,.45,rel)*.55+smoothstep(.55,.8,n3(p*17.0+9.0))*.6;float md=clamp(mud*(cav*1.2+smoothstep(.1,-.9,on.y)*.25)*(.6+.8*b),0.0,.88);
	o=mix(o,mudc*(.6+.7*d),md);R=mix(R,mix(.94,.55,wet),md);Me*=1.0-md;
	if(blood>.01){float bl=smoothstep(1.02-blood,1.12-blood,n3(p*33.0)*.65+b*.35);o=mix(o,vec3(.085,.006,.004),bl*.94);R=mix(R,.26,bl);Me*=1.0-bl;}
	vec3 nm=has_n?texture(tn,UV).xyz:vec3(.5,.5,1.0);
	NORMAL_MAP=nm;NORMAL_MAP_DEPTH=1.15;
	// rilievo fine: pori del legno e segni di lima
	vec3 bu=vec3(pore-.5,d-.5,n3(p*310.0+3.0)-.5)*nr*(wd>.5?.16:.055);
	if(!has_n)NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bu,0.0)).xyz);
	ALBEDO=o;ROUGHNESS=clamp(R-.10*wet*(1.0-wd),mix(rmin,.16,wd),1.0);METALLIC=clamp(Me*mk,0.0,1.0);SPECULAR=mix(.5,.34,wd);
	AO=clamp(.45+.6*rel,.45,1.0);AO_LIGHT_AFFECT=.25;
}
