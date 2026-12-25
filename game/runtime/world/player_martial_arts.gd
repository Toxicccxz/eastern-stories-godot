class_name PlayerMartialArts
extends RefCounted

## The player's own training, anywhere outside a fight (the character panel's 武学
## page): cmds/std/enable.c, practice.c, exercise.c, selflearn.c, study.c, enforce.c
## and exert.c, each with fresh facts. The lines go to the log; `last_lines` keeps
## them for the page. Every request is refused (no lines) while portable actions are
## closed: in a fight, unconscious, between maps. enforce.c alone also works in the
## player's fight (the battle panel), where its lines are the battle log's; exert in a
## fight is the battle panel's queued action (CombatExertTacticalPolicy).

var last_lines: Array[ColoredLine] = []
var _session: WorldSessionController
var _learn_policies: SkillLearnPolicyRegistry


func _init(session: WorldSessionController) -> void:
	_session = session
	_learn_policies = SkillLearnPolicyRegistry.new()
	_learn_policies.register_known_legacy_policies()


func available() -> bool:
	return _session != null and _session.portable_inventory_available()


## query_temp("apply/<key>"): the worn armor's armor_prop, the wielded weapon's
## weapon_prop (equip.c) and timed applies (powerup), as combat counts them.
func apply_modifier(key: StringName) -> int:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	return apply_of(player.state, player.armor, key)


static func apply_of(state: CharacterState, armor: ArmorState, key: StringName) -> int:
	var value: int = armor.aggregate_numeric_modifiers().value(key)
	# equip.c wield(): both hands' weapon_prop (as CombatSliceProjectionBuilder._apply).
	for weapon: EquippedWeaponRef in [state.equipment.primary_weapon(), state.equipment.secondary_weapon()]:
		var content: ItemContentDefinition = null if weapon == null else GameContent.catalog().item(weapon.weapon_id)
		if content != null:
			value += content.weapon_apply.get(key, 0)
	return value + state.timed_applies.value(key)


## query_skill(skill): half the raw level, the mapped skill's level and apply/<skill>.
func effective_level(skill_id: StringName) -> int:
	return _session.player_runtime().state.skills.effective_level(skill_id, apply_modifier(skill_id))


## query_skill("force").
func force_level() -> int:
	return effective_level(&"force")


## The highest factor enforce.c accepts now.
func enforce_limit() -> int:
	return EnforceService.limit(force_level())


## enforce <points> (0 is none): outside a fight or in the player's own. Returns the
## lines; outside a fight they also go to the log.
func enforce(points: int) -> Array[ColoredLine]:
	var fighting: bool = in_own_fight()
	if not fighting and not available():
		return []
	var lines: Array[ColoredLine] = EnforceService.enforce(_state(), points, force_level())
	if fighting:
		last_lines = lines
	else:
		_say(lines)
	return lines


## The functions exert.c reaches with the enabled force.
func exert_functions() -> Array[StringName]:
	return ExertService.offered(_state(), GameContent.catalog())


## exert <function>, outside a fight.
func exert(function_id: StringName) -> ExertResult:
	if not available():
		return null
	var result: ExertResult = ExertService.exert(
		_state(), function_id, GameContent.catalog(), force_level(), false,
		_session.player_runtime().busy, _session.world_interaction_random_source().legacy_random, _effects(),
		_session.player_runtime().character_id,
	)
	# A powerup can raise bellicosity over the line: the warning reads on the page too.
	if Berserk.take_warning(_state()):
		result.lines.append(ColoredLine.new(tr(Berserk.WARNING), ColoredLine.HIR))
	_say(result.lines)
	# powerfade's 100 sen can take sen below zero: std/char.c's next heart beat makes
	# the player fall (run at once, as after 於兰天武's blows).
	var map := _session.active_map() as WorldMapController
	if map != null and _state().life_threshold() != CharacterState.LifeThreshold.ACTIVE:
		map.player_fall_below_zero()
	return result


## The functions exert.c reaches with the enabled force that work on the one named
## (lifeheal): the HUD offers them on the selected NPC.
func exert_at_functions() -> Array[StringName]:
	return ExertService.offered_at(_state(), GameContent.catalog())


## exert <function> <npc>, outside a fight, on an NPC in the player's place.
func exert_at(function_id: StringName, npc: NpcRuntimeState) -> ExertResult:
	if not available() or npc == null or not exert_at_functions().has(function_id):
		return null
	var target := SpecialSide.new(npc.character_id, npc.character_state, npc.busy, npc.relationship)
	target.living = npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	target.age = npc.age
	var result: ExertResult = ExertService.exert(
		_state(), function_id, GameContent.catalog(), force_level(), false,
		_session.player_runtime().busy, _session.world_interaction_random_source().legacy_random, _effects(),
		_session.player_runtime().character_id, [], Callable(), Callable(), target, tr(npc.definition().display_name),
	)
	_say(result.lines)
	return result


## The spells cast at oneself outside a fight that the enabled spells skill reaches
## (阴阳眼): the page's 法术 buttons.
func self_spells() -> Array[StringName]:
	var out: Array[StringName] = []
	for function_id: StringName in CastService.offered(_state(), GameContent.catalog()):
		if SpecialFunctions.cast(function_id).self_anywhere:
			out.append(function_id)
	return out


## Whether casting `function_id` at oneself now would leave the player below zero sen:
## they would fall unconscious (owner's rule: asked first). Not when cast.c or the file
## would refuse anyway.
func cast_self_knocks_out(function_id: StringName) -> bool:
	var spell: CastFunction = SpecialFunctions.cast(function_id)
	return (
		available() and spell != null and self_spells().has(function_id)
		and not _session.player_runtime().busy.is_busy() and not forbids_magic()
		and _state().spirit.current < spell.self_sen_cost(_state())
	)


## cast <function> on me, outside a fight (cmds/std/cast.c): its lines or refusal.
func cast_self(function_id: StringName) -> bool:
	if not available() or not self_spells().has(function_id):
		return false
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	var context := SpecialContext.new(player_side(player), [], _session.world_interaction_random_source().legacy_random, GameContent.catalog(), _effects())
	context.target = context.me
	var cast: bool = CastService.cast(context, function_id, forbids_magic())
	_say(_vision_lines(context))
	# Its sen below zero: char.c's next heart beat makes the player fall (run at once).
	var map := _session.active_map() as WorldMapController
	if map != null and _state().life_threshold() != CharacterState.LifeThreshold.ACTIVE:
		map.player_fall_below_zero()
	return cast


## The player's timed applies that ended outside a fight: a spell's remove_effect()
## (astral_vision.c's line). A perform's strikes only in the fight it began in (owner):
## outside one its applies are only taken back. A player lying unconscious reads nothing
## (damage.c unconcious() sets block_msg/all).
func effects_ended(entries: Array[CharacterTimedApplies.Entry]) -> void:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	for entry: CharacterTimedApplies.Entry in entries:
		var spell: CastFunction = SpecialFunctions.cast_ending(entry.effect_id)
		if spell == null or player == null or player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
			continue
		var context := SpecialContext.new(player_side(player), [], _session.world_interaction_random_source().legacy_random, GameContent.catalog(), _effects())
		spell.remove_effect(context, entry)
		var hud: SharedGameplayUI = _session.shared_ui()
		var lines: Array[ColoredLine] = _vision_lines(context)
		if hud != null and not lines.is_empty():
			hud.append_colored_lines(lines)


## The player as a spell file sees them (me).
static func player_side(player: WorldPlayerRuntimeState) -> SpecialSide:
	var state: CharacterState = player.state
	var armor: ArmorState = player.armor
	var side := SpecialSide.new(player.character_id, state, player.busy, player.relationship, func(key: StringName) -> int: return apply_of(state, armor, key))
	side.is_user = true
	side.age = player.facts.age
	side.location_id = player.world_location().combat_location_id
	return side


## message_vision() and write() of a spell cast at oneself, as the player reads them.
func _vision_lines(context: SpecialContext) -> Array[ColoredLine]:
	var lines: Array[ColoredLine] = []
	for line: VisionLine in context.report().lines():
		lines.append(ColoredLine.new(MessageGrammar.fill(tr(line.template), MessageGrammar.you(), tr("你")), line.color))
	return lines


## The player's room is no_magic (cast.c: 这里不准念咒文。).
func forbids_magic() -> bool:
	return GameContent.catalog().zone_forbids_magic(_session.player_runtime().world_location().zone_id)


## enable <use> <skill>.
func enable(use_id: StringName, skill_id: StringName) -> bool:
	if not available():
		return false
	var catalog: ContentCatalog = GameContent.catalog()
	var skill: SkillDefinition = catalog.skill(skill_id)
	if skill == null:
		return false
	var result: SkillMappingChangeResult = SkillEnableService.enable(_state(), skill, use_id)
	_say(TrainingLines.enable(result, catalog.skill(use_id), skill))
	return result.applied


## enable <use> none.
func disable(use_id: StringName) -> bool:
	if not available() or not SkillEnableService.disable(_state(), use_id):
		return false
	_say(TrainingLines.disable())
	return true


## practice <use>. necromancy.c's may conjure an NPC instead (PracticeConjuring): it comes
## beside the player and kill_ob()s them, who fight back (me->fight(bug)). `quiet` (a
## continuous run's step, PlayerTrainingRun) keeps the lines in last_lines only; a
## conjuring's lines open the fight and are always told. `beside_teacher` (a run held on a
## teacher's page; DECISIONS「跟师父学不看手里拿什么」, pacing teacher_lends_hand): valid_learn()
## and practice_skill() do not ask what the hands hold.
func practice(use_id: StringName, quiet: bool = false, preview: bool = false, beside_teacher: bool = false, stand_in: CharacterState = null) -> PracticeResult:
	if not available():
		return null
	var state: CharacterState = stand_in if preview and stand_in != null else _state()
	var special: SkillDefinition = GameContent.catalog().skill(state.skills.mapped_skill(use_id))
	var standing: NpcRuntimeState = standing_conjured()
	var location: WorldLocationState = _session.player_runtime().world_location()
	var spot: PracticeSpotDefinition = _session.practice_spot(&"practice", use_id)
	var lent: bool = beside_teacher and GameContent.catalog().pacing().teacher_lends_hand
	var policy: PracticePolicy = null if special == null else special.practice_policy()
	if lent and policy != null:
		policy = policy.hands_lent()
	var result: PracticeResult = PracticeService.practice(
		state, use_id,
		policy,
		null if special == null else (SkillLearnPolicyRegistry.known(true) if lent else _learn_policies).policy_for(special.skill_id),
		_fighting(), true, _effects(), _session.world_interaction_random_source().legacy_random,
		"" if standing == null else standing.definition().display_name,
		location != null and GameContent.catalog().zone_has_water(location.zone_id),
		preview,
		100 if spot == null else spot.percent,
	)
	if preview:
		return result
	if result.failure_reason == PracticeResult.FailureReason.PRACTICE_CONJURED:
		_conjure(result, special)
	else:
		_tell(_at_spot(TrainingLines.practice(result, special), spot, result.success and PracticeSpotDefinition.adds(result.improvement_amount, _percent(spot))), quiet)
	return result


## What practice <use> would do now, nothing changed (PracticeService's preview), or null.
func preview_practice(use_id: StringName, beside_teacher: bool = false) -> PracticeResult:
	return practice(use_id, true, true, beside_teacher)


## The same asked of `stand_in` (CharacterState.stand_in(): the player as lessons not yet taken
## would leave them, LessonTrial's student), here and now; nothing changed.
func preview_practice_as(stand_in: CharacterState, use_id: StringName, beside_teacher: bool = false) -> PracticeResult:
	return practice(use_id, true, true, beside_teacher, stand_in)


## 练习 of `skill_id` by oneself, here and now, through the use that takes it furthest
## (PracticeOffer; DECISIONS「一行一块牌」), what the hands hold asked as practice.c does; null where
## practice has no level to give (practice_bar() says why).
func practice_offer(skill_id: StringName) -> PracticeOffer:
	if not available():
		return null
	return PracticeOffer.of_skill(_state(), GameContent.catalog(), skill_id, preview_practice, _practice_percent, practice_rests())


## What keeps 练习 of `skill_id` by oneself from giving a level now (PracticeBar) — and one that
## conjures from being practised for that.
func practice_bar(skill_id: StringName) -> PracticeBar:
	return PracticeBar.of(_state(), GameContent.catalog(), skill_id, preview_practice, _practice_percent, practice_rests(), true)


## Everything the judgements of this page are made from, the place and its hour with it, as one
## number (TrainingFacts): the same as last time, and they would come out the same.
func facts() -> int:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	var location: WorldLocationState = player.world_location()
	var map := _session.active_map() as WorldMapController
	var body: Node2D = null if map == null else map.runtime_player_body()
	var seen: Array = [
		TrainingFacts.of(player.state), player.facts.age, player.armor.occupied_slots(), available(), practice_rests(), TrainingRun.rest_held_back(player.state),
		player.conjured_npc_id, standing_conjured() != null,
		&"" if location == null else location.zone_id, Vector2.ZERO if body == null else body.global_position,
	]
	# apply_modifier() of every use: what is worn, and what was cast (what is held is among the facts).
	var worn: ArmorNumericModifiers = player.armor.aggregate_numeric_modifiers()
	for use_id: StringName in SkillUseIds.KINDS:
		seen.append(worn.value(use_id) + player.state.timed_applies.value(use_id))
	# The hour, where a place of this map helps in its own only (a run's rests go through them).
	if map != null and GameContent.catalog().practice_spots_for_map(map.map_id()).any(func(spot: PracticeSpotDefinition) -> bool: return not spot.phases.is_empty()):
		seen.append(_session.day_clock().day_minutes())
	return hash(seen)


## How a run of the player's rests on the way, here and now (DECISIONS「歇的时候内力也回来」): fed by
## the school where that is, else on what the player carries; or not at all.
func practice_rests() -> PracticeEstimate.Rests:
	var fed: bool = _session.school_feeds()
	if not _rests(fed):
		return PracticeEstimate.Rests.NONE
	return PracticeEstimate.Rests.FED if fed else PracticeEstimate.Rests.OWN


## A run of the player's rests by itself where it cannot pay a step (PlayerTrainingRun._rest()):
## 自动歇 is on, no errand runs against its time, and a rest brings something back (`fed`: the
## school's table, school_feeds()).
func _rests(fed: bool) -> bool:
	var state: CharacterState = _state()
	return (
		GameContent.catalog().pacing().training_auto_rest and WorldSessionController.rest_offered()
		and not TrainingRun.rest_held_back(state) and RestRules.can_recover(state, fed)
	)


## The place's percent for 练习 through `use_id` (DECISIONS「练功的地方」; 100: none).
func _practice_percent(use_id: StringName) -> int:
	return _percent(_session.practice_spot(&"practice", use_id))


## practice <use> now would only add progress already full (PracticeService.weak_progress_full()).
func practice_progress_full(use_id: StringName) -> bool:
	return PracticeService.weak_progress_full(_state(), use_id)


## query_temp("mind_bug"): the NPC the player's practice conjured, while it is not dead
## (on any map), or null.
func standing_conjured() -> NpcRuntimeState:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player == null or player.conjured_npc_id.is_empty():
		return null
	for npc: NpcRuntimeState in _session.world_npcs():
		if npc.character_id == player.conjured_npc_id and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			return npc
	return null


## bug->move(environment(me)); bug->kill_ob(me); me->fight(bug); set_temp("mind_bug", bug):
## the practice's lines open the fight.
func _conjure(result: PracticeResult, special: SkillDefinition) -> void:
	var definition: NpcDefinition = GameContent.catalog().npc(result.conjured_npc_id)
	var lines: Array[ColoredLine] = TrainingLines.practice(result, special, definition.display_name)
	var map := _session.active_map() as WorldMapController
	var npc: NpcRuntimeState = null if map == null else map.conjure_beside_player(result.conjured_npc_id)
	if npc == null:
		push_error("practice could not conjure %s" % result.conjured_npc_id)
		_say(lines)
		return
	_session.player_runtime().conjured_npc_id = npc.character_id
	last_lines = lines
	if not map.npc_kills_player(npc, ColoredLine.texts(lines)):
		_say(lines)


## The 练习 button's hover for `use_id` when its skill's practice may conjure (owner,
## 茅山 A: practising 茅山道术 asks nothing, its hover tells of the 观想虫); "" otherwise.
func practice_hint(use_id: StringName) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var special: SkillDefinition = catalog.skill(_state().skills.mapped_skill(use_id))
	var policy: PracticePolicy = null if special == null else special.practice_policy()
	if policy == null or policy.conjuring == null or not policy is VitalityInnerForcePracticePolicy:
		return ""
	var paid := policy as VitalityInnerForcePracticePolicy
	var improved: SkillDefinition = catalog.skill(catalog.npc(policy.conjuring.npc_ids[0]).conjuring().skill_id)
	# TRANSLATORS: hover of 练习 for 茅山道术 (necromancy.c practice_skill()): {mana} mana and {sen} sen each time; {npcs} 观想虫或观想兽 may come and attack at once; while it lives no more practice; killed by the player's own hand {skill} (基本咒文) improves, killed by anyone else the player faints.
	return tr("每次练习耗 {mana} 点法力、{sen} 点神。心神一乱会变出{npcs}，它会立刻攻击你，活着时不能再练。亲手杀了它，{skill}会有长进；被别人杀了，你会昏倒。").format({
		"mana": paid.mana_cost, "sen": paid.spirit_cost, "npcs": PracticeLines.conjured(policy.conjuring, catalog), "skill": tr(improved.display_name),
	})


## exercise <kee>; `quiet` as practice()'s.
func exercise(kee: int, quiet: bool = false) -> CultivationResult:
	if not available():
		return null
	var spot: PracticeSpotDefinition = _session.practice_spot(&"exercise")
	var result: CultivationResult = CultivationService.exercise(_state(), kee, _fighting(), apply_modifier(&"force"), GameContent.catalog().pacing().player_exercise_gain, _percent(spot))
	_refresh_maxima(result)
	_tell(_at_spot(TrainingLines.exercise(result), spot, _spot_added(result, spot)), quiet)
	return result


## meditate <sen>; `quiet` as practice()'s.
func meditate(sen: int, quiet: bool = false) -> CultivationResult:
	if not available():
		return null
	var spot: PracticeSpotDefinition = _session.practice_spot(&"meditate")
	var result: CultivationResult = CultivationService.meditate(_state(), sen, _fighting(), apply_modifier(&"spells"), _percent(spot))
	_refresh_maxima(result)
	var lines: Array[ColoredLine] = TrainingLines.meditate(result)
	if result.success and _state().skills.raw_level(SkillIds.SPELLS) <= 0:
		lines.append(ColoredLine.new(tr(MEDITATE_NEEDS_SPELLS)))
	_tell(_at_spot(lines, spot, _spot_added(result, spot)), quiet)
	return result


## respirate <gin>; `quiet` as practice()'s.
func respirate(gin: int, quiet: bool = false) -> CultivationResult:
	if not available():
		return null
	var spot: PracticeSpotDefinition = _session.practice_spot(&"respirate")
	var result: CultivationResult = CultivationService.respirate(_state(), gin, _fighting(), apply_modifier(&"magic"), _percent(spot))
	_refresh_maxima(result)
	var lines: Array[ColoredLine] = TrainingLines.respirate(result)
	if result.success and _state().skills.raw_level(SkillIds.MAGIC) <= 0:
		lines.append(ColoredLine.new(tr(RESPIRATE_NEEDS_MAGIC)))
	_tell(_at_spot(lines, spot, _spot_added(result, spot)), quiet)
	return result


## Each cultivation's command (PracticeSpotDefinition.KINDS' name for it) and the use its skill is.
const CULTIVATIONS: Dictionary[TrainingRun.Kind, Array] = {
	TrainingRun.Kind.EXERCISE: [&"exercise", &"force"], TrainingRun.Kind.MEDITATE: [&"meditate", &"spells"],
	TrainingRun.Kind.RESPIRATE: [&"respirate", &"magic"],
}


## 打坐, 冥思 or 修行 (`kind`) as the player and the place stand now (CultivationOffer; DECISIONS
## 「打坐的气由游戏挑」): what a sitting spends and what a run to a goal comes to; null when the player
## cannot act, or it would grow nothing whatever is spent (cultivation_hint() says what is wanting).
func cultivation_offer(kind: TrainingRun.Kind) -> CultivationOffer:
	if not available() or not cultivation_hint(CultivationLines.BASICS[kind]).is_empty():
		return null
	var command: StringName = CULTIVATIONS[kind][0]
	var pacing: PacingDefinition = GameContent.catalog().pacing()
	var state: CharacterState = _state()
	var offer: CultivationOffer = CultivationOffer.of(
		state, kind, _session.player_runtime().facts.age, pacing, apply_modifier(CULTIVATIONS[kind][1]), _percent(_session.practice_spot(command)),
	)
	var how: PracticeEstimate.Rests = practice_rests()
	offer.rests = how != PracticeEstimate.Rests.NONE
	offer.fed = how == PracticeEstimate.Rests.FED
	var spot: PracticeSpotDefinition = _session.practice_spot(command, &"", true)
	if spot != null and not spot.phases.is_empty():
		# The place helps in its hours only (the road's pavilion at dawn), and a run goes through them.
		var clock: DayClock = _session.day_clock()
		offer.percent_at = func(minutes: int) -> int:
			return spot.percent if spot.helps(command, &"", clock.phase_id_at(clock.day_minutes() + minutes)) else 100
	return offer


## Native hints (owner, modern fixes II): with no 基本咒文 (基本法术) meditate.c
## (respirate.c) hits its bottleneck at once and says nothing of why.
## TRANSLATORS: after 冥思 (meditate) with no 基本咒文 (spells): mana cannot grow without it.
const MEDITATE_NEEDS_SPELLS: String = "需要先学会基本咒文，法力才能增长。"
## TRANSLATORS: after 修行 (respirate) with no 基本法术 (magic): atman cannot grow without it.
const RESPIRATE_NEEDS_MAGIC: String = "需要先学会基本法术，灵力才能增长。"
## Native (DECISIONS「打坐做不了就说」): what 打坐 waits for, said on the 武学 page beside its greyed keys.
## TRANSLATORS: the 武学 page: 打坐 cannot be done yet, no 内功 being known.
const EXERCISE_NEEDS_ART: String = "先向师父学一门内功心法，激发了才能打坐。"
## TRANSLATORS: the 武学 page: 打坐 cannot be done yet; {skill} is the 内功 the player knows and has not enabled (激发).
const EXERCISE_NEEDS_ENABLE: String = "先把{skill}激发为内功，才能打坐。"
## TRANSLATORS: the 武学 page: 打坐 would grow nothing yet, 基本内功 not being known.
const EXERCISE_NEEDS_FORCE: String = "先学会基本内功，打坐才长得了内力。"


## Whether 打坐 / 冥思 / 修行 (`skill_id` 基本内功, 基本咒文, 基本法术) can grow anything: what is
## wanting, for the 武学 page; "" when it can.
func cultivation_hint(skill_id: StringName) -> String:
	if _session == null or _session.player_runtime() == null:
		return ""
	var state: CharacterState = _state()
	if skill_id == SkillIds.FORCE:
		if state.skills.mapped_skill(SkillUseIds.FORCE).is_empty():
			for known: StringName in state.skills.raw_skill_ids():
				var skill: SkillDefinition = GameContent.catalog().skill(known)
				if skill != null and known != SkillIds.FORCE and state.skills.raw_level(known) > 0 and skill.can_enable_for(SkillUseIds.FORCE):
					# enable.c takes none before 基本内功 is learned.
					if state.skills.raw_level(SkillIds.FORCE) < 1:
						return tr(EXERCISE_NEEDS_FORCE)
					return tr(EXERCISE_NEEDS_ENABLE).format({"skill": tr(skill.display_name)})
			return tr(EXERCISE_NEEDS_ART)
		if state.recovery.inner_force.maximum <= 0 and CultivationService.exercise_cap(state, apply_modifier(SkillUseIds.FORCE)) <= 0:
			return tr(EXERCISE_NEEDS_FORCE)
		return ""
	if state.skills.raw_level(skill_id) > 0:
		return ""
	return tr(MEDITATE_NEEDS_SPELLS if skill_id == SkillIds.SPELLS else RESPIRATE_NEEDS_MAGIC)


## selflearn <skill>.
func self_learn(skill_id: StringName) -> SelfLearningResult:
	if not available():
		return null
	var result: SelfLearningResult = SelfLearningService.self_learn(
		_state(), skill_id, _fighting(), 0, _effects(), _session.world_interaction_random_source(),
	)
	_say(TrainingLines.self_learn(result, GameContent.catalog().skill(skill_id)))
	return result


## study <item>: an item the player carries.
func study(item_instance_id: StringName) -> StudyResult:
	if not available():
		return null
	var material: StudyMaterial = null
	var book_id: StringName = &""
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		if row.item_instance_id == item_instance_id:
			var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
			material = null if content == null else content.study
			book_id = &"" if content == null else content.item_definition_id
	var policy: SkillLearnPolicy = null if material == null else _learn_policies.policy_for(material.skill_id)
	var result: StudyResult = StudyService.study(_state(), material, policy, _fighting(), _effects())
	_say(TrainingLines.study(result, null if material == null else GameContent.catalog().skill(material.skill_id)))
	# A2: this study took the skill past what the book teaches (study.c's 太浅了 from now on).
	if result.outcome == StudyResult.Outcome.STUDIED and _state().skills.raw_level(material.skill_id) > material.max_skill:
		_session.progression_rewards().book_read_through(book_id)
	return result


## The items the player carries that study.c can read.
func study_items() -> Array[PlayerInventoryRowProjection]:
	var rows: Array[PlayerInventoryRowProjection] = []
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
		if content != null and content.study != null:
			rows.append(row)
	return rows


func _state() -> CharacterState:
	return _session.player_runtime().state


## Deviation (owner, modern fixes II, A7): ES2 recomputes max gin, kee and sen
## (race/human.c, a quarter of max atman, force and mana) only at login; here they
## follow at once when exercise, meditate or respirate raised a maximum.
func _refresh_maxima(result: CultivationResult) -> void:
	if result != null and result.completion == CultivationResult.Completion.MAXIMUM_INCREASED:
		CharacterDerivedValues.refresh_human_player_maxima(_state(), _session.player_runtime().facts.age)


func _fighting() -> bool:
	return _session.player_runtime().relationship.is_fighting()


## The player is conscious in an active fight of their own (enforce.c still works).
func in_own_fight() -> bool:
	if _session == null or not _session.is_initialized() or not _session.application_gameplay_allows_encounter_advance():
		return false
	var encounter: CombatEncounter = _session.combat_encounter_coordinator().active_encounter()
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	return (
		encounter != null and encounter.phase == CombatEncounterLifecycle.Value.ACTIVE
		and encounter.participant_for(player.character_id) != null
		and player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	)


func _effects() -> SkillImprovementEffectRegistry:
	return _session.encounter_skill_effect_registry()


static func _percent(spot: PracticeSpotDefinition) -> int:
	return 100 if spot == null else spot.percent


## Whether `spot` made this training give more than its formula alone (the cap reached: nothing kept).
func _spot_added(result: CultivationResult, spot: PracticeSpotDefinition) -> bool:
	return result != null and result.success and result.completion != CultivationResult.Completion.SKILL_CAP_REACHED and PracticeSpotDefinition.adds(result.calculated_gain, _percent(spot))


## TRANSLATORS: after a training line, at a place where that training goes further (a practice
## spot: a pavilion at dawn); %s is the place's name.
const AT_SPOT: String = "（在%s，这一趟比平日多得了几分。）"


## `lines` of a training that went through at `spot` (DECISIONS「练功的地方」): the first time
## the place helps, its mark is set (a 见闻 hangs on it) and its own line is told, always to the log;
## every time, one line says the place is why.
func _at_spot(lines: Array[ColoredLine], spot: PracticeSpotDefinition, went: bool) -> Array[ColoredLine]:
	if spot == null or not went:
		return lines
	var state: CharacterState = _state()
	if not state.marks.has(spot.mark):
		state.marks[spot.mark] = 1
		var hud: SharedGameplayUI = _session.shared_ui()
		if hud != null:
			hud.append_colored_lines([ColoredLine.new(tr(spot.first_line), ColoredLine.HIC)])
	lines.append(ColoredLine.new(tr(AT_SPOT) % tr(spot.display_name)))
	return lines


## To the log, or (quiet) only to last_lines.
func _tell(lines: Array[ColoredLine], quiet: bool) -> void:
	if quiet:
		last_lines = lines
	else:
		_say(lines)


func _say(lines: Array[ColoredLine]) -> void:
	last_lines = lines
	var hud: SharedGameplayUI = _session.shared_ui()
	if hud != null and not lines.is_empty():
		hud.append_colored_lines(lines)
