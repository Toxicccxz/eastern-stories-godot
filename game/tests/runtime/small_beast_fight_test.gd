extends RefCounted

## 小野兽 (DECISIONS「小野兽」) in a real fight: the scheduler counts the player's own blows missed in a
## row, so a rat hard to hit is never missed more than three times running and never parries, while a
## man as hard to hit is still missed as the dice fall. The game's own numbers for the two rats.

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
	_check(rat["parried"] == 0 and rat["dodged"] > 0 and rat["hit"] > 0, "the rat dodges and never parries (%s)" % rat)
	var bandit: Dictionary = await _fight(lab, "oldpine.npc.bandit")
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
## tough to fall: how many landed, were dodged or parried, and the longest run missed.
func _fight(lab: BattleLabFight, npc_id: String) -> Dictionary:
	var out: Dictionary = {"hit": 0, "dodged": 0, "parried": 0, "longest": 0}
	_check(await lab.setup({"player": {"level": 1}, "foes": [{"npc": npc_id}], "seed": 7}), "the fight is set up: %s" % lab.error)
	lab.session.configure_combat_random_source(BattleLabFight._Seeded.new(7))
	# TEST-ONLY: a foe hard to hit that neither falls nor fells the player.
	var foe: CharacterState = lab.foes[0].character_state
	foe.skills.set_raw_level(&"dodge", 80)
	foe.vitality = CharacterResourceState.new(1000000, 1000000, 1000000)
	var player: CharacterState = lab.session.player_runtime().state
	player.vitality = CharacterResourceState.new(1000000, 1000000, 1000000)
	_check(lab.start(), "the fight opens: %s" % lab.error)
	var me: StringName = lab.session.player_runtime().character_id
	var coordinator: CombatEncounterCoordinator = lab.session.combat_encounter_coordinator()
	var seen: Dictionary[int, bool] = {}
	var blows: int = 0
	var run: int = 0
	var steps: int = 0
	while blows < BLOWS and steps < 2000 and coordinator.has_active_encounter():
		steps += 1
		for event: CombatSchedulerEvent in coordinator.advance_scheduler(1.0).events():
			if seen.has(event.progression_order) or event.kind != CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED or event.resolution == null:
				continue
			seen[event.progression_order] = true
			var forward: CombatSingleAttackExecutionResult = event.resolution.forward_result
			if forward == null or forward.attacker_id != me or forward.ordinary_attack_result == null or not forward.ordinary_attack_result.has_base_result:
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


func _check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)
