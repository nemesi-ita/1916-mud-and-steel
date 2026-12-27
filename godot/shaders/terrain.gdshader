shader_type spatial;
render_mode cull_back, diffuse_burley;
// terreno: altezze da texture (i crateri la modificano), strati di fango, gesso, erba, neve, parete scavata; macchie di sangue e bruciato
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D na : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ma : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nb : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mb : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tw : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nw : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mw : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nc : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mc3 : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float chalk=0.0;uniform float grass=0.0;uniform float snow=0.0;uniform float wet=0.2;uniform float rain=0.0;
uniform vec2 size=vec2(200.0,400.0);uniform sampler2D pit : filter_linear, repeat_disable, hint_default_black;
// 0 = come prima (bassa e media), 1 = rilievo, orme, fango lucido, sponde
uniform int det=0;
uniform sampler2D rum : filter_linear, repeat_disable; // rumori gia' calcolati: vedi rumore.gdshader
uniform sampler2D wlev : filter_linear, repeat_disable; // quota dell'acqua vicina, quanto pesa
varying vec3 wp;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.5+n2(p*2.1)*.3+n2(p*4.4)*.2;}
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
void vertex(){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;float y=H(w.xz)+min(VERTEX.y,0.0);
	// zolle vere vicino all'occhio, al massimo un centimetro e mezzo: la fisica non cambia
	if(det>0){float dv=distance(CAMERA_POSITION_WORLD.xz,w.xz);if(dv<13.0)y+=textureLod(ma,w.xz*.40,3.5).b*.015*smoothstep(13.0,7.0,dv);}
	VERTEX.y=y;wp=vec3(w.x,y,w.z);NORMAL=vec3(0,1,0);}
vec3 un(vec3 n){n.xy=n.xy*2.0-1.0;n.z=sqrt(max(.05,1.0-dot(n.xy,n.xy)));return n;}
// orma di scarpone: x,y = pendenza, z = incavo, w = bordo rialzato
vec4 boot(vec2 p,float dens){
	vec2 g=p*1.45,c=floor(g);float k=h2(c+17.0);if(k>dens)return vec4(0.0);
	float a=(h2(c+3.0)-.5)*1.5+(h2(c+31.0)>.5?3.14:0.0);vec2 cs=vec2(cos(a),sin(a));vec2 q=(fract(g)-.5)/1.45-(vec2(h2(c+5.0),h2(c+8.0))-.5)*.26;
	q=vec2(q.x*cs.x+q.y*cs.y,-q.x*cs.y+q.y*cs.x);q.x+=q.y*q.y*(k>dens*.5?1.1:-1.1);
	vec2 d1=(q-vec2(0.0,.052))/vec2(.047,.098),d2=(q+vec2(0.0,.098))/vec2(.036,.044);float l1=length(d1),l2=length(d2),l=min(l1,l2)*(.90+.22*n2(p*31.0));
	vec2 gr=l1<l2?d1/vec2(.047,.098):d2/vec2(.036,.044);gr=normalize(gr+1e-4);float wall=smoothstep(.78,.98,l)*smoothstep(1.18,1.0,l),rim=smoothstep(1.0,1.18,l)*smoothstep(1.62,1.22,l);
	vec2 sl=gr*(-wall*1.9+rim*.42);sl=vec2(sl.x*cs.x-sl.y*cs.y,sl.x*cs.y+sl.y*cs.x);
	return vec4(sl,smoothstep(1.02,.86,l),rim);
}
void fragment(){
	vec2 p=wp.xz;float e=.22;float hc=H(p);vec3 N=normalize(vec3(H(p-vec2(e,0))-H(p+vec2(e,0)),2.0*e,H(p-vec2(0,e))-H(p+vec2(0,e))));
	float rr=1.9;float low=hc-(H(p+vec2(rr,0))+H(p-vec2(rr,0))+H(p+vec2(0,rr))+H(p-vec2(0,rr)))*.25;float low2=hc-(H(p+vec2(.5,.5))+H(p-vec2(.5,.5))+H(p+vec2(.5,-.5))+H(p+vec2(-.5,.5)))*.25;
	float dst=length(VERTEX),fr=smoothstep(6.0,45.0,dst);vec2 uv=p*.40,uv2=mat2(vec2(.8,-.6),vec2(.6,.8))*p*.127;
	vec4 sp=texture(splat,vec2(p.x/size.x+.5,p.y/size.y+.5)),nz=textureLod(rum,p/size+.5,0.0);float slope=1.0-N.y,big=nz.r,med=nz.g;
	vec2 pd=p;float cav=1.0;
	if(det>0&&dst<8.0&&slope<.4){
		// parallasse: la vista scende fra le zolle fino a due centimetri e mezzo
		vec3 V=normalize(CAMERA_POSITION_WORLD-wp);float k0=smoothstep(8.0,4.5,dst)*smoothstep(.4,.2,slope);vec2 st=-V.xz/max(V.y,.28)*.026*k0/7.0;float z=1.0,ph=1.0,h1=0.0;vec2 dx=dFdx(uv),dy=dFdy(uv);
		for(int i=0;i<7;i++){h1=textureGrad(ma,pd*.40,dx,dy).b;if(h1>=z)break;ph=h1;pd+=st;z-=1.0/7.0;}
		if(h1>=z&&z<1.0){float o=z+1.0/7.0-ph,u=h1-z;pd-=st*(u/max(u+o,1e-3));}
		cav=mix(1.0,smoothstep(-.15,.75,textureGrad(ma,pd*.40,dx,dy).b),k0*.75);uv=pd*.40;uv2=mat2(vec2(.8,-.6),vec2(.6,.8))*pd*.127;
	}
	float two=.30+.45*fr;if(det>0)two=smoothstep(-.22,.22,(nz.a-.62+.30*fr)+(texture(ma,uv2).b-texture(ma,uv).b)*.45);
	vec3 a=mix(texture(ta,uv).rgb,texture(ta,uv2).rgb,two);vec3 t=mix(un(texture(na,uv).xyz),un(texture(na,uv2).xyz),det>0?two:.3);vec3 m=texture(ma,uv).rgb;if(det>0)m=mix(m,texture(ma,uv2).rgb,two);float r=m.r,ao=m.g,hgt=m.b;
	// zone sassose: rompono la ripetizione del fango
	float pb=smoothstep(.50,.60,nz.b+(texture(mc3,p*.55).b-hgt)*.22+(det>0?smoothstep(.08,.45,sp.r)*smoothstep(-.02,.22,low+low2)*.22:0.0))*.9;if(pb>.01){a=mix(a,texture(tc,p*.55).rgb*vec3(.80,.72,.62),pb);t=mix(t,un(texture(nc,p*.55).xyz),pb);vec3 m2=texture(mc3,p*.55).rgb;r=mix(r,m2.r,pb);ao=mix(ao,m2.g,pb);}
	// grana fine vicino all'occhio
	if(dst<9.0){float k1=smoothstep(9.0,2.0,dst);t.xy+=(texture(na,p*2.3).xy-.5)*.9*k1;a*=mix(1.0,.72+.56*texture(ma,p*2.3).b,k1*.7);}
	if(det>0)a*=.74+.52*texture(ma,p*.019).b;
	vec3 ch=vec3(.47,.435,.35)*(.45+.75*med);float cu=chalk*clamp(smoothstep(.02,.16,slope+med*.12-.05)*.8+sp.b*1.3+smoothstep(.5,.62,big)*.25,0.0,1.0)*(.45+.6*med);
	a*=mix(1.15,.78,wet);a=mix(a*vec3(1.0,.93,.82),ch*(.45+a*1.8),cu*.85);
	// erba o neve
	float gr=grass*smoothstep(.30,.48,big*.6+med*.5)*smoothstep(.16,.05,slope)*(1.0-smoothstep(.1,.5,sp.r+sp.b));if(grass>0.0)gr*=1.0-texture(pit,(p+size*.5+.5)/(size+1.0)).r;float sn=snow*1.6*smoothstep(.34,.56,med*.65+big*.55-slope*1.5+(hgt-.5)*.25)*(1.0-smoothstep(.05,.4,sp.r+sp.b*.6))*smoothstep(-.9,.2,low+.5);
	float w=snow>.3?clamp(sn,0.0,1.0):gr;if(w>.01){vec3 b=texture(tb,p*.5).rgb;vec3 mb2=texture(mb,p*.5).rgb;float hb=smoothstep(-.15,.15,w-.5+(mb2.b-hgt)*.5)*step(.01,w);w=mix(w,hb,.7);if(snow>.3){float wv=n2(vec2(p.x*1.3+p.y*.5,p.y*5.5-p.x*1.7));b=vec3(.665,.680,.705)*(.70+.34*b)*(.90+.12*wv+.10*(med-.5));}else b*=vec3(.80,.90,.52);a=mix(a,b,w);t=mix(t,un(texture(nb,p*.5).xyz),w);r=mix(r,snow>.3?.74:.92,w);ao=mix(ao,mb2.g,w);}
	// pareti scavate
	// si guarda anche la faccia vera del triangolo: niente fango stirato sui tagli verticali
	vec3 gn=normalize(cross(dFdx(wp),dFdy(wp)));float gs=1.0-abs(gn.y);float wl=max(smoothstep(.20,.46,slope),smoothstep(.24,.50,gs));if(wl>.01){vec3 an=abs(gn);vec2 wu=an.x>an.z?wp.zy:wp.xy;vec3 wt=texture(tw,wu*.5).rgb;wt=mix(mix(vec3(dot(wt,vec3(.33))),wt,.45)*vec3(.80,.70,.58),ch*(.5+wt),chalk*.75);a=mix(a,wt*mix(1.0,.55,wet*.7),wl);t=mix(t,un(texture(nw,wu*.5).xyz),wl);vec3 mm=texture(mw,wu*.5).rgb;r=mix(r,mm.r,wl);ao=mix(ao,mm.g,wl);}
	// bruciato e terra smossa
	a*=mix(1.0,.26,clamp(sp.r,0.0,1.0)*(.6+.4*med));r=mix(r,.96,sp.r*.6);
	// acqua: umido nelle conche, pozze dove il suolo e' piatto e basso
	float wt2=clamp(wet*smoothstep(.10,-.45,low+(med-.5)*.35+low2*2.0),0.0,1.0);float pud=smoothstep(.52,.70,wt2*(1.0-slope*7.0)+(.5-hgt)*.22)*step(.25,wet);a*=mix(1.0,.48,max(wt2,wet*.35));r=mix(r,.38,clamp(wt2*.9+wet*.25,0.0,1.0)*(1.0-w));
	if(det>0){
		// sponda: vicino all'acqua la terra e' intrisa
		vec2 wq=texture(wlev,vec2(p.x/size.x+.5,p.y/size.y+.5)).rg;float bank=wq.g*smoothstep(.30,.02,wp.y-wq.r+(med-.5)*.16);
		// chiazze asciutte e bagnate, un velo d'acqua negli incavi della grana
		float W=clamp(wet*.75+wt2*.7+(med-.5)*1.1+(big-.5)*.5-.12,0.0,1.0)*smoothstep(.05,.3,wet);W=max(W,bank)*(1.0-w*.85);
		vec4 bo=vec4(0.0);if(dst<11.0&&slope<.12&&wl<.05){bo=boot(p,.80*smoothstep(.34,.52,n2(p*.21+61.0)))*smoothstep(11.0,7.0,dst)*(1.0-pud);t.xy+=vec2(bo.x,-bo.y)*mix(1.0,.72,w);cav*=1.0-.55*bo.z;a=mix(a,a*mix(vec3(1.0),vec3(.60,.64,.72),bo.z),w);pb*=1.0-bo.z;}
		float film=smoothstep(.0,.16,W*.74-hgt+bo.z*.30*W);film*=1.0-smoothstep(.10,.34,slope);
		a*=mix(1.14,.60,W);a*=1.0+bo.w*.12;r=mix(r,mix(.92,.46,W),.7*(1.0-w));r=mix(r,.13,film*.85);t.xy*=1.0-film*.62;
	}
	// sangue
	// impregna la terra scurendola, si raccoglie nelle cavita' della grana, ai bordi si rompe in macchie
	float bd=0.0,bp2=0.0;
	if(sp.g>.002){float bn=n2(p*2.3+9.0)*.45+n2(p*6.1)*.33+n2(p*15.0)*.22;float bg=sp.g*(.45+1.15*bn);
	// sulle pareti la macchia vista dall'alto si stirerebbe a strisce: restano schizzi, piu' fitti in basso
	if(wl>.01){vec2 q=vec2(p.x+p.y,wp.y);float ws=smoothstep(.56,.74,n2(q*5.0)*.55+n2(q*vec2(17.0,8.0))*.45);bg*=mix(1.0,ws*.8,wl);}bd=smoothstep(.30,.72,bg+(.5-hgt)*.45*step(.02,sp.g));vec3 bc=mix(vec3(.074,.0055,.0035),vec3(.018,.0025,.002),smoothstep(.30,.80,bn));a*=mix(vec3(1.0),vec3(.42,.15,.105),smoothstep(.10,.42,bg));a=mix(a,bc*(.6+.6*m.r),bd*.92);r=mix(r,mix(.34,.72,n2(p*5.0)),bd*.9);
	// pozza di sangue: liscia, riflette; attorno resta impregnato e opaco
	bp2=det>0?smoothstep(.80,.97,sp.g+(.5-hgt)*.18)*smoothstep(.09,.03,slope):0.0;if(bp2>0.0){a=mix(a,vec3(.046,.0030,.0021)*(.55+.9*bn),bp2);r=mix(r,.30,bp2);t=mix(t,vec3(0.0,0.0,1.0),bp2*.9);cav=mix(cav,1.0,bp2);ao=mix(ao,1.0,bp2);}}
	if(pud>0.0){vec3 mc=mix(vec3(.050,.038,.024),ch*.22,chalk*.6);mc*=det>0?.55:1.0;a=mix(a,mc+sp.g*vec3(.040,.0,.0),pud);r=mix(r,.03,pud);vec2 rp=vec2(n2(p*9.0+TIME*.6)-.5,n2(p*9.0+7.0-TIME*.5)-.5)*.05;if(rain>0.0){vec2 c=floor(p*5.0);float ph=fract(TIME*1.3+h2(c)*7.0);vec2 q=fract(p*5.0)-.5+(vec2(h2(c+3.0),h2(c+9.0))-.5)*.5;float d=length(q);rp+=normalize(q+1e-4)*sin((d-ph*.5)*60.0)*smoothstep(.07,.0,abs(d-ph*.5))*(1.0-ph)*.35*rain;}t=mix(t,vec3(rp,1.0),pud);N=normalize(mix(N,vec3(0,1,0),pud*.9));ao=mix(ao,1.0,pud);}
	a*=mix(.62,1.0,smoothstep(-1.7,-.15,low));
	vec3 T=normalize(cross(vec3(0,0,-1),N)+vec3(1e-4,0,0)),B=cross(N,T);vec3 q=normalize(T*t.x*1.25+B*t.y*1.25+N*t.z);
	NORMAL=normalize((VIEW_MATRIX*vec4(q,0.0)).xyz);ALBEDO=a*mix(.72,1.0,cav);ROUGHNESS=clamp(r,.03,1.0);AO=ao*cav*mix(.55,1.0,smoothstep(-1.4,-.05,low));AO_LIGHT_AFFECT=.35;SPECULAR=max(mix(mix(.35,.18,bd),.26,pud),bp2*.10);SPECULAR*=1.0-.6*bp2;
}
