class_name LedgerList
extends VBoxContainer
## A ledger's lines (LedgerRow) by what each stands for (an item's instance id): written again
## and again as the things change, the lines stay where they are. One whose thing is gone
## leaves (a seal on it when it was sold, then it folds away), and the focus it held goes to
## the line after it. A corpse's and a chest's things, a 当铺's goods.

## A line was pressed.
signal line_pressed(id: StringName)

## Whether the lines draw themselves as on paper (LedgerRow.ledger).
var ledger: bool = true:
	set(value):
		ledger = value
		for line: LedgerRow in _lines.values():
			line.ledger = value
## A line's height off paper.
var plain_height: float = 44.0
var _lines: Dictionary[StringName, LedgerRow] = {}


func _init() -> void:
	add_theme_constant_override("separation", 0)


## `id`'s line: the one it has, else a new one at the list's end.
func write(id: StringName) -> LedgerRow:
	var line: LedgerRow = _lines.get(id)
	if line != null:
		return line
	line = LedgerRow.new()
	line.name = "Line"
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.plain_height = plain_height
	line.custom_minimum_size.y = plain_height
	line.ledger = ledger
	line.pressed.connect(func() -> void: line_pressed.emit(id))
	add_child(line)
	_lines[id] = line
	return line


## `id`'s line, or null.
func line(id: StringName) -> LedgerRow:
	return _lines.get(id)


## The things that have a line, in the list's order.
func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for child: Node in get_children():
		var id: Variant = _lines.find_key(child)
		if id != null:
			out.append(id)
	return out


## The thing whose line stands nearest `id`'s: the one after it first, then the one before
## (&"" when it stands alone or has no line).
func beside(id: StringName) -> StringName:
	var line: LedgerRow = _lines.get(id)
	if line == null:
		return &""
	var lines: Array[Node] = get_children()
	var at: int = line.get_index()
	for step: int in range(1, lines.size()):
		for index: int in [at + step, at - step]:
			if index >= 0 and index < lines.size():
				var key: Variant = _lines.find_key(lines[index])
				if key != null:
					return key
	return &""


## Only `kept` stay: every other line leaves, with the seal `seals` gives its thing (none
## given: a plain red seal).
func keep(kept: Array[StringName], seals: Dictionary[StringName, String] = {}) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	for id: StringName in _lines.keys():
		if kept.has(id):
			continue
		var gone: LedgerRow = _lines[id]
		var at: int = gone.get_index()
		_lines.erase(id)
		if gone == focused:
			var next: LedgerRow = _near(at)
			if next != null:
				FocusNav.give(next)
			else:
				gone.release_focus()
		gone.leave(seals.get(id, ""))


## No lines at all, at once.
func clear() -> void:
	_lines.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


## The first line that can be pressed, or null.
func first() -> LedgerRow:
	return _near(-1)


## The line nearest the `at`th that stays and can be pressed: after it first, then before.
func _near(at: int) -> LedgerRow:
	var lines: Array[Node] = get_children()
	for step: int in range(1, lines.size() + 1):
		for index: int in [at + step, at - step]:
			if index < 0 or index >= lines.size():
				continue
			var line := lines[index] as LedgerRow
			if line != null and not line.disabled and _lines.find_key(line) != null:
				return line
	return null
