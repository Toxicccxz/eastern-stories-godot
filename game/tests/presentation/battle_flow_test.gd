extends RefCounted

## The live panel drives a real encounter. Opening a log, changing the preferred
## tactics, and switching control modes must never themselves order an attack.
var _assertions: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var turns: bool = BattlePace.manual_turns
	var pace: int = BattlePace.speed
	var opening: int = BattlePace.opening
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 23, "count": 5}],
		"allies": [{"family": "family.fonxan_north", "level": 22, "count": 2}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		await _exercise(tree, ui)
	await lab.close()
	_check(BattlePace.speed == pace, "the temporary speed ended with this fight")
	await _bide(tree)
	await _settles(tree)
	await _rests_from_the_press(tree)
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	BattlePace.speed = pace
	return {"assertions": _assertions, "failures": _failures}


func _exercise(tree: SceneTree, ui: BattlePresentationController) -> void:
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var panel: BattleActionPanel = ui.action_panel
	var bar: BattleFlowBar = ui.flow_bar
	_check(ui.awaits_move() and bar.shown and panel.flow_button.visible, "the opening waits for input")
	await _translated_layout(tree, ui)
	_check(bar._picks.size() == 8 and bar._ids[0] == ui.current_projection().player_id, "the real eight-fighter order, player first")
	_check(not bar._hold_chip.visible and not ui.current_projection().hold_offered, "no 蓄势 for a school that holds nothing")
	var initial: StringName = ui.current_projection().focused_target_id
	for i: int in bar._picks.size():
		if not bar._picks[i].disabled and bar._ids[i] != initial:
			bar._picks[i].pressed.emit()
			break
	ui.refresh_projection()
	_check(ui.current_projection().focused_target_id != initial, "an enemy portrait changes the target")
	var stance: int = ui.current_projection().stance
	var left: int = ui.current_projection().player_beats.remaining
	bar._strategies[CombatStance.Value.EVADE].pressed.emit()
	ui._speed_button.pressed.emit()
	_check(ui._flow.strategy == CombatStance.Value.EVADE and ui.current_projection().stance == stance and ui.current_projection().player_beats.remaining == left, "tactics are free and independent of stance")
	panel.flow_button.pressed.emit()
	_check(ui._flow.running and BattlePace.manual_turns, "the scheduler still requires a legal player order")
	ui.log_button.pressed.emit()
	for frame: int in 6:
		await tree.process_frame
	_check(ui.log_panel.visible and ui.current_projection().waiting and ui.current_projection().player_beats.remaining == left, "the log holds play")
	ui.log_panel.close_log()
	if panel.exert_menu.is_visible_in_tree():
		var popup: PopupMenu = panel.exert_menu.get_popup()
		popup.popup()
		ui._follow_flow()
		_check(ui._flow.waiting and not ui.awaits_move(), "an open exertion menu holds an automatic order")
		popup.hide()
	for frame: int in 90:
		await tree.process_frame
		if not ui._flow.waiting:
			break
	_check(not ui._flow.waiting and ui._flow.running, "a normal order was accepted")
	panel.flow_button.pressed.emit()
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	_check(ui.awaits_move() and not ui._flow.running and not ui._flow.takeover, "takeover at the next legal beat")
	ui._mode_button.pressed.emit()
	_check(ui._flow.manual and not ui._flow.running, "manual mode remains stopped")
	_check(not bar._strategy_label.visible and not bar._strategies[0].visible and not bar._cycle.visible, "step mode hides both the auto preferences and their caption")
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	ui._unhandled_input(key)
	_check(not ui._flow.waiting and not ui._flow.running, "a numbered command orders exactly one move")
	for frame: int in 360:
		await tree.process_frame
		if ui.awaits_move():
			break
	_check(ui.awaits_move() and not ui._flow.running and ui._flow.manual, "step mode asks again")


## 师娘线修补二 乙 (DECISIONS「师娘线修补二 · 乙」): a 鬼笠 disciple's bar carries 蓄势 (on from the
## start; a press costs nothing). 开战: 连战 holds the blade first, and when the held hand comes it
## stops under 蓄满 with the hand there to play; 继续 plays that round. In step mode there is no 蓄势.
func _bide(tree: SceneTree) -> void:
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.ghost_hat_ronin", "level": 40},
		"foes": [{"family": "family.celestial", "level": 30, "count": 1}],
		"seed": 5, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec)
	if started:
		lab.session.player_runtime().state.marks["学了待潮"] = 1
		started = lab.start_live()
	_check(started, lab.error)
	if not started:
		await lab.close()
		return
	var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
	for frame: int in 180:
		if ui.awaits_move():
			break
		await tree.process_frame
	var bar: BattleFlowBar = ui.flow_bar
	var panel: BattleActionPanel = ui.action_panel
	var chip: Button = bar._hold_chip
	var ready: String = bar.tr("{art}可用").format({"art": bar.tr("「待潮」")})
	_check((bar._reason.text + panel.strip_text.text).contains(ready), "连战 names the available move before the first beat: %s" % bar.strip_note)
	_check(ui.awaits_move() and ui.current_projection().hold_offered and panel.hold_button.visible, "a 鬼笠 disciple's opening: 按刀 is offered")
	_check(chip.is_visible_in_tree() and chip.button_pressed and ui._flow.holds and chip.text == chip.tr("蓄势", "连战") and chip.tooltip_text.contains(chip.tr("仅影响自动选招，切换不耗拍。")), "蓄势 stands on the bar, on, and its hint says it costs nothing")
	await _chip_fits(tree, ui)
	var left: int = ui.current_projection().player_beats.remaining
	chip.button_pressed = false
	chip.pressed.emit()
	_check(not ui._flow.holds and not chip.button_pressed and ui.current_projection().player_beats.remaining == left and not ui._flow.started, "a press turns it off: no beat spent, the fight not begun")
	chip.button_pressed = true
	chip.pressed.emit()
	_check(ui._flow.holds and chip.button_pressed, "and on again")
	# 开战: its first order is 按刀, never a perform.
	var coordinator: CombatEncounterCoordinator = lab.session.combat_encounter_coordinator()
	var force: int = lab.session.player_runtime().state.recovery.inner_force.current
	panel.flow_button.pressed.emit()
	for frame: int in 240:
		await tree.process_frame
		if not coordinator.read().hold_reason().is_empty():
			break
	_check(coordinator.read().hold_reason() == "已按刀" and coordinator.active_scheduler().player_tactics().events().is_empty(), "开战: 连战 holds the blade first, no perform (%s)" % coordinator.read().hold_reason())
	# Any other stop on the way (a foe's special, a heavy move) is passed with 继续.
	for frame: int in 3600:
		await tree.process_frame
		if not ui.current_projection().active or ui._flow.reason == &"full":
			break
		if not ui._flow.running and ui.awaits_move():
			panel.flow_button.pressed.emit()
	_check(ui.current_projection().active and ui._flow.reason == &"full" and not ui._flow.running, "the held hand came: 连战 stopped (reason %s)" % ui._flow.reason)
	for frame: int in 240:
		if ui.awaits_move():
			break
		await tree.process_frame
	var p: BattlePresentationProjection = ui.current_projection()
	_check(ui.awaits_move() and p.player_beats.earned.size() == 1 and p.player_beats.remaining == 3, "it waits with the hand there: three beats to play (%d)" % p.player_beats.remaining)
	_check(bar._stamp.text == bar.tr("蓄满") and (bar._reason.text + panel.strip_text.text).contains(bar.tr("按着的那一拍到了，这一回合怎么出由你定。")), "the stamp and the sentence say why: %s / %s%s" % [bar._stamp.text, bar._reason.text, panel.strip_text.text])
	_check(lab.session.player_runtime().state.recovery.inner_force.current >= force, "holding spent no inner force")
	var usable: bool = false
	for move: CombatActionDefinition in p.moves:
		usable = usable or (not p.locked_moves.has(move.action_id) and not p.unaffordable_moves.has(move.action_id))
	_check(usable and p.hold_reason.is_empty() and not panel.hold_button.disabled, "what it stopped for can be given: a move is lit, and 按刀 too")
	# 继续: that round is played with moves, no second hold in it.
	var round: int = p.round_number
	panel.flow_button.pressed.emit()
	var first: StringName = &""
	for frame: int in 600:
		await tree.process_frame
		var now: BattlePresentationProjection = ui.current_projection()
		if not now.active or now.round_number != round:
			break
		if now.player_beats != null and not now.player_beats.spent.is_empty():
			first = now.player_beats.spent[0]
			break
	_check(not first.is_empty() and first != CombatBeatRules.COST_HOLD, "继续: the first beat of the round the hand came to is a move, not a hold (%s)" % first)
	panel.flow_button.pressed.emit()
	for frame: int in 600:
		await tree.process_frame
		if ui.awaits_move() and not ui._flow.running:
			break
	ui._mode_button.pressed.emit()
	_check(ui._flow.manual and not chip.is_visible_in_tree(), "step mode: no 蓄势 (nothing is picked for the player)")
	ui._mode_button.pressed.emit()
	await lab.close()


## DECISIONS「画面停下，钮才变「继续」」: 连战 stops in the fight's time while the picture still tells
## the round. Till it rests the big button is 接管 — a press then sends nothing on — and 继续 after.
func _settles(tree: SceneTree) -> void:
	TestFeel.use()
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 26, "count": 3}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		var button: Button = ui.action_panel.flow_button
		for frame: int in 600:
			if ui.awaits_move():
				break
			await tree.process_frame
		_check(ui.awaits_move() and button.text == button.tr("开战"), "the opening over, the button is 开战: %s" % button.text)
		button.pressed.emit()
		var early: Array[String] = []
		var over_picture: int = 0
		var pressed_at: StringName = &""
		var kept: bool = true
		var stops: int = 0
		for frame: int in 3600:
			await tree.process_frame
			if not ui.current_projection().active or stops == 3:
				break
			if ui._flow.running:
				kept = kept and pressed_at.is_empty()
				continue
			if ui._telling():
				over_picture += 1
				if button.text != button.tr("接管"):
					early.append("%s: %s" % [ui._flow.reason, button.text])
				elif pressed_at.is_empty() and not button.disabled:
					# 接管 over the picture: stopped already, stopped it stays.
					pressed_at = ui._flow.reason
					button.pressed.emit()
					_check(not ui._flow.running and button.disabled and button.text == button.tr("接管") and ui._flow.reason == pressed_at, "接管 over the picture sends nothing on, and rests (%s)" % pressed_at)
			elif ui.awaits_move() and button.text == button.tr("继续"):
				_check(not button.disabled, "the picture at rest: 继续 can be pressed")
				stops += 1
				pressed_at = &""
				button.pressed.emit()
				_check(ui._flow.running and button.text == button.tr("接管"), "继续 goes on")
		_check(over_picture > 30 and early.is_empty(), "接管 as long as the picture tells the round (%d frames): %s" % [over_picture, early.slice(0, 3)])
		_check(stops == 3 and kept, "three stops, each waiting at 继续 till pressed: %d" % stops)
	await lab.close()
	TestFeel.restore()


## 接管 pressed while 连战 is on its way: the button rests from the press on, and is 继续 a moment after the
## picture is still. A fight that ends under 连战 leaves none of it to the next, which opens on 开战.
func _rests_from_the_press(tree: SceneTree) -> void:
	TestFeel.use()
	var lab := BattleLabFight.new(tree)
	var spec: Dictionary = {
		"player": {"family": "family.fonxan", "level": 32},
		"foes": [{"family": "family.celestial", "level": 26, "count": 3}],
		"seed": 17, "place": "choyin.taolin",
	}
	var started: bool = await lab.setup(spec) and lab.start_live()
	_check(started, lab.error)
	if started:
		var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		var button: Button = ui.action_panel.flow_button
		await _until(tree, 600, func() -> bool: return ui.awaits_move())
		button.pressed.emit()
		await _until(tree, 120, func() -> bool: return ui._flow.running and not ui._flow.waiting)
		_check(ui._flow.running and button.text == button.tr("接管") and not button.disabled, "连战 on its way: %s" % button.text)
		button.pressed.emit()
		_check(button.disabled and button.text == button.tr("接管"), "接管 pressed: the button rests at once")
		var lit: Array[String] = []
		var still: float = 0.0
		for frame: int in 1800:
			await tree.process_frame
			if button.text == button.tr("继续") or not ui.current_projection().active:
				break
			if not button.disabled or button.text != button.tr("接管"):
				lit.append("frame %d: %s" % [frame, button.text])
			still = 0.0 if ui._flow.running or ui._telling() else still + tree.root.get_process_delta_time()
		_check(lit.is_empty() and button.text == button.tr("继续") and not button.disabled, "it rests till it is 继续: %s, %s" % [button.text, lit.slice(0, 3)])
		_check(still >= BattlePresentationController.SETTLE_SECONDS - 0.05 and still <= BattlePresentationController.SETTLE_SECONDS + 0.1, "a moment after the picture is still: %.2f s" % still)
		button.pressed.emit()
		await _until(tree, 120, func() -> bool: return ui._flow.running and not ui._flow.waiting)
		_check(ui._flow.running, "on its way again")
		button.pressed.emit()
		_check(lab.session.combat_encounter_coordinator().stop_where_it_stands(), "TEST-ONLY: the fight stopped there")
		await _until(tree, 600, func() -> bool: return not ui.current_projection().active)
		_check(await lab.setup(spec) and lab.start_live(), "another fight: %s" % lab.error)
		await _until(tree, 600, func() -> bool: return ui.awaits_move())
		_check(ui.awaits_move() and button.text == button.tr("开战") and not button.disabled, "it opens on 开战, to be pressed: %s" % button.text)
	await lab.close()
	TestFeel.restore()


func _until(tree: SceneTree, frames: int, done: Callable) -> void:
	for frame: int in frames:
		if bool(done.call()):
			return
		await tree.process_frame


## 蓄势 fits its word with both rims in every checked language, inside the screen, on the small
## canvas (in the one row) and the large.
func _chip_fits(tree: SceneTree, ui: BattlePresentationController) -> void:
	var language := LocalizationService.new()
	var previous: SafeAreaCapability = ui._safe._capability
	var screen := preload("res://tests/presentation/fake_safe_area_capability.gd").new()
	var chip: Button = ui.flow_bar._hold_chip
	var seen_small: Dictionary[bool, bool] = {}
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		for view: Rect2 in [Rect2(0, 0, 960, 540), Rect2(0, 0, 1440, 810)]:
			screen.metrics = SafeAreaMetrics.new(view, view)
			ui._safe.set_capability(screen)
			ui.refresh_projection()
			for i: int in 4:
				await tree.process_frame
			var room: Rect2 = screen.metrics.content_rect().grow(1)
			var ink: float = chip.get_theme_font("font").get_string_size(chip.text, HORIZONTAL_ALIGNMENT_LEFT, -1, chip.get_theme_font_size("font_size")).x
			var pad: float = chip.get_theme_stylebox("normal").get_minimum_size().x
			_check(chip.is_visible_in_tree() and ink + pad <= chip.size.x and room.encloses(chip.get_global_rect()), "%s: 蓄势 (%s) fits with its rims on %s" % [locale, chip.text, view.size])
			var word: String = chip.tr("蓄势", "连战")
			var hint: String = word + chip.tr("各偏好分别记住开关，抢攻默认关。开启后只在首拍按刀，应变会优先克招、打断或趁虚而入。蓄满时停下，点继续优先出重招。") + chip.tr("仅影响自动选招，切换不耗拍。")
			_check(chip.accessibility_name == word and chip.tooltip_text.replace("\n", "").replace(" ", "") == hint.replace(" ", ""), locale + ": its name and complete hint stay available even without the label")
			var reminder: StringName = ui._flow.reminder
			if ui.action_panel._compact:
				var brief: Label = ui.action_panel.strip_text
				var span: float = brief.get_theme_font("font").get_string_size(brief.text, HORIZONTAL_ALIGNMENT_LEFT, -1, brief.get_theme_font_size("font_size")).x
				_check(brief.text == chip.tr("「待潮」") and span <= brief.size.x + 0.5, locale + ": the compact stop fits the move name")
				# Exercise the same row with the usual opening / opponent sentence too.
				ui._flow.reminder = &""
				ui.refresh_projection()
				for i: int in 4:
					await tree.process_frame
				var tip := Label.new()
				tip.theme_type_variation = &"TooltipLabel"
				tip.text = chip.tooltip_text
				tree.root.add_child(tip)
				var extent: Vector2 = tip.get_combined_minimum_size() + chip.get_theme_stylebox("panel", &"TooltipPanel").get_minimum_size()
				_check(extent.x < room.size.x and extent.y + 16 < chip.get_global_rect().position.y, locale + ": the complete hint fits above the strip before the popup opens")
				tip.free()
				var row: HBoxContainer = ui.action_panel.strip_row
				_check(chip.get_parent() == row and row.get_global_rect().grow(1).encloses(chip.get_global_rect()) and room.encloses(ui.action_panel.manual_button.get_global_rect()), "%s: closed up it stands in the one row, and the row still fits" % locale)
				var words: Label = ui.action_panel.strip_text
				var line: float = words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
				_check(not words.text.is_empty() and line <= words.size.x + 0.5, "%s: the sentence at rest still stands whole beside it (%s: %d in %d, 蓄势 written: %s)" % [locale, words.text, int(line), int(words.size.x), bar_worded(ui)])
				seen_small[bar_worded(ui)] = true
				if not bar_worded(ui):
					var width: float = chip.size.x
					var bar: BattleFlowBar = ui.flow_bar
					for strategy: int in [CombatStance.Value.EVADE, CombatStance.Value.ATTACK, CombatStance.Value.GUARD]:
						bar._cycle.pressed.emit()
						await tree.process_frame
						var on: bool = strategy != CombatStance.Value.ATTACK
						var icon: Texture2D = chip.get_theme_icon(&"checked" if on else &"unchecked", &"CheckButton")
						_check(ui._flow.strategy == strategy and chip.button_pressed == on and bar._hold_icon() == icon and chip.size.x == width, "%s: the switch follows each preference without moving the row" % locale)
				ui._flow.reminder = reminder
			else:
				_check(chip.text == chip.tr("蓄势", "连战") and chip.get_parent() == ui.flow_bar, "%s: on the bar it is written whole" % locale)
	_check(seen_small.has(true), "closed up 蓄势 is written where the row has room")
	_check(seen_small.has(false), "and stands as a switch alone where the sentence needs the room (ru)")
	language.release()
	ui._safe.set_capability(previous)
	ui.refresh_projection()
	for i: int in 4:
		await tree.process_frame


static func bar_worded(ui: BattlePresentationController) -> bool:
	return not ui.flow_bar._hold_chip.text.is_empty()


## 720p and 1080p with large UI both leave a 960 x 540 logical canvas.
func _translated_layout(tree: SceneTree, ui: BattlePresentationController) -> void:
	var language := LocalizationService.new()
	var previous: SafeAreaCapability = ui._safe._capability
	var screen := preload("res://tests/presentation/fake_safe_area_capability.gd").new()
	var ring: BattleCounterRing = ui.action_panel.ring
	for locale: String in ["zh_CN", "en", "ru"]:
		language.apply(locale)
		_check(language.active_code() == locale, locale + " loaded")
		# 960 x 540 twice: a window that small (touch-sized controls), and the desktop's 1280 x 720
		# drawn at 界面缩放 4/3 (mouse-sized: the one the scene's share is measured on).
		for sized: Array in [[Rect2(0, 0, 960, 540), 1.0], [Rect2(0, 0, 960, 540), 4.0 / 3.0], [Rect2(0, 0, 1440, 810), 1.0]]:
			var view: Rect2 = sized[0]
			screen.metrics = SafeAreaMetrics.new(view, view, false, false, sized[1])
			ui._safe.set_capability(screen)
			ui.refresh_projection()
			for i: int in 4:
				await tree.process_frame
			# (A short screen's rows stand nearer its top and bottom edge than the shell's padding.)
			var room: Rect2 = ui._content_rect(screen.metrics).grow(1)
			_check_scene_share(ui, screen.metrics, locale)
			await _check_strip_line(tree, ui, locale)
			# Closed up 连战选招 is one button in the strip's row; else the bar's three.
			var buttons: Array[Button] = [ui._mode_button, ui._speed_button, ui.action_panel.flow_button]
			if ui.action_panel._compact:
				buttons.append(ui.flow_bar._cycle)
			else:
				buttons.append_array(ui.flow_bar._strategies)
			_check_groups(ui, room, locale)
			for button: Button in buttons:
				var font: Font = button.get_theme_font("font")
				var px: int = button.get_theme_font_size("font_size")
				var ink: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var pad: float = button.get_theme_stylebox("normal").get_minimum_size().x
				_check(button.is_visible_in_tree() and ink + pad <= button.size.x and room.encloses(button.get_global_rect()), "%s: %s fits with its rims on %s" % [locale, button.text, view.size])
			if ui.action_panel._compact:
				_check(not ring.is_visible_in_tree(), locale + ": closed up there is no counter ring (the move's card says it)")
			else:
				_check(room.encloses(ring.get_global_rect()) and ring._small_width(TranslationServer.translate("守势")) <= ring._seal_width, locale + " guard stance fits the counter seal")
			for tag: StringName in CombatMoveTags.ALL:
				_check(ring._small_width(CombatMoveTags.label(tag)) <= ring._seal_width, "%s: full %s tag" % [locale, tag])
			var foe: BattleParticipantCard = ui._panel_card(1)
			var mine: BattleParticipantCard = ui._panel_card(0)
			for label: Label in [mine._title, mine._secondary, mine._powers, foe._title, foe._intent]:
				_check(label.size.y >= label.get_line_height() * label.get_line_count(), "%s: banner has room for every line of %s on %s" % [locale, label.text, view.size])
			var edge: float = foe.stamps.position.x + foe.stamps.first_rect().end.x
			_check(edge < foe._content.position.x, "enemy seals clear the resource and intent rows")
			if ui.action_panel._compact:
				# The rightmost moves use all the room up to the seal. Try a full word even
				# when this fight's first move is still unread (？).
				foe.stamps.present(CombatMoveTags.label(CombatMoveTags.GUARD), 1)
				var seal: Rect2 = foe.stamps.get_global_transform() * foe.stamps.first_rect()
				var available: Rect2 = ui._move_card_room()
				_check(available.size.x >= BattleMoveCard.WIDTH and available.end.x < seal.position.x, "%s: a move's whole card fits clear of the opening seal (%s before %s)" % [locale, available, seal])
			var orders: Control = ui.action_panel._orders.get_parent()
			for button: Button in [ui.action_panel.yield_button, ui.action_panel.manual_button]:
				_check(not orders.is_ancestor_of(button) or orders.get_global_rect().grow(1).encloses(button.get_global_rect()), "%s: %s fits the order row on %s" % [locale, button.text, view.size])
	language.release()
	ui._safe.set_capability(previous)
	ui.refresh_projection()


func _check_groups(ui: BattlePresentationController, room: Rect2, locale: String) -> void:
	var bar: BattleFlowBar = ui.flow_bar
	var panel: BattleActionPanel = ui.action_panel
	var p: BattlePresentationProjection = ui.current_projection()
	if panel._compact:
		_check_one_row(ui, room, locale)
	else:
		var heading: Label = bar._strategy_label
		_check(bar.visible and not bar.lent() and bar._seal.get_parent() == bar and panel.strip_row.get_parent() == panel.decision_area and panel._left_word.get_index() == 0 and panel._left_word.visible, locale + ": the full layout keeps the bar a row of its own, the count before the slots")
		_check(heading.is_visible_in_tree() and heading.text == heading.tr("连战选招") + "\n" + heading.tr("不耗拍"), locale + ": free automatic move selection identified")
		_check(heading.size.y >= 2 * heading.get_line_height() and room.encloses(heading.get_global_rect()), locale + ": both lines of the auto caption fit")
		var reason: Label = bar._reason
		_check(reason.size.y >= reason.get_line_count() * reason.get_line_height() and reason.get_line_count() <= 2, "%s: opening instructions fit beside the eight portraits (%s at %d × %d px)" % [locale, reason.size, reason.get_line_count(), reason.get_line_height()])
	var price: int = p.beat_rules.cost_of_action(CombatBeatRules.COST_STANCE)
	for value: int in panel.stance_buttons:
		var stance: Button = panel.stance_buttons[value]
		var strategy: Button = bar._strategies[value]
		_check(strategy.text != stance.tr(stance.text) and strategy.focus_mode == Control.FOCUS_CLICK, locale + ": the automatic and physical options have distinct words and focus")
		_check(strategy.button_pressed == (value == ui._flow.strategy) and stance.button_pressed == (value == p.stance), locale + ": each group shows its own choice")
		var caption: Label = stance.get_node("Cost")
		var held: String = caption.tr("当前姿态") if panel._compact else caption.tr("当前")
		var expected: String = held if value == p.stance else caption.tr("耗%d拍") % price
		var ink: float = caption.get_theme_font("font").get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, caption.get_theme_font_size("font_size")).x
		if panel._compact:
			# Closed up (DECISIONS「小屏战斗排法」): the stance held is the lacquer one, the price lozenges.
			var pips: int = int(stance.get_meta(BattleActionPanel.PIPS, 0))
			_check(not caption.is_visible_in_tree() and caption.text == expected and pips == (0 if value == p.stance else price) and room.encloses(stance.get_global_rect()), "%s: closed up, stance %s shows its change price as %d lozenge(s)" % [locale, stance.text, pips])
		else:
			_check(caption.is_visible_in_tree() and caption.text == expected and ink <= caption.size.x and room.encloses(caption.get_global_rect()), "%s: stance caption '%s' fits and shows the current stance or actual change price" % [locale, caption.text])


## Closed up the strip is the one place that tells who means to kill: a line longer than its row
## ends in 「…」, also when it was told before the rows had their width (the opening's is).
func _check_strip_line(tree: SceneTree, ui: BattlePresentationController, locale: String) -> void:
	var label: RichTextLabel = ui._recent.get_child(0).get_node("Text")
	var told: String = tr("看起来%s（×%d）想杀死你！") % ["Абракадабра Тестовая", 5]
	var line: Array[BattleNarrationLine] = [BattleNarrationLine.new(told + told + told)]
	ui._present_recent(line)
	# As a line told before the first layout stands: whole, cut to no width.
	ui._recent_widths.fill(0.0)
	label.text = line[0].text
	for i: int in 3:
		await tree.process_frame
	var shown: String = label.get_parsed_text()
	var ink: float = label.get_theme_font("normal_font").get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("normal_font_size")).x
	_check(label.is_visible_in_tree() and shown.ends_with("…") and ink <= label.size.x + 0.5 and label.tooltip_text == line[0].text, "%s: the strip's line is cut to its row (%d in %d: %s), whole on hover" % [locale, int(ink), int(label.size.x), shown])
	ui._present_recent(ui._told)


## DECISIONS「小屏战斗场景过半」: on a short screen the scene has more than 55% of the height.
## The head is one line (the kill warning has none of its own: the title's hover keeps it), the
## rows stand SHORT_EDGE from the top and bottom edge, the slots' groove is lower. The full
## layout keeps the shell's padding and the warning pinned.
func _check_scene_share(ui: BattlePresentationController, metrics: SafeAreaMetrics, locale: String) -> void:
	var view: Rect2 = metrics.viewport_rect()
	var rows: Rect2 = ui._content.get_global_rect()
	var scene := ui._content.get_node("CardArea") as Control
	var warned: bool = not ui._warning.text.is_empty()
	_check(warned, locale + ": this fight has its kill warning")
	if not ui.action_panel._compact:
		_check(ui.target_hints.get_parent() == ui._tools and ui.target_hints.is_visible_in_tree(), locale + ": the full layout keeps the 换目标 hint under the tools")
		_check(rows.is_equal_approx(metrics.content_rect()) and ui._warning.is_visible_in_tree() == warned, "%s: the full layout keeps the shell's padding and the warning pinned" % locale)
		_check(is_equal_approx(ui.action_panel.chips.custom_minimum_size.y, BattleBeatChips.CHIP.y + BattleBeatChips.PAD.y * 2.0 + 2.0), locale + ": the full layout's groove as it was")
		return
	_check(not ui._warning.visible and ui._title.tooltip_text.contains(ui._warning.tooltip_text), locale + ": closed up the kill warning has no line of its own; the title's hover keeps it")
	if locale == "zh_CN":
		_check(ui.log_panel._text.get_parsed_text().contains(ui._warning.tooltip_text.get_slice("\n", 0)), "and the log opens with it")
	if metrics.touch_sized():
		_check(rows.is_equal_approx(metrics.content_rect()), locale + ": a touch-sized screen keeps the shell's padding")
		return
	var edge: float = BattlePresentationController.SHORT_EDGE
	_check(is_equal_approx(rows.position.y, view.position.y + edge) and is_equal_approx(rows.end.y, view.end.y - edge) and is_equal_approx(rows.position.x, metrics.content_rect().position.x) and is_equal_approx(rows.size.x, metrics.content_rect().size.x), "%s: closed up the rows stand %d from the top and bottom edge, the sides as they were: %s" % [locale, int(edge), rows])
	_check(ui._header.size.y <= BattlePresentationController.SHORT_TITLE_LINE and ui._title.get_minimum_size().y <= BattlePresentationController.SHORT_TITLE_LINE, "%s: the head is one line (%d high, the title asks %d)" % [locale, int(ui._header.size.y), int(ui._title.get_minimum_size().y)])
	_check(ui._title.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, locale + ": the title in no face under the body's")
	# Several foes: the 换目标 hint is not a second line under the tools (it held the head open).
	var slot: Control = ui._flank_slots[1]
	var foe: BattleParticipantCard = ui._panel_card(1)
	_check(not ui.target_hints.shown_hints().is_empty() and ui.target_hints.get_parent() == slot, locale + ": closed up the 换目标 hint stands in the other side's slot")
	_check(ui.target_hints.get_global_rect().position.y >= foe.get_global_rect().end.y and ui.target_hints.get_global_rect().end.y <= slot.get_global_rect().end.y + 0.5 and view.encloses(ui.target_hints.get_global_rect()) and ui.target_hints.get_line_count() == 1, "%s: under its panel, inside the scene, one line: %s under %s" % [locale, ui.target_hints.get_global_rect(), foe.get_global_rect()])
	_check(scene.size.y >= view.size.y * 0.55, "%s: the scene has %d of %d (%.1f%%)" % [locale, int(scene.size.y), int(view.size.y), scene.size.y * 100.0 / view.size.y])
	_check(ui.action_panel.get_global_rect().end.y <= view.end.y - edge + 0.5 and ui.action_panel.strip_row.size.y <= BattleBeatChips.COMPACT_CHIP.y + BattleBeatChips.COMPACT_PAD.y * 2.0 + 2.0, "%s: the panel inside the screen, its strip no higher than the slots' groove (%d)" % [locale, int(ui.action_panel.strip_row.size.y)])


## DECISIONS「战斗一排」: closed up the bar is no row of its own. Its stamp heads the strip's
## row, which runs the panel's whole width; the sentence at rest stands whole (the count and
## the turn order give it their room); 连战选招 is one button naming the preference held.
func _check_one_row(ui: BattlePresentationController, room: Rect2, locale: String) -> void:
	var bar: BattleFlowBar = ui.flow_bar
	var panel: BattleActionPanel = ui.action_panel
	var row: HBoxContainer = panel.strip_row
	_check(bar.shown and not bar.visible and bar.lent(), locale + ": closed up the bar is not a row of its own")
	_check(row.is_visible_in_tree() and row.get_parent() == panel._rows.get_parent() and row.get_global_rect().position.x <= panel.stance_column.get_global_rect().position.x + 1.0 and row.get_global_rect().end.x >= panel.flow_button.get_global_rect().end.x - 1.0, locale + ": the one row runs over the stances and the seal")
	_check(bar._seal.get_parent() == row and bar._seal.get_index() == 0 and bar._seal.is_visible_in_tree() and bar._stamp.get_minimum_size().x <= bar._seal.size.x, "%s: the stamp %s heads the row, whole" % [locale, bar._stamp.text])
	_check(panel.chips.get_index() < panel._left_word.get_index() and panel._left_word.get_index() < panel.strip_text.get_index(), locale + ": the slots, then the count, then the sentence")
	var words: Label = panel.strip_text
	var ink: float = words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
	_check(not words.text.is_empty() and ink <= words.size.x + 0.5, "%s: the sentence at rest stands whole (%s: %d in %d; count %s, order %s)" % [locale, words.text, int(ink), int(words.size.x), panel._left_word.visible, bar._order.visible])
	_check(words.get_theme_font_size("font_size") >= GameTheme.BODY_SIZE, locale + ": the sentence is not drawn small")
	var cycle: Button = bar._cycle
	_check(cycle.get_parent() == row and cycle.is_visible_in_tree() and cycle.text == bar._strategies[ui._flow.strategy].text and cycle.tooltip_text.begins_with(cycle.tr("连战选招")) and cycle.focus_mode == Control.FOCUS_CLICK, locale + ": one button names the automatic preference held, its hint says what it is")
	_check(not bar._strategy_label.is_visible_in_tree() and not bar._strategies[0].is_visible_in_tree() and not bar._reason.is_visible_in_tree(), locale + ": the three buttons, their caption and the bar's own line are not shown")
	for piece: Control in [bar._seal, panel.chips, cycle, panel.manual_button]:
		_check(room.encloses(piece.get_global_rect()) and row.get_global_rect().grow(1).encloses(piece.get_global_rect()), "%s: %s stands in the row" % [locale, piece.name])
	# A press takes the next preference, and costs nothing.
	var held: int = ui._flow.strategy
	var left: int = ui.current_projection().player_beats.remaining
	cycle.pressed.emit()
	_check(ui._flow.strategy == (held + 1) % 3 and cycle.text == bar._strategies[ui._flow.strategy].text and ui.current_projection().player_beats.remaining == left, locale + ": a press takes the next preference, no beat spent")
	ui._prefer(held)


func _check(ok: bool, message: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append(message)
