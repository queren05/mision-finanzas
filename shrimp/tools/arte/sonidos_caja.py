"""Melodías cortas propias (caja, bebidas, potenciadores) y el golpe de la forja, hechas por síntesis"""
import numpy as np, subprocess, os
S=44100; D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/sonido/'); rg=np.random.default_rng(4)
def sala(x,t=1.1,m=.22):
    n=int(S*t); h=rg.normal(0,1,n)*np.exp(-np.arange(n)/S*6/t); h=np.convolve(h,np.ones(6)/6,'same'); L=len(x)+n; y=np.fft.irfft(np.fft.rfft(x,L)*np.fft.rfft(h,L),L); return np.r_[x,np.zeros(n)]+y/np.abs(y).max()*np.abs(x).max()*m
def guarda(n,x,pico=.8):
    x=x/np.abs(x).max()*pico; k=int(S*.03); x[-k:]*=np.linspace(1,0,k)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(S),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',D+n+'.ogg'],input=x.astype('<f4').tobytes(),check=True); print(n,round(len(x)/S,2))
def f(m): return 440*2**((m-69)/12)
def pua(m,d=1.6,v=1.0):
    """lengüeta de caja de música: parciales inarmónicos y un chasquido"""
    t=np.arange(int(S*d))/S; y=sum(a*np.sin(2*np.pi*f(m)*(1+rg.normal(0,.0012))*r*t+rg.random()*6)*np.exp(-t*k) for r,a,k in ((1,1,3.2),(2.0,.25,5),(5.42,.22,11),(8.9,.08,20)) if f(m)*r<16000)
    k=int(S*.006); y[:k]+=rg.normal(0,.25,k)*np.linspace(1,0,k); y[:40]*=np.linspace(0,1,40); return y*v
def pon(L,dur):
    x=np.zeros(int(S*dur))
    for t,y in L: i=int(t*S); n=min(len(y),len(x)-i); x[i:i+n]+=y[:n]
    return x
# caja: la melodía se va frenando como si se acabara la cuerda
no=[76,81,84,83,81,88,84,80,76,83,86,84,83,80,81,81]; t=.15; L=[]
for i,m in enumerate(no): L.append((t+rg.normal(0,.006),pua(m,1.5,.9))); L.append((t,pua([57,64,52,64][i//2%4]+(12 if i%2 else 0),1.3,.35))); t+=.150+.013*i
guarda('caja_musica',sala(pon(L,5.2)))
L=[(.0,pua(81)),(.22,pua(80)),(.46,pua(77)),(.76,pua(74)),(1.15,pua(68,2)),(1.17,pua(62,2)),(1.19,pua(56,2))]; guarda('caja_adios',sala(pon(L,3.2),1.6,.4))
def campana(m,d,v=1): t=np.arange(int(S*d))/S; return v*sum(a*np.sin(2*np.pi*f(m)*r*t)*np.exp(-t*k) for r,a,k in ((1,1,2.6),(2.76,.4,4.5),(5.4,.2,8),(.5,.4,2)))*np.minimum(1,t*300)
guarda('poder',sala(pon([(i*.075,campana(m,1.3,.8)) for i,m in enumerate((69,73,76,81,85,88))]+[(.45,campana(57,1.8,.9))],2.4),1.4,.35))
n=int(S*1.1); t=np.arange(n)/S; s=np.sin(2*np.pi*np.cumsum(300+900*(t/1.1)**2)/S)*np.sin(np.pi*t/1.1)**2*.4; guarda('poder_sale',sala(np.r_[s,np.zeros(int(S*.4))]+pon([(.7,campana(81,.8,.5)),(.78,campana(88,.7,.4))],1.5)[:n+int(S*.4)],1.3,.4),.6)
guarda('bebe',sala(pon([(0,campana(64,1.2,.6)),(.13,campana(71,1.2,.7)),(.26,campana(76,1.4,.8)),(.42,campana(80,1.6,.7))],2.0),1.0,.3),.7)
def golpe(v=1.0):
    t=np.arange(int(S*1.4))/S; r=rg.normal(0,1,len(t)); y=np.sin(2*np.pi*(58*t+18*(1-np.exp(-t*30))/30*6))*np.exp(-t*9)*1.4+r*np.exp(-t*60)*.7
    for q,a,k in ((412,.5,5),(1087,.42,7),(1733,.34,8),(2610,.25,11),(3951,.16,15),(5210,.1,20)): y+=a*np.sin(2*np.pi*q*(1+rg.normal(0,.01))*t+rg.random()*6)*np.exp(-t*k)
    return y*v
t=np.arange(int(S*3.4))/S; b=rg.normal(0,1,len(t)); b=np.cumsum(b); b-=np.convolve(b,np.ones(900)/900,'same'); b=b/np.abs(b).max()*np.minimum(1,t*3)*np.clip((3.3-t)*4,0,1)*.5
va=rg.normal(0,1,len(t)); va=np.diff(va,prepend=0)*np.exp(-np.maximum(0,t-2.85)*5)*(t>2.85)*.25
guarda('forja',sala(b+va+pon([(.45,golpe()),(.95,golpe(.9)),(1.45,golpe(1.05)),(1.95,golpe(.95)),(2.45,golpe(1.1))],3.4),1.2,.3))
# ---- la Medusa: descarga con zumbido que cae, chasquidos y cola
def arco(d,s,g=1.0):
    q=np.random.default_rng(s); n=int(S*d); t=np.arange(n)/S; r=q.normal(0,1,n); e=np.zeros(n)
    for k in range(int(70*d)): i=int(q.random()**1.7*n*.9); m=min(int(S*q.uniform(.002,.012)),n-i); e[i:i+m]+=np.linspace(1,0,m)*q.uniform(.3,1)
    c=np.diff(r,prepend=0)*e*np.exp(-t*3.2/d); f0=np.cumsum(190*np.exp(-t*7)+62)/S; z=np.tanh(4*np.sin(2*np.pi*f0+2.5*np.sin(2*np.pi*f0*3.01)))*np.exp(-t*6/d); a=np.cumsum(2600*np.exp(-t*16)+300)/S
    return (c*1.1+z*.75+np.sin(2*np.pi*a)*np.exp(-t*14)*.6+np.sin(2*np.pi*(48*t+3*(1-np.exp(-t*25))))*np.exp(-t*11)*1.1)*g
for k in range(4): guarda(f'tiro_medusa_{k+1}',np.tanh(arco(.62,20+k)*1.3),.9)
guarda('cola_medusa_d',sala(np.r_[arco(.35,31)*.5,np.zeros(2000)],2.0,1.0),.5); guarda('cola_medusa_f',sala(np.r_[arco(.35,32)*.5,np.zeros(2000)],1.2,.6),.4); guarda('chispazo',arco(.4,40),.7)
