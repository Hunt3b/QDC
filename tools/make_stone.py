"""Sharper stone and metal, from the textures QDC has: the same layout, blotches and
colours, with real depth. Writes name.tga (colour) and name_norm.tga (r,g: lean, b: shine,
a: height), 8 grains a unit."""
import numpy as np, sys
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, zoom
U=8
OUT=sys.argv[1]; TX=sys.argv[2]; ONLY=sys.argv[3:]
PAL=np.frombuffer(open('/home/user/qdc/tools/palette.lmp','rb').read(),np.uint8).reshape(-1,3).astype(float)[:224]
PT=cKDTree(PAL*[1.0,1.15,.8])
rng=np.random.default_rng
W=lambda a,s:gaussian_filter(a,s,mode='wrap')
def ss(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Tex:
    def __init__(s,name,src,seed):
        o=np.asarray(Image.open(f'{TX}/{src}.png').convert('RGB')).astype(float)/255
        s.name=name; s.seed=seed; s.o=o; s.h,s.w=o.shape[0]*U,o.shape[1]*U
        s.fy=(np.fft.fftfreq(s.h)*s.h/(s.h/1024))[:,None]; s.fx=(np.fft.fftfreq(s.w)*s.w/(s.w/1024))[None]
        s.r=rng(seed+9); s.n=0
        s.yy,s.xx=np.mgrid[0:s.h,0:s.w].astype(float)
        s.lin=o**2.2
    def fbm(s,lo,hi,p=1.6,sx=1,sy=1):     # bumps between lo and hi to 128 units
        s.n+=1; r=np.hypot(s.fy*sy,s.fx*sx); r[0,0]=1
        f=np.fft.fft2(rng(s.seed*100+s.n).standard_normal((s.h,s.w)))*r**-p*((r>=lo)&(r<=hi)); f[0,0]=0
        n=np.fft.ifft2(f).real; return n/(n.std()+1e-9)
    def up(s,a,sig):                      # the old picture, larger
        f=lambda c:zoom(gaussian_filter(c,sig,mode='wrap'),U,order=3,mode='grid-wrap',grid_mode=True)
        return np.clip(np.stack([f(a[...,i]) for i in range(3)],-1) if a.ndim==3 else f(a),0,None)
    def rects(s,rects,gap,rnd,wob):
        xx=(s.xx+s.fbm(6,60,1.4)*wob)%s.w; yy=(s.yy+s.fbm(6,60,1.4)*wob)%s.h
        best=np.full((s.h,s.w),-1e9); idn=np.zeros((s.h,s.w),int); lx=np.zeros((s.h,s.w)); ly=lx.copy()
        for i,(x,y,w,h) in enumerate(rects):
            x,y,w,h=[v*U for v in (x,y,w,h)]
            dx=(xx-x-w/2+s.w/2)%s.w-s.w/2; dy=(yy-y-h/2+s.h/2)%s.h-s.h/2
            qx=np.abs(dx)-(w/2-gap-rnd); qy=np.abs(dy)-(h/2-gap-rnd)
            d=rnd-(np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0))
            m=d>best; best[m]=d[m]; idn[m]=i; lx[m]=(dx/w)[m]; ly[m]=(dy/h)[m]
        return best,idn,lx,ly
    def voronoi(s,count,wob=0):
        p=s.r.uniform(0,1,(count,2))*[s.w,s.h]; a,b=s.fbm(2,40),s.fbm(2,40)
        q=np.stack([(s.xx+a*wob)%s.w,(s.yy+b*wob)%s.h],-1)
        d,i=cKDTree(p,boxsize=[s.w,s.h]).query(q,k=2,workers=4); return d[...,0],d[...,1],i[...,0]
    def finish(s,h,col,gl,wall,grime=1.0,smear=1.0,sat=.88):
        """h in units, col in light, gl 0 to 1; then the dirt of centuries on all of it"""
        h=W(h,.7)
        low=np.clip(W(h,14)-h,0,3)                           # dirt gathers in the deep parts
        st=ss(-.3,1.5,s.fbm(1,9,1.5)+.35*s.fbm(10,90,1.2))    # stains
        blot=ss(.7,1.6,s.fbm(5,40,1.3)+.3*s.fbm(60,300,1.0))  # blotches, as in every Quake wall
        dirt=np.clip(.55*st+.45*blot+.8*low,0,1)*grime
        if wall:                                              # and runs down the walls
            run=ss(.5,2.0,s.fbm(3,160,1.0,sy=9)+.5*s.fbm(1,6,1.2)); dirt=np.clip(dirt+.55*run*grime*smear,0,1)
        grit=1+.22*s.fbm(90,420,.7)
        filth=np.array([.020,.0155,.0095])*grit[...,None]
        grey=col.mean(-1,keepdims=True); col=grey+(col-grey)*sat
        col=col*(1-.72*dirt[...,None])+filth*.72*dirt[...,None]
        ao=1.0
        for sg,a in ((3,.6),(9,.5),(26,.25)): ao=ao*np.clip(1-a*np.maximum(W(h,sg)-h,0),.15,1)
        edge=np.clip(h-W(h,5),0,.6)
        col=col*ao[...,None]*(1+1.0*edge*(1-.5*dirt))[...,None]
        want=(s.o**2.2).mean(); col=col*(want*.95/col.mean())
        a=np.clip(col,0,1)**(1/2.2)*255
        near=PAL[PT.query(a*[1.0,1.15,.8],workers=4)[1]]      # Quake's own browns
        a=a*.55+near*.45
        gl=np.clip(gl*(1-.75*dirt),0,1)
        gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*U*.8; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5*U*.8
        l=np.sqrt(gx*gx+gy*gy+1)
        hh=np.clip((h-np.percentile(h,99.7))/3.4+1,0,1)       # 0 to 1 = the 3.4 units the shader sinks
        B=np.dstack([-gx/l*.5+.5,-gy/l*.5+.5,gl,hh])
        Image.fromarray((np.clip(a,0,255)+.5).astype('uint8')).save(f'{OUT}/{s.name}.tga')
        Image.fromarray((np.clip(B,0,1)*255+.5).astype('uint8')).save(f'{OUT}/{s.name}_norm.tga')
        # for the rock seen from above, which has no light of its own: lit already
        s.lit=np.clip(a*np.clip(.55+.62*((-gx/l)*-.45+(-gy/l)*-.45+1/l*.77),.3,1.5)[...,None],0,255).astype('uint8')
        print(s.name,a.mean((0,1)).round(),(s.o*255).mean((0,1)).round(),flush=True)
def cracked(t,k_id,mid,big,count,share):
    c0,c1,_=t.voronoi(count,14); c=c1-c0
    which=(t.r.uniform(0,1,k_id.max()+1)<share)[k_id]
    return (1-ss(1,6,c))*ss(-.6,.5,t.fbm(2,9))*which
def stone(name,rects,gap,rnd,wob,wall,shine=.35,rough=1.0,relief=1.0,vary=.2,chipw=50,src=None,seed=1,moss=.3,keep=.85,grime=1.2):
    t=Tex(name,src or 'e2_'+name,seed)
    d,i,lx,ly=t.rects(rects,gap,rnd,wob); k=len(rects); r=t.r
    big,mid,fine=t.fbm(2,12),t.fbm(10,70,1.3),t.fbm(60,420,1.0)
    chip=ss(.7,1.7,t.fbm(8,90,1.2))*ss(chipw,0,d)
    e=ss(0,rnd*1.5,d-chip*rnd*1.4)
    top=r.uniform(-.5,.5,k)[i]+lx*r.uniform(-1.6,1.6,k)[i]+ly*r.uniform(-1.6,1.6,k)[i]
    pits=ss(1.2,2.4,t.fbm(30,160,1.2)); cr=cracked(t,i,mid,big,26*t.h*t.w//1024**2+4,.35)
    old=t.up(t.lin,.9); lum=old.mean(-1); lum=lum/(W(lum,60)+1e-4)   # what the old picture shows as high or low
    h=e*relief*(2.6+.35*top)+e*(big*.2+rough*(mid*.17+fine*.065+.35*np.clip(lum-1,-1,1))-pits*.75-cr*1.2)+(1-e)*t.fbm(40,400,.8)*.1
    soft=t.up(t.lin,2.4)
    mean=np.stack([np.bincount(i.ravel(),(soft[...,c]*e).ravel(),k)/np.bincount(i.ravel(),e.ravel(),k) for c in range(3)],-1)[i]
    col=(old*keep+mean*(1.12-keep))*(1+r.uniform(-vary,vary,k)[i])[...,None]*np.clip(1+.2*mid+.16*fine+.1*big,.25,2.2)[...,None]
    m=moss*ss(.6,1.7,t.fbm(3,24,1.3)+.6*(1-e))
    col=col*(1-m[...,None])+np.array([.040,.052,.014])*(1+.45*fine[...,None])*m[...,None]
    col=col*e[...,None]+np.array([.009,.007,.005])*(1-e[...,None]); col=col*(1-.6*cr)[...,None]
    t.finish(h,col,shine*e*np.clip(.6+.2*big-.6*pits-cr,0,1),wall,grime); return t
def rock(name,wall,src,seed,shine=.25,relief=2.6,grime=.8):
    """rough rock: its shape comes from the old picture"""
    t=Tex(name,src,seed); old=t.up(t.lin,.8); lum=t.up(t.lin.mean(-1),1.0)
    flat=lum/(W(lum,70)+1e-4)
    d0,d1,i=t.voronoi(170*t.h*t.w//1024**2,26); f=d1-d0
    face=t.r.uniform(-1,1,(i.max()+1))[i]                 # broken faces
    a,b,c=t.fbm(4,40,1.5),t.fbm(30,150,1.3),t.fbm(120,420,1.0)
    h=relief*np.clip(W(flat,2)-1,-1,1)*1.0+.55*face+.35*a+.16*b+.06*c-.7*(1-ss(0,9,f))
    h=W(h,1.0)
    col=old*np.clip(1+.12*face+.15*b+.18*c,.3,2)[...,None]*(1-.45*(1-ss(0,7,f)))[...,None]
    t.finish(h,col,shine*np.clip(.5+.3*a,0,1),wall,grime,.6); return t
def gravel(name,src,seed,grime=.8):
    """trodden earth with stones stuck in it: the old picture leads"""
    t=Tex(name,src,seed); old=t.up(t.lin,.7); g=t.lin.mean(-1); lum=t.up(g,1.1)
    flat=np.clip(lum/(W(lum,60)+1e-4),0,2.5)
    a,b,c=t.fbm(2,14,1.6),t.fbm(14,120,1.5),t.fbm(120,420,.9); q=(t.h*t.w)/1024**2
    h=.75*a+.22*b+.05*c+1.5*(np.clip(W(flat,3.5),.2,1.9)-1)*(.35+.65*ss(-.6,.8,t.fbm(1,7,1.4))); tone=np.zeros_like(h); on=np.zeros_like(h)
    dry=ss(.2,1.2,t.fbm(1,5,1.4)); c0,c1,_=t.voronoi(int(70*q),18); cr=(1-ss(1,8,c1-c0))*dry; h=h-1.1*cr   # dried mud
    thick=ss(-.4,1.2,t.fbm(1,6,1.4))                     # rubble lies in heaps, not everywhere
    for n,size,cov in ((110,44,.34),(420,24,.34),(1500,11,.26)):
        d0,d1,i=t.voronoi(int(n*q),7); k=i.max()+1; f=d1-d0
        near=np.bincount(i.ravel(),thick.ravel(),k)/np.maximum(np.bincount(i.ravel(),minlength=k),1)
        here=(t.r.uniform(0,1,k)<cov*2*near)[i]; rad=(size*t.r.uniform(.6,1.15,k))[i]
        d=d0+3.0*b*size/30; m=ss(rad,rad*.70,d)*ss(1,6,f)*here
        h=h*(1-.5*m)+m*(size/16+.3*t.r.uniform(-1,1,k)[i]-.5*(d/np.maximum(rad,1))**2+.08*b); on=np.maximum(on,m)
        tone=tone*(1-m)+m*t.r.uniform(.9,2.3,k)[i]
    soft=t.up(t.lin,4)
    col=(old*.6+soft*.4)*np.clip(1+.38*a+.25*t.fbm(1,6,1.4),.35,1.9)[...,None]*(1-on[...,None])+soft*(tone*on)[...,None]
    col=col*np.clip(1+.12*c+.07*b,.3,2)[...,None]*(1-.6*cr)[...,None]
    t.finish(h,col,.05+.10*on+.25*ss(.8,1.8,-a),False,grime); return t
def bolts(t,h,at,rad):
    for x,y in at:
        dx=(t.xx-x*U+t.w/2)%t.w-t.w/2; dy=(t.yy-y*U+t.h/2)%t.h-t.h/2; d=np.hypot(dx,dy)
        h=np.where(d<rad*1.7,h-.5*ss(rad*1.7,rad*1.1,d),h); h=np.where(d<rad,np.maximum(h,h.max()*0+3.0+1.3*np.sqrt(np.clip(1-(d/rad)**2,0,1))),h)
    return h
def plate(name,src,seed,wall,panels,at=(),rad=14,gap=4,shine=.6,rust=.5,grime=.9,dents=1.0,rnd=7):
    """iron plates, bolted on and left to rust"""
    t=Tex(name,src,seed); d,i,lx,ly=t.rects(panels,gap,rnd,1.2); k=len(panels)
    old=t.up(t.lin,1.0); soft=t.up(t.lin,4)
    a,b,c=t.fbm(1,10,1.6),t.fbm(12,90,1.3),t.fbm(90,420,.9)
    e=ss(0,rnd,d); lip=ss(rnd*.5,rnd*1.5,d)*(1-ss(rnd*3.0,rnd*4.2,d))
    ru=ss(.2,1.1,t.fbm(2,60,1.35)+.6*lip+.25*c-1.1+1.6*rust)      # eaten away here
    scr=ss(2.0,3.0,np.abs(t.fbm(8,420,.9,sx=.12,sy=1.0)))*(1-ru)
    h=e*2.6+lip*.55+e*(.22*a*dents+t.r.uniform(-.3,.3,k)[i])-e*ru*(.45+.18*b+.12*c)-.15*scr
    h=bolts(t,h,at,rad)
    knob=np.zeros_like(h)
    for x,y in at:
        dx=(t.xx-x*U+t.w/2)%t.w-t.w/2; dy=(t.yy-y*U+t.h/2)%t.h-t.h/2; knob=np.maximum(knob,ss(rad,rad*.7,np.hypot(dx,dy)))
    col=(old*.6+soft*.5)*np.clip(1+.12*b+.12*c,.3,2)[...,None]
    red=np.array([.105,.040,.014])*(1+.35*b+.35*c)[...,None]
    base=soft.mean((0,1)); col*=1.1; isred=base[0]>1.9*base[2]
    k2=ru*(.55 if isred else .62); tgt=red if not isred else np.array([.045,.024,.012])*(1+.35*c)[...,None]
    col=col*(1-k2[...,None])+np.clip(tgt,0,None)*k2[...,None]
    ring=np.zeros_like(h)
    for x,y in at:
        ring=np.maximum(ring,1-ss(rad,rad*2,np.hypot((t.xx-x*U+t.w/2)%t.w-t.w/2,(t.yy-y*U+t.h/2)%t.h-t.h/2)))
    col=col*(1+.9*scr+1.1*knob-.6*(ring-knob))[...,None]*(e*.93+.07)[...,None]
    t.finish(h,col,shine*e*(1-.85*ru)*np.clip(.75+.2*a,0,1)+.2*scr,wall,grime,.8,1.1); return t
def hexes(name,src,seed):
    t=Tex(name,src,seed); old=t.up(t.lin,.7); lum=t.up(t.lin.mean(-1),.75); b,c,a=t.fbm(12,90,1.3),t.fbm(90,420,.9),t.fbm(1,10)
    e=W(ss(.115,.2,W(lum,4)/np.percentile(lum,97)),2); ru=ss(.5,1.4,t.fbm(2,60,1.35)+.2*c)
    h=2.6*W(e,4)+1.3*W(lum/lum.max(),10)-ru*(.4+.1*c)*e+.1*b
    col=old*np.clip(1+.15*b+.15*c,.3,2)[...,None]*(1-.4*ru)[...,None]*(.25+.75*e)[...,None]+np.array([.05,.021,.009])*(ru*.6)[...,None]
    t.finish(h,col,.75*e*(1-.8*ru),False,.8); return t
def carved(name,src,seed,wall,depth=2.4,shine=.4,rust=.3,grime=.8):
    """everything with a shape of its own: doors, crates, machines"""
    t=Tex(name,src,seed); old=t.up(t.lin,.55); g=t.o.mean(-1); lum=t.up(g,.6); b,c=t.fbm(12,90,1.3),t.fbm(90,420,.9)
    s=lum/(np.percentile(lum,96)+1e-4); ru=ss(.4,1.4,t.fbm(2,60,1.35)+.2*c)*rust
    h=depth*W(ss(.12,.85,s),2.5)+.12*b+.05*c-.4*ru
    col=old*np.clip(1+.15*b+.17*c,.3,2)[...,None]*(1-.4*ru)[...,None]+np.array([.05,.021,.009])*ru[...,None]*.6
    t.finish(h,col,shine*(1-.8*ru)*ss(.1,.5,s),wall,grime); return t
brick=[(x+(32 if r%2 else 0),r*32,64,32) for r in range(4) for x in (0,64)]
tile=[(x*32,y*32,32,32) for y in range(4) for x in range(4)]
cob=[(0,0,16,32),(16,0,16,32),(32,0,32,16),(32,16,32,16),(0,32,32,16),(0,48,32,16),(32,32,16,32),(48,32,16,32)]
big2=[(x*64,y*64,64,64) for y in range(2) for x in range(2)]
wall2=[(x+(64 if r%2 else 0),r*64,128,64) for r in range(4) for x in (0,128)]
J={
'dun_wall':lambda:stone('dun_wall',brick,6,16,6,True,.35,relief=1.35,vary=.25,chipw=70,seed=11),
'dun_floor':lambda:stone('dun_floor',tile,2,8,2.5,False,.75,rough=.7,vary=.12,chipw=36,seed=31,moss=.35),
'dun_floor2':lambda:stone('dun_floor2',cob,2,8,2,False,.7,rough=.8,seed=51,chipw=30),
'dun_pillar':lambda:stone('dun_pillar',tile,2,8,2.5,True,.5,rough=.8,vary=.12,seed=71,chipw=36),
'dun_trim':lambda:stone('dun_trim',big2,3,12,3,True,.55,rough=.7,seed=91,moss=.15),
'dun_wall2':lambda:stone('dun_wall2',wall2,5,16,6,True,.3,rough=1.5,relief=1.2,vary=.15,chipw=70,seed=111,moss=.4,keep=1.0),
'cav_wall':lambda:rock('cav_wall',True,'e1_cav_wall',131),
'cav_floor':lambda:gravel('cav_floor','e1_cav_floor',151),
'tec_wall':lambda:plate('tec_wall','e1_tec_wall',171,True,[(0,0,64,64)],[(x,y) for x in (8.5,56) for y in (8,24,40,56)],rust=.45),
'tec_trim':lambda:plate('tec_trim','e1_tec_trim',191,True,[(0,0,64,64)],[(x,y) for x in (8,56) for y in (8,24,40,56)],rust=.3,grime=.75),
'tec_pillar':lambda:plate('tec_pillar','e1_tec_pillar',211,True,[(0,0,64,128)],[(x,8+16*y) for x in (8,56) for y in range(8)],rust=.3,grime=.75),
'tec_floor2':lambda:plate('tec_floor2','e1_tec_floor2',231,False,[(0,0,64,64)],[(x,y) for x in (8,23.5,39.5,55) for y in (7,55)]+[(x,y) for x in (8,55) for y in (23,39)],rad=9,rust=.12,shine=.8,grime=.7),
'tec_floor':lambda:hexes('tec_floor','e1_tec_floor',251),
'tec_metal':lambda:carved('tec_metal','e1_tec_metal',271,True,1.2,.6),
'tec_door':lambda:carved('tec_door','e1_tec_door',291,True),'tec_doorx':lambda:carved('tec_doorx','e1_tec_doorx',311,True),
'tec_comp':lambda:carved('tec_comp','e1_tec_comp',331,True),'tec_crate':lambda:carved('tec_crate','e1_tec_crate',351,True),
'tec_cratet':lambda:carved('tec_cratet','e1_tec_cratet',371,False),'qdc_metal':lambda:carved('qdc_metal','e1_qdc_metal',391,True,1.5,.5),
'qdc_grate':lambda:carved('qdc_grate','e1_qdc_grate',411,True,2.4,.5),'cav_crack':lambda:rock('cav_crack',True,'e1_cav_crack',431),
}
for n in (ONLY or J):
    t=J[n]()
    if n in ('dun_wall2','cav_wall'): Image.fromarray(t.lit).save(f'{OUT}/{n}_top.tga')
