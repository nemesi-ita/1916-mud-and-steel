shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/fx.gdshaderinc"
// terra scagliata: il fotogramma sta in piedi, con la base sul suolo
void vertex(){
	float s=length(MODEL_MATRIX[0].xyz);vec3 b=MODEL_MATRIX[3].xyz;cu=INSTANCE_CUSTOM;mir=mod(floor(cu.z*.5),2.0)>.5?-1.0:1.0;rot=vec2(1.0,0.0);
	vec3 r=INV_VIEW_MATRIX[0].xyz;r.y=0.0;r=normalize(r);if(mir<0.0)UV.x=1.0-UV.x;
	vec3 p=b+r*VERTEX.x*s*.5+vec3(0.0,(VERTEX.y+1.0)*.5*s-s*.05,0.0)*(.80+.10*mod(cu.z,4.0));
	VERTEX=(VIEW_MATRIX*vec4(p,1.0)).xyz;NORMAL=vec3(0,0,1);vz=VERTEX.z;
}
void fragment(){
	float u=cu.y;vec4 A,B;frames(UV,(.03+.95*pow(u,.72))*62.0,mod(cu.z,2.0)>.5,A,B);
	float d=texture(depth,SCREEN_UV).r;vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0);float sd=smoothstep(-.02,soft*.25,vz-v.z/v.w)*smoothstep(.2,1.2,-vz);
	float a=A.a*COLOR.a*cu.w*(1.0-smoothstep(.72,1.0,u))*sd;if(a<.01)discard;
	la=A.rgb;lb=B.rgb;ALBEDO=COLOR.rgb;ALPHA=clamp(a*1.25,0.0,1.0);ROUGHNESS=1.0;AO=clamp(A.b*.6+(A.r+A.g+B.g)*.15,.1,1.0);
}
void light(){DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*six(LIGHT)*.21;}
