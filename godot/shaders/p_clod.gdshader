shader_type spatial;
render_mode cull_back, diffuse_burley, skip_vertex_transform;
// zolla in volo: corpo solido con la grana della terra, gira su un asse suo
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 lp;varying flat float vr;varying flat float fade;
void vertex(){
	float s=length(MODEL_MATRIX[0].xyz);vec4 cu=INSTANCE_CUSTOM;float k=cu.z*2.399+cu.x*0.0;vr=fract(cu.z*.377);fade=1.0-smoothstep(.93,1.0,cu.y);
	vec3 ax=normalize(vec3(cos(k),sin(k*1.7)*.7+.2,sin(k)));float a=cu.x*5.0,c=cos(a),n=sin(a);
	vec3 v=VERTEX*vec3(.95,.55+.35*vr,.75);lp=v*2.0+cu.z;v=v*c+cross(ax,v)*n+ax*dot(ax,v)*(1.0-c);vec3 m=NORMAL*c+cross(ax,NORMAL)*n+ax*dot(ax,NORMAL)*(1.0-c);
	VERTEX=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz+v*s*.8*fade,1.0)).xyz;NORMAL=normalize((VIEW_MATRIX*vec4(m,0.0)).xyz);
}
void fragment(){float t=texture(tex,lp.xy*.3+lp.z*.21).g;if(length(VERTEX)<.35)discard;ALBEDO=COLOR.rgb*(.55+1.3*t)*(.8+.5*vr);ROUGHNESS=.93;SPECULAR=.25;}
