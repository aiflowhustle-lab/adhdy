# The moments' tail was cut off in a straight line on its right side (x = 600) in the pictures themselves.
# This follows the curve of the outline above and below the cut and carries it on. Run with python3 -I.
import sys,site; sys.path.append(site.getusersitepackages())
from PIL import Image
R='/Users/MAC/adhdy/adhdy/Goj/Goj.xcassets/'; INK=(17,17,17); LINE=5.8
def solve(M,v):
    n=len(v)
    for i in range(n):
        p=max(range(i,n),key=lambda r:abs(M[r][i])); M[i],M[p]=M[p],M[i]; v[i],v[p]=v[p],v[i]
        for r in range(n):
            if r!=i:
                f=M[r][i]/M[i][i]; M[r]=[a-f*b for a,b in zip(M[r],M[i])]; v[r]-=f*v[i]
    return [v[i]/M[i][i] for i in range(n)]
def finish(im):
    px=im.load(); pts=[]
    for y in list(range(318,374))+list(range(484,560)):
        x=max(x for x in range(400,650) if px[x,y][3]>128)
        if x<597: pts.append((y,x))
    X=[[((y-430)/100)**d for d in range(5)] for y,_ in pts]
    k=solve([[sum(r[i]*r[j] for r in X) for j in range(5)] for i in range(5)],[sum(r[i]*p[1] for r,p in zip(X,pts)) for i in range(5)])
    for y in range(340,520):
        e=sum(a*((y-430)/100)**d for d,a in enumerate(k))+1
        if e<597: continue
        fur=next(px[x,y][:3] for x in range(586,540,-1) if max(px[x,y][:3])>40)
        for x in range(584,650):
            edge=max(0,min(1,e-x)); ink=max(0,min(1,x-(e-LINE)+0.5))
            if edge<=0: px[x,y]=(0,0,0,0); continue
            if 466<=y<=482 and x<599 and max(px[x,y][:3])<110 and px[x,y][3]>128: continue     # the whisker drawn over it
            px[x,y]=tuple(round(f*(1-ink)+i*ink) for f,i in zip(fur,INK))+(round(255*edge),)
    return im
for c in ['','Black','Orange','Grey','Pink']:
    f=R+('Coats/' if c else '')+f'RigTail{c}.imageset/RigTail{c}@3x.png'
    im=Image.open(f).convert('RGBA')
    if im.getbbox()[2]>600: print(c,'already done'); continue
    finish(im).save(f); print(c or 'White',im.getbbox())
