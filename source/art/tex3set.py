"""import settings for the 3D castle's textures and models: VRAM compressed, with mipmaps. Run after the first --import, then import again."""
import glob,re,os
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','project')
for f in glob.glob(P+'/tex3/*.import')+glob.glob(P+'/m3/**/*.jpg.import',recursive=True)+glob.glob(P+'/m3/**/*.png.import',recursive=True):
    n=os.path.basename(f)[:-11].lower(); nm=n.endswith('_n') or 'nor' in n; s=o=open(f).read()
    for k,v in {'compress/mode':'2','compress/high_quality':'false','mipmaps/generate':'true','compress/normal_map':'1' if nm else '2','detect_3d/compress_to':'0'}.items(): s=re.sub(re.escape(k)+r'=.*',f'{k}={v}',s)
    if s!=o: open(f,'w').write(s); print('set',n)
