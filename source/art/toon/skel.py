"""writes the joints of every movement to skel.npz: python skel.py"""
from chars import *
import numpy as np
s=reset(); m,a=load_body(); a.rotation_mode='XYZ'
B=['pelvis','spine_01','spine_02','spine_03','neck_01','Head','clavicle_l','upperarm_l','lowerarm_l','hand_l','middle_01_l','middle_03_l','thumb_02_l','index_01_l','pinky_01_l','clavicle_r','upperarm_r','lowerarm_r','hand_r','middle_01_r','middle_03_r','thumb_02_r','index_01_r','pinky_01_r','thigh_l','calf_l','foot_l','ball_l','thigh_r','calf_r','foot_r','ball_r']
out={'bones':np.array(B),'rest':np.array([np.array(a.data.bones[b].matrix_local) for b in B]),'len':np.array([a.data.bones[b].length for b in B])}
for act in sorted(x.name for x in bpy.data.actions):
    if act.startswith('A_TPose') and act!='A_TPose': continue
    r=bpy.data.actions[act].frame_range; n=int(round(r[1]))+1; X=np.zeros((n,len(B),4,4),np.float32)
    for f in range(n):
        setact(a,act,f)
        for i,b in enumerate(B): X[f,i]=np.array(a.pose.bones[b].matrix)
    out['A_'+act]=X; print(act,n)
np.savez_compressed('skel.npz',**out)
