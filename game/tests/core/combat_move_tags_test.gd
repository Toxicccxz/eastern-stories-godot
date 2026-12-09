extends RefCounted

## 战斗决策层 1B (DECISIONS「战斗决策」): the move tags 快 / 重 / 虚 / 守 and their ring, the
## chosen move taken without a draw, the stance's and the tag's percents at combatd.c's
## percent sites (nothing changes at 0), the knobs read from the record.

## Schools nobody learns that keep to one tag on purpose: 侮天鬼's 黑焰鞭影 strikes quick only
## (成长曲线 C, DECISIONS「侮天鬼的黑焰」: a whip's 抽 is 虚, which met a fist's 快 every time).
const ONE_TAG_BY_DESIGN: Array[StringName] = [&"black-flame-lash"]

var _assertion_count: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	_test_tags_and_ring()
	_test_action_records()
	_test_chosen_move_draws_nothing()
	_test_resolver_percents()
	_test_heavy_blow()
	_test_records_and_presets()
	return {"assertions": _assertion_count, "failures": _failures.duplicate()}


func _test_tags_and_ring() -> void:
	_assert_true(CombatMoveTags.beats(CombatMoveTags.QUICK, CombatMoveTags.HEAVY) and CombatMoveTags.beats(CombatMoveTags.HEAVY, CombatMoveTags.GUARD) and CombatMoveTags.beats(CombatMoveTags.GUARD, CombatMoveTags.FEINT) and CombatMoveTags.beats(CombatMoveTags.FEINT, CombatMoveTags.QUICK), "快克重、重克守、守克虚、虚克快")
	_assert_true(not CombatMoveTags.beats(CombatMoveTags.HEAVY, CombatMoveTags.QUICK) and not CombatMoveTags.beats(CombatMoveTags.QUICK, CombatMoveTags.NONE) and not CombatMoveTags.beats(CombatMoveTags.NONE, CombatMoveTags.QUICK), "the ring goes one way; 平 beats and is beaten by nothing")
	_assert_eq([CombatMoveTags.attack_percent(CombatMoveTags.QUICK, &"", 15, 15), CombatMoveTags.attack_percent(CombatMoveTags.HEAVY, &"", 15, 15), CombatMoveTags.attack_percent(CombatMoveTags.QUICK, CombatMoveTags.HEAVY, 15, 15)], [15, -15, 30], "quick +p on the attack power, heavy −p, the counter on top")
	_assert_eq([CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, &"", 15, 15), CombatMoveTags.damage_percent(CombatMoveTags.QUICK, &"", 15, 15), CombatMoveTags.damage_percent(CombatMoveTags.FEINT, &"", 15, 15), CombatMoveTags.damage_percent(CombatMoveTags.NONE, &"", 15, 15), CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, CombatMoveTags.GUARD, 15, 15)], [15, -15, -15, 0, 30], "heavy +p on the damage, the other tags −p, 平 nothing, the counter on top")
	_assert_eq([CombatMoveTags.parry_percent(CombatMoveTags.FEINT, 15), CombatMoveTags.parry_percent(CombatMoveTags.GUARD, 15)], [-15, 0], "a feint takes p off the defender's parry")
	_assert_true(CombatMoveTags.is_valid(&"") and CombatMoveTags.is_valid(&"guard") and not CombatMoveTags.is_valid(&"wild"), "tags are the four or none")
	_assert_eq(CombatMoveTags.label(CombatMoveTags.FEINT), "虚", "the one-character label")


func _test_action_records() -> void:
	var errors: Array[String] = []
	var tagged: CombatActionDefinition = CombatActionDefinition.from_record(ContentRecordReader.new({"id": "gu-song", "action": "$N使一招「古松挂月」，对准$n的$l一拳", "damage_type": "瘀伤", "tag": "guard"}, "a", errors), "t/")
	_assert_true(errors.is_empty() and tagged.tag == CombatMoveTags.GUARD and tagged.display_name == "古松挂月", "the tag read, the name from the 「」: %s / %s" % [tagged.display_name, errors])
	var named: CombatActionDefinition = CombatActionDefinition.from_record(ContentRecordReader.new({"id": "punch", "name": "挥拳", "tag": "quick", "action": "$N挥拳攻击$n的$l", "damage_type": "瘀伤"}, "a", errors), "t/")
	_assert_true(errors.is_empty() and named.display_name == "挥拳" and named.tag == CombatMoveTags.QUICK, "a move without 「」 names itself in the data")
	var plain: CombatActionDefinition = CombatActionDefinition.from_record(ContentRecordReader.new({"id": "bite", "action": "$N咬$n的$l", "damage_type": "咬伤"}, "a", errors), "t/")
	_assert_true(errors.is_empty() and plain.tag == CombatMoveTags.NONE and plain.display_name == "", "no tag, no name: 平, unnamed")
	var bad: Array[String] = []
	CombatActionDefinition.from_record(ContentRecordReader.new({"id": "x", "action": "$N打$n", "damage_type": "瘀伤", "tag": "wild"}, "a", bad), "t/")
	_assert_eq(bad.size(), 1, "an unknown tag is refused: %s" % [bad])
	_assert_true(tagged.duplicate_snapshot().tag == CombatMoveTags.GUARD and CombatActionSet.same_action(tagged, tagged.duplicate_snapshot()) and not CombatActionSet.same_action(tagged, plain), "the tag and name survive a copy and count in same_action()")
	_assert_eq(BeastCombatActionDefinitions.bite().tag, CombatMoveTags.QUICK, "beast.c's bite is 快")
	var catalog: ContentCatalog = GameContent.catalog()
	var liuh: SkillDefinition = catalog.skill(&"liuh-ken")
	_assert_true(liuh != null and liuh.action_set().actions().size() == 4 and liuh.action_set().actions().all(func(action: CombatActionDefinition) -> bool: return action.tag != CombatMoveTags.NONE and not action.display_name.is_empty()), "柳家拳's four moves are tagged and named")
	# 战斗决策层 4: every school's moves are tagged, each school with at least three tags (but for
	# ONE_TAG_BY_DESIGN).
	var schools: int = 0
	var untagged: Array[String] = []
	var narrow: Array[String] = []
	for skill_id: StringName in catalog.skill_ids():
		var set: CombatActionSet = catalog.skill(skill_id).action_set()
		if set == null:
			continue
		schools += 1
		var kinds: Dictionary[StringName, bool] = {}
		for action: CombatActionDefinition in set.actions():
			if action.tag == CombatMoveTags.NONE:
				untagged.append(String(action.action_id))
			kinds[action.tag] = true
		if kinds.size() < 3 and not ONE_TAG_BY_DESIGN.has(skill_id):
			narrow.append(String(skill_id))
	_assert_true(schools >= 16 and untagged.is_empty(), "every move of the %d schools carries a tag: %s" % [schools, untagged])
	_assert_true(narrow.is_empty(), "each school uses at least three tags: %s" % [narrow])
	for skill_type: StringName in catalog.combat_actions().weapon_skill_types():
		for action: CombatActionDefinition in catalog.combat_actions().weapon_action_set(skill_type).actions():
			if action.tag == CombatMoveTags.NONE:
				untagged.append(String(action.action_id))
	_assert_true(untagged.is_empty() and catalog.combat_actions().race_action_set(&"human").actions().all(func(action: CombatActionDefinition) -> bool: return action.tag != CombatMoveTags.NONE), "the weapons' verbs and the five fists too")


func _test_chosen_move_draws_nothing() -> void:
	var moves := CombatActionSet.new([
		CombatActionDefinition.new(&"a", 0, 0, &"瘀伤", &"a", "$N打$n", "", &"", CombatMoveTags.QUICK, "甲"),
		CombatActionDefinition.new(&"b", 0, 0, &"瘀伤", &"b", "$N踢$n", "", &"", CombatMoveTags.HEAVY, "乙"),
	])
	var random := ScriptedCombatRandomSource.new([1, 1])
	var chosen: CombatActionSelectionResult = CombatActionSelector.select_action(CombatActionSelectionInput.new(false, null, false, null, moves, &"b"), random)
	_assert_true(chosen.succeeded and chosen.selected_action.action_id == &"b" and not chosen.random_attempted and random.call_count() == 0, "the chosen move is taken, no random(n)")
	var drawn: CombatActionSelectionResult = CombatActionSelector.select_action(CombatActionSelectionInput.new(false, null, false, null, moves), random)
	_assert_true(drawn.succeeded and drawn.random_attempted and random.call_count() == 1 and drawn.selected_action.action_id == &"b", "without a choice: random(n) as combatd.c")
	var missing: CombatActionSelectionResult = CombatActionSelector.select_action(CombatActionSelectionInput.new(false, null, false, null, moves, &"c"), random)
	_assert_true(missing.succeeded and missing.random_attempted and random.call_count() == 2, "a chosen move not in the set (the weapon changed): drawn as before")


func _input(tag: StringName, rules: CombatPowerRules, defender_tag: StringName = &"", attack_percent: int = 0, damage_percent: int = 0, dodge_percent: int = 0, parry_percent: int = 0, strength: int = 0, beat_blow: bool = false) -> CombatAttackInput:
	var attacker := CombatAttackerSnapshot.new(
		&"attacker-1", true, 0, 0, 0, &"unarmed", 10, 0, 40,
		CombatStrengthProjection.new(strength, 0, 0), false, &"", CombatHitPolicyStatus.Value.NOT_APPLICABLE,
		&"", CombatHitPolicyStatus.Value.NOT_APPLICABLE, CombatHitPolicyStatus.Value.PROVEN_NO_AUTHORED_EFFECT, null, &"force", 0,
	)
	attacker.attack_power_percent = attack_percent
	attacker.damage_percent_bonus = damage_percent
	attacker.beat_blow = beat_blow
	var defender := CombatDefenderSnapshot.new(&"defender-1", true, false, 0, 0, 0, 10, 0, 10, 0, 0, false, [&"头"])
	defender.dodge_power_percent = dodge_percent
	defender.parry_power_percent = parry_percent
	defender.move_tag = defender_tag
	return CombatAttackInput.new(attacker, defender, CombatActionDefinition.new(&"move", 0, 0, &"瘀伤", &"move", "$N打$n", "", &"", tag), null, rules)


## The bounds of one HIT: limb, dodge, parry, damage, then the kee it took.
func _resolve(input: CombatAttackInput) -> Array:
	var vitality := CharacterResourceState.new(100, 100, 100)
	# 500 passes both gates in every case here (dp, pp ≤ 400; bounds ≥ 600).
	var rng := ScriptedCombatRandomSource.new([0, 500, 500, 30, 0, 0])
	var result: CombatAttackResult = CombatAttackResolver.resolve(input, CharacterResourceState.new(100, 100, 100), vitality, CharacterResourceState.new(100, 100, 100), rng)
	return [rng.requested_bounds(), 100 - vitality.current, result]


## As _resolve, with a strength draw of 10 after the damage draw.
func _resolve_strong(input: CombatAttackInput) -> Array:
	var vitality := CharacterResourceState.new(200, 200, 200)
	var rng := ScriptedCombatRandomSource.new([0, 500, 500, 30, 10, 0, 0])
	var result: CombatAttackResult = CombatAttackResolver.resolve(input, CharacterResourceState.new(100, 100, 100), vitality, CharacterResourceState.new(100, 100, 100), rng)
	return [rng.requested_bounds(), 200 - vitality.current, result]


func _test_resolver_percents() -> void:
	# Level 10 against level 10 (unarmed): ap 333, dp 333, pp 333 under the classic curve.
	var classic: CombatPowerRules = CombatPowerRules.classic()
	var plain: Array = _resolve(_input(CombatMoveTags.NONE, classic))
	_assert_eq(plain[0], [1, 666, 666, 40], "classic, 平: combatd.c's bounds")
	_assert_eq(plain[1], 35, "(40 + 30) / 2")
	var tagged_off: Array = _resolve(_input(CombatMoveTags.QUICK, classic, CombatMoveTags.HEAVY))
	_assert_eq(tagged_off, plain.slice(0, 2) + [tagged_off[2]], "at 0 a tag is words only, counter or not")
	var rules := CombatPowerRules.new(CombatPowerRules.PowerCurve.CLASSIC, 100, 10, 1, 100, CombatPowerRules.ExperienceDefense.CLASSIC, 0, 200, 150, 20, 10)
	var quick: Array = _resolve(_input(CombatMoveTags.QUICK, rules))
	_assert_eq([quick[0], quick[1]], [[1, 732, 732, 40], 28], "快 +20 %: ap 399 (bounds 732), damage −20 %: 35 → 28")
	var countered: Array = _resolve(_input(CombatMoveTags.QUICK, rules, CombatMoveTags.HEAVY))
	_assert_eq([countered[0], countered[1]], [[1, 765, 765, 40], 32], "快 against a 重 move: +30 % on the attack power, −10 % on the damage (35 − 3)")
	var heavy: Array = _resolve(_input(CombatMoveTags.HEAVY, rules))
	_assert_eq([heavy[0], heavy[1]], [[1, 600, 600, 40], 42], "重: ap 267 (−20 %), damage +20 %")
	var feint: Array = _resolve(_input(CombatMoveTags.FEINT, rules))
	_assert_eq([feint[0], feint[1]], [[1, 666, 600, 40], 28], "虚: the parry power −20 % (bound 600), damage −20 %")
	var stance: Array = _resolve(_input(CombatMoveTags.NONE, rules, &"", 0, 20, 20, -20))
	_assert_eq([stance[0], stance[1]], [[1, 732, 600, 40], 42], "the round's percents: dodge +20 (bound 732), parry −20 (600), damage +20")
	# DECISIONS「姿态整记」: the percents weigh the whole blow, strength too — an unarmed fighter's
	# weapon share alone is all a 攻 used to raise. Strength 20 (draw 10): 35 + (20 + 10) / 2 = 50.
	var strong_plain: Array = _resolve_strong(_input(CombatMoveTags.NONE, rules, &"", 0, 0, 0, 0, 20))
	var strong_stance: Array = _resolve_strong(_input(CombatMoveTags.NONE, rules, &"", 0, 20, 0, 0, 20))
	var strong_quick: Array = _resolve_strong(_input(CombatMoveTags.QUICK, rules, &"", 0, 0, 0, 0, 20))
	_assert_eq([strong_plain[1], strong_stance[1], strong_quick[1]], [50, 60, 40], "with strength: 平 50, 攻 +20 % on the whole 60 (not 57), 快 −20 % 40 (not 43)")
	var no_rules: Array = _resolve(_input(CombatMoveTags.NONE, rules, &"", 0, 0, 0, 0))
	_assert_eq(no_rules.slice(0, 2), plain.slice(0, 2), "zero percents: untouched even with the knobs on")


## 战斗拍数 E (DECISIONS「战斗拍数 E · 重招」): heavy_blow_percent puts a 重's weight on its whole
## blow, in the place of its lean on the weapon's share; no draw more, the other tags untouched.
func _test_heavy_blow() -> void:
	var rules := CombatPowerRules.new(CombatPowerRules.PowerCurve.CLASSIC, 100, 10, 1, 100, CombatPowerRules.ExperienceDefense.CLASSIC, 0, 200, 150, 20, 10).with_heavy_blow(150)
	_assert_true(rules.is_valid() and not rules.is_classic() and rules.duplicate_snapshot().heavy_blow_percent == 150 and not CombatPowerRules.classic().with_heavy_blow(150).is_classic(), "the knob is valid, copied and not ES2's")
	_assert_eq(CombatMoveTags.damage_percent(CombatMoveTags.HEAVY, CombatMoveTags.GUARD, 15, 15, true), 15, "on the whole blow a 重 keeps only the counter at the weapon's share")
	var heavy: Array = _resolve(_input(CombatMoveTags.HEAVY, rules, &"", 0, 0, 0, 0, 0, true))
	_assert_eq([heavy[0], heavy[1]], [[1, 600, 600, 40], 87], "重: the same bounds (no draw more), 35 + 150 % = 87 (not 42 + 150 %)")
	var riposte: Array = _resolve(_input(CombatMoveTags.HEAVY, rules))
	_assert_eq(riposte[1], 42, "a 重 that is not the beat's own blow (a riposte, a special's): the old lean, +20 %")
	var quick: Array = _resolve(_input(CombatMoveTags.QUICK, rules, &"", 0, 0, 0, 0, 0, true))
	_assert_eq([quick[0], quick[1]], [[1, 732, 732, 40], 28], "快 untouched: 28 — a 重 lands about three times a 快 here")
	var strong: CombatAttackInput = _input(CombatMoveTags.HEAVY, rules, &"", 0, 0, 0, 0, 20, true)
	var vitality := CharacterResourceState.new(200, 200, 200)
	var rng := ScriptedCombatRandomSource.new([0, 500, 500, 30, 10, 0, 0])
	CombatAttackResolver.resolve(strong, CharacterResourceState.new(100, 100, 100), vitality, CharacterResourceState.new(100, 100, 100), rng)
	var weak: CombatAttackInput = _input(CombatMoveTags.QUICK, rules, &"", 0, 0, 0, 0, 20, true)
	var weak_vitality := CharacterResourceState.new(200, 200, 200)
	CombatAttackResolver.resolve(weak, CharacterResourceState.new(100, 100, 100), weak_vitality, CharacterResourceState.new(100, 100, 100), ScriptedCombatRandomSource.new([0, 500, 500, 30, 10, 0, 0]))
	_assert_eq([200 - vitality.current, 200 - weak_vitality.current], [125, 40], "the strength's share is weighed too (快 −20 %% on the whole 50, DECISIONS「姿态整记」): 重 %d against 快 %d" % [200 - vitality.current, 200 - weak_vitality.current])


func _test_records_and_presets() -> void:
	var errors: Array[String] = []
	var bare: PacingDefinition = PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000}, "p", errors))
	var bare_rules: CombatDecisionRules = bare.decision_rules()
	_assert_true(errors.is_empty() and not bare_rules.player_turns and not bare_rules.npc_telegraph and not bare_rules.has_stances() and bare_rules.perform_cooldown_rounds == 0 and bare.combat_rules().action_tag_bonus_percent == 0, "a record without the knobs: ES2's auto-fight")
	var read: PacingDefinition = PacingDefinition.from_record(ContentRecordReader.new({
		"combat_round_ms": 1000, "player_turns": true, "npc_telegraph": true, "stance_percent": 20, "stance_enforce_percent": 50,
		"perform_cooldown_rounds": 2, "action_tag_bonus_percent": 15, "tag_counter_percent": 15, "heavy_blow_percent": 150,
		"stagger_beats": 1, "exposed_percent": 30,
		"guard_stance": {"damage_percent": -10, "parry_percent": 20, "enforce_percent": 25, "taken_percent": 10},
		"evade_stance": {"attack_percent": 0, "dodge_percent": 20, "enforce_percent": 25},
	}, "p", errors))
	_assert_true(read.combat_rules().heavy_blow_percent == 150 and read.beat_rules().stagger_beats == 1 and read.beat_rules().exposed_percent == 30 and read.copy().beat_rules().exposed_percent == 30, "战斗拍数 E's three knobs are read and copied")
	_assert_true(bare.combat_rules().heavy_blow_percent == 0 and bare.beat_rules().stagger_beats == 0 and bare.beat_rules().exposed_percent == 0, "left out: ES2's (none)")
	var rules: CombatDecisionRules = read.decision_rules()
	_assert_true(errors.is_empty() and rules.player_turns and rules.npc_telegraph and rules.stance_percent == 20 and rules.stance_enforce_percent == 50 and rules.perform_cooldown_rounds == 2 and read.combat_rules().action_tag_bonus_percent == 15 and read.combat_rules().tag_counter_percent == 15, "the knobs are read: %s" % [errors])
	_assert_true(read.copy().decision_rules().player_turns and read.copy().combat_rules().tag_counter_percent == 15, "copy() keeps them")
	var guard_read: CombatDecisionRules = read.copy().decision_rules()
	_assert_eq([guard_read.guard_damage_percent, guard_read.guard_parry_percent, guard_read.guard_enforce_percent, guard_read.guard_taken_percent], [-10, 20, 25, 10], "守's own knobs are read and copied (DECISIONS「守改折中」)")
	_assert_eq([guard_read.enforce_percent_of(CombatStance.Value.ATTACK), guard_read.enforce_percent_of(CombatStance.Value.GUARD), guard_read.enforce_percent_of(CombatStance.Value.EVADE)], [50, 25, 25], "加力 by stance: 攻 half, 守 and 游走 a quarter")
	_assert_eq([guard_read.evade_attack_percent, guard_read.evade_dodge_percent, guard_read.evade_enforce_percent], [0, 20, 25], "游走's own knobs are read and copied (DECISIONS「游走改命中不减」)")
	var even := CombatDecisionRules.new(true, true, 20, 50)
	_assert_eq([even.guard_damage_percent, even.guard_parry_percent, even.guard_enforce_percent, even.guard_taken_percent], [-20, 20, 0, 0], "guard_stance left out: the even trade (damage −p, parry +p, no 加力, nothing off)")
	_assert_eq([even.evade_attack_percent, even.evade_dodge_percent, even.evade_enforce_percent], [-10, 20, 0], "evade_stance left out: dodge +p, attack −p/2, no 加力 (「姿态整记」)")
	errors.clear()
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "stance_percent": 20, "guard_stance": {"taken_percent": 120}}, "p", errors))
	_assert_true(not errors.is_empty(), "a guard taken_percent over 100 is refused")
	errors.clear()
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "stance_percent": 20, "evade_stance": {"enforce_percent": 120}}, "p", errors))
	_assert_true(not errors.is_empty(), "an evade enforce_percent over 100 is refused")
	var guard_production: CombatDecisionRules = GameContent.catalog().pacing().decision_rules()
	_assert_eq([guard_production.guard_damage_percent, guard_production.guard_parry_percent, guard_production.guard_enforce_percent, guard_production.guard_taken_percent], [-10, 20, 25, 10], "pacing.json: 守 is F 折中 (damage −10, parry +20, 加力 a quarter, blows taken −10)")
	_assert_eq([guard_production.evade_attack_percent, guard_production.evade_dodge_percent, guard_production.evade_enforce_percent], [0, 20, 25], "pacing.json: 游走 is dodge +20, attack kept, 加力 a quarter")
	var production: PacingDefinition = GameContent.catalog().pacing()
	_assert_true(production.decision_rules().player_turns and production.decision_rules().npc_telegraph and production.decision_rules().stance_percent == 20 and production.decision_rules().perform_cooldown_rounds == 2 and production.combat_rules().action_tag_bonus_percent == 15, "pacing.json: the decision layer is the default")
	_assert_true(production.combat_rules().heavy_blow_percent == 150 and production.beat_rules().stagger_beats == 1 and production.beat_rules().exposed_percent == 30, "pacing.json: 重 ×2.5, 失衡 1, 露空 30")
	var side := CombatRoundModifiers.new()
	var stances: CombatDecisionRules = guard_read
	CombatStance.apply(side.side(&"p"), CombatStance.Value.ATTACK, stances)
	_assert_eq([side.read(&"p").damage_percent, side.read(&"p").dodge_percent, side.read(&"p").parry_percent, side.read(&"p").attack_percent], [20, -20, -20, 0], "攻: damage +p, dodge and parry −p")
	CombatStance.apply(side.side(&"g"), CombatStance.Value.GUARD, stances)
	CombatStance.apply(side.side(&"e"), CombatStance.Value.EVADE, stances)
	_assert_true(side.read(&"g").parry_percent == 20 and side.read(&"g").damage_percent == -10 and side.read(&"g").dodge_percent == 0 and side.read(&"g").taken_percent == 10 and side.read(&"e").dodge_percent == 20 and side.read(&"e").attack_percent == 0 and side.read(&"e").damage_percent == 0 and side.read(&"e").taken_percent == 0 and side.read(&"p").taken_percent == 0 and side.read(&"nobody").dodge_percent == 0, "守: guard_stance's parry, damage and blows taken; 游走: evade_stance's dodge, attack kept; others nothing")
	CombatStance.apply(side.side(&"old"), CombatStance.Value.GUARD, even)
	CombatStance.apply(side.side(&"old_e"), CombatStance.Value.EVADE, even)
	_assert_true(side.read(&"old_e").dodge_percent == 20 and side.read(&"old_e").attack_percent == -10, "游走 without evade_stance: dodge +p, attack −p/2")
	_assert_true(side.read(&"old").parry_percent == 20 and side.read(&"old").damage_percent == -20 and side.read(&"old").taken_percent == 0, "守 without guard_stance: parry +p, damage −p")


func _assert_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	_assertion_count += 1
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, expected, actual])
