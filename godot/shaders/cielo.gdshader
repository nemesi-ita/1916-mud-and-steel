shader_type sky;
// due panorami: quello del giorno e un cielo chiuso, mescolati secondo la copertura. Le nubi arrivano a banchi, non tutte insieme
uniform sampler2D giorno : source_color, filter_linear, repeat_enable, hint_default_black;
uniform sampler2D nubi : source_color, filter_linear, repeat_enable, hint_default_black;
uniform float cop = 0.0; uniform float eg = 1.0; uniform float en = 1.0; uniform float giro = .31;
// abbaglio: oltre "ginocchio" la luce del panorama cresce sempre meno, fino a "tetto". Solo per l'occhio: la luce sul campo non cambia
uniform float ginocchio = .60; uniform float tetto = 1.8;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
void sky(){
	vec3 a=texture(giorno,SKY_COORDS).rgb*eg;
	if(cop>.004){
		vec3 b=texture(nubi,vec2(SKY_COORDS.x+giro,SKY_COORDS.y)).rgb*en;
		vec2 q=EYEDIR.xz/max(.10,EYEDIR.y+.16);float f=n2(q*1.3+4.0)*.55+n2(q*3.1)*.30+n2(q*7.0)*.15;
		a=mix(a,b,smoothstep(0.0,.30,cop*1.30-f));
	}
	if(!AT_CUBEMAP_PASS){float l=max(a.r,max(a.g,a.b));if(l>ginocchio){float o=l-ginocchio,m=max(tetto-ginocchio,1e-3);float c=ginocchio+o*m/(o+m);
		// piu' e' forte, piu' va verso il bianco caldo: senza, il disco resta una macchia arancione piu' scura del cielo attorno
		a=mix(a*c/l,c*vec3(1.0,.93,.80),.75*o/(o+m*2.0));}}
	COLOR=a;
}
