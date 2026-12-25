import glob,re,cv2,os
for f in glob.glob('/home/claude/game/tex/*.png.import'):
    n=os.path.basename(f)[:-11]; im=cv2.imread(f[:-7],-1); big=im.shape[0]*im.shape[1]>=300000 and n not in('noise','light','ring','palm','maskview'); s=open(f).read(); o=s
    st=dict([('compress/mode','2' if big else '0'),('compress/high_quality','true' if big else 'false'),('mipmaps/generate','true'),('compress/normal_map','2'),('detect_3d/compress_to','0'),('process/fix_alpha_border','true')])
    for k,v in st.items(): s=re.sub(re.escape(k)+r'=.*',f'{k}={v}',s)
    if s!=o: open(f,'w').write(s)
