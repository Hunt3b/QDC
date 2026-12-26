"""The textures QDC already has, four times finer and otherwise the same: same drawing, same colours.
sharpen.py <out> <old textures> [names]  writes name.tga and name_norm.tga (r,g lean, b shine, a height)"""
import sys, glob, os, numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, zoom
U=4; OUT,TX=sys.argv[1:3]; ONLY=sys.argv[3:]
PAL=np.frombuffer(open('/home/user/qdc/tools/palette.lmp','rb').read(),np.uint8).reshape(256,3)[:224].astype(float); K=np.array([1,1.1,.9]); PT=cKDTree(PAL*K)
BAY=(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])+.5)/16-.5
def W(a,s): return gaussian_filter(a,(s,s,0) if a.ndim==3 else s,mode='wrap')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def big(a): return zoom(a,(U,U,1) if a.ndim==3 else U,order=3,mode='grid-wrap',grid_mode=True)
def small(a): return a.reshape(a.shape[0]//U,U,a.shape[1]//U,U,-1).mean((1,3))
R=lambda a,y,x:np.roll(a,(y,x),(0,1))
def calm(o,s=.075):
    """takes out the dither speckle, leaves the edges"""
    n=np.zeros_like(o); w=np.zeros(o.shape[:2]+(1,)); g=W(o,.6)
    for y in(-1,0,1):
        for x in(-1,0,1):
            k=np.exp(-((R(g,y,x)-g)**2).sum(-1,keepdims=True)/(2*s*s))*np.exp(-(x*x+y*y)/2.); n+=k*R(o,y,x); w+=k
    return n/w
def crisp(a,o,n=6):
    """enlarged edges pulled tight along their own direction, never drifting from the old picture"""
    for i in range(n):
        l=W(a.mean(-1),1.3); gx=(R(l,0,-1)-R(l,0,1))/2; gy=(R(l,-1,0)-R(l,1,0))/2
        lxx=R(l,0,-1)+R(l,0,1)-2*l; lyy=R(l,-1,0)+R(l,1,0)-2*l; lxy=(R(l,-1,-1)+R(l,1,1)-R(l,-1,1)-R(l,1,-1))/4
        s=-np.tanh((gx*gx*lxx+2*gx*gy*lxy+gy*gy*lyy)/(gx*gx+gy*gy+1e-7)*600)[...,None]
        lo=np.minimum.reduce([a,R(a,0,1),R(a,0,-1),R(a,1,0),R(a,-1,0)]); hi=np.maximum.reduce([a,R(a,0,1),R(a,0,-1),R(a,1,0),R(a,-1,0)])
        a=a+.3*np.where(s>0,s*(hi-a),s*(a-lo))
        if i%3==2: a=a+.8*big(o-small(a))
    return np.clip(a,0,1)
def grain(o,h,w,seed,step):
    """the picture's own grain (its strength, colour and direction), drawn again finer, with no shapes in it"""
    f=o-W(o,1.6); r=np.random.default_rng(seed); q=np.fft.fft2(r.standard_normal(o.shape[:2])); q/=np.abs(q)+1e-9
    F=np.fft.fft2(f,axes=(0,1)); A=np.sqrt(W(np.abs(F)**2,3.0));   # smoothed: no straight lines left over from joints
    A=np.minimum(A,2.5*np.median(A,(0,1))); f=np.fft.ifft2(A*q[...,None],axes=(0,1)).real; f*=min(1,(np.abs(o-W(o,1.6)).mean()/(np.abs(f).mean()+1e-6)))
    f=np.kron(f,np.ones((step,step,1))) if step>1 else f; f=W(f,.45*step)
    return np.tile(f,(h//f.shape[0]+1,w//f.shape[1]+1,1))[:h,:w]
def do(name,src,seed,depth=1.0,shine=.12,fine=1.0,wear=1.0,span=20,soft=1.4,plain=.65):
    o=np.asarray(Image.open(src).convert('RGB')).astype(np.float32)/255; c=plain*calm(o,.055+.05*(plain>.7))+(1-plain)*o; a=crisp(big(c),c); h,w=a.shape[:2]
    lum=a.mean(-1); loc=W(np.abs(big(o-W(o,1.2))).mean(-1),6); loc=loc/(loc.mean()+1e-6)          # grain only where the old one had it
    g=grain(o,h,w,seed,2)*.8+grain(o,h,w,seed+1,1)*.3; a=a+fine*g*np.clip(loc,.3,1.6)[...,None]
    l=W(lum,soft); m=W(lum,span); e=ss(.45,1.35,l/(m+.015)); H=e if depth>0 else 1-e; H=H+.10*W(g.mean(-1),.7)/(g.std()+1e-6)*fine*.6
    r=np.random.default_rng(seed+7); fy=np.fft.fftfreq(h)[:,None]*512; fx=np.fft.fftfreq(w)[None]*512; q=np.hypot(fy,fx); q[0,0]=1
    n=np.fft.ifft2(np.fft.fft2(r.standard_normal((h,w)))*q**-1.3*((q>5)&(q<120))).real; n/=n.std()
    chip=ss(1.5,2.1,n)*wear; H=H-.22*chip; hollow=np.clip(W(H,5)-H,0,1); edge=np.clip(H-W(H,2.5),0,1)
    a=a*(1-.45*wear*hollow+.38*wear*edge-.16*chip)[...,None]
    s=6.0; a=a*(W(big(o),s)+.004)/(W(a,s)+.004); a=np.clip(a,0,1)*255                              # same colours over any small patch
    d=np.tile(BAY,(h//4,w//4))[...,None]*8; p=PAL[PT.query(np.clip(a+d,0,255)*K,workers=2)[1]]; a=a*.7+p*.3
    s=W(H,.9)*abs(depth)*5; gx=(R(s,0,-1)-R(s,0,1))*.5; gy=(R(s,-1,0)-R(s,1,0))*.5; k=np.sqrt(gx*gx+gy*gy+1)
    hh=np.clip((H-np.percentile(H,1))/(np.percentile(H,99)-np.percentile(H,1)+1e-6),0,1); hh=1-(1-hh)*min(abs(depth),1)
    B=np.dstack([-gx/k*.5+.5,-gy/k*.5+.5,shine*np.clip(l/(m+.02)-.3,0,1.3),W(hh,.8)])
    Image.fromarray((np.clip(a,0,255)+.5).astype('uint8')).save(f'{OUT}/{name}.tga'); Image.fromarray((np.clip(B,0,1)*255+.5).astype('uint8')).save(f'{OUT}/{name}_norm.tga')
    if name in('dun_wall2','cav_wall'): Image.fromarray(a.astype('uint8')).save(f'{OUT}/../gfx/qdc/ceil{1 if name=="cav_wall" else 2}.tga')
SPEC={'vil_timber':dict(depth=-.6,wear=.7),'tec_wall':dict(shine=.4,depth=.7),'tec_trim':dict(shine=.4,depth=.7),'tec_pillar':dict(shine=.4,depth=.7),'tec_floor2':dict(shine=.4,depth=.7),'tec_metal':dict(shine=.35,depth=.6),
 'tec_floor':dict(shine=.25),**{n:dict(depth=.42,soft=3.2,plain=.85) for n in('cav_floor','vil_grass','vil_moss','vil_dirt','wod_floor','wod_floor2','wod_ash')},'wod_mud':dict(depth=.42,soft=3.2,plain=.85,shine=.25),'vil_path':dict(plain=.85,depth=.8),'dun_floor':dict(depth=.6,plain=.8,fine=.7,soft=2.2)}
if __name__=='__main__':
    for i,n in enumerate(ONLY):
        s=[p for k in('e1','e2','v','w') if os.path.exists(p:=f'{TX}/{k}_{n}.png')]
        if not s: print('no',n); continue
        do(n,s[0],100+7*sum(map(ord,n)),**SPEC.get(n,{}))
