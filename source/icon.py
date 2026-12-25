import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont,ImageFilter
T='/home/claude/game/tex/';F='/home/claude/game/fonts/'
def font(it,sz,w=700):
    f=ImageFont.truetype(F+('CormorantGaramond-Italic.ttf' if it else 'CormorantGaramond.ttf'),sz); f.set_variation_by_axes([w]); return f
S=1024
def bg(k=1.0):
    im=Image.new('RGB',(S,S)); y,x=np.mgrid[0:S,0:S]/S; d=np.hypot(x-.5,y-.47)
    c=np.array([5,7,16])[None,None]+np.exp(-(d/.42)**2)[...,None]*np.array([70,10,14]); im=Image.fromarray(np.clip(c,0,255).astype('uint8')).convert('RGBA')
    m=Image.open('/home/claude/pack/moon_red.png').convert('RGBA'); r=int(S*.86*k); m=m.resize((r,r),Image.LANCZOS); a=np.array(m).astype(float); a[...,:3]=a[...,:3]*np.array([1.0,.86,.86]); 
    m=Image.fromarray(np.clip(a,0,255).astype('uint8')); im.alpha_composite(m,((S-r)//2,int(S*.47-r/2)))
    # darken a band behind the name for contrast
    band=np.exp(-((y-.47)/.235)**4)*.50*np.clip(1-((x-.5)/.62)**4,0,1); im.alpha_composite(Image.fromarray(np.dstack([np.full((S,S,3),[6,3,9],'uint8'),(band*255).astype('uint8')])))
    t=Image.open(T+'conif_b.png').convert('RGBA'); h=int(330); t=t.crop((300,0,1330,460)).resize((S,h),Image.LANCZOS); al=np.array(t)[...,3]; tr=np.dstack([np.full((h,S,3),[4,5,11],'uint8'),(al*.96).astype('uint8')]); im.alpha_composite(Image.fromarray(tr),(0,S-h+10))
    return im
def text(scale=1.0,col=True,shadow=True,cy=.47):
    L=Image.new('RGBA',(S,S)); d=ImageDraw.Draw(L)
    rows=[('Ma',False,330),('Sœur,',False,330),('la Lune',True,300)]
    rows=[(t,i,int(z*scale)) for t,i,z in rows]; step=[0,int(238*scale),int(236*scale)]
    y=S*cy-(sum(step))/2
    def draw(D,off,cols):
        yy=y
        for (t,i,z),st,c in zip(rows,step,cols): yy+=st; D.text((S/2+off[0],yy+off[1]),t,font=font(i,z,700),fill=c,anchor='mm',stroke_width=max(1,int(4*scale)),stroke_fill=c)
    if shadow:
        sh=Image.new('RGBA',(S,S)); draw(ImageDraw.Draw(sh),(0,8),[(0,0,0,255)]*3); b=sh.filter(ImageFilter.GaussianBlur(18)); 
        for _ in range(2): L.alpha_composite(b)
        L.alpha_composite(sh.filter(ImageFilter.GaussianBlur(5)))
    draw(ImageDraw.Draw(L),(0,0),[(255,252,250,255),(255,252,250,255),(255,214,206,255)] if col else [(255,255,255,255)]*3); return L
def out(im,n,z): im.resize((z,z),Image.LANCZOS).save('/home/claude/game/'+n)
full=bg(); full.alpha_composite(text(1.0)); 
out(full.convert('RGB'),'icon.png',512); out(full,'icon_legacy.png',192)
out(bg(.80).convert('RGB'),'icon_bg.png',432); out(text(.60,cy=.495),'icon_fg.png',432); out(text(.60,False,False,cy=.495),'icon_mono.png',432)
b=Image.open('/home/claude/game/icon_bg.png').convert('RGBA'); f=Image.open('/home/claude/game/icon_fg.png'); b.alpha_composite(f); v=432*72//108; o=(432-v)//2; a=b.crop((o,o,o+v,o+v)); mk=Image.new('L',(v*4,v*4)); ImageDraw.Draw(mk).ellipse((0,0,v*4,v*4),fill=255); a.putalpha(mk.resize((v,v),Image.LANCZOS))
P=Image.new('RGB',(1180,520),(40,46,60)); P.paste(full.resize((512,512),Image.LANCZOS).convert('RGB'),(4,4)); P.paste(a,(530,20),a)
x=530
for z in(48,72,96): q=a.resize((z,z),Image.LANCZOS); P.paste(q,(x,360),q); P.paste(full.convert('RGB').resize((z,z),Image.LANCZOS),(x+330,360)); x+=z+14
P.paste(Image.open('/home/claude/game/icon_mono.png').resize((250,250)).convert('RGB'),(850,60)); P.save('prev.png')
