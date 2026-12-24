shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// erba attorno alla camera, piantata sulla mappa delle altezze: i crateri la cancellano
uniform sampler2D hmap : filter_linear, repeat_disable;uniform sampler2D splat : filter_linear, repeat_disable;
uniform vec2 cam;uniform float S=46.0;uniform float grass=1.0;uniform bool poppy=false;uniform vec2 size=vec2(200.0,400.0);
varying vec2 vt;varying float vr;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.5+n2(p*2.1)*.3+n2(p*4.4)*.2;}
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
void vertex(){vec4 o=INSTANCE_CUSTOM;vec2 b=o.xy*S;vec2 w=b+floor((cam-b)/S+.5)*S;float e=.3,h0=H(w);vec2 g=vec2(H(w+vec2(e,0))-H(w-vec2(e,0)),H(w+vec2(0,e))-H(w-vec2(0,e)))/(2.0*e);float sl=1.0-1.0/sqrt(1.0+dot(g,g));vec4 sp=textureLod(splat,vec2(w.x/size.x+.5,w.y/size.y+.5),0.0);
	float big=f2(w*.09),med=f2(w*.7+5.0);float gm=grass*smoothstep(.30,.48,big*.6+med*.5)*smoothstep(.13,.04,sl)*(1.0-smoothstep(.1,.4,sp.r+sp.b));float lw=h0-(H(w+vec2(1.5,0))+H(w-vec2(1.5,0))+H(w+vec2(0,1.5))+H(w-vec2(0,1.5)))*.25;gm*=smoothstep(-.42,-.16,lw);if(poppy)gm*=smoothstep(.50,.60,f2(w*.23+31.0));
	float k=step(o.w*.75+.12,gm)*smoothstep(S*.5,S*.5-7.0,distance(w,cam))*(.65+.75*fract(o.w*17.3))*(.6+med*.9)*step(max(abs(w.x)-size.x*.5+2.0,abs(w.y)-size.y*.5+2.0),0.0);
	float a=o.z*6.283;float c=cos(a),s=sin(a);vec3 v=VERTEX*k;v.xz=mat2(vec2(c,-s),vec2(s,c))*v.xz;float t=UV.x;v.xz+=t*t*k*.06*vec2(sin(TIME*1.7+w.x*.6)+.6,cos(TIME*1.3+w.y*.7));VERTEX=v+vec3(w.x,h0-.015,w.y);NORMAL=vec3(0,1,0);vt=UV;vr=fract(o.w*7.7);}
void fragment(){vec3 c;if(poppy)c=mix(vec3(.10,.13,.04),mix(vec3(.03,.003,.005),vec3(.22,.006,.004)*(.7+.6*vr),smoothstep(.1,.55,vt.x)),step(.5,vt.y));else c=mix(vec3(.055,.06,.02),mix(vec3(.11,.135,.04),vec3(.24,.20,.09),vr*vr),vt.x)*(.7+.5*vr);ALBEDO=c;ROUGHNESS=.85;SPECULAR=.2;BACKLIGHT=c*.6;NORMAL=normalize((VIEW_MATRIX*vec4(0,1,0,0)).xyz);}
