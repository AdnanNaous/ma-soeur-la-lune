#!/usr/bin/env python3
"""Strict actual scene comparison of native and 720-height final grade.
Measured software drawing time is diagnostic, not physical Android FPS.
"""
import json,pathlib,re,sys
from PIL import Image,ImageChops,ImageStat
POINTS={'at_900':(2048,838),'at_2300':(2048,838),'at_4940':(1600,800),
        'at_5040':(1600,800),'at_12000_-484':(1600,800)}
def normalized(a,b):
    return sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)/(3*255)
def compare_pair(a,b):
    if a.size!=b.size:raise ValueError('different capture dimensions')
    a=a.convert('RGB');b=b.convert('RGB')
    for im in (a,b):
        if max(ImageStat.Stat(im).stddev)<2:raise ValueError('blank framebuffer')
    global_diff=normalized(a,b)
    w,h=a.size
    # Check every local clue/geometry region, including dark edges, separately.
    local=[normalized(a.crop((x*w//8,y*h//4,(x+1)*w//8,(y+1)*h//4)),
                      b.crop((x*w//8,y*h//4,(x+1)*w//8,(y+1)*h//4)))
           for y in range(4) for x in range(8)]
    if global_diff>.035 or max(local)>.100:raise ValueError(f'visual parity failed: {global_diff=} {max(local)=}')
    return global_diff,local
def reports(root):
    log=(root/'areas.log').read_text()
    if re.search('SCENE_PROOF_FAIL|SCRIPT ERROR|missing art|REPAIR a place',log):raise ValueError('scene proof failed')
    scene=re.findall(r'^SCENE_PROOF (at_\S+) zone=\S+ quality=2 room=ready stream=ready width=(\d+) height=(\d+) draws=(\d+)$',log,re.M)
    post=re.findall(r'^MOBILE_POST_RENDER (at_\S+) intermediate=(true|false) post_width=(\d+) post_height=(\d+) output_width=(\d+) output_height=(\d+)$',log,re.M)
    world=re.findall(r'^MOBILE_VILLAGE_RENDER (at_\S+) world_height=(\d+) world_width=(\d+)$',log,re.M)
    times=re.findall(r'^SCENE_PROOF_DRAW_TIME (\S+) elapsed_ms=(\d+) wall_elapsed_ms=\d+ completed_frames=3$',log,re.M)
    if any(len(x)!=len(POINTS) or {v[0] for v in x}!=set(POINTS) for x in (scene,post,world)):raise ValueError('missing/duplicate strict render report')
    images={}
    for path in root.rglob('at_*.png'):
        if path.stem in images:raise ValueError('duplicate screenshot')
        images[path.stem]=path
    if set(images)!=set(POINTS):raise ValueError('incomplete screenshot set')
    ss={n:tuple(map(int,v)) for n,*v in scene}
    pp={n:(flag=='true',*map(int,v)) for n,flag,*v in post}
    ww={n:tuple(map(int,v)) for n,*v in world}
    tt={'at_'+n.replace(':','_'):int(ms) for n,ms in times}
    if set(tt)!=set(POINTS):raise ValueError('missing actual three-draw timing')
    return images,ss,pp,ww,tt
def verify(a,b,out):
    ai,as_,ap,aw,at=reports(a);bi,bs,bp,bw,bt=reports(b);rows=[]
    for n,wh in POINTS.items():
        if as_[n][:2]!=wh or bs[n][:2]!=wh or min(as_[n][2],bs[n][2])<=0:raise ValueError('wrong actual draw geometry '+n)
        if aw[n]!=bw[n] or aw[n][0]!=720:raise ValueError('world render changed '+n)
        if ap[n]!=(False,*wh,*wh) or not bp[n][0] or bp[n][2]!=720 or bp[n][3:]!=wh:raise ValueError('final pass route/size incorrect '+n)
        if abs(bp[n][1]-int(wh[0]*720/wh[1]))>2:raise ValueError('post aspect mismatch '+n)
        with Image.open(ai[n]) as x,Image.open(bi[n]) as y:
            mean,tiles=compare_pair(x,y)
        rows.append({'scene':n,'full_resolution':wh,'native_post_pixels':wh[0]*wh[1],
                     'capped_post_size':bp[n][1:3],'capped_post_pixels':bp[n][1]*bp[n][2],
                     'extra_native_blit_pixels':wh[0]*wh[1],'mean_rgb_difference':mean,
                     'local_tile_rgb_differences':tiles,'native_three_draw_ms':at[n],
                     'capped_three_draw_ms':bt[n]})
    out.write_text(json.dumps({'scenes':rows,'note':'Actual software GL still draws; no real Android performance claim.'},indent=2)+'\n')
    print('MOBILE_POST_REAL_SCENE_PAIRS=',len(rows),' FAILURES=0')
if __name__=='__main__':verify(*map(pathlib.Path,sys.argv[1:]))
