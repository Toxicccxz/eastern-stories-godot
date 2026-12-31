class_name VoxelLabels
extends RefCounted

## The words the voxel view writes over the map itself — a name over a head, a way out's name,
## the alert mark, 指路 / 目标, a thing on the floor — in the interface's pixel face (缝合像素,
## GameTheme.pixel_font(); a language's own face swaps in through the same font), so the world
## and the menus read as one game. Names sit on a short brush stroke (DECISIONS「头顶的墨笔」).
## Ways out and other signs keep their small wooden boards. Lettering on props is map art.
##
## They keep one small share of the picture: one of the face's pixels is a whole number of the 3D
## picture's pixels, a name's letters about a sixtieth of its height (name_pixels()), the same in
## a window and covering the screen (owner, 2026-12-05: a small window drew them twice as large
## against the people as full screen did — they followed the interface's grid, which never goes
## under two pixels). They follow neither the interface nor 界面缩放 (it grows the interface
## only), on every map and through every shot. When the camera pushes in (a scene's shot, a
## fight's), the letters do not grow with the faces (owner, 2026-11-29: they covered the
## close-up).

## World units a texel of the letters where no picture is drawn (headless), at the camera's resting
## size.
const PIXEL_SIZE: float = 0.012
## The lines of the 3D picture to one pixel of a name's face: its letters (12 of them) a sixtieth
## of the picture's height, as a 2560×1440 screen shows them at 2×2.
const NAME_LINES: float = 720.0
## Whole pixels cannot keep that share between 720 and 1440 lines, so the smaller count is kept
## until the picture is this far on to the next (the names stay small rather than swell: 1 pixel
## up to 1260 lines, 2 to 1980, 3 to 2700). The steps fall between the sizes screens and their
## windows come in, so a window and full screen on one monitor are not a step apart by a title bar.
const NAME_STEP_AT: float = 0.75
## The size (font_size) a name is drawn at; another size is drawn larger or smaller by as much.
const NAME_SIZE: int = 36
## The pixel face's own size: drawn at a whole number of it, its grid stays square.
const FACE_STEP: int = 12
enum Backing { BOARD, INK, SEAL }
## Space for the brush to run dry, and for the player's small mountain seal.
const INK_MARGIN: int = 6
const SEAL_MARGIN: int = 10
const BOARD := Color(0.13, 0.09, 0.06, 0.84)
const BOARD_EDGE := Color(0.33, 0.21, 0.12, 0.95)
const BOARD_LIT := Color(0.45, 0.3, 0.17, 0.95)
## The pixel face's line is taller than its letters: this many of its pixels over them and
## under them (GameTheme's TITLE_MENU_TRIM_TOP / _BOTTOM at three texels a pixel).
const FACE_LEADING_TOP: float = 8.0/3.0
const FACE_LEADING_BOTTOM: float = 2.0/3.0
## How far in front of its board a label's letters sort (world units; far less than two names apart).
const LETTERS_IN_FRONT: float = 0.01
## The board's middle under the letters' line box, in font pixels (the face draws its letters a
## little low in the box).
const BOARD_DROP: float = 0.5

var _labels: Array[Label3D] = []
var _scale: float = 1.0
var _picture_pixel: float = 0.0
var _lines: float = 0.0


## A label of `text` on its board over `parent`, `height` over its foot, at `size` (rounded to the
## face's grid).
func make(parent: Node3D, text: String, height: float, size: int = 36, backing: Backing = Backing.BOARD) -> Label3D:
	var label := Label3D.new()
	label.set_meta(&"backing", backing)
	label.text = text
	label.font = GameTheme.pixel_font()
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	# The face's pixels stay square: each drawn as whole pixels of the picture (_pixel_size()).
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.modulate = Color("f0e6ce")
	# The board stands it off the map; no rim.
	label.outline_size = 0
	# A name over a fighter's head shows over the fight's veil (VoxelBackdrop). Its board
	# draws at the same priority, a hair behind it: the letters come right after their own board,
	# and one name in front of another covers it, board and all.
	label.render_priority = VoxelBackdrop.OVER_BACKDROP
	label.sorting_offset = LETTERS_IN_FRONT
	label.sorting_use_aabb_center = false
	parent.add_child(label)
	set_size(label, size)
	_labels.append(label)
	_fit_board(label)
	return label


## `label` at `asked` (the nearest whole number of the face's steps, never none).
func set_size(label: Label3D, asked: int) -> void:
	label.font_size = FACE_STEP*maxi(1, roundi(float(asked)/float(FACE_STEP)))
	label.pixel_size = _pixel_size(label)


## Every frame: the camera's size against its resting one (`scale` below 1: pushed in), how much
## of the world a pixel of the 3D picture is now (`picture_pixel`; 0 where no picture is drawn)
## and how many lines of those pixels the picture is high (`lines`). Each board follows its
## letters.
func advance(scale: float, picture_pixel: float = 0.0, lines: float = 0.0) -> void:
	var changed: bool = not is_equal_approx(scale, _scale) or not is_equal_approx(picture_pixel, _picture_pixel) or not is_equal_approx(lines, _lines)
	_scale = scale
	_picture_pixel = picture_pixel
	_lines = lines
	var kept: Array[Label3D] = []
	for label: Label3D in _labels:
		if not is_instance_valid(label):
			continue
		kept.append(label)
		if changed or label.get_meta(&"sized", -1) != label.font_size:
			label.set_meta(&"sized", label.font_size)
			label.pixel_size = _pixel_size(label)
		_fit_board(label)
	_labels = kept


## The pixels of a picture `lines` high that one pixel of a name's face is drawn as: a whole
## number, about one for every NAME_LINES, never none.
static func name_pixels(lines: float) -> int:
	return maxi(1, floori(lines/NAME_LINES + 1.0 - NAME_STEP_AT + 0.001))


## The pixels of that picture one of `font_size`'s face pixels is drawn as: a name's, larger or
## smaller with the size (the alert mark, a small beast's name), whole and never none.
static func face_pixels(lines: float, font_size: int) -> int:
	return maxi(1, roundi(float(name_pixels(lines))*float(font_size)/float(NAME_SIZE)))


## A texel's size in the world. With a picture to draw on, one of the face's pixels is
## face_pixels() of the picture's; else PIXEL_SIZE, less as the camera pushes in.
func _pixel_size(label: Label3D) -> float:
	var texels: int = maxi(1, label.font_size/FACE_STEP)
	if _picture_pixel <= 0.0 or _lines < 1.0:
		return PIXEL_SIZE*_scale
	return face_pixels(_lines, label.font_size)*_picture_pixel/texels


## How many labels it keeps (tests).
func count() -> int:
	return _labels.size()


## The board under `label`'s letters: made the first time, drawn again when the words shown (the
## text as translated: a name's text is its source) or their size change, sized with the letters,
## faded with them, swelling with them (the alert mark's pop).
func _fit_board(label: Label3D) -> void:
	var plate := label.get_node_or_null(^"Plate") as MeshInstance3D
	if plate == null:
		plate = MeshInstance3D.new()
		plate.name = "Plate"
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Sorted by the label's own point, as its letters are (LETTERS_IN_FRONT).
		plate.sorting_use_aabb_center = false
		plate.mesh = QuadMesh.new()
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.no_depth_test = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.billboard_keep_scale = true
		material.render_priority = VoxelBackdrop.OVER_BACKDROP
		plate.material_override = material
		label.add_child(plate)
	var shown: String = label.atr(label.text) if label.can_auto_translate() else label.text
	if String(plate.get_meta(&"text", "")) != shown or int(plate.get_meta(&"font_size", 0)) != label.font_size or not plate.has_meta(&"size"):
		plate.set_meta(&"text", shown)
		plate.set_meta(&"font_size", label.font_size)
		var texel: int = label.font_size/FACE_STEP
		var font: Font = label.font
		var line: Vector2 = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
		var backing: Backing = label.get_meta(&"backing")
		var margin: int = 2 if backing == Backing.BOARD else (SEAL_MARGIN if backing == Backing.SEAL else INK_MARGIN)
		var wide: int = ceili(line.x/float(texel)) + 2 * margin
		var high: int = roundi((font.get_ascent(label.font_size) + font.get_descent(label.font_size))/float(texel) - FACE_LEADING_TOP - FACE_LEADING_BOTTOM) + 2
		plate.visible = not shown.strip_edges().is_empty()
		(plate.material_override as StandardMaterial3D).albedo_texture = _board(wide, high, shown.hash(), backing)
		plate.set_meta(&"size", Vector2(wide, high)*float(texel))
	var size: Vector2 = (plate.get_meta(&"size", Vector2.ONE) as Vector2)*label.pixel_size
	var quad := plate.mesh as QuadMesh
	if not quad.size.is_equal_approx(size):
		quad.size = size
		quad.center_offset.y = -BOARD_DROP*float(label.font_size/FACE_STEP)*label.pixel_size
	var material := plate.material_override as StandardMaterial3D
	if not is_equal_approx(material.albedo_color.a, label.modulate.a):
		material.albedo_color = Color(1, 1, 1, label.modulate.a)


static var _boards: Dictionary[String, ImageTexture] = {}


## Seven hands shared by all names of a given width, stable as they move.
static func _board(wide: int, high: int, seed: int, backing: Backing) -> ImageTexture:
	var key: String = "%d|%d|%d|%d" % [backing, wide, high, absi(seed)%7]
	if _boards.has(key):
		return _boards[key]
	var image := Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed)%7 + 11
	if backing == Backing.BOARD:
		_wood(image, rng)
	else:
		_ink(image, rng, backing == Backing.SEAL)
	var texture := ImageTexture.create_from_image(image)
	_boards[key] = texture
	return texture


## A short, loaded stroke under the letters with dry tips at the sides. Its height
## is the old board's, so even on a small screen the ink stays off the face.
static func _ink(image: Image, rng: RandomNumberGenerator, seal: bool) -> void:
	var wide := image.get_width()
	var high := image.get_height()
	var margin := SEAL_MARGIN if seal else INK_MARGIN
	for y: int in high:
		var edge := mini(y, high - 1 - y)
		var cut := maxi(0, 3 - edge)
		var start := mini(margin - 1, cut + rng.randi_range(0, 2) + y * 2 / high)
		var end := wide - margin + maxi(1, rng.randi_range(3, INK_MARGIN) - cut)
		var opacity := rng.randf_range(0.78, 0.88) if edge > 0 else rng.randf_range(0.25, 0.5)
		image.fill_rect(Rect2i(start, y, end - start, 1), Color(UiPalette.INK, opacity))
		if end < wide - 2 and rng.randf() < 0.6:
			image.fill_rect(Rect2i(end + 1, y, rng.randi_range(1, wide - end - 1), 1), Color(UiPalette.INK, opacity * 0.65))
	if seal and high >= 9:
		# A tiny white 山 cut into vermilion, on the same grid as the letters.
		var top := (high - 9) / 2
		image.fill_rect(Rect2i(1, top, 7, 9), UiPalette.LACQUER)
		image.fill_rect(Rect2i(4, top + 1, 1, 6), UiPalette.PAPER)
		image.fill_rect(Rect2i(2, top + 3, 1, 4), UiPalette.PAPER)
		image.fill_rect(Rect2i(6, top + 3, 1, 5), UiPalette.PAPER)
		image.fill_rect(Rect2i(2, top + 6, 5, 1), UiPalette.PAPER)


static func _wood(image: Image, rng: RandomNumberGenerator) -> void:
	var wide := image.get_width()
	var high := image.get_height()
	image.fill(BOARD)
	for x: int in wide:
		image.set_pixel(x, 0, BOARD_LIT)
		image.set_pixel(x, high - 1, BOARD_EDGE)
	for y: int in high:
		image.set_pixel(0, y, BOARD_EDGE)
		image.set_pixel(wide - 1, y, BOARD_EDGE)
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(wide - 1, 0), Vector2i(0, high - 1), Vector2i(wide - 1, high - 1)]:
		image.set_pixelv(corner, Color.TRANSPARENT)
	for grain: int in 2:
		var y: int = rng.randi_range(2, maxi(2, high - 3))
		var from: int = rng.randi_range(2, maxi(2, wide/2))
		for x: int in range(from, mini(wide - 2, from + rng.randi_range(3, 8))):
			image.set_pixel(x, y, BOARD.darkened(0.25))
