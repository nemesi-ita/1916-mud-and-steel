shader_type canvas_item;
// ultimo passaggio: ferite, stordimento, sangue e fango sugli occhi, grana, bordi scuri
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D lb : filter_linear_mipmap;uniform sampler2D lm : filter_linear_mipmap;
uniform float hurt=0.0;uniform float shock=0.0;uniform float supp=0.0;uniform float dirt=0.0;uniform float lens=0.0;uniform float fade=1.0;uniform float seed=0.0;uniform float heat=0.0;uniform vec3 tint=vec3(1.0);uniform float mask=0.0;uniform float gas=0.0;
uniform float sharp=.55;
uniform vec3 lift=vec3(0.0);uniform vec3 gain=vec3(1.0);uniform float gam=1.0; // tinta del fronte
float h(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
void fragment(){
	vec2 uv=SCREEN_UV,c=uv-.5;float r=length(c*vec2(1.0,.82));
	float bl=0.0,md=0.0;
	if(lens+dirt>.002){vec2 te=vec2(1.0/2048.0,1.0/1152.0);vec4 tb=(texture(lb,uv+te)+texture(lb,uv-te)+texture(lb,uv+vec2(te.x,-te.y))+texture(lb,uv+vec2(-te.x,te.y)))*.25,td=(texture(lm,uv+te)+texture(lm,uv-te)+texture(lm,uv+vec2(te.x,-te.y))+texture(lm,uv+vec2(-te.x,te.y)))*.25;vec4 sb=textureLod(lb,uv,4.2),sd=textureLod(lm,uv,4.6);tb.a=mix(tb.a,sb.a,.80);td.a=mix(td.a,sd.a,.88);bl=smoothstep(.10,.52,tb.a)*smoothstep(tb.r,tb.r+.12,lens*1.15)*.94;md=smoothstep(.08,.70,td.a)*smoothstep(td.r,td.r+.12,(dirt-.05)*1.05)*.82;}
	uv+=heat*.004*vec2(sin(uv.y*60.0+TIME*9.0),cos(uv.x*50.0+TIME*8.0));uv-=c*(bl+md)*.03;
	uv+=gas*.0045*vec2(sin(uv.y*21.0+TIME*2.3),cos(uv.x*17.0+TIME*1.9)); // occhi che lacrimano
	vec2 dv=c*(.0007+shock*.010+hurt*.003)*r*2.0;float lod=clamp(gas*2.3+shock*2.0+supp*r*2.2+(bl+md)*2.5+smoothstep(.55,.8,r)*.3,0.0,4.0);
	vec2 g=vec2(sin(TIME*1.7),cos(TIME*1.3))*shock*.014;
	vec3 k=vec3(textureLod(scr,uv+dv+g,lod).r,textureLod(scr,uv+g*.5,lod).g,textureLod(scr,uv-dv-g,lod).b);if(shock>.05)k=mix(k,textureLod(scr,uv-g*1.6,lod+.5).rgb,.35*shock);
	// nitidezza: recupera il dettaglio ammorbidito dall'antialiasing, solo dove l'immagine e' a fuoco
	if(lod<.35){vec2 px=SCREEN_PIXEL_SIZE;vec3 av=(textureLod(scr,uv+vec2(px.x,0.0),0.0).rgb+textureLod(scr,uv-vec2(px.x,0.0),0.0).rgb+textureLod(scr,uv+vec2(0.0,px.y),0.0).rgb+textureLod(scr,uv-vec2(0.0,px.y),0.0).rgb)*.25;k=max(k+clamp(k-av,-.07,.07)*sharp*(1.0-lod/.35),0.0);}
	k*=tint;
	// tinta propria di ogni fronte: neri, luci, mezzitoni
	k=pow(max(k*gain+lift*(1.0-k),0.0),vec3(gam));float l=dot(k,vec3(.3,.59,.11));k=mix(k,vec3(l)*vec3(1.06,.96,.92),clamp(hurt*.75+shock*.4,0.0,.9));
	k=mix(k,vec3(.105,.078,.050)*(.55+l*.9),md*.90);k=mix(k,vec3(.30,.006,.004)*(.35+l*1.1),bl*.88);
	float v=smoothstep(.95,.28,r*(1.0+hurt*.55+supp*.28));k*=mix(.58,1.0,v);k=mix(k,k*vec3(1.25,.35,.30),hurt*smoothstep(.25,.75,r)*.85);
	float n=h(FRAGCOORD.xy+fract(seed)*917.0)-.5;k+=n*(.030+.05*shock)*(1.0-l*.6);
	k=mix(k,vec3(dot(k,vec3(.33)))*.55+k*.45+.018,gas*.45); // occhi gonfi: colori spenti, nessuna tinta
	// due oculari tondi, gomma attorno, vetro che si appanna col respiro
	if(mask>.001){float as=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;vec2 p=(SCREEN_UV-.5)*vec2(as,1.0);p.y+=(1.0-mask)*1.25;float sx=as*.235;float a=length((p-vec2(-sx,0.0))*vec2(.90,1.0))-.455,b=length((p-vec2(sx,0.0))*vec2(.90,1.0))-.455;float hh=clamp(.5+.5*(b-a)/.10,0.0,1.0);float e=mix(b,a,hh)-.10*hh*(1.0-hh);
		float br=.5+.5*sin(TIME*1.55);float hz=smoothstep(-.34,-.02,e)*(.16+.10*br);k=mix(k,vec3(l)*.5+vec3(.16,.165,.155),hz);k*=1.0-.75*smoothstep(-.085,.0,e);float n2=h(floor(FRAGCOORD.xy*.5));vec3 ru=vec3(.020,.019,.016)*(.7+.6*n2)*(1.0+1.6*smoothstep(.035,.0,e));k=mix(k,ru,smoothstep(-.004,.006,e));}
	COLOR=vec4(max(k,0.0)*fade,1.0);
}
