from PIL import Image,ImageFilter as F,ImageChops as C
A='/Users/MAC/adhdy/design/goj-rig/'
N=['RigBodyBare','RigTail','RigEyesOpen','RigEyesHalf','RigEyesClosed','RigEyesHappy','RigEyesWow','RigEyesDown','RigGlasses','RigMouthOpen','RigMouthSmall','RigMouthSmile','RigPawL','RigPawR','RigPawHigh','RigShadow']
B=(1950,2100)
def up(im):
    p=im.convert('RGBa'); big=p.resize(B,Image.LANCZOS); out=[]
    for s,b in zip(p.split(),big.split()):
        out.append(b.filter(F.GaussianBlur(1.5)).filter(F.UnsharpMask(3.0,70,0)))
    a=out[3]; out=[C.darker(c,a) for c in out[:3]]+[a]
    return Image.merge('RGBa',out).convert('RGBA')
for n in N:
    im=Image.open(A+n+'@3x.png').convert('RGBA')
    (im.resize(B,Image.BICUBIC) if n=='RigShadow' else up(im)).save('art/'+n+'.png')
def stack(get):
    o=Image.new('RGBA',B,(108,140,245,255))
    for n in ['RigTail','RigBodyBare','RigEyesOpen','RigMouthSmall']: o.alpha_composite(get(n))
    return o
a=stack(lambda n:Image.open(A+n+'@3x.png').convert('RGBA').resize(B,Image.BILINEAR))
b=stack(lambda n:Image.open('art/'+n+'.png'))
box=(330,700,1230,1300)
o=Image.new('RGB',(1800,600));o.paste(a.crop(box).convert('RGB'),(0,0));o.paste(b.crop(box).convert('RGB'),(900,0));o.save('cmp.png')
# the lenses and bridge alone (the picture also holds lashes), and a wink made from two pairs of eyes
from PIL import ImageDraw
m=Image.new('L',B,0);d=ImageDraw.Draw(m)
for x,y in((200.5,321),(318.5,333.5)): d.ellipse([(x-58)*3,(y-58)*3,(x+58)*3,(y+58)*3],fill=255)
d.rectangle([240*3,300*3,285*3,350*3],fill=255)
g=Image.open('art/RigGlasses.png');g.putalpha(C.multiply(g.getchannel('A'),m));g.save('art/Glasses.png')
w=Image.open('art/RigEyesOpen.png');h=Image.open('art/RigEyesHappy.png')
w.paste(h.crop((262*3,0,1950,2100)),(262*3,0));w.save('art/EyesWink.png')
