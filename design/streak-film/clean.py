# Smooth edges for the outlined parts: the silhouette, the ink and the colour under it are separated,
# each enlarged and smoothed by itself, then put together again.
from PIL import Image,ImageFilter as F,ImageChops as C
A='/Users/MAC/adhdy/design/goj-rig/'; B=(1950,2100); INK=(17,17,17)
steep=lambda im,k=5:im.point(lambda v:max(0,min(255,int((v-128)*k+128))))
def big(mask,s=3.6): return steep(mask.resize(B,Image.BICUBIC).filter(F.GaussianBlur(s)))
def solve(M,v):
    n=len(v)
    for i in range(n):
        p=max(range(i,n),key=lambda r:abs(M[r][i]));M[i],M[p]=M[p],M[i];v[i],v[p]=v[p],v[i]
        for r in range(n):
            if r!=i:
                f=M[r][i]/M[i][i];M[r]=[a-f*b for a,b in zip(M[r],M[i])];v[r]-=f*v[i]
    return [v[i]/M[i][i] for i in range(n)]
def tail(im):
    px=im.load(); pts=[]
    for y in list(range(318,374))+list(range(484,560)):
        x=max(x for x in range(400,650) if px[x,y][3]>128)
        if x<597: pts.append((y,x))
    c=430.0; deg=4
    X=[[((y-c)/100)**d for d in range(deg+1)] for y,_ in pts]
    M=[[sum(r[i]*r[j] for r in X) for j in range(deg+1)] for i in range(deg+1)]; v=[sum(r[i]*p[1] for r,p in zip(X,pts)) for i in range(deg+1)]
    k=solve(M,v); fx=lambda y:sum(a*((y-c)/100)**d for d,a in enumerate(k))
    print('widest',max(fx(y) for y in range(360,490)))
    for y in range(340,520):
        e=fx(y)
        if e<596: continue
        inner=px[584,y]
        if inner[0]<90: inner=px[584,y-8]
        for x in range(584,650):
            if x<=e-6.8:
                if px[x,y][3]>128 and px[x,y][0]<90 and not(466<=y<=482): px[x,y]=inner
                elif px[x,y][3]<=128: px[x,y]=inner
            elif x<=e: px[x,y]=INK+(255,)
    return im
def rebuild(n,ink=True):
    im=Image.open(A+n+'@3x.png').convert('RGBA')
    if n=='RigTail': im=tail(im)
    a=im.getchannel('A').point(lambda v:255 if v>127 else 0)
    if n=='RigGlasses' : a=im.getchannel('A')
    rgb=Image.new('RGB',im.size,(255,255,255)); rgb.paste(im.convert('RGB'),(0,0),a)
    dark=C.darker(rgb.convert('L').point(lambda v:255 if v<110 else 0),a)
    # colour with the ink taken out: grow the light areas over it
    fill=rgb
    if ink:
        near=rgb.convert('L').point(lambda v:255 if v<60 else 0).filter(F.MaxFilter(5))      # the ink and its soft rim only
        for _ in range(9):
            grown=fill.filter(F.MaxFilter(3)); m=C.darker(near,fill.convert('L').point(lambda v:255 if v<185 else 0)); fill=Image.composite(grown,fill,m)
    fb=fill.resize(B,Image.BICUBIC).filter(F.GaussianBlur(1.6))
    if ink:
        fb=Image.composite(Image.new('RGB',B,INK),fb,big(dark))
    out=fb.convert('RGBA'); out.putalpha(big(a)); out.save('art/'+n+'.png')
for n in ['RigBodyBare','RigTail','RigPawL','RigPawR']: rebuild(n)
# the sunglasses: two true circles for the lenses' edges
from PIL import ImageDraw
g=Image.open('art/Glasses.png'); al=g.getchannel('A'); g.putalpha(steep(al.filter(F.GaussianBlur(3)),5)); g.save('art/Glasses.png')
