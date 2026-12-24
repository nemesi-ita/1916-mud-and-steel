shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_lambert_wrap, specular_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform sampler2D tex : source_color, filter_linear_mipmap;uniform float fr=4.0;uniform float emis=0.0;uniform float soft=.35;uniform bool stretch=false;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
varying flat vec4 cu;varying float vz;
void vertex(){float s=length(MODEL_MATRIX[0].xyz);vec3 c=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz;cu=INSTANCE_CUSTOM;vec2 q=VERTEX.xy;
	if(stretch){vec3 v=(VIEW_MATRIX*vec4(cu.xyz,0.0)).xyz;float l=length(v.xy);vec2 d=l>.01?v.xy/l:vec2(0,1);q=(vec2(-d.y,d.x)*q.x+d*q.y*(1.0+l*.28))*s;UV=UV;}
	else{float a=cu.x;q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q*s;float f=cu.z;UV=(UV+vec2(mod(f,fr),mod(floor(f/fr),fr)))/fr;}
	VERTEX=c+vec3(q,0.0);NORMAL=vec3(0,0,1);vz=VERTEX.z;}
void fragment(){vec4 t=texture(tex,UV);float u=stretch?cu.w:cu.y;float d=texture(depth,SCREEN_UV).r;vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0);float sd=smoothstep(0.0,soft,vz-v.z/v.w)*smoothstep(.08,.5,-vz);
	float a=t.a*COLOR.a*cu.w*smoothstep(0.0,.06,u)*pow(1.0-u,1.15)*sd;if(a<.003)discard;ALBEDO=COLOR.rgb*(.55+.6*t.b);vec2 n=(t.rg-.5)*2.0;NORMAL=normalize(vec3(n.x,n.y,.55));ALPHA=clamp(a,0.0,.97);ROUGHNESS=1.0;
}
