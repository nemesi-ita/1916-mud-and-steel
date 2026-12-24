shader_type canvas_item;
// carta topografica al 5.000: carta ingiallita, curve di livello, tratteggio del rilievo, trincee in inchiostro
uniform sampler2D hmap : filter_linear, repeat_disable;uniform sampler2D tmask : filter_linear, repeat_disable;
uniform vec2 size=vec2(200.0,400.0);uniform float own=1.0;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
void fragment(){
	vec2 p=(UV-.5)*size;float e=2.2;float h=(H(p)+H(p+vec2(e,0))+H(p-vec2(e,0))+H(p+vec2(0,e))+H(p-vec2(0,e)))*.2;
	vec2 g=vec2(H(p+vec2(e,0))-H(p-vec2(e,0)),H(p+vec2(0,e))-H(p-vec2(0,e)))/(2.0*e);
	vec3 c=vec3(.80,.73,.57)*(.90+.10*n2(p*.09)+.06*n2(p*1.7));c*=1.0+clamp(dot(g,vec2(-.6,-.8)),-.5,.5)*.55;
	float k=abs(fract(h*.5+.5)-.5)/max(fwidth(h*.5),.0005);c=mix(c,vec3(.47,.31,.17),(1.0-smoothstep(.6,1.5,k))*.55);
	float t=texture(tmask,UV).r;c=mix(c,p.y*own>0.0?vec3(.08,.13,.34):vec3(.46,.07,.05),smoothstep(.25,.6,t)*.88);
	// quadrettatura ogni 50 metri
	vec2 q=abs(fract(p/50.0+.5)-.5)*50.0;float l=min(q.x,q.y);c=mix(c,vec3(.25,.2,.14),(1.0-smoothstep(.0,.35,l))*.35);
	// pieghe del foglio e bordi consumati
	c*=1.0-.13*(1.0-smoothstep(.0,.006,abs(UV.y-.5)))-.10*(1.0-smoothstep(.0,.010,abs(UV.x-.5)));
	vec2 b=min(UV,1.0-UV)*vec2(1.0,2.0);float m=min(b.x,b.y);c*=mix(.62,1.0,smoothstep(.0,.05,m+.02*n2(p*.3)));
	COLOR=vec4(c*.92,1.0);
}
