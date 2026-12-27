shader_type spatial;
render_mode cull_disabled;
// legno, tela, corteccia, lamiera: istanze con tinta variata, sporco dal basso e bagnato
uniform sampler2D td : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint=vec3(1.0);uniform vec2 rep=vec2(1.0);uniform float wet=.2;uniform float metal=0.0;uniform float snow=0.0;uniform vec3 mud=vec3(.1,.08,.05);uniform float dirt=.35;uniform bool flat_tex=false;uniform float slide=3.0;uniform float sat=1.0;
uniform int kind=0; // 1 graticcio, 2 sacco, 3 asse, 4 lamiera, 5 tronco spezzato, 6 graticcio fine (UV2 = ramo, taglio), 7 scatola di legno
uniform sampler2D hmap : filter_linear, repeat_disable;uniform vec2 size=vec2(200.0,400.0);
uniform vec3 dim=vec3(1.0);uniform vec3 cen=vec3(0.0);
varying vec2 pu;varying float gnd;varying float bare;varying float rw;varying vec3 lp;varying flat float v;varying vec3 wp;varying vec3 wn;
float h3(vec3 q){q=fract(q*.3183099+.1);q*=17.0;return fract(q.x*q.y*q.z*(q.x+q.y+q.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz;v=fract(sin(dot(o.xz,vec2(12.9898,78.233))+o.y*3.7)*4375.5);lp=VERTEX;
	if(kind==1){
		// rami passati davanti e dietro ai paletti, storti e di spessore diverso
		rw=floor((VERTEX.y-NORMAL.y*.04+.73)*9.0);if(abs(NORMAL.x)<.7&&abs(VERTEX.x)<.575){float row=rw;float ph=mod(row,2.0)*3.1416;VERTEX.z+=sin(VERTEX.x*8.2+ph)*.030;VERTEX.y+=(n3(vec3(VERTEX.x*2.4+row*7.0,row,v*9.0))-.5)*.055;VERTEX+=NORMAL*(n3(vec3(VERTEX.x*9.0,row*3.0,v*5.0))-.45)*.016;}
		else VERTEX+=NORMAL*(n3(VERTEX*vec3(20.0,6.0,20.0))-.4)*.014;
	}else if(kind==2){
		// ogni sacco ha la sua forma: gobbe, cedimenti, bordo schiacciato
		vec3 q=VERTEX*vec3(6.0,9.0,7.0)+v*37.0;VERTEX+=NORMAL*(n3(q)-.5)*.045;VERTEX.y-=.035*smoothstep(.10,.30,abs(VERTEX.x))*(.4+v);
	}else if(kind==4){VERTEX+=NORMAL*(n3(vec3(VERTEX.xy*2.2,v*20.0))-.5)*.05;}
	if(kind==3||kind==7){
		// ogni pezzo prende dalla trama una tavola sola, lungo la vena: niente nodi e chiodi sempre nello stesso punto
		vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)),D=dim*s,q=(VERTEX-cen)*s,an=abs(NORMAL);
		int la=D.x>=D.y?(D.x>=D.z?0:2):(D.y>=D.z?1:2),na=an.x>.5?0:(an.y>.5?1:2),oa=na==la?(na+2)%3:3-la-na,ll=na==la?(na+1)%3:la;
		float nb=max(1.0,floor(D[oa]/.24+.5)),vv=v+float(na)*.137;pu=vec2(.0597+(floor(fract(vv*3.7)*9.0)+nb*.5+q[oa]/max(D[oa],1e-3)*(nb-.09))/9.0,q[ll]*.62+vv*7.0);
		vec3 ta=vec3(0.0),bi=vec3(0.0);ta[oa]=1.0;bi[ll]=1.0;TANGENT=ta;BINORMAL=bi;
	}
	if(kind==6){rw=UV2.x;VERTEX.y+=(n3(vec3(VERTEX.x*2.1+rw*7.0,rw,v*9.0))-.5)*.035;VERTEX.z+=(n3(vec3(VERTEX.x*1.7,rw*3.0,v*13.0))-.5)*.03;}
	bare=kind==5?UV2.x:(kind==6?UV2.y:0.0);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
	if(kind==2){
		// il sacco sull'orlo cede dove sotto non ha terra
		float dz=clamp(H(o.xz)-H(wp.xz),0.0,.34);VERTEX.y-=dz*.24;wp.y-=dz*.24;
	}
	// quota del fondo davanti al pezzo
	vec2 z=normalize(MODEL_MATRIX[2].xz+vec2(1e-5));gnd=min(H(wp.xz+z*.5),H(wp.xz-z*.5));
	UV=UV*rep+(flat_tex?vec2(0.0):vec2(0.0,v*slide));
}
void fragment(){
	vec2 uv=UV;float rv=v;if(kind==3||kind==7)uv=pu;
	if(kind==1){float row=floor(rw+.5);rv=fract(sin(row*17.3+v*51.0)*913.7);uv=vec2(lp.y*4.6+row*.31,lp.x*.75+row*.37+v);}
	if(kind==6){float row=floor(rw+.5);rv=fract(sin(row*17.3+v*51.0)*913.7);uv=vec2(UV.x+row*.31,UV.y+row*.37+v);}
	vec3 c=flat_tex?vec3(1.0):texture(td,uv).rgb;c=mix(vec3(dot(c,vec3(.33))),c,sat);vec3 m=flat_tex?vec3(.85,1.0,.5):texture(tm,uv).rgb;c*=tint*(.66+.60*rv);
	vec3 n=flat_tex?vec3(.5,.5,1.0):texture(tn,uv).xyz;float r=m.r;
	float n0=n3(wp*vec3(11.0,2.6,11.0)),n1=n3(wp*vec3(34.0,9.0,34.0)),n9=n3(wp*90.0);float k=n0*.55+n1*.3+n9*.15;
	if(kind==1||kind==6){c=mix(c,c*vec3(1.25,1.12,.88)*1.25,smoothstep(.62,.75,n3(vec3(lp.x*5.0,floor(rw+.5)*3.0,v*9.0))));} // corteccia saltata
	if(kind==6)c=mix(c,vec3(.33,.27,.18)*(.6+.7*n1),bare); // punta tagliata
	if(kind==2){c*=.80+.40*n3(wp*7.0);} // tela macchiata
	if(kind==4){float ru=smoothstep(.40,.72,n3(wp*vec3(3.0,1.2,3.0))*.7+n1*.3);c=mix(vec3(dot(c,vec3(.33)))*vec3(.86,.85,.82),c*vec3(1.05,.86,.72),ru);r=mix(r*.75,r,ru);float dr=smoothstep(.62,.80,n3(vec3(wp.xz*26.0,wp.y*1.1)));c*=1.0-.40*dr;}
	if(kind==5){
		// corteccia strappata a lembi, legno vivo sulle rotture, carbonizzato dove ha preso la vampata
		float st=n3(vec3(lp.xz*5.0,lp.y*.55+v*17.0)),lem=smoothstep(.56,.62,st+(k-.5)*.22);float nu=max(bare,lem*.85);
		vec3 lw=vec3(.36,.29,.20)*(.55+.75*n3(vec3(lp.x*46.0,lp.y*2.2,lp.z*46.0)));lw=mix(lw,vec3(dot(lw,vec3(.33)))*vec3(.92,.94,.95),.55*(1.0-bare));c=mix(c*.85,lw,nu);
		float ch=smoothstep(.50,.66,n3(vec3(lp.xz*1.7+v*9.0,lp.y*.8))*.8+k*.25);c*=mix(1.0,.17,ch*(1.0-bare*.5));r=mix(r,.72,nu);n=mix(n,vec3(.5+(n1-.5)*.4,.5,1.0),nu*.6);
	}
	float ao=m.g;
	// il fango risale dal fondo: crosta in basso, schizzi piu' su, umido per capillarita'
	float up=wp.y-gnd;float cr=smoothstep(.34,.02,up+(k-.5)*.55);float sp=smoothstep(.66,.74,n1*.55+n9*.45)*smoothstep(1.15,.15,up);float da=smoothstep(.85,.10,up+(n0-.5)*.5);
	c*=1.0-.38*da;ao*=mix(.62,1.0,smoothstep(-.05,.45,up));
	float d=max(smoothstep(.75-dirt,1.0-dirt*.6,k)*.62,max(cr*.94,sp*.80));c=mix(c,mud*(.75+.9*k),d);r=mix(r,mix(.92,.55,wet),d);n=mix(n,vec3(.5+(n1-.5)*.35,.5+(n9-.5)*.35,1.0),cr*.8);
	c*=mix(1.0,.68,wet);r=mix(r,.42,wet*.8*k);
	if(snow>0.0&&FRONT_FACING){float s=smoothstep(.6,.85,(kind==5?max(wn.y,dot(wn,vec3(-.72,.25,.64))*.82):wn.y)+k*.4-.2)*snow;c=mix(c,vec3(.65,.67,.70),s);r=mix(r,.8,s);}
	ALBEDO=c;ROUGHNESS=r;METALLIC=metal*(1.0-min(1.0,d*1.4));AO=ao;AO_LIGHT_AFFECT=.35;NORMAL_MAP=n;NORMAL_MAP_DEPTH=flat_tex?0.0:(kind==1||kind==6?1.1:1.5);SPECULAR=.32;
}
