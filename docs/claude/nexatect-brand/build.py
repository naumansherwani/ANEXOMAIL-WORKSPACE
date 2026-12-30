import json
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
f=instantiateVariableFont(TTFont('/usr/share/fonts/truetype/google-fonts/ofl/montserrat/Montserrat[wght].ttf'),{'wght':700})
gs=f.getGlyphSet();cm=f.getBestCmap()
B=lambda c:(lambda p:(gs[cm[ord(c)]].draw(p),p.bounds)[1])(BoundsPen(gs))
cap=B('E')[3];k=300/cap
# left edge of each letter measured on the photo (1656 px crop, 1.5 units per pixel, start 38)
L=[38,272,445,641,855,1057,1236,1438]
W=[]
for c,x in zip('NEXATECT',L):
    b=B(c);tx=(x-38)*1.5-b[0]*k
    p=SVGPathPen(gs,ntos=lambda v:('%.1f'%v).rstrip('0').rstrip('.'));gs[cm[ord(c)]].draw(TransformPen(p,(k,0,0,-k,tx-506,1555)));W.append(p.getCommands())
P={'blue':'M0 0H243L706 895L1160 0H1350L808 1070H610L171 225V1070H0Z','leg':'M1071 550L1348 1070H1160L980 732Z',
'goldL':'M610 0L701 184L545 488L450 308Z','goldR':'M610 0H793L953 308L858 488L701 184Z','goldS':'M318 605L412 786L267 1070L173 886Z'}
def svg(b,l,g1,g2,g3,w,word=True,vb=None):
    vb=vb or('-560 -60 2470 1680' if word else '-60 -60 1470 1190')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}" role="img" aria-label="Nexatect">'+''.join(f'<path fill="{c}" d="{P[n]}"/>' for n,c in(('leg',l),('blue',b),('goldL',g1),('goldR',g2),('goldS',g3)))+(f'<path fill="{w}" d="{"".join(W)}"/>' if word else '')+'</svg>'
V={'full':svg('#1F3E6E','#17315A','#B89B70','#D9C39A','#BFA277','#B2966B'),
'dark':svg('#3C63A0','#2B4A7C','#C2A678','#E8D6B2','#CDB286','#D2B88C'),
'mono':svg(*['#15181D']*6),'white':svg(*['#FFFFFF']*6),
'icon':svg('#1F3E6E','#17315A','#B89B70','#D9C39A','#BFA277','',False)}
for n,s in V.items(): open(f'nexatect-{n}.svg','w').write(s)
h=open('page.src.html').read().replace('/*P*/',json.dumps(P)).replace('/*W*/',json.dumps(W)).replace('/*V*/',json.dumps(V).replace('</','<\\/')).replace('<!--FALL-->',V['dark'])
open('nexatect-logo.html','w').write(h);print(len(h))
