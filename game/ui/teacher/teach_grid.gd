class_name TeachGrid
extends Container

## Native (请教一页 二; DECISIONS「请教一页」): the tiles of a master's 请教 page, laid by columns — a
## basic skill with the school's art under it. Where the columns do not fit side by side they
## fold into two rows: the pairs as they are, the basic skills without an art half over half; and
## where even that is too wide the tiles are smaller. The page does not scroll: a master of
## fourteen skills fits the smallest paper in two rows of tiles, and the lines and plates of the
## tile pointed at keep their room under them.

signal pointed(skill_id: StringName)
signal hovered(skill_id: StringName)
signal chosen(skill_id: StringName)

## Between the two rows (a basic skill and its art), between two bands, over the first row (a
## pointed tile lifts, a tag stands over its corner) and under the last.
const PAIR_GAP: float = 2.0
const BAND_GAP: float = 6.0
const TOP: float = 3.0
const FOOT: float = 1.0
## Between two columns: as much as there is room for, within these.
const MIN_GAP: float = 2.0
const MAX_GAP: float = 14.0

var board: TeachBoard
## The tiles shown, by skill.
var tiles: Dictionary[StringName, TeachTile] = {}
## Where ↓ from the last row goes (the page's plate).
var below: Control
## What stands over the tiles, left to right (the page's two numbers): ↑ from the first row goes
## to the one on its side, ↓ from them back to that row's ends.
var above: Array[Control] = []
## The rows of tiles as they lie, top to bottom, each left to right.
var rows: Array[Array] = []
## A tile's side as they lie now (TeachTile.SIDE where they have the room).
var side: float = TeachTile.SIDE

var _height: float = 0.0
var _picked: StringName = &""
static var _soft: GradientTexture2D


func _init() -> void:
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Shows `p_board`'s tiles; a tile already shown stays the control it was (and keeps the focus).
func show_board(p_board: TeachBoard) -> void:
	board = p_board
	var kept: Dictionary[StringName, TeachTile] = {}
	if board != null:
		for shown: TeachBoard.Tile in board.tiles:
			var view: TeachTile = tiles.get(shown.skill_id)
			if view == null:
				view = TeachTile.new()
				view.name = "Tile_%s" % shown.skill_id
				add_child(view)
				view.pointed.connect(func(which: TeachTile) -> void: pointed.emit(which.tile.skill_id))
				view.chosen.connect(func(which: TeachTile) -> void: chosen.emit(which.tile.skill_id))
				view.mouse_entered.connect(func() -> void: hovered.emit(view.tile.skill_id))
			view.tile = shown
			kept[shown.skill_id] = view
	for skill_id: StringName in tiles:
		if not kept.has(skill_id):
			tiles[skill_id].queue_free()
	tiles = kept
	_lay()
	queue_sort()


## The tile pointed at (&"": none).
func pick(skill_id: StringName) -> void:
	_picked = skill_id
	for id: StringName in tiles:
		tiles[id].picked = id == skill_id
	queue_redraw()


## 「请师父安排」 is pointed at: the tiles show where it takes them.
func preview(on: bool) -> void:
	for id: StringName in tiles:
		tiles[id].preview = on


## The levels the last run gave (skill -> levels; none: the tags go).
func show_rises(rises: Dictionary[StringName, int]) -> void:
	for id: StringName in tiles:
		tiles[id].rose = rises.get(id, 0)


func first_tile() -> TeachTile:
	return null if rows.is_empty() or rows[0].is_empty() else rows[0][0]


## How the tiles lie in a grid of some width.
class Fold extends RefCounted:
	## A tile's side.
	var side: float = TeachTile.SIDE
	## What stands in each place, left to right: [the upper tile, the lower one] (TeachBoard.Tile;
	## either may be null).
	var stacks: Array[Array] = []
	## How many stand side by side (more than that: the next band, which today's masters never need).
	var per: int = 1


## `columns` as they lie in a grid `wide`. Side by side where they fit: a basic skill with its art
## under it (an art without its basic skill in the lower row, or all in one row where no basic
## skill is taught). Else folded: the pairs, an art beside its basic skill's first (nothing over
## it: what is over an art is its basic skill), then the skills that stand alone half over half
## in reading order; with smaller tiles where that is still too wide.
static func fold(columns: Array[TeachBoard.Column], wide: float) -> Fold:
	var out := Fold.new()
	out.per = _per(wide, TeachTile.SIDE)
	var based: bool = false
	for column: TeachBoard.Column in columns:
		based = based or column.basic != null
	if columns.size() <= out.per:
		for column: TeachBoard.Column in columns:
			if column.basic != null:
				out.stacks.append([column.basic, column.art])
			else:
				out.stacks.append([null, column.art] if based else [column.art, null])
		return out
	var alone: Array[TeachBoard.Tile] = []
	for column: TeachBoard.Column in columns:
		if column.basic != null and column.art != null:
			out.stacks.append([column.basic, column.art])
		elif column.basic == null and based:
			out.stacks.append([null, column.art])
		else:
			alone.append(column.basic if column.basic != null else column.art)
	var half: int = ceili(alone.size() / 2.0)
	for index: int in half:
		out.stacks.append([alone[index], alone[index + half] if index + half < alone.size() else null])
	if out.stacks.size() > out.per:
		out.side = maxf(TeachTile.LEAST, floorf((wide + MIN_GAP) / out.stacks.size() - MIN_GAP))
		out.per = _per(wide, out.side)
	return out


static func _per(wide: float, tile: float) -> int:
	return maxi(1, floori((wide + MIN_GAP) / (tile + MIN_GAP)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay()


func _get_minimum_size() -> Vector2:
	return Vector2(TeachTile.LEAST, _height)


func _lay() -> void:
	rows.clear()
	var y: float = TOP
	side = TeachTile.SIDE
	if board != null and size.x > 0.0:
		var folded: Fold = fold(board.columns, size.x)
		side = folded.side
		for from: int in range(0, folded.stacks.size(), folded.per):
			var band: Array[Array] = folded.stacks.slice(from, from + folded.per)
			var count: int = band.size()
			var gap: float = MAX_GAP if count <= 1 else clampf(floorf((size.x - count * side) / (count - 1)), MIN_GAP, MAX_GAP)
			# A band with nothing in its upper row is one row.
			var drop: float = 0.0
			for stack: Array in band:
				if stack[0] != null:
					drop = side + PAIR_GAP
			var upper: Array[TeachTile] = []
			var lower: Array[TeachTile] = []
			for index: int in count:
				var x: float = index * (side + gap)
				if band[index][0] != null:
					upper.append(_place(band[index][0], Vector2(x, y)))
				if band[index][1] != null:
					lower.append(_place(band[index][1], Vector2(x, y + drop)))
			if not upper.is_empty():
				rows.append(upper)
			if not lower.is_empty():
				rows.append(lower)
			y += side + (0.0 if lower.is_empty() else drop) + BAND_GAP
		y -= BAND_GAP
	var height: float = 0.0 if rows.is_empty() else y + FOOT
	if not is_equal_approx(height, _height):
		_height = height
		update_minimum_size()
	_wire()
	queue_redraw()


func _place(shown: TeachBoard.Tile, at: Vector2) -> TeachTile:
	var view: TeachTile = tiles[shown.skill_id]
	view.custom_minimum_size = Vector2(side, side)
	fit_child_in_rect(view, Rect2(at, Vector2(side, side)))
	return view


## The arrows: along a row, and to the tile nearest above or below; ↓ from the last row leaves
## for `below`, ↑ from the first for what stands `above` on its side (none: it stays).
func _wire() -> void:
	var over: Array[Control] = []
	for control: Control in above:
		if is_instance_valid(control) and control.is_inside_tree():
			over.append(control)
	for at: int in rows.size():
		var row: Array = rows[at]
		for index: int in row.size():
			var view: TeachTile = row[index]
			view.focus_neighbor_left = view.get_path_to(row[maxi(index - 1, 0)])
			view.focus_neighbor_right = view.get_path_to(row[mini(index + 1, row.size() - 1)])
			var up: Control = view
			if at > 0:
				up = _nearest(rows[at - 1], view)
			elif not over.is_empty() and view.is_inside_tree():
				up = over[0] if index * 2 < row.size() else over[-1]
			view.focus_neighbor_top = view.get_path_to(up)
			var under: Control = _nearest(rows[at + 1], view) if at + 1 < rows.size() else below
			view.focus_neighbor_bottom = view.get_path_to(under) if under != null and under.is_inside_tree() and view.is_inside_tree() else NodePath()
			view.focus_next = NodePath()
			view.focus_previous = NodePath()
	if rows.is_empty() or rows[0].is_empty() or not is_inside_tree():
		return
	var first: Array = rows[0]
	for index: int in over.size():
		var figure: Control = over[index]
		figure.focus_neighbor_top = figure.get_path_to(figure)
		figure.focus_neighbor_left = figure.get_path_to(over[maxi(index - 1, 0)])
		figure.focus_neighbor_right = figure.get_path_to(over[mini(index + 1, over.size() - 1)])
		figure.focus_neighbor_bottom = figure.get_path_to(first[0] if index == 0 else first[-1])
		figure.focus_next = NodePath()
		figure.focus_previous = NodePath()


func _nearest(row: Array, to: TeachTile) -> TeachTile:
	var best: TeachTile = row[0]
	for view: TeachTile in row:
		if absf(view.position.x - to.position.x) < absf(best.position.x - to.position.x):
			best = view
	return best


func _draw() -> void:
	var view: TeachTile = tiles.get(_picked)
	if view == null:
		return
	if _soft == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 96
		_soft.height = 96
	var c: Vector2 = view.position + view.size * 0.5 - Vector2(0.0, TeachTile.LIFT)
	var reach: float = roundf(view.size.x * 0.83)
	draw_texture_rect(_soft, Rect2(c - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false, Color(TeachTile.GOLD_PALE, 0.7))
