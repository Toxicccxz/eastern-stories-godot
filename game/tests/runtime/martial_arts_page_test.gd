extends RefCounted

## Offense/defense routes, PR B, in a running Snow session: the character panel's
## 武学 page drives enable.c, selflearn.c and study.c through its buttons, exercise.c and
## practice.c through a plate a line (DECISIONS「一行一块牌」; one step of either is asked of
## PlayerMartialArts here), anywhere outside a fight; 柳淳风 teaches force, 封山派内功, 封山剑法
## and 基本招架 with valid_learn()'s own refusals; the state survives Save/Continue.
## The page's own 激发 and the arts' own rule for the hands are what is pinned here, so the lessons
## are taken as ES2 gives them (TestTeaching: nothing put to use by itself, no hand lent); what a
## teacher's lesson does in the game is lessons_as_told_test's.
## TEST-ONLY fixtures, each marked where used: gin/sen refills between lessons,
## combat experience to learn past level 2, force skill 5 and max_force 49 (an hour
## of exercise), the silk jacket and the old book put into the pack.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _player: WorldPlayerRuntimeState
var _state: CharacterState
var _hud: SharedGameplayUI
var _page: MartialArtsPage
var _school: TeacherService


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var teaching: Array[bool] = TestTeaching.use(true, false, false, true)
	_session = Work.create_session(tree)
	await tree.process_frame
	await _to_snow(tree)
	_player = _session.player_runtime()
	_state = _player.state
	_hud = _session.shared_ui()
	_page = _hud.martial_arts_page()
	_test_page_opens()
	await _test_force_route(tree)
	await _test_sword_route(tree)
	_test_self_learn_and_study()
	_test_looks()
	_test_activation()
	_test_availability()
	# Continue is ES2's login: race/human.c adds max_force 50 / 4 to max kee. With that
	# applied first, the round trip is exact.
	CharacterDerivedValues.refresh_human_player_maxima(_state, _player.facts.age)
	_check(_state.vitality.maximum == 112, "the max kee a Continue gives: %d" % _state.vitality.maximum)
	var snapshot: GameSaveSnapshot = Work.capture(_session)
	var probe := Work.new()
	await probe.round_trip(tree, _session, snapshot, "routes B")
	_check(probe._failures.is_empty(), "Save/Continue keeps skills, mappings and internal power exactly: %s" % [probe._failures])
	_test_a_master_gone()
	_test_somebody_met()
	_session.free()
	await tree.process_frame
	TestTeaching.restore(teaching)
	return {"assertions": _count, "failures": _failures}


## The HUD's 菜单 button (the menu on 角色), then the 武学 tab.
func _test_page_opens() -> void:
	var layout: SharedGameplayLayout = _hud._presentation_layout
	layout.menu_button.pressed.emit()
	_check(_hud.menu.is_presented() and _hud.character_sheet.is_visible_in_tree() and not _page.is_visible_in_tree(), "菜单 opens on the 角色 page")
	_hud.menu.tab_buttons[GameMenu.Tab.MARTIAL_ARTS].pressed.emit()
	_check(_page.is_visible_in_tree() and not _hud.character_sheet.is_visible_in_tree(), "the 武学 tab shows the page")
	_check(_page.force_text.text == "内力 0 / 0", "the page shows internal power: " + _page.force_text.text)
	var sitting: MartialPlate = TestArts.sitting(_page)
	_check(TestArts.dark(sitting) and sitting.note.text == "先向师父学一门内功心法，激发了才能打坐。" and not TestArts.sitting(_page, TrainingRun.Kind.EXERCISE, true).visible, "打坐's plate says what it wants before anything is pressed: " + TestArts.words(sitting))
	_session.martial_arts().exercise(30)
	_check(_last() == ["你必须先用 enable 选择你要用的内功心法。"], "exercise.c without an enabled force")
	_check(_hud.log_lines().back() == "你必须先用 enable 选择你要用的内功心法。", "the line reaches the log")
	_hud.dismiss_current_panel()


## Apprentice, learn force and 封山派内功, enable it (force empties), exercise.
func _test_force_route(tree: SceneTree) -> void:
	# The 武馆 hall is on the school compound's own map since the remap.
	var map: WorldMapController = _visit(&"snow.schoolhall", &"snow.schoolhall.master.1")
	_check(map != null, "in the hall")
	await tree.physics_frame
	_school = map.service(&"snow.school_compound.schoolhall.master") as TeacherService
	_school.request_apprentice()
	_check(_state.family.family_id == &"family.fonxan", "apprenticed to 柳淳风")
	_state.progression.combat_experience = 1000 # TEST-ONLY: lessons past level 2.
	_check(_learn_to(&"force", 1) and _learn_to(&"fonxanforce", 1), "learn.c: force and 封山派内功 from 柳淳风")
	_state.recovery.inner_force.current = 5 # TEST-ONLY: some force to lose.
	_hud.open_martial_arts()
	_check(_page.buttons.has("enable:force:fonxanforce") and not TestArts.practice(_page, &"fonxanforce").visible, "激发封山派内功 offered, nothing to practise yet")
	_page.buttons["enable:force:fonxanforce"].pressed.emit()
	_check(not is_instance_valid(_page.chart_view._activation), "the feel off: even a successful activation draws no trail")
	_check(_state.skills.mapped_skill(&"force") == &"fonxanforce" and _state.recovery.inner_force.current == 0, "enable force fonxanforce empties force")
	_check(_last() == ["Ok.", "你改用另一种内功，内力必须重新锻炼。"], "enable.c's lines " + str(_last()))
	_check(not _page.buttons.has("enable:force:fonxanforce") and _page.buttons.has("disable:force"), "the enabled skill is not offered again (it would empty force)")
	_check(_page.chart.entry("skill:fonxanforce").mapped_uses == [&"force"] and _page.chart_view.node("skill:fonxanforce") != null, "the 武学谱 marks the enabled skill")
	var never: MartialPlate = TestArts.practice(_page, &"fonxanforce")
	_check(never.visible and not never.has_plate() and never.note.text == "封山派内功只能用学的，或是从运用中增加熟练度。", "a skill that is never practised has its own line and no plate: " + TestArts.words(never))
	_session.martial_arts().practice(&"force")
	_check(_last() == ["封山派内功只能用学的，或是从运用中增加熟练度。"], "fonxanforce.c refuses practice")
	@warning_ignore("integer_division")
	var gain: int = 30 * (_state.skills.raw_level(&"force") + _state.attributes.constitution) / 300
	var kee: int = _state.vitality.current
	_session.martial_arts().exercise(30)
	_check(_last()[0] == "你坐下来运气用功，一股内息开始在体内流动。" and _state.vitality.current == kee - 30, "exercise 30 kee")
	_check(_state.recovery.inner_force.current == gain or _last().size() == 2, "gain kee * (force + con) / 300 = %d" % gain)
	# TEST-ONLY: an hour of exercise (run_with_max_force.gd does this for a playtest),
	# and force 5, without which max_force stops at (5 + query_skill(force) / 5) * 10.
	_state.skills.set_raw_level(&"force", 5)
	_state.recovery.inner_force.maximum = 49
	_state.recovery.inner_force.current = 98
	_heal()
	var sitting: MartialPlate = TestArts.sitting(_page)
	_check(TestArts.lit(sitting) and sitting.plate.text == "打坐到 50" and not sitting.time.visible and sitting.note.text == "到 50 是瓶颈，再往上先提高基本内功", "one sitting short of the bottleneck, no rest on the way: " + TestArts.words(sitting))
	_check(TestArts.press(sitting) and _last()[0].begins_with("你打坐 1 次：") and _last().has("你的内力增强了！") and _state.recovery.inner_force.maximum == 50, "max_force 50 " + str(_last()))
	_check(_page.force_text.text == "内力 50 / 50" and _page.feedback.text == "\n".join(_last()), "the page follows: " + _page.force_text.text)
	_check(TestArts.dark(sitting) and sitting.plate.text == "打坐" and sitting.note.text == "最大内力已到瓶颈（50），先提高基本内功", "and there is no more to be had: " + TestArts.words(sitting))
	_hud.dismiss_current_panel()
	await tree.physics_frame


## 封山剑法: valid_learn()'s refusals, the 竹剑, learn, enable for sword and parry, practise.
func _test_sword_route(tree: SceneTree) -> void:
	_state.recovery.inner_force.maximum = 49
	_heal()
	_school.request_learn(&"fonxansword")
	_check(_school.last_lines == ["你的内力不够，没有办法练封山剑法。"], "learn.c prints valid_learn()'s line (the last notify_fail wins): " + str(_school.last_lines))
	_state.recovery.inner_force.maximum = 50
	_school.request_learn(&"fonxansword")
	_check(_school.last_lines == ["你必须先找一把剑才能练剑法。"], "no sword in hand: " + str(_school.last_lines))
	var map: WorldMapController = _session.active_map() as WorldMapController
	var sword: StringName = ItemSpawnDefinition.item_instance_id(_session.item_id_allocator().scope, &"snow.weapon_storage.bamboo_sword.1")
	map = _visit(&"snow.weapon_storage", &"snow.weapon_storage.bamboo_sword.1")
	_check(map != null and map.select_floor_item(sword) and map.take_selected_floor_item() == FloorItemPickup.Outcome.TAKEN, "the 竹剑 taken")
	_check(_session.wield_player_item(sword) != null and _state.equipment.primary_weapon() != null, "the 竹剑 wielded")
	_check(_visit(&"snow.schoolhall", &"snow.schoolhall.master.1") == map, "back in the hall")
	await tree.physics_frame
	_check(_learn_to(&"sword", 2) and _learn_to(&"fonxansword", 1), "基本剑法 and 封山剑法 learnt with the 竹剑")
	_state.marks["学了听雨"] = 1 # TEST-ONLY
	_hud.open_martial_arts()
	_page._choose("perform:fonxansword:rainpress")
	_check(_page.reminder_button.visible and _page.reminder_button.button_pressed, "听雨 has a reminder by default")
	_page.reminder_button.button_pressed = false
	_check(CombatArtReminder.muted.has(&"rainpress"), "the card mutes its own move")
	_page.reminder_button.button_pressed = true
	_state.marks.erase("学了听雨")
	_check(_page.buttons.has("enable:sword:fonxansword") and _page.buttons.has("enable:force:fonxanforce") == false, "激发封山剑法 for sword")
	_page.buttons["enable:sword:fonxansword"].grab_focus()
	_page.buttons["enable:sword:fonxansword"].pressed.emit()
	var focused: Control = _page.get_viewport().gui_get_focus_owner()
	_check(focused != null and focused == _page.buttons.get("disable:sword"), "focus moves to 停用 after 激发 (the button is rebuilt)")
	@warning_ignore("integer_division")
	var effective: int = _state.skills.raw_level(&"sword") / 2 + _state.skills.raw_level(&"fonxansword")
	_check(_page.use_text(&"sword").get_slice("\n", 0) == "剑法：封山剑法 · 有效等级 %d" % effective, "enable.c's list: " + _page.use_text(&"sword"))
	_check(_state.recovery.inner_force.current == 50, "enabling a sword skill keeps force")
	_check(_page.buttons.has("enable:parry:fonxansword"), "封山剑法 can be enabled for parry too")
	_page.buttons["enable:parry:fonxansword"].pressed.emit()
	_check(_last() == ["你连「基本招架」都没学会，更别提封山剑法了。"], "parry needs 基本招架: " + str(_last()))
	_hud.dismiss_current_panel()
	_check(_learn_to(&"parry", 1), "基本招架 learnt")
	_hud.open_martial_arts()
	_page.buttons["enable:parry:fonxansword"].pressed.emit()
	_check(_state.skills.mapped_skill(&"parry") == &"fonxansword" and _page.use_text(&"parry").begins_with("招架：封山剑法"), "封山剑法 enabled for parry")
	_heal()
	var kee: int = _state.vitality.current
	_session.martial_arts().practice(&"sword")
	_check(_last().slice(0, 1) == ["你按著所学练了一遍封山剑法。"] and _last().back() == "你的封山剑法进步了！", "practice sword: " + str(_last()))
	_check(_state.vitality.current == kee - 30 and _state.recovery.inner_force.current == 47, "practice spends 30 kee and 3 force")
	_check(_hud.combat_log.entries[-1].color == ColoredLine.HIY, "practice.c's line in HIY")
	_session.martial_arts().practice(&"parry")
	_check(_last().back() == "你的封山剑法进步了！", "practising parry practises 封山剑法 too")
	# The page's own plate, whole levels only (TEST-ONLY: 基本剑法 over it, one practice short).
	var stands: int = _state.skills.raw_level(&"fonxansword")
	_state.skills.set_raw_level(&"sword", stands + 1)
	_state.skills.set_learned_progress(&"fonxansword", (stands + 1) * (stands + 1))
	_heal()
	var practice: MartialPlate = TestArts.practice(_page, &"fonxansword")
	_check(TestArts.lit(practice) and practice.plate.text == "练到 %d 级" % (stands + 1) and practice.note.text == "练习可练到 %d 级（基本剑法的等级）" % (stands + 1), "one plate for both its uses: " + TestArts.words(practice))
	_check(TestArts.press(practice) and _state.skills.raw_level(&"fonxansword") == stands + 1 and _last()[0].begins_with("你练习封山剑法 1 次："), "pressed, it is that high: %s" % [_last()])
	_check(TestArts.dark(practice) and practice.plate.text == "练习" and practice.note.text == "练习越不过基本剑法：基本剑法先往上，它才练得动", "as high as 基本剑法: dark, and why: " + TestArts.words(practice))
	_state.skills.set_raw_level(&"sword", 2)
	_state.skills.set_raw_level(&"fonxansword", stands)
	# A jacket with armor_prop/dodge 6 (柳淳风's 丝绸马褂): the effective level in HIC.
	_add_item(&"test:silk_cloth", &"es2:daemon/class/swordsman/silk_cloth") # TEST-ONLY
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		if _player.armor.is_worn(row.item_instance_id):
			_session.remove_player_item(row.item_instance_id)
	_session.wear_player_item(&"test:silk_cloth")
	_check(_player.armor.is_worn(&"test:silk_cloth"), "the jacket worn")
	_page.refresh()
	var cyan: String = "[color=#%s]6[/color]" % SharedGameplayUI.ES2_COLORS[ColoredLine.HIC].to_html(false)
	_check(_page.use_text(&"dodge") == "轻功：无 · 有效等级 %s" % cyan, "apply/dodge counts, in HIC: " + _page.use_text(&"dodge"))
	_hud.dismiss_current_panel()


func _test_self_learn_and_study() -> void:
	_hud.open_martial_arts()
	_check(_page.buttons.has("self_learn:sword") and _page.buttons.has("self_learn:force") and not _page.buttons.has("self_learn:fonxansword"), "自学 for selflearn.c's basic skills")
	_page.buttons["self_learn:sword"].pressed.emit()
	_check(_last() == ["你得有「基本剑法」的入门知识才行：要到 40 级才能自学。"], "selflearn.c needs level 40, and the line says so")
	_check(not _page.study_row.visible, "no book, no 研读")
	_hud.dismiss_current_panel()
	_add_item(&"test:old_book", &"es2:obj/old_book") # TEST-ONLY: the scavenger's book
	_hud.open_martial_arts()
	var compact: bool = _page.compact()
	_page.set_compact(true)
	_check(_page.study_row.visible and _page.buttons["study:test:old_book"].text == "研读旧书", "研读旧书 offered")
	_page.buttons["study:test:old_book"].pressed.emit()
	_check(_last() == ["你是个文盲，先学学读书识字吧。"], "study.c needs literate")
	_check(not _page.card.visible and _page.feedback.is_visible_in_tree() and _page.feedback.text == _last().back(), "studying from the tree shows why the book could not be read")
	_hud.dismiss_current_panel()
	_check(_learn_to(&"literate", 1), "读书识字 from 柳淳风")
	_hud.open_martial_arts()
	_page.set_compact(true)
	_state.skills.set_raw_level(&"force", 9) # TEST-ONLY: just below the book's 10
	var sen: int = _state.spirit.current
	var spent: int = _state.progression.potential_spent
	_page.buttons["study:test:old_book"].pressed.emit()
	_check(_last().back() == "你研读有关基本内功的技巧，似乎有点心得。" and _state.spirit.current < sen and _state.progression.potential_spent == spent, "study.c spends sen, not potential: " + str(_last()))
	_check(not _page.card.visible and _page.feedback.is_visible_in_tree() and _page.feedback.text.contains(_last().back()), "the book's result shows when the card is hidden")
	_state.skills.set_raw_level(&"force", 11)
	_page.set_compact(false)
	_page.buttons["study:test:old_book"].pressed.emit()
	_check(_last() == ["你研读了一会儿，但是发现上面所说的对你而言都太浅了，没有学到任何东西。"], "the book teaches to 10")
	_check(_page.feedback.is_visible_in_tree() and _page.feedback.text == _last().back(), "wide: the latest refusal is by the book")
	_state.recovery.inner_force.current = 90 # TEST-ONLY: one sitting fills it, with no rest
	_heal()
	_check(TestArts.press(TestArts.sitting(_page, TrainingRun.Kind.EXERCISE, true)), "内力 is put by from the card: " + TestArts.words(_page.fillings[TrainingRun.Kind.EXERCISE]))
	var told: String = "\n".join(_last())
	_check(told.begins_with("你打坐 ") and _page.card.is_ancestor_of(_page.progress) and _page.progress.is_visible_in_tree() and _page.progress.status.text == told and not _page.feedback.visible, "wide: the next training's result is on the card, under its plate and nowhere else: " + _page.progress.status.text)
	var cap: String = _page.chosen
	_page._choose(_page.chart.entries().filter(func(item: MartialChart.Entry) -> bool: return item.key != cap)[0].key)
	_check(_page.chosen != cap and not _page.progress.visible and not _page.feedback.visible, "another entry's card does not repeat it")
	_page.refresh()
	_check(not _page.feedback.visible, "nor once the page is filled anew")
	_page._choose(cap)
	_check(not _page.progress.visible and _page.card.is_ancestor_of(_page.feedback) and _page.feedback.is_visible_in_tree() and _page.feedback.text == told, "its own has it still")
	_hud.dismiss_current_panel()
	_hud.open_martial_arts()
	_check(_page.chosen == cap and not _page.progress.visible and not _page.feedback.visible, "opened again, the page repeats nothing of before")
	_page.set_compact(compact)
	_state.skills.set_raw_level(&"force", 5)
	_hud.dismiss_current_panel()


## 武学谱 (DECISIONS「武学谱」): the three looks switch at any time (a setting); every entry is on
## each; in 经脉 and 梅枝 a skill's 绝招 fold beside it until the skill (or one of them) is chosen.
func _test_looks() -> void:
	var before: int = MartialChartPreference.style
	_hud.open_martial_arts()
	# The menu's layout sets custom_minimum_size back each time a tab is shown: the picture's
	# own size stays, or the scroll around it ends at what fits.
	var canvas: Vector2 = _page.chart_view.canvas()
	_check(canvas.x > 0.0 and _page.chart_view.get_combined_minimum_size() == canvas, "the picture keeps its size once the tab is shown: %s" % _page.chart_view.get_combined_minimum_size())
	_page.chart_view._process(MartialChartView.REVEAL_SECONDS)
	for style: int in [MartialChartPreference.Value.MERIDIAN, MartialChartPreference.Value.PLUM, MartialChartPreference.Value.SCROLL]:
		_page.look_buttons[style].pressed.emit()
		var missing: Array[String] = []
		for item: MartialChart.Entry in _page.chart.entries():
			if _page.chart_view.node(item.key) == null:
				missing.append(item.key)
		_check(MartialChartPreference.style == style and _page.chart_view.style == style and _page.look_buttons[style].button_pressed and missing.is_empty(), "look %d: every entry drawn %s" % [style, missing])
		_check(_page.chart_view.nodes.values().all(func(item: MartialChartNode) -> bool: return is_equal_approx(item.appear, 1.0)), "look %d: changing the layout does not hide the entries again" % style)
	_page.look_buttons[MartialChartPreference.Value.MERIDIAN].pressed.emit()
	var gender: StringName = _state.gender
	for body: StringName in [CharacterState.GENDER_FEMALE, CharacterState.GENDER_MALE]:
		_state.gender = body
		_page.refresh()
		_check(_page.chart_view.female == (body == CharacterState.GENDER_FEMALE), "经脉 uses the current player's seated portrait on refresh: %s" % body)
	_state.gender = gender
	_page.refresh()
	_page._choose("skill:sword")
	var jab: MartialChartNode = _page.chart_view.node("perform:fonxansword:swordjab")
	_check(jab != null and jab.folded and jab.focus_mode == Control.FOCUS_NONE, "经脉: 封山剑法's 绝招 folded while 基本剑法 is chosen, no D-pad stop")
	_page._choose("skill:fonxansword")
	_check(not jab.folded and jab.focus_mode == Control.FOCUS_ALL and _page.card_title.text == "封山剑法", "choosing 封山剑法 opens its 绝招 (a stop again); the card shows it")
	_check(_page.card_title.get_theme_font("font") == GameTheme.text_font(), "the skill name on its card uses the pixel face")
	_page._choose("perform:fonxansword:swordjab")
	_check(not jab.folded and _page.card_kind.text == "绝招", "a 绝招 chosen keeps its skill open")
	if _page.compact():
		_page.open_sheet()
	var turn: Tween = _page._scroll._turn
	_check(turn != null and turn.is_valid(), "the visible card turns")
	if turn != null and turn.is_valid():
		for key: String in ["skill:fonxansword", "perform:fonxansword:swordjab", "skill:fonxansword"]:
			_page._scroll._turn.custom_step(PadSupport.REPEAT_SECONDS)
			_page._choose(key)
			_check(_page.card_scroll.modulate.a == 1.0 and _page.card_scroll.position.x == _page._scroll.MARGIN, "successive choices leave the card still on %s" % key)
		_check(_page.card_title.text == "封山剑法", "the card shows the last choice")
	_page.look_buttons[before].pressed.emit()
	_hud.dismiss_current_panel()
	_check(_page._scroll._turn == null and is_equal_approx(_page.card_scroll.modulate.a, 1.0), "leaving during a turn leaves no dimmed card behind")


## TEST-ONLY: a second school in the sword column, with a higher level, so
## 封山剑法 is not the first blossom. Restore the player's actual skills afterwards.
func _test_activation() -> void:
	var saved: CharacterSkillState = _state.skills
	_state.skills = saved.copy()
	_state.skills.set_raw_level(&"scratching", 20)
	_state.skills.unmap_skill(&"sword")
	var style_before: int = MartialChartPreference.style
	var compact: bool = _page.compact()
	var view: MartialChartView = _page.chart_view
	TestFeel.use()
	_hud.open_martial_arts()
	_page.set_compact(false)
	_page.finish_opening()
	_page._choose("skill:fonxansword")
	_check(not is_instance_valid(view._activation) and view._effects.is_empty(), "opening the page with an existing mapping and choosing a skill do not celebrate it")
	_page._act("enable:sword:force")
	_check(not is_instance_valid(view._activation), "a refused mapping has no trail")
	for look: int in [MartialChartPreference.Value.SCROLL, MartialChartPreference.Value.MERIDIAN, MartialChartPreference.Value.PLUM]:
		_page.look_buttons[look].pressed.emit()
		for use: String in ["skill:sword", "skill:parry"]:
			var path: PackedVector2Array = view._activation_path("skill:fonxansword", use)
			_check(path.size() > 2 and path[0] == view.glyph_at("skill:fonxansword") and path[-1] == view.glyph_at(use), "look %d: the path lands at %s even across columns" % [look, use])
			if look == MartialChartPreference.Value.PLUM and use == "skill:sword":
				_check(path.has(view.glyph_at("skill:scratching")), "the full plum branch runs through the earlier blossom")
	_page.buttons["enable:sword:fonxansword"].pressed.emit()
	var first: MartialChartView.Activation = view._activation
	_check(is_instance_valid(first), "enabling an idle use starts the flow")
	_page.refresh()
	_page._act("enable:sword:fonxansword")
	_check(view._activation == first, "refresh and enabling the same skill do not restart it")
	_page._choose("skill:scratching")
	_page.buttons["enable:sword:scratching"].pressed.emit()
	_check(is_instance_valid(view._activation) and view._activation != first and _state.skills.mapped_skill(&"sword") == &"scratching", "switching the mapping replaces the old trail")
	_page.buttons["disable:sword"].pressed.emit()
	_check(view._activation == null, "disabling stops the flow")
	_page.set_compact(true)
	_state.skills.set_raw_level(&"scratching", 21)
	_page.refresh()
	_check(not view._effects.is_empty(), "a real level increase still lights the tree")
	_page.open_sheet()
	_check(view._effects.is_empty(), "the sheet ends the old rising level instead of freezing it until Back")
	_page.buttons["enable:sword:scratching"].pressed.emit()
	_check(is_instance_valid(view._activation) and view._activation.get_parent() == _page.buttons["disable:sword"], "on the sheet the new use lights where it was pressed")
	_page.step_back()
	_page.look_buttons[style_before].pressed.emit()
	_hud.dismiss_current_panel()
	_check(view._activation == null, "leaving the page clears the effect")
	_page.set_compact(compact)
	_state.skills = saved
	TestFeel.restore()


func _test_availability() -> void:
	var arts: PlayerMartialArts = _session.martial_arts()
	_player.relationship.add_opponent(&"opponent")
	var lines: Array[String] = _hud.log_lines()
	_check(not arts.enable(&"sword", &"fonxansword") and arts.practice(&"sword") == null and arts.exercise(30) == null, "nothing in a fight")
	_hud.open_martial_arts()
	_check(not _hud._presentation_layout.frame.visible and _hud.log_lines() == lines, "the panel stays closed, no lines")
	_player.relationship.remove_opponent(&"opponent")
	_check(_player.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS) and not arts.disable(&"sword") and arts.study(&"test:old_book") == null, "nothing while unconscious")
	_player.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE)
	_player.busy.start_busy(1)
	_check(arts.disable(&"sword") and arts.enable(&"sword", &"fonxansword"), "enable.c has no busy check")
	_player.busy.advance()


## 萧辟尘 is on the story's stage till he stays in the ice, 於兰天武 moves to court once the 皇叔 is there:
## 下一步 names who is about, and 指路 leads to where they stand now (DECISIONS「下一步只说做得成的」).
## TEST-ONLY: the family, the marks and the roads walked are put on the player; last, after the save.
func _test_a_master_gone() -> void:
	const MASTER: StringName = &"common.npc.fighter.master"
	const CHAMPION: StringName = &"common.npc.fighter.champion"
	var catalog: ContentCatalog = GameContent.catalog()
	var teachers: Array[StringName] = [MASTER, CHAMPION, &"common.npc.swordsman.master"]
	_check(WorldStoryPresence.away(_session, teachers).is_empty(), "all three are about at first")
	_check(WorldStoryPresence.away(_session, [&"native.npc.lu_decai_home"] as Array[StringName]) == [&"native.npc.lu_decai_home"], "one whose time has not come is not")
	for map: MapDefinition in catalog.maps():
		_state.visited_maps[String(map.map_id)] = 1
	var item := MartialChart.Entry.new()
	item.kind = MartialChart.Kind.BASIC
	item.teachers = [MASTER]
	var way: Array = _page._guide_for(item, _state, catalog)
	_check(way.size() == 3 and way[0] == &"waterfog.pavilion" and way[2] == catalog.npc(MASTER).display_name, "指路 leads to 萧辟尘 in his hall: %s" % [way])
	_state.marks["萧辟尘留在了冰里"] = 1
	_check(WorldStoryPresence.away(_session, teachers) == [MASTER], "in the ice he is nowhere to be asked")
	_check(_page._guide_for(item, _state, catalog).is_empty(), "and no 指路 leads to his empty hall")
	item.teachers = [CHAMPION]
	_check(_page._guide_for(item, _state, catalog)[0] == &"waterfog.pavilion", "於兰天武 is in the hall")
	_state.marks["皇叔入朝"] = 1
	way = _page._guide_for(item, _state, catalog)
	_check(way.size() == 3 and String(way[0]).begins_with("imperial."), "then at court, where 指路 leads: %s" % [way])
	_check(WorldStoryPresence.away(_session, teachers) == [MASTER], "moved, not away")
	_page.refresh()
	_check(_page._away.is_empty() or _page._away == [MASTER], "the page asks it of the chart's own teachers")


## Somebody met since the page was last read may teach something the chart did not name: 下一步 is asked
## anew; with nothing new it stands.
func _test_somebody_met() -> void:
	_page.refresh()
	var before: Array[MartialSteps.Step] = _page._steps
	_page.refresh()
	_check(is_same(_page._steps, before), "nothing new: the steps stand")
	_state.seen_npcs["common.npc.fist.trainee"] = _state.seen_npcs.size() + 1 # TEST-ONLY: met
	_page.refresh()
	_check(not is_same(_page._steps, before), "somebody met: asked anew")


## Lessons from 柳淳风 until the skill reaches `level`.
func _learn_to(skill_id: StringName, level: int) -> bool:
	for lesson: int in 60:
		if _state.skills.raw_level(skill_id) >= level:
			return true
		_heal()
		var teacher: CharacterState = _school.npc.character_state
		teacher.spirit.current = teacher.spirit.maximum # TEST-ONLY
		_school.request_learn(skill_id)
	return _state.skills.raw_level(skill_id) >= level


## TEST-ONLY: gin, kee and sen full.
func _heal() -> void:
	for resource: CharacterResourceState in [_state.essence, _state.vitality, _state.spirit]:
		resource.effective = resource.maximum
		resource.current = resource.maximum


func _last() -> Array[String]:
	return ColoredLine.texts(_session.martial_arts().last_lines)


func _add_item(id: StringName, definition_id: StringName) -> void:
	var context: MoneyInventoryContext = Finance.session_context(_session)
	var content: ItemContentDefinition = GameContent.catalog().item(definition_id)
	var item: ItemInstance = ItemInstance.new(id, definition_id)
	_check(context.inventory.register_item(item, content.own_weight) and context.index.register_snapshot(item) and context.inventory._apply_reparent(id, context.endpoint()), "test item %s" % id)


func _to_snow(tree: SceneTree) -> void:
	for _step: int in range(400):
		MapRoute.press_toward(_session.active_map().runtime_player_body(), Vector2.RIGHT)
		await tree.physics_frame
		if _session.active_map_id() == &"snow.outdoor":
			break
	MapPlaces.release()
	await tree.physics_frame
	_session.set_process(false)
	_check(_session.active_map_id() == &"snow.outdoor", "out of the Inn")


## The player goes to the room of marker `point_id` (whichever map it is on since the remap)
## and stands beside the marker; the map they are on, null when that failed.
func _visit(zone_id: StringName, point_id: StringName) -> WorldMapController:
	var map: WorldMapController = MapPlaces.enter(_session, zone_id, point_id)
	return map if map != null and _beside(map, zone_id, point_id) else null


func _beside(map: WorldMapController, zone_id: StringName, point_id: StringName) -> bool:
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(point_id)
	if marker == null:
		return false
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, zone_id, marker.global_position + offset):
			map.runtime_player_body().global_position = marker.global_position + offset
			return _player.set_world_location(map.location_for_zone(zone_id))
	return false


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("martial arts page: " + label)
