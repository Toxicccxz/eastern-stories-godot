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
## gets a card over the world — what they became, and where learning goes on —, however he takes
## them (asked, after his answer, on their oath, after his test). 请教一页 二: once it is read his
## 请教 page opens by itself (TeacherPanel.open_after_card()).
func _recruited_card(player: WorldPlayerRuntimeState) -> void:
	var family: FamilyDefinition = GameContent.catalog().family(player.state.family.family_id)
	if family == null or map.hud() == null:
		return
	# TRANSLATORS: the 拜师 card (前两小时 A): {master} the master, {family} the family, {generation} the generation in words (十四). The master's 请教 page opens by itself after it.
	map.hud().show_card(tr("{master}收下了你。\n\n你成了{family}第{generation}代弟子。往后向师父请教，就能学他会的武功：一格是一门功夫，按「请师父安排」，他把眼下能教的都教到头。").format({
		"master": tr(display_name()), "family": tr(family.display_name), "generation": ChineseNumber.of(player.state.family.generation),
	}))
	ui.open_after_card()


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
	if outcome == NpcApprenticeship.Outcome.RECRUITED:
		_recruited_card(player)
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
		elif result.recruit == NpcApprenticeship.Outcome.RECRUITED:
			_recruited_card(player)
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
	# The last blow is told: the master has taken the player in (the card, then his 请教 page).
	if index == result.steps.size() - 1 and result.recruit == NpcApprenticeship.Outcome.RECRUITED:
		_recruited_card(map.player_runtime())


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
	var asked: String = take_ask()
	return null if asked.is_empty() else TrainingLines.master_says(display_name(), asked)


## The same as he words it (authored; "" none), for the one that tells it its own way.
func take_ask() -> String:
	if _question == null:
		return ""
	var question: FamilyQuestion = _question
	_question = null
	var player: WorldPlayerRuntimeState = map.player_runtime()
	if player == null or player.state.marks.get(question.asked_mark, 0) != 0:
		return ""
	player.state.marks[question.asked_mark] = 1
	return question.ask


## What this master says of a run of `skill_id` asked on his page that went its way: his school's
## own lines for that art (families.json training.by_skill; `turn` picks among them). "" where it
## has none for it, or his question waits (word_due(): that is said first, with a lesson).
func art_word(skill_id: StringName, turn: int) -> String:
	var family: FamilyDefinition = GameContent.catalog().family(teaching().family_id) if teaching() != null else null
	if family == null or word_due() or not family.training_skill_lines.has(skill_id):
		return ""
	return family.training_line(skill_id, turn)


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
		trial.way = TrainingLines.WAY_TASK_TIME
	elif not RestRules.can_recover(state, fed):
		trial.bar = TrainingLines.SLIP_THIRSTY
		trial.way = RestLines.REFUSE_THIRSTY
	else:
		trial.resting = LessonTrial.Rests.SURE if fed else LessonTrial.Rests.LIKELY


## What a run of lessons in `skill_id` to level `target` with at most `budget` potential comes
## to, told beforehand (LearnEstimate): counted on a stand-in where lessons draw nothing (pacing
## learn_steady_gain: the run's own numbers; `whole`: whole levels only, DECISIONS「只学整级」),
## else reckoned from learn.c's average.
func estimate_learn(skill_id: StringName, target: int, budget: int, whole: bool = false) -> LearnEstimate:
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var state: CharacterState = map.player_runtime().state
	var trial: LessonTrial = lesson_trial() if pacing.learn_steady_gain else null
	if trial != null:
		return LearnEstimate.by_trial(state, trial, skill_id, target, budget, pacing, whole)
	var cost: int = LearnService.base_essence_cost(npc.character_state.attributes.intelligence, state.attributes.intelligence)
	return LearnEstimate.of(state, skill_id, cost, target, budget, pacing)


## 请教一页 二 (DECISIONS「只学整级」): what one more whole level of `skill_id` costs here, in
## potential — its lessons taken on a stand-in that could pay for them (LessonTrial.take_level()),
## so a page can say how much is missing. 0 where a lesson gives nothing now (quote() says why) or
## the price cannot be told beforehand (no learn_steady_gain: ES2's draw).
func level_price(skill_id: StringName) -> int:
	if not GameContent.catalog().pacing().learn_steady_gain:
		return 0
	var trial: LessonTrial = lesson_trial()
	if trial == null:
		return 0
	# A price is asked whether or not 精 pays for it now: the run rests, or the page says it cannot.
	trial.resting = LessonTrial.Rests.SURE
	var level: int = trial.student.skills.raw_level(skill_id)
	# improve_skill(): never more points than the level's square and one over.
	trial.fund((level + 1) * (level + 1) + 2)
	return trial.take_level(skill_id)


## 练习 of `skill_id` held beside this teacher (his hand lent, the run ending rested), through the
## use that takes it furthest now (PracticeOffer); null where practice raises nothing now.
func practice_offer(skill_id: StringName) -> PracticeOffer:
	if not can_teach() or map.session == null:
		return null
	var arts: PlayerMartialArts = map.session.martial_arts()
	var offer: PracticeOffer = PracticeOffer.of_skill(
		map.player_runtime().state, GameContent.catalog(), skill_id,
		func(use_id: StringName) -> PracticeResult: return arts.preview_practice(use_id, true),
		_spot_percent, rests_fed(),
	)
	if offer != null:
		offer.ends_rested = true
	return offer


## 歇的时候内力也回来 (DECISIONS): a run beside this teacher rests by itself and the school feeds
## its rests (lesson_trial(): LessonTrial.Rests.SURE), so they bring 内力 and 法力 back as well.
func rests_fed() -> bool:
	var session: WorldSessionController = map.session
	if session == null or not can_teach():
		return false
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	if not pacing.training_auto_rest or not WorldSessionController.rest_offered():
		return false
	return not TrainingRun.rest_held_back(map.player_runtime().state) and session.school_feeds()


## What holds 练习 of `skill_id` beside this teacher under its next level for want of 内力 or 法力
## (PracticeOffer.held(): which, and how much the level asks at hand); null where practice has a
## level to give or something else holds it.
func practice_held(skill_id: StringName) -> PracticeEstimate:
	if not can_teach() or map.session == null:
		return null
	var arts: PlayerMartialArts = map.session.martial_arts()
	return PracticeOffer.held(
		map.player_runtime().state, GameContent.catalog(), skill_id,
		func(use_id: StringName) -> PracticeResult: return arts.preview_practice(use_id, true),
		_spot_percent, rests_fed(),
	)


## What practice <use> beside this teacher is refused for now (its own result: no 内力, no
## water …), where `skill_id` is enabled on a use; null: not refused, or enabled on none.
func practice_refusal(skill_id: StringName) -> PracticeResult:
	var skill: SkillDefinition = GameContent.catalog().skill(skill_id)
	if skill == null or not can_teach() or map.session == null:
		return null
	var state: CharacterState = map.player_runtime().state
	for use_id: StringName in skill.valid_enabled_uses():
		if state.skills.mapped_skill(use_id) != skill_id:
			continue
		var preview: PracticeResult = map.session.martial_arts().preview_practice(use_id, true)
		if preview != null and preview.failure_reason != PracticeResult.FailureReason.NONE and not TrainingRun.rest_mends_practice(preview, rests_fed()):
			return preview
	return null


## The place's percent for 练习 through `use_id` here (DECISIONS「练功的地方」; 100: none).
func _spot_percent(use_id: StringName) -> int:
	var spot: PracticeSpotDefinition = null if map.session == null else map.session.practice_spot(&"practice", use_id)
	return 100 if spot == null else spot.percent


## 请教一页 二 (DECISIONS「师父的安排」): what this teacher arranges for the player now — every
## martial skill he teaches them, as far as it goes (TrainingPlan) —, or null when he cannot be
## asked. What 实战经验 does not gate (读书识字, 道术 …: LearnQuote) is not his to arrange: one
## would take all the potential there is; the page asks those a level at a time. Nothing is
## changed or drawn by looking.
func arrangement() -> TrainingPlan:
	if not can_teach() or map.world_interaction_random_source() == null or map.session == null:
		return null
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = map.player_runtime().state
	var members: Array[TrainingPlan.Member] = []
	for skill_id: StringName in teachable_skills():
		var skill: SkillDefinition = catalog.skill(skill_id)
		if skill != null and skill.skill_type == SkillDefinition.Type.MARTIAL:
			members.append(_plan_member(skill, quote(skill_id), state))
	var plan: TrainingPlan = TrainingPlan.of(members, state, catalog)
	var arts: PlayerMartialArts = map.session.martial_arts()
	plan.trials = lesson_trial
	plan.previews = func(as_state: CharacterState, use_id: StringName) -> PracticeResult:
		return arts.preview_practice_as(as_state, use_id, true)
	plan.spots = _spot_percent
	plan.fed = rests_fed()
	return plan


## One skill of the arrangement as it stands now: the teacher's quote, a lesson's 精, and whether
## practice_skill() raises it (a school's art with a practice of its own).
func _plan_member(skill: SkillDefinition, quoted: LearnQuote, state: CharacterState) -> TrainingPlan.Member:
	var member := TrainingPlan.Member.new()
	member.skill_id = skill.skill_id
	member.quote = quoted
	var teacher_int: int = npc.character_state.attributes.intelligence
	if teacher_int != 0 and state.attributes.intelligence != 0:
		member.cost = LearnService.base_essence_cost(teacher_int, state.attributes.intelligence)
	var policy: PracticePolicy = skill.practice_policy()
	member.by_practice = skill.kind == SkillDefinition.Kind.SPECIALIZED and policy != null and not policy is UnpracticeablePracticePolicy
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
