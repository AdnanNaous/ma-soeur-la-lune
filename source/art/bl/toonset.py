"""who is seen close, in which moods: eye, how far open, size, head pitch and yaw; height of the picture in metres and its middle"""
import numpy as np,cv2
def noise(h,w,s,seed,stretch=1.0): R=np.random.RandomState(seed); return cv2.resize(R.randn(int(h/s)+3,int(w/s/stretch)+3).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)
def fbm(h,w,s,seed): return sum(noise(h,w,s/2**k,seed+k)*.5**k for k in range(4))
_M=dict(__=('sad',1.0,1.0,-6,-22),sad=('sad',.62,1.0,6,-14),fear=('round',1.12,.86,-10,-30),anger=('angry',1.05,1.06,2,-28),blink=('sad',.10,1.0,-6,-22))
SETS={'margaux':('margaux','idle',_M,0),'margauxw':('margaux_w','idle',_M,0),'elodie':('elodie','idle',dict(__=('round',1.0,1.0,-8,-24),sad=('sad',.70,1.0,6,-16),fear=('round',1.15,.85,-12,-32),blink=('round',.10,1.0,-8,-24)),0),
 'watchman':('watchman','talk',dict(__=('slit',1.0,1.15,-2,-22)),1),'bastien':('bastien','talk',dict(__=('round',.92,1.0,-4,-26)),1),'corbeau':('corbeau','idle',dict(__=('crow',1.0,1.15,2,-10)),1),'keeper':('keeper','idle',dict(__=('angry',1.0,1.15,-26,-26)),1),'weeper':('weeper','idle',dict(__=('hollow',1.0,1.1,10,-24)),0)}
FR=dict(margaux=(.84,1.395),margauxw=(.84,1.395),elodie=(.90,1.345),watchman=(1.12,1.66),bastien=(1.14,1.52),corbeau=(.90,1.42),keeper=(1.60,1.92),weeper=(1.0,1.62))
