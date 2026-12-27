# Passi su terra asciutta e su neve, sintetizzati: tonfo del tallone, grani che si spostano, fruscio. python tools/godot/passi.py
import numpy as np, subprocess, wave, os
SR=44100; R=np.random.default_rng(16)
def filt(x,lo,hi):
    F=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); m=1/(1+(lo/np.maximum(f,1))**4)*1/(1+(f/hi)**4); return np.fft.irfft(F*np.sqrt(m),len(x))
def env(n,t0,a,d): t=np.arange(n)/SR-t0; return np.where(t<0,0,np.where(t<a,t/a,np.exp(-(t-a)/d)))
def grani(n,t0,t1,k,lo,hi):
    o=np.zeros(n)
    for _ in range(k):
        i=int(R.uniform(t0,t1)*SR); L=int(R.uniform(.0008,.005)*SR); g=R.normal(size=L)*np.hanning(L)*R.uniform(.15,1)**2
        if i+L<n: o[i:i+L]+=g
    return filt(o,lo,hi)
def terra(i):
    n=int(.34*SR); a=R.uniform(.10,.135)
    x=filt(R.normal(size=n),45,R.uniform(130,190))*env(n,.004,.004,.030)*3.2+filt(R.normal(size=n),70,240)*env(n,a,.008,.030)*1.5
    x+=filt(R.normal(size=n),380,2300)*(env(n,.004,.006,.022)*.32+env(n,a,.02,.045)*.26)
    return x+grani(n,.004,a+.10,int(R.uniform(60,110)),700,5200)*.85
def neve(i):
    n=int(.42*SR); a=R.uniform(.09,.12)
    x=filt(R.normal(size=n),60,210)*env(n,.004,.01,.040)*1.6
    g=grani(n,.004,.26,int(R.uniform(260,380)),900,7200)
    return x+g*1.5+filt(R.normal(size=n),900,4200)*(env(n,.01,.05,.05)*.22+env(n,a,.05,.07)*.18)
for nome,f in (("terra",terra),("neve",neve)):
    for i in range(6):
        x=f(i); x=x/np.abs(x).max()*.72; x[-400:]*=np.linspace(1,0,400)
        w=f"build/tmp/{nome}{i}.wav"; os.makedirs("build/tmp",exist_ok=True)
        with wave.open(w,"wb") as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x*32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg","-v","error","-y","-i",w,"-c:a","libvorbis","-q:a","5",f"godot/sfx/{nome}{i}.ogg"],check=True)
print("passi fatti")
# tuono: schianto, brontolio che rotola e si spegne
def tuono(i):
    n=int(R.uniform(6.5,8.5)*SR); t=np.arange(n)/SR; x=filt(R.normal(size=n),18,95)
    e=np.zeros(n)
    for _ in range(9): c=abs(R.normal(0,1.6)); e+=R.uniform(.3,1)*np.exp(-((t-c-.25)/R.uniform(.18,.7))**2)
    x=x*e*np.exp(-t/2.6)*3+filt(R.normal(size=n),90,700)*np.exp(-t/.45)*(t>.02)*[.9,.35,.1][i%3]
    return x*np.minimum(1,(n/SR-t)/1.5)
for i in range(3):
    x=tuono(i); x=x/np.abs(x).max()*.85; w=f"build/tmp/tuono{i}.wav"
    with wave.open(w,"wb") as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes((x*32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg","-v","error","-y","-i",w,"-c:a","libvorbis","-q:a","5",f"godot/sfx/tuono{i}.ogg"],check=True)
