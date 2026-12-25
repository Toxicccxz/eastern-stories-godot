extends "res://tests/runtime/training_settle_test.gd"

## 修炼帖 (练功 三; DECISIONS「修炼帖」): a teacher's 请教 page offers roads (training_paths.json), each
## a TrainingPlan over the skills it gathers; the slip says what a run along one likely comes to
## and what stands in a skill's way; the run (PlayerPlanRun) takes the lessons lowest skill first
## and then the practices, never past the potential set aside, and is told in one piece with the
## master's word on it. Looking draws nothing. 「我自己分」 keeps the page it was.
## TEST-ONLY fixtures, marked where used: levels, enabled skills, potential and 实战经验 set directly.

const OldPine := preload("res://tests/support/oldpine_test_map.gd")
const ROAD_FIST: String = "柳家拳再进一层"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestSettle.use()
	_test_paths_data()
	await _enter_school(tree)
	_test_gather()
	_test_offered()
	_test_run_as_told()
	_test_budget_is_a_cap()
	_test_budget_across_reset()
	_test_lowest_first()
	_test_waits_on_experience()
	_test_stopped_midway()
	_test_looking_draws_nothing()
	await _test_page(tree)
	await _test_page_without_roads(tree)
	await _test_paper_by_pad(tree)
	await _leave(tree)
	TestSettle.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures}


func _test_paths_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var ids: Array[StringName] = []
	for path: TrainingPathDefinition in catalog.training_paths():
		ids.append(path.path_id)
		for use: StringName in path.uses:
			var skill: SkillDefinition = catalog.skill(use)
			_check(skill != null and skill.kind == SkillDefinition.Kind.BASIC, "%s gathers by a basic skill: %s" % [path.path_id, use])
	_check(ids == [&"all", &"art", &"guard", &"inner", &"spells"], "the roads, in the order offered: %s" % [ids])
	var family: FamilyDefinition = catalog.family(&"family.fonxan")
	_check(not family.training_ask.is_empty() and family.training_lines.size() == 2, "封山剑派 has its words")
	_check(family.training_line(&"fonxansword", 0).begins_with("出剑不慢") and family.training_line(&"fonxansword", 3).begins_with("守住了"), "its own for 封山剑法, in turn")
	_check(family.training_line(&"sword", 1) == family.training_lines[1] and catalog.family(&"family.dongfang").training_line(&"", 0).is_empty(), "the general ones else; a family with none says nothing")


func _test_gather() -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12, &"chaos-steps": 10, &"force": 10, &"fonxanforce": 10}, 300)
	var catalog: ContentCatalog = GameContent.catalog()
	var told: Array[String] = []
	for entry: Array in TrainingPlan.gather(catalog.training_paths(), _school.teachable_skills(), _state, catalog):
		told.append("%s/%s=%s" % [(entry[0] as TrainingPathDefinition).path_id, entry[1], ",".join(PackedStringArray(entry[2] as Array))])
	_check(told.has("art/fonxansword=sword,fonxansword") and told.has("art/liuh-ken=unarmed,liuh-ken"), "an art's road is the art and the basic skill under it: %s" % [told])
	_check(told.has("guard/=parry,dodge,chaos-steps") and told.has("inner/=force,fonxanforce"), "the others gather by use, basic skills first: %s" % [told])
	_check(told[0].begins_with("all/=") and told[0].contains("literate") and told.size() == 5, "all of it is every skill taught: %s" % [told])


func _test_offered() -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12, &"chaos-steps": 10, &"force": 10, &"fonxanforce": 10}, 300)
	var catalog: ContentCatalog = GameContent.catalog()
	var titles: Array[String] = []
	for plan: TrainingPlan in _school.training_plans():
		titles.append(TrainingLines.plan_title(plan, catalog))
	# 封山剑法 is not learned yet (its own conditions): the road is the basic skill's.
	_check(titles == ["基本剑法再进一层", ROAD_FIST, "少挨几下", "打牢内功"], "the roads open now: %s" % [titles])
	var fist: TrainingPlan = _road(ROAD_FIST)
	var basic: TrainingPlan.Member = fist.member(&"unarmed")
	var art: TrainingPlan.Member = fist.member(&"liuh-ken")
	_check(basic.how == TrainingPlan.How.LEARN and basic.ceiling == 35 and art.how == TrainingPlan.How.PRACTICE and art.practice_use == &"unarmed" and art.reach == 35, "基本拳脚 by lessons, 柳家拳 by practice behind it: %d, %d" % [basic.ceiling, art.reach])
	_check(fist.bottom() == 13 and fist.top() == 35 and fist.first_target(5) == 15, "aimed at from 13 to 35, 15 first")
	var guard: TrainingPlan = _road("少挨几下")
	_check(guard.member(&"chaos-steps").how == TrainingPlan.How.LEARN and guard.member(&"chaos-steps").unmapped, "not enabled: by lessons, and said so")
	# All of it: only when the potential pays for it.
	_state.progression.potential = 200000 # TEST-ONLY
	var first: TrainingPlan = _school.training_plans()[0]
	_check(first.path.whole and TrainingLines.plan_title(first, catalog) == "都补上" and first.first_target(5) == first.top(), "potential for everything: 都补上 comes first")
	# Nothing to spend: only what practice raises.
	_state.progression.potential = 0 # TEST-ONLY
	titles.clear()
	for plan: TrainingPlan in _school.training_plans():
		titles.append(TrainingLines.plan_title(plan, catalog))
	_check(titles == [ROAD_FIST], "no potential: the road practice still walks: %s" % [titles])
	# The levels to aim at are those something reaches: a lesson-only skill far below does not
	# set them (TEST-ONLY: 基本招架 3, 柳家拳 enabled on 招架 too, at 10 under 基本招架... 拳脚 14).
	_stand({&"unarmed": 14, &"liuh-ken": 10, &"parry": 3, &"dodge": 12}, 0)
	var dry: TrainingPlan = _road(ROAD_FIST)
	_check(dry != null and dry.member(&"unarmed").how == TrainingPlan.How.NONE and dry.bottom() == 11 and dry.top() == 14 and dry.first_target(5) == 14, "no potential: aimed at where the practice goes: %d to %d" % [dry.bottom() if dry != null else -1, dry.top() if dry != null else -1])
	var dry_run: PlayerPlanRun = _walk(dry, dry.first_target(5), 0)
	_check(_state.skills.raw_level(&"liuh-ken") == 14 and _state.progression.potential_spent == 0 and dry_run.training.stop == TrainingRun.Stop.TARGET and dry_run.gained(), "and the run at what is offered first practises it there")
	# Enabled on two uses, it is practised through the one that takes it furthest.
	_stand({&"sword": 12, &"parry": 18, &"fonxansword": 10, &"force": 10, &"fonxanforce": 10}, 0)
	_state.skills.map_skill(&"force", &"fonxanforce") # TEST-ONLY: 封山剑法 asks its 内功 enabled
	for use_id: StringName in [&"sword", &"parry"]:
		_state.skills.map_skill(use_id, &"fonxansword") # TEST-ONLY
	# ES2's (DECISIONS「跟师父学不看手里拿什么」 off): the art's own rule asks a sword.
	var hands: Array[bool] = TestTeaching.use(true, true, false, true)
	var bare: TrainingPlan.Member = _school._plan_member(&"fonxansword", _school.quote(&"fonxansword"), _state, catalog)
	_check(bare.practice_uses.is_empty() and bare.refused != null and not bare.unmapped, "no sword in the hand: the practice's own refusal is kept, nothing is equipped for the player")
	TestTeaching.restore(hands)
	# TEST-ONLY: 内力 for every practice on the way (封山剑法 takes 3 a time).
	_state.recovery.inner_force.maximum = 5000
	_state.recovery.inner_force.current = 5000
	var lent: TrainingPlan.Member = _school._plan_member(&"fonxansword", _school.quote(&"fonxansword"), _state, catalog)
	_check(lent.practice_uses == [&"sword", &"parry"] and lent.refused == null and _state.equipment.primary_weapon() == null, "beside the teacher his hand is lent: no sword asked, none equipped: %s" % [lent.practice_uses])
	var blade: StringName = _school.map.floor_items.give_new_item_to_player(&"es2:obj/longsword") # TEST-ONLY
	_check(OldPine.wield(_school.map, blade).succeeded, "a sword in the hand")
	var two: TrainingPlan.Member = _school._plan_member(&"fonxansword", _school.quote(&"fonxansword"), _state, catalog)
	var art_road: TrainingPlan = _road("封山剑法再进一层")
	_check(two.practice_uses == [&"sword", &"parry"] and two.refused == null and art_road != null and art_road.member(&"fonxansword").practice_use == &"parry" and art_road.member(&"fonxansword").reach == 18, "enabled on 剑法 12 and 招架 18: practised through 招架, to 18: %s" % [two.practice_uses])
	if art_road != null:
		_walk(art_road, 18, 0)
		_check(_state.skills.raw_level(&"fonxansword") == 18 and _state.progression.potential_spent == 0, "and the run takes it there for nothing: %d" % _state.skills.raw_level(&"fonxansword"))
	OldPine.unwield(_school.map, blade)


func _test_run_as_told() -> void:
	# The time told is the rests a run makes: one with much 内力 has 气 back in a tick, and a tick
	# is the least a rest lasts (TEST-ONLY: 内力 set).
	# A wound (TEST-ONLY: 气 hurt to 40 of its 100) is mended in the first rest, and told.
	for force: int in [0, 600, -600]:
		_stand({&"unarmed": 20, &"liuh-ken": 12}, 300)
		_state.recovery.inner_force.maximum = absi(force)
		_state.recovery.inner_force.current = absi(force)
		if force < 0:
			_state.vitality.effective = 40
			_state.vitality.current = 40
		var told_alone: PracticeEstimate = PracticeEstimate.of(_state, &"unarmed", 20, GameContent.catalog().skill(&"liuh-ken").practice_policy(), 100, GameContent.catalog().pacing())
		var alone: PlayerTrainingRun = _practise(20)
		_check(absf(alone.training.rest_minutes - told_alone.minutes) < told_alone.minutes * 0.25, "练习 with 内力 %d: about as long as told: %d minutes, told %d" % [force, alone.training.rest_minutes, told_alone.minutes])
	_stand({&"unarmed": 14, &"liuh-ken": 12}, 300)
	var plan: TrainingPlan = _road(ROAD_FIST)
	var likely: TrainingPlan.Estimate = plan.estimate(20, 300)
	_check(likely.levels[&"unarmed"] == 20 and likely.levels[&"liuh-ken"] == 20 and not likely.short and likely.lessons > 20 and likely.practices > 50, "told: both to 20, %d potential, %d practices, %d minutes" % [likely.lessons, likely.practices, likely.minutes])
	var run: PlayerPlanRun = _walk(plan, 20, 300)
	var spent: int = _state.progression.potential_spent
	_check(absf(run.result.rest_minutes - likely.minutes) < likely.minutes * 0.3, "and the time: %d minutes, told %d" % [run.result.rest_minutes, likely.minutes])
	_check(_state.skills.raw_level(&"unarmed") == 20 and _state.skills.raw_level(&"liuh-ken") == 20 and run.training.stop == TrainingRun.Stop.TARGET, "done: both at 20")
	_check(likely.exact and spent == likely.lessons and run.result.spent == spent and run.result.left == 300 - spent, "the potential as told, to the point (DECISIONS「请教的价钱是准的」): %d spent, %d told" % [spent, likely.lessons])
	_check(run.training.steps > likely.lessons and run.training.rests > 0 and run.result.rests == run.training.rests, "lessons and practices counted together, the rests on the way: %d steps, %d rests" % [run.training.steps, run.training.rests])
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(told.begins_with("潜能  花了 %d 点 · 还剩 %d 点\n基本拳脚 14→20 级\n柳家拳 12→20 级\n柳淳风说道：" % [spent, 300 - spent]), "cost and gains before the teacher's words: %s" % told)
	_check(told.contains("照「柳家拳再进一层」练了一趟（其间歇了 ") and (told.contains("柳家拳不怕贴") or told.contains("一拳比一拳沉")), "the drill and rest are kept: %s" % told)
	_check(_school.last_lines == ColoredLine.texts(run.lines), "they are the page's last lines")


func _test_budget_is_a_cap() -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12}, 300)
	var plan: TrainingPlan = _road(ROAD_FIST)
	var likely: TrainingPlan.Estimate = plan.estimate(20, 7)
	_check(likely.short and likely.lessons == 7 and likely.levels[&"unarmed"] == 14 and likely.levels[&"liuh-ken"] == 14, "told: 7 points give no level; practice still closes up to 14")
	var run: PlayerPlanRun = _walk(plan, 20, 7)
	_check(_state.progression.potential_spent == 7 and run.training.stop == TrainingRun.Stop.BUDGET and run.result.budget_out, "seven set aside, seven spent: %d" % _state.progression.potential_spent)
	_check(_state.skills.raw_level(&"unarmed") == 14 and _state.skills.raw_level(&"liuh-ken") == 14, "the practice went on for nothing")
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(told.begins_with("潜能  花了 7 点 · 还剩 293 点") and told.contains("说好的潜能用完了") and told.contains("基本拳脚进度 +"), "said so: %s" % told)
	# One point, and none: never more.
	_stand({&"unarmed": 14, &"liuh-ken": 14}, 1)
	run = _walk(_road(ROAD_FIST), 20, 1)
	_check(_state.progression.potential_spent == 1 and "\n".join(ColoredLine.texts(run.lines)).contains("潜能花完了，收手。"), "the last point, and it says the potential is out")


## TEST-ONLY: the player's next reset falls in the first rest. Its gift must
## still be there after crossing several levels and practising for free.
func _test_budget_across_reset() -> void:
	_stand({&"unarmed": 5, &"liuh-ken": 5}, 50)
	_state.essence.current = 1
	var resets: WorldRoomResets = _session._player_resets
	for key: String in resets.rooms():
		resets._remaining_ms[key] = 1000
	var run: PlayerPlanRun = _walk(_road(ROAD_FIST), 20, 25)
	var total: int = _state.progression.potential
	_check(total > 50 and _state.skills.raw_level(&"unarmed") > 5, "a reset and a level during the plan")
	_check(_state.progression.potential_spent == 25 and run.result.spent == 25, "only the 25 authorised lessons, including across levels")
	_check(run.result.left == total - 25 and run.result.budget_out, "rest gains stay in the purse")


func _test_lowest_first() -> void:
	_stand({&"parry": 8, &"dodge": 12, &"chaos-steps": 10}, 300)
	var plan: TrainingPlan = _road("少挨几下")
	var likely: TrainingPlan.Estimate = plan.estimate(12, 300)
	_check(likely.levels[&"parry"] == 12 and likely.levels[&"chaos-steps"] == 12 and likely.levels[&"dodge"] == 12, "told: the two behind catch up to 12")
	var cost: int = likely.lessons
	# Enough for 基本招架 to reach the next one up, no more: only the lowest moves.
	var first: int = plan.estimate(10, 300).lessons
	_check(first > 0 and first < cost, "the lowest alone costs less: %d of %d" % [first, cost])
	var run: PlayerPlanRun = _walk(plan, 12, first)
	_check(_state.skills.raw_level(&"parry") >= 9 and _state.skills.raw_level(&"dodge") == 12 and _state.skills.raw_level(&"chaos-steps") <= 11, "the lowest first: 招架 %d, 七星步 %d" % [_state.skills.raw_level(&"parry"), _state.skills.raw_level(&"chaos-steps")])
	_check(_state.progression.potential_spent <= first and run.training.stop == TrainingRun.Stop.BUDGET, "and no further than set aside")


func _test_waits_on_experience() -> void:
	_stand({&"unarmed": 11, &"liuh-ken": 9}, 300)
	_state.progression.combat_experience = 100 # TEST-ONLY: learn.c asks level³/10
	var plan: TrainingPlan = _road(ROAD_FIST)
	_check(plan != null and plan.member(&"unarmed").how == TrainingPlan.How.NONE and plan.member(&"liuh-ken").reach == 11 and plan.top() == 11, "基本拳脚 waits on 实战经验: the road is the practice up to it")
	var run: PlayerPlanRun = _walk(plan, 11, 300)
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(_state.skills.raw_level(&"liuh-ken") == 11 and _state.progression.potential_spent == 0 and run.result.next == &"experience", "practised up, nothing spent")
	_check(told.begins_with("潜能  花了 0 点 · 还剩 300 点\n柳家拳 9→11 级") and told.contains("下一步：「基本拳脚」要再往上，得先攒实战经验。"), "and told what is next: %s" % told)
	_state.progression.combat_experience = 4000 # TEST-ONLY


func _test_stopped_midway() -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12}, 300)
	var run := PlayerPlanRun.new(_session, _school, _road(ROAD_FIST), 30, 300)
	for _step: int in 12:
		run.step()
	var spent: int = _state.progression.potential_spent
	run.cancel()
	run.finish()
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(spent >= 10 and spent == run.training.steps and _state.progression.potential_spent == spent and run.training.stop == TrainingRun.Stop.CANCELLED, "停止: what was learned stays, nothing more is spent: %d" % spent)
	_check(told.contains("你停了下来。") and not told.contains("说道") and not told.contains("下一步"), "told as stopped, no word of the master's: %s" % told)


func _test_looking_draws_nothing() -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12, &"parry": 8, &"dodge": 12}, 300)
	var stream: int = _lesson_stream()
	var essence: int = _state.essence.current
	for plan: TrainingPlan in _school.training_plans():
		plan.estimate(plan.top(), 300)
		plan.estimate(plan.bottom(), 1)
	_check(_lesson_stream() == stream and _state.progression.potential_spent == 0 and _state.essence.current == essence and _state.skills.raw_level(&"unarmed") == 14, "looking draws nothing and changes nothing")


func _test_page(tree: SceneTree) -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12, &"chaos-steps": 10, &"force": 10, &"fonxanforce": 10}, 300)
	_school.interact()
	await tree.process_frame
	var panel: TeacherPanel = _school.ui
	var slip: TrainingSlip = panel.slip
	_check(panel.roads_shown() and panel.paths_box.is_visible_in_tree() and panel.path_rows[0].text == "基本剑法再进一层", "the roads over the page")
	_check(panel.ask_label.is_visible_in_tree() and panel.ask_label.text == "柳淳风说道：今天往哪边用功？不急，先说你想补哪一处。", "the master asks: %s" % panel.ask_label.text)
	_check(panel.path_rows[1].text == ROAD_FIST and panel.path_rows[1].figure == "到 15 级" and panel.path_rows[1].note == "基本拳脚 14 · 柳家拳 12" and panel.path_rows[1].aside.begins_with("花 "), "a road's line: %s / %s / %s" % [panel.path_rows[1].figure, panel.path_rows[1].note, panel.path_rows[1].aside])
	_check(panel.own_row.is_visible_in_tree() and panel.own_row.text == "我自己分" and not panel.learn_buttons[&"sword"].is_visible_in_tree(), "the skills wait under 我自己分")
	panel.own_row.pressed.emit()
	await tree.process_frame
	_check(panel.learn_buttons[&"sword"].is_visible_in_tree() and panel.run_buttons[&"sword"].is_visible_in_tree() and panel.learn_buttons.values()[0].has_focus(), "我自己分: the page it was, its first line focused")
	panel.own_row.pressed.emit()
	await tree.process_frame
	_check(not panel.learn_buttons[&"sword"].is_visible_in_tree(), "and folds away again")
	# A road: the slip says each skill's way.
	panel.path_rows[1].pressed.emit()
	await tree.process_frame
	_check(slip.is_visible_in_tree() and not panel.paths_box.is_visible_in_tree() and slip.go_button.has_focus() and _state.progression.potential_spent == 0, "the slip has the page, nothing spent")
	_check(slip.heading.text == "「柳家拳再进一层」 · 可用潜能 300 点" and int(slip.target.value) == 15 and int(slip.budget.value) == 300, "the road, 15 first, all the potential at most: %s" % slip.heading.text)
	_check(slip.plan_text.text == "基本拳脚 14 → 15 级 · 请教\n柳家拳 12 → 15 级 · 练习，不花潜能" and not slip.watch_button.visible and not slip.swap_button.visible, "a line a skill: %s" % slip.plan_text.text)
	_check(slip.estimate_text.text.begins_with("花 ") and slip.estimate_text.text.ends_with(" 点潜能。") and slip.budget_text.text == "最多花 300 点潜能，至少留 0 点", "what it comes to: %s" % slip.estimate_text.text)
	slip.budget.value = 3
	_check(slip.estimate_text.text == "花 3 点潜能，还到不了目标。" and slip.estimate_details.visible, "the cost stays separate from a long warning")
	_check(slip.plan_text.text.begins_with("基本拳脚 14 → 14 级 · 请教\n柳家拳 12 → 14 级") and slip.estimate_details.text.begins_with("潜能不够：基本拳脚到不了 15 级（先补等级最低的）。"), "three points: told what falls short: %s" % slip.estimate_details.text)
	slip.cancel()
	await tree.process_frame
	_check(not slip.visible and panel.paths_box.is_visible_in_tree() and panel.path_rows[1].has_focus() and _state.progression.potential_spent == 0, "算了: back on the road, nothing spent")
	# What stands in a skill's way is said, not done for the player.
	panel.path_rows[2].pressed.emit()
	_check(slip.visible and slip.bound_text.text.contains("「倒乱七星步法」没有激发，练习不了；激发以后练习不花潜能。") and _state.skills.mapped_skill(&"dodge") != &"chaos-steps", "not enabled: said on the slip, left as it is: %s" % slip.bound_text.text)
	slip.cancel()
	panel.path_rows[1].pressed.emit()
	slip.target.value = 16
	slip.budget.value = 100
	slip.go_button.pressed.emit()
	await tree.process_frame
	var spent: int = _state.progression.potential_spent
	_check(not slip.visible and not panel.progress.running() and _state.skills.raw_level(&"unarmed") == 16 and _state.skills.raw_level(&"liuh-ken") == 16 and spent > 0 and spent <= 100, "练: both to 16 within the 100 set aside: %d" % spent)
	_check(panel.feedback.text.contains("照「柳家拳再进一层」练了一趟") and panel.feedback.text.begins_with("潜能  花了 ") and panel.feedback.text.contains("柳淳风说道：") and panel.paths_box.is_visible_in_tree() and panel.path_rows[1].has_focus(), "the page says it, the road focused again: %s" % panel.feedback.text)
	# What was kept back is offered again; nothing is spent by that.
	panel.path_rows[1].pressed.emit()
	_check(slip.visible and int(slip.budget.value) == (300 - spent) - 200 and _state.progression.potential_spent == spent, "kept 200 back last time: offered again: %d" % int(slip.budget.value))
	slip.cancel()
	panel.close_panel()
	await tree.process_frame


func _test_page_without_roads(tree: SceneTree) -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12, &"sword": 12}, 300)
	TestSettle.restore()
	_school.interact()
	await tree.process_frame
	var panel: TeacherPanel = _school.ui
	_check(not panel.roads_shown() and not panel.paths_box.is_visible_in_tree() and panel.learn_buttons[&"sword"].is_visible_in_tree() and panel.run_buttons[&"sword"].is_visible_in_tree(), "快结算 off: the page it was")
	panel.close_panel()
	await tree.process_frame
	TestSettle.use()


## On the popup's paper, by the pad alone: down to a road, A for its slip, B back, A and A to
## train, the road focused again; down to 我自己分, A unfolds the skills.
func _test_paper_by_pad(tree: SceneTree) -> void:
	var size_before: Vector2i = tree.root.size
	var scale_before: float = tree.root.content_scale_factor
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_factor = 4.0 / 3.0
	_stand({&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12}, 300)
	var panel: TeacherPanel = _school.ui
	panel._last_road = ""
	var opened: bool = _hud.nearby.choose(_school.npc.character_id) and _hud.interact()
	await _frames(tree, 2)
	opened = opened and _hud.interaction_open() and _hud.interaction_panel.press(_school.verb())
	await _frames(tree, 4)
	if not _check(opened and panel.panel.visible and panel.panel.on_paper, "E on him, then 请教: the popup's page"):
		return
	_check(panel.path_rows[0].has_focus() and panel.path_rows[0].ledger and not panel.apprentice_button.is_visible_in_tree(), "on paper the first road has the focus: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(panel.path_rows[1].has_focus(), "↓: the next road: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_A)
	var slip: TrainingSlip = panel.slip
	_check(slip.is_visible_in_tree() and slip.go_button.has_focus() and slip.heading.text.begins_with("「柳家拳再进一层」"), "A: its slip, 练 focused: %s" % _focused(tree))
	await _frames(tree, 30)
	_check_estimate(_hud.interaction_panel.page_area() as ScrollContainer, slip)
	_check(slip.estimate_text.get_index() < slip.target_text.get_index() and slip.budget.get_index() < slip.plan_text.get_index(), "the forecast first, the skill breakdown below the controls")
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(slip.budget.has_focus(), "↑ from 练: the potential set aside: %s" % _focused(tree))
	# What was kept back on this slip last time (200 of 300) is still kept back.
	var aside: int = int(slip.budget.value)
	await _press(tree, JOY_BUTTON_DPAD_LEFT)
	_check(aside == 100 and int(slip.budget.value) == 85 and slip.budget_text.text == "最多花 85 点潜能，至少留 215 点", "←: a share less: %s" % slip.budget_text.text)
	await _press(tree, JOY_BUTTON_B)
	_check(not slip.visible and panel.path_rows[1].has_focus() and _hud.interaction_open() and _state.progression.potential_spent == 0, "B: back on the road, the popup still open: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_A)
	await _press(tree, JOY_BUTTON_A)
	for _frame: int in 400:
		if not panel.progress.running():
			break
		await _frames(tree, 1)
	_check(not panel.progress.running() and _state.skills.raw_level(&"unarmed") == 15 and _state.skills.raw_level(&"liuh-ken") == 15, "A, A: trained to 15: %d, %d" % [_state.skills.raw_level(&"unarmed"), _state.skills.raw_level(&"liuh-ken")])
	await _frames(tree, 3)
	_check(panel.feedback.text.contains("照「柳家拳再进一层」练了一趟") and panel.path_rows[1].has_focus(), "the result at the paper's foot, the road focused again: %s" % _focused(tree))
	# Left and opened again, the road last taken has the focus.
	_hud._presentation_layout.close_frame()
	await _frames(tree, 2)
	opened = _hud.nearby.choose(_school.npc.character_id) and _hud.interact()
	await _frames(tree, 2)
	opened = opened and _hud.interaction_panel.press(_school.verb())
	await _frames(tree, 4)
	_check(opened and panel.path_rows[1].has_focus(), "opened again: the road last taken has the focus: %s" % _focused(tree))
	for _row: int in panel._plans.size() - 1:
		await _press(tree, JOY_BUTTON_DPAD_DOWN)
	_check(panel.own_row.has_focus(), "↓ to the last line: 我自己分: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_A)
	_check(panel.learn_buttons[&"sword"].is_visible_in_tree() and panel.learn_buttons.values()[0].has_focus(), "A: the skills unfold, the first focused: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(panel.own_row.has_focus(), "↑: back on 我自己分: %s" % _focused(tree))
	_hud._presentation_layout.close_frame()
	await _frames(tree, 2)
	await _test_narrow_lessons(tree)
	tree.root.size = size_before
	tree.root.content_scale_factor = scale_before


## Single lessons on narrow paper. The scroll itself can grow past the paper, so compare
## the controls to the paper's right edge, independent of the scroll's minimum width.
func _test_narrow_lessons(tree: SceneTree) -> void:
	var language := LocalizationService.new()
	language.apply("ru")
	_stand({&"unarmed": 20, &"liuh-ken": 12}, 300)
	var panel: TeacherPanel = _school.ui
	var opened: bool = _hud.nearby.choose(_school.npc.character_id) and _hud.interact()
	await _frames(tree, 3)
	opened = opened and _hud.interaction_open() and _hud.interaction_panel.press(_school.verb())
	await _frames(tree, 4)
	if _check(opened and panel.panel.on_paper, "the teacher on Russian paper"):
		if not panel.learn_buttons[&"unarmed"].is_visible_in_tree():
			panel.own_row.pressed.emit()
		var line := panel.learn_buttons[&"unarmed"] as LedgerRow
		line.grab_focus()
		await _frames(tree, 35)
		# The title shares its line with 关闭: the paper's right edge is the page's.
		var edge: float = _hud.interaction_panel._sheet.global_position.x + _hud.interaction_panel._page_space.end.x - 5.0
		var font: Font = line.get_theme_default_font()
		var px: int = line.get_theme_default_font_size()
		var plate: float = font.get_string_size(line.act, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 28.0
		_check(line._plate_end >= plate and panel.run_buttons[&"unarmed"].get_global_rect().end.x <= edge, "both lesson actions fit the paper")
		_check(line._aside_lines != null or font.get_string_size(line.aside, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= line.size.x, "the lesson's essence cost fits")
		panel.run_buttons[&"liuh-ken"].pressed.emit()
		await _frames(tree, 12)
		var slip: TrainingSlip = panel.slip
		_check(slip.swap_button.is_visible_in_tree() and slip.swap_button.get_global_rect().end.x <= edge and slip.budget.get_global_rect().end.x <= edge, "改成练习 and the end of the spending slider fit")
		await _test_pinned_actions(tree, slip)
		panel.learn_buttons[&"unarmed"].pressed.emit()
		await _frames(tree, 30)
		_check(panel.follow_button.is_visible_in_tree() and panel.follow_button.get_global_rect().end.x <= edge and line.get_global_rect().end.x <= edge, "接着练习 keeps the other skills on the paper too")
	_hud._presentation_layout.close_frame()
	language.release()
	await _frames(tree, 2)


## The Russian buttons used to occupy three rows inside the scroll, with 算了
## or the sliders off screen. The decisions now stay below a scrollable offer.
func _test_pinned_actions(tree: SceneTree, slip: TrainingSlip) -> void:
	var popup: InteractionPanel = _hud.interaction_panel
	var scroll := popup.page_area() as ScrollContainer
	var foot: Control = popup.foot_mount()
	_check(slip.go_button.has_focus() and foot.is_ancestor_of(slip.actions), "练 focused in the foot")
	_check(scroll.get_global_rect().encloses(slip.heading.get_global_rect()), "the slip starts at its heading")
	_check_estimate(scroll, slip)
	var buttons: Rect2 = slip.actions.get_global_rect()
	for button: Button in [slip.go_button, slip.watch_button, slip.cancel_button]:
		_check(button.is_visible_in_tree() and foot.get_global_rect().encloses(button.get_global_rect()), "on paper: %s" % button.name)
	_check(slip.go_button.position.y == slip.cancel_button.position.y and buttons.position.y >= scroll.get_global_rect().end.y, "练 and 算了 together below the offer")
	tree.root.content_scale_factor = 1.0
	await _frames(tree, 35)
	tree.root.content_scale_factor = 4.0 / 3.0
	await _frames(tree, 35)
	_check(slip.go_button.has_focus() and foot.get_global_rect().encloses(slip.actions.get_global_rect()), "buttons still in the foot after resizing")
	_check_estimate(scroll, slip)
	buttons = slip.actions.get_global_rect()
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _frames(tree, 5)
	_check(scroll.scroll_vertical > 0 and buttons == slip.actions.get_global_rect(), "scroll the terms without moving the decisions")
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(slip.swap_button.has_focus(), "↑ to 改成练习: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(slip.budget.has_focus(), "↑ to the budget: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _press(tree, JOY_BUTTON_A)
	await _frames(tree, 15)
	_check(not slip.budget.visible and slip.go_button.has_focus() and slip.cancel_button.is_visible_in_tree(), "switched to practice, decisions still available")
	_check(not slip.estimate_details.visible, "practice does not keep the lesson's rest time")
	await _press(tree, JOY_BUTTON_DPAD_UP)
	_check(slip.target.has_focus(), "practice goes straight to the target")
	await _press(tree, JOY_BUTTON_DPAD_DOWN)
	await _press(tree, JOY_BUTTON_DPAD_RIGHT)
	_check(slip.cancel_button.has_focus(), "→ to 算了: %s" % _focused(tree))
	await _press(tree, JOY_BUTTON_A)
	_check(not slip.actions.is_visible_in_tree() and _state.progression.potential_spent == 0, "the decisions leave with the slip, nothing spent")


func _check_estimate(scroll: ScrollContainer, slip: TrainingSlip) -> void:
	for part: Control in [slip.estimate_text, slip.target_text, slip.target, slip.budget_text, slip.budget]:
		_check(part.is_visible_in_tree() and scroll.get_global_rect().encloses(part.get_global_rect()), "no scrolling for %s: %s in %s" % [part.name, part.get_global_rect(), scroll.get_global_rect()])


func _frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.process_frame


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


func _focused(tree: SceneTree) -> String:
	var owner: Control = tree.root.gui_get_focus_owner()
	if owner == null:
		return "none"
	return "%s「%s」" % [owner.name, (owner as Button).text if owner is Button else ""]


## TEST-ONLY: the skills at `levels` (the rest of what 柳淳风 teaches at 0), 柳家拳 enabled on 基本拳脚
## and nothing else enabled, rested, fed, `potential` to spend.
func _stand(levels: Dictionary, potential: int) -> void:
	for skill_id: StringName in _school.teachable_skills():
		_state.skills.set_raw_level(skill_id, int(levels.get(skill_id, 0)))
		_state.skills.set_learned_progress(skill_id, 0)
	for use_id: StringName in _state.skills.enabled_use_ids():
		_state.skills.unmap_skill(use_id)
	if int(levels.get(&"liuh-ken", 0)) > 0:
		_state.skills.map_skill(&"unarmed", &"liuh-ken")
	# 七星步 asks 内力 of one who learns it (valid_learn).
	_state.recovery.inner_force.maximum = 600
	_state.recovery.inner_force.current = 600
	_ready_for(&"unarmed", int(levels.get(&"unarmed", 0)), potential)


func _road(title: String) -> TrainingPlan:
	for plan: TrainingPlan in _school.training_plans():
		if TrainingLines.plan_title(plan, GameContent.catalog()) == title:
			return plan
	return null


## The run along `plan` to its end (TEST-ONLY: never left resting in the world here).
func _walk(plan: TrainingPlan, target: int, budget: int) -> PlayerPlanRun:
	var run := PlayerPlanRun.new(_session, _school, plan, target, budget)
	while run.step():
		_check_once(not run.resting(), "never left resting in the world here")
		if run.resting():
			run.cancel()
	run.finish()
	return run


func _check_once(ok: bool, label: String) -> void:
	if not ok and not _failures.has("training plan: " + label):
		_failures.append("training plan: " + label)


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("training plan: " + label)
	return ok
