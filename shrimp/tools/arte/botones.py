"""Botonera de móvil: aros de metal gastado, iconos y placas. -> assets/ui/movil/*.png"""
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
def aro(n,acento,dentro=.50,N=1024):
    y,x=np.mgrid[0:N,0:N]; c=(N-1)/2; r=np.hypot(x-c,y-c)/c; an=np.arctan2(y-c,x-c)
    H=sm(.985,.94,r)*sm(.76,.80,r)*26; H+=sm(.80,.775,r)*(-6)+sm(.0,.78,r)*8*(r<.78)
    for k in range(6): q=np.hypot(x-c-np.cos(k*np.pi/3+.52)*c*.872,y-c-np.sin(k*np.pi/3+.52)*c*.872)/c; H+=sm(.040,.030,q)*9-sm(.017,.012,q)*9
    mu=np.abs(((an*180/np.pi+180)%6)-3)<.7; H-=mu*(r>.945)*(r<.975)*4
    ru=ruido(N,N,40); fi=ruido(N,N,170); ra=rayas(N,N,420); H=G(H,1.6)+ru*1.2+fi*.8; d,s=luz(H,28,.55)
    met=np.array([.23,.25,.27])*(.75+.5*ru[...,None]); gas=sm(.55,.75,ru+.45*sm(.90,.97,r)+.3*sm(.80,.775,r)*0); met=met*(1-gas[...,None])+np.array([.52,.50,.46])*gas[...,None]; ox=sm(.62,.80,ruido(N,N,14)); met=met*(1-.55*ox[...,None])+np.array([.30,.15,.07])*.55*ox[...,None]
    pin=(r>.775)*(r<.805); met=np.where(pin[...,None],np.array(acento)*(.7+.4*fi[...,None]),met)
    rgb=met*(.25+1.05*d[...,None])+s[...,None]*(.30+.5*gas[...,None])+ra[...,None]*.12*(r>.8)[...,None]
    inn=r<.775; vid=np.array([.035,.045,.055])*(1+.7*fi[...,None]); br=sm(.75,.2,np.hypot((x-c)/c,(y-c)/c+.62)/1.0)*.16; vid=vid+br[...,None]+np.array(acento)*(sm(.45,.775,r)**3*.35)[...,None]
    rgb=np.where(inn[...,None],vid,rgb); a=np.where(inn,dentro+.25*sm(.4,.775,r),1.0)*sm(1.0,.985,r); guarda(n,rgb,a,(384,384))
aro('aro',(.62,.66,.70)); aro('aro_rojo',(.95,.16,.08),.58); aro('aro_ambar',(1.0,.60,.12))
# palanca
N=1024; y,x=np.mgrid[0:N,0:N]; c=(N-1)/2; r=np.hypot(x-c,y-c)/c
H=sm(.98,.80,r)*60-sm(.62,.0,r)*34; q=(np.abs((x+y)%46-23)<4)|(np.abs((x-y)%46-23)<4); H-=q*(r<.6)*7; ru=ruido(N,N,60); d,s=luz(G(H,2)+ru*2,16,.35); rgb=np.array([.13,.14,.15])*(.6+.8*ru[...,None])*(.3+1.3*d[...,None])+s[...,None]*.22; guarda('pomo',rgb,sm(1,.98,r)*.96,(256,256))
an=np.arctan2(y-c,x-c); H=sm(.99,.96,r)*sm(.90,.93,r)*18; tic=(np.abs(((an*180/np.pi+180)%15)-7.5)<.8)*(r>.82)*(r<.885); d,s=luz(G(H,2)+ru*1.5,24,.6); me=np.array([.30,.32,.34])*(.6+.8*ru[...,None])*(.3+d[...,None])+s[...,None]*.4; rgb=np.where((r>.895)[...,None],me,np.array([.04,.05,.06])); rgb=np.where(tic[...,None]>0,np.array([.8,.82,.85]),rgb); a=np.where(r>.895,.9,.30+.22*sm(.3,.9,r)); a=np.where(tic,.75,a)*sm(1,.985,r)
for k in range(4): # flechas
    ux,uy=np.cos(k*np.pi/2),np.sin(k*np.pi/2); px=(x-c)/c*ux+(y-c)/c*uy; py=-(x-c)/c*uy+(y-c)/c*ux; f=(px>.62)*(px<.74)*(np.abs(py)<(.74-px)*.9); rgb=np.where(f[...,None],np.array([.85,.87,.9]),rgb); a=np.where(f,.7,a)
guarda('base',rgb,a,(512,512))
# placas (se estiran por el centro)
def placa(n,w,h,ac,ce):
    y,x=np.mgrid[0:h,0:w]; co=34; dx=np.maximum(np.abs(x-w/2)-(w/2-co),0); dy=np.maximum(np.abs(y-h/2)-(h/2-co),0); e=np.minimum(np.minimum(x,w-1-x),np.minimum(y,h-1-y)).astype(float); ch=(np.abs(x-w/2)-(w/2))+(np.abs(y-h/2)-(h/2)); e=np.minimum(e,(-ch-co)/1.414)
    ru=ruido(w,h,18); fi=ruido(w,h,90); H=sm(0,9,e)*14-sm(16,20,e)*8; 
    for bx in (38,w-38):
        for by in (38,h-38): q=np.hypot(x-bx,y-by); H+=sm(11,8,q)*8-(np.abs((x-bx)*.6+(y-by)*.8)<2)*(q<7)*5
    d,s=luz(G(H,1.2)+ru*2+fi*1.2,26,.7); gas=sm(.55,.80,ru*.55+.62*sm(13,2,e)); col=np.array(ce)*(.88+.22*ru[...,None]); col=col*(1-gas[...,None])+np.array([.46,.45,.42])*gas[...,None]; ox=sm(.72,.92,ruido(w,h,7)); col=col*(1-.5*ox[...,None])+np.array([.28,.14,.07])*.5*ox[...,None]; rgb=col*(.3+1.0*d[...,None])+s[...,None]*.3+rayas(w,h,160)[...,None]*.10
    li=(e>19)*(e<22); rgb=np.where(li[...,None],np.array(ac)*(.7+.5*fi[...,None]),rgb); guarda(n,rgb,sm(0,2,e)*np.where(e>22,.86,1),(w//2,h//2))
placa('placa',640,240,(.45,.48,.50),(.11,.125,.14)); placa('placa_on',640,240,(.95,.18,.09),(.20,.09,.08))
# iconos
S=768
def ico(n,f):
    im=Image.new('L',(S,S),0); f(ImageDraw.Draw(im),im); a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)),float)/255; H=G(a,5)*16; d,s=luz(H,20,.6); ru=ruido(S,S,50); des=1-.35*sm(.62,.8,ru); rgb=np.repeat((.62+.45*d+.25*s)[...,None],3,2)*np.array([.95,.96,.97]); so=np.roll(G(a,9),8,0); al=np.clip(a*des+so*.55*(1-a),0,1); guarda('i_'+n,np.where(a[...,None]>.5,rgb,rgb*a[...,None]),al,(192,192))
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
