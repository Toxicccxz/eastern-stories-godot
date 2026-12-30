extends RefCounted

## The menu's 武学 page walked with real D-pad presses (DECISIONS「手柄焦点区」), at 1280×720 and
## 960×540 logical: the 谱 keeps its size after the tab is shown and scrolls to what the focus
## reaches (the 轻功 column, 内力上限); it goes by column and row; the card's buttons go one under
## another down to the last, with ← and ↑ back to the entry and B stepping back to it, not out,
## and the card's top shows again back on its first button, its entry or another entry; → past
## the picture and A reach the card (歇 when it is all there is); 修炼's rows in reading order;
## 经脉 and 梅枝 never send the focus back and forth while a fold opens, a skill's 绝招 and 运功
## open right under it, folded beads are no stops, and a click on one keeps its card and takes
## the focus. At 960×540 the page shows one thing at a time (DECISIONS「小屏菜单排法」): the tree
## with a line about the chosen entry and 详情 under it, or that entry's sheet over it; ↓ and →
## past the tree are 详情, A opens the sheet on its first button, B, Esc and 返回 close it.
## TEST-ONLY state, marked where set.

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
	# TEST-ONLY: a 竹剑 in the hand: 封山剑法 is practised with one.
	_check(TestArts.arm(session) and _state.equipment.primary_weapon() != null, "a 竹剑 in the hand")
	var ui: SharedGameplayUI = session.shared_ui()
	for small: bool in [false, true]:
		tree.root.content_scale_factor = SMALL_SCALE if small else 1.0
		await _frames(tree, 3)
		var size: String = "960×540" if small else "1280×720"
		_check(ui.martial_arts_page().compact() == small, "%s: the page shows one thing at a time only on the short canvas" % size)
		await _test_scroll(tree, ui, size)
		await _test_card(tree, ui, size)
		await _test_cultivation(tree, ui, size)
		await _test_meridian(tree, ui, size)
		await _test_plum(tree, ui, size)
		await _test_moves(tree, ui, size)
		await _test_wrapped_heading(tree, ui, size)
		if small:
			await _test_four_columns(tree, ui)
			await _test_long_name(tree, ui)
			await _test_sheet(tree, ui)
	# Back on the tall canvas: the tree and the card side by side, the looks under the heading.
	tree.root.content_scale_factor = 1.0
	var tall: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	_check(not tall.compact() and tall._tree_well.is_visible_in_tree() and tall.card.is_visible_in_tree() and tall._card_rows.vertical and not tall.brief.visible, "back on the tall canvas the page shows the tree and the card again")
	_check(tall._looks_title.is_visible_in_tree() and tall._looks_row.get_parent() == tall._tree_rows and tall._looks_row.get_index() == 0 and tall.card_summary.get_parent() == tall._card_acts and tall.card_summary.get_index() < tall.feedback.get_index(), "and the looks, the heading and the card's rows are where they were")
	await _close(tree, ui)
	await _test_only_off(tree, ui)
	await _test_held_press(tree, ui)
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


## In Russian the heading may wrap beside the three chart choices: the divider clears it. On the
## short canvas there is no heading: the choices stand at the end of 下一步's row, over the tree.
func _test_wrapped_heading(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var language := LocalizationService.new()
	language.apply("ru")
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var title: Label = page._looks_title
	if page.compact():
		var look: Button = page.look_buttons[0]
		var steps: Rect2 = page.steps_box.get_global_rect()
		_check(not title.is_visible_in_tree() and look.is_visible_in_tree() and look.get_global_rect().position.x >= steps.end.x and look.get_global_rect().end.y <= page.chart_scroll.get_global_rect().position.y, "%s: no heading; the Russian chart choices stand after 下一步, over the tree" % size)
		_check(page.look_buttons.back().get_global_rect().end.x <= page.get_global_rect().end.x + 1.0, "%s: and fit the page's width" % size)
	else:
		var rule := page._tree_rows.get_node("Divider") as Control
		var line: Rect2 = rule.get_global_rect()
		_check(title.is_visible_in_tree() and line.position.y >= title.get_global_rect().end.y and line.end.y <= page.chart_scroll.get_global_rect().position.y, "%s: the divider clears all %d lines of the Russian title and stays above the chart" % [size, title.get_line_count()])
	await _close(tree, ui)
	language.release()


## A card beside the tree with nothing on it but 停用: A on its entry goes there, but the focus never
## comes there by itself (after a run, the art as high as it goes): the next press would take it off.
func _test_only_off(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var entry: MartialChartNode = page.chart_view.node("skill:fonxanforce")
	await _press_from(tree, entry, JOY_BUTTON_A)
	_check(not page.compact() and page._card_entry() == null and _owner(tree) == page.buttons["disable:force"], "wide: A on 封山派内功 is 停用, all its card has (on %s)" % _name(_owner(tree)))
	await _press(tree, JOY_BUTTON_B)
	_check(_owner(tree) == entry, "wide: B back to its entry (on %s)" % _name(_owner(tree)))
	page._run_finished([])
	await _frames(tree, 2)
	_check(_owner(tree) == entry, "wide: a run over leaves the focus on the entry, not on 停用 (on %s)" % _name(_owner(tree)))
	await _close(tree, ui)


## A press held on a plate while the page fills itself anew under it (ten times a second, and what it
## says moves with the numbers) is one press.
func _test_held_press(tree: SceneTree, ui: SharedGameplayUI) -> void:
	_state.skills.set_raw_level(&"fonxansword", 28) # TEST-ONLY: a level to practise for
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var before: int = _state.recovery.water
	for pair: Array in [["skill:fonxansword", page.practice], ["cap:max_force", page.fillings[TrainingRun.Kind.EXERCISE]], ["cap:max_force", page.sittings[TrainingRun.Kind.EXERCISE]]]:
		page.chart_view.node(pair[0]).grab_focus()
		await _frames(tree, 3)
		var plate: MartialPlate = pair[1]
		var pressed: Array[int] = [0]
		var count := func() -> void: pressed[0] += 1
		plate.plate.pressed.connect(count)
		_check(TestArts.lit(plate) and plate.is_visible_in_tree(), "held: %s can be pressed" % TestArts.words(plate))
		await _pointer(tree, plate.plate, true)
		for moment: int in 5:
			_state.recovery.water -= 1 # TEST-ONLY: a number it is judged from moves
			page.refresh()
			await _frames(tree, 6)
		_check(pressed[0] == 0 and plate.is_visible_in_tree(), "held: not let go yet")
		await _pointer(tree, plate.plate, false)
		_check(pressed[0] == 1, "held for half a second and let go: %s pressed once (%d)" % [plate.name, pressed[0]])
		plate.plate.pressed.disconnect(count)
		if page.progress.running():
			page.progress.stop_button.pressed.emit() # its rests go by in the world here
			await _frames(tree, 2)
		_check(not page.progress.running(), "and what it began is stopped")
		_heal()
	_state.recovery.water = before
	await _close(tree, ui)


## TEST-ONLY: as _learned() left the numbers the runs above moved.
func _heal() -> void:
	for pool: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		pool.effective = pool.maximum
		pool.current = pool.maximum
	_state.recovery.inner_force.maximum = 200
	_state.recovery.inner_force.current = 200
	_state.skills.set_raw_level(&"fonxansword", 30)


## The common four uses without the fifth (读书识字), including long translated names.
func _test_four_columns(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var language := LocalizationService.new()
	var prior: int = _state.skills.raw_level(&"literate")
	_state.skills.set_raw_level(&"literate", 0)
	for locale: String in ["en", "ru"]:
		language.apply(locale)
		var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
		var view: MartialChartView = page.chart_view
		var scroll: ScrollContainer = page.chart_scroll
		# (The chosen art's moves stand under the tree: its last rows scroll.)
		_check(page.chart.columns.size() == 4 and not scroll.get_h_scroll_bar().visible and scroll.size.y >= MartialChartView.TOP + 4 * MartialChartNode.PLAQUE_SIZE.y, "%s: all four uses side by side, four rows and more in view (%s in %s)" % [locale, view.canvas(), scroll.size])
		for node: MartialChartNode in view.nodes.values():
			scroll.ensure_control_visible(node)
			await _frames(tree, 1)
			_check(_shown(node, scroll) and node.plaque_width(node.size.x) <= node.size.x, "%s: the whole slip and its text fit (%s)" % [locale, node.label_text()])
		view.node("cap:max_force").grab_focus()
		page.open_sheet()
		await _frames(tree, 4)
		_check(page.card_kind.get_line_count() == 1 and _shown(page.card_kind, page.card_scroll), "%s: 修炼 fits in one line beside 返回" % locale)
		# The same chart, resized in place. A wide slip's old minimum must not survive the return.
		tree.root.content_scale_factor = WINDOW.x / 1440.0 # 1080p's 1440×810 logical canvas
		await _frames(tree, 6)
		_check(not page.compact() and page.card.is_visible_in_tree() and view.is_visible_in_tree() and not scroll.get_h_scroll_bar().visible, "%s: at 1080p all four columns fit beside the card (%s in %s)" % [locale, view.canvas(), scroll.size])
		tree.root.content_scale_factor = SMALL_SCALE
		await _frames(tree, 6)
		var fourth: MartialChartNode = view.node("skill:chaos-steps")
		_check(page.compact() and not scroll.get_h_scroll_bar().visible and _reached(fourth, scroll), "%s: fourth column fits again after shrinking (%s in %s)" % [locale, view.canvas(), scroll.size])
		page.open_sheet()
		page.look_buttons[MartialChartPreference.Value.MERIDIAN].pressed.emit()
		_check(not page.sheet_open() and view.is_visible_in_tree() and view.style == MartialChartView.Style.MERIDIAN, "%s: switching to 经脉 from the sheet shows that picture" % locale)
		await _close(tree, ui)
	_state.skills.set_raw_level(&"literate", prior)
	language.release()


## 960×540: the tree alone with the chosen entry's line; a first click chooses, the second (or
## 详情, or A) opens its sheet in two columns; 返回, B and Esc close it; another tab and back
## shows the tree again.
func _test_sheet(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var view: MartialChartView = page.chart_view
	var scroll: ScrollContainer = ui.menu._page_scroll
	await _frames(tree, 4)
	_check(page._tree_well.is_visible_in_tree() and not page.card.visible and not page.sheet_open(), "小屏: the tree alone, no card beside it")
	_check(scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page + 1.0, "小屏: the page itself does not scroll (%d of %d)" % [int(scroll.get_v_scroll_bar().page), int(scroll.get_v_scroll_bar().max_value)])
	_check(is_equal_approx(page._tree_well.size.x, page.get_node("Body").size.x), "小屏: the tree takes the whole width")
	view.node("skill:fonxansword").grab_focus()
	await _frames(tree, 3)
	_check(page.brief.is_visible_in_tree() and page.brief_name.text == page.card_title.text and page.brief_level.text == page.card_level.text and not page.brief_name.text.is_empty(), "小屏: the line under the tree names the chosen entry and its level (%s | %s)" % [page.brief_name.text, page.brief_level.text])
	for label: Label in [page.brief_name, page.brief_level]:
		_check(label.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, "小屏: %s is not drawn small" % label.name)
	# A click on another entry chooses it; the next one opens its sheet.
	view.node("skill:fonxanforce").pressed.emit()
	await _frames(tree, 3)
	_check(page.chosen == "skill:fonxanforce" and not page.sheet_open() and _owner(tree) == view.node("skill:fonxanforce"), "小屏: a click on another entry chooses it, the tree stays (%s, on %s)" % [page.chosen, _name(_owner(tree))])
	view.node("skill:fonxanforce").pressed.emit()
	await _frames(tree, 3)
	_check(page.sheet_open() and page.card.is_visible_in_tree() and not page._tree_well.visible, "小屏: a click on the chosen entry opens its sheet over the tree")
	_check(not page._card_rows.vertical and page._card_info.get_global_rect().end.x <= page._card_acts.get_global_rect().position.x and page.card_summary.get_parent() == page._card_info, "小屏: the sheet reads in two columns, what it is beside what can be done")
	# 停用内功 is all there is to press on it, and that empties the 内力 there is: never where the
	# focus comes by itself.
	_check(page.back_button.is_visible_in_tree() and _owner(tree) == page.back_button and page.buttons["disable:force"].is_visible_in_tree(), "小屏: 返回 shows, the focus on it and not on 停用 (on %s)" % _name(_owner(tree)))
	page.back_button.pressed.emit()
	await _frames(tree, 3)
	_check(not page.sheet_open() and page._tree_well.is_visible_in_tree() and _owner(tree) == view.node("skill:fonxanforce"), "小屏: 返回 shows the tree again, on that entry (on %s)" % _name(_owner(tree)))
	# The pointer itself: its press takes the focus (and chooses) some frames before its release
	# counts as the press. One click chooses, the next opens.
	await _click(tree, view.node("skill:parry"))
	_check(page.chosen == "skill:parry" and not page.sheet_open(), "小屏: one click of the pointer on another entry chooses it, the tree stays (%s, sheet %s)" % [page.chosen, page.sheet_open()])
	await _click(tree, view.node("skill:parry"))
	_check(page.sheet_open(), "小屏: the pointer's next click on it opens its sheet")
	page.step_back()
	await _frames(tree, 2)
	# 详情, then Esc with the focus nowhere: the sheet closes, the menu stays.
	page.detail_button.pressed.emit()
	await _frames(tree, 3)
	_check(page.sheet_open(), "小屏: 详情 opens the sheet")
	if _owner(tree) != null:
		_owner(tree).release_focus()
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await _frames(tree, 3)
	_check(not page.sheet_open() and ui.menu.is_presented(), "小屏: Esc with the focus nowhere closes the sheet, not the menu")
	# ↑ from the sheet's first control is the look over it; ↓ from the look is the sheet again.
	_state.skills.set_raw_level(&"fonxansword", 28) # TEST-ONLY: a level to practise for
	page.refresh()
	await _press_from(tree, view.node("skill:fonxansword"), JOY_BUTTON_A)
	await _press_from(tree, page.back_button, UP)
	_check(_owner(tree) == page.look_buttons[MartialChartPreference.Value.SCROLL], "小屏: ↑ from 返回 is the look over the sheet (on %s)" % _name(_owner(tree)))
	await _press(tree, DOWN)
	_check(_owner(tree) == page.practice.plate, "小屏: ↓ from the look is the sheet's first button (on %s)" % _name(_owner(tree)))
	# 新手提示 pointing at 练习 / 打坐: 详情 while the tree shows, the button once its sheet is open.
	var targets := TipTargets.new(ui, null)
	var detail: TipDefinition = GameContent.catalog().tip(&"arts_detail")
	for pair: Array in [[&"arts_practice", "skill:fonxansword"], [&"arts_exercise", "cap:max_force"]]:
		var tip := TipDefinition.new()
		tip.target = pair[0]
		page.step_back()
		view.node(pair[1]).grab_focus()
		await _frames(tree, 3)
		_check(targets.control_of(detail) == page.detail_button and targets.rect_of(detail).has_area() and targets.control_of(tip) == null, "小屏: lead to 详情 before teaching %s" % pair[0])
		page.open_sheet()
		await _frames(tree, 3)
		var wanted: Control = page.practice.plate if pair[0] == &"arts_practice" else page.sittings[TrainingRun.Kind.EXERCISE].plate
		_check(targets.control_of(detail) == null and targets.control_of(tip) == wanted, "小屏: on the sheet the %s tip points at the button itself (%s)" % [pair[0], _name(targets.control_of(tip))])
	page.step_back()
	var none := TipDefinition.new()
	none.target = &"arts_practice"
	view.node("skill:literate").grab_focus()
	await _frames(tree, 3)
	_check(targets.control_of(none) == null and targets.control_of(detail) == null, "小屏: an entry with nothing to practise gives the tip no 详情")
	# A dark plate has its own reason under it: the tip waits for one that can be pressed.
	_state.skills.set_raw_level(&"fonxansword", 30)
	page.refresh()
	view.node("skill:fonxansword").grab_focus()
	await _frames(tree, 3)
	_check(TestArts.dark(page.practice) and targets.control_of(none) == null and targets.control_of(detail) == null, "小屏: nor one whose plate is dark (%s)" % TestArts.words(page.practice))
	# Another tab and back: the tree.
	ui.menu.show_tab(GameMenu.Tab.INVENTORY)
	ui.menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	await _frames(tree, 4)
	_check(not page.sheet_open() and page._tree_well.is_visible_in_tree(), "小屏: back from another tab the page shows the tree")
	# 游识 asks where to with its names over the tree and 中止施法 on the card: both show.
	page.show_drift(["甲"], [])
	await _frames(tree, 3)
	_check(page._tree_well.is_visible_in_tree() and page.card.is_visible_in_tree() and not page.brief.visible and page._card_rows.vertical, "小屏: while 游识 asks, its names and the card stand side by side")
	page.end_drift()
	await _frames(tree, 3)
	_check(page._tree_well.is_visible_in_tree() and not page.card.visible and page.brief.is_visible_in_tree() and page.card_lines.get_parent() == page._card_info, "小屏: after it the tree alone again")
	await _close(tree, ui)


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
		# 小屏: under a column's foot is 详情.
		if page.compact() and step[1] == DOWN and step[0] == step[2]:
			wanted = page.detail_button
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
	if page.compact():
		_check(_owner(tree) == page.detail_button, "%s: ↓ at a column's foot is 详情 (on %s)" % [size, _name(_owner(tree))])
		await _press(tree, UP)
		_check(_owner(tree) == view.node("cap:max_force"), "%s: ↑ from 详情 is the chosen entry (on %s)" % [size, _name(_owner(tree))])
	else:
		_check(_owner(tree) == view.node("cap:max_force"), "%s: ↓ at a column's foot stays (on %s)" % [size, _name(_owner(tree))])
	# Past the last column: 读书识字's card has nothing to press (歇 not offered, all full), → stays.
	await _press_from(tree, view.node("skill:literate"), RIGHT)
	_check(page._card_entry() == null, "%s: 读书识字's card has nothing to press (%s)" % [size, _name(page._card_entry())])
	var past: Control = page.detail_button if page.compact() else view.node("skill:literate")
	_check(_owner(tree) == past, "%s: → past the last column stays when the card has nothing, 详情 on the short canvas (on %s)" % [size, _name(_owner(tree))])
	# TEST-ONLY: 精 below full, so 歇 is offered: the card's only button, → and A reach it.
	var essence: int = _state.essence.current
	_state.essence.current = essence - 10
	page.refresh()
	await _frames(tree, 2)
	_check(page.rest_button.visible and (page.compact() or page.rest_button.is_visible_in_tree()) and not page.rest_button.disabled, "%s: 歇 is offered with 精 below full" % size)
	await _press_from(tree, view.node("skill:literate"), RIGHT)
	_check(_owner(tree) == (page.detail_button if page.compact() else page.rest_button), "%s: → past the last column is 歇 on a card with nothing else, 详情 on the short canvas (on %s)" % [size, _name(_owner(tree))])
	await _press_from(tree, view.node("skill:literate"), JOY_BUTTON_A)
	_check(_owner(tree) == page.rest_button, "%s: A on 读书识字 is 歇 (on %s)" % [size, _name(_owner(tree))])
	_state.essence.current = essence
	page.refresh()
	await _close(tree, ui)


## A on 封山剑法: its plate; ↓ walks every button under it (停用 of its two uses, side by side, and
## what else there is; the scroll follows), ↑ and ← from the first go back to the entry, B steps
## back to it and is used up there; back on the first button, on the entry and on another entry the
## card shows its title again.
func _test_card(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	_state.skills.set_raw_level(&"fonxansword", 28) # TEST-ONLY: a level to practise for
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var entry: MartialChartNode = page.chart_view.node("skill:fonxansword")
	var scroll: ScrollContainer = page.card.get_node("CardScroll")
	await _press_from(tree, entry, JOY_BUTTON_A)
	_check(_owner(tree) == page.practice.plate and page.practice.plate.text == "练到 30 级", "%s: A on 封山剑法 is 练到 30 级 (on %s)" % [size, _name(_owner(tree))])
	var under: Array[Control] = [page.buttons["disable:sword"], page.buttons["disable:parry"]]
	if page.guide_button.is_visible_in_tree():
		under.append(page.guide_button)
	for wanted: Control in under:
		await _press(tree, DOWN)
		_check(_owner(tree) == wanted and _shown(wanted, scroll), "%s: the card's ↓ reaches %s, in view (on %s)" % [size, _name(wanted), _name(_owner(tree))])
	# The card's top (its title) shows again back on its first button, on its entry and on
	# another entry's card (at 960×540 the walk down scrolled it past the title).
	if page.compact():
		_check(page.sheet_open() and not page._tree_well.visible, "%s: A opened the entry's sheet over the tree" % size)
	for press: int in under.size():
		await _press(tree, UP)
	_check(_owner(tree) == page.practice.plate and _shown(page.card_title, scroll), "%s: ↑ back to the card's first button shows its title (on %s, scroll %d)" % [size, _name(_owner(tree)), scroll.scroll_vertical])
	for press: int in under.size():
		await _press(tree, DOWN)
	await _press(tree, JOY_BUTTON_B)
	if page.compact():
		_check(_owner(tree) == entry and not page.sheet_open() and page._tree_well.is_visible_in_tree(), "%s: B closes the sheet, back on its entry (on %s)" % [size, _name(_owner(tree))])
	else:
		_check(_owner(tree) == entry and _shown(page.card_title, scroll), "%s: B back to the entry shows the card's title (on %s, scroll %d)" % [size, _name(_owner(tree)), scroll.scroll_vertical])
	await _press(tree, JOY_BUTTON_A)
	for press: int in under.size():
		await _press(tree, DOWN)
	if page.compact():
		await _press(tree, JOY_BUTTON_B)
	page.chart_view.node("skill:sword").grab_focus()
	await _frames(tree, 3)
	if page.compact():
		_check(page.chosen == "skill:sword" and page.brief_name.text == page.card_title.text, "%s: another entry's line shows under the tree (%s)" % [size, page.chosen])
	else:
		_check(page.chosen == "skill:sword" and _shown(page.card_title, scroll), "%s: another entry's card shows its title (%s, scroll %d)" % [size, page.chosen, scroll.scroll_vertical])
	entry.grab_focus()
	await _frames(tree, 3)
	if page.compact():
		# The sheet's first control is 返回, at its top left: ↑ and ← from the first button are it.
		await _press(tree, JOY_BUTTON_A)
		await _press_from(tree, page.practice.plate, UP)
		_check(_owner(tree) == page.back_button and page.chosen == "skill:fonxansword", "%s: ↑ from the sheet's first button is 返回 (on %s)" % [size, _name(_owner(tree))])
		await _press_from(tree, page.practice.plate, LEFT)
		_check(page.card.is_ancestor_of(_owner(tree)) and page.sheet_open() and page.chosen == "skill:fonxansword", "%s: ← from the sheet stays on it (on %s, %s)" % [size, _name(_owner(tree)), page.chosen])
	else:
		await _press_from(tree, page.practice.plate, UP)
		_check(_owner(tree) == entry and page.chosen == "skill:fonxansword", "%s: ↑ from the card's top is its entry (on %s)" % [size, _name(_owner(tree))])
		await _press_from(tree, page.practice.plate, LEFT)
		_check(_owner(tree) == entry and page.chosen == "skill:fonxansword", "%s: ← from the card is its entry, the card kept (on %s, %s)" % [size, _name(_owner(tree)), page.chosen])
	_unhandled.clear()
	await _press_from(tree, page.buttons["disable:sword"], JOY_BUTTON_B)
	_check(_owner(tree) == entry and ui.menu.is_presented(), "%s: B in the card steps back to its entry (on %s)" % [size, _name(_owner(tree))])
	_check(not _unhandled.has(&"ui_cancel"), "%s: B in the card is used up (the menu stays)" % size)
	await _press(tree, JOY_BUTTON_B)
	_check(_unhandled.has(&"ui_cancel") or not ui.menu.is_presented(), "%s: B on the tree goes on (the shell closes the menu)" % size)
	_unhandled.clear()
	await _close(tree, ui)
	_state.skills.set_raw_level(&"fonxansword", 30)


## 内力上限's card: A is 打坐's plate; ↑ 内力, what is over it, then the entry; ↓ the plate that fills
## the store, 定力, 加力's amount and 加力, in view.
func _test_cultivation(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var cap: MartialChartNode = page.chart_view.node("cap:max_force")
	var scroll: ScrollContainer = page.card.get_node("CardScroll")
	await _press_from(tree, cap, JOY_BUTTON_A)
	var sitting: Button = page.sittings[TrainingRun.Kind.EXERCISE].plate
	_check(_owner(tree) == sitting and sitting.text.begins_with("打坐到 "), "%s: A on 内力上限 is 打坐 (on %s)" % [size, _name(_owner(tree))])
	var above: Array[Control] = [page.force_text]
	if page.guide_button.visible:
		above.append(page.guide_button)
	# 小屏: over the sheet's rows is its 返回, the entry is under the sheet.
	above.append(page.back_button if page.compact() else cap)
	for wanted: Control in above:
		await _press(tree, UP)
		_check(_owner(tree) == wanted, "%s: 修炼 ↑ → %s (on %s)" % [size, _name(wanted), _name(_owner(tree))])
	sitting.grab_focus()
	for wanted: Control in [page.fillings[TrainingRun.Kind.EXERCISE].plate, page.bellicosity_text, page.enforce_amount.get_line_edit(), page.enforce_button]:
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
		if page.compact():
			_check(_owner(tree) == page.detail_button, "%s: 经脉 → from %s is 详情 (on %s)" % [size, start, _name(_owner(tree))])
		else:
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


## 招式排 under the tree: the chosen art's moves in the fight's order with its keys; the tree keeps
## its height whatever is chosen. ↓ past the tree (→ from 详情 on the short canvas) comes to them,
## ↑ and B go back to the entry, → past the last to the card; a 绝招 keeps its art's moves, an inner
## art shows its 运功, and one of those pressed is chosen on the tree; an art not learned is dark.
func _test_moves(tree: SceneTree, ui: SharedGameplayUI, size: String) -> void:
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	var view: MartialChartView = page.chart_view
	var row: BattleMoveRow = page.moves
	var entry: MartialChartNode = view.node("skill:fonxansword")
	entry.grab_focus()
	await _frames(tree, 3)
	var ids: Array = row.pieces.map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.id)
	var catalog: ContentCatalog = GameContent.catalog()
	var wanted: Array = BattleMoveRow.moves_of(catalog.skill(&"fonxansword").action_set().actions(), _state, catalog, &"sword", true).map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.id)
	_check(ids.size() == 8 and ids == wanted and row.pieces[7].number == "8" and row.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return piece.owned and piece.read), "%s: 封山剑法's eight moves, in the fight's order with its keys %s" % [size, ids])
	var paper: Rect2 = page._tree_well.get_global_rect()
	_check(row.hits.all(func(hit: Button) -> bool: return paper.encloses(hit.get_global_rect())) and row.get_global_rect().position.y >= page.chart_scroll.get_global_rect().end.y and row._runs.all(func(run: BattleMoveRow.Run) -> bool: return run.top == 0.0), "%s: on one line under the tree, on its paper" % size)
	_check(not page.brief.visible or page.brief.get_global_rect().end.x <= row.get_global_rect().position.x, "%s: beside the entry's line, not over it" % size)
	# The way there and back.
	var way_in: Control = entry
	if page.compact():
		await _press_from(tree, page.detail_button, RIGHT)
		way_in = page.detail_button
	else:
		view.node("perform:fonxansword:counterattack").grab_focus()
		for press: int in 8:
			if row.is_ancestor_of(_owner(tree)):
				break
			await _press(tree, DOWN)
	_check(_owner(tree) == row.hits[0] and row.pointed_piece() == row.pieces[0], "%s: %s comes to the first move (on %s)" % [size, "→ from 详情" if page.compact() else "↓ past the tree", _name(_owner(tree))])
	_check(row.pieces.map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.id) == ids, "%s: a 绝招 chosen keeps its art's moves" % size)
	await _press(tree, LEFT)
	_check(_owner(tree) == (way_in if page.compact() else row.hits[0]), "%s: ← from the first is 详情 on the short canvas, else it stays (on %s)" % [size, _name(_owner(tree))])
	row.hits[0].grab_focus()
	for index: int in range(1, 8):
		await _press(tree, RIGHT)
		_check(_owner(tree) == row.hits[index], "%s: → along the moves, %d (on %s)" % [size, index, _name(_owner(tree))])
	await _press_from(tree, entry, UP)
	await _press_from(tree, row.hits[2], UP)
	_check(_owner(tree) == view.node(page.chosen), "%s: ↑ from a move is the chosen entry (on %s)" % [size, _name(_owner(tree))])
	entry.grab_focus()
	await _frames(tree, 2)
	if not page.compact():
		await _press_from(tree, row.hits[7], RIGHT)
		_check(page.card.is_ancestor_of(_owner(tree)) and page.chosen == "skill:fonxansword", "%s: → past the last is its card (on %s)" % [size, _name(_owner(tree))])
	_unhandled.clear()
	await _press_from(tree, row.hits[3], JOY_BUTTON_B)
	_check(_owner(tree) == entry and not _unhandled.has(&"ui_cancel") and ui.menu.is_presented(), "%s: B on a move goes back to the entry, the menu stays (on %s)" % [size, _name(_owner(tree))])
	# Nothing to show takes the same room, and is no stop.
	var high: float = page.chart_scroll.size.y
	view.node("skill:parry").grab_focus()
	await _frames(tree, 3)
	_check(row.pieces.is_empty() and row.entry() == null and is_equal_approx(page.chart_scroll.size.y, high), "%s: 基本招架 has no moves; the tree keeps its height (%s, %s)" % [size, high, page.chart_scroll.size.y])
	# The page is filled ten times a second: the tiles stay the same ones.
	entry.grab_focus()
	await _frames(tree, 3)
	var first: Button = row.hits[0]
	page.refresh()
	page.refresh()
	_check(is_same(row.hits[0], first), "%s: refreshed, the tiles are not built anew" % size)
	view.node("skill:sword").grab_focus()
	await _frames(tree, 3)
	_check(row.pieces.map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.id).size() == catalog.combat_actions().weapon_action_set(&"sword").actions().size(), "%s: 基本剑法: the strikes of a bare sword" % size)
	view.node("skill:force").grab_focus()
	await _frames(tree, 3)
	_check(row.pieces.size() == 3 and row.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return piece.cost > 0 and not piece.text.is_empty()), "%s: 基本内功 shows its three 运功, with their beats (%s)" % [size, _told(row)])
	view.node("skill:fonxanforce").grab_focus()
	await _frames(tree, 3)
	_check(row.pieces.size() == 1 and row.pieces[0].id == &"heal" and row.pieces[0].tag == BattleHudPaint.EXERT and row.pieces[0].cost == 0 and not row.pieces[0].text.is_empty(), "%s: 封山派内功 shows its 疗伤, no order of a fight: no beats (%s)" % [size, _told(row)])
	row.hits[0].pressed.emit()
	await _frames(tree, 3)
	_check(page.chosen == "exert:fonxanforce:heal" and row.pieces.size() == 1 and page.card_title.text == row.pieces[0].name, "%s: pressed, it is chosen on the tree (%s)" % [size, page.chosen])
	# Not learned: the pictures only.
	var family: FamilyState = _state.family
	var master: StringName = _state.apprenticeship.master_teacher_id
	_state.family = FamilyState.new(&"fonxan", 14)
	_state.apprenticeship.master_teacher_id = &"common.npc.swordsman.master"
	_state.skills.set_raw_level(&"fonxansword", 0)
	page.refresh()
	await _frames(tree, 3)
	view.node("skill:fonxansword").grab_focus()
	await _frames(tree, 3)
	_check(page.chosen == "skill:fonxansword" and row.pieces.size() == 8 and row.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return not piece.owned and not piece.read and piece.cost == 0 and piece.number.is_empty() and piece.tag.is_empty() and BattlePictures.shared().has(piece.picture)), "%s: 封山剑法 not learned: eight dark pictures, no tag, no beats, no key (%s, %s)" % [size, page.chosen, _told(row)])
	_state.skills.set_raw_level(&"fonxansword", 30)
	page.refresh()
	await _frames(tree, 2)
	_check(row.pieces.size() == 8 and row.pieces[0].owned and row.pieces[0].read, "%s: learned, they light up (%s)" % [size, _told(row)])
	# An inner art's 运功: the words follow as it is learned, then enabled; no beats before it is.
	_state.skills.unmap_skill(&"force")
	_state.skills.set_raw_level(&"fonxanforce", 0)
	page.refresh()
	await _frames(tree, 3)
	view.node("skill:fonxanforce").grab_focus()
	await _frames(tree, 3)
	var before: String = row.pieces[0].text
	_state.skills.set_raw_level(&"fonxanforce", 30)
	page.refresh()
	var learned: String = row.pieces[0].text
	_state.skills.map_skill(&"force", &"fonxanforce")
	page.refresh()
	_check(before.contains("学会") and learned.contains("激发") and not row.pieces[0].text.contains("激发") and row.pieces[0].owned, "%s: 疗伤's slip follows: %s / %s / %s" % [size, before, learned, row.pieces[0].text])
	_state.skills.set_raw_level(&"force", 0)
	page.refresh()
	await _frames(tree, 3)
	view.node("skill:force").grab_focus()
	await _frames(tree, 3)
	_check(row.pieces.size() == 3 and row.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return not piece.owned and piece.cost == 0 and not piece.sub.contains("拍")), "%s: 基本内功 not learned: its 运功 dark, no beats (%s)" % [size, _told(row)])
	_state.skills.set_raw_level(&"force", 30)
	page.refresh()
	await _frames(tree, 3)
	# Bare hands strike whether 基本拳脚 is learned or not.
	view.node("skill:unarmed").grab_focus()
	await _frames(tree, 3)
	_check(_state.skills.raw_level(&"unarmed") == 0 and not row.pieces.is_empty() and row.pieces[0].number == "1" and row.pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return piece.owned and piece.read), "%s: 基本拳脚 not learned: what bare hands do, with its keys (%s)" % [size, _told(row)])
	_state.family = family
	_state.apprenticeship.master_teacher_id = master
	page.refresh()
	await _close(tree, ui)


## A translation's long name beside the moves: the window stays on the short canvas, however often
## the page is opened on it.
func _test_long_name(tree: SceneTree, ui: SharedGameplayUI) -> void:
	var language := LocalizationService.new()
	language.apply("es_419")
	_state.skills.set_raw_level(&"spring-blade", 1)
	var page: MartialArtsPage = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
	page._choose("skill:spring-blade")
	await _frames(tree, 3)
	for again: int in 2:
		await _close(tree, ui)
		page = await _open(tree, ui, MartialChartPreference.Value.SCROLL)
		var canvas := Rect2(Vector2.ZERO, page.get_viewport_rect().size)
		_check(page.chosen == "skill:spring-blade" and page.brief_name.size.x <= MartialArtsPage.NAME_WIDTH and canvas.encloses(page._tree_well.get_global_rect()) and page._tree_well.get_global_rect().encloses(page.moves.hits[-1].get_global_rect()), "%s's name folds, the page stays on the screen (%s, name %s, on %s)" % [page.brief_name.text, page._tree_well.get_global_rect(), page.brief_name.size, canvas])
	_state.skills.set_raw_level(&"spring-blade", 0)
	page._choose("skill:fonxansword")
	await _close(tree, ui)
	language.apply("zh_CN")
	language.release()
	await _frames(tree, 3)


static func _told(row: BattleMoveRow) -> Array:
	return row.pieces.map(func(piece: BattleMoveRow.Piece) -> String: return "%s/%s/%d/%s/%s%s" % [piece.id, piece.tag, piece.cost, piece.number, "read" if piece.read else "", " owned" if piece.owned else ""])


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


## The same once the scroll went to it.
func _reached(control: Control, scroll: ScrollContainer) -> bool:
	scroll.ensure_control_visible(control)
	return _shown(control, scroll)


## A click of the pointer on `control`: down, a few frames, up.
func _click(tree: SceneTree, control: Control) -> void:
	await _pointer(tree, control, true)
	await _pointer(tree, control, false)


## The pointer comes to `control` and presses it (`down`), or lets it go there.
func _pointer(tree: SceneTree, control: Control, down: bool) -> void:
	var at: Vector2 = control.get_global_rect().get_center() * tree.root.content_scale_factor
	if down:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		Input.parse_input_event(move)
		await _frames(tree, 2)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)
	await _frames(tree, 3)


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
