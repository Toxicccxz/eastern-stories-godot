extends RefCounted

## 小野兽 (DECISIONS「小野兽」): a rat, a dog, a bird (`small_beast` in its record) has no art to parry
## with, and the player's blows at one do not miss on and on: after two in a row its dodge is halved,
## after three the next lands. The knobs are pacing.json's `small_beast` (left out: ES2's), the
## resolver and the 战前预判 read the same ones, and nobody else's fight changes.

const SMALL: Array[StringName] = [
	&"chuenyu.npc.bee", &"chuenyu.npc.highrat", &"chuenyu.npc.pigeon", &"cloud.npc.fly", &"green.npc.spider",
	&"latemoon.npc.butterfly", &"latemoon.npc.park.bird", &"latemoon.npc.park.dodo1", &"latemoon.npc.park.rabbit",
	&"latemoon.npc.upstar.bird", &"oldpine.npc.butterfly", &"oldpine.npc.wolf_dog", &"snow.npc.crazy_dog",
	&"snow.npc.dog", &"snow.npc.rat", &"village.npc.rat",
]

var _assertion_count: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	_test_knobs()
	_test_no_parry()
	_test_misses_in_a_row()
	_test_nobody_else()
	_test_forecast()
	_test_who_is_one()
	_test_record()
	return {"assertions": _assertion_count, "failures": _failures.duplicate()}


func _rules() -> CombatPowerRules:
	return CombatPowerRules.new(CombatPowerRules.PowerCurve.MODERN, 100, 10, 4, 50).with_small_beast(0, 2, 50, 3)


## The player's bare hands at level 0 (power 100) on a foe that dodges at level 10 (200 × 50 % = 100)
## and has no unarmed skill (parry 100 × 50 % = 50), `misses` blows missed in a row before this one.
func _input(rules: CombatPowerRules, small: bool, misses: int = 0, player: bool = true, tag: StringName = CombatMoveTags.NONE) -> CombatAttackInput:
	var attacker := CombatAttackerSnapshot.new(
			&"attacker-1", true, 0, 0, 0, &"unarmed", 0, 0, 20, CombatStrengthProjection.new(0, 0, 0), false, &"",
			CombatHitPolicyStatus.Value.NOT_APPLICABLE, &"", CombatHitPolicyStatus.Value.NOT_APPLICABLE,
			CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT, null, &"force", 0,
	)
	attacker.player = player
	attacker.misses_in_row = misses
	var defender := CombatDefenderSnapshot.new(&"defender-1", true, false, 0, 0, 0, 10, 0, 0, 0, 0, false, [&"头"])
	defender.small_beast = small
	var action := CombatActionDefinition.new(&"ordinary-action", 0, 0, &"伤害", &"", "", "", &"", tag)
	return CombatAttackInput.new(attacker, defender, action, null, rules)


## The blow with `dodge` and `parry` drawn at the two gates: [outcome, the bounds of the two draws].
func _blow(input: CombatAttackInput, dodge: int, parry: int) -> Array:
	var rng := ScriptedCombatRandomSource.new([0, dodge, parry, 0, 0, 0, 0, 0, 0, 0])
	var result: CombatAttackResult = CombatAttackResolver.resolve(input, CharacterResourceState.new(100, 100, 100), CharacterResourceState.new(100, 100, 100), CharacterResourceState.new(100, 100, 100), rng)
	return [result.outcome, rng.requested_bounds().slice(1, 3)]


func _test_knobs() -> void:
	var es2: CombatPowerRules = CombatPowerRules.classic()
	_assert_eq(_knobs(es2), [100, 0, 100, 0], "ES2: it parries as combatd.c has it, no run of misses counts")
	_assert_true(es2.is_classic() and not CombatPowerRules.classic().with_small_beast(0, 0, 100, 0).is_classic() and not CombatPowerRules.classic().with_small_beast(100, 2, 50, 0).is_classic() and not CombatPowerRules.classic().with_small_beast(100, 0, 100, 3).is_classic(), "any of them off ES2's is not classic")
	_assert_eq(_knobs(_rules().duplicate_snapshot()), [0, 2, 50, 3], "copied with the record")
	_assert_true(_rules().is_valid() and not CombatPowerRules.classic().with_small_beast(-1, 2, 50, 3).is_valid() and not CombatPowerRules.classic().with_small_beast(0, -1, 50, 3).is_valid() and not CombatPowerRules.classic().with_small_beast(0, 2, 101, 3).is_valid() and not CombatPowerRules.classic().with_small_beast(0, 2, 50, -1).is_valid(), "negative ones, or a miss that would raise its dodge, are not valid")
	_assert_eq(range(5).map(func(misses: int) -> int: return _rules().small_beast_defense_percent(misses)), [100, 100, 50, 0, 0], "two misses in a row halve its defense, three take it away")
	_assert_eq(range(5).map(func(misses: int) -> int: return es2.small_beast_defense_percent(misses)), [100, 100, 100, 100, 100], "ES2: never")
	var errors: Array[String] = []
	var bare: PacingDefinition = PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000}, "p", errors))
	var read: PacingDefinition = PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "small_beast": {"parry_percent": 10, "ease_after": 1, "ease_percent": 60, "sure_after": 4}}, "p", errors))
	_assert_true(errors.is_empty(), "the block reads clean: %s" % [errors])
	_assert_eq([_knobs(bare.combat_rules()), _knobs(read.combat_rules()), _knobs(read.copy().combat_rules())], [[100, 0, 100, 0], [10, 1, 60, 4], [10, 1, 60, 4]], "left out of pacing.json: ES2's; there: read and copied")
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "small_beast": {"parry": 0}}, "p", errors))
	_assert_true(errors.size() == 1, "a key nothing reads is reported: %s" % [errors])
	_assert_eq(_knobs(GameContent.catalog().pacing().combat_rules()), [0, 2, 50, 3], "pacing.json: the game's")
	var previous: PacingDefinition = Es2Pacing.use_combat()
	var classic: CombatPowerRules = GameContent.catalog().pacing().combat_rules()
	Es2Pacing.restore(previous)
	_assert_eq(_knobs(classic), [100, 0, 100, 0], "Es2Pacing.use_combat(): ES2's")


func _test_no_parry() -> void:
	var hit := CombatAttackResult.Outcome.HIT
	_assert_eq(_blow(_input(_rules(), false), 100, 0), [CombatAttackResult.Outcome.PARRY, [200, 150]], "anyone else's bare hands: parried on a low draw (50 of 150)")
	_assert_eq(_blow(_input(_rules(), true), 100, 0), [hit, [200, 101]], "a small beast: past the dodge the blow lands, whatever the parry draws")
	_assert_eq(_blow(_input(_rules(), true, 0, false), 100, 0)[0], hit, "nor does it parry another NPC")
	_assert_eq(_blow(_input(CombatPowerRules.new(CombatPowerRules.PowerCurve.MODERN, 100, 10, 4, 50), true), 100, 0), [CombatAttackResult.Outcome.PARRY, [200, 150]], "with ES2's knobs it parries as before")


func _test_misses_in_a_row() -> void:
	var dodged := CombatAttackResult.Outcome.DODGE
	var hit := CombatAttackResult.Outcome.HIT
	for misses: int in 2:
		_assert_eq(_blow(_input(_rules(), true, misses), 99, 0), [dodged, [200]], "%d missed: its whole dodge (100 of 200)" % misses)
	_assert_eq(_blow(_input(_rules(), true, 2), 49, 0), [dodged, [150]], "two missed in a row: half its dodge (50 of 150)")
	_assert_eq(_blow(_input(_rules(), true, 2), 50, 0)[0], hit, "and a blow that would have missed lands")
	for misses: int in [3, 4, 9]:
		_assert_eq(_blow(_input(_rules(), true, misses), 0, 0)[0], hit, "%d missed in a row: the next lands on any draw" % misses)
	# The player learns from a blow by the beast's own dodge (CombatProgressionService), eased or not.
	for misses: int in [0, 2, 3]:
		var rng := ScriptedCombatRandomSource.new([0, 100, 0, 0, 0, 0, 0, 0, 0, 0])
		var landed: CombatAttackResult = CombatAttackResolver.resolve(_input(_rules(), true, misses), CharacterResourceState.new(100, 100, 100), CharacterResourceState.new(100, 100, 100), CharacterResourceState.new(100, 100, 100), rng)
		_assert_eq([landed.outcome, landed.calculation.dodge_power], [hit, 100], "%d missed, then landed: the blow is recorded against its whole dodge" % misses)
	# An image (留形) still spoils the first paid 重: it is what the 重 strikes, not the beast's dodge.
	var image: CombatAttackInput = _input(_rules(), true, 3, true, CombatMoveTags.HEAVY)
	var attacker: CombatAttackerSnapshot = image.attacker
	attacker.facing_image = true
	attacker.beat_blow = true
	_assert_eq(_blow(CombatAttackInput.new(attacker, image.defender, image.selected_action, null, _rules()), 100, 0)[0], dodged, "an image spoils the 重 all the same")


func _test_nobody_else() -> void:
	for misses: int in [0, 2, 3, 9]:
		_assert_eq(_blow(_input(_rules(), false, misses), 99, 0), [CombatAttackResult.Outcome.DODGE, [200]], "not a small beast, %d missed: its whole dodge" % misses)
		_assert_eq(_blow(_input(_rules(), false, misses), 100, 49), [CombatAttackResult.Outcome.PARRY, [200, 150]], "and its whole parry")


func _test_forecast() -> void:
	var others: float = 0.5 * 100.0 / 150.0
	_assert_near(CombatForecast.land_chance_of(_input(_rules(), false)), others, "anyone else: the two gates")
	# 1/2, 1/2, 100/150, then sure: 1 + 1/2 + 1/4 + 1/4 × 1/3 blows for one that lands.
	var eased: float = 1.0 / (1.0 + 0.5 + 0.25 + 0.25 / 3.0)
	_assert_near(CombatForecast.land_chance_of(_input(_rules(), true)), eased, "a small beast: the dodge alone, worn down by misses in a row")
	_assert_near(CombatForecast.land_chance_of(_input(_rules(), true, 0, false)), 0.5, "another NPC at it: the dodge alone")
	_assert_near(CombatForecast.parry_gate(_input(_rules(), true)), 1.0, "it never parries")
	_assert_near(CombatForecast.land_chance_of(_input(CombatPowerRules.new(CombatPowerRules.PowerCurve.MODERN, 100, 10, 4, 50), true)), others, "with ES2's knobs: as anyone")
	_assert_near(CombatForecast.read_moves(_input(_rules(), true), CombatForecastFighter.plain()).land, eased, "the read of a round's moves has the same chance")
	# The same share as the resolver's own blows, one after the other.
	var rng := BattleLabFight._Seeded.new(5)
	var landed: int = 0
	var misses: int = 0
	var longest: int = 0
	const BLOWS: int = 6000
	for blow: int in BLOWS:
		var result: CombatAttackResult = CombatAttackResolver.resolve(_input(_rules(), true, misses), CharacterResourceState.new(100, 100, 100), CharacterResourceState.new(100, 100, 100), CharacterResourceState.new(100, 100, 100), rng)
		misses = 0 if result.outcome == CombatAttackResult.Outcome.HIT else misses + 1
		landed += 1 if misses == 0 else 0
		longest = maxi(longest, misses)
	_assert_true(absf(float(landed) / BLOWS - eased) < 0.02 and longest == 3, "%d blows of the resolver's: %.3f land (the forecast %.3f), never more than three missed in a row (%d)" % [BLOWS, float(landed) / BLOWS, eased, longest])


func _test_who_is_one() -> void:
	var found: Array[StringName] = []
	for npc: NpcDefinition in GameContent.catalog().npcs():
		var facts: NpcAuthoredCombatFacts = npc.authored_combat_facts()
		if facts == null or not facts.small_beast:
			continue
		found.append(npc.definition_id)
		_assert_true(npc.race_id == &"beast" and not npc.skill_levels().any(func(skill: NpcSkillLevelDefinition) -> bool: return skill.skill_id in [&"parry", &"unarmed"]), "%s is a beast with no parry and no unarmed" % npc.definition_id)
		_assert_true(CombatSliceContentProfile.new().for_npc_definition(npc).small_beast, "%s goes into a fight as one" % npc.definition_id)
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	_assert_eq(found, SMALL, "the rats, the dogs, the birds and the insects; the serpents, the tiger, the leeches and the 观想 beasts are not")


func _test_record() -> void:
	for small: bool in [true, false]:
		var errors: Array[String] = []
		var record: Dictionary = {"id": "t.x", "legacy_source": "t/x.c", "name": "某", "aliases": ["x"], "race": "beast" if small else "human", "age": 1, "long": "某。\n", "small_beast": true}
		var npc: NpcDefinition = NpcContentRecords.npc_from_record(ContentRecordReader.new(record, "npc", errors))
		if small:
			_assert_true(errors.is_empty() and npc.authored_combat_facts() != null and npc.authored_combat_facts().small_beast, "a beast's record reads it: %s" % [errors])
		else:
			_assert_true(errors.size() == 1 and errors[0].contains("small_beast"), "a human's is refused: %s" % [errors])


func _knobs(rules: CombatPowerRules) -> Array:
	return [rules.small_beast_parry_percent, rules.small_beast_ease_after, rules.small_beast_ease_percent, rules.small_beast_sure_after]


func _assert_near(value: float, expected: float, message: String) -> void:
	_assert_true(absf(value - expected) < 0.0001, "%s: %f, expected %f" % [message, value, expected])


func _assert_eq(value: Variant, expected: Variant, message: String) -> void:
	_assert_true(value == expected, "%s: %s, expected %s" % [message, value, expected])


func _assert_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value:
		_failures.append(message)
