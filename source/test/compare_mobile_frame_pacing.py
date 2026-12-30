#!/usr/bin/env python3
"""Read paired actual draw-completion timings, never infer physical phone FPS."""
import json,math,pathlib,sys

def metrics(rows):
    a=sorted(r['ms'] for r in rows);n=len(a)
    return {k:a[min(n-1,int(n*p))] for k,p in [('median',.5),('p95',.95),('p99',.99)]}
def paired(a,b):
    for d in (a,b):
        assert d['frame_count']==len(d['samples']) and d['frame_count']>=100 and d['actual_draws']>=d['frame_count']-1
        assert d['quality']==2 and d['zone']=='village' and d['advance']>=80
        assert all(math.isfinite(r['ms']) and r['ms']>0 and r['draw_calls']>0 and r['resident_bytes']>=0 and r['pending_bytes']>=0 for r in d['samples'])
        m=metrics(d['samples'])
        assert all(abs(m[k]-d['metrics'][k])<.1 for k in m),'native percentile mismatch'
    assert a['reference'] and not b['reference']
    for k in ('point','frame_count','quality','zone','world_size','post_size'):assert a[k]==b[k],k
    assert abs(a['start_x']-b['start_x'])<=2 and abs(a['advance']-b['advance'])<=max(20,a['advance']*.05),'not the same actual walk'
    ar=[r['texture_share'] for r in a['samples'] if r['texture_share']>=0]
    br=[r['texture_share'] for r in b['samples'] if r['texture_share']>=0]
    assert len(ar)==len(br)>=10 and all(0<=x<=1.00001 for x in ar+br)
    am,bm=metrics(a['samples']),metrics(b['samples'])
    # Software rendering is noisy; publish exact deltas rather than asserting
    # speed from average FPS. Fail a clear regression or worse asset readiness.
    regression=[k for k in ('p95','p99') if bm[k]>max(am[k]*1.15,am[k]+5)]
    readiness_regression=min(br)<min(ar)-.02 or br[-1]<ar[-1]-.02 or b['misses']>a['misses']+1
    exercised=b['upload_yields']+b['eviction_yields']>0
    return {'reference_ms':am,'candidate_ms':bm,'delta_percent':{k:(bm[k]/am[k]-1)*100 for k in am},'reference_min_texture_share':min(ar),'candidate_min_texture_share':min(br),'reference_final_texture_share':ar[-1],'candidate_final_texture_share':br[-1],'regression':regression,'readiness_regression':readiness_regression,'scheduling_exercised':exercised,'result':'FAIL' if regression or readiness_regression else ('MEASURED' if exercised else 'INCONCLUSIVE_NO_SCHEDULING_TRIGGER'),'renderer':'software fixture only; not physical device'}
if __name__=='__main__':
    a,b,out=map(pathlib.Path,sys.argv[1:])
    r=paired(json.loads(a.read_text()),json.loads(b.read_text()))
    out.write_text(json.dumps(r,indent=2)+'\n')
    print(json.dumps(r))
    raise SystemExit(1 if r['result']=='FAIL' else 0)
