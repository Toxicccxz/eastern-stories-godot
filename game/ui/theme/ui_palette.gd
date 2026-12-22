class_name UiPalette
extends RefCounted

## The interface's colours (界面重做, DECISIONS「界面样式」): the voxel world's own materials —
## ink, ebony, wood, iron, bronze, lacquer, gold, lantern light, bone paper — so a window reads
## as a thing made of what the maps are made of, and as old as they are (像素界面: rust,
## verdigris, worn-through lacquer). Every UI colour comes from here.

const INK := Color("1d1612")
const EBONY := Color("553823")
const EBONY_SIDE := Color("2f1d12")
const WOOD := Color("9a683e")
const WOOD_SIDE := Color("6a4428")
const PLANK := Color("b67e4b")
const STONE := Color("6f7a80")
const STONE_SIDE := Color("454d52")
const LACQUER := Color("a3301f")
const LACQUER_SIDE := Color("6b1c12")
const DANGER := Color("4a1712")
const DANGER_SIDE := Color("2a0b08")
const GOLD := Color("e9b84c")
const LANTERN := Color("ffcf6a")
const BONE := Color("f1e4c6")
const MUTED := Color("b8a689")
const DIM := Color("7c6b58")
const WARNING := Color("ff9f86")
## The ordinary button's wood, and the iron used for fittings and scroll thumbs.
const BUTTON_WOOD := Color("7a4f31")
const BUTTON_SIDE := Color("472a1a")
const BUTTON_SUNK := Color("5c3823")
const BUTTON_TEXT := Color("ffedc6")
const BUTTON_LIT := Color("fff7d8")
const BUTTON_BRASS := Color("b08956")
const BUTTON_GOLD := Color("ffda86")
const BUTTON_WASH := Color("ae4419")
const IRON := Color("5b605f")
const IRON_SIDE := Color("2b2e2f")
const RUST := Color("8f4a22")
## A secondary button's bronze and the verdigris on it.
const BRONZE := Color("7a6034")
const BRONZE_SIDE := Color("3d2d16")
const PATINA := Color("4f8f78")
## Our own side in a fight, and what is ours to press there: old brass.
const OURS := Color("b0793c")
## 打听's hearsay the 见识录 lacks (DECISIONS「打听话题」): a pale, greyed tea, darker and less
## saturated than GOLD, which stays the louder mark (the topics that lead somewhere).
const LORE := Color("c9b48c")
## A speech bubble's paper and its darker edge; a key's bone tile.
const PAPER := Color("f1e6c8")
const PAPER_SIDE := Color("a38a5e")
## 声望页: an official's ruled sheet (交情), a secret house's black card, the softer ink of a
## paper's small writing, the dark disc a secret house's crest stands in.
const PAPER_OFFICIAL := Color("e7e9d6")
const PAPER_SECRET := Color("1c1714")
const INK_SOFT := Color("6b5a44")
const CREST_NIGHT := Color("0f0c0a")
const BONE_TILE := Color("d8cdb6")
const BONE_TILE_SIDE := Color("8f8574")
## Every sheet's outline.
const OUTLINE := Color("110b08")
## The interaction window's cloth bookmarks. The bag: paper sheets in a tray of honey wood.
const INDIGO := Color("7a4e2e")
const INDIGO_HOVER := Color("91603a")
const COTTON := Color("dccbad")
const COTTON_TEXT := Color("f3e8d2")
## Honey wood: the light boards things are laid out on (the bag's tray, 声望's wall).
const HONEY := Color("b98a55")
const HONEY_FOOT := Color("d2a76d")
const BAG_LINING := Color("efd9ac")
const BAG_HOVER := Color("f6e6c1")
const BAG_SELECTED := Color("dfba7a")
const BAG_SLOT := Color("e4cd9c")
const BAG_WORN := Color("fbefd0")
const BAG_LINING_FOOT := Color("fdf1d3")
const BAG_INK := Color("6b4a2c")
const BAG_EDGE := Color("a07a48")
## The paper tag: the wash behind the thing, a number's tile, better and worse in ink, its nail.
const PAPER_WASH := Color("d9c9a3")
const PAPER_TILE := Color("e3d6b4")
const INK_BETTER := Color("3f7a2c")
const INK_WORSE := Color("a3301f")
const NAIL := Color("3a2b1c")
## On the interaction popup's paper: a brown that reads there (LORE is for the dark window),
## and the light that sweeps down the sheet as a page turns.
const INK_LORE := Color("7c5220")
const PAPER_SHEEN := Color("ffffff")
## Writing on paper: its lines, and the smaller words beside them.
const UMBER := Color("4a3a28")
const SEPIA := Color("7a6247")
## 一笔 (DECISIONS「一笔」): what is chosen is ink on paper, paper on what is dark; the ordinary
## button a stroke of tea on paper, of light wood on dark. Vermilion (LACQUER) is only for the
## thing to do, dark red (DANGER) for a loss.
const STROKE_INK := Color("2b1c13")
const STROKE_PAPER := Color("f3e0b6")
const STROKE_TEA := Color("d3b07c")
const STROKE_WOOD := Color("8f5f39")
## An order on planks (the fight's panel), where light wood would be lost: thinned ink.
const STROKE_DEEP := Color("2b190f")
const STROKE_WASH := Color("dcbd8a")
## The forecast's word: a win likely, or an even fight (a likely loss is LACQUER).
const VERDICT_GOOD := Color("9c6424")
const VERDICT_EVEN := Color("7d6b58")
## The focus rim and cursor.
const FOCUS := LANTERN
## A recess cut into the wood (a text field, a scroll track).
const WELL := Color("3a2719")
## A name on a plate.
const LIGHT_TEXT := Color("fff3dc")
## The title's voxel letters: the face over two darker side layers.
const LETTER := Color("f1e4c6")
const SIDE_LIGHT := Color("6b3a22")
const SIDE_DARK := Color("2a160d")
## Full-screen dims behind a dialog: warm ink, not blue-black.
const SCRIM := Color(0.06, 0.04, 0.03, 0.9)
const SCRIM_LIGHT := Color(0.06, 0.04, 0.03, 0.5)
## 战斗演出 A (DECISIONS「战斗演出 A」): the shade over the scene in a fight — lighter in a
## 切磋 (the scene reads through), deeper and blood-dark in a 死斗.
const SCRIM_SPAR := Color(0.06, 0.04, 0.03, 0.45)
const SCRIM_LETHAL := Color(0.16, 0.05, 0.04, 0.70)
