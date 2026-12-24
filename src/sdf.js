// Modellatore implicito: superfici organiche generate da campi di distanza (surface nets)
export const clamp=(x,a,b)=>x<a?a:x>b?b:x, lerp=(a,b,t)=>a+(b-a)*t, smooth=(a,b,x)=>{x=clamp((x-a)/(b-a),0,1);return x*x*(3-2*x)};
export const smin=(a,b,k)=>{const h=Math.max(k-Math.abs(a-b),0)/k;return Math.min(a,b)-h*h*k*.25};
export const smax=(a,b,k)=>-smin(-a,-b,k);
export const cap=(a,b,ra,rb=ra)=>{const bx=b[0]-a[0],by=b[1]-a[1],bz=b[2]-a[2],L=bx*bx+by*by+bz*bz||1e-9;
  return(x,y,z)=>{x-=a[0];y-=a[1];z-=a[2];const t=clamp((x*bx+y*by+z*bz)/L,0,1);return Math.hypot(x-bx*t,y-by*t,z-bz*t)-(ra+(rb-ra)*t)}};
export const ell=(c,r)=>{const m=Math.min(...r);return(x,y,z)=>{x=(x-c[0])/r[0];y=(y-c[1])/r[1];z=(z-c[2])/r[2];const k=Math.hypot(x,y,z),g=Math.hypot(x/r[0],y/r[1],z/r[2]);return g<1e-6?-m:k*(k-1)/g}};
export const box=(c,h,r=.005,ry=0)=>{const co=Math.cos(ry),si=Math.sin(ry);return(x,y,z)=>{x-=c[0];y-=c[1];z-=c[2];const X=x*co-z*si,Z=x*si+z*co;
  const a=Math.abs(X)-h[0]+r,b=Math.abs(y)-h[1]+r,d=Math.abs(Z)-h[2]+r;return Math.hypot(Math.max(a,0),Math.max(b,0),Math.max(d,0))+Math.min(Math.max(a,b,d),0)-r}};
export const uni=(k,...f)=>(x,y,z)=>{let d=f[0](x,y,z);for(let i=1;i<f.length;i++)d=k?smin(d,f[i](x,y,z),k):Math.min(d,f[i](x,y,z));return d};
const h3=(x,y,z)=>{let n=Math.imul(x,374761393)+Math.imul(y,668265263)+Math.imul(z,1274126177);n=Math.imul(n^(n>>>13),1274126177);return((n^(n>>>16))>>>0)/4294967295};
export function noise3(x,y,z){const X=Math.floor(x),Y=Math.floor(y),Z=Math.floor(z);x-=X;y-=Y;z-=Z;const u=x*x*(3-2*x),v=y*y*(3-2*y),w=z*z*(3-2*z);
  const l=(a,b,t)=>a+(b-a)*t;return l(l(l(h3(X,Y,Z),h3(X+1,Y,Z),u),l(h3(X,Y+1,Z),h3(X+1,Y+1,Z),u),v),l(l(h3(X,Y,Z+1),h3(X+1,Y,Z+1),u),l(h3(X,Y+1,Z+1),h3(X+1,Y+1,Z+1),u),v),w)*2-1}
export const fbm2=(x,z,o=4)=>{let a=.5,s=0;for(let i=0;i<o;i++){s+=a*noise3(x,i*7.3+.5,z);x*=2.03;z*=2.03;a*=.5}return s};

export function polygonize(f,min,max,res){
  const nx=Math.ceil((max[0]-min[0])/res)+1,ny=Math.ceil((max[1]-min[1])/res)+1,nz=Math.ceil((max[2]-min[2])/res)+1;
  const V=new Float32Array(nx*ny*nz);let p=0;
  for(let k=0;k<nz;k++)for(let j=0;j<ny;j++)for(let i=0;i<nx;i++)V[p++]=f(min[0]+i*res,min[1]+j*res,min[2]+k*res);
  const id=new Int32Array(nx*ny*nz).fill(-1),P=[],N=[],I=[],sx=1,sy=nx,sz=nx*ny,c=new Float32Array(8);
  const E=[[0,1],[2,3],[4,5],[6,7],[0,2],[1,3],[4,6],[5,7],[0,4],[1,5],[2,6],[3,7]];
  for(let k=0;k<nz-1;k++)for(let j=0;j<ny-1;j++)for(let i=0;i<nx-1;i++){
    const o=i+j*sy+k*sz;let m=0;
    for(let q=0;q<8;q++){c[q]=V[o+(q&1)+((q>>1)&1)*sy+(q>>2)*sz];if(c[q]<0)m++}
    if(m===0||m===8)continue;
    let x=0,y=0,z=0,n=0;
    for(const[a,b]of E){if((c[a]<0)===(c[b]<0))continue;const t=c[a]/(c[a]-c[b]);
      x+=(a&1)+((b&1)-(a&1))*t;y+=((a>>1)&1)+(((b>>1)&1)-((a>>1)&1))*t;z+=(a>>2)+((b>>2)-(a>>2))*t;n++}
    x=min[0]+(i+x/n)*res;y=min[1]+(j+y/n)*res;z=min[2]+(k+z/n)*res;
    const e=res*.35;let gx=f(x+e,y,z)-f(x-e,y,z),gy=f(x,y+e,z)-f(x,y-e,z),gz=f(x,y,z+e)-f(x,y,z-e);const L=Math.hypot(gx,gy,gz)||1;
    const d=clamp(f(x,y,z),-res*.4,res*.4);gx/=L;gy/=L;gz/=L;
    id[o]=P.length/3;P.push(x-gx*d,y-gy*d,z-gz*d);N.push(gx,gy,gz)}
  const quad=(a,b,c,d,fl)=>{if(a<0||b<0||c<0||d<0)return;fl?I.push(a,b,c,a,c,d):I.push(a,c,b,a,d,c)};
  for(let k=1;k<nz-1;k++)for(let j=1;j<ny-1;j++)for(let i=1;i<nx-1;i++){const o=i+j*sy+k*sz,s=V[o]<0;
    if(s!==V[o+sx]<0)quad(id[o-sy-sz],id[o-sz],id[o],id[o-sy],s);
    if(s!==V[o+sy]<0)quad(id[o-sx-sz],id[o-sx],id[o],id[o-sz],s);
    if(s!==V[o+sz]<0)quad(id[o-sx-sy],id[o-sy],id[o],id[o-sx],s)}
  return{P,N,I}}
