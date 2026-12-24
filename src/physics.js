// Corpi rigidi: scatole che rimbalzano, scivolano e si fermano sul terreno
import * as THREE from 'three';
const v1=new THREE.Vector3(),v2=new THREE.Vector3(),v3=new THREE.Vector3(),r=new THREE.Vector3(),n=new THREE.Vector3(),q1=new THREE.Quaternion(),iq=new THREE.Quaternion(),t=new THREE.Vector3(),rc=new THREE.Vector3(),J=new THREE.Vector3();
const C=[];for(const x of[-1,1])for(const y of[-1,1])for(const z of[-1,1])C.push([x,y,z]);
export class Body{
  constructor(h,p,q,v,w,o={}){this.h=h;this.x=new THREE.Vector3(...p);this.q=q.clone();this.v=new THREE.Vector3(...v);this.w=new THREE.Vector3(...w);this.im=1/(o.m||1);const[a,b,c]=h.map(k=>k*2),m=o.m||1;this.ii=[12/(m*(b*b+c*c)),12/(m*(a*a+c*c)),12/(m*(a*a+b*b))];this.e=o.e??.22;this.mu=o.mu??.65;this.c=o.c||[0,0,0];this.t=0;this.still=0;this.sleep=false;this.hitV=0}
  inv(a){iq.copy(this.q).invert();a.applyQuaternion(iq);a.x*=this.ii[0];a.y*=this.ii[1];a.z*=this.ii[2];return a.applyQuaternion(this.q)}
  kick(p,j){this.sleep=false;this.still=0;r.copy(p).sub(this.x);this.v.addScaledVector(j,this.im);rc.crossVectors(r,j);this.w.add(this.inv(rc))}
  step(dt,height){if(this.sleep)return;this.t+=dt;this.v.y-=9.81*dt;this.v.multiplyScalar(1-.12*dt);this.w.multiplyScalar(1-.35*dt);const wl=this.w.length();if(wl>38)this.w.multiplyScalar(38/wl);
    this.x.addScaledVector(this.v,dt);if(wl>1e-4){q1.setFromAxisAngle(v1.copy(this.w).multiplyScalar(1/wl),Math.min(wl,38)*dt);this.q.premultiply(q1).normalize()}
    let touch=0,px=0,py=0,pz=0;this.hitV=0;
    for(const c of C){r.set(c[0]*this.h[0]+this.c[0],c[1]*this.h[1]+this.c[1],c[2]*this.h[2]+this.c[2]).applyQuaternion(this.q);const X=this.x.x+r.x,Y=this.x.y+r.y,Z=this.x.z+r.z,g=height(X,Z);if(Y>=g)continue;const e=.09;n.set(height(X-e,Z)-height(X+e,Z),2*e,height(X,Z-e)-height(X,Z+e)).normalize();const pen=(g-Y)*n.y;touch++;const k=Math.min(pen,.25)*.45;px=Math.abs(n.x*k)>Math.abs(px)?n.x*k:px;py=Math.max(py,n.y*k);pz=Math.abs(n.z*k)>Math.abs(pz)?n.z*k:pz;
      v1.crossVectors(this.w,r).add(this.v);const vn=v1.dot(n);if(vn>=0)continue;this.hitV=Math.max(this.hitV,-vn);rc.crossVectors(r,n);const ang=v2.copy(rc);this.inv(ang);const K=this.im+v3.crossVectors(ang,r).dot(n);const j=-(1+(vn<-1.2?this.e:0))*vn/K;J.copy(n).multiplyScalar(j);
      t.copy(v1).addScaledVector(n,-vn);const vt=t.length();if(vt>1e-4){t.multiplyScalar(1/vt);rc.crossVectors(r,t);const a2=v2.copy(rc);this.inv(a2);const Kt=this.im+v3.crossVectors(a2,r).dot(t);J.addScaledVector(t,-Math.min(this.mu*j,vt/Kt))}
      this.v.addScaledVector(J,this.im);rc.crossVectors(r,J);this.w.add(this.inv(rc))}
    this.x.x+=px;this.x.y+=py;this.x.z+=pz;if(touch){this.w.multiplyScalar(1-2.2*dt);this.v.multiplyScalar(1-.8*dt)}
    if(touch&&this.v.lengthSq()<.05&&this.w.lengthSq()<.25)this.still+=dt;else this.still=0;if(this.still>.35||this.t>12)this.sleep=true}}
