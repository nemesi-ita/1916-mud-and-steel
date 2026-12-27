shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// colonna di fumo lontana: sale, si allarga, il vento la piega
uniform vec3 col=vec3(.2);uniform float sd=0.0;uniform float dens=.8;
uniform sampler2D ns : repeat_enable, filter_linear_mipmap; // rumore a piu' ottave gia' pronto: una lettura invece di sedici calcoli
float f4(vec2 p){return .22+.56*texture(ns,p*.125).r;}
void vertex(){
	vec3 r=INV_VIEW_MATRIX[0].xyz;r.y=0.0;r=normalize(r);vec3 o=MODEL_MATRIX[3].xyz;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(o+r*VERTEX.x+vec3(0.0,VERTEX.y,0.0),1.0)).xyz;
}
void fragment(){
	float y=1.0-UV.y;if(abs(UV.x-.20-.42*pow(y,1.35))>.10+.36*y)discard;float x=UV.x-.20-.42*pow(y,1.35);float w=.045+.30*pow(y,.80);
	vec2 q=vec2(x*4.2/(.45+y),y*4.0-TIME*.022);q+=(f4(q*1.3+sd+21.0)-.5)*.9;float n=f4(q+sd),m=f4(q*2.6+sd+9.0);
	float d=smoothstep(1.0,.15,abs(x+(n-.5)*.22*y)/w)*smoothstep(.0,.02,y)*(1.0-smoothstep(.30,.97,y+(m-.5)*.35));
	float a=d*smoothstep(.18,.62,n*.65+m*.45)*dens;if(a<.004)discard;
	ALBEDO=col*vec3(1.06,1.0,.92)*(.55+.75*m+.25*smoothstep(-.1,.2,x))*mix(.75,1.25,y);ALPHA=clamp(a,0.0,1.0);
}
