"""preview: python t.py out.png name:anim:i name:anim:i ..."""
import sys,time; from cast import *; from acts import ACTS,motion; from build import view_of,PPM
I=[]; F={}; MO={}; V=View(PPM)
for q in sys.argv[2:]:
    w,an,i=q.split(':'); i=int(i); F.setdefault(w,CAST[w]()); 
    if (w,an) not in MO: MO[w,an]=motion(F[w],w,an)
    mo,par=MO[w,an]; t=time.time(); v=view_of(w) if w=='keeper' else V; P=F[w].parts(mo,i,par); t1=time.time(); B=raster(v,P); t2=time.time(); c,n=page(v,B,P); print(q,'build %.2f ras %.2f page %.2f'%(t1-t,t2-t1,time.time()-t2),c.shape)
    full=np.zeros((v.H,v.W,4),np.uint8); y,x=B['y0'],B['x0']; hh=min(c.shape[0],v.H-y); ww=min(c.shape[1],v.W-x); full[y:y+hh,x:x+ww]=c[:hh,:ww]; a=full[...,3:]/255.; bg=np.linspace(62,40,v.H)[:,None,None]*A3(.72,.92,1.25); im=full[...,:3]*a+bg*(1-a); I.append(cv2.resize(im[:,int(v.W*.12):int(v.W*.88)].astype(np.uint8),None,fx=576/v.H,fy=576/v.H,interpolation=cv2.INTER_AREA)); cv2.copyMakeBorder(I[-1][:,:518],0,0,0,max(0,518-I[-1].shape[1]),cv2.BORDER_REPLICATE)
J=[]
for im in I:
    c=np.zeros((576,518,3),np.uint8); c[:]=im[:,-1:][:, :1] if False else 45; w=min(518,im.shape[1]); c[:im.shape[0],:w]=im[:576,:w]; J.append(c)
n=int(os.environ.get('COLS',5)); R=[np.concatenate(J[k:k+n]+[np.zeros_like(J[0])]*(n-len(J[k:k+n])),1) for k in range(0,len(J),n)]; cv2.imwrite(sys.argv[1],np.concatenate(R,0)[...,::-1])
