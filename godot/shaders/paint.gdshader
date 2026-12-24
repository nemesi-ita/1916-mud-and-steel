shader_type spatial;
render_mode cull_disabled;
// metallo e legno dipinti a vertice, con usura e sporco procedurali
instance uniform float blood=0.0;
varying vec3 p;
float h3(vec3 q){q=fract(q*.3183099+.1);q*=17.0;return fract(q.x*q.y*q.z*(q.x+q.y+q.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){p=VERTEX;}
void fragment(){vec3 c=COLOR.rgb;float n=n3(p*70.0)*.6+n3(p*190.0)*.4;bool wood=c.r>c.b*1.7;float met=wood?0.0:.72;float r=wood?.62:.42;if(wood)c*=.6+.7*n3(p*vec3(160.0,160.0,14.0));else c*=.75+.5*n;float ru=smoothstep(.58,.75,n3(p*28.0)*.6+n*.5);c=mix(c,vec3(.13,.07,.035),ru*.55);met*=1.0-ru;r=mix(r,.85,ru);float b=smoothstep(1.02-blood,1.1-blood,n3(p*33.0)*.7+n*.3)*step(.01,blood);c=mix(c,vec3(.14,.006,.005),b*.95);r=mix(r,.2,b);met*=1.0-b;ALBEDO=c;METALLIC=met;ROUGHNESS=r;}
