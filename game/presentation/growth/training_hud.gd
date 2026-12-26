class_name TrainingHud
extends BattleHudPaint

## 练功演出 (DECISIONS「跟师父学」): what lies over the map while the player trains on it, in the fight's
## own pictures, so that a lesson reads as a rehearsal of one. At the foot the art's moves in the row
## the player has in a fight (BattleMoveRow, not to be pressed), the one under way lit, the
## school's seal beside them, dark until a beat wins it; over the row the ink from the level the run
## began at to the one it gets to (LevelInk). Over the heads a small tile of what each is doing: the
## blow the master feeds, the answer, the stroke. An art learned for the first time comes tile by
## tile out of the master's hands into an empty row. It hears of all of it from TrainingShow as the
## limbs move. Presentation only.

## The row's pictures on a 720-line screen, and what is kept clear under and beside it.
const PICTURE: float = 56.0
const FOOT_ROOM: float = 14.0
const SIDE: float = 24.0
## The other tiles of the row while one is lit.
const REST: float = 0.42
## A head's tile (without its point), how far over the head it hangs and how it comes and goes.
const HEAD_PICTURE: float = 56.0
const HEAD_RISE: float = 0.18
const POINT: float = 9.0
const COME: float = 0.14
const GO: float = 0.16
const SEAL_SIDE: float = 36.0
const SEAL_FLASH: float = 0.5


## A tile over a head.
class Over extends RefCounted:
	var piece: BattleMoveRow.Piece
	var since: float = 0.0
	var seconds: float = 1.0
	var named: bool = false


## The words of a run that has more to tell than its ink (a rest of its own under way).
var note: Label
var ink: LevelInk
var row: BattleMoveRow
var view: WorldVoxelView
var player_id: StringName = &""
var teacher_id: StringName = &""
## The tiles over the heads now: true (the player's), false (the master's).
var overs: Dictionary[bool, Over] = {}
## The school's seal is lit, and for how long it has been.
var sealed: bool = false
var _sealed_for: float = 99.0
var _school: CombatSchoolSkeleton
## What stands over the map that a head's tile keeps clear of: the status card, on the screen.
var clear_of := Rect2()
## The room 跳过 takes at the foot's right.
var aside: float = 0.0


func _init() -> void:
	super()
	name = "TrainingHud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note = Label.new()
	note.name = "Status"
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_color_override("font_color", LIGHT)
	note.add_theme_color_override("font_outline_color", Color(BLACK, 0.9))
	note.add_theme_constant_override("outline_size", 5)
	add_child(note)
	ink = LevelInk.new()
	add_child(ink)
	row = BattleMoveRow.new()
	row.inert = true
	row.centred = true
	row.rest = REST
	add_child(row)
	resized.connect(layout)


## The run is at `leg` now: its stroke, its row (empty slots where the master is about to go
## through it), its school's seal.
func turn_to(leg: TrainingLeg) -> void:
	overs.clear()
	sealed = false
	_sealed_for = 99.0
	_school = leg.moves.skeleton() if leg.moves != null else null
	row.lit = &""
	var pieces: Array[BattleMoveRow.Piece] = leg.moves.pieces if leg.moves != null else ([] as Array[BattleMoveRow.Piece])
	row.visible = not pieces.is_empty()
	row.show_pieces(pieces)
	row.away = BattleMoveRow.ids_of(pieces) if leg.first else ([] as Array[StringName])
	ink.tell(leg.title, leg.ink_from, leg.ink_to, leg.by_levels)
	ink.value = leg.began
	layout()


## What the run says besides its ink ("" nothing).
func say(words: String) -> void:
	if note.text != words:
		note.text = words
		layout()


func show_move(mine: bool, piece: BattleMoveRow.Piece, seconds_of: float, named: bool) -> void:
	var over := Over.new()
	over.piece = piece
	over.seconds = seconds_of
	over.named = named
	overs[mine] = over
	# The row lights what the student is at; the master's is his own (the blow he feeds, the move he
	# is a moment ahead with).
	if mine and not row.away.has(piece.id):
		row.lit = piece.id
	queue_redraw()


func light_seal(on: bool) -> void:
	sealed = on
	_sealed_for = 0.0
	queue_redraw()


## The master has shown `piece`: from over his head into its slot.
func take_in(piece: BattleMoveRow.Piece) -> void:
	var over: Variant = _over_head(overs.has(false) and overs[false].piece == piece)
	row.land(piece.id, float(GrowthFx.training().get("form", {}).get("land", 0.35)), get_global_transform() * (over as Vector2) if over is Vector2 else null)


## Nothing over the heads, nothing lit (the figures rest).
func quiet() -> void:
	overs.clear()
	row.lit = &""
	sealed = false
	queue_redraw()


# ---------------------------------------------------------------- where it stands

## The parts at the foot: 720 lines are the measure, the pictures at whole pixels.
func layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var k: float = minf(size.x / CANVAS.x, size.y / CANVAS.y)
	# Clear of 跳过 on both sides, so that the row stays in the middle.
	var room: float = size.x - 2.0 * maxf(SIDE, aside + SIDE)
	row.most = PICTURE * k
	var tall: float = 0.0
	if row.visible:
		var wide: float = minf(row.wide(), room)
		row.size.x = wide
		tall = row.custom_minimum_size.y
		row.size.y = tall
		row.position = Vector2(roundf((size.x - wide) * 0.5), roundf(size.y - FOOT_ROOM - tall))
	var foot: float = size.y - FOOT_ROOM - tall
	# (A long name makes it longer, or stands over it: the stroke is no stump.)
	ink.fit(room)
	var ink_wide: float = minf(room, maxf(maxf(row.wide() if row.visible else 0.0, 420.0 * maxf(1.0, k)), 0.0 if ink.above else ink.least_wide()))
	ink.size = Vector2(ink_wide, ink.custom_minimum_size.y)
	# (Over a row it stands in the seals' own line of air.)
	ink.position = Vector2(roundf((size.x - ink_wide) * 0.5), roundf(foot - ink.size.y + (2.0 if row.visible else -10.0)))
	note.visible = not note.text.is_empty()
	if note.visible:
		note.size = Vector2(minf(size.x - 2.0 * SIDE, 640.0), 0.0)
		note.size.y = note.get_combined_minimum_size().y
		note.position = Vector2(roundf((size.x - note.size.x) * 0.5), roundf(ink.position.y - note.size.y - 6.0))
	queue_redraw()


## Where the foot begins: nothing of the show's figures should stand under it.
func top() -> float:
	return note.position.y if note.visible else ink.position.y


## Where the tile over `mine`'s head has its point (null: the head is not to be seen).
func _over_head(master: bool) -> Variant:
	var id: StringName = teacher_id if master else player_id
	var rise: float = float(look().get("head_rise", 2.15)) + HEAD_RISE
	return BattleHudPaint.over_feet(view, id, rise, self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sealed_for += delta
	for mine: bool in overs.keys():
		overs[mine].since += delta
		if overs[mine].since > overs[mine].seconds + GO:
			overs.erase(mine)
	if not row.lit.is_empty() and not overs.values().any(func(over: Over) -> bool: return over.piece.id == row.lit):
		row.lit = &""
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	ci = get_canvas_item()
	_draw_ground()
	if _school != null and row.visible:
		_draw_school(Vector2(row.position.x + minf(0.0, (row.size.x - row.wide()) * 0.5) - 14.0 - SEAL_SIDE * 0.5, row.position.y + row.size.y - row.tile_size().y * 0.5 - 2.0))
	for mine: bool in [false, true]:
		if overs.has(mine):
			_draw_over(overs[mine], mine)


## The soft dark the row reads on, as the fight's.
func _draw_ground() -> void:
	var from: float = top() - 46.0
	var clear := Color(0.04, 0.02, 0.02, 0.0)
	var dark := Color(0.04, 0.02, 0.02, 0.62)
	draw_polygon(PackedVector2Array([Vector2(0.0, from), Vector2(size.x, from), size, Vector2(0.0, size.y)]), PackedColorArray([clear, clear, dark, dark]))


func _draw_school(c: Vector2) -> void:
	var flash: float = clampf(1.0 - _sealed_for / SEAL_FLASH, 0.0, 1.0) if sealed else 0.0
	if sealed:
		glow(c, SEAL_SIDE * (1.0 + 0.7 * flash), Color(GOLD_PALE, 0.5 + 0.4 * flash))
	_stamp_school(c, SEAL_SIDE, 24, sealed)


## The school's one character on gold, or its sign; dull while it is not won.
func _stamp_school(c: Vector2, side: float, px: int, won: bool) -> void:
	var fill: Color = GOLD if won else UiPalette.STROKE_DEEP.lerp(GOLD, 0.25)
	if worded():
		stamp(c, side, fill, _school.label(), px, &"", 0.0, 1.0, 1.0 if won else 0.8)
	else:
		stamp(c, side, fill, "", px, BattlePictures.earn_sign(_school.earn), 0.0, 1.0, 1.0 if won else 0.8)


func _draw_over(over: Over, mine: bool) -> void:
	var at: Variant = _over_head(not mine)
	if at == null:
		return
	var come: float = clampf(over.since / COME, 0.0, 1.0)
	var go: float = clampf((over.since - over.seconds) / GO, 0.0, 1.0)
	# A tile on its way into the row has left the head.
	if row.is_coming(over.piece.id) or go >= 1.0:
		return
	var side: float = row.crisp(BattleMoveRow.DOTS, HEAD_PICTURE * maxf(0.75, minf(size.x / CANVAS.x, size.y / CANVAS.y)))
	var tip: Vector2 = (at as Vector2) + Vector2(0.0, 8.0 * (1.0 - come) - 6.0 * go)
	tip = Vector2(clampf(tip.x, side, size.x - side), maxf(side + POINT + 14.0, tip.y)).round()
	var fade: float = come * (1.0 - go)
	var frame: Rect2 = _clear(Rect2(tip.x - side * 0.5 - 3.0, tip.y - POINT - side - 6.0, side + 6.0, side + 6.0))
	draw_rect(Rect2(frame.position + Vector2(2.0, 3.0), frame.size), Color(0, 0, 0, 0.4 * fade))
	if tip.y > frame.end.y:
		var foot: float = clampf(tip.x, frame.position.x + 9.0, frame.end.x - 9.0)
		draw_colored_polygon(PackedVector2Array([Vector2(foot - 7.0, frame.end.y - 1.0), Vector2(foot + 7.0, frame.end.y - 1.0), tip]), Color(LIGHT, fade))
	draw_rect(frame, Color(LIGHT, fade))
	draw_rect(frame.grow(-1.0), Color(bright(over.piece.tag), fade))
	var window: Rect2 = frame.grow(-3.0)
	draw_rect(window, Color(PAPER, fade))
	var art: Texture2D = picture(over.piece.picture, over.piece.tag, false)
	if art != null:
		draw_texture_rect(art, window, false, Color(1, 1, 1, fade))
	if fade > 0.6:
		seal(Vector2(frame.end.x - 1.0, frame.position.y + 1.0), over.piece.tag, 20.0, GameTheme.BODY_SIZE)
	if over.named:
		_draw_name(over, frame, come, fade)
	if mine and sealed and _school != null:
		# Beside the student's tile, on the side the master's does not hang.
		var master: Variant = _over_head(true) if overs.has(false) else null
		var left: bool = master is Vector2 and (master as Vector2).x > tip.x
		var c := Vector2(frame.position.x - 20.0 if left else frame.end.x + 26.0, frame.get_center().y)
		glow(c, 24.0, Color(GOLD_PALE, 0.8 * fade))
		_stamp_school(c, 24.0, GameTheme.BODY_SIZE, true)


## A head's tile moved off the status card: beside it where the head stands by its edge, else under it.
func _clear(frame: Rect2) -> Rect2:
	var card: Rect2 = get_global_transform().affine_inverse() * clear_of
	if not card.has_area() or not card.grow(6.0).intersects(frame):
		return frame
	if card.end.x - frame.position.x <= frame.size.x:
		frame.position.x = card.end.x + 6.0
	else:
		frame.position.y = card.end.y + 6.0
	return frame.abs()


## The move's name beside its tile, written on a stroke of ink as the master calls it out; over the
## tile where there is no room beside it.
func _draw_name(over: Over, frame: Rect2, written: float, fade: float) -> void:
	var px: int = GameTheme.BODY_SIZE
	var wide: float = pf.get_string_size(over.piece.name, L, -1, px).x
	var x: float = frame.end.x + 16.0
	var y: float = frame.get_center().y + 4.0
	if x + wide + 24.0 > size.x:
		x = clampf(frame.get_center().x - wide * 0.5, 16.0, maxf(16.0, size.x - wide - 24.0))
		y = maxf(18.0, frame.position.y - 24.0)
	Brush.stroke(ci, Rect2(x - 14.0, y - 14.0, wide + 28.0, 28.0), Color(bright(over.piece.tag).darkened(0.62), 0.95 * fade), written, Brush.seed_of(over.piece.name), 14.0, false, Vector2(14.0, 14.0 + wide))
	txt(Vector2(x, y), over.piece.name, px, Color(LIGHT, fade))
