extends RefCounted

## 背包 with real D-pad presses (DECISIONS「手柄焦点区」), at 1280×720 and 960×540 logical: in
## the game's menu, the page's top stays in the page and B steps back to the row read before
## it closes the menu; on the page itself, a stack's amount box on its own line (←/→ step it,
## ↑/↓ leave it), the actions linked line by line whatever the tag's swing, the rail's right
## the row read, else the first row listed (the 钱袋 only when a section lists nothing, even
## with the 钱袋 read), the 钱袋's left the section shown and up the last row listed,
## the body entered at the thing read and left to the first action (no body on a narrow page:
## the last action keeps the keys), and the 脱掉 chip keeping the keys when it says 穿戴.
## TEST-ONLY rows, made here.

const PanelScene := preload("res://scenes/ui/player_inventory_panel.tscn")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")
const ShellTests := preload("res://tests/application/application_shell_test.gd")

const SWORD: StringName = &"es2:obj/longsword"
const HAT: StringName = &"es2:d/choyin/obj/hat"
const CAKE: StringName = &"es2:d/choyin/npc/obj/cake"
const KNIFE: StringName = &"es2:d/snow/npc/obj/throwing_knife"
const SILVER: StringName = &"es2:obj/money/silver"
const COIN: StringName = &"es2:obj/money/coin"

## A 1280×720 window at 100% (1280×720 logical, the body beside the tag) and at 133% (960×540).
const SCALES: Array[float] = [1.0, 4.0 / 3.0]
const WINDOW := Vector2i(1280, 720)

var _count: int = 0
var _failures: Array[String] = []
var _unhandled: Array[StringName] = []
## The 背包 page's size in the menu at each of SCALES (the page alone is tried at the same).
var _pages: Array[Vector2] = []
var _hat_worn: bool = true


class Spy extends Node:
	var seen: Array[StringName]
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			seen.append(&"ui_cancel")


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var size_before: Vector2i = tree.root.size
	var scale_before: float = tree.root.content_scale_factor
	await _test_menu(tree)
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	var spy := Spy.new()
	spy.seen = _unhandled
	tree.root.add_child(spy)
	for index: int in _pages.size():
		await _scale(tree, SCALES[index])
		await _test_page(tree, _pages[index], index == 0)
	await _test_long_names(tree)
	spy.queue_free()
	pad.queue_free()
	tree.root.size = size_before
	tree.root.content_scale_factor = scale_before
	await _frames(tree, 2)
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


## The game's menu on the 背包, through the shell (it owns PadSupport and closes the menu on B).
func _test_menu(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	_check(shell.configure_before_start(GameSaveStorageProfile.isolated_test("pad-walk-bag"), ShellTests.MemoryFiles.new(), null, ShellTests.MemoryFiles.new()), "shell configures")
	tree.root.add_child(shell)
	await _frames(tree, 3)
	_check(PublicNewGameTestFixture.request(shell), "New Game")
	await _frames(tree, 3)
	if shell.shell_state().mode() == ApplicationShellState.Mode.RESULT:
		PublicNewGameTestFixture.confirm(shell)
		await _frames(tree, 3)
	var session: WorldSessionController = shell.runtime_host().current_session()
	_check(session != null and shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING, "playing")
	if session == null:
		shell.queue_free()
		await tree.process_frame
		return
	var ui: SharedGameplayUI = session.shared_ui()
	var menu: GameMenu = ui.menu
	var panel: PlayerInventoryPanel = ui.inventory_panel
	for scale: float in SCALES:
		await _scale(tree, scale)
		var at: String = "%dx%d" % [roundi(WINDOW.x / scale), roundi(WINDOW.y / scale)]
		ui.open_inventory()
		await _frames(tree, 6)
		_pages.append(panel.size)
		_check(panel.cloth.figure.visible == is_equal_approx(scale, 1.0), "%s: the body shows on the tall canvas only (%s)" % [at, panel.cloth.figure.visible])
		var page: Control = menu.pages[GameMenu.Tab.INVENTORY]
		var row: Control = panel.focus_target()
		_check(menu.is_presented() and row != null and row.has_focus() and row.get_parent() == panel.row_container, "%s: the 背包 opens on the row read (at %s)" % [at, _focused(tree)])
		if row == null or not row.has_focus():
			continue
		# The page's top stays in the page: the tabs are LB/RB's.
		await _press(tree, JOY_BUTTON_DPAD_UP)
		_check(row.has_focus(), "%s: ↑ from the first row stays (at %s)" % [at, _focused(tree)])
		await _press(tree, JOY_BUTTON_DPAD_LEFT)
		var shown: Button = panel.section_buttons[panel.current_section()]
		_check(shown.has_focus(), "%s: ← from a row: the section shown (at %s)" % [at, _focused(tree)])
		for step: int in panel.section_buttons.size():
			await _press(tree, JOY_BUTTON_DPAD_UP)
		_check(panel.section_buttons[0].has_focus() and page.is_ancestor_of(_owner(tree)), "%s: ↑ along the rail stops at its top (at %s)" % [at, _focused(tree)])
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		_check(row.has_focus(), "%s: → from the rail: the row read (at %s)" % [at, _focused(tree)])
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
		var chip: Control = _owner(tree)
		_check(chip != null and panel.action_rows.is_ancestor_of(chip), "%s: → from the row: its first action (at %s)" % [at, _focused(tree)])
		# B steps back one level, then closes.
		await _press(tree, JOY_BUTTON_B)
		_check(menu.is_presented() and panel.focus_target().has_focus(), "%s: B on an action: back to the row read, the menu stays (at %s)" % [at, _focused(tree)])
		await _press(tree, JOY_BUTTON_B)
		_check(not menu.is_presented(), "%s: B on the row closes the menu" % at)
		await _frames(tree, 2)
	shell.queue_free()
	await _frames(tree, 3)


## The page alone, at the size the menu gives it, in a zone standing in for the menu's pages.
func _test_page(tree: SceneTree, page_size: Vector2, with_body: bool) -> void:
	var at: String = "%dx%d page" % [page_size.x, page_size.y]
	var frame := Control.new()
	frame.size = page_size
	tree.root.add_child(frame)
	FocusZone.mark(frame)
	var panel: PlayerInventoryPanel = PanelScene.instantiate()
	frame.add_child(panel)
	panel.size = page_size
	# As the menu tells it on its short canvas (DECISIONS「小屏菜单排法」).
	panel.set_compact(not with_body)
	_hat_worn = true
	panel.show_inventory(_rows())
	await _frames(tree, 4)
	_check(panel.cloth.figure.visible == with_body, "%s: the body beside the tag: %s" % [at, panel.cloth.figure.visible])
	await _test_amount(tree, panel, at)
	await _test_purse(tree, panel, at)
	await _test_swing(tree, panel, at)
	await _test_rail(tree, panel, at)
	await _test_purse_rail(tree, panel, at)
	await _test_body(tree, panel, at, with_body)
	await _test_toggle(tree, panel, at)
	frame.queue_free()
	await _frames(tree, 2)


## DECISIONS「小屏各页」: with no body beside it (the menu's short canvas) the list is as wide as
## its longest name asks, as far as the tag keeps the room to show a thing beside its name; a
## name longer than that goes onto a second line. With the body, the list is as it was.
func _test_long_names(tree: SceneTree) -> void:
	var names: Array[String] = ["Letter of Introduction", "Liu Chunfeng's Letter of Introduction to the Pavilion of Water and Mist"]
	for bare: bool in [true, false]:
		var page_size := Vector2(884, 412) if bare else Vector2(1400, 620)
		var at: String = "long names, %s" % ("no body" if bare else "with the body")
		var frame := Control.new()
		frame.size = page_size
		tree.root.add_child(frame)
		var panel: PlayerInventoryPanel = PanelScene.instantiate()
		frame.add_child(panel)
		panel.size = page_size
		panel.set_compact(bare)
		var rows: Array[PlayerInventoryRowProjection] = [PlayerInventoryRowProjection.new(&"t:cake", CAKE, "大饼", "一个大饼。", 1, &"food")]
		for index: int in names.size():
			rows.append(PlayerInventoryRowProjection.new(StringName("t:letter%d" % index), CAKE, names[index], "一封信。", 1, &"food"))
		panel.show_inventory(rows)
		await _frames(tree, 6)
		var cloth: BagCloth = panel.cloth
		var share: float = clampf(floorf(cloth.size.x * BagCloth.LIST_SHARE), BagCloth.LIST_LEAST, BagCloth.LIST_MOST)
		var short_row: Button = panel.row_buttons[&"t:cake"]
		var whole: Button = panel.row_buttons[&"t:letter0"]
		var long: Button = panel.row_buttons[&"t:letter1"]
		_check(cloth.figure.visible != bare, "%s: the body is %s" % [at, "away" if bare else "there"])
		if bare:
			_check(cloth.list_scroll.size.x > share + 20.0 and cloth.tag.size.x >= BagCloth.TAG_BESIDE - 0.5, "%s: the list takes room from the tag, which keeps its least (list %d over %d, tag %d)" % [at, int(cloth.list_scroll.size.x), int(share), int(cloth.tag.size.x)])
			_check(BagCloth._asked(whole) <= whole.size.x + 0.5 and is_equal_approx(whole.size.y, short_row.size.y), "%s: a name the wider list holds stands whole on one line (%d in %d)" % [at, int(BagCloth._asked(whole)), int(whole.size.x)])
		else:
			_check(is_equal_approx(cloth.list_scroll.size.x, share), "%s: the list keeps its share (%d, %d)" % [at, int(cloth.list_scroll.size.x), int(share)])
		_check(long.size.y > short_row.size.y + 4.0, "%s: a name longer than the list goes onto a second line (row %d high, %d a plain one)" % [at, int(long.size.y), int(short_row.size.y)])
		_check(cloth.purse.get_rect().end.x <= cloth.list_scroll.get_rect().end.x + 0.5 and cloth.tag.get_rect().position.x >= cloth.list_scroll.get_rect().end.x, "%s: the 钱袋 under the list, the tag past it" % at)
		frame.queue_free()
		await _frames(tree, 2)


## 飞刀 ×10: how many on its own line above the chips; ←/→ step it, ↑/↓ leave it, B back.
func _test_amount(tree: SceneTree, panel: PlayerInventoryPanel, at: String) -> void:
	var row: Button = await _read(tree, panel, &"t:knives")
	var amount := panel.action_rows.find_child("Amount", true, false) as SpinBox
	var chips: Array[Button] = _chips(panel)
	var equip: Button = null if chips.size() != 2 else chips[0]
	var drop: Button = null if chips.size() != 2 else chips[1]
	if amount == null or equip == null or drop == null:
		_check(false, "%s: 飞刀 has an amount box, 装备 and 丢下" % at)
		return
	var box: LineEdit = amount.get_line_edit()
	_check(amount.get_global_rect().end.y <= equip.get_global_rect().position.y and amount.get_global_rect().end.y <= drop.get_global_rect().position.y, "%s: the amount on a line of its own above the chips: %s over %s" % [at, amount.get_global_rect(), equip.get_global_rect()])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(equip.has_focus(), "%s: → from the row: its first chip, not the amount (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(box.has_focus(), "%s: ↑ from the chips: the amount (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(box.has_focus() and is_equal_approx(amount.value, 9.0), "%s: ← steps the amount down, the keys stay (%s at %s)" % [at, amount.value, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(box.has_focus() and is_equal_approx(amount.value, 10.0), "%s: → steps it up (%s)" % [at, amount.value])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(box.has_focus() and panel.selected_item() == &"t:knives", "%s: ↑ from the amount: the top line, it stays (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(equip.has_focus(), "%s: ↓ from the amount: the chips under it (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(box.has_focus(), "%s: ↑ from 丢下 too (at %s)" % [at, _focused(tree)])
	# Typing a number: Esc only ends the typing, the keys stay on the box; the next B steps back.
	box.edit()
	_unhandled.clear()
	await _key(tree, KEY_ESCAPE)
	_check(box.has_focus() and not box.is_editing() and not _unhandled.has(&"ui_cancel"), "%s: Esc while typing the amount: the typing ends, the keys stay (at %s, typing %s)" % [at, _focused(tree), box.is_editing()])
	await _press(tree, JOY_BUTTON_B)
	_check(row.has_focus() and not _unhandled.has(&"ui_cancel"), "%s: B on the amount: back to the row read, the menu not told (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_B)
	_check(_unhandled.has(&"ui_cancel"), "%s: B on the row goes on (the menu closes)" % at)


## The 钱袋: its left the section shown; right into the first coin's 丢下; each coin's amount
## above its 丢下, the coins one under another.
func _test_purse(tree: SceneTree, panel: PlayerInventoryPanel, at: String) -> void:
	FocusNav.give(panel.purse_button)
	await _frames(tree, 3)
	_check(panel.selected_item() == PlayerInventoryPanel.PURSE, "%s: the 钱袋 read" % at)
	var boxes: Array[Node] = panel.action_rows.find_children("Amount", "SpinBox", true, false)
	var drops: Array[Node] = panel.action_rows.find_children("Drop", "Button", true, false)
	if boxes.size() != 2 or drops.size() != 2:
		_check(false, "%s: two coins, an amount and a 丢下 each: %d, %d" % [at, boxes.size(), drops.size()])
		return
	var walk: Array[Control] = [(boxes[0] as SpinBox).get_line_edit(), drops[0] as Control, (boxes[1] as SpinBox).get_line_edit(), drops[1] as Control]
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(drops[0].has_focus(), "%s: → from the 钱袋: the first coin's 丢下 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(walk[0].has_focus(), "%s: ↑: its amount (at %s)" % [at, _focused(tree)])
	for index: int in range(1, walk.size()):
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		_check(walk[index].has_focus(), "%s: ↓ down the coins, step %d (at %s)" % [at, index, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(walk[-1].has_focus(), "%s: the last coin's 丢下 stays (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(panel.purse_button.has_focus(), "%s: ← from 丢下: the 钱袋 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(panel.section_buttons[panel.current_section()].has_focus(), "%s: ← from the 钱袋: the section shown (at %s)" % [at, _focused(tree)])


## The lines are found from where the flow laid the chips, not where the swinging tag shows
## them: links made mid-swing hold once it hangs still (they once let ↑ escape to the list).
func _test_swing(tree: SceneTree, panel: PlayerInventoryPanel, at: String) -> void:
	var row: Button = await _read(tree, panel, &"t:sword")
	var flow := panel.action_rows.find_child("Actions", true, false) as HFlowContainer
	var chips: Array[Button] = _chips(panel)
	var equip: Button = null if chips.size() != 2 else chips[0]
	var drop: Button = null if chips.size() != 2 else chips[1]
	if flow == null or equip == null or drop == null:
		_check(false, "%s: 长剑's 装备 and 丢下" % at)
		return
	var tag: BagTag = panel.inspect_well
	tag.rotation = 0.06
	flow.queue_sort()
	await _frames(tree, 2)
	tag.rotation = 0.0
	await _frames(tree, 1)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(equip.has_focus(), "%s: → from 长剑: 装备 (at %s)" % [at, _focused(tree)])
	for chip: Button in [equip, drop]:
		var said: String = chip.text
		if chip == drop:
			await _press(tree, JOY_BUTTON_DPAD_RIGHT)
			_check(is_instance_valid(drop) and drop.has_focus(), "%s: → along the line: 丢下 (at %s)" % [at, _focused(tree)])
		for button: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			await _press(tree, button)
			# Gone to the list, another thing is read and the tag's chips are new ones.
			_check(is_instance_valid(chip) and chip.has_focus() and panel.selected_item() == &"t:sword", "%s: %s on %s: one line, it stays (at %s, reading %s)" % [at, "↑" if button == JOY_BUTTON_DPAD_UP else "↓", said, _focused(tree), panel.selected_item()])
			if not is_instance_valid(chip):
				return
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(row.has_focus(), "%s: ← ← back along the line to the row read (at %s)" % [at, _focused(tree)])


## The rail's right is the row read, wherever the list stands; a section listing nothing
## leads to the 钱袋 and the 钱袋's left back to it. Sections switch with A.
func _test_rail(tree: SceneTree, panel: PlayerInventoryPanel, at: String) -> void:
	var supplies: Button = panel.section_buttons[InventorySections.Section.SUPPLIES]
	FocusNav.give(supplies)
	await _press(tree, JOY_BUTTON_A)
	_check(panel.current_section() == InventorySections.Section.SUPPLIES and supplies.has_focus(), "%s: A on 补给 lists it, the keys stay (at %s)" % [at, _focused(tree)])
	var first: Button = panel.focus_target() as Button
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(first != null and first.has_focus(), "%s: → from 补给: the row read, the first (at %s)" % [at, _focused(tree)])
	for step: int in 20:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
	var far: Control = _owner(tree)
	_check(far != null and far.get_parent() == panel.row_container and far != first and panel.focus_target() == far, "%s: twenty rows down, read (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(supplies.has_focus(), "%s: ← to the section (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(far != null and far.has_focus(), "%s: → from another patch: still the row read, far down the list (at %s)" % [at, _focused(tree)])
	var books: Button = panel.section_buttons[InventorySections.Section.BOOKS]
	FocusNav.give(books)
	await _press(tree, JOY_BUTTON_A)
	_check(panel.current_section() == InventorySections.Section.BOOKS and panel.listed_rows().is_empty(), "%s: 书籍 lists nothing" % at)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(panel.purse_button.has_focus(), "%s: → from a section listing nothing: the 钱袋 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(books.has_focus(), "%s: ← from the 钱袋: back to 书籍 (at %s)" % [at, _focused(tree)])
	FocusNav.give(panel.section_buttons[-1])
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(panel.purse_button.has_focus(), "%s: ↓ from the rail's last patch: the 钱袋 under it (at %s)" % [at, _focused(tree)])
	FocusNav.give(panel.section_buttons[InventorySections.Section.ALL])
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)


## The 钱袋 stays read across sections, yet it does not shut the pad out of the list: the rail's
## right into a section that lists rows is its first row, the 钱袋's up the last row listed.
func _test_purse_rail(tree: SceneTree, panel: PlayerInventoryPanel, at: String) -> void:
	FocusNav.give(panel.purse_button)
	await _frames(tree, 3)
	var supplies: Button = panel.section_buttons[InventorySections.Section.SUPPLIES]
	FocusNav.give(supplies)
	await _press(tree, JOY_BUTTON_A)
	var rows: Array[PlayerInventoryRowProjection] = panel.listed_rows()
	_check(panel.current_section() == InventorySections.Section.SUPPLIES and panel.selected_item() == PlayerInventoryPanel.PURSE and not rows.is_empty(), "%s: A on 补给 with the 钱袋 read: 补给 listed, the 钱袋 still read" % at)
	if rows.is_empty():
		return
	var first: Button = panel.row_buttons.get(rows[0].item_instance_id)
	var last: Button = panel.row_buttons.get(rows[-1].item_instance_id)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(first != null and first.has_focus() and panel.selected_item() == rows[0].item_instance_id, "%s: → from 补给, the 钱袋 read: the first row listed (at %s)" % [at, _focused(tree)])
	FocusNav.give(panel.purse_button)
	await _frames(tree, 3)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(last != null and last.has_focus(), "%s: ↑ from the 钱袋: the last row listed (at %s)" % [at, _focused(tree)])
	FocusNav.give(panel.section_buttons[InventorySections.Section.ALL])
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)


## Right from the last action: the place of the thing read when it is on, else the body's
## top; left from the body: the first action; B on the body: the row read. No body: the last
## action keeps the keys.
func _test_body(tree: SceneTree, panel: PlayerInventoryPanel, at: String, with_body: bool) -> void:
	var figure: BagFigure = panel.cloth.figure
	var row: Button = await _read(tree, panel, &"t:hat")
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var drop := panel.action_rows.find_child("Drop", true, false) as Button
	_check(drop != null and drop.has_focus(), "%s: → → from 玉带冠: 丢下 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	if not with_body:
		_check(drop != null and drop.has_focus(), "%s: no body: → from the last action stays (at %s)" % [at, _focused(tree)])
		return
	var head: BagFigure.Place = figure.places[&"head"]
	_check(head.has_focus() and panel.selected_item() == &"t:hat", "%s: → from the last action: the place of the thing read (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(figure.places[&"neck"].has_focus(), "%s: ↓ on the body (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	var first: Button = _chips(panel)[0]
	_check(first.has_focus(), "%s: ← from the body's left column: the first action (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(head.has_focus(), "%s: and back in at the thing's place (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_B)
	_check(row.has_focus(), "%s: B on the body: the row read (at %s)" % [at, _focused(tree)])
	await _read(tree, panel, &"t:sword")
	for step: int in 3:
		await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(head.has_focus(), "%s: a thing not on: into the body at its top (at %s)" % [at, _focused(tree)])
	# Narrowed until the body goes: the last action's right follows.
	var wide: Vector2 = panel.size
	panel.size = Vector2(BagCloth.LIST_LEAST + BagCloth.TAG_LEAST + 260.0, wide.y)
	await _read(tree, panel, &"t:sword")
	await _frames(tree, 3)
	_check(not figure.visible, "%s: narrowed, no body" % at)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var last := panel.action_rows.find_child("Drop", true, false) as Button
	_check(last != null and last.has_focus(), "%s narrowed: → from the last action stays (at %s)" % [at, _focused(tree)])
	panel.size = wide
	await _frames(tree, 3)


## 脱掉 → 穿戴 and back: the keys stay on the chip (owner, 手柄焦点区 choice 8).
func _test_toggle(tree: SceneTree, panel: PlayerInventoryPanel, at: String) -> void:
	var flip: Callable = func(_id: StringName) -> void:
		_hat_worn = not _hat_worn
		panel.show_inventory(_rows())
	panel.remove_requested.connect(flip)
	panel.wear_requested.connect(flip)
	await _read(tree, panel, &"t:hat")
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	var equip := panel.action_rows.find_child("Equip", true, false) as Button
	_check(equip != null and equip.has_focus() and equip.text == "脱掉", "%s: → from 玉带冠: 脱掉 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	var after: Control = _owner(tree)
	_check(not _hat_worn and after is Button and after.name == &"Equip" and (after as Button).text == "穿戴", "%s: A on 脱掉: off, the keys on the same chip, now 穿戴 (at %s)" % [at, _focused(tree)])
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 2)
	after = _owner(tree)
	_check(_hat_worn and after is Button and (after as Button).text == "脱掉", "%s: A again: on, the keys still there (at %s)" % [at, _focused(tree)])
	panel.remove_requested.disconnect(flip)
	panel.wear_requested.disconnect(flip)


## The row of `id` focused (so read) and the tag laid out; returns the row.
func _read(tree: SceneTree, panel: PlayerInventoryPanel, id: StringName) -> Button:
	if not panel.row_buttons.has(id):
		panel.show_section(InventorySections.Section.ALL)
	var row: Button = panel.row_buttons.get(id)
	FocusNav.give(row)
	await _frames(tree, 3)
	_check(row != null and row.has_focus() and panel.selected_item() == id, "row %s read" % id)
	return row


## The chips on the tag, in order.
func _chips(panel: PlayerInventoryPanel) -> Array[Button]:
	var chips: Array[Button] = []
	for node: Node in panel.action_rows.find_children("*", "Button", true, false):
		chips.append(node as Button)
	return chips


## A sword, a 军刀 in hand, a hat worn (or not), ten throwing knives, silver and coins, and
## thirty cakes (the list scrolls).
func _rows() -> Array[PlayerInventoryRowProjection]:
	var slot := PlayerInventoryRowProjection.EquipmentSlot
	var rows: Array[PlayerInventoryRowProjection] = [
		PlayerInventoryRowProjection.new(&"t:sword", SWORD, "长剑", "一把长剑。", 1, &"weapon", slot.NONE, &"sword", 25, 0, true),
		PlayerInventoryRowProjection.new(&"t:blade", SWORD, "军刀", "一把军刀。", 1, &"weapon", slot.PRIMARY, &"blade", 14, 0, false, true),
		PlayerInventoryRowProjection.new(&"t:hat", HAT, "玉带冠", "一顶帽冠。", 1, &"armor", slot.WORN if _hat_worn else slot.NONE, &"", 0, 0, false, false, &"head", ArmorNumericModifiers.new(2), not _hat_worn, _hat_worn),
		PlayerInventoryRowProjection.new(&"t:knives", KNIFE, "飞刀", "一把飞刀。", 10, &"weapon", slot.NONE, &"throwing", 6, 0, true),
		PlayerInventoryRowProjection.new(&"t:silver", SILVER, "银子", "白花花的银子。", 30, &"money"),
		PlayerInventoryRowProjection.new(&"t:coin", COIN, "铜钱", "一些铜钱。", 50, &"money"),
	]
	for index: int in 30:
		rows.append(PlayerInventoryRowProjection.new(StringName("t:cake%d" % index), CAKE, "大饼", "一个大饼。", 1, &"food"))
	return rows


func _scale(tree: SceneTree, scale: float) -> void:
	tree.root.size = WINDOW
	tree.root.content_scale_factor = scale
	await _frames(tree, 3)


func _owner(tree: SceneTree) -> Control:
	return tree.root.gui_get_focus_owner()


func _focused(tree: SceneTree) -> String:
	var owner: Control = tree.root.gui_get_focus_owner()
	if owner == null:
		return "none"
	var text: String = (owner as Button).text if owner is Button else (owner as LineEdit).text if owner is LineEdit else ""
	return "%s「%s」" % [owner.name, text]


func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(tree, 1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _key(tree: SceneTree, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(tree, 1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 2)


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
