shader_type spatial;
render_mode cull_back, diffuse_burley;
// terreno oltre il campo: stessi colori, stesse chiazze e crateri del suolo vicino
uniform sampler2D ta : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ma : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float chalk=0.0;uniform float grass=0.0;uniform float snow=0.0;uniform float wet=0.2;uniform float shell=0.0;
varying vec3 wp;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.5+n2(p*2.1)*.3+n2(p*4.4)*.2;}
// crateri fitti: conca e orlo; x,y pendenza, z fondo
vec3 crat(vec2 p,float s,float dens){vec2 g=p/s,c=floor(g);float k=h2(c+4.0);if(k>dens)return vec3(0.0);vec2 q=fract(g)-.5-(vec2(h2(c+1.0),h2(c+2.0))-.5)*.35;float R=.17+.15*h2(c+6.0),l=length(q)/R;vec2 d=normalize(q+1e-4);return vec3(d*(smoothstep(0.0,.6,l)*smoothstep(1.0,.75,l)*.75-smoothstep(1.0,1.15,l)*smoothstep(1.6,1.2,l)*.4),smoothstep(.95,.3,l));}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=wp.xz;float big=f2(p*.09),med=f2(p*.7+5.0),hug=f2(p*.017+3.0);float dst=length(VERTEX);
	vec3 a=mix(texture(ta,p*.40).rgb,texture(ta,p*.071).rgb,.6)*(.74+.52*texture(ma,p*.019).b)*mix(1.15,.78,wet);
	vec3 c=(crat(p,9.0,.75)+crat(p*mat2(vec2(.8,.6),vec2(-.6,.8))+31.0,15.0,.7))*shell*smoothstep(900.0,250.0,dst);
	vec3 ch=vec3(.47,.435,.35)*(.45+.75*med);a=mix(a*vec3(1.0,.93,.82),ch*(.45+a*1.8),chalk*smoothstep(.5,.62,big)*.3);
	float gr=grass*smoothstep(.30,.48,big*.5+hug*.3+med*.3)*(1.0-c.z*.8),sn=snow*1.6*smoothstep(.34,.56,med*.55+big*.45+hug*.2-length(c.xy)*.5);float w=clamp(snow>.3?sn:gr,0.0,1.0);
	vec3 b=mix(texture(tb,p*.5).rgb,texture(tb,p*.09).rgb,.5);b=snow>.3?vec3(.665,.680,.705)*(.68+.34*b):b*vec3(.80,.90,.52)*(.8+.4*hug);a=mix(a,b,w);
	a*=mix(1.0,.48,wet*.35*(1.0-w))*(1.0-.35*c.z*(1.0-snow*.5));if(wet>.25)a*=mix(1.14,.60,clamp(wet*.75+(med-.5)*1.1+(big-.5)*.5-.12,0.0,1.0)*(1.0-w));
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(-c.x,0.0,-c.y,0.0)).xyz);ALBEDO=a;ROUGHNESS=mix(mix(.9,.6,wet),.9,w);SPECULAR=.25;
}
