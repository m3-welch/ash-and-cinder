"""Unit tests for the repository check scripts. Run: python3 -m unittest discover -s tools/tests"""

import os
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import check_asset_manifest  # noqa: E402
import check_binary_resources  # noqa: E402
import check_player_text  # noqa: E402
import check_sim_purity  # noqa: E402
import check_warning_settings  # noqa: E402
from checks_common import string_literals, strip_gd_line  # noqa: E402


class TempRepo(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()

    def tearDown(self):
        shutil.rmtree(self.root)

    def write(self, rel, text="", binary=None):
        path = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if binary is not None:
            with open(path, "wb") as f:
                f.write(binary)
        else:
            with open(path, "w", encoding="utf-8") as f:
                f.write(text)


class CommonTests(unittest.TestCase):
    def test_strip_removes_strings_and_comments(self):
        self.assertEqual(strip_gd_line('var a = "float # x" # float'), 'var a = "" ')

    def test_string_literals_skip_string_names(self):
        self.assertEqual(string_literals('f(&"accept", "Hello there") # "no"'), ["Hello there"])


class SimPurityTests(TempRepo):
    def test_clean_sim_passes(self):
        self.write("core/sim/a.gd", "var x: int = 3\nvar p: Vector2i = Vector2i(1, 2)\n")
        self.assertEqual(check_sim_purity.check(self.root), [])

    def test_banned_words_fail(self):
        bad = [
            "var f: float = 0",
            "var v := Vector2(1, 2)",
            "var r := Rect2()",
            "var s := sqrt(4)",
            "var n := randi()",
            "var t := Time.get_ticks_usec()",
            "var o := OS.get_name()",
            "var n: Node",
            "get_tree()",
            "Input.is_action_pressed(&\"x\")",
            "FileAccess.open(p, 1)",
            "var h := 0.5",
        ]
        self.write("core/sim/a.gd", "\n".join(bad) + "\n")
        self.assertEqual(len(check_sim_purity.check(self.root)), len(bad))

    def test_combat_subfolder_is_checked(self):
        self.write("core/sim/combat/a.gd", "var f: float = 0\nvar v := Vector2(1, 2)\n")
        self.assertEqual(len(check_sim_purity.check(self.root)), 2)

    def test_comments_strings_and_other_folders_are_ignored(self):
        self.write("core/sim/a.gd", '## no float here\nvar s: String = "float"\n')
        self.write("core/view/b.gd", "var f: float = 1.0\n")
        self.write("tests/core/sim/c.gd", "var f: float = 1.0\n")
        self.assertEqual(check_sim_purity.check(self.root), [])


class PlayerTextTests(TempRepo):
    def test_prose_in_ui_code_fails(self):
        self.write("core/ui/a.gd", 'l.text = "Press Start to play"\n')
        self.assertEqual(len(check_player_text.check(self.root)), 1)

    def test_loc_keys_and_formats_pass(self):
        self.write("core/ui/a.gd", 'l.text = Loc.t("title.prompt")\nvar s := "> %s <"\nvar k := "%s\\n%s"\n')
        self.assertEqual(check_player_text.check(self.root), [])

    def test_dotted_keys_pass_but_sentences_ending_in_a_full_stop_fail(self):
        self.write("core/view/a.gd", 'const K := ["dummy.mode.stand", "access.flash"]\n')
        self.assertEqual(check_player_text.check(self.root), [])
        self.write("core/view/b.gd", 'var s := "Game over. Try again"\n')
        self.assertEqual(len(check_player_text.check(self.root)), 1)

    def test_resource_paths_pass(self):
        self.write("core/app/a.gd", 'const P := "res://core/debug/combat_debug_keys.gd"\n')
        self.write("core/app/b.gd", 'const U := "user://save/profile.json"\n')
        self.assertEqual(check_player_text.check(self.root), [])

    def test_scene_text_fails(self):
        self.write("core/ui/a.tscn", '[gd_scene format=3]\n[node name="L" type="Label"]\ntext = "Hello"\n')
        self.assertEqual(len(check_player_text.check(self.root)), 1)

    def test_debug_tools_are_not_checked(self):
        self.write("core/debug/a.gd", 'var s := "frame time avg"\n')
        self.assertEqual(check_player_text.check(self.root), [])


class BinaryResourceTests(TempRepo):
    def test_binary_files_fail(self):
        self.write("data/a.res", binary=b"RSRC\x00")
        self.write("data/b.tres", binary=b"RSCC\x00")
        self.write("data/c.tres", "[gd_resource format=3]\n")
        self.assertEqual(len(check_binary_resources.check(self.root)), 2)


class WarningSettingsTests(unittest.TestCase):
    def project(self, overrides=None, drop=None):
        values = dict(check_warning_settings.REQUIRED)
        values.update(overrides or {})
        lines = ["[debug]", "", "gdscript/warnings/exclude_addons=true"]
        for k, v in values.items():
            if k != drop:
                lines.append(f"gdscript/warnings/{k}={v}")
        return "\n".join(lines) + "\n"

    def test_required_settings_pass(self):
        self.assertEqual(check_warning_settings.check(self.project()), [])

    def test_loosened_or_missing_settings_fail(self):
        self.assertEqual(len(check_warning_settings.check(self.project({"unsafe_cast": 1}))), 1)
        self.assertEqual(len(check_warning_settings.check(self.project(drop="unused_parameter"))), 1)

    def test_settings_outside_debug_section_do_not_count(self):
        text = "[other]\n" + self.project().replace("[debug]", "")
        self.assertGreater(len(check_warning_settings.check(text)), 0)


class AssetManifestTests(TempRepo):
    HEADER = "path,source,licence,approval_status,approved_on\n"

    def test_listed_and_approved_assets_pass(self):
        self.write("assets/manifest.csv", self.HEADER + "assets/art/a.png,me,CC0,approved,2026-12-13\n")
        self.write("assets/art/a.png", binary=b"\x89PNG")
        self.write("assets/art/a.png.import", "[remap]\n")
        self.assertEqual(check_asset_manifest.check(self.root), [])

    def test_unlisted_unapproved_and_missing_fail(self):
        self.write(
            "assets/manifest.csv",
            self.HEADER + "assets/b.ogg,me,CC0,pending,\nassets/gone.png,me,CC0,approved,2026-12-13\n",
        )
        self.write("assets/b.ogg", binary=b"OggS")
        self.write("core/view/c.png", binary=b"\x89PNG")
        problems = check_asset_manifest.check(self.root)
        self.assertEqual(len(problems), 3, problems)

    def test_folder_entries_cover_their_files(self):
        self.write("assets/manifest.csv", self.HEADER + "assets/font,me,OFL,approved,2026-12-13\n")
        self.write("assets/font/x.ttf", binary=b"\x00")
        self.assertEqual(check_asset_manifest.check(self.root), [])

    def test_bad_columns_fail(self):
        self.write("assets/manifest.csv", "path,licence\n")
        self.assertEqual(len(check_asset_manifest.check(self.root)), 1)


if __name__ == "__main__":
    unittest.main()
