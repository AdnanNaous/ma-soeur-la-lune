#!/usr/bin/env python3
"""Offline transaction-order tests. No gh or network."""
import copy, importlib.util, json, pathlib, tempfile, unittest
from unittest.mock import patch as mockpatch

HERE=pathlib.Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location("promote",HERE/"promote_android_422.py")
p=importlib.util.module_from_spec(spec);spec.loader.exec_module(p)

class PromotionTests(unittest.TestCase):
    def setUp(self):
        self.source="a"*40
        self.previous="ma-soeur-la-lune-4.2.1"
        self.windows="ma-soeur-la-lune-windows-4.2.1"
        self.rows={}
        self.refs={}
        self.writes=[]
        self.latest=1
        def mk(rid,tag,draft,source):
            return {"id":rid,"tag_name":tag,"target_commitish":source,"name":tag,"draft":draft,
                    "prerelease":False,"body":"unchanged",
                    "assets":[{"id":rid*10,"state":"uploaded","name":"test.apk","size":rid,"digest":"sha256:"+str(rid)*64}]}
        self.rows[1]=mk(1,self.previous,False,"b"*40)
        self.rows[2]=mk(2,self.windows,False,"c"*40)
        for edition,old,new in (("full",3,5),("lite",4,6)):
            tag=p.CANONICAL[edition]
            self.rows[old]=mk(old,tag,True,"d"*40)
            self.rows[new]=mk(new,tag+"-native-"+self.source[:12],True,self.source)
        self.pins={"version":"4.2.2","version_code":138,"active_signer_sha256":"ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204","source_sha":self.source,"matrix_run":7,"native_run":8,"native_sha":"e"*40,
                   "prior_full_tag":self.previous, "windows_tag":self.windows, "prior_public":{},
                   "old":{},"new":{}}
        for rid in (1,2):
            r=self.rows[rid];self.pins["prior_public"][r["tag_name"]]={"id":rid,"assets":p.assets(r)}
        for edition,old,new in (("full",3,5),("lite",4,6)):
            self.pins["old"][edition]={"id":old,"source_sha":"d"*40,"assets":p.assets(self.rows[old])}
            self.pins["new"][edition]={"id":new,"title":edition,"notes":"verified","assets":p.assets(self.rows[new])}
        self.tmp=tempfile.TemporaryDirectory()
        self.pinpath=pathlib.Path(self.tmp.name)/"pins.json"
        self.pinpath.write_text(json.dumps(self.pins))
        self.patches=[mockpatch.object(p,"FILE",self.pinpath),mockpatch.object(p,"assert_success",lambda *a:None),
            mockpatch.object(p,"release",lambda rid:copy.deepcopy(self.rows[rid])),
            mockpatch.object(p,"releases",lambda:copy.deepcopy(list(self.rows.values()))),
            mockpatch.object(p,"tag_target",lambda tag:self.refs.get(tag)),
            mockpatch.object(p,"patch",self.do_patch),mockpatch.object(p,"api",self.get_api),mockpatch.object(p,"public_readback",lambda *a:None)]
        for x in self.patches:x.start()
    def tearDown(self):
        for x in reversed(self.patches):x.stop()
        self.tmp.cleanup()
    def get_api(self,path,*args,**kw):
        self.assertTrue(path.endswith("/releases/latest"))
        return copy.deepcopy(self.rows[self.latest])
    def do_patch(self,rid,data):
        self.writes.append((rid,copy.deepcopy(data)))
        r=self.rows[rid]
        r.update({k:v for k,v in data.items() if k!="make_latest"})
        if not r["draft"]:
            self.refs[r["tag_name"]]=r["target_commitish"]
        if data.get("make_latest")=="true":self.latest=rid
        return copy.deepcopy(r)
    def test_read_only(self):
        p.run(False);self.assertEqual(self.writes,[])
    def test_order_and_retry(self):
        before=copy.deepcopy(self.rows)
        p.run(True);self.assertEqual([x[0] for x in self.writes],[4,3,6,5])
        self.assertEqual(self.writes[2][1]["make_latest"],"false")
        self.assertEqual(self.writes[3][1]["make_latest"],"true")
        self.assertEqual(self.latest,5)
        self.assertEqual(self.rows[1],before[1]);self.assertEqual(self.rows[2],before[2])
        for rid in (3,4):self.assertTrue(self.rows[rid]["draft"]);self.assertEqual(self.rows[rid]["assets"],before[rid]["assets"])
        p.run(True);self.assertEqual(len(self.writes),4)
    def test_bad_candidate_pin_never_mutates(self):
        self.rows[5]["assets"][0]["size"]+=1
        with self.assertRaises(AssertionError):p.run(True)
        self.assertEqual(self.writes,[])
    def test_wrong_tag_ref_never_mutates(self):
        self.refs[p.CANONICAL["full"]]="f"*40
        with self.assertRaises(AssertionError):p.run(True)
        self.assertEqual(self.writes,[])
    def test_old_draft_must_stay_private(self):
        self.rows[4]["draft"]=False
        with self.assertRaises(AssertionError):p.run(True)
        self.assertEqual(self.writes,[])
    def test_previous_public_pin_must_match(self):
        self.rows[2]["assets"][0]["size"]+=1
        with self.assertRaises(AssertionError):p.run(True)
        self.assertEqual(self.writes,[])

if __name__=="__main__":unittest.main()
