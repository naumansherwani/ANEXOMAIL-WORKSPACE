# demo V4: the way in (bridge, welcome sign, owners' cars, trucks), light that leaves through the top of the A, New Year. usage: build4.py <out>
import json,re,subprocess,sys,base64,io,os
from PIL import Image,ImageChops
def soft(p):
    # the shadow on the road ends softly, not at the edge of the picture
    m=Image.open(p).convert('RGBA'); w=max(2,int(m.width*.17)); g=Image.new('L',(m.width,1),255)
    for x in range(w): g.putpixel((x,0),int(255*x/w))
    r,gg,bb,al=m.split(); m=Image.merge('RGBA',(r,gg,bb,ImageChops.multiply(al,g.resize(m.size)))); o=io.BytesIO(); m.save(o,'WEBP',quality=82); return o.getvalue()
from PIL import Image
R='../rend/'
subprocess.run([sys.executable,'build3.py','v4.tmp'],check=True); s=open('v4.tmp').read()
def r(a,b,n=1):
    global s; assert a in s,a[:90]; s=s.replace(a,b,n)
def pic(f,w,q):
    im=Image.open(R+f).convert('RGB').resize((w,w*9//16),Image.LANCZOS); b=io.BytesIO(); im.save(b,'WEBP',quality=q,method=6); return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
def msk(f):
    b=io.BytesIO(); Image.open(R+f).resize((880,495),Image.BILINEAR).save(b,'WEBP',lossless=True,method=6); return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
r('const IMG={','const IMG='+json.dumps({f'M_{k}':pic(f'M_{k}.png',1760,84) for k in('morn','night')})[:-1]+',')
r('if(po){h=H*.70;w=h*16/9}','if(po){h=H*(k==="M"?.60:.70);w=h*16/9}')
r("c+=c*sky*step(.99,nt)*step(.42,L)*.5*sin(T*2.+cell*60.);","vec3 _l=vec3(.3,.6,.1);float _n=min(dot(texture2D(I,clamp(s+vec2(.005,0.),.001,.999)).rgb,_l),dot(texture2D(I,clamp(s-vec2(.005,0.),.001,.999)).rgb,_l));c+=c*sky*step(.99,nt)*step(.42,L)*step(.22,L-max(_n,0.))*step(_n,.34)*.5*sin(T*2.+cell*60.);")
r('H*.80-m.hor*h));return[x,y,w,h]};','H*.80-m.hor*h));if(k==="M"){const e=$("#top header").getBoundingClientRect().bottom;y=Math.max(y,Math.min(H*.12,Math.max(0,e)+14-.113*h))}return[x,y,w,h]};');r('const x=po?W*.5-m.ax*w:','let x=po?cl(W*.5-m.ax*w,W-w,0):')
r('MSK={','MSK='+json.dumps({'M':msk('M_night_m.png')})[:-1]+',')
SPR={}
for l in('morn','night'):
    meta=json.load(open(R+f'spn_{l}/t.json')); SPR[l]={k:[*[round(x,5) for x in v],'data:image/webp;base64,'+base64.b64encode(soft(R+f'spn_{l}/t_{k[0]}_{k[2:].zfill(2)}.webp')).decode()] for k,v in meta.items()}
r("let force=null",'const SPR='+json.dumps(SPR)+';\nlet force=null')
# the fourth camera
r("CAM={W:{","CAM={M:{p:[258.9,728.5,24],a:[122,1128,24],l:17,sy:.16,hor:.66,ax:.66,m:.66},W:{")
r(".5-dot(d,c.u)/z*c.l/36*16/9,",".5+(c.sy||0)-dot(d,c.u)/z*c.l/36*16/9,")
r("lit=s=>{const L=","lit=s=>{let L=")
r("return TX[s[1]+'_'+L]","if(s[1]==='M')L=/morn|noon/.test(L)?'morn':'night';return TX[s[1]+'_'+L]")
r("['#move-in','W','morn',0,.02,.7,'l']","['#move-in','M','morn',0,0,.35,'l']")
r("PG={about:","PG={migration:sec('migration',[[1,'M','morn',0,0,.35,'l'],[2,'M','night',0,.05,.35,'l']]),about:")
# the page Migration: the words of the city scene he liked and the four steps of the real landing page
i=s.index('id="move-in"'); k=s.index('>',i)+1; e=s.index('</section>',i); mv=s[k:e]
g4=re.search(r'<div class="[^"]*grid[^"]*".*',mv,re.S)
pg='<main class="pg" id="p-migration" hidden><section class="ax-container pt-20 pb-24 md:pt-24"><p class="ax-eyebrow">Migration</p><h1 class="mt-4 max-w-2xl text-4xl text-foreground md:text-6xl">We map it.<br>We carry it.<br>You switch.</h1><p class="mt-6 max-w-xl text-lg leading-relaxed text-muted-foreground">Both providers run side by side until you give the word.</p><p class="cs">Coming soon</p></section><section class="py-24">'+mv+'</section></main>'
k=s.index('<main class="pg" id="p-about"'); s=s[:k]+pg+s[k:]
s=s.replace("<b>DEMO V3</b>","<b>DEMO V4</b>").replace("'/plans':'pricing'}","'/plans':'pricing','/migration':'migration'}")
# Migration opens from the menu, its Coming soon stays
h0=s.index('<header'); h1=s.index('</header>'); hd=s[h0:h1]; m=re.search(r'<(span)([^>]*)>\s*Migration(<span[^>]*>[^<]*</span>)</span>',hd,re.S); print('nav',m.group(0)[:300])
cl=re.search(r'class="([^"]*)"',m.group(2)).group(1).replace('cursor-not-allowed','').replace('pointer-events-none','')
hd=hd.replace(m.group(0),f'<a href="/migration" class="mg {cl}">Migration{m.group(3)}</a>',1).replace('Pricing</a></div>','Pricing</a><a href="/migration">Migration</a></div>'); s=s[:h0]+hd+s[h1:]
r("'/ownership':'ownership','/plans':'pricing','/migration':'migration'}[a.getAttribute('href')]","'/ownership':'ownership','/plans':'pricing','/migration':'migration'}[a.getAttribute('href')]")
# light goes in at the foot of the A and leaves through its top
a=s.index("const r=(t-.62)/.38;return[GX+l.jx"); e=s.index('};',a); s=s[:a]+"if(t<.83){const q=sm((t-.62)/.21);return[GX+l.jx*(1-q)*.8,GY-34*(1-q*.55),mix(l.zg,268,q)]}const r=(t-.83)/.17,w=1-(1-r)*(1-r);return[GX+l.dx*.035*w,GY-14+l.jx*w,268+(70+l.dz*.045)*w-46*r*r]"+s[e:]
r("*(t>.8?cl((1-t)/.2):1)","*(t>.9?cl((1-t)/.1):1)")
r("lines(T,a,Z[0],1-G.t,ka);if(a!==b)lines(T,b,Z[1],G.t,kb)","road(T,a,Z[0],1-G.t,ka);if(a!==b)road(T,b,Z[1],G.t,kb);lines(T,a,Z[0],1-G.t,ka);if(a!==b)lines(T,b,Z[1],G.t,kb);ny(T,G.t<.5?a:b,Z[G.t<.5?0:1],Math.abs(1-2*G.t),G.t<.5?ka:kb)")
r("/* slow machines get",open('v4.js').read()+"\n/* slow machines get")
r("</style>\n<canvas id=\"gl\"","\n"+open('v4.css').read()+"</style>\n<canvas id=\"gl\"")
r('data-l="night" aria-pressed="false">Raat</button>','data-l="night" aria-pressed="false">Raat</button><span class="sp">Naya saal</span><button data-n="auto" aria-pressed="true">Khud (1 January)</button><button data-n="on" aria-pressed="false">Chalayein</button><button data-n="off" aria-pressed="false">Band</button><label>Roshni<select data-s="l"></select></label><label>Naya saal<select data-s="n"></select></label>')
r("const b=e.target.closest('button');if(!b)return;force=","const b=e.target.closest('button');if(!b)return;if(b.dataset.n){nyMode(b.dataset.n);return}force=")
r("document.querySelectorAll('#dm button').forEach(q=>q.setAttribute('aria-pressed',q===b))","document.querySelectorAll('#dm button[data-l]').forEach(q=>q.setAttribute('aria-pressed',q===b))")
s=s.replace("On our own servers in the UK and EU,","On our own servers in the EU,")
r('<div id="dm">','<div id="nyb" hidden><span role="status"></span><button type="button">Stop fireworks</button></div>\n<div id="dm">')
# four gates of light stand inside the door of the A; their names stand only in the cards (his 31 Dec 02:44 word)
i=s.index("c.beginPath();let ok=1,top=null;"); j=s.index("c.fillText(nm,top[0],top[1]-11)}}",i)+len("c.fillText(nm,top[0],top[1]-11)}}")
s=s[:i]+"""const u=3-i,hs=3+u*6,zt=64-u*11,hf=q=>40-.424*(q-3)-hs,pt=[[-hf(3),3],[-hf(zt),zt],[hf(zt),zt],[hf(3),3]].map(q=>toS(s,z,[GX+q[0]*.926,GY-6-q[0]*.378,q[1]]));if(pt.some(q=>!q))continue;const w1=Math.max(1.2,(pt[3][0]-pt[0][0])*.012);c.beginPath();pt.forEach((q,k)=>k?c.lineTo(q[0],q[1]):c.moveTo(q[0],q[1]));c.lineJoin='round';c.strokeStyle=`rgba(${fl>.1?'255,214,160':'206,228,255'},${a*(.6+.4*cl(fl))})`;c.lineWidth=w1+cl(fl)*w1*.7;c.shadowColor='rgba(150,200,255,.9)';c.shadowBlur=10;c.stroke();c.shadowBlur=0;const bd=(SB[nm]=SB[nm]||[...document.querySelectorAll('#seal *')].filter(e=>!e.children.length&&e.textContent.trim()===nm)[0]);if(bd)bd.style.boxShadow=fl>.1?`0 0 ${14*cl(fl)}px rgba(255,206,140,.75)`:''}}"""+s[j:]
s=s.replace("const RG=[['TLS 1.3'","const SB={},RG=[['TLS 1.3'",1)
# a tablet held upright gets the words under the picture, like a phone
for q in ('900','999'): s=s.replace(f'@media(max-width:{q}px){{',f'@media(max-width:{q}px),(max-aspect-ratio:95/100){{')
for q in ('901','1000'): s=s.replace(f'@media(min-width:{q}px){{',f'@media(min-width:{q}px) and (min-aspect-ratio:95/100){{')
open(sys.argv[1],'w').write(s); print(len(s)//1024,'KB')
