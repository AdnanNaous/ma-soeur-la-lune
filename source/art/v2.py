import cv2,numpy as np,sys
# overlay color + emission; args: out, H, names
def one(n,H):
    c=cv2.imread(f'env/{n}_c.png',-1).astype(np.float32); al=c[...,3:]/255; i=c[...,:3]*al+np.array([70,50,45.])*(1-al)
    e=cv2.imread(f'env/{n}_e.png',-1)
    if e is not None: i=i+e[...,:3]*(e[...,3:]/255.)*.6
    i=np.clip(i,0,255).astype(np.uint8); return cv2.resize(i,(int(i.shape[1]*H/i.shape[0]),H),interpolation=cv2.INTER_AREA)
H=int(sys.argv[2]); cv2.imwrite(sys.argv[1],np.hstack([one(n,H) for n in sys.argv[3:]]))
