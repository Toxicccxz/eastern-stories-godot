class_name GameTheme
extends Theme

## The interface's look (界面重做 / 像素界面, DECISIONS「界面样式」「像素界面」): old, used
## materials from UiBlocks in UiPalette's colours — ebony planks in chipped, iron-bound frames,
## wooden buttons with brass corners and gold thread, bronze gone green, worn red lacquer, torn paper —
## and every text in one pixel face. Controls take a type variation for their role instead of
## colours of their own:
##   labels   TitleLabel, HeadingLabel, MutedLabel, SmallLabel, WarningLabel, KeyCap
##   panels   PanelContainer (an iron-bound ebony panel), WellPanel (a recess), PlatePanel (a
##            lacquer name plate), ToastPanel (a small cracked board)
##   buttons  Button (a wood plaque that sinks when pressed), PrimaryButton (worn vermilion
##            lacquer), DangerButton (dark lacquer), ChipButton (bronze), RowButton (a list
##            row, a board only when chosen), SlotButton (an iron-banded board), ToggleButton
##            (a choice that stays chosen: lacquer while down), TabButton (a page's tab)
##            BagRowButton, BagPatchButton (the 背包's rows and sections in the case)
##   menu     MenuWindow (the game menu's window: a panel with room inside)
##   world    HudCard (the status card), DialoguePanel (the talk box), PaperPanel (a speech
##            bubble: a torn scrap), BannerPanel (the arrival banner, a room's text) with
##            PlaceCaption (a place's name), VerdictGood / VerdictEven / VerdictBad (the fight
##            forecast's word as a little plate); bars through dress_bar()
## Focus is a lantern-yellow rim (and FocusCursor's bobbing arrow beside it).
##
## 像素界面: every text in 缝合像素 12 px, drawn at 18 logical pixels (one font pixel GRID = 1.5
## logical pixels, a whole number of screen pixels at the snapped scale,
## ApplicationUiScale.pixel_factor) or twice that for titles; the materials on the same grid
## (PixelBox). A glyph the pixel face lacks comes from 霞鹜文楷.

const PIXEL_FONT_PATH: String = "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.otf.woff2"
## The text face (the project theme's default font): the same pixel face.
const BODY_FONT_PATH: String = PIXEL_FONT_PATH
## Glyphs the pixel face lacks.
const FALLBACK_FONT_PATH: String = "res://assets/fonts/LXGWWenKaiLite-Medium.ttf"
## The brush hand (志莽行书): the fight's brush words (the end stamp, a special's name,
## the mode); see brush_font().
const BRUSH_FONT_PATH: String = "res://assets/fonts/ZhiMangXing-Regular.ttf"
const GRID: float = UiBlocks.GRID
## Titles: two font pixels a grid pixel (3 logical); PIXEL_STEP is one of their pixels.
const PIXEL_SIZE: int = 36
const PIXEL_STEP: int = 3
const BODY_SIZE: int = 18
const SMALL_SIZE: int = 18
const GoldThread := preload("res://ui/theme/gold_thread.gd")
## A button's text room: raised (three texels of edge and the shadow under its face) and
## pressed (the face two texels lower), the same height so nothing moves but the face.
const BUTTON_PAD := Vector4(16, 6, 16, 9)
const SUNK_PAD := Vector4(16, 9, 16, 6)
const HUD_CHIP_PAD := Vector4(10, 3, 10, 6)
## The 系统 page's plaques (DECISIONS「系统页」; PlaqueMark draws the picture in the room at the
## left and the line under the name): a tall one holds a name and a line, a low one a name.
## Their pads leave that room: left = the picture's box, a tall one's foot = the line.
const PLAQUE_TALL: float = 84.0
const PLAQUE_LOW: float = 44.0
## The room round the picture's box in a plaque, and between it and the name.
const PLAQUE_BOX_MARGIN: float = 8.0
const PLAQUE_BOX_GAP: float = 12.0
const PLAQUE_PAD_BIG := Vector4(88, 4, 14, 36)
const PLAQUE_SUNK_BIG := Vector4(88, 7, 14, 33)
const PLAQUE_PAD_PLAIN := Vector4(88, 14, 14, 49)
const PLAQUE_SUNK_PLAIN := Vector4(88, 17, 14, 46)
const PLAQUE_PAD_LOW := Vector4(48, 6, 12, 9)
const PLAQUE_SUNK_LOW := Vector4(48, 9, 12, 6)
const HUD_CHIP_SUNK_PAD := Vector4(10, 6, 10, 3)
const KIND := UiBlocks.Kind

static var _shared: GameTheme


## One built theme for every user (it draws its materials once).
static func shared() -> GameTheme:
	if _shared == null:
		_shared = GameTheme.new()
	return _shared


## A size the pixel face is crisp at for one asked in the old way: a whole number of its
## 18-logical-pixel steps, the nearest (never none).
static func text_size(asked: int) -> int:
	return BODY_SIZE * maxi(1, roundi(float(asked) / float(BODY_SIZE)))


## A card's or a slip's title: the title size where `words` fit `room` on one line, else the body's.
## Nothing between the two is even on every screen.
static func title_size(words: String, room: float) -> int:
	return PIXEL_SIZE if text_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, PIXEL_SIZE).x <= room else BODY_SIZE


## The pixel face, aliased and unhinted so its grid stays square; a glyph it lacks comes
## from 霞鹜文楷.
static func pixel_font() -> FontFile:
	var font: FontFile = load(PIXEL_FONT_PATH) as FontFile
	if font != null and font.antialiasing != TextServer.FONT_ANTIALIASING_NONE:
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font.hinting = TextServer.HINTING_NONE
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		font.generate_mipmaps = false
	if font != null and font.fallbacks.is_empty():
		font.fallbacks = [load(FALLBACK_FONT_PATH) as Font]
	return font


static var _text_font: FontVariation
## Whether the shown language is written in the brush hand (LanguageDefinition.brush; the
## LocalizationService sets it).
static var brush_hand: bool = true


## The fight's brush words' face: the brush hand where it has the shown language's letters, else
## the pixel face (its glyphs the language's). Asked for each time words are put up, so a language
## changed in 设置 is followed.
static func brush_font() -> Font:
	return load(BRUSH_FONT_PATH) as Font if brush_hand else pixel_font()


## The size brush words asked at `asked` are put up at: as asked in the brush hand, the nearest
## crisp size in the pixel face.
static func brush_size(asked: int) -> int:
	return asked if brush_hand else text_size(asked)


## The interface's text face: the pixel face with its line trimmed to 21 px at 18 (it carries
## 3–4 px of leading; 霞鹜文楷's line was 22), so every layout keeps its rhythm. Titles use the
## pixel face itself.
static func text_font() -> FontVariation:
	if _text_font == null:
		_text_font = FontVariation.new()
		_text_font.base_font = pixel_font()
		_text_font.spacing_top = -2
		_text_font.spacing_bottom = -2
	return _text_font


func _init() -> void:
	var pixel: FontFile = pixel_font()
	default_font = text_font()
	default_font_size = BODY_SIZE
	set_color("font_color", "Label", UiPalette.BONE)
	set_constant("line_spacing", "Label", 3)
	set_color("default_color", "RichTextLabel", UiPalette.BONE)
	for key: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
		set_font_size(key, "RichTextLabel", BODY_SIZE)
	_label(&"TitleLabel", UiPalette.GOLD, PIXEL_SIZE, pixel)
	set_color("font_shadow_color", &"TitleLabel", UiPalette.SIDE_LIGHT)
	set_constant("shadow_offset_x", &"TitleLabel", 0)
	set_constant("shadow_offset_y", &"TitleLabel", PIXEL_STEP)
	# The status card's name (界面微调, owner 2026-11-07: the card smaller): the voxel letters a
	# size down, one font pixel of side under them.
	_label(&"HudNameLabel", UiPalette.GOLD, BODY_SIZE, pixel)
	set_color("font_shadow_color", &"HudNameLabel", UiPalette.SIDE_LIGHT)
	set_constant("shadow_offset_x", &"HudNameLabel", 0)
	set_constant("shadow_offset_y", &"HudNameLabel", 2)
	_label(&"HeadingLabel", UiPalette.GOLD, BODY_SIZE)
	_label(&"MutedLabel", UiPalette.MUTED, 0)
	_label(&"SmallLabel", UiPalette.MUTED, SMALL_SIZE)
	_label(&"WarningLabel", UiPalette.WARNING, 0)
	_label(&"KeyCap", UiPalette.INK, BODY_SIZE)
	set_stylebox("normal", &"KeyCap", _mat(KIND.BONE, UiPalette.BONE_TILE, UiPalette.BONE_TILE_SIDE, 12, 10, 4, 2, 31, Vector4(6, 1, 6, 4), false))
	_panels()
	_wood_buttons(&"Button")
	_variation(&"PrimaryButton", &"Button")
	_buttons(&"PrimaryButton", KIND.LACQUER, UiPalette.LACQUER, UiPalette.LACQUER_SIDE, Color("ffe9c2"), 43)
	_variation(&"DangerButton", &"Button")
	_buttons(&"DangerButton", KIND.LACQUER, UiPalette.DANGER, UiPalette.DANGER_SIDE, UiPalette.WARNING, 47)
	_variation(&"ChipButton", &"Button")
	_buttons(&"ChipButton", KIND.BRONZE, UiPalette.BRONZE, UiPalette.BRONZE_SIDE, UiPalette.BONE, 53)
	# The status card's own chips (切至左侧, 菜单): the same bronze, closer round the word.
	_variation(&"HudChipButton", &"ChipButton")
	_buttons(&"HudChipButton", KIND.BRONZE, UiPalette.BRONZE, UiPalette.BRONZE_SIDE, UiPalette.BONE, 53, HUD_CHIP_PAD, HUD_CHIP_SUNK_PAD)
	# A choice that stays chosen (性别): chosen, it is lacquer and stays down.
	_variation(&"ToggleButton", &"Button")
	_wood_buttons(&"ToggleButton")
	var chosen: StyleBox = _plate(KIND.LACQUER, UiPalette.LACQUER, UiPalette.LACQUER_SIDE, 1, 2, 43, SUNK_PAD)
	set_stylebox("pressed", &"ToggleButton", chosen)
	set_stylebox("hover_pressed", &"ToggleButton", chosen)
	set_color("font_pressed_color", &"ToggleButton", Color("ffe9c2"))
	set_color("font_hover_pressed_color", &"ToggleButton", Color("ffe9c2"))
	_rows()
	_plaques()
	_menu()
	_title(pixel)
	_world()
	_fields()
	_option_button()
	_check_button()
	_popup()
	_spin_box()
	_scroll()
	_tooltip()


func _variation(name: StringName, base: StringName) -> void:
	set_type_variation(name, base)


func _label(name: StringName, colour: Color, size: int, font: Font = null) -> void:
	_variation(name, &"Label")
	set_color("font_color", name, colour)
	if size > 0:
		set_font_size("font_size", name, size)
	if font != null:
		set_font("font", name, font)


## A material box: `kind` with `face` over `side`, a `w`×`h` face (texels) with `margin`
## corners and `depth` of edge under it.
func _mat(kind: int, face: Color, side: Color, w: int, h: int, margin: int, depth: int, seed: int, content: Vector4, marked: bool = true, frame: int = 0, fittings: bool = false, sunk: int = 0, modulate: Color = Color.WHITE) -> PixelBox:
	var made: UiBlocks.Spec = UiBlocks.spec(kind, face, side, w, h, margin, depth, seed)
	made.frame = frame
	made.fittings = fittings
	made.sunk = sunk
	return UiBlocks.material(made, content, 3, marked, modulate)


## A window: ebony planks in a frame, iron at its corners.
func _window(seed: int, content: Vector4, modulate: Color = Color.WHITE) -> PixelBox:
	var box: PixelBox = _mat(KIND.WOOD, UiPalette.EBONY, UiPalette.EBONY_SIDE, 192, 128, 18, 4, 11, content, true, 5, true, 0, modulate)
	# Every window shares the images; its marks are its own.
	box.mark_seed = seed
	return box


## A small plate or button of `kind`: `depth` of edge, `sunk` rows lower (pressed).
func _plate(kind: int, face: Color, side: Color, depth: int, sunk: int, seed: int, content: Vector4, fittings: bool = true) -> PixelBox:
	return _mat(kind, face, side, 48, 20, 5, depth, seed, content, true, 0, fittings, sunk)


func _panels() -> void:
	set_stylebox("panel", "PanelContainer", _window(11, Vector4(8, 8, 8, 14)))
	_variation(&"WellPanel", &"PanelContainer")
	set_stylebox("panel", &"WellPanel", UiBlocks.box(UiBlocks.well_image(UiPalette.WELL.lerp(UiPalette.EBONY, 0.3), 48, 32), Vector4i(3, 3, 3, 3), Vector4(14, 12, 14, 12), true))
	_variation(&"PlatePanel", &"PanelContainer")
	set_stylebox("panel", &"PlatePanel", _mat(KIND.LACQUER, UiPalette.LACQUER, UiPalette.LACQUER_SIDE, 32, 18, 5, 3, 61, Vector4(12, 4, 12, 9), true, 0, true))
	_variation(&"ToastPanel", &"PanelContainer")
	set_stylebox("panel", &"ToastPanel", _mat(KIND.WOOD, UiPalette.EBONY.lerp(UiPalette.INK, 0.3), UiPalette.EBONY_SIDE, 64, 20, 5, 2, 67, Vector4(12, 7, 12, 10)))


## 金线木牌. Toggle buttons keep their latched lacquer face. The dropdown reserves its
## arrow space below, without changing the button's hit area or label size.
func _wood_buttons(kind_name: StringName) -> void:
	var normal := _wood_plate(UiPalette.BUTTON_WOOD, UiPalette.BUTTON_SIDE, false)
	var pressed := _wood_plate(UiPalette.BUTTON_SUNK, UiPalette.BUTTON_SIDE, true)
	set_stylebox("normal", kind_name, normal)
	set_stylebox("hover", kind_name, normal)
	set_stylebox("pressed", kind_name, pressed)
	set_stylebox("hover_pressed", kind_name, pressed)
	set_stylebox("disabled", kind_name, _wood_plate(UiPalette.BUTTON_WOOD.lerp(UiPalette.INK, 0.55), UiPalette.EBONY_SIDE, false))
	set_stylebox("focus", kind_name, UiBlocks.rim())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		set_color(state, kind_name, UiPalette.BUTTON_TEXT if state == "font_color" else UiPalette.BUTTON_LIT)
	set_color("font_disabled_color", kind_name, UiPalette.MUTED)
	set_color("font_shadow_color", kind_name, Color(UiPalette.EBONY_SIDE, 0.5))
	set_constant("shadow_offset_y", kind_name, 1)
	set_font_size("font_size", kind_name, BODY_SIZE)


func _wood_plate(face: Color, side: Color, pressed: bool) -> PixelBox:
	var spec := UiBlocks.spec(KIND.WOOD, face, side, 80, 20, 5, 1 if pressed else 3, 41)
	spec.single_plank = true
	spec.sunk = 2 if pressed else 0
	return UiBlocks.fill_material(GoldThread.new(), spec, SUNK_PAD if pressed else BUTTON_PAD)


func _buttons(kind_name: StringName, kind: int, top: Color, side: Color, text: Color, seed: int, pad: Vector4 = BUTTON_PAD, sunk_pad: Vector4 = SUNK_PAD) -> void:
	set_stylebox("normal", kind_name, _plate(kind, top, side, 3, 0, seed, pad))
	set_stylebox("hover", kind_name, _plate(kind, top.lightened(0.12), side, 3, 0, seed, pad))
	set_stylebox("pressed", kind_name, _plate(kind, top.darkened(0.08), side, 1, 2, seed, sunk_pad))
	set_stylebox("hover_pressed", kind_name, get_stylebox("pressed", kind_name))
	set_stylebox("disabled", kind_name, _plate(kind, top.lerp(UiPalette.INK, 0.55), side.lerp(UiPalette.INK, 0.55), 3, 0, seed, pad))
	set_stylebox("focus", kind_name, UiBlocks.rim())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		set_color(state, kind_name, text)
	set_color("font_disabled_color", kind_name, UiPalette.DIM)
	set_color("font_shadow_color", kind_name, Color(0, 0, 0, 0.45))
	set_constant("shadow_offset_y", kind_name, 2)
	set_font_size("font_size", kind_name, BODY_SIZE)


## A ledger on paper. The red tab is the category, a red edge marks the selected item.
func _bag_rows(row_pad: Vector4) -> void:
	_variation(&"BagRowButton", &"RowButton")
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color.TRANSPARENT
	plain.border_width_bottom = 1
	plain.border_color = Color(UiPalette.PAPER_SIDE, 0.35)
	var under := StyleBoxFlat.new()
	under.bg_color = UiPalette.BAG_HOVER
	var read := StyleBoxFlat.new()
	read.bg_color = UiPalette.BAG_SELECTED
	read.border_width_left = 3
	read.border_width_top = 1
	read.border_width_bottom = 1
	read.border_color = UiPalette.LACQUER
	for box: StyleBoxFlat in [plain, under, read]:
		box.content_margin_left = 10.0
		box.content_margin_top = 3.0
		box.content_margin_right = row_pad.z
		box.content_margin_bottom = 3.0
		box.anti_aliasing = false
	set_stylebox("normal", &"BagRowButton", plain)
	set_stylebox("disabled", &"BagRowButton", plain)
	set_stylebox("hover", &"BagRowButton", under)
	for state: String in ["pressed", "hover_pressed"]:
		set_stylebox(state, &"BagRowButton", read)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		set_color(state, &"BagRowButton", UiPalette.INK)
	set_color("font_shadow_color", &"BagRowButton", Color.TRANSPARENT)
	_variation(&"BagPatchButton", &"Button")
	var patch := Vector4(8, 5, 8, 6)
	set_stylebox("normal", &"BagPatchButton", _patch(UiPalette.BAG_SLOT, patch))
	set_stylebox("hover", &"BagPatchButton", _patch(UiPalette.BAG_WORN, patch))
	set_stylebox("disabled", &"BagPatchButton", _patch(UiPalette.BAG_SELECTED, patch))
	for state: String in ["pressed", "hover_pressed"]:
		set_stylebox(state, &"BagPatchButton", _patch(UiPalette.LACQUER, patch))
	set_stylebox("focus", &"BagPatchButton", UiBlocks.rim())
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		set_color(state, &"BagPatchButton", UiPalette.INK)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		set_color(state, &"BagPatchButton", UiPalette.LIGHT_TEXT)
	set_color("font_disabled_color", &"BagPatchButton", Color(UiPalette.BAG_INK, 0.5))
	set_font_size("font_size", &"BagPatchButton", BODY_SIZE)


func _patch(face: Color, content: Vector4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = face
	box.set_border_width_all(2)
	box.border_color = UiPalette.BAG_EDGE
	box.anti_aliasing = false
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	return box


## A list row is flat until chosen: hovered it is a dark board, chosen (pressed) a warm one.
## A save slot is an iron-banded board, warmer when hovered.
func _rows() -> void:
	var row_pad := Vector4(30, 8, 12, 8)
	var flat := StyleBoxEmpty.new()
	flat.content_margin_left = row_pad.x
	flat.content_margin_top = row_pad.y
	flat.content_margin_right = row_pad.z
	flat.content_margin_bottom = row_pad.w
	_variation(&"RowButton", &"Button")
	set_stylebox("normal", &"RowButton", flat)
	set_stylebox("disabled", &"RowButton", flat)
	set_stylebox("hover", &"RowButton", _mat(KIND.WOOD, UiPalette.EBONY.lightened(0.1), UiPalette.EBONY_SIDE, 64, 20, 5, 1, 71, row_pad))
	var chosen: PixelBox = _mat(KIND.WOOD, Color("8a5d3a"), Color("452b19"), 64, 20, 5, 1, 71, row_pad)
	for state: String in ["pressed", "hover_pressed"]:
		set_stylebox(state, &"RowButton", chosen)
	set_stylebox("focus", &"RowButton", UiBlocks.rim())
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		set_color(state, &"RowButton", UiPalette.BONE)
	set_color("font_pressed_color", &"RowButton", UiPalette.LANTERN)
	set_color("font_hover_pressed_color", &"RowButton", UiPalette.LANTERN)
	set_color("font_disabled_color", &"RowButton", UiPalette.DIM)
	set_font_size("font_size", &"RowButton", BODY_SIZE)
	_bag_rows(row_pad)
	_variation(&"SlotButton", &"Button")
	var slot_pad := Vector4(30, 10, 16, 12)
	var slot_sunk := Vector4(30, 13, 16, 9)
	var board: Color = UiPalette.EBONY.lightened(0.06)
	set_stylebox("normal", &"SlotButton", _mat(KIND.WOOD, board, UiPalette.EBONY_SIDE, 64, 22, 6, 3, 79, slot_pad, true, 0, true))
	set_stylebox("hover", &"SlotButton", _mat(KIND.WOOD, Color("7a5233"), Color("3d2616"), 64, 22, 6, 3, 79, slot_pad, true, 0, true))
	set_stylebox("pressed", &"SlotButton", _mat(KIND.WOOD, Color("8a5d3a"), Color("452b19"), 64, 22, 6, 1, 79, slot_sunk, true, 0, true, 2))
	set_stylebox("hover_pressed", &"SlotButton", get_stylebox("pressed", &"SlotButton"))
	set_stylebox("disabled", &"SlotButton", _mat(KIND.WOOD, board.lerp(UiPalette.INK, 0.5), UiPalette.EBONY_SIDE, 64, 22, 6, 3, 79, slot_pad, true, 0, true))
	set_stylebox("focus", &"SlotButton", UiBlocks.rim())
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		set_color(state, &"SlotButton", UiPalette.BONE)
	set_color("font_disabled_color", &"SlotButton", UiPalette.DIM)
	set_font_size("font_size", &"SlotButton", BODY_SIZE)


## The 系统 page's rows (DECISIONS「系统页」): a wooden plaque each, 继续 a lacquered one. Three
## sizes of each: a name in the title's letters over a line, a name in the text's letters over
## a line (a language whose names are long), a low one with the name alone (a small window).
func _plaques() -> void:
	var wood: Color = UiPalette.WOOD_SIDE.lerp(UiPalette.WOOD, 0.55)
	for size: Array in [["Big", PLAQUE_PAD_BIG, PLAQUE_SUNK_BIG, PIXEL_SIZE], ["Plain", PLAQUE_PAD_PLAIN, PLAQUE_SUNK_PLAIN, BODY_SIZE], ["Low", PLAQUE_PAD_LOW, PLAQUE_SUNK_LOW, BODY_SIZE]]:
		for kind: Array in [["Plaque", KIND.WOOD, wood, UiPalette.WOOD_SIDE.lerp(UiPalette.INK, 0.35), UiPalette.BONE, 113], ["PlaquePrimary", KIND.LACQUER, UiPalette.LACQUER, UiPalette.LACQUER_SIDE, Color("ffe9c2"), 127]]:
			var name := StringName("%s%s" % [kind[0], size[0]])
			_variation(name, &"Button")
			_buttons(name, kind[1], kind[2], kind[3], kind[4], kind[5], size[1], size[2])
			set_font_size("font_size", name, size[3])


## The plaque a row of the 系统 page wears: `primary` 继续's lacquer; `tall` with a line under its
## name, and then `big` its name in the title's letters.
static func plaque(primary: bool, tall: bool, big: bool) -> StringName:
	return StringName("%s%s" % ["PlaquePrimary" if primary else "Plaque", ("Big" if big else "Plain") if tall else "Low"])


## The game menu (DECISIONS「界面样式」): its window a panel with room inside, its tabs flat
## until hovered (a dark board) or shown (a lacquer plate, warm light letters: owner
## 2026-11-22, ink letters on a pale plank read poorly), a thin rule.
func _menu() -> void:
	_variation(&"MenuWindow", &"PanelContainer")
	set_stylebox("panel", &"MenuWindow", _window(13, Vector4(18, 14, 18, 22)))
	_variation(&"TabButton", &"Button")
	var tab_pad := Vector4(12, 6, 12, 9)
	var flat := StyleBoxEmpty.new()
	flat.content_margin_left = tab_pad.x
	flat.content_margin_right = tab_pad.z
	flat.content_margin_top = tab_pad.y
	flat.content_margin_bottom = tab_pad.w
	set_stylebox("normal", &"TabButton", flat)
	set_stylebox("disabled", &"TabButton", flat)
	set_stylebox("hover", &"TabButton", _mat(KIND.WOOD, UiPalette.EBONY.lightened(0.12), UiPalette.EBONY_SIDE, 32, 20, 5, 2, 83, tab_pad))
	var shown: PixelBox = _mat(KIND.LACQUER, UiPalette.LACQUER, UiPalette.LACQUER_SIDE, 32, 20, 5, 2, 83, tab_pad)
	for state: String in ["pressed", "hover_pressed"]:
		set_stylebox(state, &"TabButton", shown)
	set_stylebox("focus", &"TabButton", UiBlocks.rim())
	set_color("font_color", &"TabButton", UiPalette.MUTED)
	set_color("font_hover_color", &"TabButton", UiPalette.BONE)
	set_color("font_focus_color", &"TabButton", UiPalette.BONE)
	set_color("font_pressed_color", &"TabButton", UiPalette.LIGHT_TEXT)
	set_color("font_hover_pressed_color", &"TabButton", UiPalette.LIGHT_TEXT)
	set_color("font_shadow_color", &"TabButton", Color(0, 0, 0, 0.45))
	set_color("font_disabled_color", &"TabButton", UiPalette.DIM)
	set_font_size("font_size", &"TabButton", BODY_SIZE)
	# A tab's picture (MenuTabIcons, when the names do not fit one row) wears the words' colours.
	for pair: Array in [["icon_normal_color", UiPalette.MUTED], ["icon_hover_color", UiPalette.BONE], ["icon_focus_color", UiPalette.BONE], ["icon_pressed_color", UiPalette.LIGHT_TEXT], ["icon_hover_pressed_color", UiPalette.LIGHT_TEXT], ["icon_disabled_color", UiPalette.DIM]]:
		set_color(pair[0], &"TabButton", pair[1])
	set_constant("h_separation", &"TabButton", 6)


## The world's surfaces (界面重做 3): the status card a panel a little see-through, the talk box
## a deeper one, a speech bubble a torn scrap of paper, the banner and a room's text a cracked
## dark board, the fight forecast's word on a jade, stone or lacquer plate.
func _world() -> void:
	_variation(&"HudCard", &"PanelContainer")
	set_stylebox("panel", &"HudCard", _window(17, Vector4(12, 8, 12, 12), Color(1, 1, 1, 0.95)))
	# Touch screens: narrower sides, so five 64 px buttons fit a row at 480 px.
	_variation(&"HudCardTouch", &"PanelContainer")
	set_stylebox("panel", &"HudCardTouch", _window(17, Vector4(10, 10, 10, 14), Color(1, 1, 1, 0.95)))
	_variation(&"DialoguePanel", &"PanelContainer")
	set_stylebox("panel", &"DialoguePanel", _window(19, Vector4(26, 18, 26, 24)))
	_variation(&"PaperPanel", &"PanelContainer")
	set_stylebox("panel", &"PaperPanel", _mat(KIND.PAPER, UiPalette.PAPER, UiPalette.PAPER_SIDE, 64, 20, 5, 2, 97, Vector4(10, 5, 10, 8)))
	_variation(&"BannerPanel", &"PanelContainer")
	set_stylebox("panel", &"BannerPanel", _mat(KIND.WOOD, UiPalette.INK.lerp(UiPalette.EBONY, 0.4), UiPalette.EBONY_SIDE, 80, 24, 6, 2, 101, Vector4(18, 10, 18, 14), true, 0, false, 0, Color(1, 1, 1, 0.9)))
	for entry: Array in [[&"VerdictGood", Color("3f7a5a"), Color("234a35"), 103], [&"VerdictEven", UiPalette.STONE, UiPalette.STONE_SIDE, 107], [&"VerdictBad", UiPalette.LACQUER, UiPalette.LACQUER_SIDE, 109]]:
		_variation(entry[0], &"PanelContainer")
		set_stylebox("panel", entry[0], _mat(KIND.LACQUER, entry[1], entry[2], 16, 10, 4, 2, entry[3], Vector4(8, 1, 8, 6), false))
	_label(&"PaperLabel", UiPalette.INK, BODY_SIZE)
	# A place's name as one arrives: the title's pixel size, a dark side under it.
	_label(&"PlaceCaption", Color("fff3dc"), PIXEL_SIZE)
	set_color("font_shadow_color", &"PlaceCaption", Color(0, 0, 0, 0.45))
	set_constant("shadow_offset_y", &"PlaceCaption", PIXEL_STEP)
	_label(&"NameLabel", UiPalette.LANTERN, BODY_SIZE)


## A scroll's bar in two flat colours (a page with its own ground: the 背包's cloth and tag).
static func tint_scroll(scroll: ScrollContainer, track: Color, grab: Color) -> void:
	var groove := StyleBoxFlat.new()
	groove.bg_color = track
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = grab
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", groove)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, grabber)


## A bar in the interface's way: square, on a dark groove, its fill a block with a darker
## side under it (精气神, a wait, a run's progress).
static func dress_bar(bar: ProgressBar, colour: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = UiPalette.INK
	track.border_width_top = 2
	track.border_color = Color(0, 0, 0, 0.45)
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	fill.border_width_bottom = maxi(2, int(bar.custom_minimum_size.y / 3.0))
	fill.border_color = colour.darkened(0.4)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


## The forecast's plate for `verdict` (CombatForecast.Verdict): jade for a win, dark lacquer
## for a loss, stone between.
static func verdict_plate(verdict: int) -> StringName:
	if verdict <= CombatForecast.Verdict.FAVOURED:
		return &"VerdictGood"
	if verdict >= CombatForecast.Verdict.UNFAVOURED:
		return &"VerdictBad"
	return &"VerdictEven"


## The shell owns the buttons. Their ink and seal are drawn by TitleMenuFx.
func _title(pixel: FontFile) -> void:
	_variation(&"TitleMenuItem", &"Button")
	var bare := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		set_stylebox(state, &"TitleMenuItem", bare)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color", "font_shadow_color"]:
		set_color(state, &"TitleMenuItem", Color(0, 0, 0, 0))
	set_font("font", &"TitleMenuItem", text_font())
	set_font_size("font_size", &"TitleMenuItem", BODY_SIZE)
	var spaced := FontVariation.new()
	spaced.base_font = pixel
	spaced.spacing_glyph = 8
	spaced.spacing_top = -4
	spaced.spacing_bottom = -4
	_label(&"TitleMenuLetters", Color("3b2416"), PIXEL_SIZE, spaced)
	_label(&"TitleCaption", Color("ffefc8"), BODY_SIZE, text_font())
	_variation(&"BarePanel", &"PanelContainer")
	set_stylebox("panel", &"BarePanel", StyleBoxEmpty.new())


func _fields() -> void:
	var well := UiBlocks.box(UiBlocks.well_image(UiPalette.WELL), Vector4i(3, 3, 3, 3), Vector4(12, 8, 12, 8), true)
	set_stylebox("normal", "LineEdit", well)
	set_stylebox("read_only", "LineEdit", well)
	set_stylebox("focus", "LineEdit", UiBlocks.rim())
	set_color("font_color", "LineEdit", UiPalette.BONE)
	set_color("font_placeholder_color", "LineEdit", UiPalette.DIM)
	set_color("caret_color", "LineEdit", UiPalette.LANTERN)
	set_color("selection_color", "LineEdit", Color(UiPalette.LACQUER, 0.6))
	set_font_size("font_size", "LineEdit", BODY_SIZE)


func _option_button() -> void:
	_wood_buttons(&"OptionButton")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBox = get_stylebox(state, &"OptionButton").duplicate() as StyleBox
		style.content_margin_right = 34
		set_stylebox(state, &"OptionButton", style)
	var arrow := Image.create_empty(8, 4, false, Image.FORMAT_RGBA8)
	for y: int in 4:
		for x: int in range(y, 7 - y):
			arrow.set_pixel(x, y, UiPalette.BONE)
	set_icon("arrow", &"OptionButton", UiBlocks.icon(arrow))
	set_constant("arrow_margin", &"OptionButton", 12)


func _check_button() -> void:
	var flat := StyleBoxEmpty.new()
	flat.content_margin_left = 6
	flat.content_margin_right = 6
	flat.content_margin_top = 4
	flat.content_margin_bottom = 4
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		set_stylebox(state, &"CheckButton", flat)
	set_stylebox("focus", &"CheckButton", UiBlocks.rim())
	set_icon("checked", &"CheckButton", UiBlocks.icon(UiBlocks.switch_image(true)))
	set_icon("unchecked", &"CheckButton", UiBlocks.icon(UiBlocks.switch_image(false)))
	set_icon("checked_disabled", &"CheckButton", UiBlocks.icon(UiBlocks.switch_image(true, true)))
	set_icon("unchecked_disabled", &"CheckButton", UiBlocks.icon(UiBlocks.switch_image(false, true)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		set_color(state, &"CheckButton", UiPalette.BONE)
	set_color("font_disabled_color", &"CheckButton", UiPalette.DIM)
	set_font_size("font_size", &"CheckButton", BODY_SIZE)


func _popup() -> void:
	set_stylebox("panel", "PopupMenu", _mat(KIND.WOOD, UiPalette.EBONY, UiPalette.EBONY_SIDE, 48, 20, 5, 2, 127, Vector4(6, 6, 6, 10)))
	set_stylebox("hover", "PopupMenu", _mat(KIND.WOOD, UiPalette.WOOD, UiPalette.WOOD_SIDE, 24, 10, 4, 1, 131, Vector4(8, 4, 8, 4), false))
	set_color("font_color", "PopupMenu", UiPalette.BONE)
	set_color("font_hover_color", "PopupMenu", Color("fff6dc"))
	set_color("font_disabled_color", "PopupMenu", UiPalette.DIM)
	set_font_size("font_size", "PopupMenu", BODY_SIZE)
	set_constant("v_separation", "PopupMenu", 9)
	list_marks(self, UiPalette.LANTERN, UiPalette.LIGHT_TEXT)


## A list's marks on `popup` (a PopupMenu, or this theme for every one): a diamond beside the
## chosen line, nothing beside the others.
static func list_marks(popup: Object, face: Color, core: Color) -> void:
	var chosen: ImageTexture = UiBlocks.icon(UiBlocks.diamond_image(face, core))
	var empty: ImageTexture = UiBlocks.icon(UiBlocks.diamond_image(Color.TRANSPARENT, Color.TRANSPARENT))
	for mark: Array in [["checked", chosen], ["radio_checked", chosen], ["unchecked", empty], ["radio_unchecked", empty]]:
		for state: String in ["", "_disabled"]:
			var key: String = String(mark[0]) + state
			if popup is Theme:
				(popup as Theme).set_icon(key, &"PopupMenu", mark[1])
			else:
				(popup as Window).add_theme_icon_override(key, mark[1])


## A number box's two arrows, on the interface's grid; `spin_colours` tints them.
func _spin_box() -> void:
	for side: String in ["up", "down"]:
		var arrow: ImageTexture = UiBlocks.icon(UiBlocks.wedge_image(side == "up"))
		for state: String in ["", "_hover", "_pressed", "_disabled"]:
			set_icon(side + state, &"SpinBox", arrow)
	set_constant("buttons_width", &"SpinBox", 20)
	spin_colours(self, UiPalette.BONE, UiPalette.LANTERN, UiPalette.DIM)


## The arrows' colours on `box` (a SpinBox, or a theme for every one): at rest, under the
## pointer and pressed, and at the number's end.
static func spin_colours(box: Object, rest: Color, lit: Color, off: Color) -> void:
	for side: String in ["up", "down"]:
		for state: Array in [["", rest], ["_hover", lit], ["_pressed", lit], ["_disabled", off]]:
			var key: String = side + String(state[0]) + "_icon_modulate"
			if box is Theme:
				(box as Theme).set_color(key, &"SpinBox", state[1])
			else:
				(box as Control).add_theme_color_override(key, state[1])


func _scroll() -> void:
	var track := UiBlocks.box(UiBlocks.well_image(UiPalette.WELL, 6, 8), Vector4i(2, 2, 2, 2), Vector4(4, 4, 4, 4))
	var grab: PixelBox = _mat(KIND.IRON, UiPalette.IRON, UiPalette.IRON_SIDE, 8, 10, 3, 1, 137, Vector4(4, 4, 4, 4), false)
	var lit: PixelBox = _mat(KIND.IRON, UiPalette.IRON.lightened(0.15), UiPalette.IRON_SIDE, 8, 10, 3, 1, 137, Vector4(4, 4, 4, 4), false)
	for bar: String in ["VScrollBar", "HScrollBar"]:
		set_stylebox("scroll", bar, track)
		set_stylebox("grabber", bar, grab)
		set_stylebox("grabber_highlight", bar, lit)
		set_stylebox("grabber_pressed", bar, lit)


func _tooltip() -> void:
	set_stylebox("panel", "TooltipPanel", get_stylebox("panel", &"ToastPanel"))
	set_color("font_color", "TooltipLabel", UiPalette.BONE)
	set_font_size("font_size", "TooltipLabel", SMALL_SIZE)
