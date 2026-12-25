import sys; import more; from acts import *; import acts
def go(out,specs,ppm=110):
    I=[]
    for q in specs:
        w,an,i=q.split(':'); F=CAST[w](); F.eye='angry' if w=='keeper' else F.eye; mo,par=acts.motion(F,w,an); i=int(float(i)*mo.n) if '.' in i else int(i); V=View(ppm,4.2,3.7,ss=2) if w=='keeper' else View(ppm,3.2,2.6,ss=2); P=F.parts(mo,min(i,mo.n-1),par); c,n=page(V,raster(V,P),P); a=c[...,3:].astype(float)/255; im=(c[...,2::-1]*a+np.array([90,70,55])*(1-a)); H,W_=V.H,V.W; B=raster(V,P); full=np.full((H+40,W_+40,3),(90,70,55),np.uint8); y,x=B['y0'],B['x0']; h,w2=im.shape[:2]; full[y:y+h,x:x+w2]=im[:min(h,H+40-y),:min(w2,W_+40-x)]; cv2.line(full,(0,int(V.oy)),(W_,int(V.oy)),(120,100,80),1); cv2.putText(full,q,(6,14),0,.45,(255,255,255),1); I.append(full)
    n=6; I+=[np.zeros_like(I[0])]*((-len(I))%n); cv2.imwrite(out,np.concatenate([np.concatenate(I[a:a+n],1) for a in range(0,len(I),n)],0))
if __name__=='__main__': go(sys.argv[1],sys.argv[2:])
