"""Sharper stone and metal, from the textures QDC has: the same layout, blotches and
colours, with real depth. Writes name.tga (colour) and name_norm.tga (r,g: lean, b: shine,
a: height), 8 grains a unit."""
import numpy as np, sys
from PIL import Image, ImageDraw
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
def mix(a,b,k): return a+(b-a)*k[...,None]
class Tex:
    def __init__(s,name,src,seed):
        o=np.asarray(Image.open(f'{TX}/{src}.png').convert('RGB')).astype(float)/255
        s.name=name; s.seed=seed; s.o=o; s.h,s.w=o.shape[0]*U,o.shape[1]*U
        s.fy=(np.fft.fftfreq(s.h)*s.h/(s.h/1024))[:,None]; s.fx=(np.fft.fftfreq(s.w)*s.w/(s.w/1024))[None]
        s.r=rng(seed+9); s.n=0
        s.yy,s.xx=np.mgrid[0:s.h,0:s.w].astype(float)
        s.lin=o**2.2; s.dark=.86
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
        dirt=np.clip(.68*st+.6*blot+.95*low,0,1)*min(grime*1.1,1.25)
        if wall:                                              # and runs down the walls
            run=ss(.5,2.0,s.fbm(3,160,1.0,sy=9)+.5*s.fbm(1,6,1.2)); dirt=np.clip(dirt+.75*run*grime*smear,0,1)
        grit=1+.22*s.fbm(90,420,.7)
        filth=np.array([.020,.0155,.0095])*grit[...,None]
        grey=col.mean(-1,keepdims=True); col=grey+(col-grey)*sat
        dirt=np.clip(dirt,0,1); col=mix(col,filth*.62,.80*dirt)
        ao=1.0
        for sg,a in ((3,.6),(9,.5),(26,.25)): ao=ao*np.clip(1-a*np.maximum(W(h,sg)-h,0),.15,1)
        edge=np.clip(h-W(h,5),0,.6)
        col=col*ao[...,None]*(1+1.0*edge*(1-.5*dirt))[...,None]
        want=(s.o**2.2).mean(); col=col*(want*s.dark/col.mean())
        a=np.clip(col,0,1)**(1/2.2)*255
        near=PAL[PT.query(a*[1.0,1.15,.8],workers=4)[1]]      # Quake's own browns
        a=a*.55+near*.45
        gl=np.clip(gl*(1-.85*dirt),0,1)
        gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*U*.8; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5*U*.8
        l=np.sqrt(gx*gx+gy*gy+1)
        hh=np.clip((h-np.percentile(h,99.7))/(3.4*8/U)+1,0,1)       # 0 to 1 = the 3.4 units the shader sinks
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
def stone(name,rects,gap,rnd,wob,wall,shine=.35,rough=1.0,relief=1.0,vary=.2,chipw=50,src=None,seed=1,moss=.3,keep=.85,grime=1.2,dark=.86):
    t=Tex(name,src or 'e2_'+name,seed); t.dark=dark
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
def hexes(name,src,seed):
    t=Tex(name,src,seed); old=t.up(t.lin,.7); lum=t.up(t.lin.mean(-1),.75); b,c,a=t.fbm(12,90,1.3),t.fbm(90,420,.9),t.fbm(1,10)
    e=W(ss(.115,.2,W(lum,4)/np.percentile(lum,97)),2); ru=ss(.5,1.4,t.fbm(2,60,1.35)+.2*c)
    h=2.6*W(e,4)+1.3*W(lum/lum.max(),10)-ru*(.4+.1*c)*e+.1*b
    col=old*np.clip(1+.15*b+.15*c,.3,2)[...,None]*(1-.4*ru)[...,None]*(.25+.75*e)[...,None]+np.array([.05,.021,.009])*(ru*.6)[...,None]
    t.finish(h,col,.75*e*(1-.8*ru),False,.8); return t
def carved(name,src,seed,wall,depth=2.4,shine=.3,rust=.6,grime=1.1):
    """everything with a shape of its own: doors, crates, machines"""
    t=Tex(name,src,seed); old=t.up(t.lin,.55); g=t.o.mean(-1); lum=t.up(g,.6); b,c=t.fbm(12,90,1.3),t.fbm(90,420,.9)
    s=lum/(np.percentile(lum,96)+1e-4); ru=ss(.4,1.4,t.fbm(2,60,1.35)+.2*c)*rust
    h=depth*W(ss(.12,.85,s),2.5)+.12*b+.05*c-.4*ru
    col=old*np.clip(1+.15*b+.17*c,.3,2)[...,None]*(1-.4*ru)[...,None]+np.array([.05,.021,.009])*ru[...,None]*.6
    t.finish(h,col,shine*(1-.8*ru)*ss(.1,.5,s),wall,grime); return t
def plate(name,src,seed,wall,panels,at=(),rad=14,gap=4,shine=.45,rust=.5,grime=1.0,dents=1.0,rnd=7,dark=.78):
    """iron plates, bolted on and left to rust for a few hundred years"""
    t=Tex(name,src,seed); t.dark=dark; d,i,lx,ly=t.rects(panels,gap,rnd,2.2); k=len(panels)
    old=t.up(t.lin,1.0); soft=t.up(t.lin,4)
    a,b,c=t.fbm(1,9,1.6),t.fbm(12,90,1.3),t.fbm(90,420,.9)
    e=ss(0,rnd,d); lip=ss(rnd*.5,rnd*1.5,d)*(1-ss(rnd*3.0,rnd*4.2,d))
    ring=np.zeros_like(a); knob=ring.copy(); run=ring.copy()
    for x,y in at:
        dx=(t.xx-x*U+t.w/2)%t.w-t.w/2; dy=(t.yy-y*U+t.h/2)%t.h-t.h/2; r=np.hypot(dx,dy)
        ring=np.maximum(ring,1-ss(rad,rad*2.6,r)); knob=np.maximum(knob,ss(rad,rad*.72,r))
        ln=t.r.uniform(70,190)                               # what has run down from the bolts
        if wall: run=np.maximum(run,(1-ss(rad*.35,rad,np.abs(dx+4*b+6*np.sin(dy/60+x))))*ss(0,8,dy)*(1-ss(ln*.3,ln,dy)))
    f=t.fbm(3,46,1.45)+.30*t.fbm(40,300,1.0)
    paint=ss(-.12,.12,f+1.25-2.1*rust-.6*lip-.5*ring)         # the paint that is left, with a hard edge
    pit=ss(.4,1.5,t.fbm(30,220,1.1))*(1-paint)
    deep=ss(.5,1.3,t.fbm(4,60,1.3)+.3*c)*(1-paint)            # rusted black
    scr=ss(2.1,3.0,np.abs(t.fbm(8,420,.9,sx=.12,sy=1.0)))*paint
    dent=np.zeros_like(a)
    for q in range(int(5*dents*t.h*t.w/512**2)):
        x,y,rr=t.r.uniform(0,t.w),t.r.uniform(0,t.h),t.r.uniform(18,55)
        r=np.hypot((t.xx-x+t.w/2)%t.w-t.w/2,((t.yy-y+t.h/2)%t.h-t.h/2)*t.r.uniform(.8,1.8)); dent-=1.1*(rr/55)*np.exp(-(r/rr)**2)
    h=e*2.6+lip*.55+e*(.34*a*dents+t.r.uniform(-.3,.3,k)[i])+dent*e+e*(.28*paint-.55*pit-.22*deep+(1-paint)*(.12*b+.12*c))-.15*scr
    h=bolts(t,h,at,rad)
    base=soft.mean((0,1)); isred=base[0]>1.9*base[2]
    iron=(old*.6+soft*.5)*np.clip(1+.16*b+.12*c,.3,2)[...,None]
    r1=np.array([.085,.036,.016]) if isred else np.array([.078,.031,.011]); r2=np.array([.030,.014,.008])
    ro=(r1*(1-deep[...,None])+r2*deep[...,None])*np.clip(1+.38*b+.38*c,.15,2.4)[...,None]
    col=mix(iron,ro,1-paint); col=mix(col,np.array([.060,.022,.007])*(1+.3*c)[...,None],.62*run)
    soot=ss(.3,1.5,t.fbm(1,5,1.5)+.3*b)                       # and what fires and oil left
    col=mix(col,np.array([.007,.006,.005]),.68*soot)
    col=col*(1+.8*scr+.55*knob*(1-soot)-.55*(ring*(1-knob)))[...,None]*(e*.94+.06)[...,None]
    t.finish(h,col,shine*e*paint*(1-.8*soot)*np.clip(.7+.2*a,0,1)+.12*scr,wall,grime*.75,.8,1.05); return t

def cobble(name,src,seed,count,grime=1.0,shine=.4,moss=.25,wall=False):
    """round stones set in mud"""
    t=Tex(name,src,seed); t.dark=.5; n=count*t.h*t.w/1024**2; c=max(4,round((n*t.w/t.h)**.5)); r=max(4,round(n/c)); r+=r%2
    p=np.array([((x+(.5 if y%2 else 0)+t.r.uniform(-.36,.36))/c%1,(y+.5+t.r.uniform(-.36,.36))/r%1) for y in range(r) for x in range(c)])*[t.w,t.h]
    a,b,q=t.fbm(4,40),t.fbm(20,160,1.3),t.fbm(120,420,1.0)
    d,i=cKDTree(p%[t.w,t.h],boxsize=[t.w,t.h]).query(np.stack([(t.xx+a*5+b*1.5)%t.w,(t.yy+np.roll(a,333)*5+b*1.5)%t.h],-1),k=2,workers=4)
    f=d[...,1]-d[...,0]; k=len(p); i=i[...,0]; size=t.w/c
    gone=(t.r.uniform(0,1,k)<.012)[i]                         # some are missing
    e=ss(size*.05,size*.42,f)**.6*(1-gone)
    h=e*(2.5+.8*t.r.uniform(-.5,.5,k)[i])+e*(.16*b+.07*q-.4*ss(1.2,2.4,t.fbm(40,200,1.2)))+(1-e)*(.12*q+.12*b)
    soft=t.up(t.lin,5); mean=soft.mean((0,1))/soft.mean()*np.percentile(t.lin,80); hue=t.r.uniform(-.10,.10,k)[i]
    col=mean*np.stack([1+hue,np.ones_like(hue),1-hue],-1)*t.r.uniform(.45,1.25,k)[i][...,None]*np.clip(1+.16*b+.18*q,.3,2)[...,None]
    m=moss*ss(.4,1.5,t.fbm(2,20,1.4)+.8*(1-e)); col=mix(col,np.array([.035,.045,.012])*(1+.4*q)[...,None],m)
    mud=ss(.5,1.3,t.fbm(1,10,1.5)+.25*b)*.8                    # trodden mud lies over whole patches
    col=mix(np.array([.018,.013,.008])*(1+.3*q)[...,None],col,ss(.05,.35,e)); col=mix(col,np.array([.030,.021,.012])*(1+.3*b+.3*q)[...,None],mud); h=h+mud*.9*(1-e)
    t.finish(h,col,shine*e*np.clip(.6+.2*a,0,1),wall,grime,.7); return t

def scatter(t,n,where,shape,lo,hi):
    """draws n leaves or blades of grass; gives back height, tone and what is covered"""
    H=Image.new('F',(t.w,t.h),0); T=Image.new('F',(t.w,t.h),0); dh,dt=ImageDraw.Draw(H),ImageDraw.Draw(T)
    xs,ys=t.r.uniform(0,t.w,n*3),t.r.uniform(0,t.h,n*3); ok=where[ys.astype(int),xs.astype(int)]>t.r.uniform(0,1,n*3)
    for x,y in list(zip(xs[ok],ys[ok]))[:n]:
        L=t.r.uniform(lo,hi)*U/8; tn=t.r.uniform(.25,1); hh=t.r.uniform(.5,1); bend=np.sin(x)
        if shape=='leaf':
            P=[(-1,0),(-.45,.36),(.2,.42),(1,0),(.2,-.42),(-.45,-.36)]; an=t.r.uniform(0,2*np.pi)
        else:
            P=[(0,.10),(.6,.07+.12*bend),(1,.22*bend),(.6,-.05+.12*bend),(0,-.10)]; an=-np.pi/2+t.r.uniform(-1.2,1.2)
        co,si=np.cos(an)*L,np.sin(an)*L
        for ox in ((0,) if L<x<t.w-L else (0,t.w,-t.w)):
            for oy in ((0,) if L<y<t.h-L else (0,t.h,-t.h)):
                pts=[(x+ox+u*co-v*si,y+oy+u*si+v*co) for u,v in P]; dh.polygon(pts,fill=hh); dt.polygon(pts,fill=tn)
                if shape=='leaf': dt.line([pts[0],pts[3]],fill=tn*.45,width=max(1,U//6))
    hm,tm=np.array(H),np.array(T); hm=W(hm,.8); return hm,tm,(tm>0)*(hm>.2)*1.0

def earth(name,src,seed,leaves=0,grass=0,stones=.6,wet=.3,grime=.8,dark=.9):
    """mud, with leaves, grass and stones in it; the old picture says what grows where"""
    t=Tex(name,src,seed); t.dark=dark; old=t.up(t.lin,1.6); soft=t.up(t.lin,5); q=(t.h*t.w)/1024**2*(8/U)**2; lit=(t.lin.mean()/.018)**.5
    a,b,c=t.fbm(1,9,1.7),t.fbm(12,110,1.5),t.fbm(120,420,.9)
    c0,c1,_=t.voronoi(int(60*q),18); cr=(1-ss(1,8,c1-c0))*ss(.2,1.2,t.fbm(1,5,1.4)); h=.8*a+.30*b+.06*c-.9*cr
    col=(old*.7+soft*.35)*np.clip(1+.32*a+.12*b+.14*c,.3,2)[...,None]*(1-.55*cr)[...,None]
    thick=ss(-.2,1.3,t.fbm(1,7,1.4))
    for n,size,cov in ((110,40,.30*stones),(420,20,.30*stones),(1300,10,.24*stones)):
        d0,d1,i=t.voronoi(int(n*q),7); k=i.max()+1
        near=np.bincount(i.ravel(),thick.ravel(),k)/np.maximum(np.bincount(i.ravel(),minlength=k),1)
        here=(t.r.uniform(0,1,k)<cov*2*near)[i]; rad=(size*U/8*t.r.uniform(.6,1.15,k))[i]; d=d0+3*b*size/30
        m=ss(rad,rad*.7,d)*ss(1,6,d1-d0)*here; h=h*(1-.5*m)+m*(size/16-.5*(d/np.maximum(rad,1))**2+.08*b)
        col=mix(col,soft.mean(-1,keepdims=True)*np.array([1.25,1.12,.95])*(t.r.uniform(.9,2.0,k)[i]*(1+.14*c))[...,None],m)
    if grass:
        w=t.up(np.clip((t.lin[...,1]-t.lin[...,0]*.80)/(t.lin.mean()+1e-6)*3,0,1),2); w=np.clip(w*ss(-1,.6,b+a)*1.3,0,1)
        yellow=(t.fbm(2,30)>.7)[...,None]
        for r in range(3):
            hm,tm,on=scatter(t,int(grass*q/3),w,'blade',22,52)
            g=np.where(yellow,np.array([.085,.062,.020]),np.array([.050,.058,.014])*(.6+.33*r))
            col=mix(col,g*(.35+1.1*tm)[...,None]*lit,on); h=h+on*(.35+.45*hm)
    if leaves:
        L=np.array([(.10,.045,.012),(.055,.030,.012),(.085,.060,.016),(.035,.022,.012)]); w=ss(-1.2,1.2,t.fbm(1,10,1.4))
        for r in range(4):
            hm,tm,on=scatter(t,int(leaves*q/4),w,'leaf',11,24)
            col=mix(col,L[r]*((.35+1.0*tm)*np.clip(1+.2*c,.4,2))[...,None]*lit,on); h=h+on*(.25+.45*hm)
    pud=ss(.9,1.7,-a+.15*b)
    t.finish(h,col*(1-.35*pud*wet)[...,None],.04+.8*wet*pud,False,grime,sat=.95); return t

def wood(name,src,seed,boards=None,along='x',nails=True,grime=1.0,shape=2.0,shine=.15,wall=True,strand=0,dark=.84):
    """old wood: boards if given, else the shape comes from the old picture. strand: thatch, shingles"""
    t=Tex(name,src,seed); t.dark=dark; old=t.up(t.lin,.7); soft=t.up(t.lin,3); up=along=='y'
    g1=t.fbm(4,420,1.0,sx=1 if up else 9,sy=9 if up else 1); g2=t.fbm(20,420,.7,sx=1 if up else 14,sy=14 if up else 1)
    b,c=t.fbm(3,40),t.fbm(120,420,.9); split=ss(1.3,2.3,g1+.25*b)
    if boards:
        d,i,lx,ly=t.rects(boards,1.5,4,1.2); k=len(boards); e=ss(0,5,d); r=t.r
        lay=r.uniform(-.7,.7,k)[i]+.9*(lx if up else ly)*r.uniform(-1,1,k)[i]
        h=e*(2.4+lay)*.9; col=(old*.45+soft*.6)*r.uniform(.55,1.35,k)[i][...,None]
    else:
        L=t.up(t.o.mean(-1),.6); e=ss(.45,1.10,L/(W(L,60)+1e-4)); h=e*shape*1.1; col=old*1.05
    h=h+e*(.20*g1+.10*g2-.9*split)+strand*(.35*g1+.3*g2)
    col=col*np.clip(1+.26*g1+.20*g2+.08*c,.2,2.2)[...,None]*(1-.65*split)[...,None]*(.12+.88*e)[...,None]
    if boards and nails:
        for x,y,w,hh in boards:
            for px,py in (((x+w/2,y+3),(x+w/2,y+hh-3)) if up else ((x+3,y+hh/2),(x+w-3,y+hh/2))):
                r0=np.hypot((t.xx-px*U+t.w/2)%t.w-t.w/2,(t.yy-py*U+t.h/2)%t.h-t.h/2); kb=ss(7,4,r0); h=h+.4*kb
                col=col*(1-.6*ss(22,5,r0))[...,None]+np.array([.05,.035,.025])*kb[...,None]
    t.finish(h,col,shine*e,wall,grime,.8); return t

def timber(name,src,seed):
    """a house wall: dirty plaster between beams"""
    t=Tex(name,src,seed); t.dark=.62; L=t.up(t.lin.mean(-1),.55); pl=ss(.42,.58,L/np.percentile(L,85)); pl=W(ss(.3,.7,pl+.10*t.fbm(20,160)),1.5)
    b,c=t.fbm(3,50),t.fbm(100,420,.9); g1=t.fbm(4,420,1.0,sx=1,sy=9); c0,c1,i=t.voronoi(40,22); q=ss(-.2,1,t.fbm(1,6,1.4))
    cr=(1-ss(1,6,c1-c0))*q*pl; off=(t.r.uniform(0,1,i.max()+1)<.16)[i]*pl*ss(2,6,c1-c0)*q     # fallen off: laths behind
    h=(1-pl)*(3.0+.25*g1+.1*c)+pl*(1.6+.14*b+.05*c-1.0*off-.7*cr)
    beam=np.array([.030,.020,.011])*np.clip(1+.35*g1+.2*c,.2,2)[...,None]; plas=np.array([.150,.125,.092])*np.clip(1+.14*b+.10*c,.3,2)[...,None]
    mud=np.array([.045,.030,.018])*np.clip(1+.4*t.fbm(10,200,1.0,sx=9,sy=1),.2,2)[...,None]
    col=mix(beam,mix(plas,mud,off)*(1-.6*cr)[...,None],pl)
    t.finish(h,col,.06+0*b,True,1.1,1.3); return t

def mossrock(name,src,seed,count=22,moss=.7,wall=True,grime=.9):
    """boulders, broken and grown over"""
    t=Tex(name,src,seed); d0,d1,i=t.voronoi(count,13); k=i.max()+1; soft=t.up(t.lin,3); r=t.r
    a,b,c=t.fbm(3,30),t.fbm(20,160,1.3),t.fbm(120,420,1.0); e=ss(0,34,d1-d0)
    q0,q1,j=t.voronoi(count*9,12); fac=r.uniform(-.5,.5,j.max()+1)[j]*ss(0,8,q1-q0)
    h=e*(2.6+.6*r.uniform(-1,1,k)[i])+.5*a*e+.45*fac+.16*b+.06*c-.3*(1-ss(0,6,q1-q0))*e
    col=(soft*.5+soft.mean(-1,keepdims=True)*np.array([1.05,1.0,.93])*.6)*(np.clip(1+.22*fac+.16*b+.18*c,.3,2)*r.uniform(.75,1.25,k)[i]*(.25+.75*e))[...,None]
    m=moss*ss(.2,1.3,t.fbm(2,26,1.3)+.7*(1-e)); h=h+m*.35*(1+.4*c); col=mix(col,np.array([.030,.045,.014])*(1+.5*c)[...,None],m)
    t.finish(h,col,.22*e*(1-m),wall,grime); return t

brick=[(x+(32 if r%2 else 0),r*32,64,32) for r in range(4) for x in (0,64)]
tile=[(x*32,y*32,32,32) for y in range(4) for x in range(4)]
cob=[(0,0,16,32),(16,0,16,32),(32,0,32,16),(32,16,32,16),(0,32,32,16),(0,48,32,16),(32,32,16,32),(48,32,16,32)]
big2=[(x*64,y*64,64,64) for y in range(2) for x in range(2)]
wall2=[(x+(64 if r%2 else 0),r*64,128,64) for r in range(4) for x in (0,128)]
planks=[(0,0,60,16),(60,0,68,16),(0,16,92,16),(92,16,36,16),(0,32,25,16),(25,32,103,16),(0,48,110,16),(110,48,18,16),(0,64,78,16),(78,64,50,16),(0,80,128,16),(0,96,41,16),(41,96,87,16),(0,112,100,16),(100,112,28,16)]
def at(u,f):
    global U
    keep=U; U=u; t=f(); U=keep; return t
N=lambda f,n,*a,**k:f(n,'v_'+n,*a,**k)
M=lambda f,n,*a,**k:f(n,'w_'+n,*a,**k)
J={
'vil_path':lambda:N(cobble,'vil_path',501,120,1.2,moss=.45,shine=.5),
'vil_rock':lambda:N(mossrock,'vil_rock',511,30,.45),'vil_rock2':lambda:N(mossrock,'vil_rock2',513,30,.3),
'vil_castle':lambda:stone('vil_castle',brick,6,16,6,True,.3,relief=1.35,vary=.25,chipw=70,src='v_vil_castle',seed=521,moss=.4,grime=1.2),
'vil_block':lambda:stone('vil_block',brick,4,13,4,True,.3,relief=1.1,vary=.25,chipw=60,src='v_vil_block',seed=531,moss=.45,grime=1.3,dark=.55),
'vil_beam':lambda:N(wood,'vil_beam',541,[(x*32,0,32,128) for x in range(4)],'y',False),
'mar_plank':lambda:N(wood,'mar_plank',551,planks,'x'),
'vil_roof':lambda:N(wood,'vil_roof',561,None,'y',shape=2.6,strand=.5),'vil_roof2':lambda:N(wood,'vil_roof2',571,None,'y',shape=2.6,strand=.5),
'vil_thatch':lambda:N(wood,'vil_thatch',581,None,'y',shape=1.6,strand=1.2,dark=.36),
'crate_a':lambda:N(wood,'crate_a',591,None,'y',shape=1.6),'crate_b':lambda:N(wood,'crate_b',601,None,'y',shape=1.6),'crate_c':lambda:N(wood,'crate_c',611,None,'x',shape=1.6),
'vil_door':lambda:N(wood,'vil_door',621,None,'y'),'vil_timber':lambda:N(timber,'vil_timber',631),
'vil_grass':lambda:N(earth,'vil_grass',641,dark=1.05,leaves=260,grass=2600,stones=.5,wet=.5),
'vil_moss':lambda:N(earth,'vil_moss',651,dark=1.05,leaves=200,grass=3600,stones=.3),
'vil_dirt':lambda:at(4,lambda:N(earth,'vil_dirt',661,leaves=60,stones=.8,wet=.8)),
'wod_floor':lambda:M(earth,'wod_floor',671,leaves=1500,stones=.4,wet=.5),
'wod_floor2':lambda:M(earth,'wod_floor2',681,leaves=1100,grass=900,stones=.5,wet=.4),
'wod_mud':lambda:M(earth,'wod_mud',691,leaves=450,stones=.7,wet=1.0),
'wod_ash':lambda:M(earth,'wod_ash',701,leaves=120,stones=.9,wet=.2),
'wod_rock':lambda:M(mossrock,'wod_rock',711,16,.8),
'wod_bank':lambda:M(carved,'wod_bank',721,True,3.0,.12,0,.8),
'mar_shingle':lambda:M(carved,'mar_shingle',731,True,2.2,.2,0,1.0),
'dun_wall':lambda:stone('dun_wall',brick,6,16,6,True,.35,relief=1.35,vary=.25,chipw=70,seed=11),
'dun_floor':lambda:stone('dun_floor',tile,2,8,2.5,False,.75,rough=.7,vary=.12,chipw=36,seed=31,moss=.35),
'dun_floor2':lambda:stone('dun_floor2',cob,2,8,2,False,.7,rough=.8,seed=51,chipw=30),
'dun_pillar':lambda:stone('dun_pillar',tile,2,8,2.5,True,.5,rough=.8,vary=.12,seed=71,chipw=36),
'dun_trim':lambda:stone('dun_trim',big2,3,12,3,True,.55,rough=.7,seed=91,moss=.15),
'dun_wall2':lambda:stone('dun_wall2',wall2,5,16,6,True,.3,rough=1.5,relief=1.2,vary=.15,chipw=70,seed=111,moss=.4,keep=1.0),
'cav_wall':lambda:rock('cav_wall',True,'e1_cav_wall',131),
'cav_floor':lambda:gravel('cav_floor','e1_cav_floor',151),
'tec_wall':lambda:plate('tec_wall','e1_tec_wall',171,True,[(0,0,64,64)],[(x,y) for x in (8.5,56) for y in (8,24,40,56)],rust=.62),
'tec_trim':lambda:plate('tec_trim','e1_tec_trim',191,True,[(0,0,64,64)],[(x,y) for x in (8,56) for y in (8,24,40,56)],rust=.5),
'tec_pillar':lambda:plate('tec_pillar','e1_tec_pillar',211,True,[(0,0,64,128)],[(x,8+16*y) for x in (8,56) for y in range(8)],rust=.5),
'tec_floor2':lambda:plate('tec_floor2','e1_tec_floor2',231,False,[(0,0,64,64)],[(x,y) for x in (8,23.5,39.5,55) for y in (7,55)]+[(x,y) for x in (8,55) for y in (23,39)],rad=9,rust=.38,dark=1.25),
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
