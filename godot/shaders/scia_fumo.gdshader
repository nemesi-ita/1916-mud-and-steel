shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
// scia lasciata dal proietto: sottile e netta dietro di lui, larga e sfilacciata dove e' piu' vecchia
uniform vec3 dir=vec3(0,-4,0);uniform float wd=.2;uniform vec3 col=vec3(.4);uniform float al=.3;uniform float sd=0.0;varying float a;varying float len;
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13+p.y*3.7);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
void vertex(){vec3 p=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz,d=(VIEW_MATRIX*vec4(dir,0.0)).xyz;len=length(dir);float o=.5-VERTEX.y;vec3 q=p-d*o;vec3 s=normalize(cross(normalize(d),normalize(q)));float px=max(-q.z,.1)/PROJECTION_MATRIX[1][1]*2.0/VIEWPORT_SIZE.y,r=wd*(1.0+3.4*o),w=max(r,px*1.1);a=al*clamp(r/w*1.3,.3,1.0);VERTEX=q+s*VERTEX.x*w*2.0;}
void fragment(){float o=UV.y,x=(UV.x-.5)*2.0;float n=n2(vec2(o*len*.55+sd,x*1.3+sd))*.6+n2(vec2(o*len*1.7,x*2.6+sd))*.4;float k=smoothstep(1.0,.10,abs(x)+(n-.5)*.7*smoothstep(0.0,.3,o));ALBEDO=col*(.8+.4*n);ALPHA=clamp(a*k*smoothstep(1.0,.35,o)*smoothstep(0.0,.012,o)*(.65+.7*n),0.0,1.0);}
