"""Generate all launcher variants from the game's existing rendered Margaux and moon art.
Run from any directory: python source/art/launcher_icons.py --project project
Requires Pillow and NumPy. No external images, no new art model, no network.
"""
from pathlib import Path
import argparse
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance


def build(portrait: Image.Image, moon: Image.Image):
    S = 1024
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    # Dark indigo atmosphere; red reflected lunar light is strongest around the head.
    dist = np.hypot(xx-512, yy-398)
    light = np.exp(-(dist/425)**2)
    edge = np.clip(1-dist/775, 0, 1)
    rgb = np.stack([7 + 30*light + 5*edge, 10 + 8*light + 7*edge, 22 + 17*light + 12*edge], -1)
    bg = Image.fromarray(np.uint8(np.clip(rgb,0,255)), 'RGB').convert('RGBA')
    # Real texture from project; shape stays circular and halo is rendered separately.
    disk = moon.convert('RGBA').resize((810,810), Image.Resampling.LANCZOS)
    # Texture has transparent margins; maintain original alpha and project palette.
    da = disk.getchannel('A')
    glow = Image.new('RGBA',(S,S)); mask=Image.new('L',(S,S)); mask.paste(da,(107,40));
    glow.putalpha(mask.filter(ImageFilter.GaussianBlur(56)).point(lambda v: int(v*.4)))
    red = Image.new('RGBA',(S,S),(225,52,45,0)); red.putalpha(glow.getchannel('A'))
    bg.alpha_composite(red); bg.alpha_composite(disk,(107,40))
    # A narrow low-intensity lunar rim without a fabricated character or lettering.
    rim = Image.new('L',(S,S)); d=ImageDraw.Draw(rim);d.ellipse((132,65,892,825),outline=210,width=7)
    rlayer=Image.new('RGBA',(S,S),(255,120,95,0));rlayer.putalpha(rim.filter(ImageFilter.GaussianBlur(5)).point(lambda v:int(v*.45)));bg.alpha_composite(rlayer)
    # Actual transparent, rendered in-game portrait: retain its eyes, hair and scarf.
    crop=portrait.convert('RGBA').crop((0,15,1080,1220))
    # Soft falloff at the outer portrait crop avoids a hard vertical smoke edge.
    ca=np.array(crop.getchannel('A'),dtype=np.float32); xf=np.minimum(np.arange(crop.width),np.arange(crop.width)[::-1]); fade=np.clip(xf/75,0,1); ca*=fade[None,:]; crop.putalpha(Image.fromarray(np.uint8(ca)))
    scale=.87
    face=crop.resize((round(crop.width*scale),round(crop.height*scale)),Image.Resampling.LANCZOS)
    face=ImageEnhance.Contrast(face).enhance(1.06)
    fore=Image.new('RGBA',(S,S)); fore.alpha_composite(face,(43,95))
    # Gentle cool edge light outside the silhouette, not over the face.
    alpha=fore.getchannel('A'); halo=alpha.filter(ImageFilter.GaussianBlur(15)); hv=np.asarray(halo,dtype=np.int16)-np.asarray(alpha,dtype=np.int16)
    halo_layer=Image.new('RGBA',(S,S),(167,198,255,0));halo_layer.putalpha(Image.fromarray(np.uint8(np.clip(hv*1.2,0,150))));
    fg=Image.alpha_composite(halo_layer,fore)
    composed=Image.alpha_composite(bg,fg)
    full=composed.resize((512,512),Image.Resampling.LANCZOS).convert('RGB')
    legacy=full.resize((192,192),Image.Resampling.LANCZOS)
    # Android adaptive icon extends beyond the 72dp visible viewport. 432px = 108dp.
    # Map the 512px visual into its central 288px; safe key features lie within 264px.
    def adaptive(im, fill):
        out=Image.new('RGBA',(432,432),fill); out.alpha_composite(im.resize((288,288),Image.Resampling.LANCZOS),(72,72));return out
    bg_a=adaptive(bg,(13,14,31,255)).convert('RGB')
    fg_a=adaptive(fg,(0,0,0,0))
    # Monochrome image for Android themed launcher. Graphic mark: crescent + eyes + silhouette.
    mono=Image.new('L',(432,432));m=ImageDraw.Draw(mono)
    m.ellipse((112,91,320,299),fill=255);m.ellipse((148,88,323,263),fill=0)
    # condensed silhouette inspired by the central real portrait
    m.ellipse((151,125,281,285),fill=255);m.polygon([(152,206),(281,206),(301,325),(131,325)],fill=255)
    m.ellipse((188,187,202,223),fill=0);m.ellipse((233,187,247,223),fill=0)
    mono_rgba=Image.new('RGBA',(432,432),(255,255,255,0));mono_rgba.putalpha(mono)
    return {'icon.png':full,'icon_legacy.png':legacy,'icon_bg.png':bg_a,'icon_fg.png':fg_a,'icon_mono.png':mono_rgba}


def main():
    ap=argparse.ArgumentParser();ap.add_argument('--project',type=Path,default=Path('project'));ap.add_argument('--portrait',type=Path);ap.add_argument('--moon',type=Path);ap.add_argument('--out',type=Path);a=ap.parse_args()
    files=build(Image.open(a.portrait or a.project/'tex/po_margaux.png'),Image.open(a.moon or a.project/'tex/moon.png'));out=a.out or a.project;out.mkdir(parents=True,exist_ok=True)
    for name,im in files.items():im.save(out/name,optimize=True);print(name,im.size,im.mode)

if __name__=='__main__':main()
