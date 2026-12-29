import unittest
from check_migrated_signing import *
OLD_FIX="a"*64
NEW_FIX="b"*64
VERIFY=f"Verified using v3 scheme (APK Signature Scheme v3): true\nSigner #1 certificate SHA-256 digest: {NEW_FIX}\n"
LINE=f"Signer #1 in lineage certificate SHA-256 digest: {OLD_FIX}\n"+"".join(f"Has {k} capability: {v}\n" for k,v in CAPS.items())+f"Signer #2 in lineage certificate SHA-256 digest: {NEW_FIX}\n"
BAD=f"package: name='{PACKAGE}' versionCode='136' versionName='4.2.0'\nsdkVersion:'29'\nnative-code: 'arm64-v8a'\n"
class TestMigration(unittest.TestCase):
    def test_verified(self):
        self.assertEqual(verify_signing([VERIFY],LINE,NEW_FIX,OLD_FIX),NEW_FIX)
        verify_badge(BAD,"4.2.0","136","135")
    def test_rejections(self):
        for sig,lin,new in [
            (VERIFY.replace(NEW_FIX,OLD_FIX),LINE,NEW_FIX),
            (VERIFY.replace("true","false"),LINE,NEW_FIX),
            (VERIFY+VERIFY,LINE,NEW_FIX),
            (VERIFY,LINE.replace("Has rollback capability: false","Has rollback capability: true"),NEW_FIX),
            (VERIFY,LINE.replace("Has installed data capability: true","Has installed data capability: false"),NEW_FIX),
            (VERIFY,LINE.replace("Has permission capability: false","Has permission capability: true"),NEW_FIX),
            (VERIFY,LINE.replace("Has auth capability: false","Has auth capability: true"),NEW_FIX),
            (VERIFY,LINE.replace("Has shared UID capability: false","Has shared UID capability: true"),NEW_FIX),
            (VERIFY,LINE,OLD_FIX),
            (VERIFY,LINE,OLD),
            (VERIFY,LINE.replace(OLD_FIX,"c"*64),NEW_FIX),
            (VERIFY,LINE+LINE,NEW_FIX),
        ]:
            with self.assertRaises(ValueError): verify_signing([sig],lin,new,OLD_FIX)
        for b in (BAD.replace("'29'","'30'"),BAD.replace("'136'","'135'"),BAD.replace("'4.2.0'","'4.1.2'"),BAD.replace(PACKAGE,PACKAGE+".preview"),BAD+"application-debuggable\n",BAD.replace("'arm64-v8a'","'x86'")):
            with self.assertRaises(ValueError): verify_badge(b,"4.2.0","136","135")
if __name__=="__main__":unittest.main()
