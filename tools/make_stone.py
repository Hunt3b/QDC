"""QDC's textures painted again, larger: four grains a unit, over the pictures the game has.
Bold shapes, few tones, Quake's own palette, slime and rust. No photographs, no fine noise.
paint.py <out> <old textures> [names]   writes name.tga (colour) and name_norm.tga
(r,g: which way it leans, b: shine, a: height)"""
import sys, numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, uniform_filter, zoom
U=4; OUT,TX=sys.argv[1:3]; ONLY=sys.argv[3:]
P=np.frombuffer(open('/home/user/qdc/tools/palette.lmp','rb').read(),np.uint8).reshape(16,16,3).astype(float)
PAL=np.concatenate([P[r] for r in (0,1,2,3,4,5,6,7,10,11,12,14)]); K=np.array([1.0,1.1,.9]); PT=cKDTree(PAL*K)
BAY=(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])+.5)/16-.5
W=lambda a,s:gaussian_filter(a,s,mode='wrap')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,k): return a+(b-a)*(k[...,None] if np.ndim(k)==2 else k)
def tones(x,n): return np.round(x*n)/n                    # few tones, as with a brush
SLIME=[np.array(c)/255. for c in ((20,24,9),(31,37,13),(43,51,18),(58,66,25))]
RUST=[np.array(c)/255. for c in ((28,15,8),(52,26,12),(78,38,17),(104,56,26))]
SOOT=[np.array(c)/255. for c in ((9,8,5),(16,14,9),(26,23,14),(36,31,19))]
class T:
    def __init__(s,name,src,seed):
        s.name=name; s.r=np.random.default_rng(seed); s.n=seed*50
        s.o=np.asarray(Image.open(f'{TX}/{src}.png').convert('RGB')).astype(float)/255
        s.h,s.w=s.o.shape[0]*U,s.o.shape[1]*U; s.yy,s.xx=np.mgrid[0:s.h,0:s.w].astype(float)
        s.fy=np.fft.fftfreq(s.h)[:,None]*512; s.fx=np.fft.fftfreq(s.w)[None]*512       # to 128 units
    def f(s,lo,hi,p=1.5,sx=1,sy=1):
        s.n+=1; r=np.hypot(s.fy*sy,s.fx*sx); r[0,0]=1
        n=np.fft.ifft2(np.fft.fft2(np.random.default_rng(s.n).standard_normal((s.h,s.w)))*r**-p*((r>=lo)&(r<=hi))).real; return n/(n.std()+1e-9)
    def big(s,a=None,sig=.45):
        a=s.o if a is None else a
        g=lambda c:zoom(gaussian_filter(c,sig,mode='wrap'),U,order=3,mode='grid-wrap',grid_mode=True)
        return np.clip(np.stack([g(a[...,i]) for i in range(3)],-1),0,1) if a.ndim==3 else np.clip(g(a),0,1)
def brush(a,r=4):
    """Kuwahara: each grain takes the calmest corner round it, so flecks turn into strokes"""
    l=a.mean(-1); m=lambda x,oy,ox:np.roll(uniform_filter(x,r+1,mode='wrap'),(oy,ox),(0,1)); h=r//2; best=None
    for oy in(-h,h):
        for ox in(-h,h):
            v=m(l*l,oy,ox)-m(l,oy,ox)**2; c=np.stack([m(a[...,i],oy,ox) for i in range(3)],-1)
            if best is None: best,out=v,c
            else: k=v<best; best=np.where(k,v,best); out=np.where(k[...,None],c,out)
    return out
def rects(t,R,gap,rnd,wob):
    xx=t.xx+t.f(3,22)*wob; yy=t.yy+t.f(3,22)*wob; best=np.full((t.h,t.w),-1e9); idn=np.zeros((t.h,t.w),int)
    for i,(x,y,w,h) in enumerate(R):
        x,y,w,h=[v*U for v in(x,y,w,h)]; dx=(xx-x-w/2+t.w/2)%t.w-t.w/2; dy=(yy-y-h/2+t.h/2)%t.h-t.h/2
        qx,qy=np.abs(dx)-(w/2-gap-rnd),np.abs(dy)-(h/2-gap-rnd)
        d=rnd-(np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)); m=d>best; best[m]=d[m]; idn[m]=i
    return best,idn
def blobs(t,where,cols,amt,lo=3,hi=30):
    """grime in hard-edged patches of three or four tones; returns (colour, cover)"""
    n=t.f(lo,hi,1.4)+where; c=np.zeros((t.h,t.w,3)); on=n>amt
    for i,th in enumerate((amt,amt+.35,amt+.8,amt+1.35)):
        c[n>th]=cols[i] if i<len(cols) else cols[-1]
    return c,on*1.0,n-amt
def drips(t,n,ys,lo=8,hi=44,wide=3.0):
    """runs down the wall: thick at the top, thin at the end, a drop below"""
    M=Image.new('F',(t.w,t.h),0); d=ImageDraw.Draw(M)
    for q in range(n):
        x=t.r.uniform(0,t.w); y=(ys[t.r.integers(len(ys))] if len(ys) else t.r.uniform(0,t.h/U))*U; L=t.r.uniform(lo,hi)*U; w=t.r.uniform(.5,1)*wide*U/2; v=t.r.uniform(.4,1)
        for ox in(0,t.w,-t.w):
            for oy in(0,-t.h):
                X,Y=x+ox,y+oy; d.polygon([(X-w,Y),(X+w,Y),(X+w*.5,Y+L*.35),(X+w*.3,Y+L),(X-w*.3,Y+L),(X-w*.45,Y+L*.4)],fill=v); d.ellipse([X-w*.5,Y+L-w*.6,X+w*.5,Y+L+w*.8],fill=v)
    return np.array(M)
def crack(t,n,R=None):
    M=Image.new('F',(t.w,t.h),0); d=ImageDraw.Draw(M)
    for q in range(n):
        x,y=t.r.uniform(0,t.w),t.r.uniform(0,t.h); a=t.r.uniform(0,6.28); w=t.r.uniform(2,4)
        for k in range(t.r.integers(4,9)):
            a+=t.r.normal(0,.7); L=t.r.uniform(6,18); X,Y=x+np.cos(a)*L,y+np.sin(a)*L
            for ox in(0,t.w,-t.w):
                for oy in(0,t.h,-t.h): d.line([x+ox,y+oy,X+ox,Y+oy],fill=1,width=max(1,int(round(w))))
            x,y=X,Y; w*=.82
    return np.array(M)
def finish(t,col,h,gl,bright=1.0,sat=1.25,green=0.0,light=.55,dither=11,deep=3.4):
    """painted light from above left, then Quake's palette"""
    s=W(h,1.1); gx=(np.roll(s,-1,1)-np.roll(s,1,1))*.5*U; gy=(np.roll(s,-1,0)-np.roll(s,1,0))*.5*U
    lit=tones(np.clip(.60*gx+.80*gy,-1,1),4); hollow=tones(np.clip(W(h,7)-h,0,1.6)/1.6,4)
    col=np.clip(col,0,1)*(1+light*np.clip(lit,-1,1)*np.where(lit>0,1.15,.8))[...,None]*(1-.55*hollow)[...,None]
    want=t.o.mean(); g=col.mean(-1,keepdims=True); col=g+(col-g)*sat
    col=col*np.array([1-.10*green,1+.10*green,1-.22*green]); col=np.clip(col,0,1); col=np.clip(col*want*bright/(col.mean()+1e-6),0,1)
    a=col*255; b=np.tile(BAY,(t.h//4+1,t.w//4+1))[:t.h,:t.w,None]*dither; q=PAL[PT.query(np.clip(a+b,0,255)*K,workers=2)[1]]
    a=a*.25+q*.75; l=np.sqrt(gx*gx*.8+gy*gy*.8+1); hh=np.clip((h-np.percentile(h,99.5))/deep+1,0,1)
    B=np.dstack([-gx*.9/l*.5+.5,-gy*.9/l*.5+.5,np.clip(W(gl*1.0,1),0,1),W(hh,.8)])
    Image.fromarray((np.clip(a,0,255)+.5).astype('uint8')).save(f'{OUT}/{t.name}.tga'); Image.fromarray((np.clip(B,0,1)*255+.5).astype('uint8')).save(f'{OUT}/{t.name}_norm.tga')
    t.top=np.clip(a,0,255).astype('uint8')
    s_=lambda x:((x.max(-1)-x.min(-1))/(x.max(-1)+8)).mean(); print('%-11s light %3.0f was %3.0f  colour %.2f was %.2f'%(t.name,a.mean(),t.o.mean()*255,s_(a),s_(t.o*255)),flush=True)
def lay(col,c,k,thick=.55):
    l=col.mean(-1); l=np.clip(l/(W(l,12)+.02),.35,1.8); return mix(col,c*(thick+(1-thick)*l)[...,None]*1.05+col*.12,k)
def grime(t,col,h,gl,wall,slime=1.0,rust=0.0,soot=1.0,joint=None,seams=()):
    low=ss(.1,1.2,W(h,10)-h); j=low if joint is None else joint
    c,on,_=blobs(t,.9*j,SOOT,1.35-.45*soot); col=mix(col,c+col*.35,on*.8); gl=gl*(1-.6*on)
    if rust: c,on,n=blobs(t,.7*j,RUST,1.5-.8*rust,2,26); col=lay(col,c,on*.85); h=h-.35*on*ss(0,.5,n); gl=gl*(1-.7*on)
    if slime:
        c,on,n=blobs(t,1.2*j,SLIME,1.75-.55*slime); col=lay(col,c,on*.82); h=h+.4*ss(0,.8,n)*on; gl=np.maximum(gl,on*.30)
    if wall:
        if slime: d=drips(t,int(9*slime*t.w/512*t.h/512)+1,seams,6,30,4)*(.75+.25*ss(-.5,.5,t.f(10,60))); on=(d>0)*1.0; col=lay(col,np.array(SLIME)[np.clip((d*2.4).astype(int),0,2)],on*.72); h=h+.45*W(on,1.5); gl=np.maximum(gl,on*.5)
        d=drips(t,int(10*soot*t.w/512*t.h/512)+1,seams,14,60,5); col=col*(1-.5*(d>0)*d)[...,None]
        if rust: d=drips(t,int(14*rust*t.w/512*t.h/512)+1,seams,10,50,3); on=(d>0)*1.0; col=lay(col,np.array(RUST)[np.clip((d*2.6).astype(int),0,2)],on*.7)
    return col,h,gl
def base(t,vary=.10,r=4,crisp=.45):
    """the old picture, gone over with a brush: broad patches, a little of each stone's own tone"""
    a=t.big(sig=crisp)*(1+vary*tones(np.clip(t.f(4,40)/2.2,-1,1),4)+.10*t.f(30,110,1.0))[...,None]; return brush(np.clip(a,0,1),r)
def blocks(name,src,seed,R,gap=5,rnd=9,wob=3,wall=True,slime=1.0,shine=.35,hue=.12,cracks=7,relief=2.8,green=.6,bright=1.0,sat=1.3,soot=1.0,seams=()):
    t=T(name,src,seed); d,i=rects(t,R,gap,rnd,wob); k=len(R); e=ss(-1,rnd,d-4*ss(1.0,2.0,t.f(6,40))*ss(18,0,d))
    col=base(t); u=lambda a:t.r.uniform(-a,a,k)[i]
    tint=np.stack([1+u(hue),1+u(hue*.8),1+u(hue)],-1)*(1+u(.22))[...,None]; col=col*tint
    lum=W(col.mean(-1),2); lum=lum/(W(lum,24)+.02); cr=crack(t,int(cracks*t.w*t.h/512**2))*e
    h=e*(relief+u(.5))+e*.9*tones(np.clip(lum-1,-.8,.8),5)-1.1*W(cr,.8)
    rim=ss(0,rnd*.6,d)*(1-ss(rnd*.8,rnd*1.8,d)); col=col*(1+.30*rim)[...,None]; col=col*(1-.75*cr)[...,None]
    col=mix(np.array([.045,.048,.022]),col,ss(0,.55,e)); gl=shine*e*np.clip(.5+.8*(lum-.8),0,1)
    col,h,gl=grime(t,col,h,gl,wall,slime,0,soot,1-e,seams); finish(t,col,h,gl,bright,sat,green); return t
def pic(name,src,seed,wall=True,depth=2.4,slime=.6,rust=0,soot=.8,shine=.3,green=.4,bright=1.0,sat=1.25,span=22,grain=None,cracks=0,crisp=.45,lo=.45,hi=1.35,r=4,dither=11):
    """anything with a drawing of its own: its light parts stand up, its dark ones lie deep"""
    t=T(name,src,seed); col=base(t,.10,r,crisp); l=W(t.big().mean(-1),1.4); l=l/(W(l,span)+.015); e=ss(lo,hi,l); h=depth*tones(e,6)*.35+depth*e*.65
    if grain: g=t.f(8,120,.9,sx=1 if grain=='y' else 8,sy=8 if grain=='y' else 1); g=tones(np.clip(g/2,-1,1),3); h=h+.35*g*e; col=col*(1+.20*g)[...,None]
    if cracks: cr=crack(t,cracks); h=h-1.0*W(cr,.8); col=col*(1-.7*cr)[...,None]
    gl=shine*e; col,h,gl=grime(t,col,h,gl,wall,slime,rust,soot); finish(t,col,h,gl,bright,sat,green,dither=dither); return t
def iron(name,src,seed,R,at,wall=True,rad=9,rust=.7,slime=.5,bright=1.0,green=.3,sat=1.35,shine=.6,gap=2.5):
    """iron plates: a bold bright lip, fat bolts, rust in patches, everything running down"""
    t=T(name,src,seed); d,i=rects(t,R,gap,5,.9); e=ss(-1,4,d); lip=ss(3,5,d)*(1-ss(11,13,d)); col=base(t,.16)
    kn=np.zeros((t.h,t.w)); ring=kn.copy(); dome=kn.copy()
    for x,y in at:
        r=np.hypot((t.xx-x*U+t.w/2)%t.w-t.w/2,(t.yy-y*U+t.h/2)%t.h-t.h/2); kn=np.maximum(kn,ss(rad+.7,rad-.7,r)); ring=np.maximum(ring,ss(rad*1.9,rad*1.2,r)); dome=np.maximum(dome,np.sqrt(np.clip(1-(r/rad)**2,0,1)))
    dent=np.zeros_like(kn)
    for q in range(int(7*t.w*t.h/256**2)):
        x,y,q_=t.r.uniform(0,t.w),t.r.uniform(0,t.h),t.r.uniform(9,24); r=np.hypot((t.xx-x+t.w/2)%t.w-t.w/2,((t.yy-y+t.h/2)%t.h-t.h/2)*1.3); dent=np.minimum(dent,-.9*np.exp(-(r/q_)**2))
    cr=(np.abs(t.f(4,60,.8,sx=.25,sy=2))>2.5)*1.0         # scratches
    h=2.0*e+.8*lip+.35*tones(t.f(2,9)/2,4)*e+dent*e*(1-ring); gl=shine*e
    col=col*(1+.35*lip+.5*cr)[...,None]*(.15+.85*e)[...,None]
    c,on,n=blobs(t,.45*(1-ss(0,20,d))+.7*ring*(1-kn),RUST,1.45-1.0*rust,5,60); col=lay(col,c,on*.88); h=h-.45*on*e*ss(0,.4,n); gl=gl*(1-.65*on)
    col=col*(1-.65*ring*(1-kn))[...,None]; col=mix(col,(col*.4+t.o.reshape(-1,3).max(0)*.42)*np.array([1,.96,.84]),kn*.9); h=np.where(kn>.5,2.7+1.7*dome,h); gl=np.maximum(gl,kn*.7)
    if wall and at:
        D=Image.new('F',(t.w,t.h),0); q=ImageDraw.Draw(D)
        for x,y in at:
            if t.r.uniform()<.75:
                L=t.r.uniform(9,34)*U; w=rad*.75
                for oy in(0,-t.h): q.polygon([(x*U-w,y*U+rad+oy),(x*U+w,y*U+rad+oy),(x*U+w*.4,y*U+L+oy),(x*U-w*.3,y*U+L+oy)],fill=t.r.uniform(.4,1))
        D=np.array(D); on=(D>0)*(1-kn); col=lay(col,np.array(RUST)[np.clip((D*2.2).astype(int),0,2)],on*.7)
    col,h,gl=grime(t,col,h,gl,wall,slime,0,.9,1-e); finish(t,col,h,gl,bright,sat,green); return t
def ground(name,src,seed,moss=0,grass=0,leaves=0,stones=1.0,pud=.5,green=.5,bright=1.0,sat=1.3,depth=1.8):
    """earth, over the old picture: clumps of grass, single leaves and stones painted large"""
    t=T(name,src,seed); col=base(t,.16,5); l=W(t.big().mean(-1),2); l=l/(W(l,26)+.012); a=t.f(1,8,1.6); h=depth*ss(.5,1.5,l)+.6*tones(a/2,4)
    q=t.w*t.h/1024**2; mean=t.o.mean(); od=t.o[...,1]-t.o[...,0]*.86; gw=t.big(np.clip(od/(mean*.5+.01),0,1),1.5) if grass else 0
    c,on,n=blobs(t,0*a,SOOT,1.0); col=mix(col,c+col*.4,on*.7)
    if moss: c,on,n=blobs(t,-.25*a,SLIME,1.6-.7*moss,3,34); col=lay(col,c,on*.75); h=h+.25*on
    M=lambda:Image.new('F',(t.w,t.h),0)
    def put(n,poly,where=None):
        A,B=M(),M(); da,db=ImageDraw.Draw(A),ImageDraw.Draw(B)
        for k in range(n):
            x,y=t.r.uniform(0,t.w),t.r.uniform(0,t.h)
            if where is not None and where[int(y),int(x)]<t.r.uniform(): continue
            v=t.r.uniform(.2,1); pts,hi=poly(v)
            for ox in(0,t.w,-t.w) if x<60 or x>t.w-60 else(0,):
                for oy in(0,t.h,-t.h) if y<60 or y>t.h-60 else(0,): da.polygon([(x+ox+u,y+oy+w) for u,w in pts],fill=v); db.polygon([(x+ox+u,y+oy+w) for u,w in hi],fill=1)
        return np.array(A),np.array(B)
    if stones:
        def st(v):
            R=t.r.uniform(5,17); an=np.sort(t.r.uniform(0,6.28,7)); p=[(np.cos(b)*R*t.r.uniform(.75,1.1),np.sin(b)*R*.85) for b in an]; return p,[(u*.6-R*.18,w*.55-R*.25) for u,w in p]
        A,B=put(int(170*stones*q),st,ss(-.8,1,a)); on=(A>0)*1.; tone=mean*np.array([1.35,1.32,1.0])
        sh=(np.roll(on,(4,3),(0,1))>0)*(1-on); col=col*(1-.6*sh)[...,None]; col=mix(col,tone*(.7+.7*A)[...,None]*(1+.45*B)[...,None],on); h=h+on*1.3+B*.5
    if grass:
        g=[np.array(x)/255. for x in((24,30,8),(38,46,12),(54,60,18),(72,72,26))]
        for k in range(4):
            def bl(v): L=t.r.uniform(12,30); b=t.r.normal(0,.5); w=t.r.uniform(1.6,3); X,Y=np.sin(b)*L,-np.cos(b)*L; return [(-w,0),(w,0),(X*.6+w*.6,Y*.6),(X*1.1,Y)],[(0,0),(w,0),(X,Y)]
            A,B=put(int(grass*q/4),bl,np.clip(gw*1.25,0,1)); on=(A>0)*1.; f=(mean/.12)**.6; col=mix(col,(g[k]*(.7+.4*A)[...,None])*f*(1+.5*B)[...,None],on); h=h+on*.4+B*.2
    if leaves:
        g=[np.array(x)/255. for x in((38,20,9),(62,34,13),(70,54,20),(46,44,16),(80,42,17))]
        for k in range(5):
            def lf(v): L=t.r.uniform(6,12); b=t.r.uniform(0,6.28); c_,s_=np.cos(b)*L,np.sin(b)*L; R=lambda p:[(u*c_-w*s_,u*s_+w*c_) for u,w in p]; return R([(-1,0),(-.3,.45),(.5,.35),(1.1,0),(.4,-.4),(-.4,-.4)]),R([(-.9,0),(-.3,-.35),(.4,-.32),(1,0)])
            A,B=put(int(leaves*q/5),lf,ss(-1.4,1,a)); on=(A>0)*1.; f=(mean/.12)**.6; sh=(np.roll(on,(2,2),(0,1))>0)*(1-on); col=col*(1-.45*sh)[...,None]; col=mix(col,g[k]*(.65+.5*A)[...,None]*f*(1+.35*B)[...,None],on); h=h+on*.5+B*.2
    pd=ss(1.0,1.5,-a)*pud; col=col*(1-.35*pd)[...,None]; finish(t,col,h*(1-.6*pd),.05+.8*pd,bright,sat,green); return t
def B4(w,h,n,off): return [(x*w+(off if y%2 else 0),y*h,w,h) for y in range(n[1]) for x in range(n[0])]
brick=B4(64,32,(2,4),32); tile=B4(32,32,(4,4),0); big2=B4(64,64,(2,2),0); wall2=B4(128,64,(2,4),64)
cob=[(0,0,16,32),(16,0,16,32),(32,0,32,16),(32,16,32,16),(0,32,32,16),(0,48,32,16),(32,32,16,32),(48,32,16,32)]
E1=lambda f,n,*a,**k:f(n,'e1_'+n,*a,**k)
V=lambda f,n,*a,**k:f(n,'v_'+n,*a,**k)
O=lambda f,n,*a,**k:f(n,'w_'+n,*a,**k)
D2=lambda f,n,*a,**k:f(n,'e2_'+n,*a,**k)
bw=[(x,y) for x in(8.5,56) for y in(8,24,40,56)]
J={
'dun_wall':lambda:D2(blocks,'dun_wall',11,brick,gap=5,rnd=11,seams=(0,32,64,96)),
'dun_floor':lambda:D2(blocks,'dun_floor',13,tile,2,7,2,False,.9,.7,.10,9,2.0,.7,seams=()),
'dun_floor2':lambda:D2(blocks,'dun_floor2',15,cob,2,6,1.5,False,.6,.6,.10,4,2.0,.4),
'dun_pillar':lambda:D2(blocks,'dun_pillar',17,tile,2,7,2,True,.9,.4,.10,6,2.0,.6,seams=(0,32,64,96)),
'dun_trim':lambda:D2(blocks,'dun_trim',19,big2,3,9,2,True,.5,.5,.06,3,2.2,.2,seams=(0,64)),
'dun_wall2':lambda:D2(blocks,'dun_wall2',21,wall2,4,11,3,True,1.0,.3,.08,7,2.8,.5,seams=(0,64,128,192)),
'cav_wall':lambda:E1(pic,'cav_wall',31,True,3.4,.7,0,.6,.3,.5,span=26,r=5),
'cav_floor':lambda:E1(ground,'cav_floor',33,moss=.9,stones=.9,pud=.8,green=.6,depth=1.1,sat=1.35),
'tec_wall':lambda:E1(iron,'tec_wall',35,[(0,0,64,64)],bw,rust=.62),
'tec_trim':lambda:E1(iron,'tec_trim',37,[(0,0,64,64)],[(8,y) for x,y in bw[:4]]+[(56,y) for x,y in bw[:4]],rust=.35,sat=1.2),
'tec_pillar':lambda:E1(iron,'tec_pillar',39,[(0,0,64,128)],[(x,8+16*y) for x in(8,56) for y in range(8)],rust=.35,sat=1.2),
'tec_floor2':lambda:E1(iron,'tec_floor2',41,[(0,0,64,64)],[(x,y) for x in(8,23.5,39.5,55) for y in(7,55)]+[(x,y) for x in(8,55) for y in(23,39)],False,6,.5,.4,1.1),
'tec_floor':lambda:E1(pic,'tec_floor',43,False,2.8,.45,0,.5,.55,.45,1.05,span=30,lo=.5,hi=1.0),
'tec_metal':lambda:E1(pic,'tec_metal',45,True,1.2,.3,.5,.8,.5,.2,span=30),
**{n:(lambda n=n,i=i:E1(pic,n,51+i,n!='tec_cratet',2.6,.4,.45,.8,.45,.3,span=16)) for i,n in enumerate(('tec_door','tec_doorx','tec_comp','tec_crate','tec_cratet','qdc_grate'))},
'qdc_metal':lambda:E1(pic,'qdc_metal',61,True,1.4,.4,.5,.8,.5,.3),
'vil_path':lambda:V(pic,'vil_path',71,False,2.2,.7,0,1.2,.35,.6,.62,1.5,span=12),
'vil_rock':lambda:V(pic,'vil_rock',73,True,3.2,.8,0,.6,.3,.5,1,1.5,r=5),'vil_rock2':lambda:V(pic,'vil_rock2',75,True,3.2,.7,0,.6,.3,.5,1,1.5,r=5),
'vil_castle':lambda:V(blocks,'vil_castle',77,brick,5,11,3,seams=(0,32,64,96)),
'vil_block':lambda:V(blocks,'vil_block',79,brick,4,8,2.5,True,1.1,.3,.10,8,2.2,.7,.8,1.6,1.3,(0,32,64,96)),
'vil_beam':lambda:V(pic,'vil_beam',81,False,2.2,.3,0,.4,.2,.2,1.15,grain='y',span=12),
'mar_plank':lambda:V(pic,'mar_plank',83,True,2.4,.6,0,.7,.25,.3,1.05,1.6,grain='x',span=14,crisp=1.1),
'mar_board':lambda:O(pic,'mar_board',84,True,2.4,.6,0,.7,.25,.3,1.05,1.6,grain='y',span=14,crisp=1.1),
'vil_roof':lambda:V(pic,'vil_roof',85,True,3.2,.9,0,.6,.2,.5,1,1.3,span=20),'vil_roof2':lambda:V(pic,'vil_roof2',87,True,3.2,.9,0,.6,.2,.5,1.05,1.4,span=20),
'vil_thatch':lambda:V(pic,'vil_thatch',89,True,2.6,.7,0,.9,.1,.3,.72,1.1,span=16),
**{n:(lambda n=n,i=i:V(pic,n,91+i,True,2.6,.35,.15,.6,.2,.2,1.0,1.3,grain='y',span=14)) for i,n in enumerate(('crate_a','crate_b','crate_c'))},
'vil_door':lambda:V(pic,'vil_door',97,True,2.6,.3,.2,.6,.3,.2,1.1,1.3,span=14),
'vil_timber':lambda:V(pic,'vil_timber',99,True,-1.6,.55,0,1.3,.15,.45,.86,1.7,span=60,cracks=12),
'vil_slab':lambda:V(pic,'vil_slab',101,True,2.6,.7,0,.6,.3,.4,.9,1.3),
'vil_grass':lambda:V(ground,'vil_grass',103,grass=5200,leaves=120,stones=.5,pud=.6,green=.7,sat=1.3),
'vil_moss':lambda:V(ground,'vil_moss',105,grass=5200,leaves=90,stones=.3,pud=.4,green=.8,sat=1.3),
'vil_dirt':lambda:V(ground,'vil_dirt',107,moss=.5,leaves=30,stones=.8,pud=.9,green=.45,sat=1.3),
'wod_floor':lambda:O(ground,'wod_floor',109,moss=.5,leaves=1300,stones=.4,pud=.5,green=.6,bright=1.12,sat=1.35),
'wod_floor2':lambda:O(ground,'wod_floor2',111,grass=900,leaves=1000,stones=.4,pud=.5,green=.8,bright=1.12,sat=1.35),
'wod_mud':lambda:O(ground,'wod_mud',113,moss=.5,leaves=420,stones=.7,pud=1.0,green=.6,bright=1.12,sat=1.35),
'wod_ash':lambda:O(ground,'wod_ash',115,leaves=100,stones=.9,pud=.3,green=.3,bright=1.1,sat=1.4),
'wod_rock':lambda:O(pic,'wod_rock',117,True,3.4,1.0,0,.5,.3,.7,1.05,1.4,span=34,r=5),
'wod_bank':lambda:O(pic,'wod_bank',119,True,3.2,.5,0,.4,.2,.4,1.1,1.3,span=20),
'mar_shingle':lambda:O(pic,'mar_shingle',121,True,2.6,.8,0,.6,.3,.5,1.05,1.4,span=16),
}
for n in ONLY or J:
    t=J[n]()
    if n in('dun_wall2','cav_wall'): Image.fromarray(t.top).save(f'{OUT}/../gfx/qdc/ceil{1 if n=="cav_wall" else 2}.tga')
