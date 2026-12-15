"""An action and a 查看 at one place (DECISIONS「同一处的动作和查看」): on the painted maps
(game/scenes/world/**/*.tscn), every landmark area with a room's service point or a door's wall
within SAME_PLACE (64 px, SharedUiNearby.SAME_PLACE) of it. In the game a look-only landmark there
yields to the action (E / A does it, Tab / Y steps to 查看; hud_same_place_test walks 铁索). The
list is pinned so a new pair is looked at when a map changes: is it one thing in the world, and is
the action what E should do there?

Landmarks marked * have an action of their own (a popup with it); the others are only looked at.
"""

import json
import math
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SAME_PLACE = 64.0

# (map scene, landmark, "service"/"door", its id): one per pair, by scene then landmark.
PINNED = [
    ("canyon/canyon_clifftop", "canyon.road.landmark.chain", "service", "canyon.road.chain"),
    ("canyon/canyon_pass", "canyon.canyon1.landmark.chain", "service", "canyon.canyon1.chain"),
    ("canyon/canyon_stoneroom", "canyon.train.landmark.bookcase", "service", "canyon.train.bookcase"),
    ("choyin/choyin_east", "choyin.fence.landmark.fence", "door", "choyin.fence.door"),
    ("choyin/choyin_town", "choyin.taolin.landmark.note*", "service", "choyin.taolin.new_note"),
    ("chuenyu/castle", "chuenyu.center.landmark.rope", "service", "chuenyu.center.pull"),
    ("chuenyu/chuenyu_main", "chuenyu.trap_castle.landmark.hole", "door", "chuenyu.gate_castle.door"),
    ("chuenyu/chuenyu_main", "chuenyu.trap_castle.landmark.rock", "door", "chuenyu.gate_castle.door"),
    ("chuenyu/chuenyu_main", "chuenyu.trap_castle.landmark.wall", "door", "chuenyu.gate_castle.door"),
    ("chuenyu/chuenyu_main", "chuenyu.west_castle.landmark.vine", "service", "chuenyu.west_castle.climb"),
    ("chuenyu/chuenyu_main", "chuenyu.west_castle.landmark.wall", "service", "chuenyu.west_castle.climb"),
    # 京师·门: the 北门's name board is beside the 杂货铺's door (knocked at only at night, the
    # keeper indoors); the 铁匠铺's seal is on the door that is knocked at — one thing, E knocks.
    ("city/city_main", "city.westdoor1.landmark.notice", "service", "city.westdoor1.gazette"),
    ("snow/snow_highway", "snow.sroad5.landmark.pillars", "service", "snow.sroad5.ink"),
    ("city/city_main", "city.northdoor.landmark.sign", "service", "city.door.sundry"),
    ("city/city_main", "city.street13.landmark.seal", "service", "city.door.smithy"),
    ("fanfang/fanfang_port", "fanfang.dock.landmark.boats", "service", "fanfang.dock.west_jetty"),
    ("goathill/goathill_mountain", "goathill.mroad4.landmark.crack", "service", "goathill.mroad4.rope"),
    ("goathill/goathill_mountain", "goathill.mroad4.landmark.crack", "service", "goathill.mroad4.tarp"),
    ("guanbei/guanbei_town", "guanbei.palace_front.landmark.drums", "door", "guanbei.palace.gate"),
    ("guanbei/guanbei_town", "guanbei.palace_front.landmark.drums", "service", "guanbei.palace_front.knock"),
    ("lancheng/lancheng_street", "lancheng.white_gate.landmark.gate", "service", "lancheng.white_gate.out"),
    ("lancheng/lancheng_terrace", "lancheng.cloud_edge.landmark.clouds", "service", "lancheng.cloud_edge.ride"),
    ("lancheng/lancheng_terrace", "lancheng.whirl.landmark.whirl", "service", "lancheng.whirl.self"),
    ("lancheng/lancheng_terrace", "lancheng.whirl.landmark.whirl", "service", "lancheng.whirl.uncle"),
    ("lancheng/lancheng_terrace", "lancheng.whirl.landmark.whirl", "service", "lancheng.whirl.xiao"),
    ("latemoon/latemoon_manor", "latemoon.latemoon2.landmark.closet*", "service", "latemoon.latemoon2.search"),
    ("niling/niling_dungeon", "niling.corridor.landmark.scratches", "service", "niling.corridor.nail"),
    ("niling/niling_hall", "niling.alchemy.landmark.furnace", "service", "niling.alchemy.coal"),
    ("niling/niling_hall", "niling.front.landmark.scripture", "service", "niling.front.bar"),
    ("niling/niling_master_house", "niling.master.landmark.shelf", "service", "niling.master.back_door"),
    ("oldpine/oldpine_gorge", "oldpine.gorge.landmark.waterfall_fall", "service", "oldpine.gorge.waterfall.water"),
    ("oldpine/oldpine_outdoor", "oldpine.outdoor.landmark.pine_knife_marks*", "door", "oldpine.pine.thicket"),
    ("oldpine/oldpine_south_slope", "oldpine.south_slope.landmark.earth_god", "service", "oldpine.south_slope.paper"),
    ("sanyen/kitchen_house", "sanyen.kitchen.landmark.steampot*", "service", "sanyen.kitchen.steampot"),
    ("village/village_main", "village.lakeside.landmark.boat", "service", "village.lakeside.paddle"),
    ("village/village_seal_chamber", "village.seal_altar.landmark.altar", "service", "village.seal_altar.face"),
    ("village/village_seal_chamber", "village.seal_altar.landmark.altar", "service", "village.seal_altar.keep"),
    ("village/village_seal_chamber", "village.seal_altar.landmark.altar", "service", "village.seal_altar.nail"),
    ("village/village_seal_chamber", "village.seal_altar.landmark.altar", "service", "village.seal_altar.pull"),
    ("village/village_seal_chamber", "village.seal_altar.landmark.altar", "service", "village.seal_altar.recite"),
]

_NODE = re.compile(r'^\[node name="([^"]+)" type="[^"]+"(?: parent="([^"]*)")?')
_EXT = re.compile(r'^\[ext_resource .*path="([^"]+)" id="([^"]+)"')
_SUB = re.compile(r'^\[sub_resource type="(\w+)" id="([^"]+)"')
_PROP = re.compile(r"^(\w+) = (.*)$")


def _vector(value):
    x, y = re.findall(r"-?[\d.]+", value.split("(", 1)[1])[:2]
    return float(x), float(y)


def _parse(path):
    """The scene's nodes by path (with their parent, position and properties), its sub-resources
    and its external resources."""
    nodes, subs, exts = {}, {}, {}
    node = sub = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if match := _EXT.match(line):
            exts[match.group(2)] = match.group(1)
            continue
        if match := _SUB.match(line):
            sub, node = {"type": match.group(1)}, None
            subs[match.group(2)] = sub
            continue
        if match := _NODE.match(line):
            name, parent = match.groups()
            key = "." if parent is None else (name if parent == "." else f"{parent}/{name}")
            node, sub = {"parent": parent, "pos": (0.0, 0.0), "props": {}}, None
            nodes[key] = node
            continue
        if line.startswith("["):
            node = sub = None
            continue
        if not (match := _PROP.match(line)):
            continue
        name, value = match.groups()
        if node is not None:
            if name == "position":
                node["pos"] = _vector(value)
            else:
                node["props"][name] = value
        elif sub is not None:
            sub[name] = value
    return nodes, subs, exts


def _global(nodes, key):
    x = y = 0.0
    while key not in (None, "."):
        node = nodes[key]
        x, y = x + node["pos"][0], y + node["pos"][1]
        key = node["parent"]
    return x, y


def _script(node, exts):
    match = re.search(r'ExtResource\("([^"]+)"\)', node["props"].get("script", ""))
    return exts.get(match.group(1), "") if match else ""


def _id(value):
    return value.strip('&"')


def _landmark_actions():
    """The landmarks with an action of their own (an `action` label or a dial's turns)."""
    acting = set()
    for path in (ROOT / "game" / "data").rglob("*.json"):
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (ValueError, UnicodeDecodeError):
            continue
        if isinstance(data, dict) and isinstance(data.get("landmarks"), list):
            for landmark in data["landmarks"]:
                if isinstance(landmark, dict) and (landmark.get("action") or landmark.get("turns")):
                    acting.add(landmark["id"])
    return acting


def same_place_pairs():
    acting = _landmark_actions()
    scenes = ROOT / "game" / "scenes" / "world"
    found = []
    for path in sorted(scenes.rglob("*.tscn")):
        nodes, subs, exts = _parse(path)
        areas, acts = [], []
        for key, node in nodes.items():
            script = _script(node, exts)
            if script.endswith("world_landmark_area_2d.gd"):
                centre, size = _global(nodes, key), None
                shape = nodes.get(f"{key}/CollisionShape2D")
                if shape is not None:
                    centre = (centre[0] + shape["pos"][0], centre[1] + shape["pos"][1])
                    match = re.search(r'SubResource\("([^"]+)"\)', shape["props"].get("shape", ""))
                    resource = subs.get(match.group(1)) if match else None
                    if resource and resource["type"] == "RectangleShape2D":
                        size = _vector(resource["size"])
                areas.append((_id(node["props"]["landmark_id"]), centre, size))
            elif script.endswith("world_service_point.gd"):
                acts.append(("service", _id(node["props"]["service_id"]), _global(nodes, key)))
            elif script.endswith("world_door.gd"):
                # The wall's path is relative to the door node ("../Terrain/DoorWalls/…").
                wall = node["props"]["wall"].split('"')[1].split("/")
                parts = [] if node["parent"] in (None, ".") else node["parent"].split("/")
                for part in wall[1:] if wall[0] == ".." else wall:
                    if part == "..":
                        parts.pop()
                    elif part != ".":
                        parts.append(part)
                wall_key = "/".join(parts)
                if wall_key in nodes:
                    acts.append(("door", _id(node["props"]["door_id"]), _global(nodes, wall_key)))
        scene = path.relative_to(scenes).with_suffix("").as_posix()
        for landmark, centre, size in areas:
            for kind, act, at in acts:
                if size is None:
                    gap = math.dist(centre, at)
                else:
                    gap = math.hypot(max(abs(at[0] - centre[0]) - size[0] / 2, 0), max(abs(at[1] - centre[1]) - size[1] / 2, 0))
                if gap <= SAME_PLACE:
                    found.append((scene, landmark + ("*" if landmark in acting else ""), kind, act))
    return sorted(found)


class SamePlacePairsTest(unittest.TestCase):
    def test_pairs_pinned(self):
        self.assertEqual(same_place_pairs(), sorted(PINNED))

    def test_the_chain_both_ends(self):
        pairs = same_place_pairs()
        self.assertIn(("canyon/canyon_pass", "canyon.canyon1.landmark.chain", "service", "canyon.canyon1.chain"), pairs)
        self.assertIn(("canyon/canyon_clifftop", "canyon.road.landmark.chain", "service", "canyon.road.chain"), pairs)

    def test_constant_matches_the_game(self):
        source = (ROOT / "game" / "ui" / "world" / "shared_ui_nearby.gd").read_text(encoding="utf-8")
        self.assertIn(f"const SAME_PLACE: float = {SAME_PLACE}", source)


if __name__ == "__main__":
    unittest.main()
