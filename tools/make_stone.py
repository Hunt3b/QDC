import numpy as np, sys
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter as G, distance_transform_edt, map_coordinates, zoom
N=1024; U=8
def rng(s): return np.random.default_rng(s)
fy=np.fft.fftfreq(N)[:,None]*N; fx=np.fft.fftfreq(N)[None]*N; R=np.hypot(fy,fx); R[0,0]=1
def fbm(seed,lo,hi,p=1.6,sx=1,sy=1):          # repeats at the edges; bumps between lo and hi per tile
    r=np.hypot(fy*sy,fx*sx); r[0,0]=1
    f=np.fft.fft2(rng(seed).standard_normal((N,N)))*r**-p*((r>=lo)&(r<=hi))
    n=np.fft.ifft2(f).real; return n/n.std()
W=lambda a,s:G(a,s,mode='wrap')
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def cracks(seed,scale):                         # thin winding lines
    n=np.abs(fbm(seed,1,scale,1.5)); return n
def blocks(rects,gap,round_,seed,wob):
    """how deep inside its stone each spot is, and which stone"""
    yy,xx=np.mgrid[0:N,0:N].astype(float)
    xx=(xx+fbm(seed,6,60,1.4)*wob)%N; yy=(yy+fbm(seed+1,6,60,1.4)*wob)%N
    best=np.full((N,N),-1e9); idn=np.zeros((N,N),int); lx=np.zeros((N,N)); ly=np.zeros((N,N))
    for i,(x,y,w,h) in enumerate(rects):
        x,y,w,h=[v*U for v in (x,y,w,h)]
        cx,cy=x+w/2,y+h/2
        dx=(xx-cx+N/2)%N-N/2; dy=(yy-cy+N/2)%N-N/2
        qx=np.abs(dx)-(w/2-gap-round_); qy=np.abs(dy)-(h/2-gap-round_)
        d=round_-(np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0))
        m=d>best; best[m]=d[m]; idn[m]=i; lx[m]=(dx/w)[m]; ly[m]=(dy/h)[m]
    return best,idn,lx,ly
def make(name,src,rects,gap,round_,wob,rough,crack,chipw,seed,shine,bright=1.0,detail=1.0,tilt=1.5,joint=.8,vary=.12,relief=1.0):
    d,idn,lx,ly=blocks(rects,gap,round_,seed,wob)
    r=rng(seed+9); k=len(rects)
    big=fbm(seed+2,2,12); mid=fbm(seed+3,10,70,1.3); fine=fbm(seed+4,60,420,1.0)
    chip=ss(.9,1.9,fbm(seed+5,8,90,1.2))*ss(chipw,0,d)       # bits missing along the edges
    e=ss(0,round_*1.5,d-chip*round_*1.2)
    # heights in game units
    top=(r.uniform(-.5,.5,k)[idn]+lx*r.uniform(-tilt,tilt,k)[idn]+ly*r.uniform(-tilt,tilt,k)[idn])
    pits=ss(1.5,2.6,fbm(seed+6,30,160,1.2))
    p=r.uniform(0,N,(26,2)); t=cKDTree(p,boxsize=N)                   # broken like a dropped plate
    yy,xx=np.mgrid[0:N,0:N].astype(float)
    q=np.stack([(xx+mid*5+big*16)%N,(yy+np.roll(mid,97)*5+np.roll(big,211)*16)%N],-1)
    dd=t.query(q,k=2,workers=4)[0]; c=dd[...,1]-dd[...,0]
    which=(r.uniform(0,1,k)<.3)[idn]; cm=ss(-.6,.5,fbm(seed+8,2,9))*which
    cr=(1-ss(1.0,6.0,c))*cm*crack
    h=e*2.6*relief+e*(top*.35+big*.22+mid*rough*.15+fine*rough*.06-pits*.7-cr*1.1)
    sand=fbm(seed+10,40,400,.8); h+=(1-e)*sand*.10
    h=W(h,.7)
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*U; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5*U
    gx*=.8; gy*=.8
    # shade in the joints and pits
    ao=1.0
    for s,a in ((3,.55),(9,.45),(28,.22)): ao=ao*np.clip(1-a*np.maximum(W(h,s)-h,0),.2,1)
    edge=np.clip(h-W(h,5),0,1)
    # colour: the same as the old texture's, stone by stone, with new detail
    o=np.asarray(Image.open(src).convert('RGB')).astype(float)/255
    if o.shape[0]<128: o=np.repeat(np.repeat(o,2,0),2,1)
    lin=o**2.2
    blur=np.stack([zoom(G(lin[...,i],2.2,mode='wrap'),U,order=1,mode='grid-wrap',grid_mode=True) for i in range(3)],-1)
    mean=np.stack([np.bincount(idn.ravel(),(blur[...,i]*e).ravel(),k)/np.bincount(idn.ravel(),e.ravel(),k) for i in range(3)],-1)
    col=(mean[idn]*.35+blur*.85)*(1+r.uniform(-vary,vary,k)[idn])[...,None]
    grey=col.mean(-1,keepdims=True); col=np.clip(grey+(col-grey)*.92,0,None)
    lum=1+detail*(.20*mid+.17*fine+.10*big); col=col*np.clip(lum,.25,2.4)[...,None]
    hue=fbm(seed+11,3,30); g=fbm(seed+12,3,24,1.3)
    col*=1+np.stack([.10*hue,.02*hue,-.10*hue],-1)
    moss=.7*ss(.8,1.9,g+.5*(1-e))*ss(-1.2,.8,-mid)*(.55+.45*(1-e)); 
    m=np.array([.045,.062,.018])*(1+.45*fine[...,None]); col=col*(1-.65*moss[...,None])+m*.65*moss[...,None]
    dirt=joint*np.array([.020,.016,.012])*(1+.3*sand[...,None]); col=col*e[...,None]+dirt*(1-e[...,None])
    col=col*ao[...,None]*(1-.6*cr[...,None])*(1+1.1*edge[...,None])*bright
    # shine: worn tops, not joints or moss
    gl=shine*e*np.clip(.62+.16*big-.10*fine-.6*pits-cr+.5*edge,0,1)*(1-.8*moss)
    nrm=np.stack([-gx,-gy,np.ones_like(gx)],-1); nrm/=np.linalg.norm(nrm,axis=-1,keepdims=True)
    A=(np.clip(col,0,1)**(1/2.2)*255+.5).astype('uint8')
    hh=np.clip((h+.8)/(4.6*relief+.6),0,1)
    B=np.dstack([nrm[...,0]*.5+.5,nrm[...,1]*.5+.5,np.clip(gl,0,1),hh]); B=(B*255+.5).astype('uint8')
    out=sys.argv[1]
    Image.fromarray(A).save(f'{out}/{name}.tga'); Image.fromarray(B).save(f'{out}/{name}_norm.tga')
    print(name,A.mean((0,1)).round(1),(o*255).mean((0,1)).round(1))
brick=[(x+(32 if (r%2) else 0),r*32,64,32) for r in range(4) for x in (0,64)]
tile=[(x*32,y*32,32,32) for y in range(4) for x in range(4)]
cob=[(0,0,32,64),(32,0,32,64),(64,0,64,32),(64,32,64,32),(0,64,64,32),(0,96,64,32),(64,64,32,64),(96,64,32,64)]
big2=[(x*64,y*64,64,64) for y in range(2) for x in range(2)]
make('dun_wall','/tmp/t_dun_wall.png',brick,6,16,6,1.1,1.0,70,11,.4,joint=.35,vary=.28,relief=1.35)
make('dun_floor','/tmp/t_dun_floor.png',tile,1.5,7,2,.55,1.0,34,31,1.0)
make('dun_floor2','/tmp/t_dun_floor2.png',cob,3,14,3.5,.7,.8,30,51,.95)
make('dun_pillar','/tmp/t_dun_pillar.png',tile,1.8,7,2.5,.75,.8,34,71,.7)
make('dun_trim','/tmp/t_dun_trim.png',big2,2.5,12,3,.7,1.0,40,91,.8)
