#!/usr/bin/env python3
"""Android-only staging of explicit authored Ogg Theora cutscenes.
Keep original resolution, aspect, timing, color metadata and audio packets.
Replace a disposable build input only after full decoded frame comparison.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import math
import pathlib
import re
import shutil
import statistics
import subprocess
import tempfile

CLIPS = ('keeper2.ogv','keeper3.ogv','s_bed.ogv','s_fall.ogv','s_grave.ogv',
         's_ice.ogv','s_last.ogv','s_quarrel.ogv','s_rise.ogv','s_two.ogv','title.ogv')
QUALITIES = (6,7)
MIN_MEAN=.975
MIN_FRAME=.950
MIN_LUMA_MEAN=.970
MIN_LUMA_FRAME=.940
MIN_SAVING=.05

def run(args):
    return subprocess.run(args,text=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE,check=True,timeout=300)

def probe(path):
    data=json.loads(run(['ffprobe','-v','error','-show_streams','-show_format','-show_data_hash','sha256','-of','json',str(path)]).stdout)
    video=[s for s in data['streams'] if s['codec_type']=='video']
    if len(video)!=1 or video[0]['codec_name']!='theora':
        raise ValueError('expected exactly one Theora video')
    if any(s['codec_type'] not in ('audio','video') for s in data['streams']):
        raise ValueError('unsupported stream type')
    v=video[0]
    keys=('codec_name','width','height','pix_fmt','sample_aspect_ratio','display_aspect_ratio',
          'r_frame_rate','time_base','start_time','duration','color_range','color_space','color_transfer','color_primaries')
    fields={k:v.get(k) for k in keys}
    if int(v['width'])<=0 or int(v['height'])<=0 or not v.get('duration'):
        raise ValueError('invalid video dimensions or duration')
    frames=json.loads(run(['ffprobe','-v','error','-select_streams','v:0','-show_frames',
        '-show_entries','frame=best_effort_timestamp_time,pkt_duration_time','-of','json',str(path)]).stdout)['frames']
    timeline=[(f.get('best_effort_timestamp_time'),f.get('pkt_duration_time')) for f in frames]
    if not timeline or any(t[0] is None for t in timeline):
        raise ValueError('missing decoded frame timestamps')
    audio=[s for s in data['streams'] if s['codec_type']=='audio']
    keys=('codec_name','sample_rate','channels','channel_layout','time_base','start_time','duration','extradata_hash')
    af=[{k:s.get(k) for k in keys} for s in audio]
    packets=[]
    if af:
        packets=json.loads(run(['ffprobe','-v','error','-select_streams','a','-show_packets',
            '-show_data_hash','sha256','-show_entries','packet=stream_index,pts,dts,duration,data_hash','-of','json',str(path)]).stdout)['packets']
    return {'video':fields,'timeline':timeline,'audio':af,'audio_packets':packets,
            'duration':data['format'].get('duration')}

def quality_stats(stats_file,frames):
    rows=[]
    for line in stats_file.read_text().splitlines():
        values=dict(re.findall(r'\b(n|Y|U|V|All):([0-9]+(?:\.[0-9]+)?)\b',line))
        if set(values)!={'n','Y','U','V','All'} or int(values['n'])!=len(rows)+1:
            raise ValueError('invalid SSIM frame data')
        vals=[float(values[k]) for k in ('Y','U','V','All')]
        if not all(math.isfinite(v) and 0<=v<=1 for v in vals):
            raise ValueError('invalid SSIM score')
        rows.append(vals)
    if len(rows)!=frames or not rows:
        raise ValueError(f'SSIM proof does not cover every frame: {len(rows)}/{frames}')
    y,u,v,a=zip(*rows)
    return dict(frames=len(rows),mean_ssim=statistics.fmean(a),min_ssim=min(a),
                mean_luma_ssim=statistics.fmean(y),min_luma_ssim=min(y),
                mean_chroma_u_ssim=statistics.fmean(u),mean_chroma_v_ssim=statistics.fmean(v))

def accepted(stats,source_size,candidate_size):
    return (stats['mean_ssim']>=MIN_MEAN and stats['min_ssim']>=MIN_FRAME
            and stats['mean_luma_ssim']>=MIN_LUMA_MEAN and stats['min_luma_ssim']>=MIN_LUMA_FRAME
            and candidate_size<source_size and (source_size-candidate_size)/source_size>=MIN_SAVING)

def digest(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for chunk in iter(lambda:f.read(1<<20),b''):
            h.update(chunk)
    return h.hexdigest()

def stage_clip(source,out,tmpdir):
    before=source.stat().st_size
    prior=probe(source)
    attempts=[]
    for q in QUALITIES:
        candidate=tmpdir/f'{source.stem}-q{q}.ogv'
        result={'quality':q}
        try:
            run(['ffmpeg','-nostdin','-hide_banner','-loglevel','error','-threads','2','-i',str(source),
                '-map','0:v:0','-map','0:a?','-c:v','libtheora','-q:v',str(q),'-c:a','copy',
                '-map_metadata','0','-fps_mode','passthrough','-threads','2','-y',str(candidate)])
            candidate_size=candidate.stat().st_size
            result['bytes']=candidate_size
            if candidate_size>=before or (before-candidate_size)/before<MIN_SAVING:
                result['status']='insufficient_size_saving'
            else:
                after=probe(candidate)
                if prior!=after:
                    result['status']='timing_or_stream_mismatch'
                    result['mismatched_fields']=[k for k in prior if prior[k]!=after[k]]
                    if prior['video']!=after['video']:
                        result['video_mismatched_fields']=[k for k in prior['video'] if prior['video'][k]!=after['video'][k]]
                else:
                    sf=tmpdir/f'{source.stem}-q{q}.ssim'
                    run(['ffmpeg','-nostdin','-hide_banner','-loglevel','error','-threads','2','-i',str(source),
                        '-i',str(candidate),'-lavfi',f'[0:v][1:v]ssim=stats_file={sf}','-an','-f','null','-'])
                    stats=quality_stats(sf,len(prior['timeline']))
                    result.update(stats)
                    if accepted(stats,before,candidate_size):
                        result['status']='accepted'
                        attempts.append(result)
                        new_digest=digest(candidate)
                        candidate.replace(out)
                        return {'clip':source.name,'before_bytes':before,'after_bytes':candidate_size,
                            'sha256':new_digest,'video':prior['video'],'audio_streams':len(prior['audio']),
                            'frames':len(prior['timeline']),'attempts':attempts,'changed':True}
                    result['status']='quality_rejected'
        except (ValueError,KeyError,OSError,subprocess.SubprocessError,json.JSONDecodeError) as exc:
            result.update(status='verification_failed',reason=str(exc)[:400])
        attempts.append(result)
        candidate.unlink(missing_ok=True)
    return {'clip':source.name,'before_bytes':before,'after_bytes':before,'sha256':digest(source),
        'video':prior['video'],'audio_streams':len(prior['audio']),'frames':len(prior['timeline']),
        'attempts':attempts,'changed':False}

def stage(clip_dir,proof):
    if not clip_dir.is_dir():
        raise ValueError('missing clip directory')
    if set(p.name for p in clip_dir.glob('*.ogv'))!=set(CLIPS):
        raise ValueError('unexpected clip manifest; review additions/deletions')
    rows=[]
    tools={}
    for tool in ('ffmpeg','ffprobe'):
        path=shutil.which(tool)
        if path:
            try: tools[tool]={'path':path,'version':run([path,'-version']).stdout.splitlines()[0]}
            except (OSError,subprocess.SubprocessError,IndexError): pass
    tool_ready=len(tools)==2
    with tempfile.TemporaryDirectory(prefix='.mobile-clip-',dir=clip_dir) as d:
        temp=pathlib.Path(d)
        for name in CLIPS:
            path=clip_dir/name
            if tool_ready:
                row=stage_clip(path,path,temp)
            else:
                size=path.stat().st_size
                row={'clip':name,'before_bytes':size,'after_bytes':size,'sha256':digest(path),
                    'video':None,'frames':None,'audio_streams':None,'attempts':[{'status':'tool_unavailable'}],'changed':False}
            rows.append(row)
            print(json.dumps(row,sort_keys=True),flush=True)
    info={'format':1,'tools':tools,'minimum_mean_ssim':MIN_MEAN,'minimum_frame_ssim':MIN_FRAME,
        'minimum_mean_luma_ssim':MIN_LUMA_MEAN,'minimum_frame_luma_ssim':MIN_LUMA_FRAME,
        'before_bytes':sum(r['before_bytes'] for r in rows),'after_bytes':sum(r['after_bytes'] for r in rows),'files':rows}
    info['saved_bytes']=info['before_bytes']-info['after_bytes']
    proof.write_text(json.dumps(info,indent=2,sort_keys=True)+'\n')
    print(f"MOBILE_CINEMATIC_SAVING_BYTES={info['saved_bytes']} FILES={len(rows)}",flush=True)
    return info

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--clip-dir',type=pathlib.Path,required=True)
    p.add_argument('--proof',type=pathlib.Path,required=True)
    p.add_argument('--android-staging',action='store_true',required=True,help='operate only on disposable Android build inputs')
    a=p.parse_args()
    stage(a.clip_dir.resolve(),a.proof.resolve())
