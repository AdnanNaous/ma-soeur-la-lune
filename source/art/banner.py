"""the picture at the top of the README: the key picture and the lettering of the game. python source/art/banner.py"""
import os; from PIL import Image,ImageFilter,ImageDraw,ImageFont,ImageChops; R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
k=Image.open(R+'/shots/key.jpg').convert('RGB').resize((1920,760),Image.LANCZOS); T=R+'/project/tex/'; L=[Image.open(T+n).convert('RGBA') for n in('logo.png','logo_r.png')]; w=760; z=[i.resize((w,int(w*i.size[1]/i.size[0])),Image.LANCZOS) for i in L]
# a quiet dark place under the words, the way the title screen does it
m=Image.new('L',k.size,0); ImageDraw.Draw(m).ellipse((-260,-60,1000,560),fill=150); k=Image.composite(Image.new('RGB',k.size,(8,8,18)),k,m.filter(ImageFilter.GaussianBlur(130))); x,y=70,70
g=Image.new('RGBA',k.size,(0,0,0,0)); g.paste(z[0],(x,y),z[0]); k=k.convert('RGBA'); a=g.split()[3].filter(ImageFilter.GaussianBlur(16)).point(lambda v:int(v*.45)); k=Image.alpha_composite(k,Image.merge('RGBA',(Image.new('L',k.size,150),Image.new('L',k.size,170),Image.new('L',k.size,235),a)))
for i in z: q=Image.new('RGBA',k.size,(0,0,0,0)); q.paste(i,(x,y),i); k=Image.alpha_composite(k,q)
f=ImageFont.truetype(R+'/project/fonts/CormorantGaramond-Italic.ttf',34); d=ImageDraw.Draw(k); t='my sister, the moon'; xx=x+20
for c in t: d.text((xx,y+z[0].size[1]+22),c,font=f,fill=(190,198,226,215)); xx+=d.textlength(c,font=f)+7
k.convert('RGB').save(R+'/shots/title.jpg',quality=92); print('banner',k.size,[i.size for i in L])
