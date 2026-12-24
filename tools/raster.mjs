// Piccolo rasterizzatore per controllare i modelli senza browser
import sharp from 'sharp';
export async function tex(f,s=1024){const{data,info}=await sharp(f).ensureAlpha().resize(s,s,{fit:'fill'}).raw().toBuffer({resolveWithObject:true});return{d:data,w:info.width,h:info.height}}
export async function render(tris,{w=600,h=900,c=[0,.9,0],s=420,yaw=0,file}){ // tris: [{p:[3x3],uv?,t?,col}]
  const Z=new Float32Array(w*h).fill(-1e9),O=Buffer.alloc(w*h*3,90),cy=Math.cos(yaw),sy=Math.sin(yaw);
  for(const T of tris){const P=T.p.map(p=>{const x=p[0]-c[0],y=p[1]-c[1],z=p[2]-c[2];return[w/2+(x*cy-z*sy)*s,h/2-y*s,x*sy+z*cy]});const[a,b,q]=P;const A=(b[0]-a[0])*(q[1]-a[1])-(b[1]-a[1])*(q[0]-a[0]);if(!A)continue;
    const u=[b[0]-a[0],-(b[1]-a[1]),(b[2]-a[2])*s],v=[q[0]-a[0],-(q[1]-a[1]),(q[2]-a[2])*s];let n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];const l=Math.hypot(...n)||1;n=n.map(k=>k/l);if(n[2]<0)n=n.map(k=>-k);
    const x0=Math.max(0,Math.floor(Math.min(a[0],b[0],q[0]))),x1=Math.min(w-1,Math.ceil(Math.max(a[0],b[0],q[0]))),y0=Math.max(0,Math.floor(Math.min(a[1],b[1],q[1]))),y1=Math.min(h-1,Math.ceil(Math.max(a[1],b[1],q[1])));
    for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){const w1=((x-a[0])*(q[1]-a[1])-(y-a[1])*(q[0]-a[0]))/A,w2=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))/A,w0=1-w1-w2;if(w0<-.001||w1<-.001||w2<-.001)continue;const z=a[2]*w0+b[2]*w1+q[2]*w2,o=y*w+x;if(z<=Z[o])continue;let C=T.col||[170,160,150];
      if(T.t){const U=T.uv[0][0]*w0+T.uv[1][0]*w1+T.uv[2][0]*w2,V=T.uv[0][1]*w0+T.uv[1][1]*w1+T.uv[2][1]*w2,t=T.t,i=((((1-V)*t.h|0)%t.h+t.h)%t.h*t.w+((U*t.w|0)%t.w+t.w)%t.w)*4;if(t.d[i+3]<110)continue;C=[t.d[i],t.d[i+1],t.d[i+2]].map((k,j)=>T.col?k*T.col[j]/255:k)}
      let N=n;if(T.n){N=[0,1,2].map(k=>T.n[0][k]*w0+T.n[1][k]*w1+T.n[2][k]*w2);N=[N[0]*cy-N[2]*sy,N[1],N[0]*sy+N[2]*cy]}
      Z[o]=z;const L=.38+.75*Math.max(0,N[0]*-.45+N[1]*.55+N[2]*.7);for(let k=0;k<3;k++)O[o*3+k]=Math.min(255,C[k]*L)}}
  const im=sharp(O,{raw:{width:w,height:h,channels:3}});return file?im.jpeg({quality:90}).toFile(file):im.jpeg({quality:92}).toBuffer()}
export async function sheet(bufs,cols,w,h,file){const R=Math.ceil(bufs.length/cols);await sharp({create:{width:cols*w,height:R*h,channels:3,background:'#222'}}).composite(bufs.map((b,i)=>({input:b,left:(i%cols)*w,top:(i/cols|0)*h}))).jpeg({quality:88}).toFile(file)}
