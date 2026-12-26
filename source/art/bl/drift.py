"""Hair and cloth where there is no ground under them: in water, or lying on a pillow. Strands keep their length, they only turn."""
from set3 import *
def field(P,t,s=2.2,seed=0.):
    """slow water: a vector for every point"""
    x,y,z=P[...,0]*s+seed,P[...,1]*s+seed*1.3,P[...,2]*s; return np.stack([np.sin(y*1.3+z*.9+t*.70)+.5*np.sin(z*2.3-t*.9+x),np.sin(z*1.2+x*1.1-t*.62)+.5*np.sin(x*2.1+t*.8+y),np.sin(x*1.4+y*.8+t*.55)+.5*np.sin(y*2.4-t*.75+z)],-1)/1.5
def restrand(G,flow,k=1.,t=0.,sway=.5,seed=0.,head=None,hk=1.,floor=None,start=.22,body=None,curl=.35):
    """G[g,n,3] guides. flow: which way the water pulls. The root stays combed, the end goes with the water"""
    g,n=G.shape[:2]; D=np.diff(G,axis=1); L=np.linalg.norm(D,axis=2); D=D/np.maximum(L,1e-6)[...,None]; u=np.linspace(0,1,n)[1:]; Q=G.copy(); fl=np.broadcast_to(np.asarray(flow,float),(g,3)); R=np.random.RandomState(int(seed*10)+3); own=R.normal(0,.28,(g,3)); I=np.linalg.inv(head) if head is not None else None
    for j in range(n-1):
        w=float(core.sst(start,start+.42,u[j]))*k; w=min(w,1.); w=w*(np.ones(g) if body is None else np.where(body>0,1.,.42)); f=fl+own*(.4+.6*u[j])+field(Q[:,j]*V(1,1,1),t,2.4,seed)*sway*(.3+u[j])+curl*field(Q[:,j]*2.1,t*1.3,2.,seed+4)*u[j]; d=D[:,j]*(1-w)[:,None]+f*w[:,None]; d/=np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-6); p=Q[:,j]+d*L[:,j:j+1]
        if I is not None:
            q=p@I[:3,:3].T+I[:3,3]-HC; m=np.sqrt(((q/(SK*1.05))**2).sum(1)); lim=1.03+.10*u[j]; e=(m<lim)&(q[:,2]>-.115); q=np.where(e[:,None],q*(lim/np.maximum(m,.2))[:,None],q); p=ap(head,q+HC)
        if floor is not None: z=floor(p[:,0],p[:,1]); p[:,2]=np.maximum(p[:,2],z+.006+.012*R.uniform(0,1,g)*u[j])
        Q[:,j+1]=p
    return Q
def water(flow,k=1.,sway=.5,cloth=.22,lift=.25,open_=.14,seed=0.,hairk=1.,only=None):
    """deform for Actor.show. flow(t): the way the water pulls hair and hems; cloth: metres at the hem"""
    def f(P,mo,i,t):
        fl=np.asarray(flow(t),float); H=mo.at('Head',i); out=[]
        for q in P:
            if only and not only(q): continue
            if q.get('kind')=='hair': q['P']=restrand(q['P'],fl*hairk,k,t,sway,seed,H,body=q['body'])
            elif 'grid' in q:
                nv=q['grid'].shape[0]; X=q['g'][0].reshape(nv,-1,3); w=(np.linspace(0,1,nv)**1.5)[:,None,None]; c=X.mean(1,keepdims=True); r=X-c; sz=1. if q.get('part')=='skirt' else .6; Y=X+w*sz*(fl*cloth+field(X,t,3.,seed+1)*cloth*.55+r*open_*(1+.5*math.sin(t*.8+seed))); Y=Y+(np.linspace(0,1,nv)**2)[:,None,None]*V(0,0,1)*lift*sz*0.; q['g']=(Y.reshape(-1,3),q['g'][1],q['g'][2]); q['grid']=Y[:,:q['grid'].shape[1]]
            out.append(q)
        return out
    return f
def swimtail(p0,t,flow,L=1.2,w=.06,n=36,seed=0.,amp=1.,k=1.,c=RED):
    """a scarf in the water: a long slow line that follows"""
    P=np.zeros((n,3)); P[0]=p0; fl=np.asarray(flow,float); s=L/(n-1); d=unit(fl)
    for j in range(1,n): u=j/(n-1); f=unit(fl)+amp*(.75*field(P[j-1]*V(1,1,1),t-u*1.1,1.6,seed)*min(1,u*2.5)+.35*field(P[j-1],t*1.3,3.6,seed+3)*u); d=unit(d*.72+unit(f)*.42); P[j]=P[j-1]+d*s
    P=cv2.GaussianBlur(P.astype(np.float32),(0,0),sigmaX=.01,sigmaY=1.2,borderType=cv2.BORDER_REPLICATE).astype(float); P[0]=p0; T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); u=np.linspace(0,1,n); A=np.cross(T,V(.3,.95,.1)); A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),.05); B=np.cross(T,A); tw=1.1*np.sin(u*5.-t*.8+seed)+u*1.2; X=[]; ww=w*(.55+.45*np.minimum(1,u*5))*(1+.10*np.sin(u*17+t))
    for q in np.linspace(-1,1,9): X.append(P+(A*np.cos(tw)[:,None]+B*np.sin(tw)[:,None])*(q*ww)[:,None]+(B*np.cos(tw)[:,None]-A*np.sin(tw)[:,None])*(.014*np.cos(q*4+u*9-t)*np.minimum(1,u*4))[:,None])
    X=np.stack(X,1); N=(B*np.cos(tw)[:,None]-A*np.sin(tw)[:,None])[:,None]*.006; X=np.concatenate([X,(X+N)[:,::-1]],1); v,f,uv=core.sheet(X,True); return dict(g=(v,f,uv[:,::-1].copy()),c=c,kind='cloth',part='scarf')
def rx(a): return core.rot('X',a)[:3,:3]
def ry(a): return core.rot('Y',a)[:3,:3]
def face_at(mo,i,q=(0,-.93,.30)): return ap(mo.at('Head',i),HC+SK*np.asarray(q,float))
def grip(m,sd,palm,curl):
    """turns a hand so that the palm lies at a place and the fingers close round it"""
    H=m[BI['hand_'+sd],:3,3].copy(); K=m[BI['middle_01_'+sd],:3,3].copy(); a=unit(K-H); b=unit(np.asarray(palm,float)-H); v=np.cross(a,b); c=a@b; X=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); R=np.eye(3)+X+X@X/(1+c+1e-6)
    for q in KIDS['hand_'+sd]: m[BI[q],:3,3]=H+R@(m[BI[q],:3,3]-H); m[BI[q],:3,:3]=R@m[BI[q],:3,:3]
    l=np.linalg.norm(m[BI['middle_03_'+sd],:3,3]-m[BI['middle_01_'+sd],:3,3]); m[BI['middle_03_'+sd],:3,3]=m[BI['middle_01_'+sd],:3,3]+unit(np.asarray(curl,float)*.75+b*.6)*l
