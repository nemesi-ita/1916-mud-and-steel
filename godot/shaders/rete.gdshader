shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// rete mimetica: maglie di corda con strisce di tela annodate
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
void fragment(){
	vec2 p=UV*7.0;vec2 c=floor(p),f=fract(p)-.5;float k=h2(c+3.0);float a=k*3.14;vec2 q=vec2(cos(a)*f.x+sin(a)*f.y,-sin(a)*f.x+cos(a)*f.y);
	float rag=step(k,.78)*step(abs(q.y)+.10*h2(floor(p*6.0)),.27)*step(abs(q.x),.56);vec2 g=abs(fract(p*2.0)-.5);float net=step(.465,max(g.x,g.y));
	if(rag+net<.5)discard;
	vec3 t=mix(vec3(.085,.095,.040),vec3(.16,.12,.065),step(.5,h2(c+9.0)))*(.7+.6*h2(floor(p*9.0)));ALBEDO=mix(vec3(.12,.10,.06),t,rag);ROUGHNESS=1.0;SPECULAR=.1;BACKLIGHT=t*.5;
}
