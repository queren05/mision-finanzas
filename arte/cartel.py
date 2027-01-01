"""Genera el cartel (320x180 dp) y el icono de Medusa TV como HTML para Chromium."""
import math,sys
def tent(x0,y0,largo,amp,fase,ancho,n=26):
    # tentaculo: cinta que se afina, ondulada
    c=[];
    for i in range(n+1):
        t=i/n; x=x0+amp*math.sin(fase+t*4.4)*(t**.8)+ (x0)*.10*t; y=y0+largo*t; c.append((x,y,ancho*(1-t)**.9/2+.25))
    izq=' '.join(f'{x-w:.2f},{y:.2f}' for x,y,w in c); der=' '.join(f'{x+w:.2f},{y:.2f}' for x,y,w in reversed(c))
    return izq+' '+der
def medusa():
    fondo=[(-37,8,74,7,.3,3.0),(-25,11,104,9,1.5,3.2),(25,11,98,9,3.6,3.2),(37,8,78,7,2.4,3.0),(-12,12,90,7,2.9,3),(13,12,112,8,.4,3)]
    brazos=[(-8,10,84,10,.2,10),(8,10,76,10,3.3,10),(0,10,96,8,1.7,8)]
    s='<g filter="url(#halo)" opacity=".55"><ellipse cx="0" cy="-16" rx="46" ry="36" fill="#9a7bff"/></g>'
    s+=''.join(f'<polygon points="{tent(*b)}" fill="url(#br)"/>' for b in brazos)
    s+=''.join(f'<polygon points="{tent(*f)}" fill="url(#te)"/>' for f in fondo)
    campana='M-50,4 C-52,-34 -30,-58 0,-58 C30,-58 52,-34 50,4 C50,11 42,13 37.5,7 C33,14 24,15 19,8.500 C14,16 5,16.500 0,9.500 C-5,16.500 -14,16 -19,8.500 C-24,15 -33,14 -37.5,7 C-42,13 -50,11 -50,4 Z'
    s+=f'<path d="{campana}" fill="url(#ca)"/>'
    s+='<path d="M-31,0 C-33,-25 -19,-41 0,-41 C19,-41 33,-25 31,0 C20,6 -20,6 -31,0Z" fill="url(#de)" filter="url(#sv)"/>'
    for k in (-1,-.45,.45,1): s+=f'<path d="M{k*5:.1f},-54 Q{k*36:.1f},-36 {k*37.5:.1f},3" fill="none" stroke="#fff" stroke-opacity=".20" stroke-width="1.1"/>'
    s+='<path d="M-38,-20 C-34,-38 -22,-48 -8,-51" fill="none" stroke="#fff" stroke-opacity=".9" stroke-width="4.2" stroke-linecap="round"/><circle cx="-41" cy="-9.500" r="2.1" fill="#fff" opacity=".85"/>'
    return s
DEFS='''<defs>
<radialGradient id="bg" cx="%s" cy="%s" r=".75"><stop offset="0" stop-color="#2b1d55"/><stop offset=".5" stop-color="#120d22"/><stop offset="1" stop-color="#07060b"/></radialGradient>
<linearGradient id="ca" x1=".2" y1="0" x2=".7" y2="1"><stop offset="0" stop-color="#efe7ff"/><stop offset=".45" stop-color="#b79bff"/><stop offset="1" stop-color="#7650ee"/></linearGradient>
<radialGradient id="de" cx=".5" cy=".9" r=".8"><stop offset="0" stop-color="#ffc7ec" stop-opacity=".95"/><stop offset=".55" stop-color="#d7a6ff" stop-opacity=".45"/><stop offset="1" stop-color="#c9b0ff" stop-opacity="0"/></radialGradient>
<linearGradient id="te" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c8b2ff"/><stop offset=".6" stop-color="#a587ff" stop-opacity=".75"/><stop offset="1" stop-color="#8a6bff" stop-opacity="0"/></linearGradient>
<linearGradient id="br" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc4ec" stop-opacity=".95"/><stop offset=".6" stop-color="#d79bff" stop-opacity=".5"/><stop offset="1" stop-color="#a77bff" stop-opacity="0"/></linearGradient>
<filter id="sv" x="-20%%" y="-20%%" width="140%%" height="140%%"><feGaussianBlur stdDeviation="3.2"/></filter><filter id="halo" x="-100%%" y="-100%%" width="300%%" height="300%%"><feGaussianBlur stdDeviation="17"/></filter></defs>'''
def pag(w,h,cuerpo,cx,cy):
    return f'''<!doctype html><meta charset=utf8><style>@font-face{{font-family:N;src:url(nunito.woff2);font-weight:200 1000}}*{{margin:0}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{DEFS%(cx,cy)}<rect width="{w}" height="{h}" fill="url(#bg)"/>{cuerpo}</svg>'''
S=sys.argv[1]
open(S+'/cartel.html','w').write(pag(320,180,f'''<g transform="translate(82,81) rotate(-9) scale(.86)">{medusa()}</g>
<text x="143" y="104" font-family="N" font-weight="800" font-size="43" letter-spacing="-1.1" fill="#fff">Medusa</text>''','.26','.42'))
open(S+'/icono.html','w').write(pag(108,108,f'<g transform="translate(54,47) rotate(-9) scale(.5)">{medusa()}</g>','.5','.42'))
