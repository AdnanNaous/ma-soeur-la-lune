"""Texture import settings. Large art is VRAM compressed (ASTC 4x4); tiny sprites stay lossless.
usage: python3 source/art/texset.py   (then open or --import the project)"""
import glob,re,os
from PIL import Image
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project','tex')
RAW=('noise','light','ring','dot','smoke','gobo','palm','drop','leaf','flake','shard')
for f in sorted(glob.glob(P+'/*.png.import')):
    n=os.path.basename(f)[:-11]; w,h=Image.open(f[:-7]).size; big=w*h>=60000 and n not in RAW; hq=True; s=o=open(f).read()
    for k,v in {'compress/mode':'2' if big else '0','compress/high_quality':'true' if big and hq else 'false','mipmaps/generate':'true','compress/normal_map':'2','detect_3d/compress_to':'0','process/fix_alpha_border':'true','process/size_limit':'0'}.items(): s=re.sub(re.escape(k)+r'=.*',f'{k}={v}',s)
    if s!=o: open(f,'w').write(s); print('set',n)
for f in sorted(glob.glob(os.path.join(P,'..','set','*.webp.import'))):      # the surfaces of the 3D rooms: always compressed, always with smaller copies
    s=o=open(f).read()
    for k,v in {'compress/mode':'2','compress/high_quality':'true','mipmaps/generate':'true','detect_3d/compress_to':'0','process/fix_alpha_border':'false'}.items(): s=re.sub(re.escape(k)+r'=.*',f'{k}={v}',s)
    if s!=o: open(f,'w').write(s); print('set',os.path.basename(f))
