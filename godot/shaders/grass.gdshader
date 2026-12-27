shader_type spatial;
render_mode cull_disabled, diffuse_burley, skip_vertex_transform;
// erba attorno alla camera, piantata sulla mappa delle altezze: i crateri la cancellano
// UV.x = altezza nello stelo, UV.y = 0 filo, 1 petalo, 2 spiga secca
uniform sampler2D hmap : filter_linear, repeat_disable;uniform sampler2D splat : filter_linear, repeat_disable;uniform sampler2D pit : filter_linear, repeat_disable;
uniform sampler2D rum : filter_linear, repeat_disable; // rumori gia' calcolati: vedi rumore.gdshader
uniform float ora=0.0; // istante per l'erba lontana, che non usa TIME (vedi World._gmat)
uniform vec2 cam;uniform float S=46.0;uniform float inner=-1.0;uniform float grass=1.0;uniform bool poppy=false;uniform vec4 gu0=vec4(0,0,0,-99);uniform vec4 gu1=vec4(0,0,0,-99);uniform float gut=0.0;uniform float vento=1.0;uniform vec2 size=vec2(200.0,400.0);
varying vec3 col;varying float vt;varying float lat;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.5+n2(p*2.1)*.3+n2(p*4.4)*.2;}
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
// onda d'urto: un fronte che corre a trenta metri al secondo e si smorza
vec2 onda(vec2 w,vec4 g){float a=gut-g.w;if(a<0.0||a>2.2)return vec2(0.0);vec2 d=w-g.xy;float l=length(d)+.01,r=a*30.0;return d/l*smoothstep(r,r-3.0,l)*smoothstep(g.z*1.6,g.z*.3,l)*exp(-a*2.2)*(.75+.25*sin(a*22.0-l));}
void vertex(){
	vec4 o=INSTANCE_CUSTOM;vec2 w=MODEL_MATRIX[3].xz;float hw=h2(w*3.7);o.w=fract(o.w+hw);o.z=fract(o.z+hw*5.3);
	float dc=distance(w,cam),k=smoothstep(S*.5,S*.5-7.0,dc)*step(max(abs(w.x)-size.x*.5+2.0,abs(w.y)-size.y*.5+2.0),0.0)*smoothstep(inner,inner+5.0,dc);
	float big=0.0,med=0.0,gm=0.0;
	if(k>0.0){vec4 nz=textureLod(rum,w/size+.5,0.0);big=nz.r;med=nz.g;gm=grass*smoothstep(.30,.48,big*.6+med*.5);if(poppy)gm*=smoothstep(.50,.60,f2(w*.23+31.0));gm*=1.0-textureLod(pit,(w+size*.5+.5)/(size+1.0),0.0).r;k*=step(o.w*.75+.12,gm);}
	if(k<=0.0||(UV.y>1.5&&fract(o.w*57.0)>.42)){VERTEX=vec3(0.0,0.0,1e4);col=vec3(0.0);vt=0.0;}
	else{
		float e=.3,h0=H(w);vec2 g=vec2(H(w+vec2(e,0))-H(w-vec2(e,0)),H(w+vec2(0,e))-H(w-vec2(0,e)))/(2.0*e);float sl=1.0-1.0/sqrt(1.0+dot(g,g));vec4 sp=textureLod(splat,vec2(w.x/size.x+.5,w.y/size.y+.5),0.0);
		gm*=smoothstep(.13,.04,sl)*(1.0-smoothstep(.1,.4,sp.r+sp.b));float lw=h0-(H(w+vec2(1.5,0))+H(w-vec2(1.5,0))+H(w+vec2(0,1.5))+H(w-vec2(0,1.5)))*.25;gm*=smoothstep(-.42,-.16,lw);
		k*=step(o.w*.75+.12,gm)*(.65+.75*fract(o.w*17.3))*(.6+med*.9);
		float a=o.z*6.283,c=cos(a),s=sin(a),t=UV.x;mat2 R=mat2(vec2(c,-s),vec2(s,c));vec3 v=VERTEX*k;v.xz=R*v.xz;vec3 n=NORMAL;n.xz=R*n.xz;
		// raffiche che corrono sul campo piu' un tremito proprio di ogni ciuffo: la punta si piega, la radice no
		vec2 wd=normalize(vec2(.8,.6));float gust=n2(w*.13-wd*TIME*1.1);float sw=(.25+1.15*gust*gust)*.13*vento+.022*sin(TIME*(2.3+o.x*1.6)+o.y*6.283+w.x*.6);
		// la corolla e' tutta in cima allo stelo: si sposta intera
		float tb=poppy&&UV.y>.5?1.0:t;lat=UV2.y;
		vec2 bend=(wd*sw+vec2(.02*sin(TIME*1.9+o.x*6.0),.02*cos(TIME*1.5+o.y*6.0)))*tb*tb*k+(onda(w,gu0)+onda(w,gu1))*.30*tb*tb*k;v.xz+=bend;v.y-=dot(bend,bend)*1.4+sw*.10*tb*tb*k;
		VERTEX=(VIEW_MATRIX*vec4(v+vec3(w.x,h0-.015,w.y),1.0)).xyz;
		// luce morbida: quasi la normale del suolo, appena inclinata come il filo
		if(dot(VERTEX,(VIEW_MATRIX*vec4(n,0.0)).xyz)>0.0)n=-n;NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(0,1,0)+n*(inner>0.0?.06:.42)),0.0)).xyz);
		float vr=fract(o.w*7.7+UV2.x),dry=clamp(vr*vr*.75+smoothstep(.50,.72,n2(w*.055+9.0)*.7+med*.3)*.55+sp.r*2.0,0.0,1.0);
		vec3 rt=inner>0.0?vec3(.085,.092,.036):vec3(.058,.060,.026);
		if(poppy){
			// papaveri, senape selvatica, fiordalisi: i fiori descritti nei diari del 1° luglio
			float sp2=fract(o.w*23.7+UV2.x*1.7);vec3 fc=sp2<.80?vec3(.27,.012,.006)*(.75+.5*fract(o.w*91.0)):(sp2<.93?vec3(.27,.19,.030):vec3(.050,.055,.17));
			col=UV.y>.5?mix(fc*vec3(.10,.25,.3)*.5,fc*(.65+.6*vr),smoothstep(.15,.50,t)):vec3(.10,.13,.04);
		}
		else if(UV.y>1.5)col=mix(vec3(.13,.115,.05),vec3(.33,.265,.145)*(.8+.4*vr),t);
		else col=mix(rt,mix(vec3(.105,.140,.036),vec3(.30,.245,.115),dry),pow(t,.75))*(.72+.5*vr);
		col*=mix(1.0,.45,clamp(sp.r*1.6,0.0,1.0))*(inner>0.0?1.35:1.0)*mix(vec3(1.0),vec3(.9,.10,.07),clamp(sp.g*1.6*(1.0-t*.6),0.0,1.0));vt=t;
	}
}
void fragment(){
	// nervatura chiara e lembi piu' scuri, ognuno con la sua luce
	vec3 col2=poppy?col:col*(.84+.30*smoothstep(.45,.0,abs(lat)))*(1.0+.16*lat);ALBEDO=col2;ROUGHNESS=mix(.9,.58,vt);SPECULAR=.22*vt;BACKLIGHT=col2*(poppy?vec3(1.1):vec3(.95,1.0,.55))*vt;AO=mix(inner>0.0?.80:.42,1.0,smoothstep(0.0,.55,vt));AO_LIGHT_AFFECT=.3;}
