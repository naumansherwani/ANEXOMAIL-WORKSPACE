import json,re,base64,io,sys
from PIL import Image
R='../rend/'; o=json.load(open('cap.json')); h=o['html']
A='/home/claude/anexomail-workspace/docs/claude/awam-demo/'; pl=re.search(r'^const PL=.*$',open(A+'AWAM-LANDING-ALPINE-SCENE-DEMO-V1-30DEC.html').read(),re.M).group(0)
h=re.sub(r' style="(?:opacity: 1; ?)?(?:transform: none;|clip-path: [^"]*?opacity: 1;|opacity: 1; transform: none;)?"','',h); h=re.sub(r' style="[^"]*(?:clip-path|opacity: 1)[^"]*"','',h)
i=h.index('<section'); h=h[:i]+h[i:].replace('<section class="ax-grain ax-vignette','<section id="hero" class="ax-grain ax-vignette',1).replace('<section class="relative py-16','<section id="pos" class="relative py-16',1)
k=h.index('id="plans"'); h=h[:k]+h[k:].replace('<section class="relative py-16','<section id="check" class="relative py-16',1).replace('<section class="ax-grain','<section id="end" class="ax-grain',1)
# the sample inbox of the hero leaves the first screen: the tower stands there
j=h.index('</ul>',h.index('id="hero"')); e=h.index('</section>',j); blk=h[j:e]; print('hero tail',re.sub(r'<svg.*?</svg>','',blk)[:160])
h=h[:j]+'</ul></div></div>'+h[e:]
p=h.index('</section>',h.index('id="pos"')); q=h.rindex('</div>',0,p); h=h[:q]+'<div class="clk" id="clk" role="timer"></div>'+h[q:]
p=h.index('</section>',h.index('id="check"')); q=h.rindex('</div>',0,p); h=h[:q]+'''<div class="vf" id="vb"><div><h3>Do not take our word for it.</h3><p>This line was signed a moment ago. Change any letter and your own browser will refuse it.</p></div><div><label for="vt">Signed line</label><input id="vt" value="Pay Halden Freight 100 pounds" autocomplete="off" spellcheck="false"><div class="res"><i></i><span id="vr" role="status">Checking</span></div><div class="fp" id="vf"></div><button type="button" id="vx">Change one letter</button></div></div>'''+h[q:]
def b64(f,w,q,**k):
    im=Image.open(R+f).convert('RGB'); im=im.resize((w,w*9//16),Image.LANCZOS) if im.width!=w else im; b=io.BytesIO(); im.save(b,'WEBP',quality=q,method=6,**k); return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
import os
IMG={n:b64(n+'.png',1760,int(sys.argv[2]) if len(sys.argv)>2 else 84) for n in ['W_night','W_morn','W_eve','W_noon','C_eve','C_night' ] if os.path.exists(R+n+'.png')}
def png(f):
    im=Image.open(R+f).resize((880,495),Image.BILINEAR); b=io.BytesIO(); im.save(b,'WEBP',lossless=True,method=6); return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
MSK={k:png(f) for k,f in (('W','W_night_m.png'),('C','C_eve_m.png')) if os.path.exists(R+f)}
print({k:len(v)//1024 for k,v in {**IMG,**{'m'+a:b for a,b in MSK.items()}}.items()})
J=lambda x:json.dumps(x).replace('</','<\\/')
out='<title>Anexomail landing world</title>\n<meta name="claude:viewport-fit-sides" content="cover">\n<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&family=Space+Grotesk:wght@600&display=swap">\n<style>\n'+o['css']+'\n'+open('extra.css').read()+'</style>\n<canvas id="gl" role="img" aria-label="A glass tower in the shape of the Anexomail A stands by a mountain lake. Lines of light travel through it."></canvas><canvas id="fx" aria-hidden="true"></canvas>\n'+h+'''
<div id="dm"><b>DEMO V2</b><span>Pehle safhe ki roshni</span><button data-l="" aria-pressed="true">Dekhne wale ka waqt</button><button data-l="morn" aria-pressed="false">Subah</button><button data-l="noon" aria-pressed="false">Dopahar</button><button data-l="eve" aria-pressed="false">Shaam</button><button data-l="night" aria-pressed="false">Raat</button></div>
<script>document.documentElement.classList.add('dark');
'''+pl+'\nconst IMG='+J(IMG)+',MSK='+J(MSK)+',PM='+J(o['m'])+',PY='+J(o['y'])+',TOG='+J(o['tog'])+';\n'+open('world.js').read()+'</script>\n'
open(sys.argv[1],'w').write(out); print(len(out)//1024,'KB','%d'%out.count('flag'))
