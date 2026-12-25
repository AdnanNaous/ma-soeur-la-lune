import cv2,numpy as np,sys
out=sys.argv[1]; H=int(sys.argv[2]); ims=[]
for f in sys.argv[3:]:
    i=cv2.imread(f,-1)
    if i is None: print('missing',f); continue
    if i.ndim==3 and i.shape[2]==4: al=i[...,3:]/255.; i=(i[...,:3]*al+np.array([70,50,45])*(1-al)).astype('uint8')
    ims.append(cv2.resize(i,(int(i.shape[1]*H/i.shape[0]),H),interpolation=cv2.INTER_AREA))
cv2.imwrite(out,np.hstack(ims))
