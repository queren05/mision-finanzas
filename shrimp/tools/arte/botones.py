"""Botonera de móvil: aros finos, iconos lisos y placas. -> assets/ui/movil/*.png"""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as G, zoom
O=os.path.join(os.path.dirname(__file__),'../../assets/ui/movil/'); os.makedirs(O,exist_ok=True); rng=np.random.default_rng(7)
def ruido(w,h,e):
    r=0
    for k,a in ((e,1),(e*2.3,.6),(e*5,.35)):
        g=rng.random((int(k)+4,int(k*w/h)+4)); r=r+a*zoom(g,(h/ (g.shape[0]-3)+.01,w/(g.shape[1]-3)+.01),order=3)[:h,:w]
    r=(r-r.min())/(r.max()-r.min()); return r
def luz(H,esp,k=1.0):
    gy,gx=np.gradient(H); n=np.dstack([-gx*k,-gy*k,np.ones_like(H)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
    l=np.array([-.45,-.75,.55]); l/=np.linalg.norm(l); d=np.clip(n@l,0,1); h=l+[0,0,1]; h=h/np.linalg.norm(h); s=np.clip(n@h,0,1)**esp; return d,s
def rayas(w,h,n):
    im=Image.new('L',(w,h),0); d=ImageDraw.Draw(im)
    for _ in range(n):
        x,y=rng.random(2)*[w,h]; a=rng.normal(.5,.5); l=rng.random()**2*w*.22; d.line([x,y,x+np.cos(a)*l,y+np.sin(a)*l],fill=int(60+150*rng.random()),width=1)
    return np.asarray(im,float)/255
def guarda(n,rgb,a,t):
    im=Image.fromarray((np.dstack([np.clip(rgb,0,1),np.clip(a,0,1)])*255).astype(np.uint8)); im.resize(t,Image.LANCZOS).save(O+n+'.png')
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# Todo liso: cristal oscuro, una línea fina y nada de óxido, tornillos ni rayas
def circ(N=1024): y,x=np.mgrid[0:N,0:N]; c=(N-1)/2; return x,y,c,np.hypot(x-c,y-c)/c
def aro(n,ac,tinte=0.0,fondo=.46):
    x,y,c,r=circ(); d=sm(.972,.960,r); li=d*sm(.922,.934,r); rgb=np.array([.030,.036,.044])*(1-tinte)+np.array(ac)*tinte; lu=1+.35*sm(.9,-.9,(y-c)/c)[...,None]
    rgb=np.ones((*r.shape,3))*rgb*lu; rgb=rgb*(1-li[...,None])+np.array(ac)*li[...,None]; a=np.maximum(d*fondo,li*.92); a=np.maximum(a,.22*sm(1.0,.965,r)*(1-d)); guarda(n,rgb,a,(384,384))
aro('aro',(.90,.93,.96)); aro('aro_rojo',(.93,.20,.13),.42,.66); aro('aro_ambar',(1.0,.70,.28))
x,y,c,r=circ(); guarda('pomo',np.ones((*r.shape,3))*(.52+.10*sm(.9,-.9,(y-c)/c))[...,None],sm(.98,.965,r)*.88,(384,384))
d=sm(.985,.977,r); li=d*sm(.957,.965,r); guarda('base',np.ones((*r.shape,3))*np.where(li>.5,.92,.03)[...,None],np.maximum(d*.26,li*.55),(512,512))
def placa(n,co,a0,barra=None):
    w,h=640,240; im=Image.new('L',(w,h),0); ImageDraw.Draw(im).rounded_rectangle([2,2,w-3,h-3],20,fill=255); m=np.asarray(im.filter(ImageFilter.GaussianBlur(1)),float)/255; rgb=np.ones((h,w,3))*np.array(co); a=m*a0
    if barra: b=(np.arange(w)<12)[None,:]*m; rgb=rgb*(1-b[...,None])+np.array(barra)*b[...,None]; a=np.maximum(a,b)
    guarda(n,rgb,a,(w//2,h//2))
placa('placa',(.030,.036,.044),.58); placa('placa_on',(.62,.10,.07),.90,(1,.36,.26))
# iconos
S=768
def ico(n,f):
    im=Image.new('L',(S,S),0); f(ImageDraw.Draw(im),im); a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)),float)/255; guarda('i_'+n,np.ones((S,S,3))*.97,a,(256,256))
def lin(d,p,w,f=255):
    d.line(p,fill=f,width=w,joint='curve')
    for q in (p[0],p[-1]): d.ellipse([q[0]-w/2,q[1]-w/2,q[0]+w/2,q[1]+w/2],fill=f)
def bala(d,x,y,h,w):
    d.rounded_rectangle([x-w/2,y+h*.40,x+w/2,y+h],w*.12,fill=255); d.rectangle([x-w/2,y+h*.86,x+w/2,y+h*.885],fill=0); d.rectangle([x-w/2-6,y+h*.93,x+w/2+6,y+h],fill=255)
    P=[(x-w*.40,y+h*.37)]+[(x-w*.40*np.cos(t)**.7,y+h*.37-h*.37*np.sin(t)) for t in np.linspace(0,np.pi/2,14)]+[(x+w*.40*np.cos(t)**.7,y+h*.37-h*.37*np.sin(t)) for t in np.linspace(np.pi/2,0,14)]; d.polygon(P,fill=255)
def disparar(d,im): bala(d,384,120,520,150); bala(d,204,210,420,118); bala(d,564,210,420,118)
def apuntar(d,im):
    d.ellipse([144,144,624,624],outline=255,width=44)
    for k in ((384,60,384,270),(384,498,384,708),(60,384,270,384),(498,384,708,384)): d.line(k,fill=255,width=34)
    d.ellipse([352,352,416,416],fill=255)
def recargar(d,im):
    d.arc([84,84,684,684],-60,215,fill=255,width=52); 
    a=np.radians(-60); cx,cy=384+274*np.cos(a),384+274*np.sin(a); d.polygon([(cx-100,cy-74),(cx+66,cy-86),(cx+14,cy+84)],fill=255)
    d.polygon([(300,232),(452,232),(470,500),(420,552),(320,540)],fill=255)
    for k in range(4): d.line([326+k*4,290+k*58,440+k*5,290+k*58],fill=0,width=14)
def saltar(d,im):
    d.ellipse([398,70,506,178],fill=255); lin(d,[(420,215),(372,390)],104); lin(d,[(400,235),(520,300),(600,214)],50); lin(d,[(396,240),(270,280),(214,392)],50); lin(d,[(386,400),(500,470),(470,600)],64); lin(d,[(356,400),(290,520),(170,566)],64); lin(d,[(190,690),(330,690)],26); lin(d,[(420,690),(590,690)],26)
def agachar(d,im):
    d.ellipse([430,190,540,300],fill=255); lin(d,[(420,330),(300,470)],104); lin(d,[(430,340),(530,430),(630,404)],48); lin(d,[(300,480),(470,470),(450,640)],64); lin(d,[(290,490),(330,610),(180,640)],64); lin(d,[(150,700),(620,700)],26)
def golpe(d,im):
    d.polygon([(630,96),(676,142),(352,512),(262,430)],fill=255); d.line([(610,170),(340,440)],fill=0,width=12); lin(d,[(214,392),(384,556)],44); lin(d,[(270,498),(136,640)],76); 
    for k in range(4): d.line([(206+k*22-38,540-k*22-8+20),(206+k*22+20,590-k*22+20)],fill=0,width=9)
def usar(d,im):
    d.rounded_rectangle([250,380,540,650],90,fill=255)
    for k,(x,t) in enumerate(((286,190),(362,130),(438,150),(510,220))): lin(d,[(x,t),(x,470)],62)
    lin(d,[(290,560),(170,430)],62); 
    for x in (324,400,475): d.line([(x,300),(x,440)],fill=0,width=9)
def linterna(d,im):
    d.polygon([(330,250),(520,180),(560,300),(560,470),(520,590),(330,520)],fill=255); d.rounded_rectangle([80,300,312,470],30,fill=255); d.rounded_rectangle([160,268,230,310],14,fill=255)
    for a in (-24,0,24): t=np.radians(a); lin(d,[(600+0*a,385+np.sin(t)*230),(700,385+np.sin(t)*400)],30)
def pausa(d,im): d.rounded_rectangle([210,170,330,600],22,fill=255); d.rounded_rectangle([438,170,558,600],22,fill=255)
def correr(d,im):
    d.ellipse([470,70,580,180],fill=255); lin(d,[(470,220),(370,400)],104); lin(d,[(450,240),(310,240),(240,350)],50); lin(d,[(480,240),(540,350),(660,330)],50); lin(d,[(380,410),(500,480),(490,650)],64); lin(d,[(350,410),(300,540),(130,560)],64)
for f in (disparar,apuntar,recargar,saltar,agachar,golpe,usar,linterna,pausa,correr): ico(f.__name__,f)
def granada(d,im):
    c=(384,420); 
    for k in range(18): a=k*np.pi/9; d.polygon([(c[0]+170*np.cos(a-.13),c[1]+170*np.sin(a-.13)),(c[0]+285*np.cos(a),c[1]+285*np.sin(a)),(c[0]+170*np.cos(a+.13),c[1]+170*np.sin(a+.13))],fill=255)
    d.ellipse([204,240,564,600],fill=255); d.rounded_rectangle([330,130,438,260],14,fill=255); d.line([438,150,600,210],fill=255,width=34)
ico('granada',granada)

def cambiar(d,im):
    for y,s in ((270,1),(498,-1)): d.line([(150,y),(618,y)],fill=255,width=54); x=618 if s>0 else 150; d.polygon([(x-s*20,y-104),(x+s*96,y),(x-s*20,y+104)],fill=255)
ico('cambiar',cambiar)
