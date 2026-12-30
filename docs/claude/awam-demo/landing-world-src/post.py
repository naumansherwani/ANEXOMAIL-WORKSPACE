import OpenEXR,sys,json,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
a=json.loads(sys.argv[2]); p=OpenEXR.File(sys.argv[1]).parts
C=p[0].channels['ViewLayer.Combined'].pixels[...,:3].astype(np.float32); P=p[1].channels
g=lambda k:P[k].pixels
try: X,Y,Z=[P['ViewLayer.Position.'+c].pixels*10 for c in 'XYZ']
except Exception: q=P['ViewLayer.Position'].pixels*10; X,Y,Z=q[...,0],q[...,1],q[...,2]
O=np.round(p[2].channels['ViewLayer.Object Index.X'].pixels).astype(int); H,W=X.shape; cam=np.array(a['cam'])
sky=(np.abs(X)+np.abs(Y)+np.abs(Z))<1e-3; D=np.sqrt((X-cam[0])**2+(Y-cam[1])**2+(Z-cam[2])**2); D[sky]=1e9
l=a['l']; HZ={'morn':((1.0,.70,.48),9000,(.42,.56,.80)),'noon':((.66,.79,1.0),17000,(.55,.70,.95)),'eve':((.70,.42,.40),12000,(.30,.30,.52)),'night':((.050,.066,.125),14000,(.03,.045,.09))}[l]
# aerial perspective: thicker low down; the colour near the horizon comes from the sky itself
ab=np.percentile(C[sky],60,axis=0) if sky.any() else np.array([.3,.3,.3]); base=np.array(HZ[2])/np.max(HZ[2])*ab.max()*a.get('hb',.85); warm=np.array(HZ[0])/np.max(HZ[0])*ab.max()
hgt=np.exp(-np.clip(Z,0,None)/1500); f=1-np.exp(-np.clip(D-600,0,None)/HZ[1]*(.35+.95*hgt)); f[sky]=0
u=np.linspace(-1,1,W)[None,:]; sidew=np.clip(.5+.5*u*a.get('sunside',{'morn':1,'noon':.3,'eve':-1,'night':-.2}[l]),0,1); hc=base*(1-sidew[...,None]*.6)+warm*(sidew[...,None]*.6)
wat=(O==1); f=f*{'morn':.62,'noon':.5,'eve':.66,'night':.6}[l]; R=C*(1-f[...,None])+hc*f[...,None]
# the still water carries the hazy air above it as well
R=np.where(wat[...,None],C+hc*a.get('wh',.16)*np.clip((D-150)/900,.25,1)[...,None],R)
# mist lying on the lake
rng=np.random.default_rng(3)
def fb(sx,sy,seed): 
    r=np.random.default_rng(seed); o=0;am=1
    for k in range(5): 
        gsh=(int(sy*2**k)+4,int(sx*2**k)+4); n=zoom(r.random(gsh),((H+8)/ (gsh[0]-1),(W+8)/(gsh[1]-1)),order=3)[:H,:W]; o=o+am*n; am*=.5
    return (o-o.min())/(o.max()-o.min())
mist=a.get('mist',{'morn':.75,'noon':.18,'eve':.6,'night':.5}[l]); n=fb(4,14,5); 
lay=np.exp(-((np.clip(Z,0,None)-a.get('mz',55))/a.get('mt',60))**2)*np.clip((D-a.get('md',1500))/1800,0,1)*(D<1e8)*np.clip(n*1.9-.55,0,1)*mist
mc=(hc*.55+R.mean()*.2+hc.mean()*.25)*a.get('mb',1.1); R=R*(1-lay[...,None])+mc*lay[...,None]
if l=='night' and sky.any():
    r=np.random.default_rng(9); st=np.zeros((H,W)); k=int(W*H/900); yy=r.integers(0,H,k); xx=r.integers(0,W,k); st[yy,xx]=r.random(k)**5*1.1; st=gaussian_filter(st,.45*W/1600+.12)*3; dark=np.clip(1-C.mean(-1)/.05,0,1); R+=(st*sky*dark)[...,None]*np.array([.85,.93,1])*.55
ex=a.get('ev',None); v=np.percentile(R.mean(-1),a.get('pct',60)); K=(a.get('key',{'morn':.24,'noon':.33,'eve':.19,'night':.05}[l])/v) if ex is None else ex; R=R*K; print('K',K,'v',v)
br=np.clip(R-1.0,0,14); s=W/1600; bl=sum(np.stack([gaussian_filter(br[...,c],q*s) for c in range(3)],-1)*w for q,w in((3,.22),(12,.16),(45,.13),(140,.08))); R=R+bl
# filmic curve per channel with a little cross talk (keeps bright lights warm, not flat)
R=R@np.array([[.90,.06,.04],[.05,.90,.05],[.04,.07,.89]]).T; t=lambda x:(x*(2.51*x+.03))/(x*(2.43*x+.59)+.14); R=t(np.clip(R*.72,0,None))
R=np.clip(R,0,1)**(1/2.2); m=R.mean(-1,keepdims=True); R=m+(R-m)*a.get('sat',1.12)
yy,xx=np.mgrid[0:H,0:W]; vg=1-.20*np.clip(np.hypot((xx/W-.5)*1.25,(yy/H-.5)*1.1)*1.35-.25,0,1)**1.5; R=R*vg[...,None]+rng.normal(0,.003,(H,W,1)); R=np.clip(R,0,1)
Image.fromarray((R*255).astype(np.uint8)).save(a['png'])
if a.get('mask'):
    inv=np.where(sky,0,np.clip(1/np.maximum(D,60)*220,0,1)**.55); wat=(O==1); win=((O==2)|(O==3)|(O==4)|(O==5))
    Image.fromarray(np.stack([(gaussian_filter(inv,1.2*s)*255),wat*255.,np.maximum(sky*255.,win*120.)],-1).astype(np.uint8)).save(a['mask'])
