import json,re,subprocess,sys,shutil
o=json.load(open('cap3.json')); shutil.copy('cap.json','cap.v2.json')
json.dump({k:v for k,v in o.items() if k!='pages'},open('cap.json','w')); subprocess.run([sys.executable,'build.py','v3.tmp'],check=True); shutil.move('cap.v2.json','cap.json')
s=open('v3.tmp').read()
def r(a,b,n=1):
    global s; assert s.count(a)>=1,a[:80]; s=s.replace(a,b,n)
# the menu: About, Workspace, Security, Ownership, Pricing
i=s.index('<div class="mx-auto hidden'); A=re.findall(r'<a class="[^"]*" href="/(?:app|about|security|ownership|plans)">[^<]*</a>',s[i:i+9000])[:5]; assert [re.search(r'href="/(\w+)"',a).group(1) for a in A]==['app','about','security','ownership','plans'],A
j=s.index(A[0],i); e=s.index(A[4],i)+len(A[4]); d={re.search(r'href="/(\w+)"',a).group(1):a for a in A}; s=s[:j]+''.join(d[k] for k in('about','app','security','ownership','plans'))+s[e:]
m='<div class="mnu" hidden>'+''.join(f'<a href="/{k}">{t}</a>' for k,t in(('about','About'),('app','Workspace'),('security','Security'),('ownership','Ownership'),('plans','Pricing')))+'</div>'
k=s.index('</nav></header>'); s=s[:k]+m+s[k:]
P=o['pages']; inner=lambda h:re.sub(r'^<main[^>]*>|</main>$','',h.strip())
W='''<section class="ax-container pt-20 pb-24 md:pt-24"><p class="ax-eyebrow">Workspace</p><h1 class="mt-4 max-w-2xl text-4xl text-foreground md:text-5xl">Enter The Global Grid</h1><p class="mt-5 max-w-xl text-base leading-relaxed text-muted-foreground">Your enterprise. Your network. Access Your Global Workspace.</p><div class="gate"><small>Email</small><span class="f">username <b>@anexomail.com</b></span><button type="button" class="k">Continue with a passkey</button><button type="button">Email me a sign-in link</button><button type="button">Lost your passkey? Use a recovery code</button><output role="status"></output><small>Sessions are device-bound and revocable from your account at any time.</small></div></section>'''
pages=''.join(f'<main class="pg" id="p-{k}" hidden>{h}</main>' for k,h in(('about',inner(P['about'])),('workspace',W),('security',inner(P['security'])),('ownership',inner(P['ownership']))))
k=s.index('</main>')+7; s=s[:k]+pages+s[k:]
r('</style>\n<canvas id="gl"','\n'+open('pages.css').read()+'</style>\n<canvas id="gl"'); r('<b>DEMO V2</b>','<b>DEMO V3</b>')
# one list of stops for each page
r('const ST=[[','let ST=[['); r('let force=null;','''const HOME=ST,sec=(p,a)=>a.map(([n,...x])=>[`#p-${p}>section:nth-of-type(${n})`,...x]),PG={about:sec('about',[[1,'W','morn',0,0,1,'l'],[3,'W','morn',.04,.05,.8,'l'],[5,'W','noon',0,.05,.7,'l'],[7,'W','eve',0,.08,.7,'l'],[8,'W','night',0,.06,.8,'l']]),workspace:sec('workspace',[[1,'W','night',0,.05,1,'l']]),security:sec('security',[[1,'C','eve',0,0,1,'l','g'],[3,'C','night',0,.04,.7,'l','g']]),ownership:sec('ownership',[[1,'W','eve',0,.04,.8,'l'],[3,'W','night',0,.06,.7,'l']])};let force=null,page='';''')
r("s[2]==='own'?(force||own()):s[2]","s[2]==='own'?(force||own()):force&&page?force:s[2]")
s=s.replace("s[0]==='#seal'","(s[0]==='#seal'||s[7]==='g')")
r("document.addEventListener('click',e=>{const a=e.target.closest('#top a[href^=\"/\"]');","document.addEventListener('click',e=>{const a=e.target.closest('#top a[href^=\"/\"]'),ham=e.target.closest('#top header button');if(ham){const m=$('.mnu');m.hidden=!m.hidden;ham.setAttribute('aria-expanded',!m.hidden);return}")
k=s.index("if(a){e.preventDefault();"); e=s.index('}});',k); s=s[:k]+'''if(a){e.preventDefault();$('.mnu').hidden=true;const to={'/':'home','/about':'about','/app':'workspace','/auth':'workspace','/security':'security','/ownership':'ownership','/plans':'pricing'}[a.getAttribute('href').split(/[?#]/)[0]];if(!to)return;if(location.hash.slice(1)===to)go();else location.hash=to}});
function go(){const h=location.hash.slice(1);page=PG[h]?h:'';ST=page?PG[page]:HOME;document.querySelectorAll('main').forEach(m=>m.hidden=page?m.id!=='p-'+page:m.classList.contains('pg'));document.querySelectorAll('#top header a').forEach(a=>{const t={'/about':'about','/app':'workspace','/security':'security','/ownership':'ownership','/plans':'pricing'}[a.getAttribute('href')];if(!t)return;t===h?a.setAttribute('aria-current','page'):a.removeAttribute('aria-current')});alT=0;if(h==='pricing')$('#plans').scrollIntoView({behavior:'instant'});else scrollTo({top:0,behavior:'instant'});if(RM)draw(0)}
history.scrollRestoration='manual';addEventListener('hashchange',go);go();addEventListener('load',go);document.querySelectorAll('.gate button').forEach(b=>b.onclick=()=>b.closest('.gate').querySelector('output').textContent='Demo page. Sign in only on anexomail.com.');'''+s[e+4:]
open(sys.argv[1],'w').write(s); print(len(s)//1024,'KB')
