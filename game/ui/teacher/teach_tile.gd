class_name TeachTile
extends Control

## Native (请教一页 二; DECISIONS「请教一页」): one skill on a master's 请教 page — the picture of its
## kind (BattlePictures: paper for a basic skill, dark for the school's art under it), its level in
## the corner, and one mark: a gold arrow where it rises now, a lock where it cannot be learned,
## nothing where it is as high as it goes. Its name is said only while it is pointed at (the
## page's lines under the tiles).

signal pointed(tile: TeachTile)
signal chosen(tile: TeachTile)

## A side where the tiles have the room and the least they are folded to (TeachGrid.fold()), the
## rim round the picture, and how far a pointed tile lifts.
const SIDE: float = 46.0
const LEAST: float = 34.0
const RIM: float = 2.0
const LIFT: float = 3.0
## The least width of its corner the gold arrow is drawn in beside a tag (it is 16 wide and may
## stand 2 over the tile's edge).
const ARROW_ROOM: float = 14.0

const INK := Color("2b190f")
const THIN := Color("8c6a4c")
const LIGHT := Color("fff6de")
const PAPER := Color("f3e6c6")
const PAPER_SHADE := Color("b99f73")
const DEEP := Color("3a2416")
const BLACK := Color("0d0a0a")
const GOLD := Color("d9a441")
const GOLD_PALE := Color("f6dc8f")
const PALE_EDGE := Color("fff3cf")
const RED := Color("b5301c")

var tile: TeachBoard.Tile:
	set(value):
		tile = value
		queue_redraw()
## Pointed at (the pointer rests on it, or it or its plates have the focus).
var picked: bool = false:
	set(value):
		if picked != value:
			picked = value
			queue_redraw()
## The levels the last run gave it (the red tag), and whether 「请师父安排」 is pointed at (the level
## it would take it to shows).
var rose: int = 0:
	set(value):
		if rose == value:
			return
		rose = value
		if rose == 0:
			_end_glint()
		queue_redraw()
var preview: bool = false:
	set(value):
		if preview != value:
			preview = value
			queue_redraw()

## From the bottom left of the picture to the red tag. Only the end of a run starts this.
var _glint: Tween
var _light: float = 0.0:
	set(value):
		_light = value
		queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	# (TeachGrid gives it its side.)
	custom_minimum_size = Vector2(LEAST, LEAST)
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	focus_entered.connect(func() -> void:
		pointed.emit(self)
		queue_redraw())
	focus_exited.connect(queue_redraw)
	hidden.connect(_end_glint)


func light_gain() -> void:
	if rose <= 0 or not is_visible_in_tree() or GameContent.catalog().pacing().feel.menu_fade_seconds <= 0.0:
		return
	_end_glint()
	_light = 1.0
	_glint = create_tween()
	_glint.tween_property(self, "_light", 0.0, 0.56)


func _end_glint() -> void:
	if _glint != null and _glint.is_valid():
		_glint.kill()
	_glint = null
	_light = 0.0


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		grab_focus()
		chosen.emit(self)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		chosen.emit(self)
		accept_event()


## Show the whole reason cut by TeacherPanel._clip_why(). Godot asks even when nothing was
## cut. A hidden control suppresses the popup, as in BattleHudPaint.hover_of().
func _make_custom_tooltip(for_text: String) -> Object:
	var tip: Label = FocusTip.hover(for_text, self)
	tip.visible = not for_text.strip_edges().is_empty()
	return tip


func _draw() -> void:
	if tile == null:
		return
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	var body := Rect2(Vector2(0.0, -LIFT if picked else 0.0), size)
	var locked: bool = tile.mark == TeachBoard.Mark.LOCKED
	var rises: bool = tile.mark == TeachBoard.Mark.RISES
	if picked:
		# (the light round it is the grid's, under every tile)
		draw_rect(Rect2(body.position + Vector2(1.0, LIFT + 1.0), body.size), Color(BLACK, 0.3))
	var edge: Color = INK
	if rises or rose > 0:
		edge = GOLD.darkened(0.12)
	if picked or has_focus():
		edge = PALE_EDGE
	draw_rect(body, edge)
	var inner: Rect2 = body.grow(-RIM)
	draw_rect(inner, DEEP if tile.art else PAPER)
	if not tile.art:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x, 3.0)), Color(PAPER_SHADE, 0.5))
	var inks: BattlePictures.Inks = BattlePictures.Inks.new(GOLD_PALE, Color(GOLD, 0.75), LIGHT) if tile.art else BattlePictures.Inks.new(INK, THIN, LIGHT)
	var art: Texture2D = BattlePictures.shared().texture(tile.picture, inks)
	if art != null:
		draw_texture_rect(art, inner, false)
	if locked:
		# Washed out under the lock: not to be had now.
		draw_rect(inner, Color(DEEP if tile.art else PAPER, 0.62))
	if _light > 0.01 and _light < 0.99:
		# A tapered stroke rises through the picture, behind the level, arrow and tag.
		var start := Vector2(inner.position.x + 3.0, inner.end.y - 4.0)
		var end := Vector2(inner.end.x - 3.0, inner.position.y + 4.0)
		var head: Vector2 = start.lerp(end, smoothstep(0.0, 0.78, 1.0 - _light))
		var tail: Vector2 = start.lerp(end, smoothstep(0.32, 1.0, 1.0 - _light))
		var flare: float = sin(_light * PI)
		var wing := Vector2(4.0, 4.0) * flare
		draw_rect(inner, Color(GOLD, 0.27 * flare))
		draw_colored_polygon(PackedVector2Array([tail, head + wing, head - wing]), Color(GOLD, 0.88 * flare))
		draw_line(tail, head, Color(LIGHT, flare), 2.0)
	_level(font, px, inner)
	# The tag of what the last run gave it, inside its own corner: the tile over it keeps its level
	# in view.
	var words: String = "+%d" % rose
	var wide: float = _tag_wide()
	var tag := Rect2(body.position + Vector2(size.x - wide + 3.0, -2.0), Vector2(wide, 17.0))
	if locked:
		_lock(Rect2(body.position + Vector2(size.x - 17.0, -2.0), Vector2(19.0, 19.0)))
	elif arrow_shown():
		_arrow(body.position + Vector2(arrow_x(size.x, wide if rose > 0 else 0.0), 10.0))
	if rose > 0:
		draw_rect(tag.grow(1.0), PALE_EDGE)
		draw_rect(tag, RED)
		_words(font, px, tag, words, LIGHT)


## How wide the tag of what the last run gave it is (「+3」).
func _tag_wide() -> float:
	return get_theme_default_font().get_string_size("+%d" % rose, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()).x + 8.0


## The gold arrow is drawn: the tile rises now, and beside the tag of the last run (if it has one)
## there is room for it.
func arrow_shown() -> bool:
	if tile == null or tile.mark != TeachBoard.Mark.RISES:
		return false
	return arrow_x(size.x, _tag_wide() if rose > 0 else 0.0) >= 0.0


## Where the gold arrow stands in a tile `side` wide (its middle, from the tile's left edge) beside
## a tag `tag_wide` wide in the other corner (0: none). A tile that rises still after what the
## last run gave it keeps its arrow, moved over as far as the tag asks; below 0: a small tile has
## no room for both, and shows the tag alone.
static func arrow_x(side: float, tag_wide: float) -> float:
	if tag_wide <= 0.0:
		return 9.0
	var room: float = side - tag_wide + 2.0
	return minf(9.0, room - 8.0) if room >= ARROW_ROOM else -1.0


## The level in the lower right corner; with 「请师父安排」 pointed at, the level it would reach.
func _level(font: Font, px: int, inner: Rect2) -> void:
	var ahead: bool = preview and tile.arranged > tile.level
	if tile.level <= 0 and not ahead:
		return
	var words: String = str(tile.arranged if ahead else tile.level)
	# Before a level to come, a small arrow (drawn: the font's own is a full square wide).
	var lead: float = 10.0 if ahead else 0.0
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 6.0 + lead
	var patch := Rect2(inner.end - Vector2(wide, 16.0), Vector2(wide, 16.0))
	if ahead:
		draw_rect(patch, GOLD_PALE)
		var mid: Vector2 = patch.position + Vector2(3.0, 8.0)
		draw_rect(Rect2(mid + Vector2(0.0, -1.0), Vector2(5.0, 2.0)), INK)
		draw_colored_polygon(PackedVector2Array([mid + Vector2(4.0, -4.0), mid + Vector2(8.0, 0.0), mid + Vector2(4.0, 4.0)]), INK)
		_words(font, px, Rect2(patch.position + Vector2(lead, 0.0), patch.size - Vector2(lead, 0.0)), words, INK)
		return
	draw_rect(patch, Color(DEEP if tile.art else PAPER, 0.88))
	_words(font, px, patch, words, GOLD_PALE if tile.art else INK)


func _words(font: Font, px: int, room: Rect2, words: String, colour: Color) -> void:
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(roundf(room.position.x + (room.size.x - wide) * 0.5), roundf(room.position.y + (room.size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px)))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)


## A gold arrow: it rises now.
func _arrow(c: Vector2) -> void:
	var out := PackedVector2Array([c + Vector2(0.0, -8.0), c + Vector2(8.0, 5.0), c + Vector2(-8.0, 5.0)])
	draw_colored_polygon(out, BLACK)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -5.0), c + Vector2(5.5, 3.5), c + Vector2(-5.5, 3.5)]), GOLD)


## A paper patch with a lock on it.
func _lock(patch: Rect2) -> void:
	draw_rect(patch.grow(1.0), INK)
	draw_rect(patch, PAPER)
	var c: Vector2 = patch.get_center()
	draw_arc(c + Vector2(0.0, -2.0), 3.5, PI, TAU, 8, THIN, 2.0)
	draw_rect(Rect2(c + Vector2(-5.0, -2.0), Vector2(10.0, 8.0)), THIN)
	draw_rect(Rect2(c + Vector2(-1.0, 1.0), Vector2(2.0, 3.0)), PAPER)
