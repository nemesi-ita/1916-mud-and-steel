shader_type spatial;
render_mode cull_back, diffuse_burley;
// suolo della batteria: terra battuta al centro, solchi di ruote, prato o neve attorno; stessi colori della lontananza
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D na : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ma : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float chalk=0.0;uniform float grass=0.0;uniform float snow=0.0;uniform float wet=.2;
varying vec3 wp;varying vec2 lp;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.5+n2(p*2.1)*.3+n2(p*4.4)*.2;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;lp=UV;}
void fragment(){
	vec2 p=wp.xz;float big=f2(p*.09),med=f2(p*.7+5.0);float r=length(lp);
	vec3 a=mix(texture(ta,p*.40).rgb,texture(ta,p*.127).rgb,.4)*(.74+.52*texture(ma,p*.019).b)*mix(1.15,.78,wet);vec3 m=texture(ma,p*.40).rgb;
	vec3 ch=vec3(.47,.435,.35)*(.45+.75*med);a=mix(a*vec3(1.0,.93,.82),ch*(.45+a*1.8),chalk*(.25+.4*smoothstep(.45,.6,big)));
	float path=smoothstep(12.0,7.0,r+4.0*(med-.5));
	float w=snow>.3?clamp(snow*1.8*smoothstep(.30,.55,med*.6+big*.5)*(1.0-.75*path),0.0,1.0):grass*smoothstep(.25,.45,big*.5+med*.5)*(1.0-path);
	vec3 b=texture(tb,p*.5).rgb;b=snow>.3?vec3(.665,.680,.705)*(.70+.34*b):b*vec3(.80,.90,.52);a=mix(a,b,w);
	a*=mix(1.0,.62,wet*(1.0-w)*(.4+.6*path));
	NORMAL_MAP=mix(texture(na,p*.40).xyz,vec3(.5,.5,1.0),w*.5);NORMAL_MAP_DEPTH=1.2;ALBEDO=a;ROUGHNESS=mix(m.r,.9,w)*mix(1.0,.72,wet*(1.0-w));AO=m.g;AO_LIGHT_AFFECT=.3;SPECULAR=.3;
}
