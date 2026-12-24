#!/usr/bin/env python3
"""The battle's small pictures: one for each move, 绝招 and sign, drawn as data and baked to PNG.

    python -m tools.ui.battle_pictures                      bake game/assets/textures/battle/
    python -m tools.ui.battle_pictures --check              fail when a baked sheet is not what its source draws
    python -m tools.ui.battle_pictures --preview build/x    big copies on paper and on the dark, to look at

The game reads only what is baked (BattlePictures: the sheets and bake.json); the sources stay here.
A sheet is written by this tool alone: one changed by hand fails --check, and the next bake draws
it over. Other files in the folder are left as they are.

A source, tools/ui/pictures/<sheet>.json:

    {"cell": 28, "columns": 8, "pictures": [
        {"id": "es2:daemon/skill/fonxansword/feng-hui-lu-zhuan", "draws": "山路绕着峰转",
         "draw": [["shape", "k", [[0, 27], [10, 3], [21, 27]]], ...]}, ...]}

`id` is what the game asks by: a move's action id; `perform:<function>` for a 绝招 (and `exert:`,
`cast:`, `scribe:`, `conjure:` for a 运功, a 法术, a 符, a 神通); `kind:<basic skill>`, the tile of
whatever of that skill nobody has drawn yet; `sign:<group>.<name>`. `draws` says what the picture
shows, for whoever looks at it next. `accent` (rrggbb) is the picture's own colour where the
interface has none to give it (a condition's sign; a move takes its tag's colour). Signs are 16 dots
a side, the rest 28.

A picture is drawn in four inks, so the interface can give it its tag's colour and dim it:
`k` ink, `m` thin ink, `l` light, `a` the accent (`d`: the accent, darker); `x` rubs out. `a@38` is
the accent at 38 percent. Each step paints over the last:

    ["dot", ink, x, y]                       ["dots", ink, [[x, y], ...]]
    ["box", ink, x0, y0, x1, y1]             both corners inside
    ["line", ink, width, x0, y0, x1, y1]     ["path", ink, width, [[x, y], ...]]
    ["disc", ink, cx, cy, r]
    ["arc", ink, width, cx, cy, r, from, to] degrees, 0 to the right, 90 down
    ["oval", ink, width, cx, cy, rx, ry, from, to]
    ["rays", ink, width, cx, cy, r0, r1, [degrees, ...]]
    ["shape", ink, [[x, y], ...]]            a filled outline
    ["rows", x, y, ["..kk..", ...]]          dot by dot, an ink a letter, `.` nothing

A width-2 line is the dot and its right and lower neighbours. The pen is the one the eight first
pictures were drawn with (a Godot draft), kept dot for dot.
"""

from __future__ import annotations

import argparse
import json
import math
import re
import struct
import sys
import zlib
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
SOURCES = REPOSITORY / "tools/ui/pictures"
BAKED = REPOSITORY / "game/assets/textures/battle"
INDEX = "bake.json"

Pixel = tuple[int, int, int, int]
CLEAR: Pixel = (0, 0, 0, 0)
## The inks as the sheets hold them: the game tells them apart by these colours and paints its own.
INKS: dict[str, tuple[int, int, int]] = {
    "k": (0x2B, 0x19, 0x0F),
    "m": (0x8C, 0x6A, 0x4C),
    "l": (0xFF, 0xF6, 0xDE),
    "a": (0xDF, 0x4A, 0x30),
    "d": (0x9C, 0x34, 0x22),
}
CMP_EPSILON = 0.00001
## A sheet's name: its source's and its picture's file name, which the index repeats.
NAME = re.compile(r"[a-z0-9][a-z0-9_-]*")
## The thinnest an ink may be, in percent: Godot's import gives a dot fainter than this
## (alpha under 20 of 255) the colour of the dot beside it, and the game would read another ink.
THINNEST = 8
## The furthest a point may lie from the canvas's corner: a drawing may start outside its
## picture (the centre of a wide arc), not a mile away (a slip of the hand would draw all day).
FURTHEST = 1024


class SourceError(ValueError):
    """A source that cannot be drawn: says which sheet, which picture, which step."""


def _round(value: float) -> int:
    """Half away from zero, as the draft's pen rounded."""
    return int(math.floor(value + 0.5)) if value >= 0 else -int(math.floor(-value + 0.5))


def _f32(value: float) -> float:
    """A point's coordinate as Godot holds it. The draft's pen worked in these, and rounding to
    them also keeps a dot where it is whichever machine bakes: a sine a hair apart on another
    system lands on the same single-precision number."""
    return struct.unpack("f", struct.pack("f", value))[0]


def ink(token: str) -> Pixel:
    name, _, percent = token.partition("@")
    if name == "x" and not percent:
        return CLEAR
    if name not in INKS:
        raise SourceError(f"unknown ink '{token}'")
    alpha = 255
    if percent:
        if not percent.isdigit() or not THINNEST <= int(percent) <= 100:
            raise SourceError(f"ink '{token}': the part after @ is a percent, {THINNEST} to 100")
        alpha = _round(int(percent) * 255 / 100)
    return (*INKS[name], alpha)


class Canvas:
    """A square of dots and the draft's pen."""

    def __init__(self, size: int) -> None:
        self.n = size
        self.rows: list[list[Pixel]] = [[CLEAR] * size for _ in range(size)]

    def dot(self, x: int, y: int, colour: Pixel) -> None:
        if 0 <= x < self.n and 0 <= y < self.n:
            self.rows[y][x] = colour

    def box(self, x0: int, y0: int, x1: int, y1: int, colour: Pixel) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.dot(x, y, colour)

    def line(self, ax: float, ay: float, bx: float, by: float, colour: Pixel, width: int = 1) -> None:
        ax, ay, bx, by = _f32(ax), _f32(ay), _f32(bx), _f32(by)
        steps = int(max(abs(bx - ax), abs(by - ay))) * 2 + 1
        for i in range(steps + 1):
            t = _f32(i / steps)
            x, y = _round(_f32(ax + _f32(_f32(bx - ax) * t))), _round(_f32(ay + _f32(_f32(by - ay) * t)))
            self.box(x, y, x + width - 1, y + width - 1, colour)

    def path(self, points: list[list[float]], colour: Pixel, width: int = 1) -> None:
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            self.line(ax, ay, bx, by, colour, width)

    def disc(self, cx: float, cy: float, r: float, colour: Pixel) -> None:
        for y in range(self.n):
            for x in range(self.n):
                if _f32(math.sqrt(_f32((x - cx) * (x - cx) + (y - cy) * (y - cy)))) <= r:
                    self.dot(x, y, colour)

    def arc(self, cx: float, cy: float, r: float, start: float, end: float, colour: Pixel, width: int = 1) -> None:
        self.oval(cx, cy, r, r, start, end, colour, width)

    def oval(self, cx: float, cy: float, rx: float, ry: float, start: float, end: float, colour: Pixel, width: int = 1) -> None:
        steps = int(abs(math.radians(end - start)) * max(rx, ry) * 2.0) + 2
        for i in range(steps + 1):
            angle = math.radians(start + (end - start) * (i / steps))
            x, y = _round(_f32(cx + _f32(_f32(math.cos(angle)) * rx))), _round(_f32(cy + _f32(_f32(math.sin(angle)) * ry)))
            self.box(x, y, x + width - 1, y + width - 1, colour)

    def rays(self, cx: float, cy: float, r0: float, r1: float, degrees: list[float], colour: Pixel, width: int = 1) -> None:
        for degree in degrees:
            dx, dy = _f32(math.cos(math.radians(degree))), _f32(math.sin(math.radians(degree)))
            self.line(cx + _f32(dx * r0), cy + _f32(dy * r0), cx + _f32(dx * r1), cy + _f32(dy * r1), colour, width)

    def shape(self, points: list[list[float]], colour: Pixel) -> None:
        for y in range(self.n):
            for x in range(self.n):
                if inside(x + 0.5, y + 0.5, points):
                    self.dot(x, y, colour)

    def stamp(self, x0: int, y0: int, rows: list[str]) -> None:
        for dy, row in enumerate(rows):
            for dx, letter in enumerate(row):
                if letter != ".":
                    self.dot(x0 + dx, y0 + dy, ink(letter))


def _near(a: float, b: float) -> bool:
    if a == b:
        return True
    return abs(a - b) < max(CMP_EPSILON * abs(a), CMP_EPSILON)


def _crossing(ax: float, ay: float, bx: float, by: float, px: float, py: float, qx: float, qy: float) -> tuple[float, float] | None:
    """Where the outline's side a–b meets the sight line p–q (Godot's segment test, as the draft's
    pen used it)."""
    ex, ey = bx - ax, by - ay
    length = ex * ex + ey * ey
    if length <= 0:
        return None
    nx, ny = ex / length, ey / length
    cx, cy = px - ax, py - ay
    dx, dy = qx - ax, qy - ay
    cx, cy = cx * nx + cy * ny, cy * nx - cx * ny
    dx, dy = dx * nx + dy * ny, dy * nx - dx * ny
    if (cy < -CMP_EPSILON and dy < -CMP_EPSILON) or (cy > CMP_EPSILON and dy > CMP_EPSILON):
        return None
    if _near(cy, dy):
        return None
    along = dx + (cx - dx) * dy / (dy - cy)
    if along < 0 or along > 1:
        return None
    return ax + ex * along, ay + ey * along


def inside(px: float, py: float, points: list[list[float]]) -> bool:
    """Whether a dot's middle lies in the outline, a dot on its edge counted in."""
    if len(points) < 3:
        return False
    high_x, high_y = max(p[0] for p in points), max(p[1] for p in points)
    low_x, low_y = min(p[0] for p in points), min(p[1] for p in points)
    far_x, far_y = high_x + (high_x - low_x) * 1.221313, high_y + (high_y - low_y) * 1.512312
    crossings = 0
    for i, (ax, ay) in enumerate(points):
        bx, by = points[(i + 1) % len(points)]
        met = _crossing(ax, ay, bx, by, px, py, far_x, far_y)
        if met is not None:
            crossings += 1
            if _near(met[0], px) and _near(met[1], py):
                return True
    return crossings % 2 == 1


def _whole(value: object) -> int:
    if _number(value) != int(value):
        raise SourceError(f"wants a whole number, got {value!r}")
    return int(value)


def _number(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value) or abs(value) > FURTHEST:
        raise SourceError(f"wants a number within ±{FURTHEST}, got {value!r}")
    return value


def _points(value: object, least: int = 1) -> list[list[float]]:
    if not isinstance(value, list) or len(value) < least or any(not isinstance(p, list) or len(p) != 2 for p in value):
        raise SourceError(f"wants a list of [x, y], at least {least}")
    return [[_number(x), _number(y)] for x, y in value]


def draw(size: int, steps: list[list[object]]) -> Canvas:
    canvas = Canvas(size)
    for number, step in enumerate(steps, 1):
        try:
            if not isinstance(step, list) or not step:
                raise SourceError("a step is a list: what to draw, then its values")
            _step(canvas, step)
        except (SourceError, TypeError, ValueError, LookupError, ArithmeticError, struct.error) as error:
            raise SourceError(f"step {number} {json.dumps(step, ensure_ascii=False)}: {error}") from error
    return canvas


def _step(canvas: Canvas, step: list[object]) -> None:
    op = step[0]
    wants = {"dot": 4, "dots": 3, "box": 6, "line": 7, "path": 4, "disc": 5, "arc": 8, "oval": 9, "rays": 8, "shape": 3, "rows": 4}
    if op not in wants:
        raise SourceError(f"unknown step '{op}'")
    if len(step) != wants[op]:
        raise SourceError(f"'{op}' takes {wants[op] - 1} values")
    if op == "rows":
        x, y, rows = step[1:]
        if not isinstance(rows, list) or any(not isinstance(row, str) for row in rows):
            raise SourceError("'rows' wants a list of strings")
        canvas.stamp(_whole(x), _whole(y), rows)
        return
    colour = ink(str(step[1]))
    rest = step[2:]
    if op == "dot":
        canvas.dot(_whole(rest[0]), _whole(rest[1]), colour)
    elif op == "dots":
        for x, y in _points(rest[0]):
            canvas.dot(_whole(x), _whole(y), colour)
    elif op == "box":
        canvas.box(_whole(rest[0]), _whole(rest[1]), _whole(rest[2]), _whole(rest[3]), colour)
    elif op == "line":
        canvas.line(_number(rest[1]), _number(rest[2]), _number(rest[3]), _number(rest[4]), colour, _whole(rest[0]))
    elif op == "path":
        canvas.path(_points(rest[1], 2), colour, _whole(rest[0]))
    elif op == "disc":
        canvas.disc(_number(rest[0]), _number(rest[1]), _number(rest[2]), colour)
    elif op == "arc":
        canvas.arc(_number(rest[1]), _number(rest[2]), _number(rest[3]), _number(rest[4]), _number(rest[5]), colour, _whole(rest[0]))
    elif op == "oval":
        canvas.oval(_number(rest[1]), _number(rest[2]), _number(rest[3]), _number(rest[4]), _number(rest[5]), _number(rest[6]), colour, _whole(rest[0]))
    elif op == "rays":
        if not isinstance(rest[5], list):
            raise SourceError("'rays' wants a list of degrees")
        canvas.rays(_number(rest[1]), _number(rest[2]), _number(rest[3]), _number(rest[4]), [_number(degrees) for degrees in rest[5]], colour, _whole(rest[0]))
    elif op == "shape":
        canvas.shape(_points(rest[0], 3), colour)


class Sheet:
    """One source: its pictures in order, drawn."""

    def __init__(self, name: str, source: object) -> None:
        self.name = name
        if not NAME.fullmatch(name):
            raise SourceError(f"{name}: a source is named in small letters, digits, - and _")
        if not isinstance(source, dict):
            raise SourceError(f"{name}: a source is an object with 'cell' and 'pictures'")
        for key in ("cell", "pictures"):
            if key not in source:
                raise SourceError(f"{name}: needs '{key}'")
        unknown = set(source) - {"cell", "columns", "pictures"}
        if unknown:
            raise SourceError(f"{name}: unknown keys {sorted(unknown)}")
        try:
            self.cell = _whole(source["cell"])
            self.columns = _whole(source.get("columns", 8))
        except SourceError as error:
            raise SourceError(f"{name}: cell and columns: {error}") from error
        self.ids: list[str] = []
        self.accents: dict[str, str] = {}
        self.draws: dict[str, str] = {}
        self.canvases: list[Canvas] = []
        if self.cell < 1 or self.columns < 1:
            raise SourceError(f"{name}: cell and columns are at least 1")
        if not isinstance(source["pictures"], list) or not source["pictures"]:
            raise SourceError(f"{name}: 'pictures' is a list of at least one picture")
        for picture in source["pictures"]:
            if not isinstance(picture, dict):
                raise SourceError(f"{name}: a picture is an object with 'id' and 'draw'")
            picture_id = picture.get("id", "")
            if not isinstance(picture_id, str) or not picture_id or picture_id in self.ids:
                raise SourceError(f"{name}: a picture needs an id of its own, got {picture_id!r}")
            unknown = set(picture) - {"id", "draws", "accent", "draw"}
            if unknown:
                raise SourceError(f"{name} {picture_id}: unknown keys {sorted(unknown)}")
            if not isinstance(picture.get("draw"), list):
                raise SourceError(f"{name} {picture_id}: needs 'draw', its steps")
            try:
                canvas = draw(self.cell, picture["draw"])
            except SourceError as error:
                raise SourceError(f"{name} {picture_id}: {error}") from error
            if all(pixel == CLEAR for row in canvas.rows for pixel in row):
                raise SourceError(f"{name} {picture_id}: nothing is drawn")
            accent = str(picture.get("accent", ""))
            if accent:
                if len(accent) != 6 or any(letter not in "0123456789abcdef" for letter in accent):
                    raise SourceError(f"{name} {picture_id}: accent is rrggbb in small letters, got '{accent}'")
                self.accents[picture_id] = accent
            self.ids.append(picture_id)
            self.draws[picture_id] = str(picture.get("draws", ""))
            self.canvases.append(canvas)

    def size(self) -> tuple[int, int]:
        rows = (len(self.ids) + self.columns - 1) // self.columns
        return min(len(self.ids), self.columns) * self.cell, rows * self.cell

    def pixels(self) -> list[list[Pixel]]:
        width, height = self.size()
        sheet: list[list[Pixel]] = [[CLEAR] * width for _ in range(height)]
        for index, canvas in enumerate(self.canvases):
            left, top = (index % self.columns) * self.cell, (index // self.columns) * self.cell
            for y, row in enumerate(canvas.rows):
                sheet[top + y][left : left + self.cell] = row
        return sheet

    def entry(self) -> dict:
        entry: dict = {"cell": self.cell, "columns": self.columns, "pictures": self.ids}
        if self.accents:
            entry["accents"] = self.accents
        return entry


def read_sources(directory: Path = SOURCES) -> list[Sheet]:
    sheets: list[Sheet] = []
    seen: dict[str, str] = {}
    for path in sorted(directory.glob("*.json")):
        try:
            sheet = Sheet(path.stem, json.loads(path.read_text(encoding="utf-8")))
        except json.JSONDecodeError as error:
            raise SourceError(f"{path.name}: {error}") from error
        for picture_id in sheet.ids:
            if picture_id in seen:
                raise SourceError(f"'{picture_id}' is drawn twice: in {seen[picture_id]} and {sheet.name}")
            seen[picture_id] = sheet.name
        sheets.append(sheet)
    return sheets


def index_of(sheets: list[Sheet]) -> dict:
    return {
        "inks": {name: "%02x%02x%02x" % colour for name, colour in INKS.items()},
        "sheets": {sheet.name: sheet.entry() for sheet in sheets},
    }


def _chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)


def png_bytes(pixels: list[list[Pixel]]) -> bytes:
    height, width = len(pixels), len(pixels[0])
    raw = b"".join(b"\x00" + bytes(value for pixel in row for value in pixel) for row in pixels)
    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + _chunk(b"IHDR", header) + _chunk(b"IDAT", zlib.compress(raw, 9)) + _chunk(b"IEND", b"")


def png_pixels(data: bytes) -> list[list[Pixel]]:
    """The dots of a PNG as png_bytes() writes one; anything else is not a sheet of this tool's."""
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    at, packed, width, height = 8, b"", 0, 0
    while at < len(data):
        (length,), kind = struct.unpack(">I", data[at : at + 4]), data[at + 4 : at + 8]
        body = data[at + 8 : at + 8 + length]
        if kind == b"IHDR":
            width, height, depth, colour, _, _, interlace = struct.unpack(">IIBBBBB", body)
            if (depth, colour, interlace) != (8, 6, 0):
                raise ValueError("not 8-bit RGBA")
        elif kind == b"IDAT":
            packed += body
        at += 12 + length
    raw, stride, rows = zlib.decompress(packed), width * 4, []
    for y in range(height):
        if raw[y * (stride + 1)] != 0:
            raise ValueError("its lines are filtered: another program wrote it")
        line = raw[y * (stride + 1) + 1 : (y + 1) * (stride + 1)]
        rows.append([tuple(line[x * 4 : x * 4 + 4]) for x in range(width)])
    return rows


def _holds(path: Path, pixels: list[list[Pixel]]) -> bool:
    """Whether the sheet at `path` is these dots."""
    try:
        return path.exists() and png_pixels(path.read_bytes()) == pixels
    except (ValueError, zlib.error, struct.error):
        return False


def _listed(out: Path) -> list[str]:
    """The sheets the index in `out` names: the ones this tool wrote there."""
    try:
        names = list(json.loads((out / INDEX).read_text(encoding="utf-8"))["sheets"])
    except (OSError, ValueError, KeyError, TypeError):
        return []
    # (only a name this tool could have written: an index is no leave to remove anything else)
    return [name for name in names if isinstance(name, str) and NAME.fullmatch(name)]


def bake(sheets: list[Sheet], out: Path = BAKED) -> list[str]:
    """Writes every sheet and the index, and removes a sheet whose source is gone; returns what
    changed."""
    if not sheets:
        raise SourceError("no sources: nothing is baked, and what is baked stays")
    out.mkdir(parents=True, exist_ok=True)
    changed: list[str] = []
    gone = [name for name in _listed(out) if name not in {sheet.name for sheet in sheets}]
    for sheet in sheets:
        path, pixels = out / f"{sheet.name}.png", sheet.pixels()
        if not _holds(path, pixels):
            path.write_bytes(png_bytes(pixels))
            changed.append(path.name)
    index = json.dumps(index_of(sheets), ensure_ascii=False, indent="\t") + "\n"
    if not (out / INDEX).exists() or (out / INDEX).read_text(encoding="utf-8") != index:
        (out / INDEX).write_text(index, encoding="utf-8", newline="\n")
        changed.append(INDEX)
    for name in gone:
        for path in (out / f"{name}.png", out / f"{name}.png.import"):
            path.unlink(missing_ok=True)
        changed.append(f"{name}.png (removed)")
    return changed


def stale(sheets: list[Sheet], out: Path = BAKED) -> list[str]:
    """What in `out` is not what the sources draw."""
    wrong: list[str] = []
    for sheet in sheets:
        path = out / f"{sheet.name}.png"
        if not path.exists():
            wrong.append(f"{path.name} is missing")
        elif not _holds(path, sheet.pixels()):
            wrong.append(f"{path.name} is not what tools/ui/pictures/{sheet.name}.json draws")
    index = out / INDEX
    try:
        current = index.exists() and json.loads(index.read_text(encoding="utf-8")) == index_of(sheets)
    except ValueError:
        current = False
    if not current:
        wrong.append(f"{INDEX} is not what the sources give")
    return wrong


# ---------------------------------------------------------------- looking at them (not what the game reads)

PAPER = (0xEF, 0xE2, 0xC2)
DARK = (0x1D, 0x16, 0x0B)
## The tags' colours as the battle draft had them, for the preview alone.
TAG = {"quick": (0xE9, 0xBF, 0x3F), "heavy": (0xDF, 0x4A, 0x30), "guard": (0x5F, 0x9B, 0xD8), "feint": (0xB5, 0x7C, 0xC9), "": (0x8A, 0x7F, 0x72), "perform": (0xF0, 0xC8, 0x60)}
GOLD_PALE, GOLD = (0xF6, 0xDC, 0x8F), (0xD9, 0xA4, 0x41)


def _mix(a: tuple[int, ...], b: tuple[int, ...], t: float) -> tuple[int, int, int]:
    return tuple(_round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def _palette(accent: tuple[int, int, int], dark: bool) -> dict[tuple[int, int, int], tuple[int, int, int]]:
    """The draft's two looks: ink on paper, gold on the dark."""
    if dark:
        return {INKS["k"]: GOLD_PALE, INKS["m"]: _mix(DARK, GOLD, 0.75), INKS["l"]: INKS["l"], INKS["a"]: accent, INKS["d"]: _mix(accent, (0, 0, 0), 0.3)}
    shown = _mix(accent, (0, 0, 0), 0.12)
    return {INKS["k"]: INKS["k"], INKS["m"]: INKS["m"], INKS["l"]: INKS["l"], INKS["a"]: shown, INKS["d"]: _mix(shown, (0, 0, 0), 0.3)}


def tags_in_game() -> dict[str, str]:
    """Each move's tag, from the game's data, to colour the preview as the battle would."""
    tags: dict[str, str] = {}
    common = REPOSITORY / "game/data/common"
    actions = json.loads((common / "combat_actions.json").read_text(encoding="utf-8"))
    for group in actions["race_actions"] + actions["weapon_actions"]:
        for action in group["actions"]:
            tags["es2:%s/%s" % (group["legacy_source"].removesuffix(".c"), action["id"])] = action.get("tag", "")
    for skill in json.loads((common / "skills.json").read_text(encoding="utf-8"))["skills"]:
        for action in skill.get("actions", []):
            tags["es2:%s/%s" % (skill["legacy_source"].removesuffix(".c"), action["id"])] = action.get("tag", "")
    return tags


def preview(sheets: list[Sheet], out: Path, scale: int = 8) -> list[Path]:
    """Each sheet twice over (on paper, on the dark), every picture big and beside it at the tile's
    own size (two dots a dot), so a picture can be judged at both."""
    out.mkdir(parents=True, exist_ok=True)
    tags, written = tags_in_game(), []
    for sheet in sheets:
        gap, small = 6, 2
        wide = sheet.cell * scale + gap + sheet.cell * small + gap * 2
        tall = sheet.cell * scale + gap * 2
        columns = min(len(sheet.ids), 4 if sheet.cell > 16 else 8)
        rows = (len(sheet.ids) + columns - 1) // columns
        for dark in (False, True):
            ground = DARK if dark else PAPER
            image: list[list[Pixel]] = [[(0x3A, 0x30, 0x26, 255)] * (wide * columns) for _ in range(tall * rows)]
            for index, canvas in enumerate(sheet.canvases):
                picture_id = sheet.ids[index]
                tag = "perform" if picture_id.startswith("perform:") else tags.get(picture_id, "")
                accent = TAG[tag]
                if picture_id in sheet.accents:
                    accent = tuple(bytes.fromhex(sheet.accents[picture_id]))
                palette = _palette(accent, dark)
                left, top = (index % columns) * wide + gap, (index // columns) * tall + gap
                for at_x, at_y, times in ((left, top, scale), (left + sheet.cell * scale + gap, top, small)):
                    for y in range(sheet.cell * times):
                        for x in range(sheet.cell * times):
                            r, g, b, a = canvas.rows[y // times][x // times]
                            shown = ground if a == 0 else _mix(ground, palette[(r, g, b)], a / 255)
                            image[at_y + y][at_x + x] = (*shown, 255)
            path = out / f"{sheet.name}_{'dark' if dark else 'paper'}.png"
            path.write_bytes(png_bytes(image))
            written.append(path)
    return written


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="fail when a baked sheet is not what its source draws")
    parser.add_argument("--preview", type=Path, help="write big copies to this folder instead of baking")
    parser.add_argument("--only", help="with --preview: this sheet alone")
    args = parser.parse_args(argv)
    try:
        sheets = read_sources()
    except SourceError as error:
        print(f"battle pictures: {error}", file=sys.stderr)
        return 1
    if args.preview:
        chosen = [sheet for sheet in sheets if args.only in (None, sheet.name)]
        if not chosen:
            print(f"battle pictures: no sheet named '{args.only}'", file=sys.stderr)
            return 1
        for path in preview(chosen, args.preview):
            print(path)
        return 0
    if args.check:
        wrong = stale(sheets)
        for line in wrong:
            print(f"battle pictures: {line} (run python -m tools.ui.battle_pictures)", file=sys.stderr)
        return 1 if wrong else 0
    try:
        changed = bake(sheets)
    except SourceError as error:
        print(f"battle pictures: {error}", file=sys.stderr)
        return 1
    print("battle pictures: %d sheets, %d pictures; %s" % (len(sheets), sum(len(sheet.ids) for sheet in sheets), ", ".join(changed) if changed else "nothing changed"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
