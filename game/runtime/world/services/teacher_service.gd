class_name TeacherService
extends NpcService

## cmds/std/learn.c and apprentice.c with an NPC that teaches: whoever its family
## or recognize_apprentice() admits learns the skills it has that skills.json
## defines (NpcTeacher); a master with an attempt_apprentice() rule takes
## apprentices (NpcApprenticeship). Its lines go to the log; the panel shows the
## student's skills and the last lines. Enabling is the player's own (武学 page).
var ui: TeacherPanel
var last_learn: LearnResult
var last_lines: Array[String] = []
## last_lines with their colours (a quiet learn's, for the continuous run).
var last_colored: Array[ColoredLine] = []


## 练功 四 (DECISIONS「入门的一问」): the family's question a lesson just called for, told with the
## next thing said (take_word()); not saved: a lesson and its telling are one stretch of play.
var _question: FamilyQuestion
## 学会就用上 (DECISIONS「学会就用上」): what the last lesson put to use (null: nothing), for the one
## that tells it (request_learn() itself, or the run a quiet lesson belongs to).
var last_taken_up: LearnedArt


func bind_npc(p_map: WorldMapController, p_npc: NpcRuntimeState) -> void:
	super.bind_npc(p_map, p_npc)
	ui = TeacherPanel.new()
	ui.name = "TeachingUI"
	ui.configure(self)
	add_child(ui)


func verb() -> String:
	return tr("请教")


func requires_idle() -> bool:
	return true


func interact() -> void:
	ui.interact()


func can_teach() -> bool:
	return in_reach()


## Beside the body, and it teaches the player now (its `teaches_when`: 潘军禅 only once both of
## the 天邪派's masters are gone). While it does not, it offers nothing: no 请教, no 拜师.
func in_reach() -> bool:
	return super.in_reach() and teaching() != null and teaching().teaches_for(map.player_runtime().state)


func teaching() -> NpcTeaching:
	return npc.definition().teaching()


func teachable_skills() -> Array[StringName]:
	return NpcTeacher.taught_to(npc.definition(), GameContent.catalog(), map.player_runtime().state)


func takes_apprentices() -> bool:
	return teaching() != null and teaching().apprentice != null and teaching().teaches_for(map.player_runtime().state)


## apprentice <npc>; living(ob) first ("你必须先把…弄醒。"). A master that answers later
## starts its call_out (NpcApprenticeship.Outcome.ANSWER_DUE); answer_apprentice() follows.
func request_apprentice() -> NpcApprenticeship.Outcome:
	last_lines = []
	if not can_teach() or not takes_apprentices():
		return NpcApprenticeship.Outcome.AUTHORITY_FAILURE
	if npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		_say([tr("你必须先把%s弄醒。") % tr(display_name())])
		return NpcApprenticeship.Outcome.AUTHORITY_FAILURE
	var player: WorldPlayerRuntimeState = map.player_runtime()
	var request: NpcApprenticeship = player.apprenticeship_request
	request.affords = map.player_can_afford
	var outcome: NpcApprenticeship.Outcome = player.request_apprenticeship(
		npc.definition(), GameContent.catalog().family(teaching().family_id), int(Time.get_unix_time_from_system()),
		map.npc_life.apprentice_answer_due(npc),
	)
	if outcome == NpcApprenticeship.Outcome.ANSWER_DUE:
		map.npc_life.start_apprentice_answer(npc, teaching().apprentice.answer_after)
	var lines: Array[ColoredLine] = []
	for line: String in request.lines:
		lines.append(ColoredLine.new(line))
	if outcome == NpcApprenticeship.Outcome.ATTACKED:
		# juechen/master.c: its chat line, shouted in the room (HIC, modern fixes II), grin
		# (prints nothing), kill_ob(ob).
		lines.append(ColoredLine.new(request.chat_line, ColoredLine.HIC))
		_say_colored(lines)
		map.npc_kills_player(npc)
		return outcome
	_say_colored(lines)
	if outcome == NpcApprenticeship.Outcome.RECRUITED:
		_recruited_card(player)
	return outcome


## Native (前两小时 A; DECISIONS「新手链与当前目标」): the moment the master takes the player
## gets a card over the world — what they became, and where learning goes on.
func _recruited_card(player: WorldPlayerRuntimeState) -> void:
	var family: FamilyDefinition = GameContent.catalog().family(player.state.family.family_id)
	if family == null or map.hud() == null:
		return
	# TRANSLATORS: the 拜师 card (前两小时 A): {master} the master, {family} the family, {generation} the generation in words (十四).
	map.hud().show_card(tr("{master}收下了你。\n\n你成了{family}第{generation}代弟子。往后向师父请教，就能学他会的武功；请教页写着每门能学到几级，武学页能打坐练内力。").format({
		"master": tr(display_name()), "family": tr(family.display_name), "generation": ChineseNumber.of(player.state.family.generation),
	}))


## taolord.c do_recruit(), when its call_out is due with the player before it
## (WorldMapNpcLife): its say, and its recruit or refusal. An open panel shows the lines.
## A player lying unconscious reads nothing (NpcApprenticeship.answer()).
func answer_apprentice(awake: bool = true) -> NpcApprenticeship.Outcome:
	last_lines = []
	if not takes_apprentices():
		return NpcApprenticeship.Outcome.AUTHORITY_FAILURE
	var player: WorldPlayerRuntimeState = map.player_runtime()
	player.apprenticeship_request.affords = map.player_can_afford
	var outcome: NpcApprenticeship.Outcome = player.apprenticeship_answer(
		npc.definition(), GameContent.catalog().family(teaching().family_id), int(Time.get_unix_time_from_system()), awake,
	)
	_say(player.apprenticeship_request.lines)
	if awake:
		ui.show_answer()
	if outcome == NpcApprenticeship.Outcome.RECRUITED:
		_recruited_card(player)
	return outcome


## The master takes apprentices by an oath (萧辟尘), asked the player for it and is
## awake (an unconscious NPC's command() does nothing).
func awaits_oath() -> bool:
	return (
		takes_apprentices() and teaching().apprentice.kind == NpcTeaching.Kind.OATH
		and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and map.player_runtime().apprenticeship_request.awaits_oath(npc.definition().definition_id)
	)


## The master's accept test can be taken (champion.c's accept test): it takes
## apprentices by a test, is awake and free to strike (not in a fight), and the test
## would change something: the player is not its apprentice already (it would only end
## in 好徒儿) and it has not offered already (拜师 takes them; owner: not offered). A
## master with checks tests only those they pass (elon.c's do_accept() says 老身不收男徒!
## to a man and nothing to one short of 100000 combat_exp; DECISIONS 晚月庄 D).
func offers_trial() -> bool:
	var request: NpcApprenticeship = map.player_runtime().apprenticeship_request
	return (
		takes_apprentices() and teaching().apprentice.kind == NpcTeaching.Kind.TRIAL
		and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		and npc.combat_available and not npc.relationship.is_fighting()
		and not NpcApprenticeship.is_master_of(map.player_runtime().state, npc.definition())
		and not request.is_offered(npc.definition().definition_id)
		and NpcApprenticeship.qualifies(map.player_runtime().state, teaching().apprentice)
		and not map.npc_life.trial_running(npc)
	)


## swear (master.c do_swear()): the oath ES2 accepts, from the owner's fixed button.
func swear_oath() -> NpcApprenticeship.Outcome:
	last_lines = []
	if not can_teach() or not awaits_oath():
		return NpcApprenticeship.Outcome.AUTHORITY_FAILURE
	var player: WorldPlayerRuntimeState = map.player_runtime()
	var outcome: NpcApprenticeship.Outcome = player.swear_oath(
		npc.definition(), GameContent.catalog().family(teaching().family_id), int(Time.get_unix_time_from_system()),
	)
	_say(player.apprenticeship_request.lines)
	return outcome


## accept test (champion.c do_accept()): the master's blows (NpcApprenticeTrial), each
## a do_attack() outside any fight; a player whose kee went below zero falls on the
## heart beat that follows (char.c), run here at once. All three blows are struck now, as
## ES2 does; a passed test is then told blow by blow, pacing.json's trial_blow_ms apart
## (WorldMapNpcLife's call_out; DECISIONS「响应性」): nothing can happen between its blows.
## A failed one is told at once with the fall it brings.
func take_trial() -> NpcApprenticeTrial.Result:
	last_lines = []
	if not can_teach() or not offers_trial():
		return NpcApprenticeTrial.Result.new()
	var player: WorldPlayerRuntimeState = map.player_runtime()
	var result: NpcApprenticeTrial.Result = _strike_trial()
	# A failed test is the master's refusal: a request waiting on it is over (DECISIONS 山烟寺 C).
	if result.outcome == NpcApprenticeTrial.Outcome.FAILED:
		player.apprenticeship_request.end_request(npc.definition().definition_id)
	var spacing: float = GameContent.catalog().pacing().trial_blow_seconds
	if spacing <= 0.0 or result.outcome != NpcApprenticeTrial.Outcome.PASSED or result.steps.size() < 2:
		_say_colored(result.lines)
		if player.state.life_threshold() != CharacterState.LifeThreshold.ACTIVE:
			map.player_fall_below_zero()
		return result
	tell_blow(result, 0)
	map.npc_life.start_trial(npc, tell_blow, result, spacing)
	return result


## A passed test told up to blow `index`: that blow's lines in the log, all so far on the panel.
func tell_blow(result: NpcApprenticeTrial.Result, index: int) -> void:
	if index < 0 or index >= result.steps.size():
		return
	var told: Array[ColoredLine] = []
	told.assign(result.steps[index])
	_say_colored(told)
	var so_far: Array[String] = []
	for step: int in index + 1:
		var lines: Array[ColoredLine] = []
		lines.assign(result.steps[step])
		so_far.append_array(ColoredLine.texts(lines))
	last_lines = so_far
	ui.show_answer()


func _strike_trial() -> NpcApprenticeTrial.Result:
	var player: WorldPlayerRuntimeState = map.player_runtime()
	var master: NpcDefinition = npc.definition()
	var family: FamilyDefinition = GameContent.catalog().family(teaching().family_id)
	var cast: BattlePresentationProjection = BattleProjectionBuilder.cast_of(map.session, [npc.character_id])
	var narrator := BattleNarrator.new()
	var modifiers: CombatRoundModifiers = teaching().apprentice.blow_modifiers()
	var attack := func() -> Variant:
		var seen: Array[ColoredLine] = []
		var blow: CombatSliceOpportunityResult = map.attack_player_outside_fight(npc, modifiers)
		if blow == null:
			return null
		for line: BattleNarrationLine in narrator.attack_chain(blow.forward_result, blow.chain_result, cast, blow.post_action_lines(), blow.reverse_post_action_lines()):
			seen.append(ColoredLine.new(line.text, line.color))
		return seen
	var stands := func() -> bool:
		var location: WorldLocationState = player.world_location()
		return (
			player.state.vitality.current >= 0 and player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
			and location != null and location.zone_id == npc.world_location().zone_id
		)
	var recruit := func() -> NpcApprenticeship.Outcome:
		return player.recruited_by(master, family, int(Time.get_unix_time_from_system()))
	return NpcApprenticeTrial.run(teaching().apprentice, player.apprenticeship_request, attack, stands, recruit)


func cancel_apprentice() -> NpcApprenticeship.Outcome:
	last_lines = []
	if not can_teach():
		return NpcApprenticeship.Outcome.AUTHORITY_FAILURE
	var request: NpcApprenticeship = map.player_runtime().apprenticeship_request
	var outcome: NpcApprenticeship.Outcome = request.cancel()
	_say(request.lines)
	return outcome


## learn <skill> from <npc>, with fresh facts on every request. `quiet` (a continuous
## run's step, PlayerTrainingRun) keeps the lines in last_lines and last_colored only.
func request_learn(skill_id: StringName, quiet: bool = false) -> LearnResult:
	last_lines = []
	last_colored = []
	last_taken_up = null
	var catalog: ContentCatalog = GameContent.catalog()
	var random: WorldInteractionRandomSource = map.world_interaction_random_source()
	if not teachable_skills().has(skill_id) or not can_teach() or random == null:
		last_learn = LearnResult.new(skill_id)
		last_learn.failure_reason = LearnResult.FailureReason.TEACHER_UNAVAILABLE
		return last_learn
	var player: WorldPlayerRuntimeState = map.player_runtime()
	var context: TeachingContext = NpcTeacher.context(npc, skill_id, true, player.relationship.is_fighting(), random, _worn_armor_types())
	var skill: SkillDefinition = catalog.skill(skill_id)
	var level_before: int = player.state.skills.raw_level(skill_id)
	last_learn = LearnService.learn(
		player.state, context, skill, learn_policies().policy_for(skill_id), map.encounter_skill_effect_registry(), random,
		catalog.pacing().learn_steady_gain,
	)
	_note_question(player.state, skill_id, level_before)
	var respect: String = RankWords.query_respect(player.state.gender, player.facts.age, player.state.affiliation.class_id)
	var lines: Array[ColoredLine] = LearnLines.colored(last_learn, display_name(), skill, player.state, context, respect)
	# 学会就用上: the skill's first level puts to use what waited for it.
	if catalog.pacing().learned_art_enables and level_before == 0 and player.state.skills.raw_level(skill_id) > 0:
		last_taken_up = LearnedArt.take_up(player.state, catalog, skill)
		if not quiet:
			lines.append_array(TrainingLines.taken_up(last_taken_up))
	if quiet:
		last_colored = lines
		last_lines = ColoredLine.texts(lines)
	else:
		# A lesson told by itself is told with the master's word, if this one called for it.
		var word: ColoredLine = take_word()
		if word != null:
			lines.append(word)
		_say_colored(lines)
	return last_learn


## 练功 四 (DECISIONS「入门的一问」): the lesson just given first gave the player the skill their
## family's question hangs on: the master has a word to say with what is told next.
func _note_question(state: CharacterState, skill_id: StringName, level_before: int) -> void:
	var family: FamilyDefinition = GameContent.catalog().family(state.family.family_id)
	if family == null or family.question == null:
		return
	if family.question.asks(state, npc.definition().definition_id, skill_id, level_before, state.skills.raw_level(skill_id)):
		_question = family.question


## 练功 四: the master has a word waiting (a run's own word gives way to it).
func word_due() -> bool:
	return _question != null


## 练功 四: the master's waiting word, as a line told now (null: none): said once in a life (its
## mark is set as it is told, so one who never read it hears nothing of what follows from it).
func take_word() -> ColoredLine:
	if _question == null:
		return null
	var question: FamilyQuestion = _question
	_question = null
	var player: WorldPlayerRuntimeState = map.player_runtime()
	if player == null or player.state.marks.get(question.asked_mark, 0) != 0:
		return null
	player.state.marks[question.asked_mark] = 1
	return TrainingLines.master_says(display_name(), question.ask)


## How far the player can learn <skill> from <npc> and why not further (LearnQuote),
## nothing changed and no draw from the world's random source, or null.
func quote(skill_id: StringName) -> LearnQuote:
	if not teachable_skills().has(skill_id) or not can_teach() or map.world_interaction_random_source() == null:
		return null
	var player: WorldPlayerRuntimeState = map.player_runtime()
	return LearnQuote.of(player.state, trial_context(skill_id), GameContent.catalog().skill(skill_id), learn_policies().policy_for(skill_id))


## valid_learn() as this teacher's lessons ask it: every skill's own rule, but for what the hands
## hold where the teacher lends a hand (pacing teacher_lends_hand; DECISIONS「跟师父学不看手里拿什么」).
static func learn_policies() -> SkillLearnPolicyRegistry:
	return SkillLearnPolicyRegistry.known(GameContent.catalog().pacing().teacher_lends_hand)


## The facts a lesson of `skill_id` is asked with when nothing is to change: the recognition
## policy draws its refusal line, so its random source is one of its own, not the world's.
func trial_context(skill_id: StringName) -> TeachingContext:
	var player: WorldPlayerRuntimeState = map.player_runtime()
	return NpcTeacher.context(npc, skill_id, true, player.relationship.is_fighting(), WorldInteractionRandomSource.new(), _worn_armor_types())


## This teacher's lessons to take on a stand-in of the player (LessonTrial; DECISIONS「请教的价钱
## 是准的」), a fresh one each time; null when he cannot be asked now.
func lesson_trial() -> LessonTrial:
	if not can_teach() or map.world_interaction_random_source() == null:
		return null
	var catalog: ContentCatalog = GameContent.catalog()
	var taught: Array[StringName] = teachable_skills()
	var trial := LessonTrial.new(map.player_runtime().state, catalog, learn_policies(), map.encounter_skill_effect_registry(), func(skill_id: StringName) -> TeachingContext:
		return trial_context(skill_id) if taught.has(skill_id) else null)
	trial.enables = catalog.pacing().learned_art_enables
	_say_rests(trial)
	return trial


## How a run beside this teacher rests where a step cannot be paid (PlayerTrainingRun._rest()),
## for the trial that stands for it. No rest to take: 自动歇 off or not offered, a timed errand
## holding it back (TrainingRun.rest_held_back()), no water and no board (RestRules.refusal()).
## Sure: the school's own board feeds the rest (WorldSessionController.school_feeds()); else it
## lasts while the water does.
func _say_rests(trial: LessonTrial) -> void:
	var session: WorldSessionController = map.session
	if session == null:
		return
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var state: CharacterState = map.player_runtime().state
	var fed: bool = session.school_feeds()
	trial.resting = LessonTrial.Rests.NONE
	if not pacing.training_auto_rest or not WorldSessionController.rest_offered():
		return
	if TrainingRun.rest_held_back(state):
		trial.bar = TrainingLines.SLIP_TASK_TIME
	elif not RestRules.can_recover(state, fed):
		trial.bar = TrainingLines.SLIP_THIRSTY
	else:
		trial.resting = LessonTrial.Rests.SURE if fed else LessonTrial.Rests.LIKELY


## What a run of lessons in `skill_id` to level `target` with at most `budget` potential comes
## to, told beforehand (LearnEstimate): counted on a stand-in where lessons draw nothing (pacing
## learn_steady_gain: the run's own numbers), else reckoned from learn.c's average.
func estimate_learn(skill_id: StringName, target: int, budget: int) -> LearnEstimate:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var state: CharacterState = map.player_runtime().state
	var trial: LessonTrial = lesson_trial() if pacing.learn_steady_gain else null
	if trial != null:
		return LearnEstimate.by_trial(state, trial, skill_id, target, budget, pacing)
	var cost: int = LearnService.base_essence_cost(npc.character_state.attributes.intelligence, state.attributes.intelligence)
	return LearnEstimate.of(state, skill_id, cost, target, budget, pacing)


## The roads this teacher's 请教 page offers the player now (练功 三; DECISIONS「修炼帖」): a
## TrainingPlan for each path of training_paths.json that gathers something he teaches and has
## something to gain now; 「都补上」 only when the potential at hand likely pays for all of it and
## there is a choice it spares. Nothing is changed or drawn by looking.
func training_plans() -> Array[TrainingPlan]:
	var out: Array[TrainingPlan] = []
	var catalog: ContentCatalog = GameContent.catalog()
	if not can_teach() or map.world_interaction_random_source() == null:
		return out
	var state: CharacterState = map.player_runtime().state
	var quotes: Dictionary[StringName, LearnQuote] = {}
	var whole: TrainingPlan = null
	for entry: Array in TrainingPlan.gather(catalog.training_paths(), teachable_skills(), state, catalog):
		var members: Array[TrainingPlan.Member] = []
		for skill_id: StringName in entry[2]:
			if not quotes.has(skill_id):
				quotes[skill_id] = quote(skill_id)
			members.append(_plan_member(skill_id, quotes[skill_id], state, catalog))
		var plan: TrainingPlan = TrainingPlan.of(entry[0], entry[1], members, state, catalog.pacing())
		plan.trials = lesson_trial
		if not plan.open():
			continue
		if plan.path.whole:
			whole = plan
		else:
			out.append(plan)
	# All of it at once only where that spares a choice between two roads and can be paid for.
	if whole != null and out.size() > 1 and whole.covered():
		out.push_front(whole)
	return out


## One skill of a plan as it stands now: the teacher's quote, a lesson's 精, and the practice that
## would raise it (through which use, or what stands in its way).
func _plan_member(skill_id: StringName, quoted: LearnQuote, state: CharacterState, catalog: ContentCatalog) -> TrainingPlan.Member:
	var member := TrainingPlan.Member.new()
	member.skill_id = skill_id
	member.quote = quoted
	var teacher_int: int = npc.character_state.attributes.intelligence
	if teacher_int != 0 and state.attributes.intelligence != 0:
		member.cost = LearnService.base_essence_cost(teacher_int, state.attributes.intelligence)
	var skill: SkillDefinition = catalog.skill(skill_id)
	var policy: PracticePolicy = skill.practice_policy()
	if skill.kind != SkillDefinition.Kind.SPECIALIZED or policy == null or policy is UnpracticeablePracticePolicy or state.skills.raw_level(skill_id) <= 0:
		return member
	# Every use it is enabled on: the plan practises it through the one that takes it furthest.
	var session: WorldSessionController = map.session
	var mapped: bool = false
	for use_id: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(use_id) != skill_id:
			continue
		mapped = true
		# Beside the teacher (the run's practice is held here: his hand is lent).
		var preview: PracticeResult = session.martial_arts().preview_practice(use_id, true)
		if preview == null:
			continue
		if preview.failure_reason != PracticeResult.FailureReason.NONE and not TrainingRun.rest_mends_practice(preview):
			if member.refused == null:
				member.refused = preview
			continue
		member.practice_uses.append(use_id)
		var spot: PracticeSpotDefinition = session.practice_spot(&"practice", use_id)
		member.practice_spots[use_id] = 100 if spot == null else spot.percent
	member.unmapped = not mapped
	if not member.practice_uses.is_empty():
		member.refused = null
		member.practice_policy = policy
	return member


## What learn <skill> from <npc> would do now, nothing changed and no draw from the world's
## random source (LearnPreview), or null when it cannot be asked.
func preview_learn(skill_id: StringName) -> LearnResult:
	var catalog: ContentCatalog = GameContent.catalog()
	# request_learn()'s own gate, the world's random source included.
	if not teachable_skills().has(skill_id) or not can_teach() or map.world_interaction_random_source() == null:
		return null
	var player: WorldPlayerRuntimeState = map.player_runtime()
	return LearnPreview.next(player.state, trial_context(skill_id), catalog.skill(skill_id), learn_policies().policy_for(skill_id))


## The armor types the player wears (番坊 D: 铁盾剑法 wants a shield on the arm).
func _worn_armor_types() -> Array[StringName]:
	var types: Array[StringName] = []
	if map == null or map.session == null:
		return types
	for row: PlayerInventoryRowProjection in map.session.player_inventory_rows():
		if row.equipment_slot == PlayerInventoryRowProjection.EquipmentSlot.WORN and not row.armor_type.is_empty() and not types.has(row.armor_type):
			types.append(row.armor_type)
	return types


func _say(lines: Array[String]) -> void:
	var colored: Array[ColoredLine] = []
	for line: String in lines:
		colored.append(ColoredLine.new(line))
	_say_colored(colored)


func _say_colored(lines: Array[ColoredLine]) -> void:
	last_colored = lines
	last_lines = ColoredLine.texts(lines)
	if map.session != null and not lines.is_empty():
		map.session.shared_ui().append_colored_lines(lines)
