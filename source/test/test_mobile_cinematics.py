#!/usr/bin/env python3
"""Checks for cinematic proof implementation; real full-frame proof runs separately."""
import hashlib,json,pathlib,tempfile,unittest,zipfile
from unittest import mock
import stage_mobile_cinematics as c
from verify_mobile_cinematics_apk import verify

class Guard(unittest.TestCase):
    def test_strict_stats(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)/'stats'
            p.write_text('n:1 Y:0.98000 U:0.99000 V:0.99000 All:0.98333 (20)\nn:2 Y:0.97000 U:0.99000 V:0.99000 All:0.97666 (19)\n')
            q=c.quality_stats(p,2)
            self.assertTrue(c.accepted(q,1000,500))
            self.assertFalse(c.accepted(q,1000,960))
            self.assertFalse(c.accepted(dict(q,min_ssim=.949),1000,500))
            self.assertFalse(c.accepted(dict(q,mean_ssim=.9749),1000,500))
            self.assertFalse(c.accepted(dict(q,min_luma_ssim=.939),1000,500))
            self.assertFalse(c.accepted(dict(q,mean_luma_ssim=.969),1000,500))
            with self.assertRaises(ValueError): c.quality_stats(p,3)
            p.write_text('n:2 Y:0.99 U:0.99 V:0.99 All:0.99\n')
            with self.assertRaises(ValueError): c.quality_stats(p,1)
    def test_manifest_and_unchanged(self):
        with tempfile.TemporaryDirectory() as d:
            d=pathlib.Path(d)
            p=d/'keeper2.ogv'
            p.write_bytes(b'original'*100)
            with self.assertRaises(ValueError): c.stage(d,d/'proof')
            with mock.patch.object(c,'probe',return_value={'video':{},'timeline':[1],'audio':[]}), mock.patch.object(c,'run',side_effect=ValueError('test rejection')):
                row=c.stage_clip(p,p,d)
            self.assertFalse(row['changed'])
            self.assertEqual(p.read_bytes(),b'original'*100)
            self.assertEqual(len(row['attempts']),2)
    def test_missing_tool_retains_every_original(self):
        with tempfile.TemporaryDirectory() as d:
            d=pathlib.Path(d)
            payload=b'OggS test source'
            for name in c.CLIPS: (d/name).write_bytes(payload)
            with mock.patch.object(c.shutil,'which',return_value=None):
                proof=c.stage(d,d/'proof.json')
            self.assertEqual(proof['saved_bytes'],0)
            self.assertEqual(len(proof['files']),len(c.CLIPS))
            self.assertEqual(proof['tools'],{})
            for row in proof['files']:
                self.assertFalse(row['changed'])
                self.assertEqual(row['attempts'],[{'status':'tool_unavailable'}])
                self.assertEqual((d/row['clip']).read_bytes(),payload)
    def test_apk_exact_payload_and_proof(self):
        with tempfile.TemporaryDirectory() as d:
            d=pathlib.Path(d)
            apk=d/'app.apk'
            proof=d/'proof.json'
            data=b'OggS simulated'
            rows=[]
            with zipfile.ZipFile(apk,'w') as z:
                for n in c.CLIPS:
                    z.writestr('assets/clip/'+n,data)
                    rows.append({'clip':n,'before_bytes':len(data),'after_bytes':len(data),'changed':False,
                                 'sha256':hashlib.sha256(data).hexdigest()})
            p={'format':1,'files':rows,'saved_bytes':0,'before_bytes':len(data)*len(rows),'after_bytes':len(data)*len(rows)}
            proof.write_text(json.dumps(p))
            self.assertEqual(verify(apk,proof),p['after_bytes'])
            rows[0]['sha256']='0'*64
            proof.write_text(json.dumps(p))
            with self.assertRaises(ValueError): verify(apk,proof)
            rows[0]['sha256']=hashlib.sha256(data).hexdigest()
            rows[0]['changed']=True
            rows[0]['attempts']=[{'status':'rejected'}]
            proof.write_text(json.dumps(p))
            with self.assertRaises(ValueError): verify(apk,proof)

if __name__=='__main__':
    unittest.main()
