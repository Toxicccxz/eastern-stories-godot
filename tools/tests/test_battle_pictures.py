"""The battle's pictures are exactly what tools/ui/battle_pictures.py draws from their sources."""

from __future__ import annotations

import contextlib
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
if str(REPOSITORY) not in sys.path:
    sys.path.insert(0, str(REPOSITORY))
from tools.ui import battle_pictures as pictures  # noqa: E402

K = (*pictures.INKS["k"], 255)
A = (*pictures.INKS["a"], 255)


def shown(canvas: pictures.Canvas) -> list[str]:
    """A canvas as rows of letters, to compare against a drawing typed out."""
    letters = {(*colour, 255): name for name, colour in pictures.INKS.items()}
    return ["".join("." if dot == pictures.CLEAR else letters.get(dot, "?") for dot in row) for row in canvas.rows]


def sheet_of(*drawings: list, cell: int = 5) -> dict:
    return {"cell": cell, "pictures": [{"id": f"sign:test.{number}", "draw": steps} for number, steps in enumerate(drawings)]}


class PenTest(unittest.TestCase):
    def test_box_takes_both_corners_and_stays_on_the_canvas(self) -> None:
        self.assertEqual(shown(pictures.draw(5, [["box", "k", 3, 1, 9, 2]])), [".....", "...kk", "...kk", ".....", "....."])

    def test_a_line_is_whole_and_a_wide_one_grows_right_and_down(self) -> None:
        self.assertEqual(shown(pictures.draw(5, [["line", "k", 1, 0, 0, 4, 4]])), ["k....", ".k...", "..k..", "...k.", "....k"])
        self.assertEqual(shown(pictures.draw(5, [["line", "k", 2, 0, 1, 3, 1]])), [".....", "kkkkk", "kkkkk", ".....", "....."])
        self.assertEqual(shown(pictures.draw(5, [["path", "k", 1, [[0, 0], [4, 0], [4, 4]]]])), ["kkkkk", "....k", "....k", "....k", "....k"])

    def test_disc_arc_oval_and_rays(self) -> None:
        self.assertEqual(shown(pictures.draw(5, [["disc", "k", 2, 2, 1]])), [".....", "..k..", ".kkk.", "..k..", "....."])
        # The pen walks a round line in even steps of its angle and rounds each to a dot: at this
        # size the steps show (a dot more on the left). The pictures are drawn with exactly this.
        self.assertEqual(shown(pictures.draw(5, [["arc", "k", 1, 2, 2, 2, 0, 360]])), [".kkk.", "kk..k", "k...k", "kk..k", ".kkk."])
        self.assertEqual(shown(pictures.draw(5, [["arc", "k", 1, 2, 2, 2, 180, 360]])), [".kkk.", "k...k", "k...k", ".....", "....."])
        self.assertEqual(shown(pictures.draw(5, [["oval", "k", 1, 2, 2, 2, 1, 0, 360]])), [".....", "kkkkk", "k...k", "kkkkk", "....."])
        self.assertEqual(shown(pictures.draw(5, [["rays", "k", 1, 2, 2, 1, 2, [0, 90, 180, 270]]])), ["..k..", "..k..", "kk.kk", "..k..", "..k.."])

    def test_a_shape_is_filled_to_its_edge(self) -> None:
        self.assertEqual(shown(pictures.draw(5, [["shape", "k", [[0, 0], [5, 0], [0, 5]]]])), ["kkkkk", "kkkk.", "kkk..", "kk...", "k...."])
        self.assertEqual(shown(pictures.draw(5, [["shape", "k", [[1, 1], [4, 1], [4, 4], [1, 4]]]])), [".....", ".kkk.", ".kkk.", ".kkk.", "....."])

    def test_rows_paint_dot_by_dot_and_each_step_goes_over_the_last(self) -> None:
        steps = [["box", "k", 0, 0, 4, 4], ["rows", 1, 1, ["a.x", "xma"]], ["dot", "l", 4, 4], ["dots", "d", [[0, 0], [4, 0]]]]
        self.assertEqual(shown(pictures.draw(5, steps)), ["dkkkd", "kak.k", "k.mak", "kkkkk", "kkkkl"])

    def test_an_ink_may_be_thinned(self) -> None:
        self.assertEqual(pictures.ink("a@38"), (*pictures.INKS["a"], 97))
        self.assertEqual(pictures.ink("k"), K)
        self.assertEqual(pictures.ink("x"), pictures.CLEAR)
        for token in ("q", "a@0", "a@101", "a@half", "x@50", ""):
            with self.subTest(token=token), self.assertRaises(pictures.SourceError):
                pictures.ink(token)

    def test_a_bake_is_the_same_on_every_machine(self) -> None:
        # The draft drew 旭日东升's light at 240°, where cos · 5 is a hair under 11.5 in double
        # precision and exactly 11.5 as Godot holds it: the pen rounds as Godot did.
        self.assertEqual(shown(pictures.draw(28, [["arc", "l", 1, 14, 18, 5, 240, 240]]))[14][12], "l")


class SourceTest(unittest.TestCase):
    def refused(self, source: object, name: str = "sample") -> str:
        with self.assertRaises(pictures.SourceError) as caught:
            pictures.Sheet(name, source)
        return str(caught.exception)

    def test_a_bad_source_says_where(self) -> None:
        self.assertIn("sample sign:test.0: step 2", self.refused(sheet_of([["dot", "k", 0, 0], ["blot", "k", 1]])))
        self.assertIn("unknown step 'blot'", self.refused(sheet_of([["blot", "k", 1]])))
        self.assertIn("'box' takes 5 values", self.refused(sheet_of([["box", "k", 0, 0, 1]])))
        self.assertIn("unknown ink 'q'", self.refused(sheet_of([["dot", "q", 0, 0]])))
        self.assertIn("unknown ink 'q'", self.refused(sheet_of([["rows", 0, 0, ["kq"]]])))
        self.assertIn("at least 3", self.refused(sheet_of([["shape", "k", [[0, 0], [1, 1]]]])))
        self.assertIn("nothing is drawn", self.refused(sheet_of([["dot", "k", 9, 9]])))
        self.assertIn("needs 'draw'", self.refused({"cell": 5, "pictures": [{"id": "sign:test.a"}]}))
        self.assertIn("needs 'cell'", self.refused({"pictures": []}))
        self.assertIn("unknown keys ['colour']", self.refused({"cell": 5, "pictures": [{"id": "sign:test.a", "colour": "red", "draw": []}]}))
        self.assertIn("an id of its own", self.refused({"cell": 5, "pictures": [{"id": "a", "draw": [["dot", "k", 0, 0]]}] * 2}))
        self.assertIn("accent is rrggbb", self.refused({"cell": 5, "pictures": [{"id": "a", "accent": "#FF0000", "draw": [["dot", "k", 0, 0]]}]}))

    def test_a_source_of_another_shape_is_refused_by_name(self) -> None:
        one = [{"id": "sign:test.a", "draw": [["dot", "k", 0, 0]]}]
        for source, says in (
            (None, "a source is an object"),
            (7, "a source is an object"),
            ([one], "a source is an object"),
            ({"cell": 5, "pictures": {}}, "'pictures' is a list of at least one picture"),
            ({"cell": 5, "pictures": []}, "'pictures' is a list of at least one picture"),
            ({"cell": 5, "pictures": ["sign:test.a"]}, "a picture is an object"),
            ({"cell": "five", "pictures": one}, "cell and columns: wants a number"),
            ({"cell": None, "pictures": one}, "cell and columns: wants a number"),
            ({"cell": 5.9, "pictures": one}, "cell and columns: wants a whole number, got 5.9"),
            ({"cell": 5, "columns": "two", "pictures": one}, "cell and columns: wants a number"),
            ({"cell": 0, "pictures": one}, "cell and columns are at least 1"),
            ({"cell": 5, "colums": 2, "pictures": one}, "unknown keys ['colums']"),
            ({"cell": 5, "pictures": [{"id": None, "draw": [["dot", "k", 0, 0]]}]}, "a picture needs an id of its own, got None"),
            ({"cell": 5, "pictures": [{"id": 3, "draw": [["dot", "k", 0, 0]]}]}, "a picture needs an id of its own, got 3"),
        ):
            with self.subTest(source=source):
                self.assertIn(f"sample: {says}", self.refused(source))
        # (its name is its sheet's file name, and what the index may later be asked to remove)
        for name in ("Basic", "../basic", "two words", ""):
            with self.subTest(name=name):
                self.assertIn("small letters", self.refused({"cell": 5, "pictures": one}, name))

    def test_a_step_of_another_shape_is_refused_where_it_stands(self) -> None:
        for step, says in (
            ({"dot": "k"}, "a step is a list"),
            ([], "a step is a list"),
            ("dot", "a step is a list"),
            (["dot", "k", 3.7, 2.2], "wants a whole number, got 3.7"),
            (["dot", "k", "1", 2], "wants a number"),
            (["dot", ["k"], 0, 0], "unknown ink"),
            (["dots", "k", [[0, 0], [1.5, 1]]], "wants a whole number, got 1.5"),
            (["box", "k", 0, 0, True, 1], "wants a number"),
            (["line", "k", 1, 0, 0, "four", 4], "wants a number"),
            (["line", "k", 1.5, 0, 0, 4, 4], "wants a whole number, got 1.5"),
            (["line", "k", 1, 0, 0, float("inf"), 4], "wants a number within"),
            (["line", "k", 1, 0, 0, 1e300, 4], "wants a number within"),
            (["path", "k", 1, [[0, 0], [None, 4]]], "wants a number"),
            (["disc", "k", 2, 2, None], "wants a number"),
            (["rays", "k", 1, 2, 2, 0, 2, 90], "'rays' wants a list of degrees"),
            (["rays", "k", 1, 2, 2, 0, 2, ["up"]], "wants a number"),
            (["rows", 0.5, 0, ["k"]], "wants a whole number, got 0.5"),
            # (fainter than the game's import keeps a dot's colour)
            (["dot", "k@7", 1, 1], "a percent, 8 to 100"),
        ):
            with self.subTest(step=step):
                message = self.refused(sheet_of([["dot", "k", 0, 0], step]))
                self.assertIn("sample sign:test.0: step 2 ", message)
                self.assertIn(says, message)
        self.assertEqual(pictures.ink("m@8"), (*pictures.INKS["m"], 20))

    def test_a_sheet_lays_its_pictures_in_rows(self) -> None:
        source = sheet_of(*[[["dot", "k", number, 0]] for number in range(5)])
        source["columns"] = 2
        source["pictures"][3]["accent"] = "7d9a3c"
        sheet = pictures.Sheet("sample", source)
        self.assertEqual(sheet.size(), (10, 15))
        dots = sheet.pixels()
        self.assertEqual([(x, y) for y, row in enumerate(dots) for x, dot in enumerate(row) if dot != pictures.CLEAR], [(0, 0), (6, 0), (2, 5), (8, 5), (4, 10)])
        self.assertEqual(sheet.entry(), {"cell": 5, "columns": 2, "pictures": [f"sign:test.{number}" for number in range(5)], "accents": {"sign:test.3": "7d9a3c"}})

    def test_a_picture_is_drawn_in_one_sheet_only(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            for name in ("first", "second"):
                Path(folder, f"{name}.json").write_text(json.dumps(sheet_of([["dot", "k", 0, 0]])), encoding="utf-8")
            with self.assertRaises(pictures.SourceError) as caught:
                pictures.read_sources(Path(folder))
            self.assertIn("'sign:test.0' is drawn twice: in first and second", str(caught.exception))
            Path(folder, "second.json").write_text("{", encoding="utf-8")
            with self.assertRaises(pictures.SourceError) as caught:
                pictures.read_sources(Path(folder))
            self.assertIn("second.json", str(caught.exception))


class BakeTest(unittest.TestCase):
    def test_a_sheet_reads_back_as_it_was_written(self) -> None:
        dots = [[K, pictures.CLEAR, (*pictures.INKS["a"], 97)], [A, A, pictures.CLEAR]]
        self.assertEqual(pictures.png_pixels(pictures.png_bytes(dots)), dots)
        for other in (b"", b"not a picture", pictures.png_bytes(dots)[:20]):
            with self.subTest(length=len(other)), self.assertRaises((ValueError, pictures.zlib.error, pictures.struct.error)):
                pictures.png_pixels(other)

    def test_bake_writes_what_changed_and_stale_says_what_is_not_baked(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            sources, out = Path(folder, "sources"), Path(folder, "out")
            sources.mkdir()
            Path(sources, "one.json").write_text(json.dumps(sheet_of([["dot", "k", 0, 0]])), encoding="utf-8")
            Path(sources, "two.json").write_text(json.dumps({"cell": 5, "pictures": [{"id": "kind:test", "draw": [["dot", "a", 1, 1]]}]}), encoding="utf-8")
            sheets = pictures.read_sources(sources)
            self.assertEqual(pictures.stale(sheets, out), ["one.png is missing", "two.png is missing", "bake.json is not what the sources give"])
            self.assertEqual(pictures.bake(sheets, out), ["one.png", "two.png", "bake.json"])
            self.assertEqual(pictures.stale(sheets, out), [])
            self.assertEqual(pictures.bake(sheets, out), [])
            index = json.loads(Path(out, "bake.json").read_text(encoding="utf-8"))
            self.assertEqual(index["sheets"], {"one": {"cell": 5, "columns": 8, "pictures": ["sign:test.0"]}, "two": {"cell": 5, "columns": 8, "pictures": ["kind:test"]}})
            self.assertEqual(index["inks"]["a"], "df4a30")

            # A source that changed, a sheet somebody painted over, an index that fell behind.
            Path(sources, "one.json").write_text(json.dumps(sheet_of([["dot", "k", 0, 0]], [["dot", "k", 1, 1]])), encoding="utf-8")
            Path(out, "two.png").write_bytes(b"painted over")
            sheets = pictures.read_sources(sources)
            self.assertEqual(pictures.stale(sheets, out), [
                "one.png is not what tools/ui/pictures/one.json draws", "two.png is not what tools/ui/pictures/two.json draws", "bake.json is not what the sources give",
            ])
            self.assertEqual(pictures.bake(sheets, out), ["one.png", "two.png", "bake.json"])
            self.assertEqual(pictures.stale(sheets, out), [])

            # A source that is gone takes its sheet with it; what the tool did not write stays.
            Path(out, "two.png.import").write_text("[remap]", encoding="utf-8")
            Path(out, "stroke.png").write_bytes(b"another texture of the battle's")
            Path(sources, "two.json").unlink()
            sheets = pictures.read_sources(sources)
            self.assertEqual(pictures.bake(sheets, out), ["bake.json", "two.png (removed)"])
            self.assertEqual(sorted(path.name for path in out.iterdir()), ["bake.json", "one.png", "stroke.png"])
            self.assertEqual(pictures.stale(sheets, out), [])


    def test_bake_removes_only_what_it_wrote(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder, "out")
            sheets = [pictures.Sheet("one", sheet_of([["dot", "k", 0, 0]]))]
            self.assertEqual(pictures.bake(sheets, out), ["one.png", "bake.json"])
            # An index that names what this tool cannot have written is no leave to remove it.
            Path(folder, "victim.png").write_bytes(b"outside the folder")
            Path(out, "Loud.png").write_bytes(b"not a name of this tool's")
            Path(out, "deep").mkdir()
            Path(out, "deep", "one.png").write_bytes(b"in a folder of its own")
            index = json.loads(Path(out, "bake.json").read_text(encoding="utf-8"))
            index["sheets"].update({"../victim": {}, "Loud": {}, "deep/one": {}, "": {}})
            Path(out, "bake.json").write_text(json.dumps(index), encoding="utf-8")
            self.assertEqual(pictures.bake(sheets, out), ["bake.json"])
            self.assertTrue(Path(folder, "victim.png").exists() and Path(out, "Loud.png").exists() and Path(out, "deep", "one.png").exists())
            # With no source at all nothing is baked, and what is baked stays.
            with self.assertRaises(pictures.SourceError):
                pictures.bake([], out)
            self.assertEqual(sorted(path.name for path in out.iterdir()), ["Loud.png", "bake.json", "deep", "one.png"])
            self.assertEqual(pictures.stale(sheets, out), [])


class CommittedTest(unittest.TestCase):
    """What the repository holds."""

    def test_the_baked_sheets_are_what_the_sources_draw(self) -> None:
        self.assertEqual(pictures.stale(pictures.read_sources()), [], "run python -m tools.ui.battle_pictures")
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            self.assertEqual(pictures.main(["--check"]), 0, errors.getvalue())

    def test_every_picture_says_what_it_shows_and_is_of_its_size(self) -> None:
        groups = ("es2:", "perform:", "exert:", "cast:", "scribe:", "conjure:", "kind:", "sign:")
        for sheet in pictures.read_sources():
            for picture_id in sheet.ids:
                with self.subTest(picture=picture_id):
                    self.assertTrue(picture_id.startswith(groups), "an id says what it is a picture of")
                    self.assertEqual(sheet.cell, 16 if picture_id.startswith("sign:") else 28)
                    self.assertTrue(sheet.draws[picture_id], "`draws` says what the picture shows")

    def test_the_preview_colours_every_move_by_its_tag(self) -> None:
        tags = pictures.tags_in_game()
        self.assertEqual(tags["es2:daemon/skill/fonxansword/xu-ri-dong-sheng"], "heavy")
        self.assertEqual(tags["es2:adm/daemons/weapond/slash"], "quick")
        with tempfile.TemporaryDirectory() as folder:
            written = pictures.preview([sheet for sheet in pictures.read_sources() if sheet.name == "basic"], Path(folder))
            self.assertEqual([path.name for path in written], ["basic_paper.png", "basic_dark.png"])
            self.assertTrue(all(len(pictures.png_pixels(path.read_bytes())) > 28 * 8 for path in written))


if __name__ == "__main__":
    unittest.main()
