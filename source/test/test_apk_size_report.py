import pathlib
import tempfile
import unittest
import zipfile
from apk_size_report import summarize


class TestApkSizeReport(unittest.TestCase):
    def test_classify_without_extraction(self):
        with tempfile.TemporaryDirectory() as directory:
            apk = pathlib.Path(directory) / "fixture.apk"
            files = {
                "lib/arm64-v8a/libgodot.so": 1024,
                "assets/.godot/imported/ch_margaux.png-test.astc.ctex": 1000,
                "assets/.godot/imported/lantern.png-test.astc.ctex": 700,
                "assets/clip/title.ogv": 600,
                "assets/audio/outro.ogg": 500,
                "assets/content.pck": 400,
            }
            with zipfile.ZipFile(apk, "w", compression=zipfile.ZIP_STORED) as fixture:
                for name, size in files.items():
                    fixture.writestr(name, b"x" * size)
            report = summarize(apk)
            for group_name, size in [
                ("native_runtime", 1024), ("character_atlases", 1000), ("other_textures", 700),
                ("cinematics", 600), ("audio", 500), ("packed_game_data", 400),
            ]:
                self.assertEqual(report["groups"][group_name]["zip_bytes"], size)
            self.assertEqual(report["entries"], 6)
            self.assertEqual(len(list(pathlib.Path(directory).iterdir())), 1)


if __name__ == "__main__":
    unittest.main()
