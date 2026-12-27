shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Rumori del suolo che non cambiano mai, disegnati una volta sola all'avvio (World._rumore): prima terreno ed erba li
// ricalcolavano a ogni pixel e a ogni vertice. r = macchie grandi, g = macchie medie, b = zone sassose, a = scelta fra i due strati
uniform vec2 size=vec2(200.0,400.0);
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float f2(vec2 p){return n2(p)*.5+n2(p*2.1)*.3+n2(p*4.4)*.2;}
void fragment(){vec2 p=(UV-.5)*size;COLOR=vec4(f2(p*.09),f2(p*.7+5.0),f2(p*.16+41.0),n2(p*.33+13.0));}
