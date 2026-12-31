extends RefCounted

## The interaction popup walked with real D-pad presses (DECISIONS「手柄焦点区」), at 1280×720
## and 960×540 logical: ↑ from a page's top and ↓ from its end stay on the paper, ← goes to the
## page's own bookmark, ↓ past the end to the foot once 确认给予 can be pressed and ↑ from there
## back to the line read; → from a bookmark lands on the line last read, the bookmark column
## ends; a slip's plaques are ↓ under its page; a question opened under a long text shows its
## 取消; 打听's answer stands at the paper's foot with the topic asked still in view, four lines
## of it whole; a line's companion → stops and ↓ goes on, not back into its line; LB / RB step
## the bookmarks without pressing one. Nothing here presses 攻击, 偷窃, 杀死, 下毒 or 行刺.
## TEST-ONLY state, marked where set.

const MapPlaces := preload("res://tests/support/map_places.gd")

## 960×540 logical in the 1280×720 project window.
const SMALL_SCALE: float = 4.0 / 3.0
const WINDOW := Vector2i(1280, 720)
const MASTER_ZONE: StringName = &"snow.schoolhall"
const MASTER_POINT: StringName = &"snow.schoolhall.master.1"
const NEVER_PRESS: Array[String] = ["攻击", "偷窃", "杀死", "下毒", "行刺"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var tips: bool = NewcomerTips.shown
	NewcomerTips.shown = false
	var factor: float = tree.root.content_scale_factor
	var window: Vector2i = tree.root.size
	tree.root.size = WINDOW
	InputDevices.shared().set_kind(InputDevices.Kind.GAMEPAD, InputDevices.PadStyle.XBOX)
	var pad := PadSupport.new()
	tree.root.add_child(pad)
	for small: bool in [false, true]:
		tree.root.content_scale_factor = SMALL_SCALE if small else 1.0
		var size: String = "960×540" if small else "1280×720"
		await _test_ledger(tree, size)
		await _test_slip(tree, size)
	tree.root.content_scale_factor = 1.0
	await _test_companion(tree)
	await _test_in_the_world(tree)
	tree.root.content_scale_factor = factor
	tree.root.size = window
	pad.queue_free()
	await _frames(tree, 2)
	NewcomerTips.shown = tips
	InputDevices.shared().set_kind(InputDevices.Kind.KEYBOARD_MOUSE)
	return {"assertions": _count, "failures": _failures.duplicate()}


## A popup by itself: bookmarks down its left edge, a page of fourteen lines that scrolls, a
## foot with 确认 under it.
func _test_ledger(tree: SceneTree, size: String) -> void:
	var popup := _popup(tree, "店小二", true)
	var pages: Dictionary[String, Control] = {}
	var rows: Array[Button] = []
	var list := VBoxContainer.new()
	list.name = "List"
	for index: int in 14:
		rows.append(_button(list, "Row%d" % index))
	pages["购买"] = list
	var foot := VBoxContainer.new()
	foot.name = "Foot"
	var confirm: Button = _button(foot, "Confirm")
	confirm.disabled = true
	var other := VBoxContainer.new()
	other.name = "Other"
	_button(other, "OtherRow")
	pages["打听"] = other
	_open_pages(popup, pages, {"购买": foot})
	popup.show_thing([], [], _options(["打听", "购买", "切磋", "偷窃"]))
	await _frames(tree, 30)
	var buy: Button = popup.button_of("购买")
	var look: Button = popup.button_of("查看")
	var theft: Button = popup.button_of("偷窃")
	FocusNav.give(buy)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 20)
	_check(popup.current() == "购买" and _owner(tree) == rows[0], "%s: A on 购买 opens its page on its first line (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == rows[0], "%s: ↑ from the page's top stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == rows[0], "%s: → from a line stays (on %s)" % [size, _name(tree)])
	for index: int in 13:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == rows[13], "%s: ↓ walks the whole scrolled list (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == rows[13], "%s: ↓ from the end stays while 确认 cannot be pressed (on %s)" % [size, _name(tree)])
	for index: int in 13:
		await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == rows[0], "%s: ↑ walks it back up to the top (on %s)" % [size, _name(tree)])
	FocusNav.give(rows[13])
	await _frames(tree, 4)
	confirm.disabled = false
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == confirm, "%s: ↓ from the end reaches 确认 at the foot (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == confirm, "%s: → from 确认 stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == confirm, "%s: ← from 确认 stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == confirm, "%s: ↓ from 确认 stays (on %s)" % [size, _name(tree)])
	FocusNav.give(rows[9])
	await _frames(tree, 2)
	FocusNav.give(confirm)
	await _frames(tree, 2)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == rows[9], "%s: ↑ from 确认 goes back to the line read (on %s)" % [size, _name(tree)])
	await _frames(tree, 30)
	_check(_shown(rows[9], popup.page_area()) > 0.99, "%s: and that line is in view (%.2f)" % [size, _shown(rows[9], popup.page_area())])
	FocusNav.give(rows[13])
	await _frames(tree, 30)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == buy, "%s: ← from the last line is the page's own bookmark, whatever stands at its height (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == rows[13], "%s: → from the bookmark is the line last read (on %s)" % [size, _name(tree)])
	await _frames(tree, 30)
	_check(_shown(rows[13], popup.page_area()) > 0.99, "%s: and it is in view (%.2f)" % [size, _shown(rows[13], popup.page_area())])
	# The bookmark column ends at both ends; ← from it goes nowhere.
	FocusNav.give(look)
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == look, "%s: ↑ from 查看 stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == look, "%s: ← from 查看 stays (on %s)" % [size, _name(tree)])
	FocusNav.give(theft)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == theft, "%s: ↓ from the last bookmark stays, not onto the page (on %s)" % [size, _name(tree)])
	# LB / RB: the next and the one before, never pressed; from the page on from its own.
	await _press(tree, JOY_BUTTON_RIGHT_SHOULDER)
	_check(_owner(tree) == look and popup.current() == "购买", "%s: RB from the last bookmark wraps to 查看, the page as it was (on %s, page %s)" % [size, _name(tree), popup.current()])
	await _press(tree, JOY_BUTTON_LEFT_SHOULDER)
	_check(_owner(tree) == theft and popup.current() == "购买", "%s: LB back onto 偷窃 without pressing it (on %s, page %s)" % [size, _name(tree), popup.current()])
	FocusNav.give(rows[2])
	await _press(tree, JOY_BUTTON_RIGHT_SHOULDER)
	_check(_owner(tree) == popup.button_of("切磋") and popup.current() == "购买", "%s: RB from the page: the bookmark after its own (on %s)" % [size, _name(tree)])
	# Another page: → from its bookmark lands on its own first line.
	FocusNav.give(popup.button_of("打听"))
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 20)
	var asked: Control = other.get_child(0) as Control
	_check(popup.current() == "打听" and _owner(tree) == asked, "%s: 打听's page on its line (on %s)" % [size, _name(tree)])
	FocusNav.give(popup.button_of("打听"))
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == asked, "%s: → from 打听 is its page, not the one before (on %s)" % [size, _name(tree)])
	# A question under a long text: 取消, given at once, comes into view as the page settles.
	var question := VBoxContainer.new()
	question.name = "Question"
	var words := Label.new()
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text = "\n".join(PackedStringArray(range(24).map(func(line: int) -> String: return "第%d行：真的要这样做吗？" % line)))
	question.add_child(words)
	var actions := HBoxContainer.new()
	question.add_child(actions)
	_button(actions, "Confirm")
	var cancel: Button = _button(actions, "Cancel")
	pages["切磋"] = question
	_check(popup.press("切磋"), "%s: the question's bookmark" % size)
	cancel.grab_focus()
	await _frames(tree, 90)
	_check(cancel.has_focus() and _shown(cancel, popup.page_area()) > 0.99, "%s: the question opens on 取消, in view (%.2f)" % [size, _shown(cancel, popup.page_area())])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == popup.button_of("切磋"), "%s: ← 确定, ← its bookmark (on %s)" % [size, _name(tree)])
	popup.queue_free()
	await _frames(tree, 2)
	# The pages the popup no longer held (it freed the one it showed).
	var left: Array = [list, foot, other, question]
	for page: Variant in left:
		if is_instance_valid(page) and not (page as Node).is_inside_tree():
			(page as Node).free()


## A slip (a thing): its plaques stand under the page, ↓ from the page's end and ↑ back.
func _test_slip(tree: SceneTree, size: String) -> void:
	var popup := _popup(tree, "Paper Seal", false)
	var list := VBoxContainer.new()
	var rows: Array[Button] = []
	for index: int in 3:
		rows.append(_button(list, "Row%d" % index))
	_open_pages(popup, {"翻看": list}, {})
	popup.show_thing([], [], _options(["翻看", "拾取"]))
	await _frames(tree, 30)
	_check(popup.form() == InteractionPanel.Form.SLIP, "%s: a thing is a slip" % size)
	var plaque: Button = popup.button_of("翻看")
	FocusNav.give(plaque)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 30)
	_check(_owner(tree) == rows[0], "%s: the slip's page on its line (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == rows[0], "%s: ← on a slip's page stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(_owner(tree) == plaque, "%s: ↓ from the page's end: its plaque under it (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == rows[2], "%s: ↑ from the plaque: the line last read (on %s)" % [size, _name(tree)])
	popup.queue_free()
	await _frames(tree, 2)


## A ledger line's companion (连续请教) on a page zone: → from the line reaches it, → again
## stays; ↓ from it goes on to the next line, or stops on the page's last line, never back up
## into its own line (the companion stands inside it).
func _test_companion(tree: SceneTree) -> void:
	var holder := VBoxContainer.new()
	holder.size = Vector2(420, 400)
	tree.root.add_child(holder)
	FocusZone.mark(holder)
	var row := _companion_row(holder, "请教基本拳脚")
	var beside := row.companions[0] as Button
	var next: Button = _button(holder, "Next")
	var last := _companion_row(holder, "请教基本剑法")
	var last_beside := last.companions[0] as Button
	await _frames(tree, 2)
	row.grab_focus()
	await _frames(tree, 40)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _frames(tree, 4)
	_check(beside.has_focus(), "→ from the line: its companion (on %s)" % _name(tree))
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(beside.has_focus(), "→ from the companion stays, not back into its line (on %s)" % _name(tree))
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(row.has_focus(), "← from the companion: its line (on %s)" % _name(tree))
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _frames(tree, 4)
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(next.has_focus(), "↓ from the companion: the next line, not back up into its own (on %s)" % _name(tree))
	last.grab_focus()
	await _frames(tree, 40)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	await _frames(tree, 4)
	_check(last_beside.has_focus(), "→ from the last line: its companion (on %s)" % _name(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(last_beside.has_focus(), "↓ from the last line's companion stays at the page's end (on %s)" % _name(tree))
	row.ledger = false
	_check(beside.focus_neighbor_right.is_empty(), "off paper its way on is let go")
	holder.queue_free()
	await _frames(tree, 2)


## A ledger line on paper with its companion (连续请教) as its own child, as 请教 has it.
func _companion_row(parent: Node, title: String) -> LedgerRow:
	var row := LedgerRow.new()
	row.title = title
	row.act = "请教一次"
	row.ledger = true
	parent.add_child(row)
	var beside := Button.new()
	beside.text = "连续请教"
	row.add_child(beside)
	row.companions = [beside]
	return row


## The master of the 武馆 in the world: 打听's answer at the paper's foot with the topic asked in
## view, a long question's 取消 in view, 给予's foot reached and left.
func _test_in_the_world(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("凌雪", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await _frames(tree, 4)
	session.set_process(false) # TEST-ONLY: nobody wanders while the player is placed
	var hud: SharedGameplayUI = session.shared_ui()
	var map: WorldMapController = MapPlaces.enter(session, MASTER_ZONE, MASTER_POINT)
	await _frames(tree, 2)
	var master: NpcRuntimeState = MapPlaces.npc_at(session, MASTER_POINT)
	_check(map != null and master != null, "the master in the 武馆")
	if map == null or master == null:
		session.queue_free()
		await _frames(tree, 2)
		return
	for item: StringName in [&"es2:obj/longsword", &"es2:obj/longsword", &"es2:obj/cloth", &"es2:obj/example/dumpling", &"es2:d/latemoon/obj/hankie", &"es2:d/city/npc/obj/deer_boot", &"es2:d/canyon/bamboo/obj/slipcase"]:
		map.give_new_item_to_player(item) # TEST-ONLY: a 给予 list longer than the paper
	map.runtime_player_body().global_position = map.runtime_body_for_character(master.character_id).global_position + Vector2(0, 40)
	await tree.physics_frame
	await tree.physics_frame
	hud.refresh_exploration()
	var panel: InteractionPanel = hud.interaction_panel
	for small: bool in [false, true]:
		tree.root.content_scale_factor = SMALL_SCALE if small else 1.0
		var size: String = "960×540" if small else "1280×720"
		await _frames(tree, 3)
		_check(hud.nearby.choose(master.character_id) and hud.interact() and hud.interaction_open(), "%s: his popup" % size)
		await _frames(tree, 30)
		var rows: Array[String] = []
		for row: Array in panel.shown():
			rows.append(row[0])
		_check(rows.has("打听") and rows.has("给予"), "%s: 打听 and 给予 on his bookmarks: %s" % [size, rows])
		if rows.has("打听"):
			await _ask(tree, hud, panel, size)
		await _question(tree, hud, panel, size)
		if rows.has("给予"):
			await _give(tree, hud, panel, size)
		hud.dismiss_current_panel()
		hud.dismiss_current_panel()
		await _frames(tree, 4)
	tree.root.content_scale_factor = 1.0
	session.queue_free()
	await _frames(tree, 2)


func _ask(tree: SceneTree, hud: SharedGameplayUI, panel: InteractionPanel, size: String) -> void:
	FocusNav.give(panel.button_of("打听"))
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 30)
	var topic: Control = _owner(tree)
	var ask: Control = hud.ask.shown_panel()
	_check(ask != null and topic is Button and ask.is_ancestor_of(topic), "%s: 打听 opens on a topic (on %s)" % [size, _name(tree)])
	if ask == null or not topic is Button:
		return
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == topic, "%s: ↑ from the first topic stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 150)
	var answer: SharedUiAskPanel.AnswerScroll = hud.ask._ask_answer_scroll
	var said: DialogueText = hud.ask._ask_answer
	_check(hud.interaction_open() and hud.ask._ask_answer_box.visible and not said.text.is_empty(), "%s: the answer written on the paper: %s" % [size, said.text.left(20)])
	_check(answer.get_parent() == panel.foot_mount() and _shown(answer, panel.foot_mount()) > 0.99 and panel.foot_mount().modulate.a > 0.99, "%s: it stands at the paper's foot, whole (%s)" % [size, answer.get_parent().name])
	# TEST-ONLY: answers of exactly ANSWER_LINES lines and of two more, written in its place.
	var real: String = said.text
	var lines: PackedStringArray = []
	for line: int in SharedUiAskPanel.ANSWER_LINES:
		lines.append("第%d行" % line)
	said.text = "\n".join(lines)
	await _frames(tree, 6)
	var bar: VScrollBar = answer.scroll.get_v_scroll_bar()
	var whole: float = answer.size.y
	_check(said.line_count() == SharedUiAskPanel.ANSWER_LINES and bar.max_value - bar.page <= 1.0 and not bar.visible, "%s: an answer of %d lines shows whole, no bar (%.0f px over)" % [size, SharedUiAskPanel.ANSWER_LINES, bar.max_value - bar.page])
	lines.append_array(PackedStringArray(["多一行", "再多一行"]))
	said.text = "\n".join(lines)
	await _frames(tree, 6)
	_check(absf(answer.size.y - whole) <= 1.0 and bar.max_value - bar.page > 1.0, "%s: a longer one is %d lines tall and scrolls (%.0f, %d lines %.0f)" % [size, SharedUiAskPanel.ANSWER_LINES, answer.size.y, SharedUiAskPanel.ANSWER_LINES, whole])
	said.text = real
	await _frames(tree, 6)
	_check(answer.size.y <= whole + 1.0, "%s: at most %d lines tall (%.0f, %d lines %.0f)" % [size, SharedUiAskPanel.ANSWER_LINES, answer.size.y, SharedUiAskPanel.ANSWER_LINES, whole])
	_check(topic.has_focus() and _shown(topic, panel.page_area()) > 0.99, "%s: the topic asked keeps the focus and stays in view (%.2f)" % [size, _shown(topic, panel.page_area())])
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _frames(tree, 10)
	var next: Control = _owner(tree)
	_check(next != topic and ask.is_ancestor_of(next) and _shown(next, panel.page_area()) > 0.99 and hud.ask._ask_answer_box.is_visible_in_tree(), "%s: ↓ the next topic in view, the answer still shown (on %s)" % [size, _name(tree)])
	hud.dismiss_current_panel()
	await _frames(tree, 4)
	_check(answer.get_parent() == ask and answer.get_index() == ask.get_child_count() - 2, "%s: back from the paper the answer is under the topics again, before 告辞 (at %d of %d)" % [size, answer.get_index(), ask.get_child_count()])


func _question(tree: SceneTree, hud: SharedGameplayUI, panel: InteractionPanel, size: String) -> void:
	var lines: PackedStringArray = []
	for line: int in 20:
		lines.append("第%d行：这一问很长，按钮在纸的下面。" % line)
	hud.ask_first("\n".join(lines), "问", func() -> void: pass, func() -> bool: return true)
	await _frames(tree, 90)
	var cancel: Button = hud.confirm_prompt.cancel_button
	_check(hud.is_asking() and panel.page_shown() and cancel.has_focus(), "%s: a long question on the paper, on 取消 (on %s)" % [size, _name(tree)])
	_check(_shown(cancel, panel.page_area()) > 0.99, "%s: its 取消 in view (%.2f)" % [size, _shown(cancel, panel.page_area())])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(cancel.has_focus(), "%s: ↑ from 取消 stays on the page (on %s)" % [size, _name(tree)])
	hud.confirm_prompt.cancel_button.pressed.emit()
	await _frames(tree, 4)


func _give(tree: SceneTree, hud: SharedGameplayUI, panel: InteractionPanel, size: String) -> void:
	var mark: Button = panel.button_of("给予")
	FocusNav.give(mark)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 30)
	var give: GivePanel = hud.items.give_panel
	var first: Control = _owner(tree)
	_check(panel.current() == "给予" and first is LedgerRow and give.is_ancestor_of(first), "%s: 给予 on its first line (on %s)" % [size, _name(tree)])
	if not first is LedgerRow:
		return
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 4)
	_check(not give.confirm_button.disabled, "%s: A ticks the line, 确认给予 can be pressed" % size)
	var last: Control = first
	for step: int in 20:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
		if _owner(tree) == give.confirm_button or not give.is_ancestor_of(_owner(tree)):
			break
		last = _owner(tree)
	_check(_owner(tree) == give.confirm_button, "%s: ↓ past the last line reaches 确认给予 (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == give.confirm_button, "%s: → from 确认给予 stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == give.confirm_button, "%s: ← from 确认给予 stays (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(_owner(tree) == last, "%s: ↑ from 确认给予: the line read last (on %s)" % [size, _name(tree)])
	await _frames(tree, 40)
	_check(_shown(last, panel.page_area()) > 0.99, "%s: that line whole in view as it opens (%.2f)" % [size, _shown(last, panel.page_area())])
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(_owner(tree) == mark, "%s: ← from the line: 给予's own bookmark (on %s)" % [size, _name(tree)])
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(_owner(tree) == last, "%s: → back onto the line read (on %s)" % [size, _name(tree)])
	(first as LedgerRow).button_pressed = false # TEST-ONLY: nothing is given
	hud.dismiss_current_panel()
	await _frames(tree, 4)


## A popup alone at the frame's size, its bookmarks opening `pages` (label → content) as the
## layout does: the page into page_mount, its foot into foot_mount, the page shown, focused.
func _popup(tree: SceneTree, title: String, person: bool) -> InteractionPanel:
	var popup := InteractionPanel.new()
	popup.position = Vector2(40, 40)
	popup.size = Vector2(880, 480)
	tree.root.add_child(popup)
	popup.set_portrait(null)
	popup.set_subject(title, person)
	popup.show_look(true)
	return popup


func _open_pages(popup: InteractionPanel, pages: Dictionary[String, Control], feet: Dictionary) -> void:
	popup.chosen.connect(func(option: InteractionOption) -> void:
		var content: Control = pages.get(option.label)
		if content == null:
			return
		for child: Node in popup.page_mount().get_children():
			popup.page_mount().remove_child(child)
		for child: Node in popup.foot_mount().get_children():
			popup.foot_mount().remove_child(child)
		popup.page_mount().add_child(content)
		if feet.has(option.label):
			popup.foot_mount().add_child(feet[option.label] as Control)
		popup.show_page(option.label)
		FocusNav.give(FocusNav.first_focusable(content)))


func _options(labels: Array[String]) -> Array[InteractionOption]:
	var options: Array[InteractionOption] = []
	for label: String in labels:
		options.append(InteractionOption.new(label, Callable()))
	return options


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.name = text
	button.text = text
	button.custom_minimum_size = Vector2(160, 34)
	parent.add_child(button)
	return button


## How much of `control` shows inside `area` (0 to 1).
func _shown(control: Control, area: Control) -> float:
	if control == null or area == null or not control.is_visible_in_tree():
		return 0.0
	var rect: Rect2 = control.get_global_rect()
	if rect.get_area() <= 0.0:
		return 0.0
	return rect.intersection(area.get_global_rect()).get_area() / rect.get_area()


func _owner(tree: SceneTree) -> Control:
	return tree.root.gui_get_focus_owner()


func _name(tree: SceneTree) -> String:
	var owner: Control = _owner(tree)
	if owner == null:
		return "none"
	var label: String = (owner as Button).text if owner is Button else ""
	return "%s「%s」" % [owner.name, label]


func _press(tree: SceneTree, button: JoyButton) -> void:
	var owner: Control = _owner(tree)
	if button == JOY_BUTTON_A and owner is InteractionPanel.Bookmark and NEVER_PRESS.has((owner as InteractionPanel.Bookmark).label):
		_check(false, "A was about to press %s: not pressed" % (owner as InteractionPanel.Bookmark).label)
		return
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(tree, 1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(tree, 3)


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
