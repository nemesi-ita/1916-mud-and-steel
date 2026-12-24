shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// kind: 0 panno 1 cuoio 2 metallo 3 legno 4 pelle 5 carne 6 occhi 8 mollettiere 9 scarpe 10-12 denti e peli
uniform sampler2D skin0 : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D skin1 : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D skin2 : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cloth_l : filter_linear_mipmap_anisotropic;
uniform sampler2D cloth_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D boot_l : filter_linear_mipmap_anisotropic;
uniform sampler2D boot_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D misc_t : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wool_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wool_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flesh_t : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 mud_c = vec3(.11,.08,.05);
uniform float snow = 0.0;
uniform float wet = .2;
uniform bool gore_mesh = false;
uniform bool hands_only = false;
instance uniform int hide = 0;
instance uniform vec4 st = vec4(.3,.3,0.0,0.0); // variante, fango, sangue, bruciatura
instance uniform float soak = 0.0; // sangue che si allarga nella stoffa dopo la ferita
instance uniform vec4 w0 = vec4(0.0);
instance uniform vec4 w1 = vec4(0.0);
instance uniform vec4 w2 = vec4(0.0);
instance uniform vec4 w3 = vec4(0.0);
instance uniform vec4 w4 = vec4(0.0);
varying vec3 bp;
varying float lay;
varying float hid;
varying flat ivec4 q;
varying vec3 bn;
float h3(vec3 p){p=fract(p*.3183099+.1);p*=17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float f3(vec3 p){return n3(p)*.53+n3(p*2.1+3.0)*.29+n3(p*4.3+7.0)*.18;}
void vertex(){
	q=ivec4(CUSTOM0*255.0+.5);bp=CUSTOM1.xyz;lay=CUSTOM1.w;bn=NORMAL;
	hid=((hide>>q.x)&1)==1?1.0:0.0;
	// la ferita scava davvero: il bordo si solleva, il centro rientra
	if(!gore_mesh)for(int i=0;i<5;i++){vec4 w=i==0?w0:i==1?w1:i==2?w2:i==3?w3:w4;if(w.w>0.0){float d=length(bp-w.xyz)/w.w;VERTEX+=NORMAL*w.w*(.045*smoothstep(.62,.42,d)*smoothstep(.22,.40,d)-.17*smoothstep(.40,.05,d));}}
	if(gore_mesh){bool show=q.w>0&&((hide>>(q.w-1))&1)==1&&hid<.5;hid=0.0;if(!show)VERTEX=vec3(0.0);}
	else if(q.w>0)hid=1.0;
}
void wound(vec4 w,inout float bl,inout float fl,inout float hole){
	if(w.w<=0.0)return;float d=length(bp-w.xyz)/w.w;float n=f3(bp*48.0);float ds=d/(1.0+.42*soak);bl=max(bl,smoothstep(1.35,.62,ds+(n-.5)*.9));fl=max(fl,smoothstep(.42,.24,d+(n-.5)*.35));hole=max(hole,smoothstep(.2,.08,d));
	float dy=w.y-bp.y;float s=length((bp-w.xyz)*vec3(1.0,.0,1.0))/(w.w*.55);if(dy>0.0)bl=max(bl,smoothstep(1.0,.3,s/(1.0+.4*soak)+dy*2.6/(w.w*(8.0+9.0*soak))+(n-.5)*.8)*.85);
}
void fragment(){
	if(hid>.5+(n3(bp*70.0)-.5)*.5)discard;
	int k=q.y;if(k==1&&bp.y>1.50&&((hide>>13)&1)==1)discard; // senza elmo niente sottogola
	vec3 c=COLOR.rgb;float met=COLOR.a,r=float(q.z)/255.0;vec3 nm=vec3(0.0,0.0,1.0);float ao=1.0;vec2 uv=UV;
	vec3 an=abs(bn);vec2 tuv=an.y>.7?bp.xz:(an.x>an.z?bp.zy:bp.xy);
	float dist=length(VERTEX);float n=f3(bp*13.0+st.x*20.0),nf=f3(bp*46.0);float sheen=0.0,sss=0.0;
	if(k==4){vec3 s=st.x<.45?texture(skin0,uv).rgb:st.x<.8?texture(skin1,uv).rgb:texture(skin2,uv).rgb;c*=s*vec3(.96,.86,.80)*(.50+.22*fract(st.x*7.3));nm=texture(skin_n,uv).xyz;nm.xy=(nm.xy-.5)*1.25+.5;r=mix(.60,.78,nf);sss=.20;
		float hd=smoothstep(1.49,1.53,bp.y),po=n3(bp*420.0);float zf=smoothstep(.055,.115,bp.z)*hd;c*=mix(vec3(1.0),vec3(1.10,.82,.74),zf*.55*(.5+n));
		// barba di giorni, fuliggine, terra nelle pieghe
		float bea=hd*smoothstep(1.605,1.575,bp.y)*smoothstep(.02,.07,bp.z)*(.35+.5*fract(st.x*5.9));c*=mix(vec3(1.0),vec3(.60,.60,.64)*(.75+.5*po),bea);
		float soot=smoothstep(.50,.74,f3(bp*19.0+st.x*31.0))*(.35+.5*fract(st.x*3.7)+.4*st.y);c=mix(c,mud_c*(.7+.5*nf),clamp(soot,0.0,.72));r=mix(r,.85,soot*.6);
		if(hd>.5&&bp.y>1.45){
			// attaccatura: piu' alta sulla fronte, scende dietro le orecchie fino alla nuca
			float line=mix(1.600,1.725,smoothstep(-.035,.095,bp.z));float side=smoothstep(.050,.068,abs(bp.x))*smoothstep(.080,.055,bp.z)*smoothstep(-.02,.02,bp.z);line=mix(line,1.640,side*.85);
			float ha=smoothstep(line-.008,line+.014,bp.y+(n3(bp*vec3(300.0,60.0,300.0))-.5)*.022);float hs=fract(st.x*17.1);vec3 hc=hs<.45?vec3(.045,.028,.017):hs<.75?vec3(.10,.062,.030):hs<.92?vec3(.20,.135,.065):vec3(.15,.052,.020);
			c=mix(c,hc*(.45+1.1*n3(bp*vec3(420.0,40.0,420.0))),ha*.93);r=mix(r,.74,ha);sss*=1.0-ha;nm.xy=mix(nm.xy,vec2(.5)+(vec2(n3(bp*vec3(420.0,40.0,420.0)),n3(bp*vec3(420.0,40.0,420.0)+5.0))-.5)*.7,ha);}
		if(bp.y<1.45){c=mix(c,c*vec3(.96,.84,.77),smoothstep(.45,.7,nf)*.6);c=mix(c,mud_c*.8,smoothstep(.46,.72,f3(bp*55.0+3.0))*.45);nm.xy+=(vec2(n3(bp*300.0),n3(bp*300.0+7.0))-.5)*.35;}
		if(soak>0.0){float pl=min(soak,1.0)*.55;c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(1.02,.98,.88),pl);}
		float sweat=smoothstep(.55,.75,n);r-=.10*sweat;c*=1.0-.25*smoothstep(1.62,1.52,bp.y)*step(1.5,bp.y)*smoothstep(.05,.10,bp.z);}
	else if(k==0||k==8){float l=1.0;if(lay>2.5&&lay<3.5){l=texture(cloth_l,uv).r*2.0;nm=texture(cloth_n,uv).xyz;}
		vec3 w=texture(wool_d,tuv*5.0).rgb;float wl=dot(w,vec3(.33))*2.3;vec3 wn=texture(wool_n,tuv*5.0).xyz;float fd=smoothstep(9.0,2.0,dist);nm.xy=(nm.xy-.5)*1.6+.5+(wn.xy-.5)*fd*1.0;
		// pieghe della stoffa: corte e di traverso sugli arti, lunghe sul busto
		if(dist<18.0){vec3 fq=bp*(abs(bp.x)>.23?vec3(26.0,12.0,9.0):vec3(19.0,5.0,19.0))+st.x*9.0;float f0=n3(fq),fx=n3(fq+vec3(.35,.35,.0)),fy=n3(fq+vec3(.0,.45,.35));float fk=smoothstep(18.0,8.0,dist);nm.xy+=vec2(f0-fx,f0-fy)*.70*fk;l*=mix(1.0,.80+.34*f0,fk);}
		bool gear=k==0&&!(lay>2.5&&lay<3.5);float fine=1.0-smoothstep(.6,2.2,length(fwidth(tuv))*2600.0);
		if(gear){ // tela di cotone di zaini, tascapani e cinghie: trama fitta, macchie, spigoli consumati
			vec2 tq=tuv*2100.0;float we=(sin(tq.x)*.5+.5)*(sin(tq.y)*.5+.5);float g1=dot(c,vec3(.33));c=mix(vec3(g1),c,.72)*(.62+.55*f3(bp*21.0+st.x*9.0));c*=mix(1.0,.72+.5*we,fine);nm.xy+=(vec2(n3(bp*150.0),n3(bp*150.0+9.0))-.5)*.35*smoothstep(8.0,2.0,dist);float ew=smoothstep(.55,.80,length(fwidth(bn))*2.2/max(.004,length(fwidth(bp))*38.0));c=mix(c,c*1.35+.012,ew*.6);}
		else{ // saia di lana: righe diagonali fitte, pelucchi
			c=mix(vec3(dot(c,vec3(.33))),c,.80);
			float tw=sin((tuv.x+tuv.y)*1900.0)*.5+.5;c*=mix(1.0,.91+.16*tw,fine*.8);c*=.90+.22*n3(bp*170.0)*smoothstep(4.0,1.0,dist);}
		c*=mix(1.0,l,.95)*mix(1.0,wl,.60*fd+.20)*(.86+.26*n)*(.86+.28*fract(st.x*13.7));r=1.0;sheen=.035;c*=.86;float bs=c.b-c.r;if(bs>.02)c=mix(c,vec3(dot(c,vec3(.30,.45,.25)))*vec3(.90,1.0,1.12),.55);
		if(k==8){float b=abs(fract(bp.y*15.0+atan(bp.z,bp.x-sign(bp.x)*.16)*.16)-.5);c*=.55+.45*smoothstep(0.0,.10,b);}}
	else if(k==9||k==1){float l=k==9?texture(boot_l,uv).r*1.7:1.0;if(k==9)nm=texture(boot_n,uv).xyz;c*=l*(.7+.6*n);r=mix(.42,.72,nf);c=max(c,vec3(.022,.015,.010));c=mix(c,c*2.0+vec3(.035,.022,.013),smoothstep(.60,.80,nf)*.55);if(k==9&&bp.y<.30){float cf=n3(vec3(bp.x*9.0,bp.y*70.0,bp.z*9.0))-.5;nm.y+=cf*.55*smoothstep(.05,.10,bp.y)*smoothstep(.30,.18,bp.y);c*=.8+.5*(cf+.5);}}
	else if(k==2){r=mix(r*.8,.75,nf);c*=.75+.5*n;c=mix(c,vec3(.16,.075,.035),smoothstep(.62,.78,n)*.6);}
	else if(k==3){c*=.7+.6*n3(bp*vec3(60.0,8.0,60.0));r=.62;}
	else if(k==6){vec4 t=texture(misc_t,uv);c=t.rgb*vec3(.34,.32,.30);r=.24;}
	else if(k==10||k==12){if(k==12&&fract(st.x*11.3)>.42)discard;vec4 t=texture(misc_t,uv);if(t.a<.38)discard;float hs=fract(st.x*17.1);vec3 hc=hs<.45?vec3(.045,.028,.017):hs<.75?vec3(.10,.062,.030):hs<.92?vec3(.20,.135,.065):vec3(.15,.052,.020);c=hc*(.55+.9*t.r);r=.7;}
	else if(k==11){c*=texture(misc_t,uv).rgb*vec3(.86,.78,.62);r=.28;}
	else if(k==5){vec3 f=texture(flesh_t,tuv*7.0).rgb;bool bone=COLOR.g>.4;c=bone?mix(vec3(.74,.64,.47),vec3(.35,.03,.02),smoothstep(.42,.66,nf)):mix(f,vec3(.20,.008,.008),smoothstep(.45,.7,n)*.7)*1.15;r=bone?.42:.30+.24*nf;sss=.2;}
	met=k==2?.75:0.0;
	// fango: sale dagli scarponi, si annida nelle pieghe
	if(k!=5&&k!=6&&k!=11){float up=smoothstep(.02,1.25,bp.y);float mh=st.y*mix(1.5,.34,up)+(k==4?-.22:0.0);
		// crosta piena in basso, schizzi minuti piu' su, strofinate su gomiti e ginocchia
		float knee=smoothstep(.13,.03,abs(bp.y-.50))*step(.0,bp.z)+smoothstep(.10,.02,abs(abs(bp.x)-.40))*step(1.0,bp.y);
		float m=smoothstep(.62,.30,nf*.55+n*.35+up*1.25-mh*.75);m=max(m,knee*st.y*smoothstep(.35,.65,nf)*.8);m=max(m,smoothstep(.62,.95,f3(bp*31.0+st.x*40.0)+.10*mh)*.35);m*=k==4?.5:1.0;c=mix(c,mud_c*(.55+.7*nf),clamp(m,0.0,1.0)*.90);r=mix(r,mix(.92,.42,wet*n),m);met*=1.0-m;sheen*=1.0-m;}
	// neve sulle spalle
	if(snow>0.0&&k!=5){vec3 wn=(INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz;float s=smoothstep(.55,.85,wn.y+nf*.4-.25)*snow;c=mix(c,vec3(.72,.76,.82),s);r=mix(r,.9,s);}
	// ferite e sangue
	float bl=0.0,fl=0.0,ho=0.0;wound(w0,bl,fl,ho);wound(w1,bl,fl,ho);wound(w2,bl,fl,ho);wound(w3,bl,fl,ho);wound(w4,bl,fl,ho);
	bl=max(bl,smoothstep(1.02-st.z,1.10-st.z,f3(bp*17.0+st.x*50.0)+.10*st.z));
	if(k!=5){vec3 bc=mix(vec3(.115,.009,.005),vec3(.034,.004,.003),clamp(nf*1.5-.2,0.0,1.0));c=mix(c,(k==0||k==8)?bc*(.55+c):bc,bl*.94);r=mix(r,mix(.24,.52,nf),bl*.92);met*=1.0-bl;sheen*=1.0-bl;
		// bordo raggrumato attorno alla carne viva
		c*=1.0-.55*bl*smoothstep(.55,.95,nf);
		if(fl>0.0){vec3 f=texture(flesh_t,tuv*9.0).rgb;c=mix(c,f*mix(1.25,.75,nf),fl);r=mix(r,.30,fl);c=mix(c,vec3(.030,.001,.001),ho*.92);nm=mix(nm,texture(wool_n,tuv*14.0).xyz,fl*.8);}}
	else {c*=.8+.4*nf;}
	// bruciatura
	if(st.w>0.0){float b=smoothstep(1.05-st.w*1.1,1.2-st.w*1.1,f3(bp*8.0)+.3*st.w);c=mix(c,vec3(.018,.015,.013)*(.6+nf),b);r=mix(r,.88,b);float cr=smoothstep(.022,.0,abs(f3(bp*17.0)-.5))*b*smoothstep(.45,.65,n);c=mix(c,vec3(.26,.03,.02),cr*.8);EMISSION=vec3(1.0,.22,.03)*cr*.35*step(.3,st.w)*(1.0-smoothstep(.8,1.0,st.w));}
	// normale senza tangenti precalcolate
	nm.xy=nm.xy*2.0-1.0;nm.z=sqrt(max(.05,1.0-dot(nm.xy,nm.xy)));vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);vec2 du1=dFdx(uv),du2=dFdy(uv);vec3 N=normalize(NORMAL);vec3 p2=cross(dp2,N),p1=cross(N,dp1);vec3 t=p2*du1.x+p1*du2.x,b2=p2*du1.y+p1*du2.y;float im=inversesqrt(max(max(dot(t,t),dot(b2,b2)),1e-12));if(abs(nm.x)+abs(nm.y)>.01&&dist<40.0)N=normalize(t*im*nm.x-b2*im*nm.y+N*nm.z);
	NORMAL=N;ALBEDO=c;ROUGHNESS=clamp(r-wet*.12,.05,1.0);METALLIC=met;SPECULAR=k==5?.30:mix(k==4?.27:k==6?.12:(k==0||k==8)?.10:.4,.24,bl);AO=ao;SSS_STRENGTH=sss;RIM=sheen;RIM_TINT=.6;
}
