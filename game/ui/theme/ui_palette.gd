class_name UiPalette
extends RefCounted

## The interface's colours (界面重做, DECISIONS「界面样式」): the voxel world's own materials —
## ink, ebony, wood, iron, bronze, lacquer, gold, lantern light, bone paper — so a window reads
## as a thing made of what the maps are made of, and as old as they are (像素界面: rust,
## verdigris, worn-through lacquer). Every UI colour comes from here.

const INK := Color("1d1612")
const EBONY := Color("2e2119")
const EBONY_SIDE := Color("1a120d")
const WOOD := Color("8a5a35")
const WOOD_SIDE := Color("5a3820")
const PLANK := Color("a06a3e")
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
const BUTTON_WOOD := Color("583825")
const BUTTON_SIDE := Color("31190e")
const BUTTON_SUNK := Color("432319")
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
## 打听's hearsay the 见识录 lacks (DECISIONS「打听话题」): a pale, greyed jade, darker and less
## saturated than GOLD, which stays the louder mark (the topics that lead somewhere).
const LORE := Color("9fc2ad")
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
## The 背包's 蓝印花布 (背包页, DECISIONS「背包页」): the dyed cloth, a patch sewn on it, the seam
## round a patch, a row under the pointer and the row read, the undyed thread and the undyed side.
const INDIGO := Color("27405a")
const INDIGO_DEEP := Color("1f3447")
const INDIGO_SEAM := Color("16283a")
const INDIGO_HOVER := Color("314c66")
const INDIGO_LIGHT := Color("3a5876")
const COTTON := Color("c9d6dc")
const UNDYED := Color("e6dcc2")
## A section's patch (plain, under the pointer, not to be had), a place on the body (empty, with
## something in it), a tied corner, and a row's name on the cloth.
const INDIGO_PATCH := Color("2c4763")
const INDIGO_PATCH_HOVER := Color("35557a")
const INDIGO_PATCH_OFF := Color("22374c")
const INDIGO_PLACE := Color("243a50")
const INDIGO_PLACE_ON := Color("32506c")
const INDIGO_KNOT := Color("3c5d7c")
const COTTON_TEXT := Color("e4e9e6")
## The paper tag: the wash behind the thing, a number's tile, better and worse in ink, its nail.
const PAPER_WASH := Color("d9c9a3")
const PAPER_TILE := Color("e3d6b4")
const INK_BETTER := Color("3f7a2c")
const INK_WORSE := Color("a3301f")
const NAIL := Color("3a2b1c")
## On the interaction popup's paper: a jade that reads there (LORE is for the dark window),
## and the light that sweeps down the sheet as a page turns.
const INK_LORE := Color("2f6a55")
const PAPER_SHEEN := Color("ffffff")
## Writing on paper: its lines, and the smaller words beside them.
const UMBER := Color("4a3a28")
const SEPIA := Color("7a6247")
## The focus rim and cursor.
const FOCUS := LANTERN
## A recess cut into the wood (a text field, a scroll track).
const WELL := Color("251b15")
## A name on a plate.
const LIGHT_TEXT := Color("fff3dc")
## The title's voxel letters: the face over two darker side layers.
const LETTER := Color("f1e4c6")
const SIDE_LIGHT := Color("6b3a22")
const SIDE_DARK := Color("2a160d")
## Full-screen dims behind a dialog: warm ink, not blue-black.
const SCRIM := Color(0.06, 0.04, 0.03, 0.9)
const SCRIM_LIGHT := Color(0.06, 0.04, 0.03, 0.72)
## 战斗演出 A (DECISIONS「战斗演出 A」): the shade over the scene in a fight — lighter in a
## 切磋 (the scene reads through), deeper and blood-dark in a 死斗.
const SCRIM_SPAR := Color(0.06, 0.04, 0.03, 0.45)
const SCRIM_LETHAL := Color(0.16, 0.05, 0.04, 0.70)
