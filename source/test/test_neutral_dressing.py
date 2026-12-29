"""Ensure the specifically reviewed decorative religious/casket props are not spawned."""
import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / "project" / "scripts"
DECORATIVE_OLD = ("cross", "grave_b", "grave_c", "grave_d", "tomb")
RENDER_CALL = re.compile(r'(?:g?prop|bgs|fg)\("(?:' + "|".join(DECORATIVE_OLD) + r')"')
ROW_CALL = re.compile(r'\["(?:' + "|".join(DECORATIVE_OLD) + r')",\s*[-0-9.]')


class NeutralDressing(unittest.TestCase):
    def test_reviewed_props_no_direct_spawn(self):
        for p in SCRIPTS.glob("*.gd"):
            with self.subTest(file=p.name):
                text = p.read_text()
                self.assertIsNone(RENDER_CALL.search(text))
                self.assertIsNone(ROW_CALL.search(text))

    def test_existing_assets_are_listed(self):
        assets = json.loads((ROOT / "project/data/env.json").read_text())
        for name in ("stone_1", "pillar", "rocks_a", "rocks_b", "rubble"):
            self.assertIn(name, assets)
            self.assertGreater(assets[name]["w"], 0)

    def test_reviewed_unused_textures_excluded_from_android(self):
        export = (ROOT / "project/export_presets.cfg").read_text().split("[preset.1]",1)[0]
        for name in DECORATIVE_OLD:
            for suffix in ("", "_n"):
                self.assertIn(f"tex/{name}{suffix}.png", export)

    def test_legacy_ending_retains_trigger_and_story_reveal(self):
        world = (SCRIPTS / "World.gd").read_text()
        story = (SCRIPTS / "Story.gd").read_text()
        self.assertIn('trig("end",15380,15700,func(): await ending(),func(): return G.flag("boss"))', world)
        self.assertIn('prop("stone_1",15560,-492,1.25,-5)', world)
        self.assertIn('dlg.play("cross")', world)
        self.assertIn('MARGAUX AUBERT.  1877 – 1893.', story)
        self.assertIn('That is my scarf.', story)
        self.assertNotIn("A stone angel in the ice.", story)


if __name__ == "__main__":
    unittest.main()
