extends "res://tests/runtime/training_settle_test.gd"

## 师父的安排 (请教一页 二; DECISIONS「师父的安排」「只学整级」): what 「请师父安排」 takes — every
## martial skill the teacher has for the student, as far as it goes now (TeacherService
## .arrangement(), a TrainingPlan): lessons for the basic skills and the arts practice cannot raise,
## the lowest first and a whole level at a time, then the school's arts by practice (a first lesson
## where the student has none of one). What it is told to come to is what it comes to: the levels,
## the potential to the point, the time about. It never spends past the potential it was given,
## nor a point on half a level; a skill that waits on 实战经验 is passed and the others go on; 停止
## keeps what was learned. Looking draws nothing. On the page the number on 「请师父安排」 is the
## number spent, and a new disciple's first visits beside 柳淳风 are the plan's own (◇19, ◇12, ◇2).
## TEST-ONLY fixtures, marked where used: levels, enabled skills, potential, 实战经验 and 内力 set
## directly; the family's question (入门的一问) marked as asked where a test is not about it.

const OldPine := preload("res://tests/support/oldpine_test_map.gd")
## The skills 柳淳风's lessons raise for a newcomer (基本功 and 封山派内功), and all he arranges.
const BY_LESSONS: Array[StringName] = [&"unarmed", &"sword", &"parry", &"dodge", &"force", &"fonxanforce"]
const LEVEL: Dictionary = {&"unarmed": 14, &"liuh-ken": 12, &"sword": 12, &"parry": 8, &"dodge": 12, &"chaos-steps": 10, &"force": 10, &"fonxanforce": 10}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestSettle.use()
	_test_words()
	await _enter_school(tree)
	_asked()
	_test_members()
	_test_run_as_told()
	_test_budget_is_a_cap()
	_test_budget_across_reset()
	_test_lowest_first()
	_test_waits_on_experience()
	_test_stopped_midway()
	_test_looking_draws_nothing()
	await _test_page(tree)
	await _test_first_days(tree)
	await _leave(tree)
	TestSettle.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures}


func _test_words() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var family: FamilyDefinition = catalog.family(&"family.fonxan")
	_check(not family.training_ask.is_empty() and family.training_lines.size() == 2, "封山剑派 has its words")
	_check(family.training_line(&"fonxansword", 0).begins_with("出剑不慢") and family.training_line(&"fonxansword", 3).begins_with("守住了"), "its own for 封山剑法, in turn")
	_check(family.training_line(&"sword", 1) == family.training_lines[1] and catalog.family(&"family.dongfang").training_line(&"", 0).is_empty(), "the general ones else; a family with none says nothing")


func _test_members() -> void:
	_stand(LEVEL, 300)
	var catalog: ContentCatalog = GameContent.catalog()
	var plan: TrainingPlan = _school.arrangement()
	var ids: Array[StringName] = []
	var arts_from: int = -1
	var mixed: bool = false
	for member: TrainingPlan.Member in plan.members:
		var art: bool = catalog.skill(member.skill_id).kind == SkillDefinition.Kind.SPECIALIZED
		if art and arts_from < 0:
			arts_from = ids.size()
		mixed = mixed or (not art and arts_from >= 0)
		ids.append(member.skill_id)
	_check(plan.potential == 300 and arts_from > 0 and not mixed, "basic skills first, then the school's arts: %s" % [ids])
	_check(not ids.has(&"literate") and _school.teachable_skills().has(&"literate"), "读书识字 is taught, and not his to arrange (实战经验 does not bound it)")
	var basic: TrainingPlan.Member = plan.member(&"unarmed")
	var art: TrainingPlan.Member = plan.member(&"liuh-ken")
	_check(basic.how == TrainingPlan.How.LEARN and not basic.by_practice and basic.ceiling == 35 and basic.lessons_to == 35, "基本拳脚 by lessons, as far as 实战经验 lets it: %d" % basic.ceiling)
	_check(art.how == TrainingPlan.How.PRACTICE and art.by_practice and not art.opens and art.lessons_to == 12, "柳家拳 by practice behind it: no lesson of the plan's")
	var inner: TrainingPlan.Member = plan.member(&"fonxanforce")
	_check(inner.how == TrainingPlan.How.LEARN and not inner.by_practice and inner.lessons_to == inner.ceiling and inner.ceiling > 10, "封山派内功 has no practice of its own: by lessons, to %d" % inner.ceiling)
	var blade: TrainingPlan.Member = plan.member(&"fonxansword")
	_check(blade.how == TrainingPlan.How.NONE and not blade.opens and blade.lessons_to == 0 and blade.quote.ceiling == 0 and blade.quote.bound == LearnQuote.Bound.POLICY, "封山剑法 waits on its own conditions (its 内功 is in no use here): not in this run (how %d, opens %s, lessons to %d, bound %d at %d)" % [blade.how, blade.opens, blade.lessons_to, blade.quote.bound, blade.quote.ceiling])
	var offer: PracticeOffer = plan.offer(_state, &"liuh-ken")
	_check(offer != null and offer.use_id == &"unarmed" and offer.ceiling == 14 and plan.offer(_state, &"chaos-steps") == null, "practice as the map has it: 柳家拳 to 基本拳脚's 14; 七星步 is not enabled, no practice")
	# A school's art the student has none of: a first lesson, then practice.
	_stand({&"unarmed": 14}, 300)
	var first: TrainingPlan.Member = _school.arrangement().member(&"liuh-ken")
	_check(first.how == TrainingPlan.How.PRACTICE and first.opens and first.lessons_to == 1, "柳家拳 at 0: one lesson opens it, practice does the rest")
	# Nothing to spend: only what practice raises.
	_stand(LEVEL, 0)
	var dry: TrainingPlan = _school.arrangement()
	_check(dry.member(&"unarmed").how == TrainingPlan.How.NONE and dry.member(&"liuh-ken").how == TrainingPlan.How.PRACTICE and dry.estimate().lessons == 0 and int(dry.estimate().levels[&"liuh-ken"]) == 14, "no potential: the practice still goes, to 14")
	var dry_run: PlayerPlanRun = _walk()
	_check(_state.skills.raw_level(&"liuh-ken") == 14 and _state.progression.potential_spent == 0 and dry_run.training.stop == TrainingRun.Stop.TARGET and dry_run.gained(), "and the run practises it there for nothing")
	# Enabled on two uses, it is practised through the one that takes it furthest.
	_stand({&"sword": 12, &"parry": 18, &"fonxansword": 10, &"force": 10, &"fonxanforce": 10}, 0)
	_state.skills.map_skill(&"force", &"fonxanforce") # TEST-ONLY: 封山剑法 asks its 内功 enabled
	for use_id: StringName in [&"sword", &"parry"]:
		_state.skills.map_skill(use_id, &"fonxansword") # TEST-ONLY
	# TEST-ONLY: 内力 for every practice on the way (封山剑法 takes 3 a time).
	_state.recovery.inner_force.maximum = 5000
	_state.recovery.inner_force.current = 5000
	# ES2's (DECISIONS「跟师父学不看手里拿什么」 off): the art's own rule asks a sword.
	var hands: Array[bool] = TestTeaching.use(true, true, false, true)
	_check(_school.arrangement().offer(_state, &"fonxansword") == null and _state.equipment.primary_weapon() == null, "ES2's hands: no sword, no practice, nothing equipped for the player")
	TestTeaching.restore(hands)
	var lent: PracticeOffer = _school.arrangement().offer(_state, &"fonxansword")
	_check(lent != null and lent.use_id == &"parry" and lent.ceiling == 18 and _state.equipment.primary_weapon() == null, "beside the teacher his hand is lent: through 招架, to 18, no sword asked")
	_walk()
	_check(_state.skills.raw_level(&"fonxansword") == 18 and _state.progression.potential_spent == 0, "and the run takes it there for nothing: %d" % _state.skills.raw_level(&"fonxansword"))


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
	for potential: int in [300, 60, 9]:
		_stand(LEVEL, potential)
		var plan: TrainingPlan = _school.arrangement()
		var stream: int = _lesson_stream()
		var likely: TrainingPlan.Estimate = plan.estimate()
		_check(likely.exact and _lesson_stream() == stream and _state.progression.potential_spent == 0, "%d potential: asking draws nothing" % potential)
		var run: PlayerPlanRun = _walk()
		var spent: int = _state.progression.potential_spent
		var came: Dictionary = {}
		var as_told: bool = true
		for member: TrainingPlan.Member in plan.members:
			came[member.skill_id] = _state.skills.raw_level(member.skill_id)
			as_told = as_told and int(likely.levels[member.skill_id]) == int(came[member.skill_id])
		# What is left is the purse's own: a reset of the player's on the way puts a point in it
		# (obj/user.c reset()), which the run leaves there.
		var left: int = _state.progression.potential - spent
		_check(as_told and spent == likely.lessons and run.result.spent == spent and run.result.left == left and left >= potential - spent, "%d potential: told %d lessons and %s, took %d and %s; %d left" % [potential, likely.lessons, likely.levels, spent, came, run.result.left])
		_check(likely.short == run.result.budget_out and (likely.short == (run.training.stop == TrainingRun.Stop.BUDGET)), "%d potential: short as told: %s, stop %d" % [potential, likely.short, run.training.stop])
		_check(run.result.rests == likely.rests and likely.rests >= 1 and RestRules.rested(_state), "%d potential: as many rests as reckoned, the last at its end: %d, told %d" % [potential, run.result.rests, likely.rests])
		_check(absi(run.result.rest_minutes - likely.minutes) <= maxi(60, likely.minutes * 35 / 100), "%d potential: about as long as told: %d minutes, told %d" % [potential, run.result.rest_minutes, likely.minutes])
		if potential != 300:
			continue
		_check(spent > 100 and _state.skills.raw_level(&"liuh-ken") == _state.skills.raw_level(&"unarmed") and _state.skills.raw_level(&"unarmed") > 14, "a run worth the comparison: %d spent, 柳家拳 practised up to 基本拳脚's %d" % [spent, _state.skills.raw_level(&"unarmed")])
		_check(run.training.steps > likely.lessons and run.training.steps == likely.lessons + likely.practices, "lessons and practices counted together: %d steps, %d + %d told" % [run.training.steps, likely.lessons, likely.practices])
		var told: String = "\n".join(ColoredLine.texts(run.lines))
		_check(told.begins_with("潜能  花了 %d 点 · 还剩 %d 点\n" % [spent, left]) and told.contains("\n柳家拳 12→%d 级\n" % _state.skills.raw_level(&"liuh-ken")) and told.contains("柳淳风说道："), "cost and gains before the teacher's words: %s" % told)
		_check(told.contains("照柳淳风的安排练了一趟（其间歇了 %d 回" % run.result.rests), "the run and its rests are told: %s" % told)
		_check(_school.last_lines == ColoredLine.texts(run.lines), "they are the page's last lines")
	# Lessons that raise 基本内功 raise what a rest brings back of 内力 too (heal_up(): half its
	# level a beat): the practices after them are reckoned with the rests as the run finds them
	# (TEST-ONLY: 内力 50 of 50, the two arts that ask 3 of it a practice far under their basics).
	_stand({&"unarmed": 6, &"liuh-ken": 6, &"sword": 6, &"parry": 6, &"dodge": 6, &"force": 1, &"fonxanforce": 1, &"fonxansword": 2, &"chaos-steps": 2}, 300)
	for use: Array in [[&"force", &"fonxanforce"], [&"sword", &"fonxansword"], [&"dodge", &"chaos-steps"]]:
		_state.skills.map_skill(use[0], use[1])
	_state.recovery.inner_force.maximum = 50
	_state.recovery.inner_force.current = 50
	var fed_plan: TrainingPlan = _school.arrangement()
	var fed_told: TrainingPlan.Estimate = fed_plan.estimate()
	var fed_run: PlayerPlanRun = _walk()
	var fed_came: Dictionary = {}
	var fed_same: bool = true
	for member: TrainingPlan.Member in fed_plan.members:
		fed_came[member.skill_id] = _state.skills.raw_level(member.skill_id)
		fed_same = fed_same and int(fed_told.levels[member.skill_id]) == int(fed_came[member.skill_id])
	_check(fed_plan.rests == PracticeEstimate.Rests.FED and fed_same and fed_told.short_of.is_empty() and int(fed_came[&"force"]) > 6 and int(fed_came[&"fonxansword"]) > 6 and int(fed_came[&"chaos-steps"]) > 6, "基本内功 raised on the way: told %s, came to %s (short of %s)" % [fed_told.levels, fed_came, fed_told.short_of])
	_check(fed_run.result.rests == fed_told.rests and fed_told.rests >= 5 and fed_run.result.spent == fed_told.lessons and fed_run.training.steps == fed_told.lessons + fed_told.practices, "and as many rests as reckoned, most of them for 内力: %d, told %d (%d steps, %d + %d told)" % [fed_run.result.rests, fed_told.rests, fed_run.training.steps, fed_told.lessons, fed_told.practices])
	_check(absi(fed_run.result.rest_minutes - fed_told.minutes) <= maxi(60, fed_told.minutes * 35 / 100), "about as long as told: %d minutes, told %d" % [fed_run.result.rest_minutes, fed_told.minutes])


func _test_budget_is_a_cap() -> void:
	var even: Dictionary = {&"unarmed": 14, &"liuh-ken": 12, &"sword": 14, &"parry": 14, &"dodge": 14, &"force": 14, &"fonxanforce": 14, &"chaos-steps": 14, &"fonxansword": 14}
	_stand(even, 300)
	var plan: TrainingPlan = _school.arrangement()
	var level_price: int = _school.level_price(&"sword")
	var likely: TrainingPlan.Estimate = plan.estimate(7)
	_check(level_price > 7 and likely.short and likely.lessons == 0 and int(likely.levels[&"unarmed"]) == 14 and int(likely.levels[&"liuh-ken"]) == 14, "told: 7 points pay no level (one costs %d); practice still closes up to 14" % level_price)
	var run: PlayerPlanRun = _walk(7)
	_check(_state.progression.potential_spent == 0 and run.training.stop == TrainingRun.Stop.BUDGET and run.result.budget_out, "seven set aside, none spent on half a level: %d" % _state.progression.potential_spent)
	_check(_state.skills.raw_level(&"unarmed") == 14 and _state.skills.raw_level(&"liuh-ken") == 14 and _progress(BY_LESSONS) == 0, "the practice went on for nothing, no lesson's progress left lying")
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(told.begins_with("潜能  花了 0 点 · 还剩 300 点") and told.contains("剩下的潜能不够再学一整级，先练到这里。"), "said so: %s" % told)
	# What it is given pays one level and part of the next: the one level, no more.
	_stand(even, 300)
	run = _walk(level_price + 3)
	_check(_state.progression.potential_spent == level_price and run.result.spent == level_price and _progress(BY_LESSONS) == 0, "%d given, a level costs %d: %d spent" % [level_price + 3, level_price, _state.progression.potential_spent])
	# The last point there is, where it pays a level: spent, and said.
	_stand({}, 1)
	run = _walk()
	_check(_state.progression.potential_spent == 1 and "\n".join(ColoredLine.texts(run.lines)).contains("潜能花完了，收手。"), "the last point, and it says the potential is out: %s" % [ColoredLine.texts(run.lines)])


## TEST-ONLY: the player's next reset falls in the first rest. Its gift must
## still be there after crossing several levels and practising for free.
func _test_budget_across_reset() -> void:
	_stand({&"unarmed": 5, &"liuh-ken": 5}, 50)
	_state.essence.current = 1
	var resets: WorldRoomResets = _session._player_resets
	for key: String in resets.rooms():
		resets._remaining_ms[key] = 1000
	var run: PlayerPlanRun = _walk(25)
	var total: int = _state.progression.potential
	var spent: int = _state.progression.potential_spent
	_check(total > 50 and _state.skills.raw_level(&"sword") > 0, "a reset and a level during the run")
	_check(spent > 15 and spent <= 25 and run.result.spent == spent, "only the lessons the 25 given pay, across levels: %d" % spent)
	_check(run.result.left == total - spent and run.result.budget_out, "what the rest brought stays in the purse")


## The lowest first, a level at a time: no skill is raised past one that could still be.
func _test_lowest_first() -> void:
	var levels: Dictionary = {&"unarmed": 6, &"sword": 2, &"parry": 4, &"dodge": 6, &"force": 6, &"fonxanforce": 6, &"liuh-ken": 6, &"chaos-steps": 6, &"fonxansword": 6}
	for budget: int in [1, 2, 5, 12, 30]:
		_stand(levels, 300)
		var run: PlayerPlanRun = _walk(budget)
		var lowest: int = 99
		var raised: int = 0
		for skill_id: StringName in BY_LESSONS:
			lowest = mini(lowest, _state.skills.raw_level(skill_id))
		for skill_id: StringName in BY_LESSONS:
			if _state.skills.raw_level(skill_id) > int(levels[skill_id]):
				raised = maxi(raised, _state.skills.raw_level(skill_id))
		_check(raised > 0 and raised <= lowest + 1 and _state.progression.potential_spent <= budget and _progress(BY_LESSONS) == 0, "%d given: raised to %d at most with the lowest at %d, %d spent" % [budget, raised, lowest, _state.progression.potential_spent])
		if budget == 1:
			_check(_state.skills.raw_level(&"sword") == 3 and _state.progression.potential_spent == 1 and run.training.stop == TrainingRun.Stop.BUDGET, "one point: 基本剑法, the lowest, a level")
	# Two stand level: the basic skill before the school's art.
	_stand({&"unarmed": 3, &"sword": 3, &"parry": 3, &"dodge": 3, &"force": 2, &"fonxanforce": 2, &"liuh-ken": 3, &"chaos-steps": 3, &"fonxansword": 3}, 300)
	_walk(1)
	_check(_state.skills.raw_level(&"force") == 3 and _state.skills.raw_level(&"fonxanforce") == 2, "基本内功 and 封山派内功 level at 2, one point: 基本内功 first")


func _test_waits_on_experience() -> void:
	var levels: Dictionary = {&"unarmed": 11, &"liuh-ken": 9, &"sword": 11, &"parry": 11, &"dodge": 11, &"force": 11, &"fonxanforce": 8, &"chaos-steps": 11, &"fonxansword": 11}
	_stand(levels, 300)
	_state.progression.combat_experience = 100 # TEST-ONLY: learn.c asks level³/10
	var plan: TrainingPlan = _school.arrangement()
	_check(plan.member(&"unarmed").how == TrainingPlan.How.NONE and plan.member(&"unarmed").quote.bound == LearnQuote.Bound.EXPERIENCE and plan.member(&"fonxanforce").lessons_to == 11, "基本拳脚 waits on 实战经验 at 11; 封山派内功 has three levels to go")
	var likely: TrainingPlan.Estimate = plan.estimate()
	var run: PlayerPlanRun = _walk()
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(_state.skills.raw_level(&"fonxanforce") == 11 and _state.skills.raw_level(&"liuh-ken") == 11 and _state.skills.raw_level(&"unarmed") == 11, "the others go on: 封山派内功 to 11, 柳家拳 practised to 11")
	_check(_state.progression.potential_spent == likely.lessons and likely.lessons > 0 and not likely.short and run.training.stop == TrainingRun.Stop.TARGET and run.result.next == &"experience", "as told, and what is next: %d spent, next %s" % [_state.progression.potential_spent, run.result.next])
	_check(told.contains("\n封山派内功 8→11 级\n") and told.contains("\n柳家拳 9→11 级\n") and told.contains("要再往上，得先攒实战经验。"), "and told so: %s" % told)
	_state.progression.combat_experience = 4000 # TEST-ONLY


func _test_stopped_midway() -> void:
	_stand({&"unarmed": 14, &"liuh-ken": 12}, 300)
	var run := PlayerPlanRun.new(_session, _school, _school.arrangement())
	for _step: int in 12:
		run.step()
	var spent: int = _state.progression.potential_spent
	run.cancel()
	run.finish()
	var told: String = "\n".join(ColoredLine.texts(run.lines))
	_check(spent >= 10 and spent == run.training.steps and _state.progression.potential_spent == spent and run.training.stop == TrainingRun.Stop.CANCELLED, "停止: what was learned stays, nothing more is spent: %d" % spent)
	_check(told.contains("你停了下来。") and not told.contains("说道") and not told.contains("下一步"), "told as stopped, no word of the master's: %s" % told)


func _test_looking_draws_nothing() -> void:
	_stand(LEVEL, 300)
	var stream: int = _lesson_stream()
	var essence: int = _state.essence.current
	var plan: TrainingPlan = _school.arrangement()
	plan.estimate()
	plan.estimate(1)
	var board: TeachBoard = TeachBoard.of(_school)
	for tile: TeachBoard.Tile in board.tiles:
		board.to_top(tile)
		board.way(tile)
	board.next_step()
	_check(board.tiles.size() == _school.teachable_skills().size() and board.plate_price() == plan.estimate().lessons, "the page reads the same arrangement: ◇%d" % board.plate_price())
	_check(_lesson_stream() == stream and _state.progression.potential_spent == 0 and _state.essence.current == essence and _state.skills.raw_level(&"unarmed") == 14, "looking draws nothing and changes nothing")


## The page: the number on 「请师父安排」 is the number spent; with it pointed at the tiles show
## where it takes them; after it the tiles that rose are tagged and the lines say what it came to.
func _test_page(tree: SceneTree) -> void:
	_stand(LEVEL, 300)
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	var board: TeachBoard = page.board
	var told: TrainingPlan.Estimate = board.estimate
	_check(page.panel.visible and not page.big_plate.disabled and page.big_plate.word == "请师父安排" and page.big_plate.price == told.lessons and told.lessons > 100, "「请师父安排 ◇%d」" % page.big_plate.price)
	_check(page.picked.is_empty() and page.plate_text.visible and page.plate_text.text == board.plate_line() and page.plate_text.text.contains("门"), "with nothing pointed at, what it does: %s" % page.plate_text.text)
	_check(told.minutes > 0 and page.after_text.text == "扣费后余 %d 潜能 · 约 %d 游戏分钟" % [300 - told.lessons, told.minutes], "the remaining potential and estimated game time: %s" % page.after_text.text)
	_check(page.potential_text.words == "潜能 300" and page.experience_text.words == "实战经验 4000" and page.ask_label.text == "「今天往哪边用功？不急，先说你想补哪一处。」", "the two numbers over the tiles, his standing word: %s / %s / %s" % [page.potential_text.words, page.experience_text.words, page.ask_label.text])
	# Pointed at, the tiles show where it takes them.
	page.big_plate.grab_focus()
	await tree.process_frame
	var rising: Array[StringName] = board.rising
	_check(rising.has(&"liuh-ken") and rising.has(&"sword") and not rising.has(&"literate") and page.grid.tiles[&"sword"].preview and page.grid.tiles[&"sword"].tile.arranged == int(told.levels[&"sword"]), "the tiles it raises show their level after it: 基本剑法 →%d" % int(told.levels[&"sword"]))
	_check(not page.grid.tiles[&"literate"].tile.arranged > page.grid.tiles[&"literate"].tile.level, "读书识字 is left as it is")
	var levels: Dictionary = {}
	for skill_id: StringName in rising:
		levels[skill_id] = _state.skills.raw_level(skill_id)
	_check(TestTeachPage.arrange(page) and not page.progress.running(), "pressed: done at once with no show asked for")
	var spent: int = _state.progression.potential_spent
	var as_told: bool = spent == told.lessons
	for skill_id: StringName in rising:
		as_told = as_told and _state.skills.raw_level(skill_id) == int(told.levels[skill_id])
	_check(as_told and RestRules.rested(_state), "what the plate said is what was spent and reached, and the run ends rested: ◇%d, %d spent" % [told.lessons, spent])
	var tagged: bool = page.result != null and page.result.rises.size() == rising.size()
	for skill_id: StringName in rising:
		tagged = tagged and page.grid.tiles[skill_id].rose == _state.skills.raw_level(skill_id) - int(levels[skill_id])
	_check(tagged and page.grid.tiles[&"literate"].rose == 0, "a red tag on every tile that rose, with how far")
	_check(page.result_text.visible and page.result_text.text.contains("门") and page.result_text.text.contains(" · 花 %d 潜能 · 过了" % spent), "what it came to, in a line: %s" % page.result_text.text)
	_check(page.said_text.text.begins_with("「") and page.said_text.text.ends_with("」") and not page.result.asked and page.result.said == page.said_text.text, "his word on it: %s" % page.said_text.text)
	# It is on the school's own art where one of them rose and the school has words for it (the
	# first such in the arrangement's order), not the words for any run.
	var family: FamilyDefinition = GameContent.catalog().family(&"family.fonxan")
	var about: StringName = &""
	for member: TrainingPlan.Member in _school.arrangement().members:
		if about.is_empty() and rising.has(member.skill_id) and family.training_skill_lines.has(member.skill_id):
			about = member.skill_id
	var of_art: Array = family.training_skill_lines.get(about, [])
	_check(not about.is_empty() and of_art.any(func(line: String) -> bool: return page.said_text.text == "「%s」" % line) and not family.training_lines.has(page.said_text.text.trim_prefix("「").trim_suffix("」")), "on %s, the school's own art that rose: %s" % [about, page.said_text.text])
	_check(_school.last_lines[0] == "潜能  花了 %d 点 · 还剩 %d 点" % [spent, _state.progression.potential - spent] and _school.last_lines.any(func(line: String) -> bool: return line.begins_with("照柳淳风的安排练了一趟")), "and the log has the run's own lines: %s" % [_school.last_lines])
	# Pressed again with nothing changed: no more to arrange, and the plate is dark.
	page.refresh()
	_check(page.board.plate_price() == 0 or page.board.plate_price() <= 300 - spent, "never a price past the potential at hand")
	_state.progression.potential = _state.progression.potential_spent # TEST-ONLY: nothing left
	page.result = null
	page.refresh()
	page._show_zone()
	# No potential, and practice has taken the arts as far as they go: nothing to arrange.
	var least: int = 0
	for tile: TeachBoard.Tile in page.board.tiles:
		if tile.mark == TeachBoard.Mark.SHORT and tile.short > 0 and (least == 0 or tile.short < least):
			least = tile.short
	_check(not page.board.plate_acts() and page.big_plate.disabled and page.big_plate.price == 0 and not TestTeachPage.arrange(page) and _state.progression.potential_spent == spent, "with nothing it would raise the big plate is dark and cannot be pressed (acts %s)" % page.board.plate_acts())
	_check(least > 0 and page.plate_text.visible and page.plate_text.text == "潜能不够再学一整级（最少还差 %d）" % least, "and says what is missing: %s" % page.plate_text.text)
	page.close_panel()
	await tree.process_frame


## A new disciple beside 柳淳风, as the plan's 第七节 walks it (凌雪: 悟性 30, 潜能 99, nothing
## learned, no 内力): ◇19 takes the five basic skills and 封山派内功 to 3 and 柳家拳 by a lesson and
## practice to 3; with 实战经验 2, ◇12 takes them to 4; with the 内力 a sitting gives (上限 50), ◇2
## opens 封山剑法 and 倒乱七星步法, practised to 4. The master's question comes with the first.
func _test_first_days(tree: SceneTree) -> void:
	_stand({}, 99)
	_state.progression.combat_experience = 0 # TEST-ONLY: a newcomer
	_state.recovery.inner_force.maximum = 0
	_state.recovery.inner_force.current = 0
	var question: FamilyQuestion = GameContent.catalog().family(&"family.fonxan").question
	_state.marks.erase(question.asked_mark) # TEST-ONLY: not asked yet
	_school.interact()
	await tree.process_frame
	var page: TeacherPanel = _school.ui
	_check(page.big_plate.price == 19 and page.plate_text.text == "七门各学到 3 级 · 花 19 潜能" and page.after_text.text == "扣费后余 80 潜能 · 约 %d 游戏分钟" % page.board.estimate.minutes, "the first visit: ◇19, %s, %s" % [page.plate_text.text, page.after_text.text])
	_check(page.locks_text.text == "两门上了锁：内力上限到 50 再教" and page.board.tile(&"fonxansword").mark == TeachBoard.Mark.LOCKED and page.board.tile(&"chaos-steps").mark == TeachBoard.Mark.LOCKED, "two locks, and why: %s" % page.locks_text.text)
	_check(page.board.tile(&"fonxansword").why == "内力上限到 50 再教（现在 0）" and not page.board.way(page.board.tile(&"fonxansword")).is_empty(), "pointed at, a lock says what it wants, what there is, and where to turn: %s / %s" % [page.board.tile(&"fonxansword").why, page.board.way(page.board.tile(&"fonxansword"))])
	var opens: TeachBoard.Tile = page.board.tile(&"liuh-ken")
	_check(opens.mark == TeachBoard.Mark.RISES and opens.opens and opens.price == 1 and opens.arranged == 3, "柳家拳: a lesson for its first level, practice from there: to %d" % opens.arranged)
	TestTeachPage.arrange(page)
	var first: Dictionary = _levels()
	_check(_state.progression.potential_spent == 19 and first == {&"unarmed": 3, &"sword": 3, &"parry": 3, &"dodge": 3, &"force": 3, &"fonxanforce": 3, &"liuh-ken": 3, &"fonxansword": 0, &"chaos-steps": 0}, "◇19: %s" % [first])
	_check(page.result_text.text.begins_with("七门到了 3 级 · 花 19 潜能 · 过了") and page.result.asked and page.said_text.text == "「%s」" % question.ask, "what it came to, and his question with it: %s / %s" % [page.result_text.text, page.said_text.text])
	_check(_state.skills.mapped_skill(&"force") == &"fonxanforce" and _state.skills.mapped_skill(&"unarmed") == &"liuh-ken" and RestRules.rested(_state), "what was learned is in use, and the newcomer is rested")
	# The same again: everything waits on 实战经验; the plate is dark and says so.
	page.refresh()
	_check(page.big_plate.disabled and page.result_text.visible, "nothing more for now: the plate is dark, the run's lines stay")
	page._point(&"sword")
	_check(page.board.tile(&"sword").mark == TeachBoard.Mark.TOP and page.why_text.text == "再往上：实战经验到 2（现在 0）" and page.why_text.visible, "基本剑法 says what it waits on: %s" % page.why_text.text)
	# 只学整级: with 实战经验 enough and a potential that pays no whole level of them, the next step
	# is not a lesson of his (his tiles say 「潜能差 N」): what needs no potential comes first, and
	# the lock points the same way.
	var purse_was: int = _state.progression.potential
	_state.progression.combat_experience = 300 # TEST-ONLY
	_state.progression.potential = _state.progression.potential_spent + 1 # TEST-ONLY
	page._point(&"")
	page.result = null
	page.refresh()
	page._show_zone()
	var force: TeachBoard.Tile = page.board.tile(&"force")
	_check(force.lesson and not force.paid and force.short > 0 and page.big_plate.disabled, "a potential of 1 pays no whole level of 基本内功 (short by %d)" % force.short)
	_check(page.next_text.text == "选中「封山剑法」后可打坐到 30" and page.board.way(page.board.tile(&"fonxansword")).is_empty(), "so the next step is not that lesson: the lock's own plate sits for it here, as far as the 内功 go now: %s / %s" % [page.next_text.text, page.board.way(page.board.tile(&"fonxansword"))])
	# (The 武学 page's first step is the same sitting: both price the next whole level.)
	var unasked: Array[MartialSteps.Step] = MartialChart.of(_state, GameContent.catalog()).next_steps(1)
	_check(unasked.size() == 1 and unasked[0].told() == "打坐：封山剑法要内力上限 50", "the 武学 page says the same: %s" % ("" if unasked.is_empty() else unasked[0].told()))
	_state.progression.potential = purse_was
	# 实战经验 2 (a spar or two).
	_state.progression.combat_experience = 2 # TEST-ONLY
	page._point(&"")
	page.result = null
	page.refresh()
	page._show_zone()
	# What is left counts the purse as it stands: a reset of the player's on the way may have put a
	# point in it (obj/user.c reset(): while fewer than 100 are unspent).
	var purse: int = _state.progression.potential - _state.progression.potential_spent
	_check(purse >= 80 and page.big_plate.price == 12 and page.plate_text.text == "七门各学到 4 级 · 花 12 潜能" and page.after_text.text == "扣费后余 %d 潜能 · 约 %d 游戏分钟" % [purse - 12, page.board.estimate.minutes], "实战经验 2: ◇12, %s, %s" % [page.plate_text.text, page.after_text.text])
	TestTeachPage.arrange(page)
	var second: Dictionary = _levels()
	_check(_state.progression.potential_spent == 31 and second == {&"unarmed": 4, &"sword": 4, &"parry": 4, &"dodge": 4, &"force": 4, &"fonxanforce": 4, &"liuh-ken": 4, &"fonxansword": 0, &"chaos-steps": 0}, "◇12: %s" % [second])
	_check(not page.result.asked and page.result_text.text.begins_with("七门到了 4 级 · 花 12 潜能"), "told, and the question is not asked twice: %s" % page.result_text.text)
	# Nothing more to arrange for now: the next step is named (the 武学 page's first), the way to the lock.
	_check(page.big_plate.disabled and page.result.next == "选中「封山剑法」后可打坐到 50" and page.next_text.text == page.result.next, "and what to do next: %s" % page.result.next)
	# Both 内功 at 4: sitting takes the 内力 to 50 (TEST-ONLY: set as the sitting leaves it), and the locks open.
	_check(CultivationService.exercise_cap(_state) >= 50, "the two 内功 at 4 let 打坐 reach 50: %d" % CultivationService.exercise_cap(_state))
	_state.recovery.inner_force.maximum = 50
	_state.recovery.inner_force.current = 50
	page.result = null
	page.refresh()
	page._show_zone()
	purse = _state.progression.potential - _state.progression.potential_spent
	_check(purse >= 68 and page.big_plate.price == 2 and page.plate_text.text == "两门各学到 4 级 · 花 2 潜能" and page.locks_text.text.is_empty() and page.after_text.text == "扣费后余 %d 潜能 · 约 %d 游戏分钟" % [purse - 2, page.board.estimate.minutes], "内力 50: the locks are open, ◇2, %s, %s" % [page.plate_text.text, page.after_text.text])
	var blade: TeachBoard.Tile = page.board.tile(&"fonxansword")
	_check(blade.mark == TeachBoard.Mark.RISES and blade.opens and blade.price == 1 and blade.arranged == 4, "封山剑法: a lesson for its first level, practice from there: to %d" % blade.arranged)
	var reckoned: TrainingPlan.Estimate = page.board.estimate
	TestTeachPage.arrange(page)
	var third: Dictionary = _levels()
	# The rests told are the rests made, though most of them are for 内力 (the ledger keeps what
	# each brings back as heal_up() does).
	_check(reckoned.rests >= 3 and reckoned.practices > 40 and _school.last_lines.any(func(line: String) -> bool: return line.contains("照柳淳风的安排练了一趟（其间歇了 %d 回" % reckoned.rests)), "the rests reckoned are the rests made, most of them for 内力: %d told; %s" % [reckoned.rests, _school.last_lines])
	# 32 practices each at 3 内力 a time, of the 50 at hand: the rests on the way bring it back
	# (歇的时候内力也回来), so one press takes both as far as their basic skills stand.
	_check(_state.progression.potential_spent == 33 and int(third[&"fonxansword"]) == 4 and int(third[&"chaos-steps"]) == 4, "◇2: %s" % [third])
	_check(page.result_text.text.begins_with("两门到了 4 级 · 花 2 潜能 · 过了") and RestRules.rested(_state), "told, and rested: %s" % page.result_text.text)
	_check(_state.skills.mapped_skill(&"sword") == &"fonxansword" and _state.skills.mapped_skill(&"dodge") == &"chaos-steps", "and both are in use")
	# No 内力 at hand and nothing to rest for: practice cannot begin, and the tile says what it wants.
	_state.skills.set_raw_level(&"fonxansword", 2) # TEST-ONLY
	_state.recovery.inner_force.current = 2
	page.result = null
	page.refresh()
	page._point(&"fonxansword")
	blade = page.board.tile(&"fonxansword")
	_check(blade.offer == null and blade.lesson and blade.mark == TeachBoard.Mark.RISES and blade.no_practice == "内力不够往上练：要 3（现在 2）", "内力 2, rested: no practice now, and why: %s" % blade.no_practice)
	_check(TestTeachPage.shows(page, page.one_plate) and not page.top_plate.visible and page._asides == [blade.no_practice], "only a lesson, with the reason beside it: %s" % [page._asides])
	# Short of 气 as well, the run would rest, and the rest brings 内力 back: practice is offered.
	_state.vitality.current = 40
	page.refresh()
	blade = page.board.tile(&"fonxansword")
	_check(blade.offer != null and blade.offer.ceiling == 4, "气 short too: the rests bring the 内力 back, practice to %d" % (blade.offer.ceiling if blade.offer != null else -1))
	_check(TestTeachPage.to_top(page, &"fonxansword") and _state.skills.raw_level(&"fonxansword") == 4 and RestRules.rested(_state), "and it does: 封山剑法 %d" % _state.skills.raw_level(&"fonxansword"))
	# A run of one of the school's own arts asked on his page: his word on that art after it.
	var words: Array = GameContent.catalog().family(&"family.fonxan").training_skill_lines[&"fonxansword"]
	_check(page.result != null and words.any(func(line: String) -> bool: return page.result.said == "「%s」" % line) and page.said_text.text == page.result.said and not page.result.asked, "and his word on 封山剑法 after it: %s" % page.result.said)
	_check(_school.last_lines.any(func(line: String) -> bool: return line.begins_with("柳淳风说道：") and words.any(func(word: String) -> bool: return line.contains(word))), "in the log too: %s" % [_school.last_lines])
	# A basic skill has no words of its own: nothing is said after a level of it.
	_state.progression.combat_experience = 4000 # TEST-ONLY: room over level 4
	_check(TestTeachPage.learn_level(page, &"sword") and _state.skills.raw_level(&"sword") == 5 and page.result != null and page.result.said.is_empty() and not page.said_text.visible, "基本剑法 a level: no word (%s)" % ("-" if page.result == null else page.result.said))
	# A missing pairing takes precedence over the practice cap in the same branch.
	_stand({&"sword": 4, &"parry": 4, &"fonxansword": 4, &"force": 4, &"fonxanforce": 4}, 99)
	_state.progression.combat_experience = 4000 # TEST-ONLY
	_state.skills.map_skill(&"sword", &"fonxansword")
	blade = TestTeachPage.choose(page, &"fonxansword")
	_check(page.board.related(blade) == &"fonxanforce" and not page.board.way(blade).contains("基本剑法"), "restore the required force pairing before suggesting more sword lessons: %s / %s / %s" % [blade.why, page.board.related(blade), page.board.way(blade)])
	# An art with two possible uses. Enabling it on 招架 already suffices to practise.
	_stand({&"sword": 1, &"parry": 3, &"fonxansword": 1, &"force": 4, &"fonxanforce": 4}, 99)
	_state.skills.map_skill(&"force", &"fonxanforce") # TEST-ONLY
	blade = TestTeachPage.choose(page, &"fonxansword")
	_check(blade.no_practice.contains("激发") and page.board.relation_line(blade).is_empty(), "no use enabled: ask for 激发 without requiring another level of 基本剑法")
	_state.skills.map_skill(&"parry", &"fonxansword") # TEST-ONLY
	blade = TestTeachPage.choose(page, &"fonxansword")
	_check(blade.offer != null and blade.offer.ceiling == 3 and page.board.related(blade) == &"parry", "enabled on 招架: practise to its level and link to it")
	page.close_panel()
	await tree.process_frame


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


## TEST-ONLY: the family's question is taken as asked (入门的一问 has its own suite): a run's lines
## begin with the run.
func _asked() -> void:
	_state.marks[GameContent.catalog().family(&"family.fonxan").question.asked_mark] = 1


## The levels of everything 柳淳风 arranges.
func _levels() -> Dictionary:
	var out: Dictionary = {}
	for member: TrainingPlan.Member in _school.arrangement().members:
		out[member.skill_id] = _state.skills.raw_level(member.skill_id)
	return out


## The learning progress `skills` hold in all.
func _progress(skills: Array[StringName]) -> int:
	var total: int = 0
	for skill_id: StringName in skills:
		total += _state.skills.learned_progress(skill_id)
	return total


## What the master arranges now, run to its end with at most `budget` potential (below 0: all at
## hand). TEST-ONLY: never left resting in the world here.
func _walk(budget: int = -1) -> PlayerPlanRun:
	var run := PlayerPlanRun.new(_session, _school, _school.arrangement(), budget)
	while run.step():
		_check_once(not run.resting(), "never left resting in the world here")
		if run.resting():
			run.cancel()
	run.finish()
	return run


func _frames(tree: SceneTree, count: int) -> void:
	for _frame: int in count:
		await tree.process_frame


func _check_once(ok: bool, label: String) -> void:
	if not ok and not _failures.has("training plan: " + label):
		_failures.append("training plan: " + label)


func _check(ok: bool, label: String) -> bool:
	_count += 1
	if not ok:
		_failures.append("training plan: " + label)
	return ok
