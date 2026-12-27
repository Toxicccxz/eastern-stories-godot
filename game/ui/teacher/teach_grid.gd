class_name TeachGrid
extends Container

## The master's part of the 武学谱. Each branch stays together, including a basic skill's
## second and later arts. Only the chart scrolls; the page keeps its explanation and actions.
signal pointed(skill_id: StringName)
signal chosen(skill_id: StringName)

const MIN_COLUMN: float = 292.0
const GUTTER: float = 32.0
const SIDE: float = 3.0
const HEAD: float = 25.0
const GAP: float = 3.0

class Branch:
	var use_id: StringName
	var title: String
	var basic: TeachTile
	var members: Array[TeachTile] = []
	var heading := Rect2()


var board: TeachBoard
var tiles: Dictionary[StringName, TeachTile] = {}
## The entries in each row, from left to right.
var rows: Array[Array] = []
var above: Array[Control] = []
var below: Control

var _branches: Array[Branch] = []
var _height: float = 0.0
var _picked: StringName = &""


func _init() -> void:
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## An entry already shown keeps its control and its focus.
func show_board(p_board: TeachBoard) -> void:
	board = p_board
	var kept: Dictionary[StringName, TeachTile] = {}
	if board != null:
		var chart: MartialChart = board._chart_now() if board._teacher != null else null
		for shown: TeachBoard.Tile in board.tiles:
			var view: TeachTile = tiles.get(shown.skill_id)
			if view == null:
				view = TeachTile.new()
				view.name = "Tile_%s" % shown.skill_id
				add_child(view)
				view.pointed.connect(func(which: TeachTile) -> void: pointed.emit(which.tile.skill_id))
				view.chosen.connect(func(which: TeachTile) -> void: chosen.emit(which.tile.skill_id))
			var entry: MartialChart.Entry = chart.entry_of(shown.skill_id) if chart != null else null
			if entry == null:
				# A standalone board need not have a world or a player's chart behind it.
				entry = MartialChart.Entry.new()
				entry.key = "skill:%s" % shown.skill_id
				entry.kind = MartialChart.Kind.SPECIAL if shown.art else MartialChart.Kind.BASIC
				entry.name = shown.skill.display_name if shown.skill != null else ""
				entry.level = shown.level
				entry.status = MartialChart.Status.LEARNED if shown.level > 0 else MartialChart.Status.OPEN
			view.show_entry(shown, entry)
			kept[shown.skill_id] = view
	for skill_id: StringName in tiles:
		if not kept.has(skill_id):
			tiles[skill_id].hide()
			tiles[skill_id].queue_free()
	tiles = kept
	_group()
	pick(_picked if tiles.has(_picked) else &"")
	_lay()
	queue_sort()


## As on the 武学谱, an art belongs under its first use, even when the teacher does not
## teach that use. Bases with arts come first, then the smaller branches, in teaching order.
func _group() -> void:
	_branches.clear()
	if board == null:
		return
	var ordered: Array[TeachBoard.Tile] = []
	for column: TeachBoard.Column in board.columns:
		ordered.append_array(column.tiles())
	if ordered.is_empty():
		ordered = board.tiles
	var groups: Dictionary[StringName, Branch] = {}
	for shown: TeachBoard.Tile in ordered:
		var use: StringName = shown.skill_id
		if shown.art and shown.skill != null:
			var uses: Array[StringName] = shown.skill.valid_enabled_uses()
			use = uses[0] if not uses.is_empty() else MartialChart.LORE
		if not SkillUseIds.KINDS.has(use):
			use = MartialChart.LORE
		if not groups.has(use):
			var branch := Branch.new()
			branch.use_id = use
			branch.title = tr(SkillUseIds.KINDS.get(use, MartialChart.LORE_TITLE))
			groups[use] = branch
		var group: Branch = groups[use]
		var view: TeachTile = tiles[shown.skill_id]
		if not shown.art and use != MartialChart.LORE:
			group.basic = view
			group.members.push_front(view)
		else:
			group.members.append(view)
	for paired: bool in [true, false]:
		for group: Branch in groups.values():
			if (group.basic != null and group.members.size() > 1) == paired:
				_branches.append(group)


## The selected slip and its own branch. Moving the mouse only washes the row under it.
func pick(skill_id: StringName) -> void:
	_picked = skill_id
	relate(&"", false)


## The page can also point across the chart to a requirement (for example, 基本内功).
func relate(skill_id: StringName, required: bool) -> void:
	for branch: Branch in _branches:
		var same: bool = branch.use_id != MartialChart.LORE and branch.members.has(tiles.get(_picked))
		for view: TeachTile in branch.members:
			var id: StringName = view.tile.skill_id
			view.highlight(id == _picked, id != _picked and (same or id == skill_id), id == skill_id and required)
	queue_redraw()


func preview(on: bool) -> void:
	for view: TeachTile in tiles.values():
		if view.preview != on:
			view.preview = on
			queue_sort()


func show_rises(rises: Dictionary[StringName, int]) -> void:
	for id: StringName in tiles:
		tiles[id].rose = rises.get(id, 0)
	queue_sort()


func first_tile() -> TeachTile:
	return null if _branches.is_empty() else _branches[0].members[0]


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay()


func _get_minimum_size() -> Vector2:
	return Vector2(0, _height)


## Keep corresponding rows in neighbouring branches level even when a translation wraps.
func _lay() -> void:
	rows.clear()
	var y: float = 1.0
	if size.x >= 120.0:
		var across: int = 2 if _branches.size() > 1 and size.x >= 2 * (MIN_COLUMN + SIDE) + GUTTER else 1
		var width: float = floorf((size.x - SIDE * 2.0 - GUTTER * (across - 1)) / across)
		for start: int in range(0, _branches.size(), across):
			var pair: Array[Branch] = _branches.slice(start, start + across)
			var count: int = 0
			for index: int in pair.size():
				var branch: Branch = pair[index]
				branch.heading = Rect2(SIDE + index * (width + GUTTER), y, width, HEAD)
				count = maxi(count, branch.members.size())
			y += HEAD
			for i: int in count:
				var row: Array[TeachTile] = []
				var row_height: float = 0.0
				for branch: Branch in pair:
					if i >= branch.members.size():
						continue
					var view: TeachTile = branch.members[i]
					row.append(view)
					var tall: float = view.fit(width, branch.basic != null and i > 0)
					fit_child_in_rect(view, Rect2(branch.heading.position.x, y, width, tall))
					row_height = maxf(row_height, tall)
				y += row_height + GAP
				rows.append(row)
			y += GAP
	var height: float = 0.0 if rows.is_empty() else y - GAP
	if not is_equal_approx(height, _height):
		_height = height
		update_minimum_size()
	_wire()
	queue_redraw()


## Left/right cross the gutter. Up/down stay on their side past a shorter branch.
func _wire() -> void:
	if rows.is_empty() or not is_inside_tree():
		return
	var over: Array[Control] = []
	for control: Control in above:
		if is_instance_valid(control) and control.is_inside_tree():
			over.append(control)
	var previous: Dictionary[int, TeachTile] = {}
	for row: Array in rows:
		for index: int in row.size():
			var view: TeachTile = row[index]
			var lane: int = 0 if view.position.x < size.x * 0.5 else 1
			view.focus_neighbor_left = view.get_path_to(row[0])
			view.focus_neighbor_right = view.get_path_to(row[-1])
			if previous.has(lane):
				var before: TeachTile = previous[lane]
				view.focus_neighbor_top = view.get_path_to(before)
				before.focus_neighbor_bottom = before.get_path_to(view)
			else:
				view.focus_neighbor_top = view.get_path_to(over[0 if lane == 0 else -1] if not over.is_empty() else view)
			view.focus_neighbor_bottom = view.get_path_to(below) if is_instance_valid(below) and below.is_inside_tree() else NodePath()
			previous[lane] = view
	for index: int in over.size():
		var figure: Control = over[index]
		figure.focus_neighbor_top = figure.get_path_to(figure)
		figure.focus_neighbor_left = figure.get_path_to(over[maxi(index - 1, 0)])
		figure.focus_neighbor_right = figure.get_path_to(over[mini(index + 1, over.size() - 1)])
		figure.focus_neighbor_bottom = figure.get_path_to(rows[0][0 if index == 0 else -1])


func _draw() -> void:
	if rows.is_empty():
		return
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	for branch: Branch in _branches:
		var active: bool = branch.members.has(tiles.get(_picked))
		var head: Rect2 = branch.heading
		var colour: Color = UiPalette.LACQUER if active else UiPalette.INK
		var wide: float = font.get_string_size(branch.title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var base: float = head.position.y + (HEAD + font.get_ascent(px) - font.get_descent(px)) * 0.5
		draw_string(font, Vector2(head.position.x + 2, base), branch.title, HORIZONTAL_ALIGNMENT_LEFT, head.size.x - 10, px, colour)
		var end := Vector2(head.end.x - 3, head.position.y + 12)
		if wide + 16.0 < head.size.x:
			draw_line(Vector2(head.position.x + wide + 12, end.y), end, Color("b49261"))
		draw_rect(Rect2(end - Vector2(3, 3), Vector2(6, 6)), UiPalette.LACQUER)
		if branch.basic != null:
			_links(branch)


## Shared stem for several arts of one basic skill. Both ends must be learned for a
## solid line; the route to the selected entry lights up.
func _links(branch: Branch) -> void:
	var root: TeachTile = branch.basic
	var stem := root.position + Vector2(root.plaque.glyph_center().x, root.plaque.size.y - 5)
	for view: TeachTile in branch.members:
		if view == root:
			continue
		var corner := Vector2(stem.x, view.position.y + view.plaque.glyph_center().y)
		var end := Vector2(view.position.x + view.plaque.position.x + 4.0, corner.y)
		var active: bool = root.picked or view.picked
		if root.tile.level > 0 and view.tile.level > 0:
			var points := PackedVector2Array([stem, corner, end])
			draw_polyline(points, Color("85501d"), 3.0)
			draw_polyline(points, UiBlocks.GILT if active else UiBlocks.GILT.darkened(0.25), 2.0)
		else:
			var ink: Color = UiPalette.LACQUER if active else Color("986d3d")
			MartialChartNode.dashed(self, stem, corner, ink, 2.0, 4.0, 3.0)
			MartialChartNode.dashed(self, corner, end, ink, 2.0, 4.0, 3.0)
		stem = corner
