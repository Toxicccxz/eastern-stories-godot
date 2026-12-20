extends RefCounted

## The 请教 page is the interaction popup's paper, with nothing of the panel it was (DECISIONS
## 「交互窗口」「歇到回满」): no 离开 on it (the paper's own 返回 is that); the teacher's reply at the
## paper's foot in 打听's red-barred box, four lines at most, the line just asked still in view;
## a 连续请教's lines once, there, not again under its line; 歇到回满 under the 精 line (reached by
## ↑ from the first line; after a run stopped for want of 精 it has the focus and ↓ goes back to
## the line run, whole in view over a full reply at 960×540). Pressed, the popup closes, the player rests and
## the popup comes back on 请教, the rest's ending line in the reply, the line last asked focused: never the panel by itself, its
## title, 拜师 or 离开. Back to 查看, the page's parts are in their old order again; opened by
## itself (the suites call the service) it is still the panel it was. The hidden 交互 button, the
## only other way to that panel, never shows.
## TEST-ONLY fixtures, marked where used: 精, 气, 神, potential, experience and a skill's level set
## directly; 自动歇 off for the stop for want of 精.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SCHOOL: StringName = &"snow.school_compound.schoolhall.master"
## Seconds of one hand-driven frame while resting.
const FRAME: float = 0.1

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _state: CharacterState
var _hud: SharedGameplayUI
var _layout: SharedGameplayLayout
var _popup: InteractionPanel
var _school: TeacherService
var _ui: TeacherPanel


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	# The small window (1280×720 at the default UI scale: 960×540), where the page is tightest.
	var size_before: Vector2i = tree.root.size
	var scale_before: float = tree.root.content_scale_factor
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = 4.0 / 3.0
	_session = Work.create_session(tree)
	await tree.process_frame
	await _to_snow(tree)
	_state = _session.player_runtime().state
	_hud = _session.shared_ui()
	_layout = _hud._presentation_layout
	_popup = _hud.interaction_panel
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	_check(map != null and _beside(map, &"snow.schoolhall", &"snow.schoolhall.master.1"), "in the 武馆's hall")
	await tree.physics_frame
	await _frames(tree, 2)
	_school = map.service(SCHOOL) as TeacherService
	_ui = _school.ui
	_school.request_apprentice() # his student: he teaches
	_hud.life_overlay.go_on()
	await _frames(tree, 3)
	var skill: StringName = _ready_skill()
	_check(not skill.is_empty(), "a skill he teaches can be asked for")
	if not skill.is_empty():
		await _test_opened(tree)
		await _test_lesson(tree, skill)
		await _test_run_stops_tired(tree, skill)
		await _test_rest_comes_back(tree, skill)
		await _test_back_from_paper(tree)
		await _test_by_itself(tree)
	_check(not _layout.context_button.is_visible_in_tree(), "the 交互 button (the panel by itself) never shows")
	TestDay.restore()
	tree.root.size = size_before
	tree.root.content_scale_factor = scale_before
	_session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## Opened from the popup with 精, 气 and 神 full: the paper's ledger, nothing old on it.
func _test_opened(tree: SceneTree) -> void:
	_heal()
	_check(await _open_page(tree), "E on him, then 请教: the popup's page")
	_check(_ui.panel.get(&"on_paper") == true and _layout.frame.theme_type_variation == &"BarePanel", "on the paper, not in the old window")
	_check(_shown_words("离开").is_empty(), "no 离开 on the paper: %s" % [_shown_words("离开")])
	_check(not (_ui.panel.find_child("Title", true, false) as Control).is_visible_in_tree(), "no title over the lines")
	var reply: Label = _reply()
	_check(reply != null and reply.text.is_empty() and not reply.is_visible_in_tree(), "no reply yet, and no room kept for one")
	_check(not _rest().is_visible_in_tree(), "full: no 歇到回满")


## One lesson on the line last in the list: the reply at the paper's foot, the line still in view.
func _test_lesson(tree: SceneTree, skill: StringName) -> void:
	_state.essence.current = _state.essence.maximum - 1 # TEST-ONLY: one short, the rest offered
	var line: LedgerRow = _ui.learn_buttons[skill] as LedgerRow
	line.grab_focus()
	await _frames(tree, 40)
	_check(_seen(line) > 0.99, "the line in view before: %.2f" % _seen(line))
	line.pressed.emit()
	await _frames(tree, 40)
	var reply: Label = _reply()
	_check(reply != null and reply.text.contains("请教有关") and reply.is_visible_in_tree(), "the reply: %s" % (reply.text if reply != null else "none"))
	_check(reply != null and _popup.foot_mount().is_ancestor_of(reply), "at the paper's foot, as 打听's answer")
	var box: PanelContainer = reply.get_parent() as PanelContainer if reply != null else null
	var bar: StyleBoxFlat = box.get_theme_stylebox(&"panel") as StyleBoxFlat if box != null else null
	_check(bar != null and bar.border_width_left == 3 and bar.border_color == UiPalette.LACQUER, "in its red-barred box")
	var scroll: SharedUiAskPanel.AnswerScroll = _ui.panel.get(&"foot").find_child("Reply", false, false) as SharedUiAskPanel.AnswerScroll if _ui.panel.get(&"foot") != null else null
	_check(scroll != null and scroll.lines == SharedUiAskPanel.ANSWER_LINES, "four lines at most, a longer one scrolls")
	_check(line.has_focus() and _seen(line) > 0.99, "the line asked keeps the focus, whole in view: %.2f" % _seen(line))
	_check_whole_rows()
	_check(_rest().is_visible_in_tree() and _rest().get_parent().get_index() == _ui.status.get_index() + 1 and not _popup.foot_mount().is_ancestor_of(_rest()), "歇到回满 under the 精 line, not at the foot")
	_check(_shown_words("离开").is_empty(), "still no 离开")


func _check_whole_rows() -> void:
	for button: Button in _ui.learn_buttons.values():
		var seen := _seen(button)
		_check(seen == 0.0 or seen > 0.99, "no partial skill at the edge: %s %.2f" % [button.name, seen])


## 连续请教 until 精 would be wasted: its lines once, in the reply; 歇到回满 has the focus, ↓ from it
## the line run (whole in view over the full reply); ↑ from the first line is 歇到回满 again.
func _test_run_stops_tired(tree: SceneTree, skill: StringName) -> void:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var auto_before: bool = pacing.training_auto_rest
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, false) # TEST-ONLY: 自动歇 off
	_state.essence.current = _cost() * 2 + 3 # TEST-ONLY: two lessons and 3 over
	_ui.run_buttons[skill].pressed.emit()
	await _frames(tree, 3)
	pacing.with_rest(pacing.rest_world_scale, pacing.rest_limit_seconds, auto_before)
	var summary: String = "\n".join(_school.last_lines)
	_check(_ui.progress.last_stop == TrainingRun.Stop.WASTE_ESSENCE, "the run stopped for want of 精: %d %s" % [_ui.progress.last_stop, summary])
	var reply: Label = _reply()
	_check(reply != null and reply.text == ShownText.of(summary) and reply.is_visible_in_tree() and _popup.foot_mount().is_ancestor_of(reply), "its lines in the reply: %s" % summary.left(40))
	_check(not _ui.progress.is_visible_in_tree(), "not a second time under its line")
	_check(_rest().has_focus() and _rest().get_parent().get_index() == _ui.status.get_index() + 1, "歇到回满 has the focus, under the 精 line")
	await _frames(tree, 20)
	_check(_seen(_rest()) > 0.99 and _seen(_ui.status) > 0.99, "歇到回满 in view, the 精 line over it too: %.2f %.2f" % [_seen(_rest()), _seen(_ui.status)])
	var line: LedgerRow = _ui.learn_buttons[skill] as LedgerRow
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _frames(tree, 40)
	_check(tree.root.gui_get_focus_owner() == line, "↓ from it: the line run (on %s)" % _focused_name(tree))
	_check(_seen(line) > 0.99, "the line run whole in view over a full reply: %.2f" % _seen(line))
	_check_whole_rows()
	var first: LedgerRow = _ui.learn_buttons.values()[0] as LedgerRow
	FocusNav.give(first)
	await _frames(tree, 20)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_rest().has_focus(), "↑ from the first line: 歇到回满 (on %s)" % _focused_name(tree))
	_rest().grab_focus()
	await _frames(tree, 2)


## 歇到回满: the popup closes, the player rests; full, the popup is back on 请教, on the line run.
func _test_rest_comes_back(tree: SceneTree, skill: StringName) -> void:
	_rest().pressed.emit()
	await _frames(tree, 2)
	_check(not _layout.frame.visible and _session.resting(), "pressed: the popup closes, the player rests")
	var frames: int = 0
	while _session.resting() and frames < 3000:
		_session._process(FRAME)
		frames += 1
		if frames % 50 == 0:
			await tree.process_frame
	await _frames(tree, 4)
	_check(RestRules.rested(_state), "精, 气 and 神 full")
	_check(_hud.interaction_open() and _layout.page() == _ui.panel and _popup.current() == _school.verb(), "the popup again, on 请教")
	_check(_layout.frame.theme_type_variation == &"BarePanel" and _layout._heading_row.visible == false, "not the old window with its heading")
	_check(_shown_words("离开").is_empty() and _shown_words("拜师 / 向师父请安").is_empty(), "nothing of the old panel: no 离开, no 拜师 button")
	var ended: String = _hud.rest_overlay.ended_line
	var reply: Label = _reply()
	_check(ended.contains("都回满了") and reply != null and reply.text == ShownText.of(ended) and reply.is_visible_in_tree(), "the rest's ending line in the reply: %s" % (reply.text if reply != null else "none"))
	var line: LedgerRow = _ui.learn_buttons[skill] as LedgerRow
	var owner: Control = tree.root.gui_get_focus_owner()
	_check(owner == _ui.run_buttons[skill] or owner == line, "on the line run last, its 连续请教 (on %s)" % _focused_name(tree))
	await _frames(tree, 30)
	_check_whole_rows()
	var area := _popup.page_area() as ScrollContainer
	line.grab_focus()
	await _frames(tree, 5)
	area.scroll_vertical = 0
	await _frames(tree, 5)
	_check(area.scroll_vertical == 0, "manual scroll can leave the active lesson")
	var run := _ui.run_buttons[skill] as Button
	run.grab_focus()
	tree.root.content_scale_factor = 1.0
	await _frames(tree, 35)
	_check(run.has_focus() and _seen(line) > 0.99, "the skill name stays with 连续请教 on a wider page: %s %s in %s" % [_focused_name(tree), line.get_global_rect(), area.get_global_rect()])
	_check_whole_rows()
	tree.root.content_scale_factor = 4.0 / 3.0
	await _frames(tree, 35)
	_check(run.has_focus() and _seen(line) > 0.99, "the whole lesson stays above the reply after shrinking: %s %s in %s" % [_focused_name(tree), line.get_global_rect(), area.get_global_rect()])
	_check_whole_rows()
	_check(_session.world_time_held(), "the popup holds world time again")


## B: back to 查看, then the popup closes: the page's parts as they were under the lines.
func _test_back_from_paper(tree: SceneTree) -> void:
	_state.essence.current = _state.essence.maximum - 1 # TEST-ONLY: the rest offered
	await _frames(tree, 2)
	_hud.dismiss_current_panel()
	await _frames(tree, 2)
	_check(_hud.interaction_open() and _layout.page() == null, "B: back to 查看")
	_layout.close_frame()
	await _frames(tree, 2)
	var rows: Node = _ui.panel.find_child("Rows", false, false)
	var foot: Node = _ui.panel.get(&"foot")
	var close: Node = rows.find_child("Close", false, false)
	_check(foot != null and foot.get_parent() == rows and foot.get_index() == close.get_index() - 1, "the reply's place under the lines again, before 离开")
	# 歇到回满 shares its row (Asides) with 接着练习.
	_check(_rest().get_parent().get_parent() == rows and _rest().get_parent().get_index() == _ui.status.get_index() + 1, "歇到回满 under the 精 line again")


## Opened by itself (only the suites do): the panel it was, 离开 and all.
func _test_by_itself(tree: SceneTree) -> void:
	_heal()
	_school.interact()
	await _frames(tree, 2)
	_check(_ui.panel.visible and not _hud.interaction_open() and _ui.panel.get(&"on_paper") == false, "by itself: the old window")
	_check(not _shown_words("离开").is_empty(), "with its 离开")
	_check(not _reply().is_visible_in_tree(), "no room kept for an empty reply")
	_ui.close_panel()
	await _frames(tree, 2)


## The popup on the master, then its 请教 bookmark (E / A on him, the bookmark).
func _open_page(tree: SceneTree) -> bool:
	if _layout.frame.visible:
		_layout.close_frame()
	await _frames(tree, 2)
	var opened: bool = _hud.nearby.choose(_school.npc.character_id) and _hud.interact()
	await _frames(tree, 2)
	var pressed: bool = opened and _hud.interaction_open() and _popup.press(_school.verb())
	await _frames(tree, 4)
	return pressed and _layout.page() == _ui.panel


## The skill latest in his list a lesson can be had in at level 10 (TEST-ONLY: made so; a lesson
## then never levels it up, so a run goes on until 精 runs short).
func _ready_skill() -> StringName:
	_heal()
	_state.progression.potential = 1000 # TEST-ONLY
	_state.progression.potential_spent = 0
	_state.progression.combat_experience = 2000
	var teacher: CharacterState = _school.npc.character_state
	teacher.spirit.current = teacher.spirit.maximum
	var skills: Array[StringName] = _ui.learn_buttons.keys()
	skills.reverse()
	for skill_id: StringName in skills:
		var level: int = _state.skills.raw_level(skill_id)
		_state.skills.set_raw_level(skill_id, 10) # TEST-ONLY
		_state.skills.set_learned_progress(skill_id, 0)
		var quote: LearnQuote = _school.quote(skill_id)
		if quote != null and quote.now != null and quote.now.success:
			return skill_id
		_state.skills.set_raw_level(skill_id, level)
	return &""


func _last_line() -> LedgerRow:
	var last: LedgerRow = null
	for skill_id: StringName in _ui.learn_buttons:
		last = _ui.learn_buttons[skill_id] as LedgerRow
	return last


func _reply() -> Label:
	var foot: Node = _ui.panel.get(&"foot")
	var label: Node = (foot if foot != null else _ui.panel).find_child("LastLines", true, false)
	return label as Label


func _rest() -> Button:
	return _ui.rest_button


## The shown buttons on the page and its foot (or the panel by itself) that read `words`.
func _shown_words(words: String) -> Array[String]:
	var found: Array[String] = []
	var roots: Array[Node] = [_ui.panel, _popup.foot_mount()]
	for root: Node in roots:
		for node: Node in root.find_children("*", "Button", true, false):
			var button := node as Button
			if button.is_visible_in_tree() and button.text == words:
				found.append(String(button.get_path()))
	return found


## How much of `control` shows on the paper's page area (0 to 1).
func _seen(control: Control) -> float:
	if control == null or not control.is_visible_in_tree():
		return 0.0
	var rect: Rect2 = control.get_global_rect()
	if rect.get_area() <= 0.0:
		return 0.0
	return rect.intersection(_popup.page_area().get_global_rect()).get_area() / rect.get_area()


func _cost() -> int:
	return LearnService.base_essence_cost(_school.npc.character_state.attributes.intelligence, _state.attributes.intelligence)


## TEST-ONLY: 精, 气 and 神 full.
func _heal() -> void:
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum


func _press(tree: SceneTree, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(tree, 1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 3)


func _focused_name(tree: SceneTree) -> String:
	var owner: Control = tree.root.gui_get_focus_owner()
	if owner == null:
		return "none"
	return "%s「%s」" % [owner.name, (owner as Button).text if owner is Button else ""]


func _to_snow(tree: SceneTree) -> void:
	for _step: int in range(400):
		MapRoute.press_toward(_session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if _session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	_session.set_process(false)
	_check(_session.active_map_id() == &"snow.outdoor", "out of the inn")


func _beside(map: WorldMapController, zone_id: StringName, point_id: StringName) -> bool:
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(point_id)
	if marker == null:
		return false
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, zone_id, marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			return _session.player_runtime().set_world_location(map.location_for_zone(zone_id))
	return false


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("teach page: " + label)
	return ok
