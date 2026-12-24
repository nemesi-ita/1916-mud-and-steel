shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/fx.gdshaderinc"
void vertex(){
	float s=length(MODEL_MATRIX[0].xyz)*1.20;vec3 c=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz;cu=INSTANCE_CUSTOM;
	// il fumo pende poco: si inclina, non gira come una ruota
	float a=(fract(cu.x*.159)-.5)*1.9;rot=vec2(cos(a),sin(a));mir=mod(floor(cu.z*.5),2.0)>.5?-1.0:1.0;
	vec2 q=VERTEX.xy*s;q=vec2(q.x*rot.x-q.y*rot.y,q.x*rot.y+q.y*rot.x);if(mir<0.0)UV.x=1.0-UV.x;
	VERTEX=c+vec3(q,0.0);NORMAL=vec3(0,0,1);vz=VERTEX.z;
}
void fragment(){
	float u=cu.y;vec4 A,B;frames(UV,(.10+.90*pow(u,.82))*62.0,mod(cu.z,2.0)>.5,A,B);
	float d=texture(depth,SCREEN_UV).r;vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0);float sd=smoothstep(0.0,soft,vz-v.z/v.w)*smoothstep(.08,.7,-vz);
	float a=A.a*COLOR.a*cu.w*smoothstep(0.0,.05,u)*pow(1.0-u,.75)*sd;if(a<.004)discard;
	la=A.rgb;lb=B.rgb;ALBEDO=COLOR.rgb;ALPHA=clamp(a*.66,0.0,.985);ROUGHNESS=1.0;
	// cielo: piu' luce da sopra, poca da sotto
	AO=clamp(A.b*.62+(A.r+A.g+B.g)*.11+B.r*.05,0.0,1.0);NORMAL=normalize(vec3((A.r-A.g)*.5,.35+(A.b-B.r)*.6,.7));
}
void light(){DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*six(LIGHT)*.21;}
