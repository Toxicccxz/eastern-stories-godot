extends RefCounted

## 一炷香: both names run through perform.c, with an actual staff and a real direct attack.
## TEST-ONLY: the fixture's skills, marks and resources, the scripted gate rolls.
const STAFF: StringName = &"es2:d/sanyen/obj/broom"
const REST: StringName = &"rest_cloud"
const LINGER: StringName = &"linger_cloud"
const REST_MARK: String = "学了息云"
const LINGER_MARK: String = "学了留云"

var _count: int = 0
var _failures: Array[String] = []


## Small draws (move, limb) take the first entry. Of the large draws (dodge,
## parry) only the chosen defense rolls zero. A riposte goes through both gates.
class Rolls extends CombatRandomSource:
	var defend_at: int = 0

	func _init(outcome: CombatAttackResult.Outcome) -> void:
		if outcome == CombatAttackResult.Outcome.DODGE:
			defend_at = 1
		elif outcome == CombatAttackResult.Outcome.PARRY:
			defend_at = 2

	func next_below(bound: int) -> int:
		if bound < 100:
			return 0
		defend_at -= 1
		return 0 if defend_at == 0 else bound - 1


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	_test_reach()
	_test_riposte()
	for move: StringName in [REST, LINGER]:
		_test_attack(move, CombatAttackResult.Outcome.DODGE, 110, 130)
		_test_attack(move, CombatAttackResult.Outcome.PARRY, 148, 160)
		_test_attack(move, CombatAttackResult.Outcome.HIT, 110, 110)
		_test_attack(move, CombatAttackResult.Outcome.DODGE, 150, 160)
		_test_refusals(move)
	return {"assertions": _count, "failures": _failures.duplicate()}


func _context(move: StringName, outcome: CombatAttackResult.Outcome = CombatAttackResult.Outcome.DODGE) -> SpecialContext:
	var fighters := CombatSliceDemoFactory.create_participants()
	var me: CombatSliceCharacterBinding = fighters[0]
	var state: CharacterState = me.state
	state.equipment.unwield(state.equipment.primary_weapon().instance_id)
	var staff: ItemContentDefinition = GameContent.catalog().item(STAFF)
	state.equipment.wield(EquippedWeaponRef.new(&"test.staff", staff.weapon_definition()), false)
	me.replace_content(CombatSliceContentProfile.new(STAFF, &"staff", staff.weapon_damage))
	state.skills.set_raw_level(&"staff", 40)
	state.skills.set_raw_level(&"cloudstaff", 40)
	state.skills.map_skill(&"staff", &"cloudstaff")
	state.recovery.inner_force = CharacterInternalResourceState.new(50, 100)
	state.vitality = CharacterResourceState.new(110, 150, 200)
	if not move.is_empty():
		state.marks[REST_MARK if move == REST else LINGER_MARK] = 1
	me.relationship.add_opponent(fighters[1].character_id)
	fighters[1].relationship.add_opponent(me.character_id)
	var effects := SkillImprovementEffectRegistry.new()
	effects.register_legacy_defaults()
	return CombatSpecialAttackSource.context_for(me, fighters, Rolls.new(outcome), effects)


func _test_reach() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var ctx := _context(&"")
	var state: CharacterState = ctx.me.state
	_check(not PerformService.perform(ctx, REST) and not PerformService.perform(ctx, LINGER), "neither name without the lesson")
	_check(state.recovery.inner_force.current == 50 and ctx.attacks.is_empty(), "untaught spends nothing")
	state.marks[REST_MARK] = 1
	_check(PerformService.offered(state, catalog) == [REST], "only 息云")
	state.marks[LINGER_MARK] = 1
	_check(PerformService.offered(state, catalog) == [LINGER], "even with both marks only 留云")
	state.equipment.unwield(state.equipment.primary_weapon().instance_id)
	_check(PerformService.offered(state, catalog).is_empty(), "no staff, no perform")
	var hint: String = SpecialFunctions.perform(REST).hint(catalog)
	_check(hint == SpecialFunctions.perform(LINGER).hint(catalog) and hint.contains("15") and hint.contains("20"), "one move, one cost and one recovery")


func _test_attack(move: StringName, outcome: CombatAttackResult.Outcome, before: int, after: int) -> void:
	var ctx := _context(move, outcome)
	var me: CharacterState = ctx.me.state
	me.vitality.current = before
	var victim: CharacterState = ctx.enemies[0].state
	var start: int = victim.vitality.current
	var which := "%s %s" % [move, CombatAttackResult.Outcome.find_key(outcome)]
	_check(PerformService.offered(me, ctx.catalog) == [move], which + ": only the learned name")
	_check(PerformService.perform(ctx, move) and ctx.attacks.size() == 1, which + ": one blow")
	if ctx.attacks.size() != 1:
		return
	var attack: SpecialAttack = ctx.attacks[0]
	_check(attack.is_complete() and attack.forward.ordinary_attack_result.base_result.outcome == outcome, which + ": resolved as scripted")
	_check((victim.vitality.current < start) == (outcome == CombatAttackResult.Outcome.HIT), which + ": only a hit deals damage")
	var key: StringName = CombatBeatRules.perform_key(move)
	_check(me.recovery.inner_force.current == 35 and ctx.catalog.pacing().beat_rules().cost_of_action(key) == 1 and not ctx.wins_beat, which + ": 15 force and one hand")
	_check(me.vitality.current == after and me.vitality.effective == (150 if outcome == CombatAttackResult.Outcome.HIT else 160) and me.vitality.maximum == 200, which + ": heals wounds and kee, got %d" % me.vitality.current)
	_check(ctx.lines.size() == (2 if after > before else 1) and ctx.lines[0].template.contains("「息云」" if move == REST else "「留云」"), which + ": named, breath only when kee restored")


func _test_riposte() -> void:
	for lethal: bool in [false, true]:
		var ctx := _context(REST)
		ctx.enemies[0].relationship.set_guarding(true)
		if lethal:
			ctx.enemies[0].relationship.mark_lethal_target(ctx.me.character_id)
			ctx.me.state.vitality.current = 1
		_check(PerformService.perform(ctx, REST) and ctx.attacks.size() == 1 and ctx.attacks[0].chain.reverse_execution_reached, "a riposte")
		if lethal:
			_check(ctx.me.state.vitality.current < 0 and ctx.lines.size() == 1, "a knockout cannot be healed away")
		else:
			_check(not ctx.is_fighting() and ctx.lines.size() == 1, "no breath after a riposte wins the spar")


func _test_refusals(move: StringName) -> void:
	var ctx := _context(move)
	ctx.me.state.recovery.inner_force.current = 14
	_check(not PerformService.perform(ctx, move) and ctx.me.state.recovery.inner_force.current == 14 and ctx.attacks.is_empty(), "%s short of force" % move)
	ctx.me.state.recovery.inner_force.current = 15
	ctx.me.relationship.remove_opponent(ctx.enemies[0].character_id)
	_check(not PerformService.perform(ctx, move) and ctx.me.state.recovery.inner_force.current == 15 and ctx.attacks.is_empty(), "%s outside a fight" % move)


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("cloudstaff: " + label)
