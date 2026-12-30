import numpy as np, numba as nb, time
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
N=1536; EXT=18000.0  # metres, x -9000..9000, y 0(camera side) .. 18000
rng=np.random.default_rng(12)
def noise(n,f,seed):
    r=np.random.default_rng(seed); g=r.random((f+3,f+3))*2*np.pi; gx,gy=np.cos(g),np.sin(g)
    t=np.linspace(0,f,n,endpoint=False); X,Y=np.meshgrid(t,t); xi,yi=X.astype(int),Y.astype(int); u,v=X-xi,Y-yi
    s=lambda a:a*a*a*(a*(a*6-15)+10); d=lambda i,j:gx[yi+j,xi+i]*(u-i)+gy[yi+j,xi+i]*(v-j)
    a=d(0,0)+s(u)*(d(1,0)-d(0,0)); b=d(0,1)+s(u)*(d(1,1)-d(0,1)); return (a+s(v)*(b-a))*1.42
def rn(n,f,seed,ang):
    m=int(f)*2+6; r=np.random.default_rng(seed); g=r.random((m,m))*2*np.pi; gx,gy=np.cos(g),np.sin(g)
    t=(np.linspace(0,1,n,endpoint=False)-.5)*f; A,B=np.meshgrid(t,t); X=A*np.cos(ang)-B*np.sin(ang)+m/2; Y=A*np.sin(ang)+B*np.cos(ang)+m/2
    xi,yi=X.astype(int),Y.astype(int); u,v=X-xi,Y-yi; s=lambda a:a*a*a*(a*(a*6-15)+10); d=lambda i,j:gx[yi+j,xi+i]*(u-i)+gy[yi+j,xi+i]*(v-j)
    a=d(0,0)+s(u)*(d(1,0)-d(0,0)); b=d(0,1)+s(u)*(d(1,1)-d(0,1)); return (a+s(v)*(b-a))*1.42
def ridged(n,f,oct,seed):
    h=np.zeros((n,n)); a=1; w=np.ones((n,n))
    for o in range(oct):
        k=(1-np.abs(rn(n,f*2.03**o,seed+o,.7+o*1.13)))**2.2; h+=a*k*w; w=np.clip(k*1.6,0,1); a*=.5
    return h
def fbm(n,f,oct,seed): 
    h=0;a=1
    for o in range(oct): h=h+a*noise(n,f*2**o,seed+o); a*=.5
    return h
x=np.linspace(-9000,9000,N); y=np.linspace(0,18000,N); X,Y=np.meshgrid(x,y)
wx=fbm(N,4,3,90)*900; 
R=ridged(N,5,7,31); R=(R-R.min())/(R.max()-R.min())
sm=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
# valley with a lake: far shore about y=5200, side walls left and right
Xw=X+wx*.6; 
lakeedge=5000+900*np.sin(X/2600+.6)+fbm(N,6,4,50)*500
back=sm(0,1,(Y-lakeedge)/4600)
left=sm(0,1,(-Xw-1500-Y*.06)/3600); right=sm(0,1,(Xw-2300-Y*.10)/3900)
env=np.clip(1-(1-back)*(1-left*.92)*(1-right*.9),0,1)
H=env**1.25*(500+R*2500)+env*fbm(N,9,6,7)*170
# a great peak a little right of the middle and a second one left
def peak(px,py,h,r): 
    d=np.hypot((X-px)*1.0,(Y-py)*.85)/r; return h*np.clip(1-d,0,1)**1.25
H+=peak(1500,11200,1500,3300)*(.55+R*.8)+peak(-3300,10200,900,2500)*(.5+R*.8)+peak(5200,9000,700,2400)*(.5+R*.8)
H+=-60+ (1-env)*0
H=gaussian_filter(H,1.0)
@nb.njit(fastmath=True)
def erode(h,nd,seed,cell):
    np.random.seed(seed); n=h.shape[0]
    for k in range(nd):
        px=np.random.random()*(n-3)+1; py=np.random.random()*(n-3)+1; dx=dy=0.;sp=1.;wa=1.;se=0.
        for it in range(70):
            i=int(px);j=int(py);u=px-i;v=py-j
            a,b,c,d=h[j,i],h[j,i+1],h[j+1,i],h[j+1,i+1]
            gx=(b-a)*(1-v)+(d-c)*v; gy=(c-a)*(1-u)+(d-b)*u; z=a*(1-u)*(1-v)+b*u*(1-v)+c*(1-u)*v+d*u*v
            if z<-25: break
            dx=dx*.08-gx*.92; dy=dy*.08-gy*.92; l=(dx*dx+dy*dy)**.5
            if l<1e-6: break
            dx/=l;dy/=l;px+=dx;py+=dy
            if px<1 or py<1 or px>n-3 or py>n-3: break
            i2=int(px);j2=int(py);u2=px-i2;v2=py-j2
            z2=h[j2,i2]*(1-u2)*(1-v2)+h[j2,i2+1]*u2*(1-v2)+h[j2+1,i2]*(1-u2)*v2+h[j2+1,i2+1]*u2*v2
            dz=z2-z; cap=max(-dz,.05*cell*.1)*sp*wa*.9
            if se>cap or dz>0:
                dep=min(dz,se) if dz>0 else (se-cap)*.25
                se-=dep; h[j,i]+=dep*(1-u)*(1-v);h[j,i+1]+=dep*u*(1-v);h[j+1,i]+=dep*(1-u)*v;h[j+1,i+1]+=dep*u*v
            else:
                er=min((cap-se)*.28,-dz)
                for jj in range(-1,3):
                    for ii in range(-1,3):
                        q=max(0.,1.9-((ii-u)**2+(jj-v)**2)**.5)
                        if 0<=j+jj<n and 0<=i+ii<n: h[j+jj,i+ii]-=er*q*.105
                se+=er
            sp=min((sp*sp+max(0.,-dz)*.12)**.5,6.); wa*=.985
    return h
@nb.njit
def thermal(h,it,t):
    n=h.shape[0]
    for _ in range(it):
        for j in range(1,n-1):
            for i in range(1,n-1):
                for dj,di in ((0,1),(1,0),(0,-1),(-1,0)):
                    d=h[j,i]-h[j+dj,i+di]
                    if d>t: m=(d-t)*.22; h[j,i]-=m; h[j+dj,i+di]+=m
    return h
t=time.time(); cell=EXT/N
H=erode(H.astype(np.float64),1900000,3,cell); H=thermal(H,6,cell*1.75); H=erode(H,150000,5,cell); print('erode',time.time()-t,H.min(),H.max())
# peninsula for the campus
px,py=9e5,0
pen=sm(1,.55,np.hypot((X-px)/900,(Y-py)/420)*(1+.18*fbm(N,20,3,61)))
H=np.maximum(H,-60+pen*66)
np.save('H.npy',H.astype(np.float32))
gy,gx=np.gradient(H,cell); L=np.clip((-gx*.6+gy*.3+.75)/np.sqrt(1+gx**2+gy**2),0,1); sn=np.clip((H-900)/300,0,1)*np.clip(1.6-np.hypot(gx,gy),0,1)
im=np.where(H<0,.2,L*(.35+.6*sn)); Image.fromarray((np.clip(im,0,1)[::-1]*255).astype(np.uint8)).save('t.png')
