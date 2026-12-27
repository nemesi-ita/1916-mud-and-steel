shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// vampa dietro l'orizzonte: un alone basso e largo
uniform float k=0.0;
void vertex(){vec3 r=INV_VIEW_MATRIX[0].xyz;r.y=0.0;r=normalize(r);VERTEX=(inverse(MODEL_MATRIX)*vec4(MODEL_MATRIX[3].xyz+r*VERTEX.x+vec3(0.0,VERTEX.y,0.0),1.0)).xyz;}
void fragment(){vec2 q=(UV-.5)*2.0;float l=length(q*vec2(1.0,1.15));float a=pow(max(1.0-l,0.0),2.6);ALBEDO=vec3(1.0,.62,.30)*a*k*1.1;}
