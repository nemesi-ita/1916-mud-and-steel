# Mappa del viso (proiezione frontale, 17 x 22 cm): R,G pendenza, B incavi, A barba rasa. python tools/godot/volto.py
import numpy as np, subprocess
N=1024; R=np.random.default_rng(16)
x=(np.arange(N)+.5)/N*.17-.085; y=1.72-(np.arange(N)+.5)/N*.22; X,Y=np.meshgrid(x,y); A=np.abs(X)
fx=np.fft.rfftfreq(N,.17/N)*1; fy=np.fft.fftfreq(N,.22/N); FX,FY=np.meshgrid(fx,fy); F2=FX**2+FY**2
def blur(a,s): return np.fft.irfft2(np.fft.rfft2(a)*np.exp(-2*np.pi**2*s*s*F2),(N,N))
def rum(s): n=blur(R.normal(size=(N,N)),s); return n/n.std()
def ss(a,b,t): t=np.clip((t-a)/(b-a),0,1); return t*t*(3-2*t)
wx,wy=rum(.006)*.0009,rum(.006)*.0009
def piega(pts,w,d,sym=True):
    # solco lungo una curva: largo w, profondo d, sfuma ai capi
    P=np.array(pts,float); T=np.linspace(0,1,len(P)); t=np.linspace(0,1,50)
    if len(P)>2:
        c=np.polyfit(T,P,min(len(P)-1,3)); C=np.stack([np.polyval(c[:,0],t),np.polyval(c[:,1],t)],1)
    else: C=P[0]+(P[1]-P[0])*t[:,None]
    ax=(A if sym else X)+wx; best=np.full((N,N),1e9); tt=np.zeros((N,N))
    for (a,b),u in zip(zip(C[:-1],C[1:]),t):
        e=b-a; L=(e**2).sum()+1e-12; q=np.clip(((ax-a[0])*e[0]+(Y+wy-a[1])*e[1])/L,0,1)
        D=np.hypot(ax-a[0]-e[0]*q,Y+wy-a[1]-e[1]*q); m=D<best; best[m]=D[m]; tt[m]=(u+q/49)[m]
    return -d*np.exp(-(best/w)**2)*ss(0,.18,tt)*ss(1,.72,tt)
H=np.zeros((N,N)); mm=.001
for i,yy in enumerate((1.673,1.682,1.691,1.700)): H+=piega([(-.040,yy-.003),(-.015,yy),(.015,yy+.0006),(.040,yy-.003)],.0017,.26*mm,False)
H+=piega([(.0065,1.648),(.0075,1.660),(.0060,1.672)],.0014,.34*mm)
for a,l in ((.45,.015),(.12,.018),(-.22,.018),(-.55,.015)): H+=piega([(.0475,1.6385+a*.004),(.0475+l*np.cos(a),1.6385+a*.004+l*np.sin(a))],.0007,.34*mm)
H+=piega([(.0150,1.6335),(.0230,1.6272),(.0330,1.6262),(.0430,1.6315)],.0011,.55*mm)
H+=piega([(.0170,1.6275),(.0260,1.6190),(.0370,1.6175),(.0460,1.6235)],.0017,.45*mm)
H+=piega([(.0190,1.5905),(.0270,1.5810),(.0340,1.5700),(.0370,1.5580)],.0021,1.05*mm)
H+=piega([(.0325,1.5670),(.0345,1.5590),(.0345,1.5490)],.0014,.60*mm)
H+=piega([(.0440,1.6060),(.0480,1.5900),(.0480,1.5720)],.0022,.38*mm)
H+=piega([(-.0150,1.5525),(0,1.5550),(.0150,1.5525)],.0019,.60*mm,False)
H+=piega([(.0035,1.5790),(.0040,1.5745)],.0014,.30*mm)
# pelle: grana incrociata, pori su naso e guance, screpolature delle labbra
lab=np.exp(-((X/.030)**2+((Y-1.5695)/.0065)**2)**2); naso=np.exp(-((X/.020)**2+((Y-1.597)/.020)**2)); gua=np.exp(-(((A-.040)/.020)**2+((Y-1.603)/.020)**2))
grana=blur(R.normal(size=(N,N)),.00033); grana/=grana.std(); por=blur((R.random((N,N))<.010).astype(float),.00030); por/=por.max()
H+=grana*.020*mm-por*(.05+.16*naso+.10*gua)*mm*(1-lab); H+=lab*np.sin(X*3300+rum(.002)*1.2)*.055*mm
gx=np.gradient(H,axis=1)/(.17/N); gy=-np.gradient(H,axis=0)/(.22/N)
cav=np.clip(1+(H-blur(H,.0030))/(.55*mm),0,1)
# barba: baffo, mento, mandibola, collo; ogni pelo un segno corto
reg=np.maximum(ss(1.586,1.576,Y)*ss(.062,.040,A)*ss(1.500,1.512,Y),ss(.036,.052,A)*ss(1.615,1.585,Y)); reg*=1-np.exp(-((X/.029)**2+((Y-1.5695)/.0058)**2)**3); reg*=1-.7*np.exp(-(((A-.038)/.012)**2+((Y-1.590)/.010)**2))
pe=np.zeros((N,N)); 
for _ in range(52000):
    i,j=R.integers(2,N-8),R.integers(2,N-2)
    if R.random()<reg[i,j]: 
        L=R.integers(2,5); s=R.uniform(.45,1); 
        for q in range(L): pe[i+q,min(N-1,max(0,j+int(q*np.sign(X[i,j])*.4)))]=s
pe=np.clip(blur(pe,.00012)*1.25,0,1); al=np.clip(pe*.85+reg*.22,0,1)
K=1.0; O=np.stack([np.clip(gx*K*.5+.5,0,1),np.clip(gy*K*.5+.5,0,1),cav,al],2); O=(O*255+.5).astype(np.uint8)
print('pendenza max',np.abs(gx).max().round(2),'incavi',cav.min().round(2))
subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',f'{N}x{N}','-i','-','-frames:v','1','godot/tex/volto.png'],input=O.tobytes(),check=True)
