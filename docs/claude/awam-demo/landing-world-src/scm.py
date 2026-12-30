import bpy,sys,json,math,time,numpy as np
from mathutils import Vector
a=json.loads(sys.argv[-1]); S=.1
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; rng=np.random.default_rng(4)
def ob(name,me,mat=None):
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    if mat: me.materials.append(mat)
    return o
def grid(name,xs,ys,Z,mat):
    ny,nx=Z.shape; X,Y=np.meshgrid(xs,ys); v=np.stack([X*S,Y*S,Z*S],-1).reshape(-1,3).astype(np.float32)
    i=np.arange(ny*nx).reshape(ny,nx); q=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1)
    me=bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set('co',v.ravel()); me.loops.add(len(q)); me.loops.foreach_set('vertex_index',q.astype(np.int32))
    n=len(q)//4; me.polygons.add(n); me.polygons.foreach_set('loop_start',np.arange(0,n*4,4,dtype=np.int32)); me.update(); me.polygons.foreach_set('use_smooth',np.ones(n,dtype=bool)); return ob(name,me,mat)
class M:
    def __init__(s,name): s.m=bpy.data.materials.new(name); s.m.use_nodes=True; s.t=s.m.node_tree; s.t.nodes.clear(); s.out=s.t.nodes.new('ShaderNodeOutputMaterial')
    def n(s,k,**kw):
        x=s.t.nodes.new('ShaderNode'+k)
        for p,v in kw.items():
            if p in('operation','data_type','blend_type','noise_dimensions','clamp','interpolation_type','noise_type'): setattr(x,p,v)
        return x
    def l(s,a,b): s.t.links.new(a,b)
    def math(s,op,a,b=0.,c=None):
        x=s.n('Math',operation=op)
        for i,v in enumerate([a,b]+([c] if c is not None else [])):
            if isinstance(v,(int,float)): x.inputs[i].default_value=v
            else: s.l(v,x.inputs[i])
        return x.outputs[0]
    def ss(s,v,a,b,c=0.,d=1.):
        x=s.n('MapRange',interpolation_type='SMOOTHSTEP'); 
        for i,q in enumerate([v,a,b,c,d]):
            if isinstance(q,(int,float)): x.inputs[i].default_value=q
            else: s.l(q,x.inputs[i])
        return x.outputs[0]
    def noise(s,co,sc,det=6,ro=.55,dist=0.):
        x=s.n('TexNoise'); s.l(co,x.inputs['Vector']); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=det; x.inputs['Roughness'].default_value=ro; x.inputs['Distortion'].default_value=dist; return x.outputs[0]
    def mix(s,f,a,b):
        x=s.n('MixRGB'); 
        for i,q in enumerate([f,a,b]):
            if isinstance(q,(int,float)): x.inputs[i].default_value=q
            elif isinstance(q,tuple): x.inputs[i].default_value=q+(1,)
            else: s.l(q,x.inputs[i])
        return x.outputs[0]
def pbr(name,col,ro=.6,em=None,es=0,met=0):
    m=M(name); b=m.n('BsdfPrincipled'); b.inputs['Base Color'].default_value=col+(1,); b.inputs['Roughness'].default_value=ro; b.inputs['Metallic'].default_value=met
    if em: b.inputs['Emission Color'].default_value=em+(1,); b.inputs['Emission Strength'].default_value=es
    m.l(b.outputs[0],m.out.inputs[0]); return m.m
# ---------- light presets
LT={'morn':dict(el=9,rot=112,win=.35,lamp=.4,ex=1),'noon':dict(el=36,rot=128,win=0.02,lamp=0,ex=1),'eve':dict(el=2.6,rot=-112,win=1,lamp=1,ex=1),'night':dict(el=-14,rot=-40,win=1,lamp=1,ex=1)}[a['l']]
if 'el' in a: LT['el']=a['el']
if 'rot' in a: LT['rot']=a['rot']
WE=a.get('we',{'morn':14,'noon':10,'eve':7,'night':2.6}[a['l']])
# ---------- terrain
H=np.load('H.npy'); N=H.shape[0]
m=M('terrain'); g=m.n('NewGeometry'); P=g.outputs['Position']; sp=m.n('SeparateXYZ'); m.l(P,sp.inputs[0]); z=m.math('MULTIPLY',sp.outputs[2],1/S)
nn=m.n('SeparateXYZ'); m.l(g.outputs['Normal'],nn.inputs[0]); nz=nn.outputs[2]
n1=m.noise(P,.02,8,.6); n2=m.noise(P,.22,8,.62); n3=m.noise(P,1.6,4,.6)
hz=m.math('ADD',z,m.math('MULTIPLY',m.math('SUBTRACT',n1,.5),900))
snow=m.math('MULTIPLY',m.ss(hz,a.get('snow',1000),a.get('snow',1000)+650),m.ss(m.math('ADD',nz,m.math('MULTIPLY',m.math('SUBTRACT',n2,.5),.55)),.50,.66))
st=m.n('Mapping'); m.l(P,st.inputs[0]); st.inputs['Scale'].default_value=(.25,.25,3.2); n4=m.noise(st.outputs[0],.12,7,.65,.6)
rock=m.mix(m.ss(n4,.35,.68),(.050,.050,.056),(.20,.185,.175)); rock=m.mix(m.ss(n2,.3,.75),rock,(.105,.10,.10))
forest=m.mix(m.ss(n3,.3,.7),(.006,.013,.010),(.020,.036,.022)); mead=m.mix(n2,(.055,.075,.028),(.10,.105,.045))
low=m.mix(m.ss(m.math('ADD',n2,m.math('MULTIPLY',n1,.6)),.62,.78),forest,mead)
tl=m.math('MULTIPLY',m.ss(hz,1500,1050),m.ss(nz,.50,.72)); col=m.mix(tl,rock,low); col=m.mix(snow,col,(.86,.89,.94))
b=m.n('BsdfPrincipled'); m.l(col,b.inputs['Base Color']); m.l(m.mix(snow,(.92,)*3,(.55,)*3),b.inputs['Roughness'])
bu=m.n('Bump'); bu.inputs['Distance'].default_value=3.2; bu.inputs['Strength'].default_value=.9; hh=m.math('ADD',n2,m.math('MULTIPLY',n3,.22)); m.l(m.math('MULTIPLY',hh,m.ss(snow,0,1,1,.22)),bu.inputs['Height']); m.l(bu.outputs[0],b.inputs['Normal'])
m.l(b.outputs[0],m.out.inputs[0])
xs=np.linspace(-9000,9000,N); ys=np.linspace(-200,17800,N); grid('terrain',xs,ys,H,m.m)
def hat(x,y): i=np.clip(((np.asarray(x)+9000)/18000*(N-1)).astype(int),0,N-1); j=np.clip(((np.asarray(y)+200)/18000*(N-1)).astype(int),0,N-1); return H[j,i]
# ---------- water
m=M('water'); P=m.n('NewGeometry').outputs['Position']; b=m.n('BsdfPrincipled'); b.inputs['Base Color'].default_value=(.004,.014,.020,1); b.inputs['Roughness'].default_value=.035; b.inputs['IOR'].default_value=1.333
mp=m.n('Mapping'); m.l(P,mp.inputs[0]); mp.inputs['Scale'].default_value=(1,.45,1); h=m.math('ADD',m.noise(mp.outputs[0],.9,5,.6),m.math('MULTIPLY',m.noise(mp.outputs[0],.06,3,.5),1.4))
bu=m.n('Bump'); bu.inputs['Distance'].default_value=.05; bu.inputs['Strength'].default_value=a.get('wave',.5); m.l(h,bu.inputs['Height']); m.l(bu.outputs[0],b.inputs['Normal']); m.l(b.outputs[0],m.out.inputs[0])
grid('water',np.array([-9000,9000]),np.array([-3000,14000]),np.zeros((2,2)),m.m)
# ---------- campus ground
CX,CY=190.,1120.
t=np.linspace(-1,1,260); gx=CX+t*470; gy=CY+t*250; X,Y=np.meshgrid(gx,gy); U=(X-CX)/400; V=(Y-CY)/165; ang=np.arctan2(V,U); r=np.hypot(U,V)*(1+.10*np.sin(ang*3+1)+.05*np.sin(ang*7))
Z=np.where(r<1,5.5*(1-np.clip((r-.80)/.2,0,1)**2)+.0,-30*(r-1)); Z=np.minimum(Z,5.5)
m=M('ground'); P=m.n('NewGeometry').outputs['Position']; b=m.n('BsdfPrincipled'); n=m.noise(P,.6,6); s2=m.n('SeparateXYZ'); m.l(P,s2.inputs[0])
c=m.mix(m.ss(n,.35,.65),(.018,.030,.014),(.045,.060,.026)); c=m.mix(m.ss(s2.outputs[2],.42,.2),c,(.13,.125,.12)); m.l(c,b.inputs['Base Color']); b.inputs['Roughness'].default_value=.9; m.l(b.outputs[0],m.out.inputs[0]); grid('ground',gx,gy,Z,m.m)
# ---------- buildings
conc=pbr('conc',(.62,.62,.62),.5); steel=pbr('steel',(.10,.11,.13),.35,met=.7); wood=pbr('wood',(.24,.12,.06),.55); pave=pbr('pave',(.30,.29,.28),.8)
m=M('glass'); f=m.n('Fresnel'); f.inputs[0].default_value=2.1; gl=m.n('BsdfGlossy'); gl.inputs['Roughness'].default_value=.012; gl.inputs['Color'].default_value=(.92,.96,1,1); tr=m.n('BsdfTransparent'); tr.inputs[0].default_value=(.80,.86,.88,1); mx=m.n('MixShader'); m.l(f.outputs[0],mx.inputs[0]); m.l(tr.outputs[0],mx.inputs[1]); m.l(gl.outputs[0],mx.inputs[2]); m.l(mx.outputs[0],m.out.inputs[0]); glass=m.m
FH,BAY=4.0,4.0
def inner(lit,cool=0):
    m=M('inner'); uv=m.n('UVMap').outputs[0]; s3=m.n('SeparateXYZ'); m.l(uv,s3.inputs[0]); fx=m.math('FLOOR',s3.outputs[0]); fy=m.math('FLOOR',s3.outputs[1]); px=m.math('FRACT',s3.outputs[0]); py=m.math('FRACT',s3.outputs[1])
    oi=m.n('ObjectInfo').outputs['Random']; cb=m.n('CombineXYZ'); m.l(m.math('FLOOR',m.math('DIVIDE',fx,2)),cb.inputs[0]); m.l(fy,cb.inputs[1]); m.l(m.math('MULTIPLY',oi,97),cb.inputs[2]); w=m.n('TexWhiteNoise'); m.l(cb.outputs[0],w.inputs[0]); r1=w.outputs[0]
    cb2=m.n('CombineXYZ'); m.l(fx,cb2.inputs[0]); m.l(m.math('ADD',fy,.5),cb2.inputs[1]); m.l(m.math('MULTIPLY',oi,31),cb2.inputs[2]); w2=m.n('TexWhiteNoise'); m.l(cb2.outputs[0],w2.inputs[0]); r2=w2.outputs[0]
    cn3=m.n('CombineXYZ'); m.l(m.math('MULTIPLY',fx,.09),cn3.inputs[0]); m.l(m.math('MULTIPLY',fy,.16),cn3.inputs[1]); m.l(m.math('MULTIPLY',oi,41),cn3.inputs[2]); big=m.noise(cn3.outputs[0],1.0,3,.6)
    z0=m.ss(m.math('ADD',big,m.math('MULTIPLY',m.math('SUBTRACT',r1,.5),.30)),.62-lit*.32,.80-lit*.32,.05,1.); lv=m.math('MULTIPLY',z0,m.math('ADD',.62,m.math('MULTIPLY',r2,.5)))
    gr=m.ss(py,.0,.95,.45,1.2); fu=m.ss(py,m.math('MULTIPLY',r2,.22),m.math('ADD',m.math('MULTIPLY',r2,.22),.05),.4,1); lv=m.math('MULTIPLY',m.math('MULTIPLY',lv,gr),fu)
    c=m.mix(r2,(1,.80,.62),(.86,.92,1)) if cool else m.mix(r2,(1,.58,.28),(1,.74,.46)); em=m.n('Emission'); m.l(c,em.inputs[0]); m.l(m.math('MULTIPLY',lv,a.get('wins',{'morn':1.6,'noon':1.2,'eve':1.9,'night':.62}[a['l']])*LT['win']*(1.25 if cool else .8)),em.inputs[1])
    df=m.n('BsdfDiffuse'); m.l(m.mix(r2,(.016,.018,.022),(.05,.05,.052)),df.inputs[0]); ad=m.n('AddShader'); m.l(em.outputs[0],ad.inputs[0]); m.l(df.outputs[0],ad.inputs[1]); m.l(ad.outputs[0],m.out.inputs[0]); return m.m
class MB:
    def __init__(s): s.v=[];s.f=[];s.uv=[]
    def box(s,x0,y0,z0,x1,y1,z1,uvs=False):
        k=len(s.v); s.v+=[(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)]
        W,D,HH=(x1-x0)/BAY,(y1-y0)/BAY,(z1-z0)/FH
        for q,(u,v) in (((0,1,5,4),(W,HH)),((1,2,6,5),(D,HH)),((2,3,7,6),(W,HH)),((3,0,4,7),(D,HH)),((4,5,6,7),(0,0)),((3,2,1,0),(0,0))):
            s.f.append([k+i for i in q]); s.uv+=[(0,0),(u,0),(u,v),(0,v)]
    def make(s,n,mat,loc,rot):
        me=bpy.data.meshes.new(n); me.from_pydata([tuple(c*S for c in p) for p in s.v],[],s.f); u=me.uv_layers.new(); u.data.foreach_set('uv',np.array(s.uv,dtype=np.float32).ravel()); o=ob(n,me,mat); o.location=[c*S for c in loc]; o.rotation_euler=(0,0,math.radians(rot)); return o
GZ=5.4
def bld(x,y,w,d,fl,rot=0,lit=.6,over=1.5,lobby=1,crown=0,slab=conc,fin=1):
    A,G,I,F=MB(),MB(),MB(),MB(); h=fl*FH
    for k in range(fl+1):
        o=over if (k>0) else .3; A.box(-w/2-o,-d/2-o,k*FH-.22,w/2+o,d/2+o,k*FH+.22)
    G.box(-w/2,-d/2,0,w/2,d/2,h); I.box(-w/2+2.6,-d/2+2.6,0,w/2-2.6,d/2-2.6,h-.05)
    if fin:
        for i in range(int(w/BAY)+1):
            for yy in(-d/2-.12,d/2+.12): F.box(-w/2+i*BAY-.07,yy-.18,0,-w/2+i*BAY+.07,yy+.18,h)
        for i in range(int(d/BAY)+1):
            for xx in(-w/2-.12,w/2+.12): F.box(xx-.18,-d/2+i*BAY-.07,0,xx+.18,-d/2+i*BAY+.07,h)
    A.box(-w/2+w*.18,-d/2+d*.2,h,w/2-w*.22,d/2-d*.2,h+3.4)
    L=(x,y,GZ); A.make('slab',slab,L,rot); G.make('glass',glass,L,rot); I.make('inner',inner(lit),L,rot); F.make('fin',steel,L,rot)
    if crown: C=MB(); C.box(-w/2-.1,-d/2-.1,h+.3,w/2+.1,d/2+.1,h+.75); C.make('crown',pbr('cr',(1,1,1),.5,(1,.86,.66),3.2*LT['lamp']),L,rot)

# ---------- THE A: the shape of the Anexomail mark as a glass tower (outer A, inner triangle, route line)
KX,KZ,AH=4.15,4.72,55*4.72; AX,AY=CX+40,CY+8; DP=21.
xo=lambda z:29*KX*(1-z/AH); zi=27*KZ; xi=lambda z:13.5*KX*max(0,1-z/zi); dep=lambda z:DP*(1-.45*z/AH)
class PR:
    def __init__(s): s.v=[];s.f=[];s.uv=[]
    def quad(s,p,u): k=len(s.v); s.v+=p; s.f.append([k,k+1,k+2,k+3]); s.uv+=u
    def slab(s,z0,z1,a0,b0,a1,b1,d0,d1,caps=False):
        P=[(a0,-d0,z0),(b0,-d0,z0),(b1,-d1,z1),(a1,-d1,z1),(a0,d0,z0),(b0,d0,z0),(b1,d1,z1),(a1,d1,z1)]; U=lambda q:(q[0]/BAY+40,q[2]/FH); W=lambda q:(q[1]/BAY+90,q[2]/FH)
        for idx,fn in (((0,1,2,3),U),((5,4,7,6),U),((1,5,6,2),W),((4,0,3,7),W)): s.quad([P[i] for i in idx],[fn(P[i]) for i in idx])
        if caps: s.quad([P[i] for i in(3,2,6,7)],[(0,0)]*4); s.quad([P[i] for i in(4,5,1,0)],[(0,0)]*4)
    make=MB.make
MG=a.get('mig'); ZB=int(16.6*KZ/FH)*FH; ZT0=ZB+2*FH; hw=lambda z:max(0,11.4*KX*(1-(z-ZT0)/(40*KZ-ZT0)))
def parts(z0,z1):
    if MG and z0>=ZT0 and hw(z1)>1.2: return [(-xo(z0),-hw(z0),-xo(z1),-hw(z1)),(hw(z0),xo(z0),hw(z1),xo(z1))]
    if MG and z0>=ZB: return [(-xo(z0),xo(z0),-xo(z1),xo(z1))]
    if z1<=zi: return [(-xo(z0),-xi(z0),-xo(z1),-xi(z1)),(xi(z0),xo(z0),xi(z1),xo(z1))]
    return [(-xo(z0),xo(z0),-xo(z1),xo(z1))]
G,I,A,F,E=PR(),PR(),PR(),MB(),PR(); nf=int(AH/FH)
for k in range(nf):
    z0,z1=k*FH,(k+1)*FH
    for a0,b0,a1,b1 in parts(z0,z1):
        G.slab(z0,z1,a0,b0,a1,b1,dep(z0),dep(z1)); q=2.2
        if b1-a1>5: I.slab(z0,z1,a0+q,b0-q,a1+q,b1-q,dep(z0)-q,dep(z1)-q)
        A.slab(z0-.2,z0+.2,a0-.8,b0+.8,a0-.8,b0+.8,dep(z0)+.8,dep(z0)+.8,True)
        for x in np.arange(math.ceil(a0/BAY)*BAY,b0,BAY):
            for sg in(-1,1): F.box(x-.06,sg*(dep(z0)+.15)-.16,z0,x+.06,sg*(dep(z0)+.15)+.16,z1)
E1=dict(morn=.6,noon=.05,eve=2.6,night=1.7)[a['l']]*a.get('edge',1); edge=pbr('edge',(.85,.90,.96),.25,(.72,.86,1),E1); route=pbr('route',(1,1,1),.4,(1,.66,.30),E1*2.2)
for sg in(-1,1):
    for yy in(-1,1):
        E.slab(0,AH,sg*xo(0)-.7,sg*xo(0)+.7,-.7,.7,.55,.55); v=E.v[-16:]; E.v[-16:]=[(p[0],p[1]+yy*(dep(p[2] if p[2]<AH else AH)+.5),p[2]) for p in v]
        E.slab(0,ZB if MG else zi,sg*xi(0)-.45,sg*xi(0)+.45,sg*(xi(ZB) if MG else 0)-.45,sg*(xi(ZB) if MG else 0)+.45,.45,.45); v=E.v[-16:]; E.v[-16:]=[(p[0],p[1]+yy*(dep(p[2])+.4),p[2]) for p in v]
zc=nf*FH; G.slab(zc,AH,-xo(zc),xo(zc),-.02,.02,dep(zc),dep(AH),True); A.slab(zc-.2,zc+.2,-xo(zc)-.3,xo(zc)+.3,-xo(zc)-.3,xo(zc)+.3,dep(zc)+.3,dep(zc)+.3,True)
E.slab(AH-1.0,AH+.6,-.75,.75,-.45,.45,dep(AH)+1.05,dep(AH)+1.05,True)
# inner triangle, the heart
T=PR(); TI=PR(); A_=A; A=PR() if MG else A; zt0,zt1,wt=18*KZ,40*KZ,11*KX; dt=lambda z:dep(z)+3.5; nk=int((zt1-zt0)/FH)
for k in range(nk):
    z0,z1=zt0+k*FH,min(zt0+(k+1)*FH,zt1); h=lambda z:wt*(1-(z-zt0)/(zt1-zt0)); T.slab(z0,z1,-h(z0),h(z0),-h(z1),h(z1),dt(z0),dt(z1)); 
    if h(z1)>3: TI.slab(z0,z1,-h(z0)+1.6,h(z0)-1.6,-h(z1)+1.6,h(z1)-1.6,dt(z0)-1.6,dt(z1)-1.6)
    A.slab(z0-.2,z0+.2,-h(z0)-.5,h(z0)+.5,-h(z0)-.5,h(z0)+.5,dt(z0)+.5,dt(z0)+.5,True)
A=A_
# route line of the mark, a band of light across the front
RT=PR(); zr=lambda x:(59-(52-19/47*(x-9)))*KZ
# one closed belt of light around the whole tower: front, side, back, side, joined at the four corners (his 31 Dec 01:14 word: YEH CONNECT NAHI HO RAHA HAI)
_xs=np.linspace(4,32,2801); XL=min(_xs,key=lambda x:abs((32-x)*KX-xo(zr(x)))); _xs=np.linspace(32,62,3001); XR=min(_xs,key=lambda x:abs((x-32)*KX-xo(zr(x))))
_p=[((XL-32)*KX-.4,1,XL),((XL-32)*KX-.4,-1,XL),((XR-32)*KX+.4,-1,XR),((XR-32)*KX+.4,1,XR)]; _t=.85
RT.v=[(x+(o if x>0 else -o),sg*(dep(zr(q))+1.7+o),zr(q)+h) for x,sg,q in _p for o,h in((-_t,-_t),(_t,-_t),(_t,_t),(-_t,_t))]
for i in range(3):
    for e in range(4): RT.f.append([i*4+e,(i+1)*4+e,(i+1)*4+(e+1)%4,i*4+(e+1)%4]); RT.uv+=[(0,0)]*4
L=(AX,AY,GZ); R0=a.get('arot',7); A.make('slab',conc,L,R0); G.make('glass',glass,L,R0); I.make('inner',inner(.62),L,R0); F.make('fin',steel,L,R0); None if MG else (T.make('glass',glass,L,R0),TI.make('inner',inner(1.35,1),L,R0)); E.make('edge',edge,L,R0); RT.make('route',route,L,R0)
bld(CX-150,CY+10,120,28,4,4,.7,3.4)
bld(CX-262,CY+22,64,24,2,-6,.7,3)
bld(CX+236,CY-2,96,26,3,14,.66,3.2)
# pier with lamps
if not a.get('mig'): m=MB(); m.box(-3,-150,-.8,3,0,0); m.make('pier',wood,(CX-40,CY-128,2.2),6)
warm=pbr('lamp',(1,1,1),.5,(1,.62,.28),60*LT['lamp']+.01); K=MB(); PO=MB()
def lamp(x,y,z,h=4.5,s=.32): K.box(x-s,y-s,z+h,x+s,y+s,z+h+.5); PO.box(x-.07,y-.07,z,x+.07,y+.07,z+h)
for i in range(0 if a.get('mig') else 9): lamp(CX-44+ (i*16.5)*math.sin(math.radians(6)),CY-132-i*16.4,2.2,3.2,.26)
for q in np.linspace(math.pi*1.03,math.pi*1.97,30):
    rr=.86/(1+.10*math.sin((q-2*math.pi if q>math.pi else q)*3+1)+.05*math.sin((q-2*math.pi if q>math.pi else q)*7)); lamp(CX+400*rr*math.cos(q),CY+165*rr*math.sin(q),4.4)
K.make('lamps',warm,(0,0,0),0); PO.make('posts',steel,(0,0,0),0)

# ---------- the way in: a one-sided cable bridge over the lake, the welcome gate, the moving trucks (his 30 Dec concept, his 31 Dec words WELCOME TO ANEXOMAIL)
def RP(s,u,z=0.): c_,s_=math.cos(math.radians(7)),math.sin(math.radians(7)); return (AX+s_*s+c_*u,AY-c_*s+s_*u,RZ+z)
RZ=7.0; TR=[]
def put(mb,n,mat,s,u,z=0.,r=0): p=RP(s,u,z); return mb.make(n,mat,p,7+r)
if a.get('mig'):
    asph=pbr('asph',(.055,.058,.065),.55); line=pbr('line',(.8,.8,.75),.6); ice=pbr('ice',(.8,.88,1),.3,(.62,.80,1),{'morn':1.2,'noon':.3,'eve':3,'night':3}[a['l']]); gold=pbr('gold',(1,.8,.5),.4,(1,.60,.26),{'morn':3.,'noon':1,'eve':6,'night':6}[a['l']])
    m=MB(); m.box(-9,-560,-1.6,9,40,0); put(m,'road',asph,0,0)
    m=MB(); m.box(-10.2,-560,-2.2,-9,40,.35); m.box(9,-560,-2.2,10.2,40,.35); m.box(-24,-362,-2.2,-10.2,-318,.0); put(m,'curb',conc,0,0)
    m=MB(); [m.box(-.12,-560+k*9,.0,.12,-556+k*9,.03) for k in range(66)]; put(m,'dash',line,0,0)
    m=MB(); m.box(-10.35,-560,-.1,-10.2,40,.2); put(m,'edgeglow',ice,0,0)
    m=MB(); [m.box(-10,-540+k*18,.35,-9.75,-539.75+k*18,1.0) for k in range(30)]; put(m,'bol',gold,0,0)
    # a line of light on both sides leads into the open door of the A
    m=MB(); m.box(10.2,-560,-.1,10.35,40,.2); m.box(-9.05,-290,.35,-8.8,40,.55); m.box(8.8,-290,.35,9.05,40,.55); put(m,'lead',ice,0,0)
    m=MB(); [m.box(9.75,-540+k*18,.35,10,-539.75+k*18,1.0) for k in range(30)]; put(m,'bol2',gold,0,0)
    # gate
    GS=300; GR=a.get('gr',12); m=MB(); m.box(-16.6,-.6,-9,-15.9,.6,20.8); m.box(15.9,-.6,-9,16.6,.6,20.8); m.box(-16.2,-.5,10.2,16.2,.5,20.6); put(m,'gate',pbr('gatem',(.02,.035,.07),.25,met=.3),GS,0,0,GR)
    m=MB()
    for z0 in (10.05,20.6): m.box(-16.7,-.72,z0,16.7,-.5,z0+.2)
    for x0 in (-16.7,16.5): m.box(x0,-.72,-1,x0+.2,-.5,20.8)
    put(m,'gateedge',ice,GS,0,0,GR)
    q=M('signm'); ti=q.n('TexImage'); ti.image=bpy.data.images.load(__import__('os').path.abspath('sign.png')); em=q.n('Emission'); q.l(ti.outputs[0],em.inputs[0]); em.inputs[1].default_value={'morn':2.6,'noon':3,'eve':1.6,'night':.62}[a['l']]; q.l(em.outputs[0],q.out.inputs[0])
    me=bpy.data.meshes.new('sg'); me.from_pydata([(x*S,-.56*S,z*S) for x,z in((-15.9,10.3),(15.9,10.3),(15.9,20.6),(-15.9,20.6))],[],[(0,1,2,3)]); u_=me.uv_layers.new(); u_.data.foreach_set('uv',[0,0,1,0,1,1,0,1]); o_=ob('sign',me,q.m); o_.location=[c*S for c in RP(GS,0)]; o_.rotation_euler=(0,0,math.radians(7+GR))
    dark0=pbr('dk0',(.03,.03,.05),.5)
    # the heart of the A stands open in this picture: a window on the mountains with a thin line of light around it (his 31 Dec 01:30 and 01:40 words)
    hl=PR(); zs=np.linspace(ZT0,40*KZ-1,24)
    for y_ in (-1,1):
        for sg in (-1,1):
            for z0,z1 in zip(zs[:-1],zs[1:]):
                hl.slab(z0,z1,sg*hw(z0)-.6,sg*hw(z0)+.6,sg*hw(z1)-.6,sg*hw(z1)+.6,.5,.5); v=hl.v[-16:]; hl.v[-16:]=[(p[0],p[1]+y_*(dep(p[2])+.6),p[2]) for p in v]
        hl.slab(ZT0-.6,ZT0+.6,-hw(ZT0),hw(ZT0),-hw(ZT0),hw(ZT0),.5,.5,True); hl.v[-24:]=[(p[0],p[1]+y_*(dep(ZT0)+.6),p[2]) for p in hl.v[-24:]]
    hl.make('heartline',ice,L,R0)
    dark=pbr('dk',(.02,.025,.035),.3); tyre=pbr('ty',(.012,.012,.014),.8); tail=pbr('tl',(1,.05,.03),.4,(1,.06,.03),5); headl=pbr('hd',(1,.95,.8),.4,(1,.85,.6),14)
    COL=[(.80,.82,.86),(.62,.30,.13),(.10,.22,.48)]
    def cyl(mb,x,y,z,r,w):
        k=len(mb.v); n=18
        for sx in (-w/2,w/2):
            for i in range(n): q=2*math.pi*i/n; mb.v.append((x+sx,y+r*math.cos(q),z+r*math.sin(q)))
        for i in range(n): j=(i+1)%n; mb.f.append([k+i,k+j,k+n+j,k+n+i]); mb.uv+=[(0,0)]*4
        for o_ in (0,n):
            for i in range(1,n-1): mb.f.append([k+o_,k+o_+i,k+o_+i+1]); mb.uv+=[(0,0)]*3
    def truck(ci,s,u,open_=False,r=0):
        q=1.25; g=[]
        def P(bx,mat,nm='truck'):
            m=MB(); [m.box(*[v*q for v in b]) for b in bx]; g.append(put(m,nm,mat,s,u,0,r))
        P([(-1.3,-5,1.0,1.3,3.2,4.3)] if not open_ else [(-1.3,-5,1.0,1.3,3.2,1.2),(-1.3,-5,4.15,1.3,3.2,4.3),(-1.3,-5,1.0,-1.18,3.2,4.3),(1.18,-5,1.0,1.3,3.2,4.3),(-1.3,3.1,1.0,1.3,3.2,4.3)],pbr('body%d'%ci,COL[ci],.35))
        P([(-1.2,3.5,.7,1.2,5.6,2.2),(-1.15,3.5,2.2,1.15,5.1,3.3)],pbr('cab%d'%ci,tuple(c*.8 for c in COL[ci]),.3)); P([(-1.17,3.9,2.25,1.17,5.13,3.05)],dark); P([(-1.1,-4.8,.7,1.1,3.6,1.0),(-1.32,-5.05,.75,1.32,-4.98,1.0)],dark)
        P([(-1.25,-5.08,1.02,-.95,-5.0,1.3),(.95,-5.08,1.02,1.25,-5.0,1.3)],tail); P([(-1.1,5.6,1.0,-.7,5.66,1.3),(.7,5.6,1.0,1.1,5.66,1.3)],headl)
        m=MB(); [cyl(m,x*q,y*q,.52*q,.52*q,.32*q) for x in(-1.1,1.1) for y in(-3.6,-2.5,4.4)]; g.append(put(m,'wheel',tyre,s,u,0,r))
        return g  # the trucks carry no letter (his 31 Dec 02:40 word)
    CC=[(.012,.014,.018),(.55,.57,.60)]
    def car(ci,s,u):
        q=1.3; g=[]; suv=ci==1; PF=[(-2.55,.42),(-2.6,.75),(-2.5,1.02),(-1.75,1.12),(-.95,1.50),(.35,1.52),(1.25,1.08),(2.35,.92),(2.6,.70),(2.6,.42)] if not suv else [(-2.45,.5),(-2.5,.9),(-2.42,1.25),(-2.1,1.80),(.45,1.84),(1.25,1.24),(2.4,1.12),(2.55,.85),(2.55,.5)]
        def prism(pf,w0,w1,mat,bev,nm='car'):
            me=bpy.data.meshes.new(nm); n=len(pf); top=max(z for _,z in pf); W=lambda z:w1 if z>1.13+(.12 if suv else 0) else w0; v=[(sg*W(z)*q*S,y*q*S,z*q*S) for sg in(-1,1) for y,z in pf]; f=[list(range(n)),list(range(2*n-1,n-1,-1))]+[[i,i+n,(i+1)%n+n,(i+1)%n] for i in range(n)]; me.from_pydata(v,[],f); me.update()
            o=ob(nm,me,mat); o.location=[c*S for c in RP(s,u)]; o.rotation_euler=(0,0,math.radians(7))
            if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev*S; b.segments=3; b.limit_method='ANGLE'; b.angle_limit=.3
            g.append(o)
        prism(PF,.95,.78,pbr('paint%d'%ci,CC[ci],.14,met=.55),.10)
        gl=pbr('cg',(.01,.013,.02),.06); T_=1.50 if not suv else 1.82
        prism([(-1.55,1.17),(-.92,T_-.06),(.33,T_-.05),(1.05,1.17)] if not suv else [(-2.2,1.32),(-2.05,T_-.08),(.40,T_-.06),(1.02,1.32)],.80,.795,gl,0)
        def P(bx,mat):
            m=MB(); [m.box(*[v*q for v in b]) for b in bx]; g.append(put(m,'car',mat,s,u))
        zb=.84 if not suv else 1.05; P([(-.68,-1.72 if not suv else -2.36,1.16 if not suv else 1.34,.68,-1.0 if not suv else -2.16,1.42 if not suv else 1.72)],gl) if suv else None
        P([(-.88,-2.64,zb,.88,-2.54,zb+.07)],tail); P([(-.86,2.55,.72,-.45,2.63,.86),(.45,2.55,.72,.86,2.63,.86)],headl)
        m=MB(); [cyl(m,x*q,y*q,.36*q,.36*q,.24*q) for x in(-.86,.86) for y in(-1.6,1.62)]; g.append(put(m,'wheel',tyre,s,u)); return g
    def man(s,u,r=0,box=False,c=(.10,.16,.30),st=.25):
        m=MB(); h=1.25
        for sg in(-1,1): m.box(sg*.13*h-.09*h,sg*st*h-.1*h,0,sg*.13*h+.09*h,sg*st*h+.1*h,.85*h)
        m.box(-.24*h,-.14*h,.82*h,.24*h,.14*h,1.45*h); 
        for sg in(-1,1): m.box(sg*.31*h-.06*h,-.05*h,.95*h if box else .75*h,sg*.31*h+.06*h,(.5 if box else .1)*h,1.12*h if box else 1.42*h)
        put(m,'man',pbr('cl',c,.8),s,u,0,r); m=MB(); m.box(-.11*h,-.12*h,1.5*h,.11*h,.12*h,1.78*h); put(m,'man',pbr('sk',(.45,.27,.18),.7),s,u,0,r)
        if box: m=MB(); m.box(-.36*h,.2*h,.92*h,.36*h,.75*h,1.42*h); put(m,'man',pbr('bx',(.55,.36,.19),.8),s,u,0,r)
    if not a.get('spr'):
        truck(1,332,-16.5,True); man(343,-16.8,0,True); man(347.5,-15.6,8,True,(.55,.24,.10)); man(345,-19.6,-60,False,(.5,.52,.56)); man(340,-20.5,-90,True,(.10,.22,.42))
        m=MB(); [m.box(*b) for b in ((-22.5,-351,0,-21,-349.4,1.3),(-21,-351.2,0,-19.7,-349.8,1.1),(-22.3,-350.8,1.3,-21.2,-349.7,2.3))]; put(m,'man',pbr('bx',(.55,.36,.19),.8),0,0)
        for s_,u_,c_ in ((305,-13.5,(.10,.22,.42)),(306,-15,(.5,.24,.10)),(305,13.6,(.4,.42,.46))): man(s_,u_,170,False,c_,.05)
# ---------- trees
def tree(n,h,seed):
    r=np.random.default_rng(seed); v=[(0,0,h)];f=[]; L=9
    for k in range(L):
        z0=h*(.10+.86*k/L); R=h*.20*(1-k/L)**.85+.25; seg=11; b=len(v); v.append((0,0,z0+h*.17))
        for i in range(seg*2):
            q=math.pi*i/seg+k; rr=R*(1.05+.25*r.random() if i%2 else .55+.15*r.random()); v.append((rr*math.cos(q),rr*math.sin(q),z0-(.05*h*(1-k/L) if i%2 else 0)))
        for i in range(seg*2): f.append((b,b+1+i,b+1+(i+1)%(seg*2)))
    me=bpy.data.meshes.new(n); me.from_pydata([tuple(c*S for c in p) for p in v],[],f); return me
m=M('leaf'); oi=m.n('ObjectInfo').outputs['Random']; b=m.n('BsdfPrincipled'); m.l(m.mix(oi,(.010,.022,.016),(.028,.044,.022)),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.85; m.l(b.outputs[0],m.out.inputs[0]); leaf=m.m
def scatter(pts,hs,nm):
    for k,h in enumerate(hs):
        p=pts[k::len(hs)]
        if not len(p): continue
        me=bpy.data.meshes.new(nm+'p%d'%k); me.from_pydata([tuple(q) for q in p*S],[],[]); par=ob(nm+'P%d'%k,me); par.instance_type='VERTS'; o=ob(nm+'T%d'%k,tree(nm+'t%d'%k,h,k),leaf); o.parent=par
q=rng.random((900,2))*2-1; xx=CX+q[:,0]*380; yy=CY+q[:,1]*160; rr=np.hypot((xx-CX)/400,(yy-CY)/165); ok=(rr<.84)&(rr>.45)&~((np.abs(xx-CX)<290)&(np.abs(yy-CY)<52)); ok&=~((yy<CY-40)&(rng.random(900)<.72)); p=np.stack([xx,yy,np.full(900,5.)],1)[ok]; scatter(p,[9,13,17,11,15,20,7],'a')
n=a.get('trees',90000); xx=rng.uniform(-5200,5600,n); yy=rng.uniform(500,8200,n); zz=hat(xx,yy); sl=np.hypot(hat(xx+15,yy)-zz,hat(xx,yy+15)-zz)/15; cl=np.sin(xx/310)+np.sin(yy/270+xx/500)+rng.random(n)*1.2; ok=(zz>4)&(zz<1250)&(sl<1.0)&(cl>.1); p=np.stack([xx,yy,zz-1],1)[ok]; print('trees',len(p)); scatter(p,[20,26,32,24,29,36,17],'b')
# ---------- shore houses
hv=MB(); hl=MB(); n=2600; xx=rng.uniform(-4000,4200,n); yy=rng.uniform(900,6500,n); zz=hat(xx,yy); ok=(zz>5)&(zz<130)&((np.sin(xx/420+1)+np.sin(yy/520))>.55); k=0
for x,y,z in np.stack([xx,yy,zz],1)[ok][:420]:
    w=rng.uniform(5,9); hv.box(x-w,y-w*.7,z-3,x+w,y+w*.7,z+rng.uniform(5,9)); 
    for c in range(2): qx=x+rng.uniform(-w*.7,w*.7); hl.box(qx-1,y-w*.7-.2,z+2.2,qx+1,y-w*.7-.05,z+4)
hv.make('houses',pbr('hs',(.42,.38,.34),.8),(0,0,0),0); hl.make('hlights',pbr('hl',(1,.8,.5),.5,(1,.62,.30),26*LT['lamp']+.01),(0,0,0),0)
# ---------- sky
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; T=w.node_tree; T.nodes.clear(); m=M('dummy'); m.t=T; out=T.nodes.new('ShaderNodeOutputWorld'); co=m.n('TexCoord').outputs['Generated']; s4=m.n('SeparateXYZ'); m.l(co,s4.inputs[0])
if a['l']=='night':
    c=m.mix(m.ss(s4.outputs[2],-.02,.55),(.030,.050,.105),(.0045,.009,.026)); c=m.mix(m.ss(s4.outputs[2],.16,-.02,0,.55),c,(.075,.080,.135))
else:
    sk=m.n('TexSky'); sk.sky_type='MULTIPLE_SCATTERING'; sk.sun_disc=True; sk.sun_elevation=math.radians(LT['el']); sk.sun_rotation=math.radians(LT['rot']); sk.altitude=450; sk.air_density=1.; sk.aerosol_density=a.get('aer',{'morn':1.6,'noon':.6,'eve':2.2}[a['l']]); sk.ozone_density=1.4 if a['l']=='eve' else 1.; sk.sun_intensity=a.get('sun',{'morn':.55,'noon':.5,'eve':1.}[a['l']]); c=sk.outputs[0]
# high thin clouds
dv=m.n('CombineXYZ'); zz=m.math('MAXIMUM',m.math('ADD',s4.outputs[2],.09),.02); m.l(m.math('DIVIDE',s4.outputs[0],zz),dv.inputs[0]); m.l(m.math('MULTIPLY',m.math('DIVIDE',s4.outputs[1],zz),1.0),dv.inputs[1]); mp=m.n('Mapping'); m.l(dv.outputs[0],mp.inputs[0]); mp.inputs['Rotation'].default_value=(0,0,.5); mp.inputs['Scale'].default_value=(.42,1.1,1)
cn=m.math('ADD',m.math('MULTIPLY',m.noise(mp.outputs[0],1.1,9,.62,.8),.75),m.math('MULTIPLY',m.noise(dv.outputs[0],.35,3,.5),.4)); cm=m.math('MULTIPLY',m.ss(cn,a.get('c0',.55),a.get('c0',.55)+.27),m.math('MULTIPLY',m.ss(s4.outputs[2],.0,.12),{'morn':.62,'noon':.62,'eve':.6,'night':.35}[a['l']]))
cc={'morn':(.62,.40,.27),'noon':(.60,.66,.74),'eve':(.17,.075,.075),'night':(.045,.06,.11)}[a['l']]; cc=tuple(q*a.get('cb',1) for q in cc)
if a['l']!='night': c=m.mix(cm,c,cc)
else: c=m.mix(cm,c,cc)
bg=T.nodes.new('ShaderNodeBackground'); T.links.new(c,bg.inputs[0]); bg.inputs[1].default_value=1.; T.links.new(bg.outputs[0],out.inputs[0])
if a['l']=='night':
    L=bpy.data.lights.new('moon','SUN'); L.energy=.42; L.color=(.62,.74,1); L.angle=.01; o=bpy.data.objects.new('moon',L); sc.collection.objects.link(o); o.rotation_euler=(math.radians(52),0,math.radians(48))
# ---------- camera
c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); sc.camera=o; p=Vector(a['cam'])*S; t=Vector(a['at'])*S; o.location=p; o.rotation_euler=(t-p).to_track_quat('-Z','Y').to_euler(); c.lens=a.get('lens',30); SY=a.get('sy',0); c.shift_y=SY; c.clip_end=5000; c.clip_start=.05
sc.render.engine='CYCLES'; cy=sc.cycles; cy.samples=a.get('s',48); cy.use_adaptive_sampling=True; cy.adaptive_threshold=.02; cy.max_bounces=7; cy.transparent_max_bounces=12; cy.sample_clamp_indirect=6; cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'
sc.render.resolution_x=a.get('w',960); sc.render.resolution_y=a.get('h',540); vl=sc.view_layers[0]; vl.use_pass_position=True; vl.use_pass_material_index=True; vl.use_pass_object_index=True
for i,k in enumerate(['water','inner','glass','lamps','hlights']): 
    for q in bpy.data.objects:
        if q.name.split('.')[0]==k: q.pass_index=i+1
im=sc.render.image_settings
try: im.media_type='MULTI_LAYER_IMAGE'
except Exception as e: print(e)

if a.get('spr'):
    from bpy_extras.object_utils import world_to_camera_view as wc
    im.media_type='IMAGE'; im.file_format='OPEN_EXR'; im.color_mode='RGBA'; im.color_depth='16'; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; vl.use_pass_position=False
    keep={'road'}
    for q in bpy.data.objects:
        if q.name!='c' and q.type in('MESH','CURVE','FONT'): q.hide_render=q.name.split('.')[0] not in keep
        if q.name=='road': q.is_shadow_catcher=True
    W_,H_=sc.render.resolution_x,sc.render.resolution_y; meta={}; W0=max(float(x) for x in [1])
    for ci in range(a.get('c0',0),5):
        for i,s0 in enumerate(a['spr']):
            u=a['lane'][ci]; c.shift_x=0; c.shift_y=SY; sc.render.resolution_x=W_; sc.render.resolution_y=H_; g=truck(ci,s0,u) if ci<3 else car(ci-3,s0,u); bpy.context.view_layer.update(); P2=[wc(sc,o,q.matrix_world@Vector(v)) for q in g for v in q.bound_box]
            x0,x1=min(p.x for p in P2),max(p.x for p in P2); y0,y1=min(p.y for p in P2),max(p.y for p in P2); x0=max(x0,-.3);x1=min(x1,1.3); px=(x1-x0)*.35; x0-=px;x1+=px;y0-=(y1-y0)*.2;y1+=.004
            bw=max((x1-x0)*W_,3); sc.render.resolution_percentage=100; k_=max(1.,min(6.,a.get('sw',150)/bw)); sc.render.resolution_x=int(W_*k_); sc.render.resolution_y=int(H_*k_)
            xm=(x0+x1)/2; c.shift_x=(xm-.5); c.shift_y=SY+((y0+y1)/2-.5)*H_/W_; sc.render.use_border=True; sc.render.use_crop_to_border=True; hx=(x1-x0)/2; hy=(y1-y0)/2; sc.render.border_min_x,sc.render.border_max_x,sc.render.border_min_y,sc.render.border_max_y=.5-hx,.5+hx,.5-hy,.5+hy
            sc.render.filepath='%s_%d_%02d.exr'%(a['o'],ci,i); bpy.ops.render.render(write_still=True); meta['%d_%d'%(ci,i)]=[s0,u,x0,1-y1,x1,1-y0]
            for q in g: bpy.data.objects.remove(q)
    json.dump(meta,open(a['o']+'.json','w')); print('RENDER secs',time.time()); sys.exit()
im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='32'; sc.render.filepath=a['o']; t=time.time(); bpy.ops.render.render(write_still=True); print('RENDER secs',time.time()-t)
