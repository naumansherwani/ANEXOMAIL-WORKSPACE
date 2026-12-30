import OpenEXR,sys,json,glob,numpy as np,io
from PIL import Image
o,K,mw=sys.argv[1],float(sys.argv[2]),int(sys.argv[3]); meta=json.load(open(o+'.json')); out={}
for f in sorted(glob.glob(o+'_*.exr')):
    c=OpenEXR.File(f).channels(); q=(c['RGBA'].pixels if 'RGBA' in c else np.stack([c[k].pixels for k in 'RGBA'],-1)).astype(np.float32); A=np.clip(q[...,3:],0,1); R=q[...,:3]/np.maximum(A,1e-4)*K; R=R+np.clip(R-1,0,8)*.1
    R=R@np.array([[.90,.06,.04],[.05,.90,.05],[.04,.07,.89]]).T; t=lambda x:(x*(2.51*x+.03))/(x*(2.43*x+.59)+.14); R=np.clip(t(np.clip(R*.72,0,None)),0,1)**(1/2.2)
    im=Image.fromarray((np.concatenate([R,A],-1)*255).astype(np.uint8),'RGBA'); im.thumbnail((mw,mw)); im.save(f[:-3]+'webp',quality=82,method=6); im.save(f[:-3]+'png')
