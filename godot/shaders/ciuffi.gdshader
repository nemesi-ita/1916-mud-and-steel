shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// erba ferma sul posto, fuori dal campo di gioco: stessi colori e stesso vento di grass.gdshader
varying vec3 col;varying float vt;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
void vertex(){vec2 w=MODEL_MATRIX[3].xz;float t=UV.x,g=n2(w*.13-vec2(.88,.66)*TIME);VERTEX.xz+=vec2(.8,.6)*(.25+1.1*g*g)*.12*t*t;vt=t;float vr=fract(h2(w)*7.7+UV2.x),dry=clamp(vr*vr*.75+.2,0.0,1.0);col=UV.y>1.5?vec3(.30,.24,.13):mix(vec3(.058,.060,.026),mix(vec3(.105,.140,.036),vec3(.30,.245,.115),dry),pow(t,.75))*(.72+.5*vr);NORMAL=normalize(vec3(0,1,0)+NORMAL*.4);}
void fragment(){ALBEDO=col;ROUGHNESS=.8;SPECULAR=.2*vt;BACKLIGHT=col*vt;AO=mix(.42,1.0,smoothstep(0.0,.55,vt));}
