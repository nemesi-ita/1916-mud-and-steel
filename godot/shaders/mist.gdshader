shader_type fog;
// foschia bassa: si raccoglie dove il terreno e' piu' basso di cio' che gli sta attorno
uniform sampler2D hmap : filter_linear, repeat_disable;uniform vec2 size=vec2(200.0,400.0);uniform vec3 col=vec3(.7);uniform float k=.01;
float H(vec2 p){vec2 d=size*4.0+1.0;return textureLod(hmap,(((p+size*.5)*4.0)+.5)/d,0.0).r;}
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
void fog(){
	vec2 p=WORLD_POSITION.xz;float h=H(p),y=WORLD_POSITION.y-h;
	if(y<-.4||y>2.6)DENSITY=0.0;
	else{
		float a=(H(p+vec2(4.5,0))+H(p-vec2(4.5,0))+H(p+vec2(0,4.5))+H(p-vec2(0,4.5)))*.25;
		float lo=smoothstep(.10,1.10,a-h);float n=n2(p*.16+vec2(TIME*.05,TIME*.03))*.65+n2(p*.45-vec2(TIME*.07,0.0))*.35;
		DENSITY=k*(lo*1.5+.22)*smoothstep(.25,.75,n+.12)*exp(-max(y,0.0)*1.35)*4.0*smoothstep(-.4,.0,y);
	}
	ALBEDO=col;
}
