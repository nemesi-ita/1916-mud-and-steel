shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
// proietto in arrivo: segmento scuro lungo la traiettoria, mai piu' sottile di un pixel
uniform vec3 dir=vec3(0,-4,0);uniform float wd=.08;varying float a;
void vertex(){vec3 p=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz,d=(VIEW_MATRIX*vec4(dir,0.0)).xyz;vec3 s=normalize(cross(normalize(d),normalize(p)));float px=-p.z/PROJECTION_MATRIX[1][1]*2.0/VIEWPORT_SIZE.y,w=max(wd,px*.75);a=clamp(wd/w*1.6,.25,1.0);VERTEX=p-d*(.5-VERTEX.y)+s*VERTEX.x*w*2.0;}
void fragment(){float k=1.0-abs(UV.x-.5)*2.0;ALBEDO=vec3(.035,.033,.030);ALPHA=a*smoothstep(0.0,.5,k)*mix(.95,.12,UV.y);}
