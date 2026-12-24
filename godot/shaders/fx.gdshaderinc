// Nubi in sequenza: 64 fotogrammi simulati, sfumati fra loro e illuminati da sei direzioni.
// _a = luce da destra, sinistra, sopra, opacita'; _b = da sotto, davanti, dietro, calore
uniform sampler2D a1 : filter_linear_mipmap;uniform sampler2D b1 : filter_linear_mipmap;
uniform sampler2D a2 : filter_linear_mipmap;uniform sampler2D b2 : filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float soft=.6;
varying flat vec4 cu;varying float vz;varying flat vec2 rot;varying flat float mir;
varying vec3 la;varying vec3 lb;
void frames(vec2 uv,float f,bool sec,out vec4 A,out vec4 B){
	f=clamp(f,0.0,62.99);float i=floor(f),k=f-i;vec2 q=clamp(uv,.004,.996);
	vec2 u0=(q+vec2(mod(i,8.0),floor(i/8.0)))/8.0,u1=(q+vec2(mod(i+1.0,8.0),floor((i+1.0)/8.0)))/8.0;
	vec2 dx=dFdx(uv)/8.0,dy=dFdy(uv)/8.0;
	if(sec){A=mix(textureGrad(a2,u0,dx,dy),textureGrad(a2,u1,dx,dy),k);B=mix(textureGrad(b2,u0,dx,dy),textureGrad(b2,u1,dx,dy),k);}
	else{A=mix(textureGrad(a1,u0,dx,dy),textureGrad(a1,u1,dx,dy),k);B=mix(textureGrad(b1,u0,dx,dy),textureGrad(b1,u1,dx,dy),k);}
	if(mir<0.0)A.rg=A.gr;
}
// luce che arriva dalla direzione L (spazio camera), riportata negli assi del fotogramma ruotato
float six(vec3 L){
	vec2 l=vec2(L.x*rot.x+L.y*rot.y,-L.x*rot.y+L.y*rot.x);vec3 q=vec3(l,L.z);vec3 s=q*q;
	float r=(q.x>0.0?la.x:la.y)*s.x+(q.y>0.0?la.z:lb.x)*s.y+(q.z>0.0?lb.y:lb.z)*s.z;
	// controluce: il bordo sottile si accende
	return r*(1.0+.55*pow(max(-L.z,0.0),6.0));
}
