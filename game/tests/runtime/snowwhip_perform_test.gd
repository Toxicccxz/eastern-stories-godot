extends RefCounted

## 《第四鞭》. TEST-ONLY gear, marks, resources and scripted draws. The attack,
## riposte and next-blow penalty run through the same paths as a player's.
const Staff := preload("res://tests/runtime/cloudstaff_perform_test.gd")
const Rain := preload("res://tests/runtime/rainpress_test.gd")
const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Beats := preload("res://tests/runtime/combat_beats_test.gd")
const WHIP: StringName = &"es2:obj/weapon/whip"
const SNOW: StringName = &"gather_snow"
const SILK: StringName = &"draw_silk"
const SNOW_MARK: String = "学了收雪"
const SILK_MARK: String = "学了牵丝"

var _count: int = 0
var _failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	_test_reach()
	for move: StringName in [SNOW, SILK]:
		for outcome: CombatAttackResult.Outcome in [CombatAttackResult.Outcome.DODGE, CombatAttackResult.Outcome.PARRY, CombatAttackResult.Outcome.HIT]:
			_test_attack(move, outcome)
		_test_refusals(move)
	_test_riposte()
	var turns: bool = BattlePace.manual_turns
	var stance: CombatStance.Value = BattlePace.stance
	_test_next_blow()
	BattlePace.manual_turns = turns
	BattlePace.stance = stance
	return {"assertions": _count, "failures": _failures.duplicate()}


func _equip(me: CombatSliceCharacterBinding, move: StringName) -> void:
	var state: CharacterState = me.state
	var whip: ItemContentDefinition = GameContent.catalog().item(WHIP)
	state.equipment.unwield(state.equipment.primary_weapon().instance_id)
	state.equipment.wield(EquippedWeaponRef.new(&"test.whip", whip.weapon_definition()), false)
	me.replace_content(CombatSliceContentProfile.new(WHIP, &"whip", whip.weapon_damage))
	state.skills.set_raw_level(&"whip", 40)
	state.skills.set_raw_level(&"snowwhip", 40)
	state.skills.map_skill(&"whip", &"snowwhip")
	state.recovery.inner_force = CharacterInternalResourceState.new(15, 150)
	if not move.is_empty():
		state.marks[SNOW_MARK if move == SNOW else SILK_MARK] = 1


func _context(move: StringName, outcome: CombatAttackResult.Outcome = CombatAttackResult.Outcome.DODGE) -> SpecialContext:
	var fighters := CombatSliceDemoFactory.create_participants()
	_equip(fighters[0], move)
	fighters[0].relationship.add_opponent(fighters[1].character_id)
	fighters[1].relationship.add_opponent(fighters[0].character_id)
	var effects := SkillImprovementEffectRegistry.new()
	effects.register_legacy_defaults()
	return CombatSpecialAttackSource.context_for(fighters[0], fighters, Staff.Rolls.new(outcome), effects)


func _test_reach() -> void:
	var ctx := _context(&"")
	var state: CharacterState = ctx.me.state
	_check(not PerformService.perform(ctx, SNOW) and not PerformService.perform(ctx, SILK), "neither name before the lesson")
	_check(state.recovery.inner_force.current == 15 and ctx.attacks.is_empty(), "no force spent before learning")
	state.marks[SNOW_MARK] = 1
	state.marks[SILK_MARK] = 1
	_check(PerformService.offered(state, ctx.catalog) == [SILK], "even both marks offer only the private name")
	state.skills.unmap_skill(&"whip")
	_check(PerformService.offered(state, ctx.catalog).is_empty(), "requires 寒雪鞭法 enabled")
	state.skills.map_skill(&"whip", &"snowwhip")
	state.equipment.unwield(state.equipment.primary_weapon().instance_id)
	_check(PerformService.offered(state, ctx.catalog).is_empty(), "requires a whip in hand")
	var buttons := BattleActionPresentationCatalog.new()
	for move: StringName in [SNOW, SILK]:
		var action: StringName = CombatPerformTacticalPolicy.action_id_for(move)
		var tip: String = buttons.tooltip_for(action)
		_check(tip.contains("使出「收雪」" if move == SNOW else "使出「牵丝」") and tip.contains("15") and tip.contains("50%"), "named button and hint: " + tip)


func _test_attack(move: StringName, outcome: CombatAttackResult.Outcome) -> void:
	var ctx := _context(move, outcome)
	var target: SpecialSide = ctx.enemies[0]
	var name := "%s %s" % [move, CombatAttackResult.Outcome.find_key(outcome)]
	_check(PerformService.offered(ctx.me.state, ctx.catalog) == [move], name + " learned name only")
	_check(PerformService.perform(ctx, move) and ctx.attacks.size() == 1, name + " one attack")
	if ctx.attacks.size() != 1:
		return
	var attack: SpecialAttack = ctx.attacks[0]
	_check(attack.is_complete() and attack.forward.ordinary_attack_result.base_result.outcome == outcome, name + " scripted outcome")
	var ordinary := _context(&"", outcome)
	ordinary.do_attack(ordinary.me, ordinary.enemies[0])
	_check(target.state.vitality.current == ordinary.enemies[0].state.vitality.current, name + " ordinary damage")
	var report := ctx.report()
	var cost: int = ctx.catalog.pacing().beat_rules().cost_of_action(CombatBeatRules.perform_key(move))
	var hit: bool = outcome == CombatAttackResult.Outcome.HIT
	_check(ctx.me.state.recovery.inner_force.current == (15 if hit else 0) and cost == 1 and not report.won_beat, name + " cost refunded on hit only, one beat, none won")
	_check(report.opened().is_empty() if hit else report.private_opening and report.opened() == {target.character_id: 50}, name + " only a defense leaves the opponent open")
	_check(ctx.lines.size() == (1 if hit else 2) and ctx.lines[0].template.contains(SpecialFunctions.perform(move).label), name + " the right name and recovery")


func _test_refusals(move: StringName) -> void:
	var ctx := _context(move)
	var force: CharacterInternalResourceState = ctx.me.state.recovery.inner_force
	force.current = 14
	_check(not PerformService.perform(ctx, move) and force.current == 14 and ctx.attacks.is_empty(), "%s one force short" % move)
	force.current = 15
	ctx.me.relationship.remove_opponent(ctx.enemies[0].character_id)
	_check(not PerformService.perform(ctx, move) and force.current == 15 and ctx.attacks.is_empty(), "%s out of combat" % move)


func _test_riposte() -> void:
	for lethal: bool in [false, true]:
		var ctx := _context(SNOW)
		ctx.enemies[0].relationship.set_guarding(true)
		if lethal:
			ctx.enemies[0].relationship.mark_lethal_target(ctx.me.character_id)
			ctx.me.state.vitality.current = 1
		_check(PerformService.perform(ctx, SNOW) and ctx.attacks.size() == 1 and ctx.attacks[0].chain.reverse_execution_reached, "riposte")
		_check(ctx.me.state.vitality.current < 0 if lethal else not ctx.is_fighting(), "riposte ends fight or knocks the wielder out")
		_check(ctx.opened.is_empty() and ctx.lines.size() == 1, "no recovery after the riposte")


func _test_next_blow() -> void:
	var beats := Beats.new()
	var f := Fixtures.new()._fixture()
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(Rain.AnyMode.new(SILK))
	f.scheduler.configure_decisions(Beats._rules())
	f.scheduler.configure_player_tactics(Fixtures.ACTOR_ID, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	f.scheduler.configure_beats(GameContent.catalog().pacing().beat_rules(), func(_id: StringName) -> int: return 2)
	_equip(f.bindings[0], SILK)
	f.encounter.set_current_target(Fixtures.ACTOR_ID, Fixtures.TARGET_ID)
	f.random = Rain._zeros()
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	beats._advance(f)
	var request := CombatTacticalRequest.new(&"silk", Fixtures.ENCOUNTER_ID, Fixtures.ACTOR_ID, CombatPerformTacticalPolicy.action_id_for(SILK), CombatTacticalRequest.Category.MARTIAL_SPECIAL)
	_check(f.scheduler.player_tactics().submit(request, true, Fixtures.ENCOUNTER_ID, f.bindings).accepted(), "order accepted")
	f.scheduler.open_round()
	beats._advance(f)
	var mine: CombatRoundBeats = f.scheduler.round_beats_of(Fixtures.ACTOR_ID)
	_check(mine.spent.has(CombatBeatRules.perform_key(SILK)) and mine.earned.is_empty(), "no extra beat for the recovery")
	f.scheduler._fill_modifiers(f.bindings)
	var victim: CombatRoundModifiers.Fighter = f.scheduler._modifiers.read(Fixtures.TARGET_ID)
	_check(victim.extra_opening(Fixtures.ACTOR_ID) == 50 and victim.extra_opening(&"ally") == 0, "only the whip owner gets the 50% opening")
	victim.exposed_percent = 30
	_check(victim.extra_opening(Fixtures.ACTOR_ID) == 20, "overlapping openings use the larger penalty")
	f.scheduler._spend_private(&"ally", Fixtures.TARGET_ID)
	_check(f.scheduler.exposed(Fixtures.TARGET_ID), "an ally cannot spend it")
	_check(f.scheduler.choose_attack(&"es2:daemon/skill/snowwhip/han-feng-qi-xi", f.bindings), "follow with 寒风起兮")
	beats._advance(f, 0.0)
	_check(not f.scheduler.exposed(Fixtures.TARGET_ID), "the next blow used up the opening")


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("snowwhip: " + label)
