import pathlib, tempfile, unittest, sys
from unittest.mock import patch
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from android_artifact_gate import parse_badging,check_badging,Blocked,Device,find_text_box,PKG
def badge(code=136,sdk=29,version="4.2.0",abi="'armeabi-v7a' 'arm64-v8a'"):
    return f"package: name='{PKG}' versionCode='{code}' versionName='{version}'\nsdkVersion:'{sdk}'\nlaunchable-activity: name='org.godotengine.godot.GodotActivity' label='Game'\nnative-code: {abi}\n"
class GateTests(unittest.TestCase):
    def test_badging(self):
        check_badging(parse_badging(badge()),False,"4.2.0",136)
        check_badging(parse_badging(badge(135,30,"4.1.2")),True,"4.1.2",135)
        for b in [badge(135),badge(sdk=30),badge(abi="'x86_64'"),badge().replace(PKG,PKG+".preview")]:
            with self.assertRaises(Blocked):check_badging(parse_badging(b),False,"4.2.0",136)
    def test_physical_rejected(self):
        with self.assertRaises(Blocked):Device("R58N1111222")
    def test_abi_probe(self):
        d=Device("emulator-5554")
        with patch.object(d,"shell",side_effect=["1","30","x86_64,arm64-v8a","libndk_translation.so"]),patch.object(d,"adb",return_value=""):
            d.probe(30)
        with patch.object(d,"shell",side_effect=["1","29","x86_64,x86","0"]):
            with self.assertRaisesRegex(Blocked,"UNSUPPORTED_TEST_ENVIRONMENT"):d.probe(29)
        with patch.object(d,"shell",side_effect=["1","30","x86_64,arm64-v8a","libndk_translation.so"]),patch.object(d,"adb",return_value="package:/data/app/test/base.apk"):
            with self.assertRaisesRegex(Blocked,"already has"):d.probe(30)
    def test_ocr_exact_text(self):
        tsv="level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext\n5\t1\t1\t1\t1\t1\t10\t20\t30\t20\t90\tNew\n5\t1\t1\t1\t1\t2\t50\t20\t40\t20\t90\tGame\n"
        with patch("android_artifact_gate.run",return_value=tsv):
            self.assertEqual(find_text_box(pathlib.Path("fixture.png"),"New Game"),(50,30))
            self.assertIsNone(find_text_box(pathlib.Path("fixture.png"),"Delete save"))
if __name__=="__main__":unittest.main()
