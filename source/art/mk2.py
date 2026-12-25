import cairocffi as cairo,numpy as np,math,cv2
from mktex import surf,T,fbm
def splat(seed):
    def f(c):
        r=np.random.RandomState(seed); c.set_source_rgb(.62,.03,.035); c.translate(128,128)
        for i in range(26):
            a=r.rand()*6.28; d=abs(r.randn())*42; R=r.uniform(6,34)*max(.25,1-d/130); c.arc(math.cos(a)*d,math.sin(a)*d,R,0,7); c.fill()
        for i in range(30):
            a=r.rand()*6.28; d=r.uniform(50,118); R=r.uniform(1.5,7); c.save(); c.translate(math.cos(a)*d,math.sin(a)*d); c.rotate(a); c.scale(r.uniform(1,3.2),1); c.arc(0,0,R,0,7); c.restore(); c.fill()
    return f
for i in range(4): surf(256,256,splat(i+3),f'splat{i}.png')
def drop(c): c.set_source_rgb(1,1,1); c.move_to(32,6); c.curve_to(40,28,46,38,32,58); c.curve_to(18,38,24,28,32,6); c.fill()
surf(64,64,drop,'drop.png')
def handshape(c,w,dark=False):
    # palm + fingers as rounded strokes
    c.set_line_cap(1); c.set_line_join(1)
    F=[((-.30,-.02),(-.46,-.30),(-.52,-.52),.105),((-.13,-.14),(-.17,-.52),(-.18,-.80),.115),((.05,-.16),(.06,-.58),(.07,-.90),.118),((.22,-.12),(.27,-.48),(.31,-.76),.110),((.34,.16),(.56,.00),(.68,-.16),.118)]
    for a,b,d,t in F: c.set_line_width(w*t*2); c.move_to(a[0]*w,a[1]*w); c.curve_to(b[0]*w,b[1]*w,b[0]*w,b[1]*w,d[0]*w,d[1]*w); c.stroke()
    c.save(); c.scale(1,1.12); c.arc(.02*w,.16*w,.36*w,0,7); c.restore(); c.fill(); c.set_line_width(w*.5); c.move_to(.02*w,.35*w); c.line_to(.02*w,.98*w); c.stroke()
def palm(c): c.translate(250,270); c.set_source_rgb(1,1,1); handshape(c,230)
surf(512,512,palm,'palm_raw.png'); p=cv2.imread(T+'palm_raw.png',-1); a=p[...,3].astype(np.float32)/255; a2=cv2.GaussianBlur(a,(0,0),3); e=cv2.GaussianBlur(a,(0,0),26)*.55; inn=cv2.GaussianBlur(a,(0,0),16); n=fbm(512,6,5,3); al=np.clip(a2*(.45+.55*inn*inn)*(.65+.55*n)+e*(1-a2)*.6,0,1); y=np.linspace(1,0,512)[:,None]; al*=np.clip(y*4,0,1); cv2.imwrite(T+'palm.png',np.dstack([np.full((512,512,3),255,np.uint8),(al*255).astype(np.uint8)]))
import os; os.remove(T+'palm_raw.png')
def arm(c):
    c.translate(64,118); g=cairo.LinearGradient(-30,0,34,0); g.add_color_stop_rgb(0,.10,.08,.10); g.add_color_stop_rgb(.4,.46,.38,.40); g.add_color_stop_rgb(1,.14,.10,.12); c.set_source(g); c.set_line_cap(1)
    F=[((-.30,-.02),(-.50,-.40),(-.36,-.66),.075),((-.13,-.14),(-.22,-.62),(-.12,-.98),.08),((.05,-.16),(.06,-.72),(.10,-1.10),.08),((.22,-.12),(.38,-.60),(.28,-.94),.076),((.34,.16),(.66,-.04),(.60,-.36),.08)]; w=74
    for a,b,d,t in F: c.set_line_width(w*t*2); c.move_to(a[0]*w,a[1]*w); c.curve_to(b[0]*w,b[1]*w,b[0]*w,b[1]*w,d[0]*w,d[1]*w); c.stroke()
    c.arc(.02*w,.12*w,.34*w,0,7); c.fill(); c.move_to(-20,30); c.curve_to(-14,110,-26,180,-24,250); c.line_to(26,250); c.curve_to(30,180,16,110,22,30); c.close_path(); c.fill()
    c.set_source_rgba(.42,.02,.02,.9); r=np.random.RandomState(2)
    for a,b,d,t in F: c.arc(d[0]*w,d[1]*w,w*t*.9,0,7); c.fill()
    for i in range(26): x=r.uniform(-20,20); y=r.uniform(-20,220); c.set_line_width(r.uniform(2,6)); c.move_to(x,y); c.line_to(x+r.uniform(-3,3),y+r.uniform(10,60)); c.stroke()
surf(128,366,arm,'arm.png')
# mask view: seeing through two eyeholes
def mv(c):
    c.set_source_rgb(.012,.010,.016); c.rectangle(0,0,1024,576); c.fill(); c.set_operator(cairo.OPERATOR_CLEAR)
    for s in(-1,1): c.save(); c.translate(512+s*205,270); c.rotate(s*.10); c.scale(1.65,1); c.arc(0,0,96,0,7); c.restore(); c.fill()
surf(1024,576,mv,'maskview.png'); m=cv2.imread(T+'maskview.png',-1); m[...,3]=cv2.GaussianBlur(m[...,3],(0,0),5); m[...,:3]=(10,8,9); cv2.imwrite(T+'maskview.png',m)
