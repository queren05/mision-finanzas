"""Iconos de bebidas y potenciadores: chapa de botella con dibujo blanco"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math, os
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/ui/'); N=1024; C=N/2
def chapa(col):
    im=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(im)
    p=[(C+math.cos(a)*r,C+math.sin(a)*r) for a,r in ((i/630*2*math.pi,470+22*math.cos(i/630*2*math.pi*21)) for i in range(630))]; d.polygon(p,fill=tuple(int(c*.45) for c in col)+(255,))
    for k in range(40): t=k/39; r=420-t*8; d.ellipse((C-r,C-r+t*6,C+r,C+r+t*6),fill=tuple(int(c*(.72+.28*t)) for c in col)+(255,)) if k%13==0 else None
    s=Image.new('RGBA',(N,N),(0,0,0,0)); ImageDraw.Draw(s).ellipse((C-330,C-440,C+330,C-60),fill=(255,255,255,46)); return Image.alpha_composite(im,s.filter(ImageFilter.GaussianBlur(40)))
W=(255,255,255,255)
def P(d,pts,f=W): d.polygon([(C+x*300,C+y*300) for x,y in pts],fill=f)
def O(d,x,y,r,f=W,ry=None): ry=ry or r; d.ellipse((C+(x-r)*300,C+(y-ry)*300,C+(x+r)*300,C+(y+ry)*300),fill=f)
def blindado(d,c): P(d,[(-.8,-.75),(0,-1),(.8,-.75),(.76,.15),(.45,.68),(0,1),(-.45,.68),(-.76,.15)]); P(d,[(-.18,-.5),(.18,-.5),(.18,-.15),(.5,-.15),(.5,.2),(.18,.2),(.18,.55),(-.18,.55),(-.18,.2),(-.5,.2),(-.5,-.15),(-.18,-.15)],c)
def rapida(d,c): P(d,[(.25,-1.05),(-.62,.18),(-.06,.18),(-.28,1.05),(.62,-.25),(.06,-.25)])
def doble(d,c):
    for x in (-.42,.42): P(d,[(x-.27,-.2),(x+.27,-.2),(x+.27,.72),(x-.27,.72)]); P(d,[(x-.27,-.26)]+[(x+.27*math.cos(a),-.26-.75*math.sin(a)) for a in [math.pi-k*math.pi/24 for k in range(25)]]); P(d,[(x-.31,.80),(x+.31,.80),(x+.31,.96),(x-.31,.96)])
def segunda(d,c):
    for i in range(3): y=-.45+i*.5; q=[(-1+k/30*2,y+.16*math.sin(k/30*2*math.pi*1.5)) for k in range(31)]; P(d,[(x,v-.11) for x,v in q]+[(x,v+.11) for x,v in q[::-1]])
    P(d,[(0,-1.12),(.34,-.72),(.13,-.72),(.13,-.5),(-.13,-.5),(-.13,-.72),(-.34,-.72)])
def ligera(d,c): P(d,[(-.35,-.95),(.22,-.95),(.22,.05),(.88,.36),(.92,.62),(-.42,.62)]); P(d,[(-.45,.70),(.95,.70),(.95,.92),(-.45,.92)]); [P(d,[(-1.05+i*.1,-.6+i*.42),(-.5,-.6+i*.42),(-.5,-.48+i*.42),(-1.05+i*.1,-.48+i*.42)]) for i in range(3)]
def letal(d,c): O(d,0,-.2,.82,W,.78); P(d,[(-.45,.3),(.45,.3),(.40,.95),(-.40,.95)]); O(d,-.33,-.12,.23,c); O(d,.33,-.12,.23,c); P(d,[(0,.12),(.12,.36),(-.12,.36)],c); [P(d,[(x-.025,.6),(x+.025,.6),(x+.025,.95),(x-.025,.95)],c) for x in (-.2,0,.2)]
def erizo(d,c): O(d,0,.08,.52); [P(d,[(.5*math.cos(a-.10),.08+.5*math.sin(a-.10)),(1.0*math.cos(a),.08+1.0*math.sin(a)),(.5*math.cos(a+.10),.08+.5*math.sin(a+.10))]) for a in [k*math.pi/9 for k in range(18)]]
def dobles(d,c): f=ImageFont.truetype(os.path.join(D,'../fuentes/BlackOpsOne.ttf'),470); d.text((C,C+6),'2X',font=f,fill=W,anchor='mm')
for n,f,col in (('blindado',blindado,(196,38,30)),('rapida',rapida,(34,150,82)),('doble',doble,(214,140,20)),('segunda',segunda,(36,112,190)),('ligera',ligera,(214,88,26)),('letal',letal,(190,142,30)),('dobles',dobles,(190,142,30)),('erizo',erizo,(70,74,80))):
    im=chapa(col); f(ImageDraw.Draw(im),tuple(int(k*.85) for k in col)+(255,)); im.resize((128,128),Image.LANCZOS).save(D+'ico_'+n+'.png')
