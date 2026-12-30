extends RefCounted

## 小野兽 (DECISIONS「小野兽」) in a real fight: the scheduler counts the player's own blows missed in a
## row, so a rat hard to hit is never missed more than three times running and never parries, while a
## man as hard to hit is still missed as the dice fall. Every blow's dodge draw is checked: only the
## player's own are eased, not a helper's, the rat's or a riposte. The game's own numbers for the two rats.

const BLOWS: int = 160


## The lab's player with nothing in hand: a beast never parried a weapon.
class BareHands:
	extends BattleLabFight
	func _wield(_definition_id: StringName) -> void:
		pass


var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_check_rats()
	var lab := BareHands.new(tree)
	var paces: Array = [BattlePace.manual_turns, BattlePace.opening]
	BattlePace.manual_turns = false
	BattlePace.opening = BattlePace.Opening.OFF
	var rat: Dictionary = await _fight(lab, "snow.npc.rat")
	_check(rat["longest"] == 3, "the rat: three missed in a row at most, and it came to that (%s)" % rat)
	_check(rat["wrong"] == 0 and rat["eased"] > 0 and rat["others"] > 0, "only the player's own blows at the rat are eased, by their own run of misses (%s)" % rat)
	_check(rat["parried"] == 0 and rat["dodged"] > 0 and rat["hit"] > 0, "the rat dodges and never parries (%s)" % rat)
	var bandit: Dictionary = await _fight(lab, "oldpine.npc.bandit")
	_check(bandit["wrong"] == 0 and bandit["eased"] == 0, "no blow at a man is eased (%s)" % bandit)
	_check(bandit["longest"] > 3, "a man as nimble is missed more than three times running (%s)" % bandit)
	await lab.close()
	BattlePace.manual_turns = paces[0]
	BattlePace.opening = paces[1]
	return {"assertions": assertions, "failures": failures}


func _check_rats() -> void:
	var rat: NpcDefinition = GameContent.catalog().npc(&"snow.npc.rat")
	_check(rat.skill_levels()[0].raw_level == 0 and rat.resource_overrides().vitality().maximum() == 40, "客栈的老鼠: no dodge of its own, 40 气 (two or so blows)")
	var village: NpcDefinition = GameContent.catalog().npc(&"village.npc.rat")
	_check(village.skill_levels()[0].raw_level == 30 and village.es2_variant() != null and village.es2_variant().skill_levels()[0].raw_level == 80, "玉螺湖村的大老鼠: dodge 30 (ES2: 80)")


## BLOWS of the player's own blows at one of `npc_id`, made as nimble (dodge 80, no weapon) and too
## tough to fall, a helper beside them: how many landed, were dodged or parried, and the longest run
## missed. `eased`: the player's blows drawn against less than the whole dodge; `others`: anyone
## else's, or a riposte, while the player had missed two or more in a row; `wrong`: blows drawn
## against another dodge than the rule gives.
func _fight(lab: BattleLabFight, npc_id: String) -> Dictionary:
	var out: Dictionary = {"hit": 0, "dodged": 0, "parried": 0, "longest": 0, "eased": 0, "others": 0, "wrong": 0}
	_check(await lab.setup({"player": {"level": 1}, "allies": [{"family": "family.fonxan", "level": 5}], "foes": [{"npc": npc_id}], "seed": 7}), "the fight is set up: %s" % lab.error)
	lab.session.configure_combat_random_source(BattleLabFight._Seeded.new(7))
	# TEST-ONLY: a foe hard to hit that neither falls nor fells the player.
	var foe: CharacterState = lab.foes[0].character_state
	foe.skills.set_raw_level(&"dodge", 80)
	foe.vitality = CharacterResourceState.new(1000000, 1000000, 1000000)
	var player: CharacterState = lab.session.player_runtime().state
	player.vitality = CharacterResourceState.new(1000000, 1000000, 1000000)
	lab.allies[0].character_state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000)
	_check(lab.start(), "the fight opens: %s" % lab.error)
	var me: StringName = lab.session.player_runtime().character_id
	var coordinator: CombatEncounterCoordinator = lab.session.combat_encounter_coordinator()
	var seen: Dictionary[int, bool] = {}
	var blows: int = 0
	var run: int = 0
	var steps: int = 0
	var rules: CombatPowerRules = GameContent.catalog().pacing().combat_rules()
	var facts: NpcAuthoredCombatFacts = lab.foes[0].definition().authored_combat_facts()
	var small: bool = facts != null and facts.small_beast
	while blows < BLOWS and steps < 2000 and coordinator.has_active_encounter():
		steps += 1
		for event: CombatSchedulerEvent in coordinator.advance_scheduler(1.0).events():
			if seen.has(event.progression_order) or event.kind != CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED or event.resolution == null:
				continue
			seen[event.progression_order] = true
			var forward: CombatSingleAttackExecutionResult = event.resolution.forward_result
			if event.resolution.chain_result != null and _struck(event.resolution.chain_result.reverse_ordinary_result):
				_note_draw(out, event.resolution.chain_result.reverse_ordinary_result, 100, false, run)
			if forward == null or not _struck(forward.ordinary_attack_result):
				continue
			var mine: bool = forward.attacker_id == me
			_note_draw(out, forward.ordinary_attack_result, rules.small_beast_defense_percent(run) if mine and small else 100, mine, run)
			if not mine:
				continue
			blows += 1
			match forward.ordinary_attack_result.base_result.outcome:
				CombatAttackResult.Outcome.HIT:
					out["hit"] += 1
					run = 0
				CombatAttackResult.Outcome.DODGE:
					out["dodged"] += 1
					run += 1
				CombatAttackResult.Outcome.PARRY:
					out["parried"] += 1
					run += 1
			out["longest"] = maxi(out["longest"], run)
	_check(blows >= BLOWS, "%s: %d blows struck" % [npc_id, blows])
	if coordinator.has_active_encounter():
		coordinator.stop_where_it_stands() # TEST-ONLY: enough blows counted
	lab.session.shared_ui().dismiss_current_panel()
	return out


func _struck(result: CombatOrdinaryAttackResult) -> bool:
	return result != null and result.has_base_result and result.base_result.calculation.random_upper_bounds().size() > 1


## The blow's second draw (after the limb's) is random(attack + dodge): the dodge left must be `percent`.
func _note_draw(out: Dictionary, result: CombatOrdinaryAttackResult, percent: int, mine: bool, run: int) -> void:
	var calculation: CombatAttackCalculation = result.base_result.calculation
	@warning_ignore("integer_division")
	var left: int = calculation.dodge_power if percent == 100 else maxi(1, calculation.dodge_power * percent / 100)
	if calculation.random_upper_bounds()[1] != calculation.attack_power + left:
		out["wrong"] += 1
	if percent != 100:
		out["eased"] += 1
	elif not mine and run >= 2:
		out["others"] += 1


func _check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)
