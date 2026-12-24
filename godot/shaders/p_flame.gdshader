shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/fx.gdshaderinc"
uniform float emis=4.0;
void vertex(){
	float s=length(MODEL_MATRIX[0].xyz)*1.45;vec3 c=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz;cu=INSTANCE_CUSTOM;
	float a=(fract(cu.x*.159)-.5)*1.5;rot=vec2(cos(a),sin(a));mir=mod(floor(cu.z*.5),2.0)>.5?-1.0:1.0;
	vec2 q=VERTEX.xy*s;q=vec2(q.x*rot.x-q.y*rot.y,q.x*rot.y+q.y*rot.x);if(mir<0.0)UV.x=1.0-UV.x;
	VERTEX=c+vec3(q,0.0);NORMAL=vec3(0,0,1);vz=VERTEX.z;
}
// corpo nero: dal rosso cupo al bianco giallo
vec3 fire(float t){return vec3(1.0,.36,.075)*pow(t,1.5)*1.3+vec3(1.0,.72,.30)*pow(t,4.0)*2.6+vec3(1.0,.95,.8)*pow(max(t-.75,0.0)*2.2,2.0)*2.2;}
void fragment(){
	float u=cu.y;vec4 A,B;frames(UV,(.04+.70*u)*62.0,mod(cu.z,2.0)>.5,A,B);
	float d=texture(depth,SCREEN_UV).r;vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0);float sd=smoothstep(0.0,soft,vz-v.z/v.w)*smoothstep(.08,.5,-vz);
	float a=A.a*COLOR.a*smoothstep(0.0,.03,u)*(1.0-smoothstep(.62,1.0,u))*sd;if(a<.004)discard;
	float h=clamp(B.a*1.55*(1.0-u*.55),0.0,1.4);
	la=A.rgb;lb=B.rgb;ALBEDO=vec3(.050,.042,.036);EMISSION=fire(h)*COLOR.rgb*emis*.62;ALPHA=clamp(a*1.1,0.0,1.0);ROUGHNESS=1.0;AO=.5;
}
void light(){DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*six(LIGHT)*.21;}
