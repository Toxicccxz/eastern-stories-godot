# License and Provenance Evidence

This file is an evidence ledger, not legal advice or a commercial-clearance opinion.

## Native Eastern Stories Godot code

- Root `LICENSE`: **absent** at the Phase 10A baseline.
- No repository file grants a license for the native project as a whole.
- Decision: do not create a root license without an explicit owner decision.
- Status: **UNRESOLVED**.

## Authoritative `reference/es2`

The facts on file (no conclusion about what they permit is drawn here):

- `reference/es2` is a 2016 packaging, **ES2 WebMUD** (a web front end around the mudlib).
  `reference/es2/README` ends with “Created by Raymond Xie, published under MIT license.”, and
  `reference/es2/LICENSE` is MIT text naming “Copyright (c) 2014-2016 The Wekan Team.” Both belong to
  that packaging; neither names the mudlib's authors.
- The mudlib's own notice, `reference/es2/mudlib/doc/help/about` (lines 9–12), says the game part —
  all LPC code under the mudlib, the game's help files and the data they produce — belongs to its
  authors (where the author cannot be told, jointly to the game's developers), and may not be
  reproduced outside the game without the author's consent or, where the author is unknown, the
  admin's. `reference/es2/mudlib/README` thanks the original author Annihilator (06/15/95) and points
  to a FluffOS fork by floatinghotpot.
- So the MIT statements and the mudlib's notice point in opposite directions: the packaging says MIT,
  the content's own 1995-era notice restricts reproduction. Whether the original authors ever
  released the mudlib under MIT, and what it would cover, is **not verified**.
- What the game uses: room descriptions, NPC lines, martial-arts move text, item text and the
  world itself are ported from the mudlib into `game/data/` and ship with the game; a review in
  2026-11 measured about 40 % of the long text in `game/data/` as ES2's own words.
- The reference tree is read-only and outside the Godot export root; the GitHub repository that
  holds it is public.
- Status: **UNRESOLVED**. This must be settled before any public distribution of the game (the owner's
  call; see STATUS 待决定).

## Godot AI addon

- Vendored locations: `game/addons/godot_ai/` and duplicate repository evidence at
  `game/godot-ai-LICENSE.txt`.
- Both local license texts are MIT License, “Copyright (c) 2025 Godot AI contributors.”
- `game/addons/godot_ai/plugin.cfg` currently identifies addon version **4.6.8**.
  The [official v4.6.8 release](https://github.com/hi-godot/godot-ai/releases/tag/v4.6.8)
  points to upstream commit `a4ea572a052938d789604631da68430210cb817d`; all 351 local files
  match that tag's Git blob hashes (checked 2026-12-28).
- The release manifest, its signature and the ZIP SHA-256 were **not checked**. The old 4.0.1
  hashes and 283-file comparison are historical only; see
  [vendor provenance](GODOT_AI_DEVELOPMENT.md#vendor-provenance).
- The retained 4.0.4 -> 4.2.3 update received a bounded independent dependency review in
  the [Snow Martial Final Audit](../migration/PHASE_SNOW_MARTIAL_PROGRESSION_II_FINAL_AUDIT.md#godot-ai-and-project-configuration).
  It is not Liuh-Ken gameplay or part of P2R2. The later updates (4.2.3 -> 4.4.0 ->
  4.4.2 -> 4.6.7 -> 4.6.8) had no independent code review.
- The existing [release sanitizer](../../tools/build/prepare_release_project.py) removes the
  development addon, duplicate license file and helper/plugin activation from production output.
  Local MIT notices do not establish a license or commercial clearance for the project as a whole.

## Godot Engine/runtime

- CI downloads the official Godot 4.8 editor/templates from the `godotengine/godot-builds`
  release and verifies the official `SHA512-SUMS.txt` entry.
- Godot 4.8 `LICENSE.txt` is MIT and identifies “Copyright (c) 2014-present Godot Engine
  contributors” and “Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.”
- Exported platform artifacts contain the Godot runtime even though engine binaries/templates are not
  committed to this repository. A future distributable release must carry the required notice.

## Other current assets

OpenAI ImageGen generated `game/assets/textures/title/snow_terrace.png` from the project's
own Snow Town concept. Godot renders the traveler, path and meadow in the foreground.
The nine rotating views use the game's existing voxel maps, lighting, actors and effects.
The misty marsh draws on ES2's `d/choyin/cloudpool.c`. Its egrets already inhabit the game's
`choyin.east` map. The dock at dawn, the campfire at night and the inn's hanging pot come
from the project's own `native:fanfang/dock`, `native:guanbei/camp` and `native:guanbei/inn_hall`.
No frames from the video reference are included.

Besides this landscape and the fonts, portraits and baked pictures listed below, tracked image files under `game/`
outside `addons/` are two:

- `game/icon.svg`, the project icon: Godot's default new-project icon (the Godot logo), **not**
  project-made — a placeholder to replace with the game's own icon before release (the Godot logo
  is published by the Godot project under CC BY 4.0);
- `game/scenes/world/common/placeholder_terrain.png` (project-made), the flat-colour placeholder atlas of the 2D
  terrain TileSet ([TERRAIN_TILES](../migration/TERRAIN_TILES.md)).

No model or external art/audio pack is tracked; the audio is the project-made set and the AI-assisted music below.
This inventory is not a guarantee about future content.

## Audio (project-made)

- `game/assets/audio/battle/` — twelve short sounds for the fight (DECISIONS「战斗拍数 C」「战斗演出 C」「战斗观感 A」):
  `clapper.wav`, `whoosh.wav`, `thud.wav`, `crack.wav`, `clang.wav`, `drum.wav`, `seal.wav`, the
  ring's `brush.wav`, `gong.wav`, `scrape.wav`, and the weapons' layers
  `slice.wav`, `thock.wav`.
- Origin: synthesized by [tools/audio/synth_battle_sounds.py](../../tools/audio/synth_battle_sounds.py)
  from sines and filtered noise with the Python standard library alone, a fixed seed per file; no
  recording, sample pack or outside material went into them. Rerunning the script reproduces them
  byte for byte. Project-made: no outside licence applies.
- `game/assets/audio/scene/` contains six stereo Ogg Vorbis sounds at 48 kHz for the story
  scenes. Codex synthesized `wind_chime`, `dive`, `stone_impact`, `silk`, `draw_blade` and
  `gorge_wind` from oscillators, decaying harmonics and filtered noise with NumPy (seed 12)
  for the 隘口夺匣 rehearsal. The source is `build/pass-film-study/sounds.py` in the main
  checkout (git-ignored). FFmpeg encoded the renders with libvorbis at quality 6.
  No external recordings or samples went into these six sounds.

- `game/assets/audio/scene/chant.wav` is a wordless chorus for the temple offering.
  [The audio script](../../tools/audio/synth_battle_sounds.py) synthesizes five voices
  with harmonics, vowel resonances and delayed reflections at 44.1 kHz. All sounds
  are project-made without external samples.

## Music (AI-assisted)

- `game/assets/audio/music/snow_town_day.ogg` — 雪亭镇's day theme (DECISIONS「声音底座」), 75.79 s,
  Ogg Vorbis 48 kHz stereo, looped whole. **Composed and rendered by Muse (muse.ai, an AI
  assistant)** in the side chat「Eastern Stories 音乐」on 2026-12-12 (version v5 A), from this
  project's briefs, chosen by the owner after five rounds. By Muse's own account it has no music
  model: it writes the notes as event lists in scripts and renders them with physical-model and
  modal synthesis (numpy / scipy / ffmpeg); no sample, soundfont, recording or third-party music
  service went into it. The melody, harmony and motifs are original; Animal Crossing and Stardew
  Valley were named as references for mood and instrumentation only. Muse keeps the scripts,
  stems and a 24-bit master in its workspace (`workspace/music/xueting_day_v5/a/`).
- `game/assets/audio/music/forest_day.ogg` (山林, 80.0 s) and `title_theme.ogg` (标题, 72.0 s) —
  composed and rendered the same way by Muse in the same side chat on 2026-12-12, following its
  「音乐风格定版卡」 (workspace `music/batch1/forest/`, `title/`), chosen by the owner the same day.
  Ogg Vorbis 48 kHz stereo, looped whole, about -18 LUFS.
- It is AI-generated content and must be disclosed as such on a store page (Steam's AI content
  disclosure, which lists sound).

## Ambience and footsteps (CC0 recordings)

The world's own sounds (DECISIONS「环境声」), chosen and downloaded 2026-12-12 with the owner's
approval of the list. Every source is **CC0 1.0** (public domain dedication, checked on its
page); nothing needs credit, the authors are named here anyway. From Freesound the files are
the site's public high-quality previews (Ogg / MP3), not the uploaded originals.
`build/ambience/kit/process.py` (main checkout, git-ignored) cut each loop from the steadiest
stretch, crossfaded its tail into its head so it loops without a seam, normalised it to -16
LUFS (one-shots too) and encoded it as Ogg Vorbis 44.1 kHz. Files:
`game/assets/audio/ambience/<name>.ogg`.

| file | Freesound | author | title | used for |
|---|---|---|---|---|
| `town_crowd.ogg` | [256525](https://freesound.org/people/Evert%20ten%20Ham/sounds/256525/) | Evert ten Ham | Suzhou Shan Tang Old Town Street | 街市的人声 |
| `inn_murmur.ogg` | [675071](https://freesound.org/people/craigsmith/sounds/675071/) | craigsmith | S11-23 Group of men murmur in indoor space; dice & chips | 客栈、茶馆、赌坊里 |
| `birds_river.ogg` | [463903](https://freesound.org/people/BurghRecords/sounds/463903/) | BurghRecords | Birds In Spring (Scotland) | 白天的鸟 |
| `dawn_chorus.ogg` | [466242](https://freesound.org/people/richwise/sounds/466242/) | richwise | Dawn chorus - Hampshire countryside Springtime | 山野的鸟 |
| `night_village.ogg` | [400353](https://freesound.org/people/savvah/sounds/400353/) | savvah | Village Night Crickets | 街市的夜 |
| `night_backyard.ogg` | [405304](https://freesound.org/people/kyles/sounds/405304/) | kyles | country village backyard crickets birds owl distant rooster | 市镇、村子的夜 |
| `night_still.ogg` | [637147](https://freesound.org/people/kyles/sounds/637147/) | kyles | air tone village night very quiet light breeze | 很静的夜 |
| `night_forest.ogg` | [328293](https://freesound.org/people/felix.blume/sounds/328293/) | felix.blume | Forest at night, crickets, cicadas and insects | 林子、山野的夜 |
| `frogs.ogg` | [135561](https://freesound.org/people/felix.blume/sounds/135561/) | felix.blume | Toads and frogs are singing at night in the pond | 水边的夜 |
| `wind_forest.ogg` | [563571](https://freesound.org/people/Cinetony/sounds/563571/) | Cinetony | Wind in forest with creaking tree | 林间、山上的风 |
| `leaves.ogg` | [523389](https://freesound.org/people/Anya_Media/sounds/523389/) | Anya_Media | Forest, close up of trees rustling in the wind | 树叶 |
| `wind_howl.ogg` | [573194](https://freesound.org/people/TRP/sounds/573194/) | TRP | Window moans howl winter cold | 高处、草原、洞外的风 |
| `stream.ogg` | [446019](https://freesound.org/people/BurghRecords/sounds/446019/) | BurghRecords | Gentle Stream Natural Stream Sound | 溪水、湖边 |
| `river.ogg` | [869104](https://freesound.org/people/bassimat/sounds/869104/) | bassimat | Mountain Stream Flowing Past from the Riverbank, Boscoverde | 河、峡谷 |
| `waterfall.ogg` | [321886](https://freesound.org/people/nsmusic/sounds/321886/) | nsmusic | Waterfall | 瀑布 |
| `rain.ogg` | [525046](https://freesound.org/people/speakwithanimals/sounds/525046/) | speakwithanimals | Rain Slowly Passing TREATED LOOP | 室外的雨 |
| `rain_roof.ogg` | [833924](https://freesound.org/people/bassimat/sounds/833924/) | bassimat | Rain on the House Roof Window #001 | 屋里听雨 |
| `stove.ogg` | [532191](https://freesound.org/people/mcmikai/sounds/532191/) | mcmikai | Fire in the stove | 厨房的灶火 |
| `smithy.ogg` | [137836](https://freesound.org/people/thefilmbakery/sounds/137836/) | thefilmbakery | Blacksmith Workshop | 铁匠铺 |
| `cave_drips.ogg` | [162116](https://freesound.org/people/editor_adp/sounds/162116/) | editor_adp | Water Dripping (Large Echo) | 山洞 |
| `temple_bell.ogg` | [131348](https://freesound.org/people/nahmandub/sounds/131348/) | nahmandub | Bell at Daitokuji temple, kyoto | 寺院的钟（偶尔） |
| `horse_cart.ogg` | [538438](https://freesound.org/people/bruno.auzet/sounds/538438/) | bruno.auzet | horse with old cart | 马市（偶尔） |
| `owl.ogg` | [465697](https://freesound.org/people/Breviceps/sounds/465697/) | Breviceps | Owl Hoot | 夜里的猫头鹰（偶尔） |
| `hens.ogg` | [346961](https://freesound.org/people/evsecrets/sounds/346961/) | evsecrets | Chickens clucking and rooster | 村子的鸡（偶尔） |

- `game/assets/audio/footsteps/step_<stone|wood|grass|soft>_00N.ogg` — Kenney「Impact Sounds」
  1.0 (kenney.nl, 2019, **CC0 1.0** per its License.txt): `footstep_concrete` → stone,
  `footstep_wood` → wood, `footstep_grass` → grass, `footstep_carpet` → soft (earth paths),
  five each, unchanged but renamed.

## Fonts

The fonts below are bundled for the interface (界面重做, DECISIONS「界面样式」), each with its licence
beside it; the system's fonts fill in glyphs they lack (Godot's system fallback).

- `game/assets/fonts/LXGWWenKaiLite-Medium.ttf` — 霞鹜文楷 Lite Medium, from
  [lxgw/LxgwWenKai-Lite](https://github.com/lxgw/LxgwWenKai-Lite) release v1.530 (13,801,408
  bytes, SHA-256 `9282063131640c9558a102560cf6d6f8ecc4bb441e74f2bcff032ce4786238d0`). SIL Open
  Font License 1.1, `game/assets/fonts/OFL-LXGWWenKaiLite.txt` (reserved names 霞鹜 / LXGW; the
  font is used unmodified).
- `game/assets/fonts/fusion-pixel-12px-proportional-zh_hans.otf.woff2` — 缝合像素 12 px
  proportional, Simplified Chinese, from [TakWolf/fusion-pixel-font](https://github.com/TakWolf/fusion-pixel-font)
  release 2026.10.25, `fusion-pixel-font-12px-proportional-otf.woff2-v2026.10.25.zip` (font
  701,520 bytes, SHA-256 `b67eb7aa592622e5bc1152b800d32404bb887a1e3a2e669b0c2a873d388590d6`). SIL Open Font License 1.1,
  `game/assets/fonts/OFL-FusionPixel.txt`; used unmodified for the pixel interface's text.
- `game/assets/fonts/fusion-pixel-12px-proportional-zh_tw.otf.woff2` — 缝合像素 12 px
  proportional, Traditional Chinese in Taiwan's standard glyph forms, from the same release and
  archive (font 707,536 bytes, SHA-256 `f533986a872978ebe94f7d6fbf8f2ddac0d300b8b726b7cec45458b0da343472`).
  SIL Open Font License 1.1, the same `OFL-FusionPixel.txt` (the archive's OFL.txt is identical);
  used unmodified for the interface's text in 繁體中文.
- `game/assets/fonts/fusion-pixel-12px-proportional-ko.otf.woff2` — 缝合像素 12 px
  proportional, Korean (its Hangul from Galmuri, all 11,172 syllables; proportional curly
  quotes; Han characters in Korean forms), from the same release and archive (font 698,044
  bytes, SHA-256 `4dadf6770d9a0bbe4e78dbd7aeb0a5d5c763f495f21e190faec61ba1aefdb544`). SIL Open
  Font License 1.1, the same `OFL-FusionPixel.txt`; used unmodified for the interface's text in
  한국어.
- `game/assets/fonts/fusion-pixel-12px-proportional-ja.otf.woff2` — 缝合像素 12 px
  proportional, Japanese glyph forms (all 6,355 kanji of JIS X 0208, kana, proportional curly
  quotes), from the same release and archive (font 703,028 bytes, SHA-256
  `089801509cc8eefeb811af9142de5a1aa3a9eab3768e319f1ef163fa8045110f`). SIL Open Font License 1.1,
  the same `OFL-FusionPixel.txt`; used unmodified for the interface's text in 日本語.
- `game/assets/fonts/ZhiMangXing-Regular.ttf` — 志莽行书 (Zhi Mang Xing), from the
  [google/fonts](https://github.com/google/fonts/tree/main/ofl/zhimangxing) repository, `ofl/zhimangxing`
  (4,063,532 bytes, SHA-256 `644e0cae9b40f0b10ab729a01bd32032e3973bac22be3dccae01bf6ae7fde969`). SIL Open Font License 1.1,
  `game/assets/fonts/OFL-ZhiMangXing.txt`; used unmodified for a place's name on the title.
- `game/assets/fonts/Cinzel-VariableFont_wght.ttf` — Cinzel (variable weight 400–900), from the
  [google/fonts](https://github.com/google/fonts/tree/main/ofl/cinzel) repository, `ofl/cinzel/Cinzel[wght].ttf`
  (125,468 bytes, SHA-256 `f4d83d34d1f6c741193e4acf4b3dff9531e5a67b6aa65228d00a7db72a4e0f34`). SIL Open Font
  License 1.1, `game/assets/fonts/OFL-Cinzel.txt`; used unmodified for the title's Latin lettering
  (the English title's mask at weight 700, the line EASTERN STORIES under the Chinese title).
- `game/assets/textures/title/logo_*.png`, `seal_zh_CN.png` — the title's lettering masks, text
  rendered by `tools/ui/bake_title_logo.gd` (project-made images of glyphs): 东方故事 from
  云峰飞云体 (Yunfeng Feiyun, 云峰字库's second free-for-commercial-use face; the foundry's release
  note on ZCOOL, <https://www.zcool.com.cn/work/ZNjA3NjgyODQ=.html>: free commercial use with no
  limit of scope within the law, no modifying or reselling the font; file `云峰飞云体.ttf`,
  7,928,516 bytes, SHA-256 `26118f4c0af4ebe5aa71ee2d68284983031f0798693ba3829285685e641a1a5f`,
  fetched from the [jaywcjlove/free-font](https://github.com/jaywcjlove/free-font) collection —
  **the font file is not shipped or modified, only the four characters' image**; confirm the
  foundry's terms again before release), EASTERN STORIES from Cinzel and 侠 from 霞鹜文楷 (both
  OFL).
- `game/assets/textures/title/logo_ko.png` — the Korean title's lettering mask, 동방이야기 rendered
  by the same tool from 추사 사랑체 Bold (ChusaLoveBold, made and opened by 예산군 Yesan County
  under 공공누리 제1유형 (KOGL Type 1: commercial use and derivative works allowed, source must be
  credited); listed on [눈누](https://noonnu.cc/font_page/883), file `ChusaLoveBold.woff2` from
  `cdn.jsdelivr.net/gh/projectnoonnu/noonfonts_2205@1.0/`, 2,230,852 bytes, SHA-256
  `f9b9bc5143b40f62f731c059c6753efe271947dbbdbacb024db178377cf44cac`) — **the font file is not
  shipped, only the five syllables' image**. A release must carry the credit, e.g. in its
  credits: 「본 저작물은 '예산군'에서 공공누리 제1유형으로 개방한 '추사사랑체'를 이용하였으며,
  해당 저작물은 '예산군 www.yesan.go.kr'에서 무료로 다운받으실 수 있습니다.」
- `game/assets/textures/title/logo_ja.png` — the Japanese title's lettering mask, 東方物語 rendered
  by the same tool from 衡山毛筆フォント行書 (Kouzan Brush Font Gyousho, brushed and made by the
  calligrapher 青柳衡山 Aoyagi Kouzan, published by 武蔵システム Musashi System,
  <https://opentype.jp/kouzangyousho.htm>: free, commercial use allowed without restriction,
  free to use in logos; file `KouzanGyousho.zip` → TrueType font, 5,640,044 bytes, SHA-256
  `6b063cc0f9591ea2e71c97f06c8e663d04a0b0ac4bbe6c0e4c3b49a13215db99`) — **the font file is not
  shipped, only the four characters' image**.
- `game/assets/textures/title/logo_ru.png` — the Russian title's lettering mask, Восточные /
  истории rendered by the same tool from Mister Brush (by GGBotNet, <https://ggbot.net/fonts>,
  <https://ggbot.itch.io/mister-brush-font>; SIL Open Font License 1.1 with Reserved Font Name
  "Mister Brush", which allows commercial use and images made with the font; file
  `MisterBrush.ttf` with its `License.txt` from GGBotNet's DaFont listing `mister_brush`,
  746,240 bytes, SHA-256 `3650adbc132ae1af15e08d75ea9f33873cc8dc4c121c99b09f72bc0e18f36da0`) —
  **the font file is not shipped, only the two lines' image**. The two other fonts on the
  owner's shortlist, used only for samples and not in the game: Comforter Brush (Robert
  Leuschke) and Monomakh (Aleksandr Andreev and Nikita Simmons), both SIL OFL 1.1 from
  [Google Fonts](https://github.com/google/fonts) (`ofl/comforterbrush`, `ofl/monomakh`).
- `game/assets/textures/title/logo_pt_BR.png` — the Brazilian Portuguese title's lettering mask,
  Histórias / do Oriente rendered by the same tool from Water Brush with its strokes thickened
  (Godot's font embolden; by Robert Leuschke, <https://github.com/googlefonts/water-brush>; SIL
  Open Font License 1.1, which allows commercial use and images made with the font; file
  `ofl/waterbrush/WaterBrush-Regular.ttf` from [Google Fonts](https://github.com/google/fonts),
  332,028 bytes, SHA-256 `2cbdccbca5d4be005fe4edd8895b91618a7f96639eaeeb4987ad83e81afc71a7`) —
  **the font file is not shipped, only the two lines' image**. The other fonts in the owner's
  samples, used only for samples and not in the game: Mister Brush (above), Kaushan Script
  (Impallari Type), Splash (Robert Leuschke) and Mr Dafoe (Sudtipos), all SIL OFL 1.1, the last
  three from Google Fonts (`ofl/kaushanscript`, `ofl/splash`, `ofl/mrdafoe`).
- `game/assets/textures/title/logo_es.png` — the Spanish title's lettering mask, Historias / de
  Oriente rendered by the same tool from 云峰飞云体's own Latin letters, the same font and file as
  the Chinese and English titles (above) — **the font file is not shipped, only the two lines'
  image**. The other fonts in the owner's samples, used only for samples and not in the game:
  Ma Shan Zheng (马善政, the Latin letters of a Chinese brush face) and Mr Dafoe (above), both SIL
  OFL 1.1 from Google Fonts (`ofl/mashanzheng`).

## Character portraits (AI-generated)

`game/assets/portraits/*.png` are the people's 立绘 (DECISIONS「人物外观」): flat-colour pixel
pictures without outlines, 128×256 whole and 128×128 busts. Except for the characters listed below, they
were **generated by Muse (muse.ai, an AI image and design assistant)** from this project's prompts (ES2's descriptions of each person and the
project's flat-colour style sheet), chosen and directed by the owner, then cut out (true alpha),
colour-merged and cleared of the cut-out key's fringe on import; no external art pack or reference
image is included. They are AI-generated content
and must be disclosed as such on a store page (Steam's AI content disclosure). Each batch's date and
people are recorded in the `note` of each person's card in `game/data/<region>/appearances.json`.

The 36 portraits for `native.npc.{shen_shuyu,wen_luxue,gu_tingyun,qiniang,shizu,livia}` were
redrawn with OpenAI ImageGen on 2026-12-16. The private outfits (`.home` for Shen, `.night` for
the others) used the project's existing Muse artwork and successive drafts as references. The
regular outfits use the approved night portraits for faces, proportions and skin tones and the
earlier Muse drawings for clothing and props. Each sheet was split into a full-length portrait
and two expressions, reduced to the native pixel sizes and palette, and given hard alpha edges.
The same AI disclosure applies.

OpenAI ImageGen produced the three approved Xie Zhaowei poses on 2026-12-17.
OpenAI ImageGen produced the approved Jilian artwork on 2026-12-18. The six
native-size portraits for `native.npc.jilian` use the second day and bell
designs and the revised third night design. The same AI disclosure applies.

The six native-size full and dialogue portraits for `native.npc.xie_zhaowei` use
the original day and stream (.night) designs and the third array (.array) design.
The same AI disclosure applies.

OpenAI ImageGen produced the three approved Pei Lingyi poses on 2026-12-17.
The six native-size full and dialogue portraits for `native.npc.pei_lingyi` show her
with the seal, listening at the railing (.night) and testing the echo (.echo).
The rear pose follows the mirrored fourth preview. The same AI disclosure applies.

The six portraits for `latemoon.npc.room.elon` were generated with OpenAI ImageGen on
2026-12-17 using the owner's brief and the project's earlier portrait drafts. They show the
founder offering her whip by day, holding a blue ribbon (`.night`) and looking back (`.turn`).
Each pose supplies its full figure and a mirrored, left-facing dialogue bust, sampled at
native size with hard alpha edges. The same AI disclosure applies.

The six portraits for `native.npc.rong_suzhen` come from two OpenAI ImageGen sheets made on
2026-12-17 for this project, based on the owner's character brief, existing game portraits and
successive drafts. The daytime figure uses the original ceremonial outfit. The third night
sheet supplies both the raised bell (`.night`) and the well (`.well`). Each full figure and its
dialogue bust were sampled directly from the same source pose at native size with hard alpha
edges. The same AI disclosure applies.

The four dialogue extensions in `game/assets/portraits/sides/` use the same approved
full-figure sources as Pei Lingyi's `.night` and `.echo`, Rong Suzhen's `.night` and
Xie Zhaowei's `.array`. They supply the hair and hand outside the original square at
the original scale. The same AI disclosure applies.

The six portraits for `native.npc.xuanzhao` (ceremonial robes, `.night` walking and `.prayer`
kneeling with an open sutra) were generated with OpenAI ImageGen on 2026-12-16 and 2026-12-17
from the owner's character brief and the project's successive drafts. The daytime bust comes
from the ceremonial portrait sheet and the full figure from the revised drawing. Both night
busts use their respective full figures. All six were sampled at native size with hard alpha
edges. The same AI disclosure applies.

`game/assets/textures/meridian_meditation.png` is the two-cell seated player atlas for the
martial chart. Generated with OpenAI ImageGen from this project's existing Muse portraits
(`player.male_full.png` and `player.female_full.png`) for 江山武学卷. It is AI-generated content
covered by the same store disclosure. Godot draws the meridians and light separately.

## Voxel maps

`game/presentation/voxel/` builds original coloured box meshes and animations in GDScript;
`game/data/<region>/voxel/*.json` and the map layouts' furniture `look`s configure them. No
external pack files are included. Owner-provided visual references: Max Parata's
[ancient environment](https://maxparata.itch.io/voxel-ancient-environment),
[rocky mountains](https://maxparata.itch.io/rocky-mountains), and
[voxel interiors](https://maxparata.itch.io/voxelinterior). Imported art, when it comes, goes under
`game/assets/` with its source recorded here.

`game/assets/textures/atlas/` is the 地图 page's pictures: this project's own voxel maps and generated
voxel land rendered by `tools/maps/atlas/` (DECISIONS「总图」). No external material.

`game/assets/textures/battle/` is the battle's small pictures (a move's, a 绝招's, the signs of a
tag, a stance, an order, a condition): drawn for this project dot by dot as data in
`tools/ui/pictures/` (steps of a pen and rows of letters, written by the project's coding agent)
and baked to PNG by `tools/ui/battle_pictures.py`. No image generator and no external material.

The loading animation (DECISIONS「加载画面」) is drawn in code from `game/data/common/loading_screen.json`
(voxel cubes, no picture). A picture sheet that replaces it goes in `game/assets/textures/loading/`,
named in that file, with its source recorded here.

京师晨钟与暮鼓（`game/assets/audio/streets/`）由项目脚本 `tools/audio/synth_battle_sounds.py` 合成，无外部采样。
