extends RefCounted

## The menu's 武学 page walked with real D-pad presses (DECISIONS「手柄焦点区」), at 1280×720 and
## 960×540 logical: the 谱 keeps its size after the tab is shown and scrolls to what the focus
## reaches (the 轻功 column, 内力上限); it goes by column and row; the card's buttons go one under
## another down to the last, with ← and ↑ back to the entry and B stepping back to it, not out,
## and the card's top shows again back on its first button, its entry or another entry; → past
## the picture and A reach the card (歇 when it is all there is); 修炼's rows in reading order;
## 经脉 and 梅枝 never send the focus back and forth while a fold opens, a skill's 绝招 and 运功
## open right under it, folded beads are no stops, and a click on one keeps its card and takes
## the focus. TEST-ONLY state, marked where set.

const RIGHT := JOY_BUTTON_DPAD_RIGHT
const LEFT := JOY_BUTTON_DPAD_LEFT
const UP := JOY_BUTTON_DPAD_UP
const DOWN := JOY_BUTTON_DPAD_DOWN
## The project's window; 960×540 logical at 界面缩放 4/3.
const WINDOW := Vector2i(1280, 720)
const SMALL_SCALE: float = 4.0 / 3.0

var _count: int = 0
var _failures: Array[String] = []
var _unhandled: Array[StringName] = []
var _state: CharacterState


class Spy extends Node:
	var seen: Array[StringName]
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			seen.append(&"ui_cancel")


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var tips: bool = NewcomerTips.shown
	NewcomerTips.shown = false
	var look: int = MartialChartPreference.style
	var window: Vector2i = tree.root.size
	var factor: float = tree.root.content_scale_factor
	tree.root.size = WINDOW
	InputDevices.shared().set_kind(InputDevices.Kind.GAMEPAD, InputDevices.PadStyle.XBOX)
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	var spy := Spy.new()
	spy.seen = _unhandled
	tree.root.add_child(spy)
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("凌雪", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await _frames(tree, 4)
	_state = session.player_runtime().state
	_learned(_state)
	var ui: SharedGameplayUI = session.shared_ui()
	for small: bool in [false, true]:
		tree.root.content_scale_factor = SMALL_SCALE if small else 1.0
		await _frames(tree, 3)
		var size: String = "960×540" if small else "1280×720"
		await _test_scroll(tree, ui, size)
		await _test_card(tree, ui, size)
		await _test_cultivation(tree, ui, size)
		await _test_meridian(tree, ui, size)
		await _test_plum(tree, ui, size)
		if small:
			await _test_wrapped_heading(tree, ui)
	MartialChartPreference.style = look
	ui.dismiss_current_panel()
	tree.root.size = window
	tree.root.content_scale_factor = factor
	session.queue_free()
	spy.queue_free()
	pad.queue_free()
	await _frames(tree, 2)
	NewcomerTips.shown = tips
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


## TEST-ONLY: 封山派's swordsman with five uses (剑法 and 招架 封山剑法, 内功 封山心法, 轻功
## 乱步, 读书识字) and some internal power: five columns, 绝招 and 运功, 内力上限 and its 修炼.
func _learned(state: CharacterState) -> void:
	for skill: StringName in [&"sword", &"fonxansword", &"force", &"fonxanforce", &"parry", &"dodge", &"chaos-steps", &"literate"]:
		state.skills.set_raw_level(skill, 30)
	state.skills.map_skill(&"sword", &"fonxansword")
	state.skills.map_skill(&"parry", &"fonxansword")
	state.skills.map_skill(&"force", &"fonxanforce")
	state.skills.map_skill(&"dodge", &"chaos-steps")
	state.recovery.inner_force.maximum = 200
	state.recovery.inner_force.current = 200


## The page on `style`, the menu opened on it.
func _open(tree: SceneTree, ui: SharedGameplayUI, style: int) -> MartialArtsPage:
	MartialChartPreference.style = style
	ui.open_martial_arts()
	await _frames(tree, 6)
	return ui.martial_arts_page()


func _close(tree: SceneTree, ui: SharedGameplayUI) -> void:
	ui.dismiss_current_panel()
	await _frames(tree, 2)


## At 720p (960 × 540 logical) the Russian title wraps beside the three chart choices.
func _test_wrapped_heading(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var language := LocalizationService.new()
	language.apply("ru")
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var title: Label = page._looks_title
	var rule := page._tree_rows.get_node("Divider") as Control
	var line: Rect2 = rule.get_global_rect()
	_check(title.is_visible_in_tree() and line.position.y >= title.get_global_rect().end.y and line.end.y <= page.chart_scroll.get_global_rect().position.y, "1280×720: the divider clears all %d lines of the Russian title and stays above the chart" % title.get_line_count())
	await _close(tree, ui)
	language.release()


## 谱: the picture keeps its size once the tab is shown (the menu's layout set it to nothing and
## the 轻功 column and 内力上限 were cut off for good); ←/→ go to the same row of the next
## column, ↑/↓ stay in a column, the top goes to the look and the scroll follows the focus; past
## the last column → stays on a card with nothing to press, and reaches 歇 once it is offered.
func _test_scroll(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var view: MartialChartView = page.chart_view
	var columns: int = page.chart.columns.size()
	_check(columns == 5, "%s: five columns on the 谱 (%d)" % [size, columns])
	_check(view.get_combined_minimum_size().x >= columns * MartialChartView.COLUMN_WIDTH, "%s: the 谱 keeps its size after the tab is shown (%s)" % [size, view.get_combined_minimum_size()])
	ui.menu.show_tab(GameMenu.Tab.INVENTORY)
	ui.menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	await _frames(tree, 3)
	_check(view.get_combined_minimum_size().x >= columns * MartialChartView.COLUMN_WIDTH, "%s: and after another tab and back (%s)" % [size, view.get_combined_minimum_size()])
	# Across: row by row, a shorter column's last; the scroll brings each into view.
	var walk: Array[Array] = [
		["skill:fonxansword", RIGHT, "skill:fonxanforce"],
		["skill:fonxanforce", RIGHT, "skill:parry"],
		["skill:parry", RIGHT, "skill:dodge"],
		["skill:dodge", DOWN, "skill:chaos-steps"],
		["skill:chaos-steps", RIGHT, "skill:literate"],
		["skill:literate", LEFT, "skill:dodge"],
		["skill:fonxanforce", LEFT, "skill:fonxansword"],
		["skill:sword", LEFT, "skill:sword"],
		["skill:parry", DOWN, "skill:parry"],
		["skill:parry", UP, ""],
	]
	for step: Array in walk:
		await _press_from(tree, view.node(step[0]), step[1])
		var wanted: Control = view.node(step[2]) if not String(step[2]).is_empty() else page.look_buttons[MartialChartPreference.Value.SCROLL]
		_check(_owner(tree) == wanted, "%s: 谱 %s %s → %s (on %s)" % [size, step[0], _arrow(step[1]), _name(wanted), _name(_owner(tree))])
		if wanted is MartialChartNode:
			_check(_shown(_owner(tree), page.chart_scroll), "%s: 谱 %s is in view after %s" % [size, _name(_owner(tree)), _arrow(step[1])])
	# The look's ↓ is the chosen entry (skill:parry was chosen last).
	await _press(tree, DOWN)
	_check(_owner(tree) == view.node("skill:parry"), "%s: ↓ from the look is the chosen entry (on %s)" % [size, _name(_owner(tree))])
	# Down the 内功 column to 内力上限 at its foot, in view; the foot stays.
	view.node("skill:force").grab_focus()
	for press: int in 6:
		await _press(tree, DOWN)
	_check(_owner(tree) == view.node("cap:max_force") and _shown(_owner(tree), page.chart_scroll), "%s: ↓ ×6 down the 内功 column reaches 内力上限, in view (on %s)" % [size, _name(_owner(tree))])
	await _press(tree, DOWN)
	_check(_owner(tree) == view.node("cap:max_force"), "%s: ↓ at a column's foot stays (on %s)" % [size, _name(_owner(tree))])
	# Past the last column: 读书识字's card has nothing to press (歇 not offered, all full), → stays.
	await _press_from(tree, view.node("skill:literate"), RIGHT)
	_check(page._card_entry() == null, "%s: 读书识字's card has nothing to press (%s)" % [size, _name(page._card_entry())])
	_check(_owner(tree) == view.node("skill:literate"), "%s: → past the last column stays when the card has nothing (on %s)" % [size, _name(_owner(tree))])
	# TEST-ONLY: 精 below full, so 歇 is offered: the card's only button, → and A reach it.
	var essence: int = _state.essence.current
	_state.essence.current = essence - 10
	page.refresh()
	await _frames(tree, 2)
	_check(page.rest_button.is_visible_in_tree() and not page.rest_button.disabled, "%s: 歇 is offered with 精 below full" % size)
	await _press_from(tree, view.node("skill:literate"), RIGHT)
	_check(_owner(tree) == page.rest_button, "%s: → past the last column is 歇 on a card with nothing else (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, view.node("skill:literate"), JOY_BUTTON_A)
	_check(_owner(tree) == page.rest_button, "%s: A on 读书识字 is 歇 (on %s)" % [size, _name(_owner(tree))])
	_state.essence.current = essence
	page.refresh()
	await _close(tree, ui)


## A on 封山剑法: its first button; ↓ walks every button to 停用招架 (the scroll follows), ↑ and
## ← from the first go back to the entry, B steps back to it and is used up there; back on the
## first button, on the entry and on another entry the card shows its title again.
func _test_card(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var entry: MartialChartNode = page.chart_view.node("skill:fonxansword")
	var scroll: ScrollContainer = page.card.get_node("CardScroll")
	await _press_from(tree, entry, JOY_BUTTON_A)
	_check(_owner(tree) == page.buttons["practice:sword"], "%s: A on 封山剑法 is 练习·剑法 (on %s)" % [size, _name(_owner(tree))])
	if size == "1280×720":
		var sword: Rect2 = page.buttons["practice:sword"].get_global_rect()
		var parry: Rect2 = page.buttons["practice:parry"].get_global_rect()
		_check(is_equal_approx(sword.position.y, parry.position.y) and sword.end.x <= parry.position.x, "the two mapped uses have separate columns at 720p")
		_check(is_equal_approx(page.buttons["disable:sword"].global_position.x, sword.position.x), "停用 stays under its own use")
	for action: String in ["practice_run:sword", "disable:sword", "practice:parry", "practice_run:parry", "disable:parry"]:
		await _press(tree, DOWN)
		_check(_owner(tree) == page.buttons[action] and _shown(_owner(tree), scroll), "%s: the card's ↓ reaches %s, in view (on %s)" % [size, action, _name(_owner(tree))])
	# The card's top (its title) shows again back on its first button, on its entry and on
	# another entry's card (at 960×540 the walk down scrolled it past the title).
	if size == "960×540":
		_check(scroll.scroll_vertical > 0 and not _shown(page.card_title, scroll), "%s: ↓ to 停用招架 scrolled the card past its title (%d)" % [size, scroll.scroll_vertical])
	for press: int in 5:
		await _press(tree, UP)
	_check(_owner(tree) == page.buttons["practice:sword"] and _shown(page.card_title, scroll), "%s: ↑ back to the card's first button shows its title (on %s, scroll %d)" % [size, _name(_owner(tree)), scroll.scroll_vertical])
	for press: int in 5:
		await _press(tree, DOWN)
	await _press(tree, JOY_BUTTON_B)
	_check(_owner(tree) == entry and _shown(page.card_title, scroll), "%s: B back to the entry shows the card's title (on %s, scroll %d)" % [size, _name(_owner(tree)), scroll.scroll_vertical])
	await _press(tree, JOY_BUTTON_A)
	for press: int in 5:
		await _press(tree, DOWN)
	page.chart_view.node("skill:sword").grab_focus()
	await _frames(tree, 3)
	_check(page.chosen == "skill:sword" and _shown(page.card_title, scroll), "%s: another entry's card shows its title (%s, scroll %d)" % [size, page.chosen, scroll.scroll_vertical])
	entry.grab_focus()
	await _frames(tree, 3)
	await _press_from(tree, page.buttons["practice:sword"], UP)
	_check(_owner(tree) == entry and page.chosen == "skill:fonxansword", "%s: ↑ from the card's top is its entry (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, page.buttons["practice:sword"], LEFT)
	_check(_owner(tree) == entry and page.chosen == "skill:fonxansword", "%s: ← from the card is its entry, the card kept (on %s, %s)" % [size, _name(_owner(tree)), page.chosen])
	_unhandled.clear()
	await _press_from(tree, page.buttons["disable:sword"], JOY_BUTTON_B)
	_check(_owner(tree) == entry and ui.menu.is_presented(), "%s: B in the card steps back to its entry (on %s)" % [size, _name(_owner(tree))])
	_check(not _unhandled.has(&"ui_cancel"), "%s: B in the card is used up (the menu stays)" % size)
	await _press(tree, JOY_BUTTON_B)
	_check(_unhandled.has(&"ui_cancel") or not ui.menu.is_presented(), "%s: B on the tree goes on (the shell closes the menu)" % size)
	_unhandled.clear()
	await _close(tree, ui)


## 内力上限's card: A is 打坐; ↑ the amount, 定力, 内力, then the entry; ↓ 连续打坐, 不限, 加力's
## amount and 加力, in view.
func _test_cultivation(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var cap: MartialChartNode = page.chart_view.node("cap:max_force")
	var scroll: ScrollContainer = page.card.get_node("CardScroll")
	await _press_from(tree, cap, JOY_BUTTON_A)
	_check(_owner(tree) == page.exercise_button, "%s: A on 内力上限 is 打坐 (on %s)" % [size, _name(_owner(tree))])
	var above: Array[Control] = [page.exercise_amount.get_line_edit(), page.bellicosity_text, page.force_text]
	if page.guide_button.visible:
		above.append(page.guide_button)
	above.append(cap)
	for wanted: Control in above:
		await _press(tree, UP)
		_check(_owner(tree) == wanted, "%s: 修炼 ↑ → %s (on %s)" % [size, _name(wanted), _name(_owner(tree))])
	page.exercise_button.grab_focus()
	for wanted: Control in [page.exercise_run_button, page.exercise_target, page.enforce_amount.get_line_edit(), page.enforce_button]:
		await _press(tree, DOWN)
		_check(_owner(tree) == wanted and _shown(wanted, scroll), "%s: 修炼 ↓ → %s, in view (on %s)" % [size, _name(wanted), _name(_owner(tree))])
	await _close(tree, ui)


## 经脉: folded beads take no focus; → and ← walks never come back to an entry they left (a fold
## opening moved the picture under the press), even pressed while it slides; ↓ onto a skill opens
## it and the next ↓ is its first 绝招; a click on a folded bead keeps its card; → past the
## picture is the card's first button.
func _test_meridian(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.MERIDIAN)
	var view: MartialChartView = page.chart_view
	page.chart_view.node("skill:sword").grab_focus()
	await _frames(tree, 30)
	var folded: Array[String] = []
	var bounds := Rect2(Vector2.ZERO, view.canvas()).grow(1)
	for key: String in view.nodes:
		_check(bounds.encloses(view.nodes[key].get_rect()), "%s: 经脉 %s fits the scrollable picture" % [size, key])
		if view.nodes[key].folded and view.nodes[key].focus_mode != Control.FOCUS_NONE:
			folded.append(key)
	_check(folded.is_empty(), "%s: 经脉's folded beads take no focus %s" % [size, folded])
	for start: String in ["skill:sword", "skill:fonxansword", "skill:chaos-steps", "skill:literate", "skill:force"]:
		for direction: JoyButton in [RIGHT, LEFT, DOWN, UP]:
			var trail: Array[Control] = await _walk(tree, view.node(start), direction, 1)
			_check(_no_return(trail), "%s: 经脉 %s from %s never comes back: %s" % [size, _arrow(direction), start, _names(trail)])
	await _press_from(tree, view.node("skill:sword"), DOWN)
	await _press(tree, DOWN)
	_check(_owner(tree) == view.node("perform:fonxansword:counterattack"), "%s: 经脉 ↓ onto 封山剑法 opens it, ↓ at once is its first 绝招 (on %s)" % [size, _name(_owner(tree))])
	await _frames(tree, 30)
	_check(_shown(_owner(tree), page.chart_scroll), "%s: 经脉 the 绝招 is in view" % size)
	# 基本内功's 运功 open right under it: ↓ reaches them before 封山心法.
	await _press_from(tree, view.node("skill:force"), DOWN)
	_check(_owner(tree) == view.node("exert:force:recover"), "%s: 经脉 ↓ from 基本内功 is its 恢复气 (on %s)" % [size, _name(_owner(tree))])
	# A click on a folded bead (it takes no focus) while the 运功 its choice folds away has it:
	# the card and the focus are the bead's, not the first entry's.
	var bead: MartialChartNode = view.node("perform:fonxansword:counterattack")
	_check(bead.folded, "%s: 经脉 封山剑法's 反击 is a folded bead while 基本内功 is open" % size)
	bead.pressed.emit()
	await _frames(tree, 6)
	_check(page._card_entry() == null, "%s: 经脉 反击's card has nothing to press (%s)" % [size, _name(page._card_entry())])
	_check(page.chosen == "perform:fonxansword:counterattack" and _owner(tree) == bead, "%s: 经脉 a click on the folded 反击 keeps its card, the focus on it (%s, on %s)" % [size, page.chosen, _name(_owner(tree))])
	# Past the picture's right: the card's first button.
	for start: String in ["skill:chaos-steps", "skill:sword"]:
		await _press_from(tree, view.node(start), RIGHT)
		await _frames(tree, 30)
		var into: Control = page._card_entry()
		_check(into != null and page.card.is_ancestor_of(into) and _owner(tree) == into, "%s: 经脉 → from %s is its card's first button %s (on %s)" % [size, start, _name(into), _name(_owner(tree))])
	await _close(tree, ui)


## 梅枝: the same, along the limb and the branches; a skill's buds hang right after it.
func _test_plum(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.PLUM)
	var view: MartialChartView = page.chart_view
	for start: String in ["skill:sword", "skill:force", "skill:fonxanforce", "skill:dodge"]:
		for direction: JoyButton in [RIGHT, LEFT, DOWN, UP]:
			var trail: Array[Control] = await _walk(tree, view.node(start), direction, 1)
			_check(_no_return(trail), "%s: 梅枝 %s from %s never comes back: %s" % [size, _arrow(direction), start, _names(trail)])
	# Along a branch (乱步 hangs under 基本轻功), not across to the next one's root.
	await _press_from(tree, view.node("skill:dodge"), DOWN)
	_check(_owner(tree) == view.node("skill:chaos-steps"), "%s: 梅枝 ↓ from 基本轻功 is 乱步 on its branch (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, view.node("skill:force"), DOWN)
	_check(_owner(tree) == view.node("exert:force:recover"), "%s: 梅枝 ↓ from 基本内功 is its 恢复气 (on %s)" % [size, _name(_owner(tree))])
	await _close(tree, ui)


## Presses `direction` from `start` until the focus stays or leaves the tree (12 at most),
## `frames` apart; where it was after each.
func _walk(tree: SceneTree, start: Control, direction: JoyButton, frames: int) -> Array[Control]:
	var trail: Array[Control] = [start]
	start.grab_focus()
	await _frames(tree, 30)
	var view: Control = start.get_parent()
	for press: int in 12:
		var event := InputEventJoypadButton.new()
		event.button_index = direction
		event.pressed = true
		Input.parse_input_event(event)
		await tree.process_frame
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		await _frames(tree, frames)
		var now: Control = _owner(tree)
		if now == trail.back():
			break
		trail.append(now)
		if now == null or not view.is_ancestor_of(now):
			break
	await _frames(tree, 30)
	return trail


## No control in `trail` comes again after another one.
func _no_return(trail: Array[Control]) -> bool:
	for index: int in trail.size():
		if trail.find(trail[index]) != index:
			return false
	return true


## Whether `control` is wholly inside `scroll`'s view.
func _shown(control: Control, scroll: ScrollContainer) -> bool:
	return control != null and scroll.get_global_rect().grow(1.0).encloses(control.get_global_rect())


func _press_from(tree: SceneTree, from: Control, button: JoyButton) -> void:
	from.grab_focus()
	await _frames(tree, 2)
	await _press(tree, button)


func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await tree.process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 3)


func _owner(tree: SceneTree) -> Control:
	return tree.root.gui_get_focus_owner()


func _arrow(button: JoyButton) -> String:
	return {RIGHT: "→", LEFT: "←", UP: "↑", DOWN: "↓", JOY_BUTTON_A: "A", JOY_BUTTON_B: "B"}.get(button, "?")


func _name(control: Control) -> String:
	if control == null:
		return "none"
	var label := control as Label
	var button := control as Button
	var text: String = label.text if label != null else (button.text if button != null else "")
	return "%s「%s」" % [control.name, text.left(12)]


func _names(trail: Array[Control]) -> String:
	return " > ".join(trail.map(func(control: Control) -> String: return _name(control)))


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
