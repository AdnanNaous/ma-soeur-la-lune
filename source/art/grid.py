import cv2,numpy as np,sys
i=[cv2.imread(x) for x in sys.argv[2:]]; i=[x for x in i if x is not None]
while len(i)%2: i.append(np.zeros_like(i[0]))
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(i[k:k+2]) for k in range(0,len(i),2)]))
