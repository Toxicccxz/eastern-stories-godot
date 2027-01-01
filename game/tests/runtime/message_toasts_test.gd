extends RefCounted

## The HUD's toasts at the bottom left (owner, 2026-10-06): a new message rises from
## below and pushes the older one up; past two, the oldest fades out upward (each read
## at least MIN_SHOWN_SECONDS first); they fade in order after a while. Lines that come
## while a panel that shows its own lines (打听, an NPC's panel) or a fight is open are
## not toasted; 背包 and the like let them through; 消息 keeps every line. Lifted by the
## dialogue box they keep below what hangs over them (_test_room()). Then the status
## card's bars and the toasts in a Snow session.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	await _test_component(tree)
	await _test_room(tree)
	await _test_hud(tree)
	return {"assertions": _count, "failures": _failures}


func _test_component(tree: SceneTree) -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	tree.root.add_child(host)
	var toasts := MessageToasts.new()
	host.add_child(toasts)
	toasts.set_process(false) # TEST-ONLY: the test drives the frames
	var area := Rect2(16, 16, 768, 568)
	toasts.place(area, 440, 3)
	var nodes: int = toasts.get_child_count()
	_check(nodes == MessageToasts.POOL and toasts.shown_texts().is_empty(), "a fixed pool, nothing shown")
	toasts.push("第一条")
	toasts.push("第二条", SharedGameplayUI.ALERT_COLOR, true)
	toasts.push("第三条")
	_check(toasts.latest_text() == "第三条" and toasts.shown_texts().is_empty(), "pushed messages wait for the next frames")
	toasts._process(0.01)
	_check(toasts.shown_texts() == ["第一条"], "one comes in at a time")
	var first: PanelContainer = _panel_of(toasts, "第一条")
	_check(first != null and first.modulate.a < 0.5, "it fades in")
	_frames(toasts, 0.05, 10) # 0.5 s: the second follows SPACING_SECONDS later
	_check(toasts.shown_texts() == ["第一条", "第二条"], "two show; the third waits: %s" % str(toasts.shown_texts()))
	_frames(toasts, 0.05, 10) # 1.0 s: the first not yet read long enough
	_check(toasts.shown_texts() == ["第一条", "第二条"], "the first stays MIN_SHOWN_SECONDS before it is pushed out")
	_frames(toasts, 0.05, 20) # 2.0 s
	_check(toasts.shown_texts() == ["第二条", "第三条"], "then the third pushes the first out: %s" % str(toasts.shown_texts()))
	var second: PanelContainer = _panel_of(toasts, "第二条")
	var third: PanelContainer = _panel_of(toasts, "第三条")
	_check(second != null and third != null and second.position.y + second.size.y <= third.position.y, "the older one stands above the newer")
	_check(third.position.y + third.size.y <= area.size.y - MessageToasts.RISE + 0.5, "the newest rests just above the bottom")
	_check(is_equal_approx(third.modulate.a, 1.0) or third.modulate.a > 0.95, "shown in full")
	_check((second.get_node("Row/Text") as Label).get_theme_color("font_color") == SharedGameplayUI.ALERT_COLOR, "an ES2 colour stays (HIR red)")
	_check((third.get_node("Row/Text") as Label).get_theme_color("font_color") == MessageToasts.PLAIN_TEXT, "a plain line stays plain")
	_check(first.visible == false or first.modulate.a < 0.05, "the first faded out")
	for panel: Node in toasts.get_children():
		if (panel as Control).visible:
			_check(Rect2(Vector2.ZERO, area.size).grow(0.5).encloses(Rect2((panel as Control).position, (panel as Control).size)), "every toast stays inside the area")
	toasts.push("一条很长的消息，" + "停留得也更久一些，".repeat(8))
	_frames(toasts, 0.25, 8) # the long one comes in
	_frames(toasts, 0.25, 20) # 7 s: 第二条 and 第三条 past their LINGER, oldest first
	_check(toasts.shown_texts().size() == 1 and toasts.shown_texts()[0].begins_with("一条很长的消息"), "they fade in order; the long one stays longer: %s" % str(toasts.shown_texts()))
	host.hide() # the HUD put away (paused)
	_frames(toasts, 0.25, 80)
	_check(toasts.shown_texts().size() == 1, "hidden, no time passes for them")
	host.show()
	_frames(toasts, 0.25, 80) # 20 s: past LINGER_MAX
	_check(toasts.shown_texts().is_empty(), "read messages fade out after a while")
	toasts.push("在面板里说的话")
	toasts.set_suppressed(true)
	_check(not toasts.visible and toasts.latest() == null, "a panel opens: the toasts go")
	toasts.push("面板打开时的一行")
	toasts._process(0.5)
	_check(toasts.latest() == null and toasts.shown_texts().is_empty(), "lines while a panel shows are not toasted")
	toasts.set_suppressed(false)
	for index: int in 6:
		toasts.push("第%d行" % index)
	_frames(toasts, 0.05, 40)
	_check(toasts.shown_texts() == ["第4行", "第5行"], "a burst keeps its last MAX_WAITING and ends on its last two: %s" % str(toasts.shown_texts()))
	_check(toasts.get_child_count() == nodes, "messages never add or free nodes")
	host.free()
	await tree.process_frame


## DECISIONS「左下角的消息让开别的字」: between the dialogue box that lifts the stack and what hangs over its
## column there is room for so much: the oldest go first, a message without room waits, and one that went
## before it could be read comes in again.
func _test_room(tree: SceneTree) -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	tree.root.add_child(host)
	var toasts := MessageToasts.new()
	host.add_child(toasts)
	toasts.set_process(false) # TEST-ONLY: the test drives the frames
	toasts.place(Rect2(16, 16, 768, 568), 440, 3)
	toasts.push("先来的一条")
	toasts.push("后来的一条")
	_frames(toasts, 0.05, 60) # 3 s: both read
	var line: float = _panel_of(toasts, "后来的一条").size.y
	var card := Rect2(16, 16, 400, 120)
	toasts.keep_under([card, Rect2(500, 16, 300, 400), Rect2()])
	_check(is_equal_approx(toasts.ceiling, 120.0 + MessageToasts.GAP), "under the card; what stands beside the column counts for nothing: %s" % toasts.ceiling)
	_frames(toasts, 0.05, 10)
	_check(toasts.shown_texts() == ["先来的一条", "后来的一条"], "room for both: both stay")
	var open: float = 568.0 - MessageToasts.RISE - toasts.ceiling
	toasts.lift = open - line * 1.5
	_frames(toasts, 0.05, 20)
	_check(toasts.shown_texts() == ["后来的一条"] and not toasts.has_waiting(), "room for one: the older goes, read already: %s" % str(toasts.shown_texts()))
	_check(toasts.standing_rect().position.y >= card.end.y and not toasts.standing_rect().intersects(card), "clear of the card: %s" % toasts.standing_rect())
	toasts.push("再来的一条")
	var highest: float = INF
	for index: int in 60:
		toasts._process(0.05)
		highest = minf(highest, toasts.standing_rect().position.y)
	_check(toasts.shown_texts() == ["再来的一条"], "a new one takes the place of the one before: %s" % str(toasts.shown_texts()))
	_check(highest >= card.end.y, "and that one does not rise over the card as it goes: %s" % highest)
	# Too tall for the room there is: it waits for the box to close.
	var long: String = "一条要占三行的消息，" + "字数多得一眼看不完，".repeat(6)
	toasts.push(long)
	_frames(toasts, 0.05, 60)
	_check(toasts.has_waiting() and toasts.shown_texts() == ["再来的一条"] and toasts.latest_text() == long, "no room for it: it waits: %s" % str(toasts.shown_texts()))
	toasts.lift = 0.0
	_frames(toasts, 0.05, 6) # 0.3 s: not read yet
	_check(toasts.shown_texts() == ["再来的一条", long], "the box closed: it comes in: %s" % str(toasts.shown_texts()))
	# The box opens again on it, with room for nothing: what was read is done with, what was not waits.
	toasts.lift = open - line * 0.5
	_frames(toasts, 0.05, 20)
	_check(toasts.shown_texts().is_empty() and toasts.has_waiting() and not toasts.standing_rect().has_area(), "no room at all: none stands: %s" % toasts.standing_rect())
	toasts.lift = 0.0
	_frames(toasts, 0.05, 40)
	_check(toasts.shown_texts() == [long] and not toasts.has_waiting(), "what was not read comes in again, what was does not: %s" % str(toasts.shown_texts()))
	# Without the box the newest always shows, however low the card reaches.
	toasts.keep_under([Rect2(16, 16, 400, 560)])
	toasts.push("挤不下也要看见")
	_frames(toasts, 0.05, 200)
	_check(toasts.shown_texts() == ["挤不下也要看见"], "a card down to the foot: the newest still shows: %s" % str(toasts.shown_texts()))
	_check(toasts.get_child_count() == MessageToasts.POOL, "measuring a message adds no node")
	host.free()
	await tree.process_frame


func _test_hud(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	for frame: int in range(5):
		await tree.process_frame
	var hud: SharedGameplayUI = session.shared_ui()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	hud.refresh_live_state()
	hud.refresh_exploration()
	_check(hud.player_name.text == player.facts.display_name and hud.world_title.text == tr(hud.location_name()), "the card's name and place")
	_check(hud.player_vitality.max_value == player.state.vitality.maximum and hud.player_vitality.value == player.state.vitality.current, "气's bar")
	_check(hud.player_essence.value == player.state.essence.current and hud.player_spirit.value == player.state.spirit.current, "精's and 神's bars")
	_check(hud.player_vitality_value.text == "%d/%d" % [player.state.vitality.current, player.state.vitality.effective], "气 current/effective")
	_check(not hud.player_vitality_text.visible, "no conditions line without a condition")
	var arrival: String = hud.log_lines().back()
	_check(arrival.begins_with("【") and hud.toasts().latest_text() == arrival.replace("\n", " "), "the room's text on arrival is a toast")
	hud.visible = false # TEST-ONLY: as a pause hides the HUD
	_check(not hud.toasts().is_visible_in_tree(), "the HUD hidden: the toasts count as hidden (their time stops)")
	hud.visible = true
	hud.append_log_lines(["一句场景里的话"])
	_check(hud.toasts().latest_text() == "一句场景里的话", "a scene line is a toast")
	await _test_portrait(tree, session)
	hud.open_inventory()
	await tree.process_frame
	_check(hud.inventory_is_open() and not hud.toasts().is_suppressed(), "背包 open: toasts still come (it shows no lines of its own)")
	hud.append_log_lines(["背包打开时的一句"])
	_check(hud.toasts().latest_text() == "背包打开时的一句", "a give's answer reads at once")
	hud.dismiss_current_panel()
	await tree.process_frame
	var form := VBoxContainer.new() # TEST-ONLY: an NPC's panel
	form.add_child(Label.new())
	hud._presentation_layout.holding.add_child(form)
	hud.open_business("测试", form, Callable())
	await tree.process_frame
	_check(hud.toasts().is_suppressed() and not hud.toasts().visible, "an NPC's panel open: no toasts")
	hud.append_log_lines(["对话框里的一句"])
	_check(hud.toasts().latest() == null and hud.log_lines().back() == "对话框里的一句", "a line while it shows stays in 消息 only")
	hud.dismiss_current_panel()
	for frame: int in range(3):
		await tree.process_frame
	hud.refresh_exploration()
	_check(not hud.toasts().is_suppressed(), "the panel closed: toasts again")
	hud.open_look()
	await tree.process_frame
	_check(not hud.toasts().is_suppressed(), "观察 lets toasts through too")
	hud.dismiss_current_panel()
	await tree.process_frame
	hud.show_combat_result("你赢了这场战斗。\n一行战斗描写")
	_check(hud.toasts().latest_text() == "你赢了这场战斗。" and hud.log_lines().back() == "你赢了这场战斗。\n一行战斗描写", "a fight's result: its first line as a toast, all of it in 消息")
	# Owner: neighbouring rooms of one name are one place, walking on into the next says
	# nothing new; any other room, and one of the name further off, is described.
	var outdoor: WorldMapController = session.world_map_of(&"snow.outdoor")
	for step: Array in [[&"snow.eroad1", true], [&"snow.eroad2", false], [&"snow.eroad3", true], [&"snow.eroad2", true], [&"snow.mstreet1", true], [&"snow.mstreet3", true], [&"snow.mstreet2", false]]:
		var before: String = hud.log_lines().back()
		_check(player.set_world_location(outdoor.location_for_zone(step[0])), "fixture: the player in %s" % step[0])
		hud.describe_arrival()
		var title: String = "【%s】" % GameContent.catalog().zone(step[0]).display_name
		if step[1]:
			_check(hud.log_lines().back() != before and hud.log_lines().back().begins_with(title), "%s is described" % step[0])
		else:
			_check(hud.log_lines().back() == before, "on into %s says nothing new" % step[0])
	# A distinct room of the name (the hall of 老松寨, its own map since the remap) is described
	# both ways.
	for zone_id: StringName in [&"oldpine.outdoor.keep_yard", &"oldpine.outdoor.keep_hall", &"oldpine.outdoor.keep_yard"]:
		var before: String = hud.log_lines().back()
		var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
		_check(map != null and player.set_world_location(map.location_for_zone(zone_id)), "fixture: the player in %s (on %s)" % [zone_id, MapPlaces.map_of(zone_id)])
		hud.describe_arrival()
		_check(hud.log_lines().back() != before and hud.log_lines().back().begins_with("【老松寨】"), "%s is described" % zone_id)
	var ledger := hud.combat_log
	_check(ledger.entries[-1].place == "老松寨" and ledger.entries[-1].tag == "行迹", "the log carries the room title separately")
	hud.append_log_lines(["【短句】[b]原文[/b]"], true)
	hud.open_messages()
	for frame: int in 6:
		await tree.process_frame
	var labels := ledger.find_children("Line", "RichTextLabel", true, false)
	_check(labels.size() == hud.log_lines().size() and not labels.is_empty(), "one typeset entry per record")
	var warning := hud.log_lines().find("【短句】[b]原文[/b]")
	_check(warning >= 0 and warning < labels.size(), "the warning is still in the ledger")
	if warning >= 0 and warning < labels.size():
		var body := labels[warning] as RichTextLabel
		_check(body.get_parsed_text() == "【短句】[b]原文[/b]" and body.get_theme_color("default_color") == MessageLedger.COLORS[ColoredLine.HIR], "literal punctuation and warning ink on paper: %s / %s" % [body.get_parsed_text(), body.get_theme_color("default_color")])
	var scroll := ledger.get_v_scroll_bar()
	_check(scroll.max_value > scroll.page and scroll.value + scroll.page >= scroll.max_value - 1, "opens at the latest entry")
	ledger.scroll_vertical = 12
	hud.append_log_lines(["后来的一句"])
	for frame: int in 3:
		await tree.process_frame
	_check(ledger.scroll_vertical == 12, "new messages do not move a reader looking back")
	hud.menu.close()
	_check(ledger.find_children("Line", "RichTextLabel", true, false).is_empty(), "closed ledger releases its rows")
	for i: int in SharedGameplayUI.MAX_LOG_LINES + 1:
		hud.append_log_lines(["line %d" % i], i == 1)
	_check(ledger.entries.size() == SharedGameplayUI.MAX_LOG_LINES and ledger.entries[0].line == "line 1" and ledger.entries[0].color == ColoredLine.HIR, "the 60-entry limit drops old text and styling together")
	hud.message_log.clear()
	_check(ledger.entries.is_empty(), "clear empties all records")
	session.free()
	await tree.process_frame


## At 720p two three-line messages reach the feet of the person on 查看.
func _test_portrait(tree: SceneTree, session: WorldSessionController) -> void:
	var before := tree.root.size
	tree.root.size = Vector2i(1280, 720)
	var hud := session.shared_ui()
	var stack := hud.toasts()
	var inn := session.active_map() as WorldMapController
	var waiter := MapPlaces.npc_at(session, &"snow.inn.main_floor.inn.waiter.1")
	_check(inn.place_player(&"snow.inn.main_floor", Vector2(0, -105)), "beside the waiter")
	for frame: int in 20:
		await tree.process_frame
	stack.clear()
	var lines: Array[String] = ["先来的" + "字".repeat(57), "后来的" + "字".repeat(57)]
	hud.append_log_lines(lines)
	_frames(stack, 0.05, 20)
	_check(stack.shown_texts() == lines and stack.standing_rect().has_area(), "two long messages at the foot")
	_check(waiter != null and hud.interact_with(waiter.character_id), "look at the waiter")
	await tree.process_frame
	hud.append_log_lines(["查看时又来的一句"])
	stack._process(30.0)
	_check(hud.interaction_panel.portrait() != null and not stack.standing_rect().has_area(), "nothing covers the portrait")
	hud.dismiss_current_panel()
	_check(stack.visible and stack.shown_texts() == lines and stack.has_waiting(), "both messages resume with the new one in line")
	_frames(stack, 0.25, 32)
	_check(stack.shown_texts().has("查看时又来的一句"), "the queued line is shown after 查看")
	stack.clear()
	tree.root.size = before
	await tree.process_frame


func _panel_of(toasts: MessageToasts, text: String) -> PanelContainer:
	for node: Node in toasts.get_children():
		var panel := node as PanelContainer
		if panel != null and panel.visible and (panel.get_node("Row/Text") as Label).text == text:
			return panel
	return null


func _frames(toasts: MessageToasts, delta: float, count: int) -> void:
	for index: int in count:
		toasts._process(delta)


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
