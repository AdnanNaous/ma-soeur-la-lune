"""Verify project icons and the actual Android launcher resources before publishing."""
import argparse
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile
from PIL import Image, ImageChops, ImageStat

FILES={'icon.png':(512,None),'icon_legacy.png':(192,'icon.webp'),
       'icon_fg.png':(432,'icon_foreground.webp'),'icon_bg.png':(432,'icon_background.webp'),
       'icon_mono.png':(432,'icon_monochrome.webp')}


def close_to(reference, actual):
    a,b=reference.convert('RGBA'),actual.convert('RGBA')
    # WebP may discard RGB beneath fully transparent pixels; compare visible colours over black and alpha.
    if a.size != b.size:return False
    black=Image.new('RGBA',a.size,(0,0,0,255))
    aa=Image.alpha_composite(black,a).convert('RGB');bb=Image.alpha_composite(black,b).convert('RGB')
    return max(ImageStat.Stat(ImageChops.difference(aa,bb)).mean)<2.0 and ImageStat.Stat(ImageChops.difference(a.getchannel('A'),b.getchannel('A'))).mean[0]<1.0


def main():
    ap=argparse.ArgumentParser();ap.add_argument('--project',type=Path,default=Path('project'));ap.add_argument('--apk',type=Path);a=ap.parse_args()
    project= a.project; cfg=(project/'export_presets.cfg').read_text();g=(project/'project.godot').read_text();
    for setting, name in [('main_192x192','icon_legacy.png'),('adaptive_foreground_432x432','icon_fg.png'),('adaptive_background_432x432','icon_bg.png'),('adaptive_monochrome_432x432','icon_mono.png')]:
        assert f'launcher_icons/{setting}="res://{name}"' in cfg, setting
    assert 'config/icon="res://icon.png"' in g
    for name,(size,_) in FILES.items():
        with Image.open(project/name) as im:
            im.load(); assert im.size==(size,size), (name,im.size)
            if name in ('icon_fg.png','icon_mono.png'):
                assert im.mode=='RGBA' and im.getchannel('A').getextrema()==(0,255), name
                assert im.getpixel((0,0))[3]==0, name
            else: assert im.convert('RGBA').getchannel('A').getextrema()==(255,255),name
    print('Launcher source icons: all five dimensions, transparency, and export references OK')
    if a.apk:
        with ZipFile(a.apk) as z:
            # Android may resolve a different density for the installer, launcher or splash.
            # Verify every packaged variant, including the density-independent fallback.
            densities={'mipmap':192,'mipmap-mdpi-v4':48,'mipmap-hdpi-v4':72,
                       'mipmap-xhdpi-v4':96,'mipmap-xxhdpi-v4':144,'mipmap-xxxhdpi-v4':192}
            for directory,legacy_size in densities.items():
                for name,(source_size,resource) in FILES.items():
                    if not resource:continue
                    size=source_size*legacy_size//192
                    path=f'res/{directory}/{resource}'
                    with Image.open(project/name) as ref, Image.open(BytesIO(z.read(path))) as got:
                        assert got.size==(size,size), f'wrong packaged dimensions: {path} {got.size}'
                        expected=ref.convert('RGBA').resize(got.size,Image.Resampling.LANCZOS)
                        assert close_to(expected,got), f'wrong packaged pixels: {path}'
                        print('APK launcher resource OK:',path,got.size)
            assert 'res/mipmap-anydpi-v26/icon.xml' in z.namelist(), 'adaptive icon XML missing'
        print('Actual APK launcher resources match all 24 Android density/layer variants')

if __name__=='__main__':main()
