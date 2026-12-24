shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// filo spinato: strisce rivolte alla camera, mai piu' sottili di un pixel; i crateri le spezzano
uniform vec4 gaps[64];uniform int ng=0;
varying float al;
void vertex(){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;bool cut=false;for(int i=0;i<ng;i++){if(distance(w.xz,gaps[i].xy)<gaps[i].z)cut=true;}
	vec3 v=w-CAMERA_POSITION_WORLD;float d=length(v);vec3 s=normalize(cross(NORMAL,v));float px=d*2.0/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);float rw=.0022;float hw=max(rw,px*.55);al=clamp(rw/hw*1.5,.22,1.0);w+=s*(UV.x*2.0-1.0)*hw;VERTEX=cut?vec3(0.0,-99.0,0.0):(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;NORMAL=normalize(-v);}
void fragment(){ALBEDO=vec3(.075,.050,.036);ROUGHNESS=.7;METALLIC=.35;ALPHA=al;}
