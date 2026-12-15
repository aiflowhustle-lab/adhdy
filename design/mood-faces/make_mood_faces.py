"""Mei's six mood faces in the five coats, put together from Home's own parts (nothing redrawn).
Every face uses the same head, the same circle and the same eye line, so they match in a row.
Lashes are left out: at 38 pt they read as scratches. Run with --write to update the assets."""
import sys,site,glob,os,json;sys.path.append(site.getusersitepackages())
from PIL import Image,ImageDraw,ImageChops,ImageFilter
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
A=R+'/adhdy/Goj/Goj.xcassets'
W,H=510,540
def P(n): return Image.open(glob.glob(f'{A}/**/{n}.imageset/*.png',recursive=True)[0]).convert('RGBA').resize((W,H))
DARK,PALE=(23,23,28),(244,240,255)
Q=4                                     # work 4x larger, so edges stay smooth
def ink(name,colour,thick):
    """Only the black line of an eye or mouth picture, a little thicker, in one colour."""
    im=P(name); a=Image.new('L',(W,H),0); s,d=im.load(),a.load()
    for y in range(H):
        for x in range(W):
            r,g,b,al=s[x,y]
            if al>120 and max(r,g,b)<110: d[x,y]=255
    a=a.resize((W*Q,H*Q),Image.BICUBIC).filter(ImageFilter.GaussianBlur(Q*1.1))
    a=a.filter(ImageFilter.MaxFilter(thick)).filter(ImageFilter.GaussianBlur(Q*.5)).point(lambda v:max(0,min(255,(v-90)*4)))
    o=Image.new('RGBA',a.size,colour+(0,)); o.putalpha(a); return o
def eyes_only(name):
    im=P(name).resize((W*Q,H*Q),Image.BICUBIC); m=Image.new('L',im.size,0); d=ImageDraw.Draw(m)
    for cx,cy in ((163,227),(271,233)): d.ellipse([(cx-35)*Q,(cy-25)*Q,(cx+35)*Q,(cy+26)*Q],fill=255)
    im.putalpha(ImageChops.multiply(im.getchannel('A'),m)); return im
def scaled(im,k,ax,ay,dy=0):
    g=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS); o=Image.new('RGBA',im.size,(0,0,0,0))
    x,y=round((ax*k-ax)*Q),round((ay*k-ay-dy)*Q)
    o.alpha_composite(g.crop((x,y,x+im.width,y+im.height))); return o
D,RING,CX,CY=404,15,211,232             # outer circle, the ring left showing, its centre
SAD='HomeRigMouthSad'                   # made here too: one closed happy eye, used as a small frown
def frown(line):
    """The frown on the rig's canvas: the left happy eye's arc, smaller, where the mouth sits."""
    e=ink('HomeRigEyesHappy',line,7).crop((120*Q,195*Q,206*Q,262*Q)); e=e.crop(e.getbbox())
    w=30*Q; e=e.resize((w,round(e.height*w/e.width*1.1)),Image.LANCZOS)
    o=Image.new('RGBA',(W*Q,H*Q),(0,0,0,0)); o.alpha_composite(e,(217*Q-w//2,262*Q)); return o
def tear(im):
    """One small tear under the left eye."""
    d=ImageDraw.Draw(im); x,y,r=138*Q,290*Q,11*Q
    def drop(k,c): d.polygon([(x,y-r*2.1*k),(x-r*.86*k,y-r*.5*k),(x+r*.86*k,y-r*.5*k)],fill=c); d.ellipse([x-r*k,y-r*k,x+r*k,y+r*k],fill=c)
    drop(1.35,DARK+(255,)); drop(1,(120,196,255,255)); d.ellipse([x-r*.5,y-r*.3,x-r*.05,y+r*.15],fill=(255,255,255,230))
MOODS={'Sparky':((124,192,255),None,'HomeRigMouthOpen',1.3),'Okay':((139,221,190),'HomeRigEyesHappy','HomeRigMouthW',1.5),
       'Foggy':((196,178,240),'HomeRigEyesClosed','HomeRigMouthW',1.2),'Scattered':((255,210,92),'*HomeRigEyesLookR','HomeRigMouthO',1.5),
       'Stressed':((255,158,140),'HomeRigEyesSquint',SAD,1.9),'Sad':((122,148,212),'*HomeRigEyesDown',SAD,1.9)}
def face(coat,mood):
    col,eye,mouth,mk=MOODS[mood]; line=PALE if coat=='Black' else DARK
    im=Image.new('RGBA',(W,H),(0,0,0,0))
    for n in ('HomeRigBodyNoArm','HomeRigEarL','HomeRigEarR'): im.alpha_composite(P(n+coat))
    im=im.resize((W*Q,H*Q),Image.LANCZOS)
    e=eyes_only('HomeRigEyesSparkle') if eye is None else eyes_only(eye[1:]) if eye[0]=='*' else ink(eye,line,9)
    m=frown(line) if mouth==SAD else ink(mouth,line,7) if mouth.endswith('W') else P(mouth).resize((W*Q,H*Q),Image.BICUBIC)
    im.alpha_composite(scaled(e,1.22,217,236)); im.alpha_composite(scaled(m,mk,217,270,10))
    if mood=='Sad': tear(im)
    r=D/2-RING; mask=Image.new('L',im.size,0); d=ImageDraw.Draw(mask)
    d.ellipse([(CX-r)*Q,(CY-r)*Q,(CX+r)*Q,(CY+r)*Q],fill=255); d.rectangle([0,0,W*Q,CY*Q],fill=255)
    im.putalpha(ImageChops.multiply(im.getchannel('A'),mask))
    out=Image.new('RGBA',im.size,(0,0,0,0)); R_=D/2
    ImageDraw.Draw(out).ellipse([(CX-R_)*Q,(CY-R_)*Q,(CX+R_)*Q,(CY+R_)*Q],fill=col+(255,))
    out.alpha_composite(im); s=D+8
    box=[round(v*Q) for v in (CX-s/2,CY+D/2+4-s-10,CX+s/2,CY+D/2+4)]
    return out.crop(box)                # 412 x 422: the ears stand a little above the circle
if __name__=='__main__':
    if '--write' in sys.argv:
        for suffix,line in (('',DARK),('Light',PALE)):
            p=f'{A}/{SAD}{suffix}.imageset'; os.makedirs(p,exist_ok=True)
            frown(line).resize((W,H),Image.LANCZOS).save(p+'/mouth.png',optimize=True)
            json.dump({"images":[{"idiom":"universal","filename":"mouth.png"}],"info":{"author":"xcode","version":1}},open(p+'/Contents.json','w'))
    sheet=Image.new('RGB',(6*330,5*215),'white')
    for r,c in enumerate(['','Black','Orange','Grey','Pink']):
        for i,n in enumerate(MOODS):
            f=face(c,n)
            if '--write' in sys.argv:
                p=f'{A}/Mood/MoodFace{n}{c}.imageset'; os.makedirs(p,exist_ok=True)
                f.resize((330,338),Image.LANCZOS).save(p+'/face.png',optimize=True)
                json.dump({"images":[{"idiom":"universal","filename":"face.png"}],"info":{"author":"xcode","version":1}},open(p+'/Contents.json','w'))
            for w,x,y in ((190,5,8),(110,205,50)):
                g=f.resize((w,round(w*422/412)),Image.LANCZOS); sheet.paste(g,(i*330+x,r*215+y),g)
    sheet.save(os.path.dirname(os.path.abspath(__file__))+'/Mood-faces.png')
