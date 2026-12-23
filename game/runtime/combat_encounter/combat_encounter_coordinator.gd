class_name CombatEncounterCoordinator
extends RefCounted

const ENCOUNTER_ID_PREFIX: String = "encounter:"

var _session: WorldSessionController
var _world_gate: WorldSimulationGate
var _active_encounter: CombatEncounter
var _active_scheduler: CombatEncounterScheduler
var _tactical_registry := CombatTacticalActionRegistry.new()
var _resolution: CombatEncounterResolution
var _last_completion: CombatEncounterCompletionResult
var _unspent_at_start: int = 0
## The player's numbers as the active fight began (CombatSparSummary.snapshot), and the last
## spar's summary once it ended (the card after it).
var _player_at_start: Dictionary = {}
var _spar_summary: CombatSparSummary
## 练功 四 (DECISIONS「入门的一问」): the question whose echo the active fight was told to give.
var _echo: FamilyQuestion
var _completed_feedback: CombatCompletedFeedback
var _entry_sequence: int = 0
var _last_abort_detail: String = ""
## What the world printed as the active (or last) fight began; see note_opening().
var _opening_encounter_id: StringName = &""
var _opening_lines: Array[String] = []
## The names of those whose kill_ob() warned the player (CombatKillWarning merges them).
var _opening_warning_names: Array[String] = []
## Where a spell took the player as they left the last fight (dun.c), until the session
## has moved them there (no new fight starts meanwhile); and which fight they left so.
var _departure: StringName = &""
var _departed_encounter_id: StringName = &""
## The last fight an NPC walked out of (go.c in a fight, CombatNpcChat._walk_out()).
var _walked_out_encounter_id: StringName = &""
## 战斗拍数 D (DECISIONS「战斗拍数 D」): the guide whose lesson the active fight is (a LESSON
## encounter: three harmless rounds, its lines as the rounds begin, one verdict after).
var _lesson_guide: FamilyDefinition.SchoolGuide
var _lesson_guide_id: StringName = &""
## 师娘彩蛋 花紫会 H2: the last lesson that ended as a trial with a goal (concluded_trial()).
var _concluded_trial_id: StringName = &""
## 师娘彩蛋 花紫会 H2: the two relationships a running trial marked (CombatRelationshipState.trial_with).
var _trial_relationships: Array[CombatRelationshipState] = []
## How many rounds a guide's lesson runs.
const LESSON_ROUNDS: int = 3

## Fights aborted by a failure (see _abort_failed_resolution) since the last take.
## SuiteResult turns any untaken abort into a test failure; a fight a suite ends on purpose
## goes through stop_where_it_stands() and is not counted.
static var _aborted_total: int = 0


static func take_aborted_total() -> int:
	var total: int = _aborted_total
	_aborted_total = 0
	return total

func resolution() -> CombatEncounterResolution:
	return _resolution

func last_completion() -> CombatEncounterCompletionResult:
	return _last_completion


## What the finished spar `encounter_id` came to (null: it was no spar, or another fight came since).
func spar_summary(encounter_id: StringName) -> CombatSparSummary:
	return _spar_summary if _spar_summary != null and _spar_summary.encounter_id == encounter_id else null

func completed_feedback() -> CombatCompletedFeedback:
	return _completed_feedback


## The room a spell took the player to as they left the last fight (dun.c), until the
## session moved them there (finish_departure()); empty when there is none.
func pending_departure() -> StringName:
	return _departure


## The session moved the player (or gave up for good): fights may start again.
func finish_departure() -> void:
	_departure = &""


## Whether the player left `encounter_id` by a spell that took them away.
func departed(encounter_id: StringName) -> bool:
	return not encounter_id.is_empty() and encounter_id == _departed_encounter_id


## Whether `encounter_id` ended with an NPC walking out of it (go.c's 落荒而逃).
func npc_walked_out(encounter_id: StringName) -> bool:
	return not encounter_id.is_empty() and encounter_id == _walked_out_encounter_id


## Whether `character_id` walked out of the active fight (it is no longer in it).
func walked_out_of_active_fight(character_id: StringName) -> bool:
	return _active_encounter != null and _resolution != null and _resolution.walked_out().has(character_id)


## The active fight ends with the player gone (dun.c): those left behind are not heard.
func player_departing() -> bool:
	return _active_encounter != null and _resolution != null and not _resolution.departure.is_empty()


## Why the last aborted fight failed (empty when none did).
func last_abort_detail() -> String:
	return _last_abort_detail


## The lines the world printed as the active fight began (fight.c's or kill.c's
## words), then the names of those whose feature/attack.c kill_ob() warns the player
## (看起来X想杀死你！, one line per name: CombatKillWarning): the battle log opens with
## them and the warnings stay pinned. Kept for the fight's encounter ID until the next
## fight notes its own.
func note_opening(lines: Array[String], warning_names: Array[String]) -> void:
	if _active_encounter == null:
		return
	_opening_encounter_id = _active_encounter.encounter_id
	_opening_lines = lines.duplicate()
	_opening_warning_names = warning_names.duplicate()


## The names of those who turn on the player in the running fight (roar.c): their
## kill_ob() warnings pinned with the opening ones (one of a name already there: its count).
func note_warnings(warning_names: Array[String]) -> void:
	if _active_encounter != null and _is_opening_of(_active_encounter.encounter_id):
		_opening_warning_names.append_array(warning_names)


func opening_lines(encounter_id: StringName) -> Array[String]:
	var lines: Array[String] = []
	if _is_opening_of(encounter_id):
		lines.assign(_opening_lines)
	return lines


func opening_warnings(encounter_id: StringName) -> Array[String]:
	var warnings: Array[String] = []
	if _is_opening_of(encounter_id):
		warnings = CombatKillWarning.lines(_opening_warning_names)
	return warnings


func _is_opening_of(encounter_id: StringName) -> bool:
	return not encounter_id.is_empty() and encounter_id == _opening_encounter_id

## One synchronous production-entry transaction. Reuses the audited playable
## relationship establishment; rollback restores order and preexisting facts.
## `directed_kill`: only the initiator kills (kill_ob()), the target only fights
## back: an NPC's answer to a spar (NPC_AGGRESSION) or the player's berserk
## (PLAYER_LETHAL_ATTACK, combatd.c start_berserk()). NPC_SPAR is an NPC's berserk
## fight_ob(): a spar it starts.
func start_production(initiator: CombatSliceCharacterBinding, target: CombatSliceCharacterBinding, cause: int, directed_kill: bool = false) -> CombatSliceInitiationResult:
	if not is_valid() or not _session.application_gameplay_allows_encounter_advance() or has_active_encounter() or not _world_gate.is_open() or not _departure.is_empty():
		return CombatSliceInitiationResult.new()
	# kill.c takes any character for its target, one lying unconscious too.
	var downed_target: bool = cause == CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK
	if initiator == null or target == null or not _session.encounter_participant_is_available(initiator.character_id) or not _session.encounter_participant_is_available(target.character_id, downed_target):
		return CombatSliceInitiationResult.new()
	if cause not in [CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK, CombatTriggerCause.Value.NPC_AGGRESSION, CombatTriggerCause.Value.PLAYER_SPAR, CombatTriggerCause.Value.NPC_SPAR, CombatTriggerCause.Value.PLAYER_LESSON] or _entry_sequence == 9223372036854775807:
		return CombatSliceInitiationResult.new()
	# 战斗拍数 D: a lesson is a spar in its relationships (reciprocal, nobody kills), in its own mode.
	var lesson: bool = cause == CombatTriggerCause.Value.PLAYER_LESSON
	var spar: bool = cause in [CombatTriggerCause.Value.PLAYER_SPAR, CombatTriggerCause.Value.NPC_SPAR] or lesson
	if directed_kill and cause not in [CombatTriggerCause.Value.NPC_AGGRESSION, CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK]:
		return CombatSliceInitiationResult.new()
	for binding: CombatSliceCharacterBinding in [initiator, target]:
		var current: CombatEncounterAuthorityBinding = _session.resolve_encounter_binding(binding.character_id)
		if current == null or binding.state != current.state or binding.relationship != current.relationship or binding.busy != current.busy or binding.armor != current.armor:
			return CombatSliceInitiationResult.new()
		# This bounded production entry composes a pair, never discards an existing
		# third-party fight. Broader established topologies use typed start().
		for opponent_id: StringName in binding.relationship.opponent_ids():
			if opponent_id not in [initiator.character_id, target.character_id]:
				return CombatSliceInitiationResult.new()
	var first_opponents: Array[StringName] = initiator.relationship.opponent_ids()
	var first_lethal: Array[StringName] = initiator.relationship.lethal_target_ids()
	var second_opponents: Array[StringName] = target.relationship.opponent_ids()
	var second_lethal: Array[StringName] = target.relationship.lethal_target_ids()
	var receipt: CombatSliceInitiationResult = (
		CombatSliceOpportunityExecutor.initiate_spar(initiator, target) if spar
		else CombatSliceOpportunityExecutor.initiate_directed_kill(initiator, target) if directed_kill
		else CombatSliceOpportunityExecutor.initiate_lethal_combat(initiator, target)
	)
	if receipt.outcome == CombatSliceInitiationResult.Outcome.COMPLETED:
		_entry_sequence += 1
		var candidates: Array[CombatTriggerCandidate] = [
			CombatTriggerCandidate.new(initiator.character_id, &"initiator"),
			CombatTriggerCandidate.new(target.character_id, &"target"),
		]
		var trigger := CombatTrigger.new(StringName("production:%d" % _entry_sequence), cause,
			CombatEncounterMode.Value.LESSON if lesson else CombatEncounterMode.Value.SPAR if spar else CombatEncounterMode.Value.LETHAL, initiator.character_id, candidates,
			_session.resolve_encounter_location(initiator.character_id))
		var started: CombatEncounterStartResult = start(trigger)
		if started.succeeded():
			if cause == CombatTriggerCause.Value.PLAYER_SPAR:
				var opponent := _session.resident_npc(target.character_id)
				if opponent != null and GameContent.catalog().ladder.invited(initiator.state, opponent.definition().definition_id):
					_active_scheduler.configure_point_spar()
			return receipt
		## No completed initiation is reported when the new engine could not start.
		receipt._outcome = CombatSliceInitiationResult.Outcome.ENCOUNTER_START_FAILED
	_restore_entry_relationship(initiator.relationship, first_opponents, first_lethal)
	_restore_entry_relationship(target.relationship, second_opponents, second_lethal)
	return receipt

## 战斗拍数 D: the player asks the school's guide (`guide`, standing as `target`) for its three
## harmless rounds: a LESSON encounter, the guide's lines as its rounds begin, the beats each
## side wins counted for the verdict said as it ends (lesson_concluded()).
func start_lesson(player: CombatSliceCharacterBinding, target: CombatSliceCharacterBinding, guide: FamilyDefinition.SchoolGuide) -> CombatSliceInitiationResult:
	if guide == null:
		return CombatSliceInitiationResult.new()
	var receipt: CombatSliceInitiationResult = start_production(player, target, CombatTriggerCause.Value.PLAYER_LESSON)
	if receipt.outcome != CombatSliceInitiationResult.Outcome.COMPLETED or _active_scheduler == null:
		return receipt
	_lesson_guide = guide
	_lesson_guide_id = target.character_id
	# 师娘彩蛋 花紫会 H2: a trial with a goal runs on through landed blows (its own end, not ES2's friendly stop).
	if guide.has_goal():
		player.relationship.trial_with = target.character_id
		target.relationship.trial_with = player.character_id
		_trial_relationships = [player.relationship, target.relationship]
	_active_scheduler.configure_lesson(target.character_id, func(index: int) -> String:
		return CombatInsights.fill(guide.rounds[index], GameContent.catalog().npc(guide.master_id)) if index < guide.rounds.size() else "", guide.takes_blows, guide.has_goal(), guide.goal_waits, guide.player_bleeds_guide(), guide.guide_tag)
	if _resolution != null:
		var over: Callable = Callable()
		if guide.has_goal():
			var player_id: StringName = player.character_id
			var guide_id: StringName = target.character_id
			# Passed, or either side down to the floor (the guide beaten down to it stops too: the
			# trial is the player's 讨, not a fight to win). The resolution keeps this callable and
			# this coordinator keeps the resolution: held weakly, so the two do not keep each other.
			var me: WeakRef = weakref(self)
			over = func(bindings: Array[CombatSliceCharacterBinding]) -> bool:
				var coordinator: CombatEncounterCoordinator = me.get_ref() as CombatEncounterCoordinator
				if coordinator == null:
					return true
				var player_now: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, player_id)
				var guide_now: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(bindings, guide_id)
				return coordinator._lesson_passed(guide, player_id) or coordinator._lesson_struck_first(guide) or (player_now != null and lesson_kee_spent(guide, player_now.state)) or (guide_now != null and lesson_kee_spent(guide, guide_now.state))
		_resolution.set_lesson(guide.lesson_rounds(LESSON_ROUNDS), _active_scheduler.rounds_completed, over)
	return receipt


## 师娘彩蛋 花紫会 H2 (DECISIONS「七娘与解缆」): whether `player_id` passed the goal of `guide`'s
## lesson: won its hands by the guide's own school.
func _lesson_passed(guide: FamilyDefinition.SchoolGuide, player_id: StringName) -> bool:
	if guide == null or not guide.has_goal() or _active_scheduler == null:
		return false
	var mine: SkillDefinition = school_of(player_id)
	if mine == null or mine.skill_id != guide.skill_id:
		return false
	# 师娘彩蛋 番坊 G2: a goal of waiting is passed by its answer, not a count of hands.
	if guide.goal_waits:
		return _active_scheduler.lesson_answered()
	# 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): a goal of blows landed with the won hand.
	if guide.goal_earned_blows > 0:
		return _active_scheduler.earned_landed_count(player_id) >= guide.goal_earned_blows
	return _active_scheduler.earned_count(player_id) >= guide.goal_earned


## 师娘彩蛋 番坊 G2 (DECISIONS「静与待潮」): whether the player lost `guide`'s lesson of waiting by
## striking first.
func _lesson_struck_first(guide: FamilyDefinition.SchoolGuide) -> bool:
	return guide != null and guide.goal_waits and _active_scheduler != null and _active_scheduler.lesson_struck_first()


## 师娘彩蛋 花紫会 H2: whether `state` has paid as much blood as `guide`'s goal allows (kee at or
## under its floor of the most).
static func lesson_kee_spent(guide: FamilyDefinition.SchoolGuide, state: CharacterState) -> bool:
	if guide == null or not guide.has_goal() or state == null or state.vitality.maximum <= 0:
		return false
	return state.vitality.current * 100 <= state.vitality.maximum * guide.kee_floor_percent


## 师娘彩蛋 花紫会 H2: whether the lesson `encounter_id` that ended was a guide's trial with a goal
## (七娘's 讨三手), so its result line does not count three rounds.
func concluded_trial(encounter_id: StringName) -> bool:
	return not encounter_id.is_empty() and encounter_id == _concluded_trial_id


## The guide of the active lesson, null outside one.
func lesson_guide() -> FamilyDefinition.SchoolGuide:
	return _lesson_guide if _active_encounter != null and _active_encounter.mode == CombatEncounterMode.Value.LESSON else null


## 战斗拍数 D: a lesson ended — the guide's one verdict (CombatInsights' three) said and kept on
## the player's 见识录 (lesson/<skill>): the player won a beat the school's own way, the guide
## did, or nobody did.
func _conclude_lesson() -> void:
	var guide: FamilyDefinition.SchoolGuide = _lesson_guide
	_concluded_trial_id = _active_encounter.encounter_id if guide != null and guide.has_goal() and _active_encounter != null else &""
	var guide_id: StringName = _lesson_guide_id
	_lesson_guide = null
	_lesson_guide_id = &""
	if guide == null or _active_scheduler == null or _session == null or _session.player_runtime() == null:
		return
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	var mine: SkillDefinition = school_of(player.character_id)
	var verdict: int = CombatInsights.VERDICT_NOTHING_EARNED
	var struck_first: bool = false
	if guide.has_goal():
		# 师娘彩蛋 花紫会 H2: passed (player_earned, its mark), or failed by blood (earned) or by
		# the rounds running out (not_earned): its mark, which lapses at retry_at.
		# The hand won by the blow that also took the blood to the floor does not count: half the
		# blood gone is the trial lost.
		struck_first = _lesson_struck_first(guide)
		if _lesson_passed(guide, player.character_id) and not lesson_kee_spent(guide, player.state):
			verdict = CombatInsights.VERDICT_PLAYER_EARNED
			player.state.marks[guide.pass_mark] = 1
		else:
			verdict = CombatInsights.VERDICT_GUIDE_EARNED if lesson_kee_spent(guide, player.state) or struck_first else CombatInsights.VERDICT_NOTHING_EARNED
			player.state.marks[guide.fail_mark] = 1
	elif mine != null and mine.skill_id == guide.skill_id and _active_scheduler.earned_count(player.character_id) > 0 and not guide.player_earned.is_empty():
		verdict = CombatInsights.VERDICT_PLAYER_EARNED
	elif _active_scheduler.earned_count(guide_id) > 0:
		verdict = CombatInsights.VERDICT_GUIDE_EARNED
	# 师娘彩蛋第二批 Z2: a second guide's lesson leaves its mark, not the school's first-look line.
	if guide.done_mark.is_empty() and not guide.has_goal():
		CombatInsights.lesson_taken(player.state, guide.skill_id, verdict)
	elif not guide.done_mark.is_empty():
		player.state.marks[guide.done_mark] = 1
	var npc: NpcRuntimeState = _resident_npc(guide_id)
	var map: WorldMapController = _session.active_map() as WorldMapController
	if npc == null or map == null or map.hud() == null:
		return
	var said: String = CombatInsights.fill(CombatInsights.verdict_line(guide, verdict), GameContent.catalog().npc(guide.master_id))
	# 师娘彩蛋 番坊 G2: the one who struck first hears so.
	if struck_first:
		said = CombatInsights.fill(guide.struck_first, GameContent.catalog().npc(guide.master_id))
	# TRANSLATORS: a guide's verdict after their lesson: {npc} the guide, {line} what they say.
	var line: String = TranslationServer.translate("{npc}说道：{line}").format({"npc": TranslationServer.translate(npc.definition().display_name), "line": said})
	# Once the fight's screens are gone: a fight clears what is over people's heads.
	map.hud().npc_says_after_fight(npc, [ColoredLine.new(line)], [line])


## 战斗拍数 D: what the player learns watching an NPC fight (CombatInsights): its beat number
## `beat` of a round went on `tag`, kept under the school it fights with.
func _note_habit(character_id: StringName, beat: int, tag: StringName) -> void:
	var npc: NpcRuntimeState = _resident_npc(character_id)
	var player: WorldPlayerRuntimeState = null if _session == null else _session.player_runtime()
	if npc == null or player == null:
		return
	CombatInsights.note_habit(player.state, npc.definition().definition_id, fighting_skill_of(character_id), beat, tag)


## An NPC's blow drew the player's blood: the wound carries its school (the doctor reads it).
func _note_wound(character_id: StringName) -> void:
	var player: WorldPlayerRuntimeState = null if _session == null else _session.player_runtime()
	if player == null:
		return
	CombatInsights.set_wounded_by(player.state, fighting_skill_of(character_id))


## The skill `character_id` fights with now: the school mapped to its attack's use, else the
## use itself (unarmed, sword...); &"" when it is not in the fight.
func fighting_skill_of(character_id: StringName) -> StringName:
	if _active_encounter == null:
		return &""
	var binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(_session.encounter_combat_bindings(_active_encounter), character_id)
	if binding == null or not binding.is_valid():
		return &""
	var primary: EquippedWeaponRef = binding.state.equipment.primary_weapon()
	var use_id: StringName = primary.skill_type if primary != null else CombatSliceProjectionBuilder.UNARMED_SKILL_ID
	var mapped: StringName = binding.state.skills.mapped_skill(use_id)
	return use_id if mapped.is_empty() else mapped


## haunt.c do_haunt(): the NPC the player raised (`servant`) kill_ob()s `target`, who only
## fights it back (dest->fight_ob(who)); the player stands by on the servant's side, in
## no fight of their own (they may flee, as from any fight). present() finds one lying
## unconscious too: the first wound kills it. Rolls back as start_production() does.
func start_servant_kill(servant: CombatSliceCharacterBinding, target: CombatSliceCharacterBinding) -> CombatSliceInitiationResult:
	if not is_valid() or not _session.application_gameplay_allows_encounter_advance() or has_active_encounter() or not _world_gate.is_open() or not _departure.is_empty() or _entry_sequence == 9223372036854775807:
		return CombatSliceInitiationResult.new()
	var player_id: StringName = _session.player_runtime().character_id
	if (
		servant == null or target == null or servant.character_id == player_id or target.character_id == player_id
		or not _session.encounter_participant_is_available(player_id)
		or not _session.encounter_participant_is_available(servant.character_id)
		or not _session.encounter_participant_is_available(target.character_id, true)
	):
		return CombatSliceInitiationResult.new()
	for binding: CombatSliceCharacterBinding in [servant, target]:
		var current: CombatEncounterAuthorityBinding = _session.resolve_encounter_binding(binding.character_id)
		if current == null or binding.state != current.state or binding.relationship != current.relationship or binding.busy != current.busy or binding.armor != current.armor:
			return CombatSliceInitiationResult.new()
		for opponent_id: StringName in binding.relationship.opponent_ids():
			if opponent_id not in [servant.character_id, target.character_id]:
				return CombatSliceInitiationResult.new()
	var first_opponents: Array[StringName] = servant.relationship.opponent_ids()
	var first_lethal: Array[StringName] = servant.relationship.lethal_target_ids()
	var second_opponents: Array[StringName] = target.relationship.opponent_ids()
	var second_lethal: Array[StringName] = target.relationship.lethal_target_ids()
	var receipt: CombatSliceInitiationResult = CombatSliceOpportunityExecutor.initiate_directed_kill(servant, target)
	if receipt.outcome == CombatSliceInitiationResult.Outcome.COMPLETED:
		_entry_sequence += 1
		var candidates: Array[CombatTriggerCandidate] = [
			CombatTriggerCandidate.new(player_id, &"player"),
			CombatTriggerCandidate.new(servant.character_id, &"player"),
			CombatTriggerCandidate.new(target.character_id, &"enemies"),
		]
		var trigger := CombatTrigger.new(StringName("production:%d" % _entry_sequence), CombatTriggerCause.Value.SERVANT_KILL,
			CombatEncounterMode.Value.LETHAL, servant.character_id, candidates, _session.resolve_encounter_location(servant.character_id))
		if start(trigger).succeeded():
			return receipt
		receipt._outcome = CombatSliceInitiationResult.Outcome.ENCOUNTER_START_FAILED
	_restore_entry_relationship(servant.relationship, first_opponents, first_lethal)
	_restore_entry_relationship(target.relationship, second_opponents, second_lethal)
	return receipt


## World collects and revalidates synchronously; no caller-supplied eligible list.
## Player first, enemies in stable lexical CharacterId order; one existing engine.
func start_complete_production(cause: int, requested_target: StringName = &"") -> CombatSliceInitiationResult:
	var failed := CombatSliceInitiationResult.new()
	if not is_valid() or not _session.application_gameplay_allows_encounter_advance() or has_active_encounter() or not _world_gate.is_open() or _entry_sequence == 9223372036854775807 or not _departure.is_empty():
		return failed
	var map: WorldMapController = _session.active_map() as WorldMapController
	if map == null:
		return failed
	var bindings: Array[CombatSliceCharacterBinding] = map.collect_complete_combat_entry(cause, requested_target)
	if bindings.size() < 2 or bindings[0].character_id != _session.player_runtime().character_id:
		return failed
	var player: CombatSliceCharacterBinding = bindings[0]
	var ids: Array[StringName] = []
	for binding: CombatSliceCharacterBinding in bindings:
		var current: CombatEncounterAuthorityBinding = _session.resolve_encounter_binding(binding.character_id)
		# kill.c: the player's 攻击 may be at one lying unconscious (the rest stand).
		var downed: bool = cause == CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK and binding.character_id == requested_target
		if not binding.is_valid() or current == null or not _session.encounter_participant_is_available(binding.character_id, downed) or binding.state != current.state or binding.relationship != current.relationship or binding.busy != current.busy or binding.armor != current.armor or binding.location_id != player.location_id:
			return failed
		var location: WorldLocationState = _session.resolve_encounter_location(binding.character_id)
		if location == null or not location.shares_combat_location(_session.resolve_encounter_location(player.character_id)) or ids.has(binding.character_id):
			return failed
		for prior: CombatSliceCharacterBinding in bindings.slice(0, ids.size()):
			if not CombatSliceOpportunityExecutor._bindings_are_independent(prior, binding):
				return failed
		ids.append(binding.character_id)
	for binding: CombatSliceCharacterBinding in bindings:
		for opponent: StringName in binding.relationship.opponent_ids() + binding.relationship.lethal_target_ids():
			if not ids.has(opponent) or opponent == binding.character_id or (binding != player and opponent != player.character_id):
				return failed
	var saved_opponents: Array[Array] = []
	var saved_lethal: Array[Array] = []
	for binding: CombatSliceCharacterBinding in bindings:
		saved_opponents.append(binding.relationship.opponent_ids())
		saved_lethal.append(binding.relationship.lethal_target_ids())
	var receipt: CombatSliceInitiationResult = failed
	for enemy: CombatSliceCharacterBinding in bindings.slice(1):
		# start_hatred()'s kill_ob(): it kills, the player fights back; the rest kill both ways.
		receipt = (
			CombatSliceOpportunityExecutor.initiate_directed_kill(enemy, player) if map.kills_one_way(enemy.character_id, requested_target)
			else CombatSliceOpportunityExecutor.initiate_lethal_combat(player, enemy)
		)
		if receipt.outcome != CombatSliceInitiationResult.Outcome.COMPLETED:
			break
	if receipt.outcome == CombatSliceInitiationResult.Outcome.COMPLETED:
		var candidates: Array[CombatTriggerCandidate] = []
		for binding: CombatSliceCharacterBinding in bindings:
			candidates.append(CombatTriggerCandidate.new(binding.character_id, &"player" if binding == player else &"enemies"))
		# The gang's first to notice the player starts it (进门一起上), else the first in order.
		var noticer: StringName = map.hostilities.gang_noticer
		var initiator: StringName = player.character_id if cause == CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK else (noticer if ids.has(noticer) else ids[1])
		_entry_sequence += 1
		var trigger := CombatTrigger.new(StringName("production:%d" % _entry_sequence), cause,
			CombatEncounterMode.Value.LETHAL, initiator, candidates, _session.resolve_encounter_location(initiator))
		if start(trigger).succeeded():
			if not requested_target.is_empty():
				_active_encounter.set_current_target(player.character_id, requested_target)
			receipt._initiator_id = initiator
			receipt._target_id = player.character_id if cause == CombatTriggerCause.Value.NPC_AGGRESSION else requested_target
			return receipt
	for index: int in bindings.size():
		_restore_entry_relationship(bindings[index].relationship, saved_opponents[index], saved_lethal[index])
	failed._outcome = CombatSliceInitiationResult.Outcome.ENCOUNTER_START_FAILED
	return failed


func _restore_entry_relationship(state: CombatRelationshipState, opponents: Array[StringName], lethal: Array[StringName]) -> void:
	for target_id: StringName in state.lethal_target_ids():
		state.remove_lethal_relation(target_id)
	state.clear_opponents_preserving_lethal_targets()
	for target_id: StringName in lethal:
		state.mark_lethal_target(target_id)
	state.clear_opponents_preserving_lethal_targets()
	for target_id: StringName in opponents:
		state.add_opponent(target_id)


## Content/test composition before encounter start; production Flee and exert are registered below.
func register_tactical_policy(policy: CombatTacticalActionPolicy) -> bool:
	return not has_active_encounter() and _tactical_registry.register_policy(policy)


func action_infos(read: CombatEncounterRead = null) -> Array[CombatTacticalActionInfo]:
	var infos: Array[CombatTacticalActionInfo] = []
	var player: CharacterState = null
	if _session != null and _session.player_runtime() != null:
		player = _session.player_runtime().state
	# The fighters' bindings once for every order's 手不够 (the battle panel asks each frame).
	var bindings: Array[CombatSliceCharacterBinding] = []
	var bound: bool = false
	for info: CombatTacticalActionInfo in _tactical_registry.action_infos():
		var policy: CombatTacticalActionPolicy = _tactical_registry.find(info.action_id)
		if _active_encounter != null and not policy.supports_mode(_active_encounter.mode):
			continue
		if not policy.offered_to(player):
			continue
		var reason: String = policy.unavailable_reason(player)
		# 战斗决策层 1B: a perform in its cooldown is greyed with the rounds left.
		var tactical: CombatTacticalRuntime = null if _active_scheduler == null else _active_scheduler.player_tactics()
		if reason.is_empty() and tactical != null and tactical.cooldown_left(info.action_id) > 0:
			# TRANSLATORS: the battle panel: a perform button greyed while it cools down; {rounds} rounds left.
			reason = TranslationServer.translate("冷却中（还要 {rounds} 回合）").format({"rounds": tactical.cooldown_left(info.action_id)})
		# 战斗拍数 B: one costing more beats than the player has left is greyed 手不够.
		if reason.is_empty() and tactical != null and _active_encounter != null:
			if not bound:
				bound = true
				bindings = _bindings_of(read)
			reason = _active_scheduler.unaffordable_action_reason(CombatEncounterScheduler.cost_key_of(info.category, info.action_id), bindings, info.action_id)
		infos.append(CombatTacticalActionInfo.new(
			info.action_id, info.category, info.target_rule, info.blocks_when_busy, reason,
		))
	return infos


## One read of the running fight for the battle panel's projection (CombatEncounterRead):
## the fighters' bindings derived once for all of its questions. Without a scheduler (a fight
## held for 了结 / 放过) it still has the bindings and answers the rest as the queries here do.
func read() -> CombatEncounterRead:
	if _active_encounter == null:
		return CombatEncounterRead.new()
	return CombatEncounterRead.new(_active_scheduler, _session.encounter_combat_bindings(_active_encounter))


## The fighters' bindings for a query: those of `read` when the caller made one this frame
## (action_infos(), waiting_for_player(), player_can_target()), else derived now.
func _bindings_of(read: CombatEncounterRead) -> Array[CombatSliceCharacterBinding]:
	return _session.encounter_combat_bindings(_active_encounter) if read == null else read.bindings()


## 战斗决策层 1B (DECISIONS「战斗决策」): the fight's clock waits for the player's order.
func waiting_for_player(read: CombatEncounterRead = null) -> bool:
	if _active_scheduler == null or _active_encounter == null or _active_encounter.phase != CombatEncounterLifecycle.Value.ACTIVE:
		return false
	return _active_scheduler.waiting_for_player(_bindings_of(read))


## The moves the player may choose from now.
func player_moves() -> Array[CombatActionDefinition]:
	if _active_scheduler == null or _active_encounter == null:
		return []
	return _active_scheduler.player_moves(_session.encounter_combat_bindings(_active_encounter))


## The player's move for this round: taken without a draw, and the round runs.
func choose_attack(action_id: StringName) -> bool:
	if _active_scheduler == null or _active_encounter == null or not _fight_input_allowed():
		return false
	return _active_scheduler.choose_attack(action_id, _session.encounter_combat_bindings(_active_encounter))


func player_choice() -> StringName:
	return &"" if _active_scheduler == null else _active_scheduler.player_choice()


## 战斗拍数 B (DECISIONS「战斗拍数」): 收势 — the player gives up the beats left this round.
func yield_round() -> bool:
	if _active_scheduler == null or _active_encounter == null or not _fight_input_allowed():
		return false
	return _active_scheduler.yield_round(_session.encounter_combat_bindings(_active_encounter))


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): 按刀 — the player holds their blade on their
## next beat; the hand it brings comes at the next round's start.
func hold_blade() -> bool:
	if _active_scheduler == null or _active_encounter == null or not _fight_input_allowed():
		return false
	return _active_scheduler.hold_blade(_session.encounter_combat_bindings(_active_encounter))


## The beats `actor_id` holds now: the round running, else the round to come (the
## player's less what their orders cost); null without a fight.
func beats_now(actor_id: StringName) -> CombatRoundBeats:
	if _active_scheduler == null or _active_encounter == null:
		return null
	return _active_scheduler.beats_now(actor_id, _session.encounter_combat_bindings(_active_encounter))


## Whether a round runs now (mid-way, on the player's beat or its next advance).
func round_running() -> bool:
	return _active_scheduler != null and _active_scheduler.round_running()


## The player's moves costing more beats than they have left, by ID, with why (手不够).
func unaffordable_moves() -> Dictionary[StringName, String]:
	if _active_scheduler == null or _active_encounter == null:
		return {}
	return _active_scheduler.unaffordable_moves(_session.encounter_combat_bindings(_active_encounter))


## The cost in beats of the player's move `action_id` (its tag's), 1 without a fight.
func move_cost(action_id: StringName) -> int:
	for move: CombatActionDefinition in player_moves():
		if move.action_id == action_id:
			return beat_rules().cost_of_tag(move.tag)
	return 1


## The cost in beats of an order (CombatTacticalActionInfo), 0 for one that costs none (师娘彩蛋
## 第二批 B1: an order given in a busy, 「回锋」, is given in a hand of that busy; 师娘线修补二 甲:
## 「寂识·止念」 too, and a perform that costs no hand, 「解缆」).
func action_cost(info: CombatTacticalActionInfo) -> int:
	var key: StringName = CombatEncounterScheduler.cost_key_of(info.category, info.action_id)
	if key.is_empty() or CombatEncounterScheduler.costs_no_hand(info.action_id):
		return 0
	return beat_rules().cost_of_action(key)


## The beats an order takes from the player in all: its price and the busy it leaves them in, which
## takes their next beats, the coming rounds' too (DECISIONS「运功和法术占几拍」). A perform's busy
## counts into its price (战斗拍数 C); an exert's and a spell's comes after it.
func action_beats(info: CombatTacticalActionInfo) -> int:
	var cost: int = action_cost(info)
	if cost <= 0:
		return 0
	var state: CharacterState = _session.player_runtime().state
	match info.category:
		CombatTacticalRequest.Category.MARTIAL_SPECIAL:
			var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(info.action_id))
			if perform != null and perform.own_busy > 0:
				return maxi(cost, beat_rules().busy_of_perform(perform.id, perform.own_busy))
		CombatTacticalRequest.Category.INTERNAL_FORCE:
			return cost + ExertService.busy_left(state, CombatExertTacticalPolicy.function_for(info.action_id), GameContent.catalog())
		CombatTacticalRequest.Category.SPELL:
			return cost + CastService.busy_left(state, CombatCastTacticalPolicy.function_for(info.action_id), GameContent.catalog())
	return cost


## 战斗拍数 B: the 打法词 of the school `actor_id` fights with (its skeleton's), "" when it has
## none or the round is ES2's one beat.
func style_word_of(actor_id: StringName) -> String:
	if _active_scheduler == null or _active_encounter == null:
		return ""
	var skeleton: CombatSchoolSkeleton = _active_scheduler.school_skeleton(actor_id, _session.encounter_combat_bindings(_active_encounter))
	return "" if skeleton == null else skeleton.style_word


## 战斗界面第二轮: how the school `actor_id` fights with wins a beat (CombatSchoolSkeleton
## EARN_*), &"" when it has none or the round is ES2's one beat.
func earn_of(actor_id: StringName) -> StringName:
	if _active_scheduler == null or _active_encounter == null:
		return &""
	var skeleton: CombatSchoolSkeleton = _active_scheduler.school_skeleton(actor_id, _session.encounter_combat_bindings(_active_encounter))
	return &"" if skeleton == null else skeleton.earn


## The skill behind that school, for 见识录.
func school_of(actor_id: StringName) -> SkillDefinition:
	if _active_scheduler == null or _active_encounter == null:
		return null
	var skeleton: CombatSchoolSkeleton = _active_scheduler.school_skeleton(actor_id, _session.encounter_combat_bindings(_active_encounter))
	return null if skeleton == null else GameContent.catalog().skill(skeleton.skill_id)


## The 自动 switch: off, the clock rolls as ES2's; on, it waits for the player's order.
func set_manual_turns(on: bool) -> void:
	BattlePace.manual_turns = on
	if not on and _active_scheduler != null:
		_active_scheduler.open_round()


func manual_turns() -> bool:
	return _active_scheduler != null and _active_scheduler.manual()


## Whether the pacing offers the 自动 switch and the stances at all.
func decision_rules() -> CombatDecisionRules:
	return GameContent.catalog().pacing().decision_rules() if _active_scheduler == null else _active_scheduler.decisions()


## The player's stance (CombatStance): set at once; each puts 加力 at its share of the limit
## (CombatDecisionRules.enforce_percent_of; enforce.c's lines come back for the log).
func set_stance(value: int) -> Array[ColoredLine]:
	if not CombatStance.is_valid(value):
		return []
	# 战斗拍数 B: a stance changed in the fight costs a beat (beat_costs `stance`).
	if value != BattlePace.stance and _active_scheduler != null and _active_encounter != null and _fight_input_allowed():
		_active_scheduler.note_stance_change(_session.encounter_combat_bindings(_active_encounter))
	BattlePace.stance = value
	var rules: CombatDecisionRules = decision_rules()
	if not rules.has_stances() or _session == null or not _session.martial_arts().in_own_fight():
		return []
	if _session.player_runtime().state.skills.mapped_skill(EnforceService.BASIC_FORCE).is_empty():
		return []
	return _session.martial_arts().enforce(_stance_enforce_points(value, rules))


## The 加力 the stance puts: its share of the limit (攻's, 守's, 游走's).
func _stance_enforce_points(value: int, rules: CombatDecisionRules) -> int:
	@warning_ignore("integer_division")
	return _session.martial_arts().enforce_limit() * rules.enforce_percent_of(value) / 100


## A fight the player is in opens with the stance's 加力 (DECISIONS「姿态整记」): a force learned
## since the last click, or a factor loaded with the save, would otherwise not match the stance
## shown. Quietly: enforce.c's "Ok." belongs to a click.
func _open_with_stance(encounter: CombatEncounter) -> void:
	var rules: CombatDecisionRules = GameContent.catalog().pacing().decision_rules()
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if not rules.has_stances() or encounter.participant_for(player.character_id) == null:
		return
	if player.state.skills.mapped_skill(EnforceService.BASIC_FORCE).is_empty():
		return
	EnforceService.enforce(player.state, _stance_enforce_points(BattlePace.stance, rules), _session.martial_arts().force_level())


func stance() -> int:
	return BattlePace.stance


## The tag of the move `actor_id` will use next (npc_telegraph), &"" when none is known.
func next_move_tag(actor_id: StringName) -> StringName:
	if _active_scheduler == null or _active_encounter == null:
		return &""
	return _active_scheduler.next_move_tag(actor_id, _session.encounter_combat_bindings(_active_encounter))


## The move `actor_id` will use next (npc_telegraph), null when none is known.
func next_move(actor_id: StringName) -> CombatActionDefinition:
	if _active_scheduler == null or _active_encounter == null:
		return null
	return _active_scheduler.next_move(actor_id, _session.encounter_combat_bindings(_active_encounter))


## Whether `actor_id` will guard on its next beat instead (DECISIONS「战斗内容」: fight()'s
## courage draw taken with the move).
func next_move_guards(actor_id: StringName) -> bool:
	return _active_scheduler != null and _active_scheduler.next_move_guards(actor_id)


## The special `actor_id` announced for its next beat, "" when none.
func pending_special_label(actor_id: StringName) -> String:
	return "" if _active_scheduler == null else _active_scheduler.pending_special_label(actor_id)


func planned_perform_label(actor_id: StringName) -> String:
	return "" if _active_scheduler == null else _active_scheduler.planned_perform_label(actor_id)


## 战斗拍数 A (DECISIONS「战斗拍数」): the beats of a round, and what the scheduler keeps of them
## for the panel — an NPC's plan (its first beat settled, the rest its read), a fighter's beats
## in the round that last ran, the player's locked moves and why.
func beat_rules() -> CombatBeatRules:
	return GameContent.catalog().pacing().beat_rules() if _active_scheduler == null else _active_scheduler.beat_rules()


func beat_plan(actor_id: StringName) -> CombatNpcBeatPlan:
	return null if _active_scheduler == null else _active_scheduler.beat_plan(actor_id)


## 战斗拍数 C: whether `actor_id`'s school reads it as close to its target now (the scene).
func skeleton_close(actor_id: StringName) -> bool:
	return _active_scheduler != null and _active_scheduler.skeleton_close(actor_id)


func round_beats_of(actor_id: StringName) -> CombatRoundBeats:
	return null if _active_scheduler == null else _active_scheduler.round_beats_of(actor_id)


func locked_moves() -> Dictionary[StringName, String]:
	if _active_scheduler == null or _active_encounter == null:
		return {}
	return _active_scheduler.locked_moves(_session.encounter_combat_bindings(_active_encounter))


## 战斗拍数 A: an NPC's own beats a round (its record's `beats`; 1 when it says nothing).
func _beats_of_npc(character_id: StringName) -> int:
	var npc: NpcRuntimeState = _resident_npc(character_id)
	if npc == null or npc.definition() == null:
		return 1
	return npc.definition().beats


## 战斗决策层 4: an NPC's fight style (its own, or its race's default), null for none.
func _style_of_npc(character_id: StringName) -> CombatStyle:
	var npc: NpcRuntimeState = _resident_npc(character_id)
	if npc == null or npc.definition() == null:
		return null
	return GameContent.catalog().combat_styles().style_of(npc.definition())


func change_player_target(request: CombatTargetRequest) -> CombatTargetResult:
	if _active_encounter == null or _active_scheduler == null or not is_valid():
		return CombatTargetResult.new()
	if request == null:
		return CombatTargetResult.new(CombatTargetResult.Code.INVALID_REQUEST)
	if request.encounter_id != _active_encounter.encounter_id:
		return CombatTargetResult.new(CombatTargetResult.Code.STALE_ENCOUNTER)
	if not _target_input_allowed():
		return CombatTargetResult.new(CombatTargetResult.Code.APPLICATION_BLOCKED)
	if _world_gate.freeze_owner_id() != _active_encounter.encounter_id:
		return CombatTargetResult.new(CombatTargetResult.Code.WORLD_GATE_MISMATCH)
	if request.actor_id != _session.player_runtime().character_id or _active_encounter.participant_for(request.actor_id) == null:
		return CombatTargetResult.new(CombatTargetResult.Code.INVALID_ACTOR)
	var bindings: Array[CombatSliceCharacterBinding] = _session.encounter_combat_bindings(_active_encounter)
	if not _active_scheduler.bindings_match_encounter(bindings):
		return CombatTargetResult.new(CombatTargetResult.Code.BINDING_MISMATCH)
	if not _active_scheduler.can_target(request.actor_id, request.target_id, bindings):
		return CombatTargetResult.new(CombatTargetResult.Code.TARGET_UNAVAILABLE)
	if _active_encounter.current_target_for(request.actor_id) == request.target_id:
		return CombatTargetResult.new(CombatTargetResult.Code.UNCHANGED)
	if not _active_encounter.set_current_target(request.actor_id, request.target_id):
		return CombatTargetResult.new(CombatTargetResult.Code.TARGET_UNAVAILABLE)
	_active_scheduler.record_target_change()
	return CombatTargetResult.new(CombatTargetResult.Code.CHANGED)


## Advisory projection only. Receipt always revalidates exact current bindings.
func player_can_target(target_id: StringName, read: CombatEncounterRead = null) -> bool:
	if not _target_input_allowed() or _world_gate.freeze_owner_id() != _active_encounter.encounter_id:
		return false
	var bindings: Array[CombatSliceCharacterBinding] = _bindings_of(read)
	return _active_scheduler.bindings_match_encounter(bindings) and _active_scheduler.can_target(
		_session.player_runtime().character_id, target_id, bindings,
	)


## DECISIONS「了结 / 放过」: those who fell while the player's side was killing them and
## wait on the player's choice, in the fight's order.
func held_victims() -> Array[StringName]:
	if _active_encounter == null or _resolution == null:
		return []
	return _resolution.held()


## 了结: the held blow falls (ES2): the player (who was killing it) turns on it again,
## and so do those who fight for them (called, following, standing beside them). False when it is not held (any more).
func finish_downed(victim_id: StringName) -> bool:
	if not _fight_input_allowed() or _resolution == null:
		return false
	var player_id: StringName = _session.player_runtime().character_id
	var player_killed: bool = _resolution.player_held(victim_id)
	if not _resolution.finish(_session.encounter_combat_bindings(_active_encounter), victim_id):
		return false
	if player_killed and _active_encounter.set_current_target(player_id, victim_id):
		_active_scheduler.record_target_change()
	return true


## 放过: the player's side lets it be. False when it is not held (any more).
func spare_downed(victim_id: StringName) -> bool:
	return _fight_input_allowed() and _resolution != null and _resolution.spare(_session.encounter_combat_bindings(_active_encounter), victim_id)


func _fight_input_allowed() -> bool:
	return _target_input_allowed() and _world_gate.freeze_owner_id() == _active_encounter.encounter_id


func _target_input_allowed() -> bool:
	return (
		is_valid() and _active_encounter != null and _active_scheduler != null
		and _active_encounter.phase == CombatEncounterLifecycle.Value.ACTIVE
		and _session.application_gameplay_allows_encounter_advance()
	)


func submit_player_action(request: CombatTacticalRequest) -> CombatTacticalResult:
	if _active_scheduler == null or _active_scheduler.player_tactics() == null:
		return CombatTacticalResult.new()
	var result: CombatTacticalResult = _active_scheduler.player_tactics().submit(
		request, _session.application_gameplay_allows_encounter_advance(),
		_world_gate.freeze_owner_id(), _session.encounter_combat_bindings(_active_encounter),
	)
	# 战斗决策层 1B: an order queued is the player's turn: the round runs.
	if result.accepted():
		_active_scheduler.open_round()
	return result


func cancel_player_action(expected_request_id: StringName) -> CombatTacticalResult:
	if _active_scheduler == null or _active_scheduler.player_tactics() == null:
		return CombatTacticalResult.new()
	return _active_scheduler.player_tactics().cancel(
		expected_request_id, _session.application_gameplay_allows_encounter_advance(),
		_world_gate.freeze_owner_id(),
	)


func _init(
	p_session: WorldSessionController = null,
	p_world_gate: WorldSimulationGate = null,
) -> void:
	_session = p_session
	_world_gate = p_world_gate
	_tactical_registry.register_policy(CombatFleeTacticalPolicy.new())
	_tactical_registry.register_policy(CombatSurrenderTacticalPolicy.new(_player_age))
	_tactical_registry.register_policy(CombatKillTacticalPolicy.new(kill_target, _kill_refusal, _kill_words, kill_warning))
	for function_id: StringName in ExertFunctions.ORDER:
		_tactical_registry.register_policy(CombatExertTacticalPolicy.new(function_id, _exert_room, kill_warning_name, _shown_name))
	for function_id: StringName in SpecialFunctions.PERFORMS:
		_tactical_registry.register_policy(CombatPerformTacticalPolicy.new(function_id))
	for function_id: StringName in SpecialFunctions.CONJURES:
		if SpecialFunctions.conjure(function_id).combat_only:
			_tactical_registry.register_policy(CombatConjureTacticalPolicy.new(function_id, _no_magic))
	# A spell with a name is a 施法 button (offered while the enabled spells skill has its file).
	for function_id: StringName in SpecialFunctions.CASTS:
		var spell: CastFunction = SpecialFunctions.cast(function_id)
		if not spell.self_label.is_empty():
			_tactical_registry.register_policy(CombatCastTacticalPolicy.new(function_id, true, _no_magic, _summon_beside, _resident_npc))
		if not spell.label.is_empty():
			_tactical_registry.register_policy(CombatCastTacticalPolicy.new(function_id, false, _no_magic, _summon_beside, _resident_npc))
	# 还瓜钱 (meloner.c do_return()): one button for each NPC one squares it with.
	for npc: NpcDefinition in [] if GameContent.catalog() == null else GameContent.catalog().npcs():
		if npc.dealings().settle != null:
			_tactical_registry.register_policy(CombatSettleTacticalPolicy.new(npc.definition_id, _settle_offered, _settle))


func is_valid() -> bool:
	return _session != null and _world_gate != null


## all_inventory(environment(actor)) without the actor, for an exert file in the fight.
func _exert_room(actor_id: StringName, bindings: Array[CombatSliceCharacterBinding]) -> Array[SpecialSide]:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var room: Array[SpecialSide] = []
	if map != null:
		room = map.exert_room(actor_id, bindings)
	return room


## A character in the fight named as the player reads it.
func _shown_name(character_id: StringName) -> String:
	return String(character_id) if _session == null else tr(_session.encounter_display_name(character_id))


## feature/attack.c kill_ob()'s line to its victim, in the shown language.
func kill_warning(character_id: StringName) -> String:
	return CombatKillWarning.line(kill_warning_name(character_id))


## The name kill_ob()'s warning gives `character_id`, in the shown language.
func kill_warning_name(character_id: StringName) -> String:
	var npc: NpcRuntimeState = _resident_npc(character_id)
	return String(character_id) if npc == null else tr(npc.definition().display_name)


## kill.c's present(arg) for a player who stands in the running fight fighting nobody
## (beside the NPC a 僵尸追魂符 sent): the first one of the other side, standing or lying
## unconscious (kill.c takes either), whom someone of the player's side fights, or "".
func kill_target() -> StringName:
	if _active_encounter == null or _active_encounter.mode != CombatEncounterMode.Value.LETHAL or _session == null or _session.player_runtime() == null:
		return &""
	var me: CombatParticipant = _active_encounter.participant_for(_session.player_runtime().character_id)
	if me == null or me.binding.relationship.is_fighting():
		return &""
	var participants: Array[CombatParticipant] = _active_encounter.participants()
	for other: CombatParticipant in participants:
		if other.side_id == me.side_id or not _session.encounter_participant_is_available(other.participant_id, true):
			continue
		# DECISIONS「主线卡死点」: one the story keeps, lying there, is nobody's to finish.
		var map: WorldMapController = _session.active_map() as WorldMapController
		var lying: NpcRuntimeState = _resident_npc(other.participant_id)
		if lying != null and lying.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and map != null and map.story_keeps(other.participant_id):
			continue
		for ally: CombatParticipant in participants:
			if ally.side_id == me.side_id and ally.binding.relationship.has_opponent(other.participant_id):
				return other.participant_id
	return &""


## kill.c's no_fight check for the player's room: 这里不准战斗。, or "".
func _kill_refusal() -> String:
	var location: WorldLocationState = null if _session == null or _session.player_runtime() == null else _session.resolve_encounter_location(_session.player_runtime().character_id)
	return tr("这里不准战斗。") if location != null and GameContent.catalog().zone_forbids_fighting(location.zone_id) else ""


## kill.c's words from the player to `character_id`: 你对著X喝道：「<rude>！今日不是你死就是我活！」
func _kill_words(character_id: StringName) -> String:
	var npc: NpcRuntimeState = _resident_npc(character_id)
	if npc == null:
		return ""
	return tr("你对著{npc}喝道：「{rude}！今日不是你死就是我活！」").format({
		"npc": tr(npc.definition().display_name),
		"rude": tr(RankWords.query_rude(npc.character_state.gender, npc.age, npc.definition().class_id)),
	})


func _player_age() -> int:
	var player: WorldPlayerRuntimeState = null if _session == null else _session.player_runtime()
	return 0 if player == null else player.facts.age


func has_active_encounter() -> bool:
	return _active_encounter != null


func active_encounter() -> CombatEncounter:
	return _active_encounter


func active_scheduler() -> CombatEncounterScheduler:
	return _active_scheduler


func advance_scheduler(delta_seconds: float) -> CombatSchedulerAdvanceResult:
	if _active_encounter == null or _active_scheduler == null or not is_valid():
		return CombatSchedulerAdvanceResult.new()
	# RESOLVING is a one-way barrier, including a failed world-return attempt.
	# Do not re-enter lifecycle reconciliation or completion on later frames.
	if _active_encounter.phase != CombatEncounterLifecycle.Value.ACTIVE:
		return CombatSchedulerAdvanceResult.new()
	if _resolution != null and _resolution.failure != CombatEncounterResolution.Failure.NONE:
		return CombatSchedulerAdvanceResult.new()
	# The held ones' revive call_outs run on the fight's clock (DECISIONS「了结 / 放过」): the
	# rounds before one comes to are fought with it lying there, so a long step is cut where
	# the first of them wakes.
	var remaining: float = delta_seconds
	var cycles: int = 0
	var events: Array[CombatSchedulerEvent] = []
	var advanced: CombatSchedulerAdvanceResult = null
	var steps: int = 0
	for _step: int in 64:
		var holding: bool = _resolution != null and not _resolution.held().is_empty() and _fight_input_allowed()
		var step: float = minf(remaining, _resolution.next_revive_seconds()) if holding else remaining
		advanced = _active_scheduler.advance(
			step,
			_session.application_gameplay_allows_encounter_advance(),
			_world_gate.freeze_owner_id(),
			_session.encounter_combat_bindings(_active_encounter),
			_session.combat_random_source(),
			_session.encounter_skill_effect_registry(),
			_resolution,
		)
		steps += 1
		cycles += advanced.cycles_processed
		events.append_array(advanced.events())
		_keep_echo()
		# What an NPC said in the fight (chat_msg_combat), for the 任务 page (前两小时 D).
		for event: CombatSchedulerEvent in advanced.events():
			if event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null and _session != null:
				for line: VisionLine in event.chat.lines():
					_session.chat_heard(_resident_npc(event.actor_id), line.template)
		if _resolution == null or _resolution.failure != CombatEncounterResolution.Failure.NONE or _resolution.result != null:
			break
		if holding:
			_resolution.advance_held(step, _session.encounter_combat_bindings(_active_encounter))
		remaining -= step
		if remaining <= 0.0 or not holding:
			break
	if steps > 1:
		advanced = CombatSchedulerAdvanceResult.new(advanced.outcome if cycles == 0 else CombatSchedulerAdvanceResult.Outcome.ADVANCED, cycles, events)
	if _resolution != null:
		if _resolution.failure != CombatEncounterResolution.Failure.NONE:
			_abort_failed_resolution()
		elif _resolution.result != null:
			_resolution.reconcile_relationships()
			complete(_resolution.result)
	return advanced


## A failed opportunity, attack chain or lifecycle ends the fight where it stood instead of
## freezing it: damage dealt so far stays, anyone already below zero kee falls
## (char.c heart_beat does that outside any fight), both sides disengage and the
## world returns. Development builds log the cause; tests fail on it.
func _abort_failed_resolution() -> void:
	if _active_encounter.phase != CombatEncounterLifecycle.Value.ACTIVE:
		return
	_last_abort_detail = _failure_detail()
	_aborted_total += 1
	if OS.is_debug_build():
		push_error("Combat encounter %s aborted: %s" % [_active_encounter.encounter_id, _last_abort_detail])
	_end_where_it_stands()


## Ends the active fight where it stands, as a failed one ends (damage so far stays, the
## fallen fall, both sides disengage, the world returns), but as nobody's failure: nothing is
## logged or counted. For a caller that needs a fight out of the way: a suite done with the
## fight it started. Whether a fight ended and the world came back.
func stop_where_it_stands() -> bool:
	if _active_encounter == null or _active_encounter.phase != CombatEncounterLifecycle.Value.ACTIVE or _resolution == null:
		return false
	_last_abort_detail = "stopped where it stood"
	var ended: CombatEncounterCompletionResult = _end_where_it_stands()
	return ended != null and ended.succeeded()


func _end_where_it_stands() -> CombatEncounterCompletionResult:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var bindings: Array[CombatSliceCharacterBinding] = _session.encounter_combat_bindings(_active_encounter)
	if map != null:
		for victim: CombatSliceCharacterBinding in bindings:
			map.keep_alive(victim)
			var required: CombatSliceOpportunityResult = CombatSliceOpportunityExecutor.inspect_lifecycle(victim)
			if required != null and victim.exists_in_encounter:
				map.execute_encounter_lifecycle(victim, required, bindings, victim.relationship.last_damage_from_id)
	_resolution.disengage_all()
	return _return_world(CombatEncounterResult.new(_active_encounter.encounter_id, _active_encounter.mode,
		CombatEncounterResultKind.Value.ABORTED, [], [], []))


func _failure_detail() -> String:
	var parts: Array[String] = ["failure=%s" % CombatEncounterResolution.Failure.find_key(_resolution.failure)]
	var special: SpecialReport = _resolution.failed_special
	if special != null:
		for attack: SpecialAttack in special.attacks():
			parts.append("special %s>%s chain=%s" % [attack.attacker_id, attack.victim_id, "none" if attack.chain == null else CombatAttackChainResult.Outcome.find_key(attack.chain.outcome)])
			if attack.forward != null:
				parts.append(_ordinary_detail("special", attack.forward.ordinary_attack_result))
		return " ".join(parts)
	var events: Array[CombatSchedulerEvent] = _active_scheduler.events_after(0)
	var opportunity: CombatSliceOpportunityResult = null
	for index: int in range(events.size() - 1, -1, -1):
		if events[index].resolution != null:
			opportunity = events[index].resolution
			parts.append("actor=%s target=%s" % [events[index].actor_id, events[index].target_id])
			break
	if opportunity != null:
		parts.append("opportunity=%s@%s" % [CombatSliceOpportunityResult.Outcome.find_key(opportunity.outcome), CombatSliceOpportunityResult.ReachedStage.find_key(opportunity.reached_stage)])
		if opportunity.opponent_selection_result != null:
			parts.append("selection=%s" % CombatOpponentSelectionResult.Outcome.find_key(opportunity.opponent_selection_result.outcome))
		if opportunity.fight_decision_result != null:
			parts.append("fight=%s@%s" % [CombatFightDecisionResult.Outcome.find_key(opportunity.fight_decision_result.outcome), CombatFightDecisionResult.FailureStage.find_key(opportunity.fight_decision_result.failure_stage)])
		var forward: CombatSingleAttackExecutionResult = opportunity.forward_result
		if forward != null:
			parts.append("forward=%s@%s" % [CombatSingleAttackExecutionResult.Outcome.find_key(forward.outcome), CombatSingleAttackExecutionResult.FailureStage.find_key(forward.failure_stage)])
			parts.append(_ordinary_detail("forward", forward.ordinary_attack_result))
		if opportunity.chain_result != null and opportunity.chain_result.reverse_execution_reached:
			parts.append(_ordinary_detail("reverse", opportunity.chain_result.reverse_ordinary_result))
		if opportunity.chain_result != null:
			parts.append("chain@%s" % CombatAttackChainResult.FailureStage.find_key(opportunity.chain_result.failure_stage))
	return " ".join(parts)


static func _ordinary_detail(label: String, ordinary: CombatOrdinaryAttackResult) -> String:
	if ordinary == null:
		return "%s.ordinary=none" % label
	var text: String = "%s.ordinary=%s@%s" % [label, CombatOrdinaryAttackResult.Outcome.find_key(ordinary.outcome), CombatOrdinaryAttackResult.FailureStage.find_key(ordinary.failure_stage)]
	if ordinary.has_base_result:
		text += " %s.attack=%s@%s" % [label, CombatAttackResult.Outcome.find_key(ordinary.base_result.outcome), CombatAttackResult.FailureStage.find_key(ordinary.base_result.failure_stage)]
	if ordinary.progression_result != null:
		text += " %s.progression@%s" % [label, CombatProgressionResult.FailureStage.find_key(ordinary.progression_result.failure_stage)]
	return text


func start(trigger: CombatTrigger) -> CombatEncounterStartResult:
	if trigger == null or not trigger.is_valid():
		return CombatEncounterStartResult.new()
	if trigger.cause == CombatTriggerCause.Value.QUEST:
		return _start_failure(CombatEncounterStartResult.Outcome.UNSUPPORTED_CAUSE, trigger)
	if not CombatEncounterModePolicy.supports(trigger):
		return _start_failure(CombatEncounterStartResult.Outcome.UNSUPPORTED_MODE, trigger)
	if not is_valid() or not _session.is_initialized():
		return _start_failure(CombatEncounterStartResult.Outcome.SESSION_NOT_READY, trigger)
	if trigger.source_location.map_id != _session.active_map_id():
		return _start_failure(CombatEncounterStartResult.Outcome.LOCATION_MISMATCH, trigger)
	if has_active_encounter() or not _world_gate.is_open() or not _departure.is_empty():
		return _start_failure(
			CombatEncounterStartResult.Outcome.ENCOUNTER_ALREADY_ACTIVE,
			trigger,
		)

	var participants: Array[CombatParticipant] = []
	for candidate: CombatTriggerCandidate in trigger.candidates():
		var binding: CombatEncounterAuthorityBinding = (
			_session.resolve_encounter_binding(candidate.participant_id)
		)
		var location: WorldLocationState = (
			_session.resolve_encounter_location(candidate.participant_id)
		)
		if binding == null or location == null:
			return _start_failure(
				CombatEncounterStartResult.Outcome.PARTICIPANT_NOT_FOUND,
				trigger,
			)
		# kill.c: the player's 攻击 may be at one lying unconscious (the production entries
		# admit only the one it names), and so may a servant's (haunt.c: its sheet's name).
		var downed: bool = (
			(trigger.cause == CombatTriggerCause.Value.PLAYER_LETHAL_ATTACK and candidate.participant_id != trigger.initiator_id)
			or (trigger.cause == CombatTriggerCause.Value.SERVANT_KILL and candidate.side_id == &"enemies")
		)
		if not _session.encounter_participant_is_available(candidate.participant_id, downed):
			return _start_failure(
				CombatEncounterStartResult.Outcome.PARTICIPANT_UNAVAILABLE,
				trigger,
			)
		if not _location_matches_trigger(trigger, candidate, location):
			return _start_failure(
				CombatEncounterStartResult.Outcome.LOCATION_MISMATCH,
				trigger,
			)
		participants.append(
			CombatParticipant.new(candidate.participant_id, candidate.side_id, binding)
		)
	if not CombatEncounterModePolicy.relationships_match(trigger, participants, _session.player_runtime().character_id):
		return _start_failure(CombatEncounterStartResult.Outcome.MODE_RELATIONSHIP_MISMATCH, trigger)

	var hostilities: Array[CombatDirectedHostility] = _derive_hostilities(
		participants
	)
	if participants.size() < 2 or hostilities.is_empty():
		return _start_failure(
			CombatEncounterStartResult.Outcome.RELATIONSHIP_TOPOLOGY_MISSING,
			trigger,
		)
	# A servant's fight has the player standing by: in it, fighting nobody.
	var standing_by: StringName = _session.player_runtime().character_id if trigger.cause == CombatTriggerCause.Value.SERVANT_KILL else &""
	if trigger.cause != CombatTriggerCause.Value.SCRIPTED and not _connected_to_initiator(trigger.initiator_id, participants, standing_by):
		return _start_failure(CombatEncounterStartResult.Outcome.RELATIONSHIP_TOPOLOGY_MISSING, trigger)
	var encounter_id := StringName(ENCOUNTER_ID_PREFIX + String(trigger.trigger_id))
	var encounter := CombatEncounter.new(encounter_id, trigger, participants, hostilities)
	if not encounter.is_valid() or not encounter.activate():
		return _start_failure(
			CombatEncounterStartResult.Outcome.ENCOUNTER_INVALID,
			trigger,
		)
	var scheduler := CombatEncounterScheduler.new(
		encounter,
		CombatSchedulerConfig.new(
			_session.encounter_opportunity_interval_seconds()
		),
	)
	if not scheduler.is_valid():
		return _start_failure(
			CombatEncounterStartResult.Outcome.SCHEDULER_PREPARATION_FAILED,
			trigger,
		)
	scheduler.configure_decisions(GameContent.catalog().pacing().decision_rules())
	scheduler.configure_styles(_style_of_npc)
	scheduler.configure_beats(GameContent.catalog().pacing().beat_rules(), _beats_of_npc)
	## NPC-only scripted encounters retain CXR3 behavior, with no player queue API.
	if encounter.participant_for(_session.player_runtime().character_id) != null:
		scheduler.configure_player_tactics(_session.player_runtime().character_id, _tactical_registry)
		scheduler.configure_insights(_note_habit, _note_wound)
	scheduler.configure_npc_chat(CombatNpcChat.new(_resident_npc, _npc_wield, _respect_of).with_villagers(_npc_wield_item, _age_of, _idle_partner).with_summons(_summon_beside).with_leaving(_walk_out_move))
	if not _world_gate.acquire(encounter_id):
		return _start_failure(
			CombatEncounterStartResult.Outcome.WORLD_FREEZE_FAILED,
			trigger,
		)
	if not _session.freeze_world_for_encounter(encounter_id):
		_world_gate.release(encounter_id)
		return _start_failure(
			CombatEncounterStartResult.Outcome.WORLD_FREEZE_FAILED,
			trigger,
		)
	_active_encounter = encounter
	_active_scheduler = scheduler
	_last_completion = null
	_open_with_stance(encounter)
	_unspent_at_start = _player_unspent()
	var player_now: WorldPlayerRuntimeState = _session.player_runtime()
	_player_at_start = CombatSparSummary.snapshot(null if player_now == null else player_now.state) if encounter.mode == CombatEncounterMode.Value.SPAR else {}
	_spar_summary = null
	_prime_echo(player_now)
	_session.progression_rewards().fight_began()
	_completed_feedback = null
	_resolution = null if encounter.mode == CombatEncounterMode.Value.SCRIPTED else CombatEncounterResolution.new(_session, encounter)
	return CombatEncounterStartResult.new(
		CombatEncounterStartResult.Outcome.STARTED,
		trigger.trigger_id,
		encounter_id,
	)


## command("wield <type>") / command("unwield <type>") for an NPC in the fight: its
## combat content afterwards (null when nothing changed).
func _npc_wield(character_id: StringName, weapon_type: StringName, on: bool) -> CombatSliceContentProfile:
	var map: WorldMapController = _session.active_map() as WorldMapController
	if map == null or not map.npc_wield_by_type(character_id, weapon_type, on):
		return null
	return map.npc_combat_content(character_id)


## command("wield <id>") for an NPC in the fight (青石村's 菜刀, dagger): its combat
## content afterwards, null when it carries none.
func _npc_wield_item(character_id: StringName, item_definition_id: StringName) -> CombatSliceContentProfile:
	var map: WorldMapController = _session.active_map() as WorldMapController
	if map == null or not map.npc_wield_item(character_id, item_definition_id):
		return null
	return map.npc_combat_content(character_id)


## query("age") of a participant.
func _age_of(character_id: StringName) -> int:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player != null and player.character_id == character_id:
		return player.facts.age
	var npc: NpcRuntimeState = _resident_npc(character_id)
	return 0 if npc == null else npc.age


## present("<partner>", environment()) and not is_fighting(): its character ID, or "".
func _idle_partner(character_id: StringName, partner_definition_id: StringName) -> StringName:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var partner: NpcRuntimeState = null if map == null else map.idle_npc_beside(character_id, partner_definition_id)
	return &"" if partner == null else partner.character_id


## cast.c: environment(me)->query("no_magic") for a participant.
func _no_magic(character_id: StringName) -> bool:
	var location: WorldLocationState = _session.resolve_encounter_location(character_id)
	return location != null and GameContent.catalog().zone_forbids_magic(location.zone_id)


## A spell's summoned NPC comes beside its caster (saveme.c): its character ID, or "".
func _summon_beside(caster_id: StringName, definition_id: StringName) -> StringName:
	var map: WorldMapController = _session.active_map() as WorldMapController
	return &"" if map == null else map.summon_beside(caster_id, definition_id)


## Whether an NPC of `definition_id` who caught the player fights them now (WorldMapDebts).
func _settle_offered(definition_id: StringName) -> bool:
	var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
	return map != null and map.debts.creditor(definition_id, true) != null


## do_return() in the fight: WorldMapDebts.settle(), and where the NPC goes when paid.
func _settle(definition_id: StringName) -> Dictionary:
	var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = null if map == null else map.debts.creditor(definition_id, true)
	if npc == null:
		return {"settled": false, "lines": []}
	var settled: bool = map.debts.settle(npc)
	var spawn: NpcSpawnDefinition = GameContent.catalog().spawn(npc.spawn_id)
	return {"settled": settled, "lines": map.debts.last_lines.duplicate(), "npc": npc.character_id, "home": npc.world_location().zone_id if spawn == null else spawn.zone_id}


## npc.c random_move() for an NPC in the fight: the way go.c would take it now, or null.
func _walk_out_move(character_id: StringName, draw: Callable) -> NpcRandomMove.Move:
	var map: WorldMapController = _session.active_map() as WorldMapController
	return null if map == null else map.npc_life.walk_out_move(character_id, draw)


## RANK_D->query_respect() of a participant, in the shown language.
func _respect_of(character_id: StringName) -> String:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player != null and player.character_id == character_id:
		return tr(RankWords.query_respect(player.state.gender, player.facts.age, player.state.affiliation.class_id))
	var npc: NpcRuntimeState = _resident_npc(character_id)
	if npc == null:
		return ""
	return tr(RankWords.query_respect(npc.character_state.gender, npc.age, npc.definition().class_id, npc.definition().rank_respect))


## The NPC a participant is (npc.c chat() in the fight), or null.
func _resident_npc(character_id: StringName) -> NpcRuntimeState:
	var map: WorldMapController = _session.active_map() as WorldMapController
	return null if map == null else map.find_resident_npc(character_id)


func complete(result: CombatEncounterResult) -> CombatEncounterCompletionResult:
	if _active_encounter == null:
		return CombatEncounterCompletionResult.new()
	# The first attempted world return owns its receipt. Even FLED cannot retry
	# a failed return or replace the already derived gameplay result.
	if _last_completion != null:
		return _last_completion
	if _resolution != null and _resolution.failure != CombatEncounterResolution.Failure.NONE:
		return CombatEncounterCompletionResult.new()
	if _resolution != null and (_resolution.result == null or result == null or result.kind != _resolution.result.kind):
		return CombatEncounterCompletionResult.new(CombatEncounterCompletionResult.Outcome.INVALID_RESULT)
	var encounter_id: StringName = _active_encounter.encounter_id
	if (
		result == null
		or not result.is_valid()
		or result.encounter_id != encounter_id
		or result.mode != _active_encounter.mode
	):
		return CombatEncounterCompletionResult.new(
			CombatEncounterCompletionResult.Outcome.INVALID_RESULT,
			encounter_id,
		)
	if not _result_is_allowed_for_mode(result):
		return CombatEncounterCompletionResult.new(
			CombatEncounterCompletionResult.Outcome.RESULT_NOT_ALLOWED_FOR_MODE,
			encounter_id,
		)
	if not _active_encounter.accepts_completion_result(result):
		return CombatEncounterCompletionResult.new(CombatEncounterCompletionResult.Outcome.INVALID_RESULT, encounter_id)
	return _return_world(result)


## Prevalidated result: RESOLVING, cancel the queued action, thaw, release, commit.
func _return_world(result: CombatEncounterResult) -> CombatEncounterCompletionResult:
	var encounter_id: StringName = _active_encounter.encounter_id
	var queued: CombatQueuedAction = _active_encounter.queued_player_action()
	if not _active_encounter.begin_resolving():
		return CombatEncounterCompletionResult.new(
			CombatEncounterCompletionResult.Outcome.RESOLVING_TRANSITION_FAILED,
			encounter_id,
		)
	if _active_scheduler != null and _active_scheduler.player_tactics() != null:
		_active_scheduler.player_tactics().report_completion_cancellation(queued)
	# Owner: fakefault.c's strike only in the fight it began in; a timed apply that
	# outlives the fight only takes its applies back.
	for participant: CombatParticipant in _active_encounter.participants():
		participant.binding.state.timed_applies.forget_targets()
		# 步玄 A (DECISIONS「打着念」): what a fight chant's lines added ends with the fight.
		participant.binding.state.timed_applies.stop_prefixed(CombatNpcChat.FIGHT_CHANT_PREFIX)
	# 战斗拍数 E: a 失衡 still owed ends with the fight.
	if _active_scheduler != null:
		_active_scheduler.release_stagger(_active_encounter.participants())
	# No await or deferred work: the Core stays RESOLVING throughout world return.
	# Local thaw only prepares the map; the same global gate still blocks gameplay.
	if not _session.thaw_world_after_encounter(encounter_id):
		_last_completion = CombatEncounterCompletionResult.new(
			CombatEncounterCompletionResult.Outcome.WORLD_THAW_FAILED,
			encounter_id,
			result,
		)
		return _last_completion
	if not _world_gate.release(encounter_id):
		_last_completion = CombatEncounterCompletionResult.new(
			CombatEncounterCompletionResult.Outcome.WORLD_GATE_RELEASE_FAILED,
			encounter_id,
			result,
		)
		return _last_completion
	# Prevalidated result, unchanged Core, synchronous non-reentrant gate release.
	# Commit terminal state only after both world-return operations succeeded.
	if not _active_encounter.complete(result):
		_last_completion = CombatEncounterCompletionResult.new(
			CombatEncounterCompletionResult.Outcome.COMPLETION_TRANSITION_FAILED, encounter_id, result,
		)
		return _last_completion
	_last_completion = CombatEncounterCompletionResult.new(
		CombatEncounterCompletionResult.Outcome.COMPLETED,
		encounter_id,
		result,
	)
	_completed_feedback = CombatCompletedFeedback.new(encounter_id, _active_scheduler)
	if result.kind == CombatEncounterResultKind.Value.SPAR_CONCLUDED:
		_spar_summary = _summarise_spar(encounter_id)
		_answer_question(_spar_summary)
	_keep_echo()
	# 师娘彩蛋 花紫会 H2: however it ended, a trial's mark on the two relationships goes with it.
	for relationship: CombatRelationshipState in _trial_relationships:
		relationship.trial_with = &""
	_trial_relationships.clear()
	# 战斗拍数 D: the guide's verdict, with the scheduler's counts still at hand.
	if result.kind == CombatEncounterResultKind.Value.LESSON_CONCLUDED:
		_conclude_lesson()
	else:
		_lesson_guide = null
		_lesson_guide_id = &""
	if _resolution != null and not _resolution.departure.is_empty():
		_departure = _resolution.departure
		_departed_encounter_id = encounter_id
	# go.c: who walked out of the fight is now where it went.
	var walked: Dictionary[StringName, StringName] = {}
	if _resolution != null:
		walked = _resolution.walked_out()
	if not walked.is_empty():
		if _resolution.ended_by_walking():
			_walked_out_encounter_id = encounter_id
		var map: WorldMapController = _session.active_map() as WorldMapController
		for character_id: StringName in walked:
			if map == null or not map.npc_life.walk_out(character_id, walked[character_id]):
				push_error("%s could not walk out to %s" % [character_id, walked[character_id]])
	_active_scheduler = null
	_active_encounter = null
	_session.progression_rewards().fight_ended(_unspent_at_start)
	return _last_completion


## The spar just ended, as the card after it shows it.
func _summarise_spar(encounter_id: StringName) -> CombatSparSummary:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player == null or _active_encounter == null:
		return null
	var mine: CombatParticipant = _active_encounter.participant_for(player.character_id)
	var opponents: Array[StringName] = []
	for participant: CombatParticipant in _active_encounter.participants():
		if mine != null and participant.side_id != mine.side_id:
			opponents.append(participant.participant_id)
	var winner: StringName = &"" if _resolution == null else _resolution.spar_winner()
	var rounds: int = 0 if _active_scheduler == null else _active_scheduler.rounds_completed()
	var summary: CombatSparSummary = CombatSparSummary.build(encounter_id, player.character_id, winner, opponents, rounds, _player_at_start, player.state)
	if _active_scheduler != null:
		for opponent_id: StringName in opponents:
			summary.missed[opponent_id] = _active_scheduler.missed_count(opponent_id, player.character_id)
	return summary


## 练功 四 (DECISIONS「入门的一问」): what the player heard comes back the first time their school
## wins them a beat in this fight (FamilyQuestion.echoes()): the fight is told the line.
func _prime_echo(player: WorldPlayerRuntimeState) -> void:
	_echo = null
	if player == null or _active_scheduler == null:
		return
	var school: SkillDefinition = school_of(player.character_id)
	if school == null:
		return
	for question: FamilyQuestion in GameContent.catalog().questions():
		if question.echoes(player.state, school.skill_id):
			_echo = question
			_active_scheduler.set_echo(player.character_id, school.skill_id, question.echo)
			return


## 练功 四: the echo was told in the fight: it is told once in a life (its mark).
func _keep_echo() -> void:
	if _echo == null or _active_scheduler == null or not _active_scheduler.echo_told():
		return
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player != null:
		player.state.marks[_echo.echoed_mark] = 1
	_echo = null


## 练功 四: the spar just ended was with the one a question is to be put to: he answers where he
## stands, whoever won — by the spar's own record of his blows that missed (none: the answer that
## needs none).
func _answer_question(summary: CombatSparSummary) -> void:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	var map: WorldMapController = _session.active_map() as WorldMapController
	if summary == null or player == null or map == null or map.hud() == null:
		return
	for opponent_id: StringName in summary.opponent_ids:
		var npc: NpcRuntimeState = _resident_npc(opponent_id)
		if npc == null or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
			continue
		for question: FamilyQuestion in GameContent.catalog().questions():
			if not question.answers(player.state, npc.definition().definition_id):
				continue
			# TRANSLATORS: one the player sparred with answers the question their master sent them with: {npc} who, {line} what they say.
			var line: String = TranslationServer.translate("{npc}说道：{line}").format({"npc": TranslationServer.translate(npc.definition().display_name), "line": TranslationServer.translate(question.answer_for(summary.opponent_missed(opponent_id)))})
			# The mark is kept when the line is said, not before: it waits for the fight's screens
			# to go, and a game saved and left meanwhile has not heard it (he answers the next spar).
			var state: CharacterState = player.state
			var mark: String = question.answered_mark
			map.hud().npc_says_after_fight(npc, [ColoredLine.new(line)], [line], func() -> void: state.marks[mark] = 1)
			return


## The player's unspent potential (A2: told once a fight fills it).
func _player_unspent() -> int:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player == null or player.state == null:
		return 0
	return player.state.progression.potential - player.state.progression.potential_spent


func _location_matches_trigger(
	trigger: CombatTrigger,
	candidate: CombatTriggerCandidate,
	location: WorldLocationState,
) -> bool:
	var source: WorldLocationState = trigger.source_location
	if candidate.participant_id == trigger.initiator_id:
		return location.same_location(source)
	return (
		location.region_id == source.region_id
		and location.map_id == source.map_id
		and location.shares_combat_location(source)
	)


## Side hostility is not proof that each individual participates. Follow actual
## directed opponent edges in either direction; do not invent reciprocal fights.
## `standing_by`: one who is in the fight without an edge (the player beside their servant).
func _connected_to_initiator(id: StringName, participants: Array[CombatParticipant], standing_by: StringName = &"") -> bool:
	var reached: Array[StringName] = [id]
	if not standing_by.is_empty() and standing_by != id:
		reached.append(standing_by)
	var cursor: int = 0
	while cursor < reached.size():
		for actor: CombatParticipant in participants:
			if actor.participant_id != reached[cursor]:
				continue
			for target: CombatParticipant in participants:
				if target.participant_id in reached or actor.side_id == target.side_id:
					continue
				if actor.binding.relationship.has_opponent(target.participant_id) or target.binding.relationship.has_opponent(actor.participant_id):
					reached.append(target.participant_id)
		cursor += 1
	return reached.size() == participants.size()

func _derive_hostilities(
	participants: Array[CombatParticipant],
) -> Array[CombatDirectedHostility]:
	var result: Array[CombatDirectedHostility] = []
	for actor: CombatParticipant in participants:
		for target: CombatParticipant in participants:
			if (
				actor.participant_id == target.participant_id
				or actor.side_id == target.side_id
				or not actor.binding.relationship.has_opponent(target.participant_id)
			):
				continue
			var hostility := CombatDirectedHostility.new(actor.side_id, target.side_id)
			var duplicate: bool = false
			for observed: CombatDirectedHostility in result:
				duplicate = duplicate or observed.same_direction(hostility)
			if not duplicate:
				result.append(hostility)
	return result


func _result_is_allowed_for_mode(result: CombatEncounterResult) -> bool:
	match result.mode:
		CombatEncounterMode.Value.SCRIPTED:
			return result.kind == CombatEncounterResultKind.Value.SCRIPTED
		CombatEncounterMode.Value.SPAR:
			return result.kind in [
				CombatEncounterResultKind.Value.SPAR_CONCLUDED,
				CombatEncounterResultKind.Value.FLED,
			]
		CombatEncounterMode.Value.LESSON:
			return result.kind in [
				CombatEncounterResultKind.Value.LESSON_CONCLUDED,
				CombatEncounterResultKind.Value.FLED,
			]
		CombatEncounterMode.Value.LETHAL:
			return result.kind in [
				CombatEncounterResultKind.Value.VICTORY,
				CombatEncounterResultKind.Value.DEFEAT,
				CombatEncounterResultKind.Value.FLED,
			]
	return false


func _start_failure(outcome: int, trigger: CombatTrigger) -> CombatEncounterStartResult:
	return CombatEncounterStartResult.new(
		outcome,
		&"" if trigger == null else trigger.trigger_id,
	)
