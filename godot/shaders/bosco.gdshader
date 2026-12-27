shader_type spatial;
render_mode cull_disabled, diffuse_burley, fog_disabled;
// boschi lontani: UV2.x = 0 legno, da 1 in su fronda; la chioma prende la luce come un volume, non foglia per foglia
uniform vec3 leaf=vec3(.05,.075,.022);
// foschia propria: quella del motore verso il sole li accendeva piu' del cielo che hanno dietro
uniform vec3 haze=vec3(.1);uniform float hz=.45;
varying float k;varying float id;varying float dep;varying float tv;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
void vertex(){k=step(.5,UV2.x);id=UV2.x;dep=UV2.y;tv=h2(MODEL_MATRIX[3].xz*.37);}
void fragment(){
	if(k>.5){float l=length(UV);if(l+.62*n2(UV*2.6+id*37.0)>1.12)discard;
		ALBEDO=leaf*mix(vec3(1.0),vec3(1.35,1.1,.7),tv)*(.55+.75*dep)*(.7+.6*fract(id*7.3));BACKLIGHT=leaf*.6;ROUGHNESS=.85;SPECULAR=.15;
		if(!FRONT_FACING)NORMAL=-NORMAL;}
	else{ALBEDO=vec3(.055,.047,.038);ROUGHNESS=.95;SPECULAR=.2;}
	float f=clamp(hz*(.55+length(VERTEX)*.0011),0.0,.9);ALBEDO*=1.0-f;BACKLIGHT*=1.0-f;EMISSION=haze*f;
}
