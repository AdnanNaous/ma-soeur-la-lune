import json,os,sys,urllib.request,concurrent.futures as cf
UA={'User-Agent':'indie-game-asset-fetch/1.0'}
def get(u):
    import time
    for k in range(4):
        try: return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
        except Exception as e: err=e; time.sleep(2)
    raise err
def dl(a,res='1k'):
    d='ph/'+a
    try:
        f=json.loads(get('https://api.polyhaven.com/files/'+a))
        r=res if res in f['gltf'] else list(f['gltf'])[0]
        g=f['gltf'][r]['gltf']; os.makedirs(d,exist_ok=True)
        p=d+'/'+a+'.gltf'
        if not os.path.exists(p): open(p,'wb').write(get(g['url']))
        for k,v in g['include'].items():
            q=d+'/'+k; os.makedirs(os.path.dirname(q),exist_ok=True)
            if not os.path.exists(q): open(q,'wb').write(get(v['url']))
        return a,'ok',sum(v['size'] for v in g['include'].values())//1024
    except Exception as e: return a,'ERR '+repr(e)[:100],0
if __name__=="__main__":
  L=sys.argv[1:]
  with cf.ThreadPoolExecutor(5) as ex:
      for r in ex.map(dl,L): print(*r)
