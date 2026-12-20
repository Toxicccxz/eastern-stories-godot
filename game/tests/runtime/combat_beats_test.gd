extends RefCounted

## 战斗拍数 A (DECISIONS「战斗拍数」) on the scheduler: the knobs and their 经典 values; a round
## as a string of beats in exchange order; what a beat costs; a beat won by a school's
## skeleton, once a round; busy confiscating beats across rounds; an NPC's own beats (1vN);
## the settled first beat of an NPC's plan never changing; the schools' lines (封山, 柳家拳 and
## its lock, 春风快意刀's 连, 油流麻香手's 讨, 铁盾剑法's 挡, 鬼笠刀法's 蓄); and the one-beat round staying ES2's.

const Fixtures := preload("res://tests/runtime/combat_encounter_scheduler_test.gd")
const Probe := preload("res://tests/support/cxr5_probe_policy.gd")
const PLAYER: StringName = Fixtures.ACTOR_ID
const ENEMY: StringName = Fixtures.TARGET_ID
const THIRD: StringName = Fixtures.THIRD_ID
const ID: StringName = Fixtures.ENCOUNTER_ID
const FONXAN: StringName = &"fonxansword"
const LIUH: StringName = &"liuh-ken"
const SPRING: StringName = &"spring-blade"
const SPRING_HEAVY: StringName = &"es2:daemon/skill/spring-blade/chun-feng-fu-ren-zui"
const SPRING_QUICK: StringName = &"es2:daemon/skill/spring-blade/yuan-shan-ban-ren-chi"
const SPRING_QUICK_TOO: StringName = &"es2:daemon/skill/spring-blade/liu-ye-sui-ren-xiao"
const SPRING_FEINT: StringName = &"es2:daemon/skill/spring-blade/fei-hua-zhu-ren-xiang"
const HEAVY_FIST: StringName = &"es2:daemon/skill/liuh-ken/huang-shan-hu-yin"
const QUICK_FIST: StringName = &"es2:daemon/skill/liuh-ken/ao-xue-dong-mei"
const FEINT_FIST: StringName = &"es2:daemon/skill/liuh-ken/gu-ya-ting-tao"
const GUARD_FIST: StringName = &"es2:daemon/skill/liuh-ken/gu-song-gua-yue"
const QUICK_SWORD: StringName = &"es2:daemon/skill/fonxansword/feng-hui-lu-zhuan"
const COUNTER: StringName = &"perform/counterattack"
const SPICY: StringName = &"spicyclaw"
const SPICY_FOLLOW: StringName = &"es2:daemon/skill/spicyclaw/sui-gun-shang-shen"
const SPICY_ASH: StringName = &"es2:daemon/skill/spicyclaw/cuo-hui-shou"
const SPICY_THIEF: StringName = &"es2:daemon/skill/spicyclaw/liang-shang-jun-zi"
const SHIELD: StringName = &"shield-sword"
const GHOST: StringName = &"ghost-hat-sword"

var _assertions: int = 0
var _failures: Array[String] = []
var _npc_beats: Dictionary[StringName, int] = {}


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	var manual_before: bool = BattlePace.manual_turns
	var stance_before: int = BattlePace.stance
	_test_rules()
	_test_one_beat_is_es2()
	_test_exchange_order()
	_test_beat_costs()
	_test_busy_in_beats()
	_test_own_beats()
	_test_opening_earns_once()
	_test_fonxan_line()
	_test_liuh_line_and_lock()
	_test_spring_chain()
	_test_spicy_tao()
	_test_shield_dang()
	_test_ghost_hat_xu()
	_test_settled_beat_holds()
	_test_point_one_resolve_one()
	_test_yield()
	_test_orders_cost_beats()
	_test_special_busy_in_cost()
	_test_npc_special_costs()
	_test_heavy_stagger()
	_test_heavy_exposed()
	_test_afterimage()
	_test_combo_note()
	_test_one_read()
	BattlePace.manual_turns = manual_before
	BattlePace.stance = stance_before
	return {"assertions": _assertions, "failures": _failures.duplicate()}


static func _rules() -> CombatDecisionRules:
	return CombatDecisionRules.new(true, true, 20, 50, 2, 3, 2)


## The gates' draws (bounds of 100 and more: attack against dodge, against parry) at their top,
## the rest (the limb, the damage, the courage) at 0: the blows land, and lightly.
class TopRandom:
	extends ScriptedCombatRandomSource

	func next_below(exclusive_upper_bound: int) -> int:
		return exclusive_upper_bound - 1 if exclusive_upper_bound >= 100 else 0


## Every draw 1 (0 under a bound of 2): a gate's roll stands just above a power of 1.
class OneRandom:
	extends ScriptedCombatRandomSource

	func next_below(exclusive_upper_bound: int) -> int:
		return mini(1, exclusive_upper_bound - 1)


static func _modern(interleaved: bool = true, cap: int = 1, busy_in_beats: bool = true) -> CombatBeatRules:
	var costs: Dictionary[StringName, int] = {
		CombatMoveTags.QUICK: 1, CombatMoveTags.HEAVY: 2, CombatMoveTags.FEINT: 1, CombatMoveTags.GUARD: 1, CombatBeatRules.COST_PLAIN: 1,
		COUNTER: 2, &"perform/fakefault": 1, &"perform/swordjab": 2, &"perform/qa": 2, &"perform/busyqa": 2,
	}
	return CombatBeatRules.new(2, costs, cap, busy_in_beats, interleaved)


func _fixture(beats: CombatBeatRules, third: bool = false, draws: Array[int] = []) -> Fixtures.SchedulerFixture:
	var f: Fixtures.SchedulerFixture = Fixtures.new()._fixture(third)
	var registry := CombatTacticalActionRegistry.new()
	registry.register_policy(Probe.new(&"perform.qa", CombatTacticalRequest.TargetRule.CURRENT_HOSTILE))
	# 战斗拍数 C: a perform that leaves the player busy 3 (TEST-ONLY), costing 2.
	registry.register_policy(Probe.new(&"perform.busyqa", CombatTacticalRequest.TargetRule.CURRENT_HOSTILE, CombatTacticalRequest.Category.MARTIAL_SPECIAL, true, false, 3))
	f.scheduler.configure_decisions(_rules())
	f.scheduler.configure_player_tactics(PLAYER, registry)
	f.scheduler.configure_styles(func(_id: StringName) -> CombatStyle: return null)
	_npc_beats = {}
	f.scheduler.configure_beats(beats, func(id: StringName) -> int: return _npc_beats.get(id, 1))
	Probe.prepare(f.bindings[0].state)
	f.encounter.set_current_target(PLAYER, ENEMY)
	var padded: Array[int] = draws.duplicate()
	for _n: int in 600:
		padded.append(0)
	f.random = ScriptedCombatRandomSource.new(padded)
	BattlePace.manual_turns = true
	BattlePace.stance = CombatStance.Value.ATTACK
	return f


func _advance(f: Fixtures.SchedulerFixture, seconds: float = 1.0) -> CombatSchedulerAdvanceResult:
	return f.scheduler.advance(seconds, true, ID, f.bindings, f.random, f.effects)


## A whole round from the player's order: 战斗拍数 B stops the round on the player's next
## beat; here the rest is filled in as 自动 does (the kernel's draw, 包 A's rule), and the
## two advances' events come back as one.
func _round(f: Fixtures.SchedulerFixture, seconds: float = 1.0) -> CombatSchedulerAdvanceResult:
	var first: CombatSchedulerAdvanceResult = _advance(f, seconds)
	if first.outcome != CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER or not f.scheduler.round_running():
		return first
	BattlePace.manual_turns = false
	var rest: CombatSchedulerAdvanceResult = _advance(f, 0.0)
	BattlePace.manual_turns = true
	return CombatSchedulerAdvanceResult.new(CombatSchedulerAdvanceResult.Outcome.ADVANCED, first.cycles_processed, first.events() + rest.events())


## The actors of a round's ordinary beats, in order.
func _beat_actors(result: CombatSchedulerAdvanceResult) -> Array[StringName]:
	var actors: Array[StringName] = []
	for event: CombatSchedulerEvent in result.events():
		if event.kind == CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED:
			actors.append(event.actor_id)
	return actors


func _ordinary_of(result: CombatSchedulerAdvanceResult, actor_id: StringName) -> Array[CombatSchedulerEvent]:
	var events: Array[CombatSchedulerEvent] = []
	for event: CombatSchedulerEvent in result.events():
		if event.kind == CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED and event.actor_id == actor_id:
			events.append(event)
	return events


func _notes(result: CombatSchedulerAdvanceResult, text: String) -> int:
	var count: int = 0
	for event: CombatSchedulerEvent in result.events():
		if event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null:
			for line: VisionLine in event.chat.lines():
				if line.template.contains(text):
					count += 1
	return count


## The first move of the player's set with `tag`.
func _move_with(f: Fixtures.SchedulerFixture, tag: StringName) -> CombatActionDefinition:
	for move: CombatActionDefinition in f.scheduler.player_moves(f.bindings):
		if move.tag == tag:
			return move
	return null


## `binding` fights with `skill_id` (封山剑法 through its sword, 柳家拳 and 油流麻香手 bare-handed).
static func _learn(binding: CombatSliceCharacterBinding, skill_id: StringName, level: int = 40) -> void:
	binding.state.skills.set_raw_level(skill_id, level)
	if skill_id == LIUH or skill_id == SPICY:
		var primary: EquippedWeaponRef = binding.state.equipment.primary_weapon()
		if primary != null:
			binding.state.equipment.unwield(primary.instance_id)
		binding.state.skills.map_skill(&"unarmed", skill_id)
	else:
		# The fixture's fighters hold swords: 春风快意刀 rides the sword's use here (TEST-ONLY;
		# the skeleton is the mapped skill's, whatever the weapon).
		binding.state.skills.map_skill(&"sword", skill_id)
		binding.state.skills.map_skill(&"parry", skill_id)


func _test_rules() -> void:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	_check(rules.round_beats == 2 and rules.earned_beat_cap == 1 and rules.busy_in_beats and rules.interleaved, "pacing.json: two beats a round, one may be won, busy in beats, exchange order")
	_check(rules.cost_of_tag(CombatMoveTags.HEAVY) == 2 and rules.cost_of_tag(CombatMoveTags.QUICK) == 1 and rules.cost_of_tag(&"") == 1 and rules.cost_of_action(COUNTER) == 2 and rules.cost_of_action(&"perform/fakefault") == 1 and rules.cost_of_action(&"perform/swordjab") == 2 and rules.cost_of_action(CombatBeatRules.COST_STANCE) == 1 and rules.cost_of_action(&"perform/unknown") == 1, "the costs: 重 2, the rest 1; 封 2, 缺 1, 逐 2; a key left out costs 1")
	var classic: CombatBeatRules = CombatBeatRules.classic()
	_check(classic.is_classic() and classic.round_beats == 1 and classic.earned_beat_cap == 0 and not classic.busy_in_beats and not classic.interleaved and classic.cost_of_tag(CombatMoveTags.HEAVY) == 1, "the knobs left out: ES2's one beat")
	_check(CombatBeatRules.classic().is_classic() and not rules.is_classic() and not CombatBeatRules.new(1, {}, 0, false, true).is_classic(), "is_classic(): the record without the knobs; not with any of them set")
	_check(CombatBeatRules.perform_of(COUNTER) == &"counterattack" and CombatBeatRules.perform_of(QUICK_SWORD).is_empty() and CombatBeatRules.perform_key(&"swordjab") == &"perform/swordjab", "perform/<id> keys")
	var errors: Array[String] = []
	var bad := ContentRecordReader.new({"round_beats": 2, "beat_costs": {"heavy": 0}}, "pacing", errors)
	CombatBeatRules.from_record(bad)
	_check(not errors.is_empty(), "a cost of 0 is refused (a beat always costs one): %s" % errors)
	var skeleton: CombatSchoolSkeleton = GameContent.catalog().skill(FONXAN).skeleton
	_check(skeleton != null and skeleton.earn == CombatSchoolSkeleton.EARN_OPPONENT_MISSED and skeleton.label() == "隙" and skeleton.npc_when == CombatSchoolSkeleton.WHEN_PLAYER_LAST_HEAVY_MISSED and skeleton.npc_do == COUNTER and skeleton.npc_else_cooldown == QUICK_SWORD and not skeleton.tracks_close and skeleton.locks.is_empty(), "封山剑法's skeleton: 隙 on the enemy's miss; the line 封 on a missed 重, 峰回路转 while 封 rests")
	var fists: CombatSchoolSkeleton = GameContent.catalog().skill(LIUH).skeleton
	_check(fists != null and fists.earn == CombatSchoolSkeleton.EARN_OWN_HIT_WHILE_CLOSE and fists.label() == "压" and fists.tracks_close and fists.locks.size() == 1 and fists.locks[0].move == HEAVY_FIST and fists.npc_when == CombatSchoolSkeleton.WHEN_OWN_LAST_LANDED and fists.npc_do == HEAVY_FIST and fists.npc_else_pool == ([QUICK_FIST, FEINT_FIST] as Array[StringName]) and fists.interrupts_tag == CombatMoveTags.HEAVY and fists.interrupts_state == CombatSchoolSkeleton.STATE_CLOSE, "柳家拳's skeleton: 压 on a landed hit while close; 荒山虎吟 locked until close; the line 荒山虎吟 after a landed hit, else 傲雪冬梅 / 孤崖听涛; a close 重 breaks a charge")
	_check(GameContent.catalog().skill(&"sword").skeleton == null and GameContent.catalog().npc(&"snow.npc.girl").beats == 2 and GameContent.catalog().npc(&"snow.npc.fist_trainer").beats == 2 and GameContent.catalog().npc(&"oldpine.npc.tall_bandit").beats == 1 and GameContent.catalog().npc(&"snow.npc.dog").beats == 1, "no skeleton on a basic skill; 柳绘心 and 李火狮 have two beats, a 土匪 and a 野狗 one")


## With one beat a round (the 经典 record) the round is 战斗决策层 1B's: one beat each in
## participant order, the enemy's move drawn once with its courage, no skeleton read.
func _test_one_beat_is_es2() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(CombatBeatRules.classic())
	_learn(f.bindings[0], LIUH)
	_learn(f.bindings[1], FONXAN)
	_advance(f, 1.0)
	_check(f.random.call_count() == 2 and f.scheduler.beat_plan(ENEMY) != null and f.scheduler.beat_plan(ENEMY).size() == 1 and f.scheduler.beat_plan(ENEMY).first().confirmed, "at the wait: one move and one courage draw, a plan of one settled beat")
	_check(f.scheduler.locked_moves(f.bindings).is_empty() and f.scheduler.choose_attack(HEAVY_FIST, f.bindings), "nothing locked: 荒山虎吟 may be chosen apart (ES2's moves are always available)")
	var round: CombatSchedulerAdvanceResult = _round(f)
	_check(_beat_actors(round) == ([PLAYER, ENEMY] as Array[StringName]), "one beat each, in participant order: %s" % str(_beat_actors(round)))
	_check(f.scheduler.round_beats_of(PLAYER).base == 1 and f.scheduler.round_beats_of(PLAYER).spent == ([CombatMoveTags.HEAVY] as Array[StringName]) and f.scheduler.round_beats_of(ENEMY).earned.is_empty(), "the heavy cost the one beat; the enemy (封山) won nothing of the miss")
	_check(_notes(round, "抢得一拍") == 0 and _notes(round, "变招") == 0, "no beat notes")


## Exchange order: the player's first beat, the enemy's first, then the rest by turns; or
## each one's beats together in participant order when not interleaved.
func _test_exchange_order() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern(true))
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	var plan: CombatNpcBeatPlan = f.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() >= 1 and plan.first().confirmed and plan.confirmed_count() == 1, "the enemy's plan: the first beat settled, the rest its read (%d beats)" % (0 if plan == null else plan.size()))
	var quick: CombatActionDefinition = _move_with(f, CombatMoveTags.QUICK)
	f.scheduler.choose_attack(quick.action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	var actors: Array[StringName] = _beat_actors(round)
	_check(actors.size() >= 3 and actors[0] == PLAYER and actors[1] == ENEMY and actors[2] == PLAYER, "交手序: the player's first beat, the enemy's first, the player's second: %s" % str(actors))
	var mine: Array[CombatSchedulerEvent] = _ordinary_of(round, PLAYER)
	_check(mine.size() == 2 and mine[0].resolution.forward_result != null and mine[0].resolution.forward_result.selected_action_id == quick.action_id and not mine[0].resolution.forward_result.action_selection_result.random_attempted, "the first beat is the chosen move, no draw")
	_check(f.scheduler.round_beats_of(PLAYER).base == 2 and f.scheduler.round_beats_of(PLAYER).remaining == 0 and f.scheduler.round_beats_of(ENEMY).base == 2, "two base beats each, all spent")
	var apart: Fixtures.SchedulerFixture = _fixture(_modern(false))
	_npc_beats[ENEMY] = 2
	_advance(apart, 1.0)
	apart.scheduler.choose_attack(_move_with(apart, CombatMoveTags.QUICK).action_id, apart.bindings)
	var together: Array[StringName] = _beat_actors(_round(apart))
	_check(together == ([PLAYER, PLAYER, ENEMY, ENEMY] as Array[StringName]), "not interleaved: each one's beats together, in participant order: %s" % str(together))


## A heavy costs two beats (the round); a quick one, then a second beat drawn from the moves
## still affordable; a plain action a round costs one.
func _test_beat_costs() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_advance(f, 1.0)
	var heavy: CombatActionDefinition = _move_with(f, CombatMoveTags.HEAVY)
	f.scheduler.choose_attack(heavy.action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	_check(_ordinary_of(round, PLAYER).size() == 1 and f.scheduler.round_beats_of(PLAYER).spent == ([CombatMoveTags.HEAVY] as Array[StringName]), "a 重 move takes both beats: one player beat")
	_check(_ordinary_of(round, ENEMY).size() == 1 and f.scheduler.round_beats_of(ENEMY).base == 1, "an NPC without `beats` has one")
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var second: CombatSchedulerAdvanceResult = _round(f)
	var mine: Array[CombatSchedulerEvent] = _ordinary_of(second, PLAYER)
	_check(mine.size() == 2, "a 快 move leaves a beat: two player beats")
	var drawn: CombatSingleAttackExecutionResult = null if mine.size() < 2 else mine[1].resolution.forward_result
	_check(drawn != null and drawn.action_selection_result.selected_action != null and drawn.action_selection_result.selected_action.tag != CombatMoveTags.HEAVY and not drawn.action_selection_result.random_attempted, "the second beat was drawn before the attack from the moves one beat affords (no 重): %s" % (drawn.selected_action_id if drawn != null else "-"))
	var spent: Array[StringName] = f.scheduler.round_beats_of(PLAYER).spent
	_check(spent.size() == 2 and spent[0] == CombatMoveTags.QUICK and spent[1] != CombatMoveTags.HEAVY, "spent: 快 then the drawn move's tag: %s" % str(spent))


## Busy N confiscates N beats from the nearest on, across rounds; ES2's counts once a round.
func _test_busy_in_beats() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	f.bindings[1].busy.start_busy(3)
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var first: Array[CombatSchedulerEvent] = _ordinary_of(_round(f), ENEMY)
	_check(first.size() == 2 and first.all(func(event: CombatSchedulerEvent) -> bool: return event.resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED) and f.bindings[1].busy.busy_value == 1, "busy 3 with two beats: both beats confiscated this round, one busy left")
	_check(f.scheduler.round_beats_of(ENEMY).spent == ([CombatEncounterScheduler.SPENT_BUSY, CombatEncounterScheduler.SPENT_BUSY] as Array[StringName]), "spent on busy twice")
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var second: Array[CombatSchedulerEvent] = _ordinary_of(_round(f), ENEMY)
	_check(second.size() == 2 and second[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and second[1].resolution.outcome != CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and not f.bindings[1].busy.is_busy(), "next round: the first beat pays the last busy, the second acts")
	var es2: Fixtures.SchedulerFixture = _fixture(_modern(true, 1, false))
	_npc_beats[ENEMY] = 2
	es2.bindings[1].busy.start_busy(2)
	_advance(es2, 1.0)
	for round: int in 2:
		es2.scheduler.choose_attack(_move_with(es2, CombatMoveTags.QUICK).action_id, es2.bindings)
		var theirs: Array[CombatSchedulerEvent] = _ordinary_of(_round(es2), ENEMY)
		_check(theirs.size() == 1 and theirs[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and es2.bindings[1].busy.busy_value == 1 - round, "busy by rounds (round %d): one busy beat, the round lost whole" % round)
	_check(not es2.bindings[1].busy.is_busy(), "busy 2 wore off over two rounds, as ES2")


## 1vN: each NPC its own beats (头目 2, 小兵 1), no shared pool.
func _test_own_beats() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern(), true)
	_npc_beats[ENEMY] = 2
	_npc_beats[THIRD] = 1
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	_check(_ordinary_of(round, PLAYER).size() == 2 and _ordinary_of(round, ENEMY).size() == 2 and _ordinary_of(round, THIRD).size() == 1, "two beats for the player and the 头目, one for the 小兵: %s" % str(_beat_actors(round)))
	var actors: Array[StringName] = _beat_actors(round)
	_check(actors.size() == 5 and actors[0] == PLAYER and actors[1] == ENEMY and actors[2] == THIRD and actors[3] == PLAYER and actors[4] == ENEMY, "first beats first, then the second beats of those who have one: %s" % str(actors))


## 封山剑法 wins a beat when the enemy's move misses (隙), once a round whatever the misses.
func _test_opening_earns_once() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[0], FONXAN)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	var theirs: Array[CombatSchedulerEvent] = _ordinary_of(round, ENEMY)
	var missed: int = 0
	for event: CombatSchedulerEvent in theirs:
		var forward: CombatSingleAttackExecutionResult = event.resolution.forward_result
		if forward != null and forward.ordinary_attack_result != null and forward.ordinary_attack_result.has_base_result and forward.ordinary_attack_result.base_result.outcome != CombatAttackResult.Outcome.HIT:
			missed += 1
	_check(missed == 2, "the enemy's two moves missed on the zero draws (%d)" % missed)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(beats.earned == ([CombatSchoolSkeleton.EARN_OPPONENT_MISSED] as Array[StringName]) and _ordinary_of(round, PLAYER).size() == 3, "the player won one beat (隙) and took three; the second miss won nothing (cap 1)")
	_check(_notes(round, "抢得一拍（隙）") == 1, "the log says so once")
	var actors: Array[StringName] = _beat_actors(round)
	_check(actors == ([PLAYER, ENEMY, PLAYER, ENEMY, PLAYER] as Array[StringName]), "the won beat comes after the exchange: %s" % str(actors))
	var none: Fixtures.SchedulerFixture = _fixture(_modern(true, 0))
	_learn(none.bindings[0], FONXAN)
	_advance(none, 1.0)
	none.scheduler.choose_attack(_move_with(none, CombatMoveTags.QUICK).action_id, none.bindings)
	var capped: CombatSchedulerAdvanceResult = _round(none)
	_check(_ordinary_of(capped, PLAYER).size() == 2 and _notes(capped, "抢得一拍") == 0, "earned_beat_cap 0: nothing won")


## A 封山 NPC: the player's 重 misses, so it wins a beat (隙) and, the line's `when` holding,
## its read beat turns into 「封」 (变招), run as a beat under its name; while 封 rests, the line
## goes to 峰回路转; a 小兵 of one beat cannot afford 封 (2) and plays 峰回路转 too.
func _test_fonxan_line() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[1], FONXAN)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	var mine: Array[CombatSchedulerEvent] = _ordinary_of(round, PLAYER)
	_check(mine.size() == 1 and mine[0].resolution.forward_result.ordinary_attack_result.base_result.outcome != CombatAttackResult.Outcome.HIT, "the player's 重 missed")
	_check(_notes(round, "抢得一拍（隙）") == 1 and f.scheduler.round_beats_of(ENEMY).earned == ([CombatSchoolSkeleton.EARN_OPPONENT_MISSED] as Array[StringName]), "the enemy won a beat of the miss (隙)")
	var special: CombatSchedulerEvent = null
	for event: CombatSchedulerEvent in round.events():
		if event.actor_id == ENEMY and event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null and event.chat.special_label() == "「封」字诀":
			special = event
	_check(_notes(round, "变招") == 1 and special != null, "its read beat changed on the missed 重 (变招) into 「封」, run as a beat (an NPC_CHAT event under its name)")
	_check(special != null and special.chat.lines().any(func(line: VisionLine) -> bool: return line.template.contains("「封」字诀")), "with counterattack.c's line")
	var spent: Array[StringName] = f.scheduler.round_beats_of(ENEMY).spent
	_check(spent.size() == 2 and spent[1] == COUNTER and _ordinary_of(round, ENEMY).size() == 1, "its beats: the shown move, then perform/counterattack (2, the won beat paid for it): %s" % str(spent))
	_check(not f.scheduler._can_special(f.bindings[1]), "封 rests after it (the knob's rounds)")
	var resting: CombatNpcBeatPlan = f.scheduler.beat_plan(ENEMY)
	_check(resting != null and not resting.is_empty() and resting.first().action == QUICK_SWORD and resting.first().from_line and resting.first().confirmed, "the next plan, the 重 still its target's last miss and 封 resting: 峰回路转 by the line, settled")
	_check(f.scheduler.planned_perform_label(ENEMY).is_empty() and f.scheduler.pending_special_label(ENEMY).is_empty(), "nothing to announce: a move, not a perform")
	# A fresh enemy whose 封 is ready and the 重 missed before its plan is drawn: 封 is its
	# settled first beat, shown as 要出.
	var ready: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(ready.bindings[1], FONXAN)
	_npc_beats[ENEMY] = 2
	ready.scheduler._skeleton_state(PLAYER).note_attack(&"x", CombatMoveTags.HEAVY, false, false)
	_advance(ready, 1.0)
	var plan: CombatNpcBeatPlan = ready.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 1 and plan.first().action == COUNTER and plan.first().from_line and plan.first().is_perform() and plan.first().cost == 2 and plan.first().confirmed, "封 as its settled first beat (two beats, its whole round)")
	_check(ready.scheduler.planned_perform_label(ENEMY) == "「封」字诀" and ready.scheduler.pending_special_label(ENEMY).is_empty() and ready.scheduler.next_move_tag(ENEMY, ready.bindings).is_empty() and not ready.scheduler.next_move_guards(ENEMY), "the card reads 要出「封」字诀 from the plan, not from a chat(); no tag, no 守势")
	# Busy before its turn (封 run on it last round, say): the beat pays the busy through the
	# busy gate, the planned 封 is dropped with it and stays ready (Codex on #249).
	ready.bindings[1].busy.start_busy(1)
	ready.scheduler.choose_attack(_move_with(ready, CombatMoveTags.QUICK).action_id, ready.bindings)
	var held: CombatSchedulerAdvanceResult = _round(ready)
	var theirs: Array[CombatSchedulerEvent] = _ordinary_of(held, ENEMY)
	var ran_special: bool = held.events().any(func(event: CombatSchedulerEvent) -> bool: return event.actor_id == ENEMY and event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null and event.chat.special_label() == "「封」字诀")
	_check(not ran_special and theirs.size() >= 2 and theirs[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and theirs.slice(1).all(func(event: CombatSchedulerEvent) -> bool: return event.resolution.outcome != CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED), "busy 1 with 封 planned: the first beat pays the busy (no 封), the rest act: %s" % str(ready.scheduler.round_beats_of(ENEMY).spent))
	_check(not ready.bindings[1].busy.is_busy() and ready.scheduler.round_beats_of(ENEMY).spent[0] == CombatEncounterScheduler.SPENT_BUSY and ready.scheduler._can_special(ready.bindings[1]), "the busy wore off, the beat went on it, 封 did not rest")
	var small: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(small.bindings[1], FONXAN)
	small.scheduler._skeleton_state(PLAYER).note_attack(&"x", CombatMoveTags.HEAVY, false, false)
	_advance(small, 1.0)
	var poor: CombatNpcBeatPlan = small.scheduler.beat_plan(ENEMY)
	_check(poor != null and poor.size() == 1 and poor.first().action == QUICK_SWORD and poor.first().from_line, "a 小兵 of one beat cannot afford 封 (2): 峰回路转 instead")


## A 柳家拳 NPC and player: 荒山虎吟 locked until close; the line plays it once its own move
## landed, else draws from 傲雪冬梅 / 孤崖听涛; a read beat changes on the fact and says 变招.
func _test_liuh_line_and_lock() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[0], LIUH)
	_learn(f.bindings[1], LIUH)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	var locked: Dictionary[StringName, String] = f.scheduler.locked_moves(f.bindings)
	_check(locked.size() == 1 and locked.get(HEAVY_FIST, "") == "够不着", "the player starts apart: 荒山虎吟 locked, 够不着: %s" % str(locked))
	_check(not f.scheduler.choose_attack(HEAVY_FIST, f.bindings) and f.scheduler.waiting_for_player(f.bindings), "a locked move is refused")
	_check(f.scheduler.player_moves(f.bindings).size() == 4, "the set still lists all four (the buttons never reorder)")
	var plan: CombatNpcBeatPlan = f.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 2 and [QUICK_FIST, FEINT_FIST].has(plan.entry(0).action) and [QUICK_FIST, FEINT_FIST].has(plan.entry(1).action) and not plan.entry(0).from_line and not plan.entry(1).confirmed, "the enemy, apart and nothing landed: two beats drawn from the pool 傲雪冬梅 / 孤崖听涛, the second its read")
	# Its own move landed: close, and the line plays 荒山虎吟.
	var state: CombatSkeletonState = f.scheduler._skeleton_state(ENEMY)
	state.attacked = true
	state.last_landed = true
	state.close = true
	var read: CombatNpcBeatPlan.Entry = plan.entry(1)
	var revised: CombatNpcBeatPlan.Entry = f.scheduler._revise_entry(f.bindings[1], read, CombatRoundBeats.new(ENEMY, 2), f.random, f.bindings)
	_check(revised != read and revised.action == HEAVY_FIST and revised.from_line and revised.confirmed, "a read beat revised on the landed hit: 荒山虎吟 by the line")
	_check(f.scheduler._emitted.any(func(event: CombatSchedulerEvent) -> bool: return event.actor_id == ENEMY and event.chat != null and event.chat.lines()[0].template.contains("变招")), "and the log says 变招")
	f.scheduler._plans.erase(ENEMY)
	f.scheduler._draw_plan(f.bindings[1], f.random, f.bindings)
	var pressing: CombatNpcBeatPlan = f.scheduler.beat_plan(ENEMY)
	_check(pressing != null and pressing.first().action == HEAVY_FIST and pressing.first().from_line and pressing.first().cost == 2 and pressing.size() == 1, "drawn afresh while close after a landed hit: 荒山虎吟 (2 beats) is its round")
	# The player close too: the lock lifts.
	f.scheduler._skeleton_state(PLAYER).close = true
	_check(f.scheduler.skeleton_close(PLAYER) and not f.scheduler.skeleton_close(&"nobody"), "战斗拍数 C: the scene reads who stands close")
	_check(f.scheduler.locked_moves(f.bindings).is_empty() and f.scheduler.choose_attack(HEAVY_FIST, f.bindings), "close: 荒山虎吟 opens and may be chosen")
	var skeleton: CombatSchoolSkeleton = GameContent.catalog().skill(LIUH).skeleton
	_check(skeleton.earns_on_own_attack(true, true, false) and not skeleton.earns_on_own_attack(true, false, false) and not skeleton.earns_on_own_attack(false, true, true) and not skeleton.earns_on_opponent_attack(false), "压: a landed hit while close, and only that")
	_check(skeleton.interrupts(CombatMoveTags.HEAVY, true) and not skeleton.interrupts(CombatMoveTags.HEAVY, false) and not skeleton.interrupts(CombatMoveTags.QUICK, true), "a close 重 breaks a charge; apart or another tag does not")
	var tracker := CombatSkeletonState.new()
	_check(not tracker.note_attack(QUICK_FIST, CombatMoveTags.QUICK, true, true) and tracker.close and tracker.note_attack(FEINT_FIST, CombatMoveTags.FEINT, false, true) and not tracker.close and tracker.round_moves.size() == 2, "the state: close on a landed move, apart on a miss; 换招 on the second move")
	tracker.new_round()
	_check(tracker.round_moves.is_empty() and not tracker.close and tracker.attacked, "a new round forgets the moves, keeps the rest")


## 师娘彩蛋第二批 Z1 (DECISIONS「春风快意刀 · 连」): a 春风快意刀 player changing the move of
## their last beat wins 连 once a round, the same move twice wins nothing; the chain reads the
## beats played, not ripostes; the strip's last move is the round's; an NPC of the school has
## no line but changes its move from the beat before while it can (its own way), and a
## lesson's guide carries out every beat (no courage draw).
func _test_spring_chain() -> void:
	var skeleton: CombatSchoolSkeleton = GameContent.catalog().skill(SPRING).skeleton
	_check(skeleton != null and skeleton.earn == CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE and skeleton.label() == "连" and skeleton.style_word == "换刀" and not skeleton.tracks_close and skeleton.locks.is_empty(), "春风快意刀's skeleton: 连 by a changed move, 换刀, no state, no lock")
	_check(not skeleton.has_npc_line(), "no NPC line: 春风拂人醉 after a landed blow would spend the next round whole and never link (measured, DECISIONS)")
	_check(skeleton.earns_on_own_attack(false, false, true) and skeleton.earns_on_own_attack(true, true, true) and not skeleton.earns_on_own_attack(true, true, false) and not skeleton.earns_on_opponent_attack(false), "连: a changed move, landed or not; never the same move, never the enemy's miss")
	# The state: a riposte strikes but is no link of the chain.
	var tracker := CombatSkeletonState.new()
	_check(not tracker.note_attack(SPRING_QUICK, CombatMoveTags.QUICK, true, false) and tracker.last_round_move() == SPRING_QUICK, "the round's first move: nothing to change from")
	_check(not tracker.note_attack(SPRING_FEINT, CombatMoveTags.FEINT, true, false, false) and tracker.last_action_id == SPRING_FEINT and tracker.last_round_move() == SPRING_QUICK, "a riposte: its blow counted, the chain's last move unchanged")
	_check(not tracker.note_attack(SPRING_QUICK, CombatMoveTags.QUICK, false, false) and tracker.note_attack(SPRING_QUICK_TOO, CombatMoveTags.QUICK, false, false), "after the riposte the same move again links nothing; another 快 links (换招 is by move, not tag)")
	tracker.new_round()
	_check(tracker.last_round_move().is_empty(), "a new round: no last move")
	# The player changes: 远山伴人痴 then 柳叶随人笑 wins 连, the third beat taken; the cap holds.
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[0], SPRING)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	_check(f.scheduler.chain_last_move(PLAYER).is_empty(), "between rounds the strip has no last move")
	_check(f.scheduler.choose_attack(SPRING_QUICK, f.bindings) and _advance(f, 1.0).outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER, "the first beat, then the wait")
	_check(f.scheduler.chain_last_move(PLAYER) == SPRING_QUICK and f.scheduler.round_beats_of(PLAYER).earned.is_empty(), "the round's last move is 远山伴人痴; the first beat won nothing")
	f.scheduler.choose_attack(SPRING_QUICK_TOO, f.bindings)
	var second: CombatSchedulerAdvanceResult = _advance(f, 0.0)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(beats.earned == ([CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE] as Array[StringName]) and beats.remaining == 1 and _notes(second, "抢得一拍（连）") == 1, "a changed move: one more beat (连), and the log says so: %s" % str(beats.earned))
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.chain_last_move(PLAYER) == SPRING_QUICK_TOO, "the round waits for the won beat; the last move is 柳叶随人笑")
	f.scheduler.choose_attack(SPRING_FEINT, f.bindings)
	var third: CombatSchedulerAdvanceResult = _advance(f, 0.0)
	_check(f.scheduler.round_beats_of(PLAYER).earned.size() == 1 and _notes(third, "抢得一拍") == 0 and not f.scheduler.round_running(), "a third change wins nothing more (cap 1); the round is done")
	_check(f.scheduler.chain_last_move(PLAYER).is_empty(), "between rounds again: no last move")
	# The same move twice: the chain breaks, two beats only.
	var broken: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(broken.bindings[0], SPRING)
	_npc_beats[ENEMY] = 2
	_advance(broken, 1.0)
	broken.scheduler.choose_attack(SPRING_QUICK, broken.bindings)
	_advance(broken, 1.0)
	broken.scheduler.choose_attack(SPRING_QUICK, broken.bindings)
	var same: CombatSchedulerAdvanceResult = _advance(broken, 0.0)
	_check(broken.scheduler.round_beats_of(PLAYER).earned.is_empty() and _notes(same, "抢得一拍") == 0 and not broken.scheduler.round_running(), "the same move twice: nothing won, the round done after two")
	# An NPC of the school: its second beat never the move of its first, while another is left.
	var npc: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(npc.bindings[1], SPRING)
	_npc_beats[ENEMY] = 2
	var all_changed: bool = true
	for _n: int in 12:
		npc.scheduler._plans.erase(ENEMY)
		npc.scheduler._draw_plan(npc.bindings[1], npc.random, npc.bindings)
		var plan: CombatNpcBeatPlan = npc.scheduler.beat_plan(ENEMY)
		if plan != null and plan.size() == 2 and plan.entry(0).action == plan.entry(1).action:
			all_changed = false
	_check(all_changed, "a 春风快意刀 NPC's two planned beats are never one move twice")
	var drawn: CombatNpcBeatPlan.Entry = npc.scheduler._draw_entry(npc.bindings[1], npc.random, npc.bindings, 1, true, SPRING_QUICK)
	_check(drawn != null and drawn.action != SPRING_QUICK and not drawn.from_line, "a fresh draw after 远山伴人痴 leaves it out")
	var other: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(other.bindings[1], FONXAN)
	_check(other.scheduler._draw_entry(other.bindings[1], other.random, other.bindings, 1, true, QUICK_SWORD).action == QUICK_SWORD, "another school is drawn as before (the zero draw's first move, 峰回路转, the move before or not)")
	# A lesson's guide: every beat carried out, its plan with no courage draw (no 守势).
	var lesson: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(lesson.bindings[1], SPRING)
	_npc_beats[ENEMY] = 2
	_advance(lesson, 1.0)
	var before: CombatNpcBeatPlan = lesson.scheduler.beat_plan(ENEMY)
	_check(before != null and before.first().courage != null, "before the lesson is set up its plan carries the courage draw")
	_check(lesson.scheduler.configure_lesson(ENEMY, func(_index: int) -> String: return ""), "the lesson set up")
	_check(before.first().courage == null and not lesson.scheduler.next_move_guards(ENEMY), "the guide's plan drawn as the fight opened: courage dropped, no 守势")
	lesson.scheduler._plans.erase(ENEMY)
	lesson.scheduler._draw_plan(lesson.bindings[1], lesson.random, lesson.bindings)
	var shown: CombatNpcBeatPlan = lesson.scheduler.beat_plan(ENEMY)
	_check(shown != null and range(shown.size()).all(func(index: int) -> bool: return shown.entry(index).courage == null), "a plan drawn in the lesson: no courage draw")
	var pick: CombatEncounterScheduler.BeatPick = lesson.scheduler._pick_beat(lesson.bindings[1], CombatRoundBeats.new(ENEMY, 2), lesson.bindings, lesson.random)
	_check(pick.ordered and not pick.chosen.is_empty(), "the guide's beat is carried out as an order")
	var plain: CombatEncounterScheduler.BeatPick = npc.scheduler._pick_beat(npc.bindings[1], CombatRoundBeats.new(ENEMY, 2), npc.bindings, npc.random)
	_check(not plain.ordered, "outside a lesson an NPC's beat is not")


## 师娘彩蛋 花紫会 H1 (DECISIONS「花紫会的打法：讨」): a 油流麻香手 fighter wins 讨 once a round
## when an enemy's move lands on it, never on a miss, never by its own blows; the state stands
## struck until its own next beat (a riposte is none) or a miss at it; an NPC of the school
## answers the blow with 随棍上身 (its line) once, else draws from 撮灰手 / 梁上君子, and a blow
## landing on it between its beats turns its read beat into 随棍上身 (变招).
func _test_spicy_tao() -> void:
	var skeleton: CombatSchoolSkeleton = GameContent.catalog().skill(SPICY).skeleton
	_check(skeleton != null and skeleton.earn == CombatSchoolSkeleton.EARN_OPPONENT_LANDED and skeleton.label() == "讨" and skeleton.style_word == "讨打" and not skeleton.tracks_close and skeleton.locks.is_empty() and skeleton.interrupts_tag.is_empty(), "油流麻香手's skeleton: 讨 by a blow taken, 讨打, no state, no lock")
	_check(skeleton.npc_when == CombatSchoolSkeleton.WHEN_OWN_LAST_STRUCK and skeleton.npc_do == SPICY_FOLLOW and skeleton.npc_else_pool == ([SPICY_ASH, SPICY_THIEF] as Array[StringName]) and skeleton.npc_else_cooldown.is_empty() and skeleton.line_spent_by_own_beat(), "the line: 随棍上身 once struck, else 撮灰手 / 梁上君子")
	_check(skeleton.earns_on_opponent_attack(true) and not skeleton.earns_on_opponent_attack(false) and not skeleton.earns_on_own_attack(true, true, true) and not skeleton.earns_on_own_attack(false, false, false), "讨: an enemy's move that landed, and only that")
	_check(CombatSchoolSkeleton.EARN_HINTS.get(CombatSchoolSkeleton.EARN_OPPONENT_LANDED, "") == "挨打讨回 1 拍", "the dashed slot's hint")
	var fonxan: CombatSchoolSkeleton = GameContent.catalog().skill(FONXAN).skeleton
	_check(fonxan.earns_on_opponent_attack(false) and not fonxan.earns_on_opponent_attack(true) and not fonxan.line_spent_by_own_beat(), "隙 stays the other way round")
	# The state.
	var tracker := CombatSkeletonState.new()
	tracker.note_struck(true)
	_check(tracker.struck, "a blow landed: struck")
	tracker.note_attack(SPICY_ASH, CombatMoveTags.FEINT, false, false, false)
	_check(tracker.struck, "a riposte is no beat of its own: still struck")
	tracker.note_attack(SPICY_FOLLOW, CombatMoveTags.QUICK, true, false)
	_check(not tracker.struck, "its own beat answers the blow: struck no more")
	tracker.note_struck(true)
	tracker.note_move(&"perform/x")
	_check(not tracker.struck, "a perform played as its beat answers it too")
	tracker.note_struck(true)
	tracker.note_struck(false)
	_check(not tracker.struck, "the next blow at it missed: struck no more")
	# The player of the school: the enemy's two moves land on the top draws; one beat won (讨),
	# the second blow wins nothing (cap 1).
	var f: Fixtures.SchedulerFixture = _lethal(_fixture(_modern()))
	_learn(f.bindings[0], SPICY)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	var landed: int = 0
	for event: CombatSchedulerEvent in _ordinary_of(round, ENEMY):
		if _base_outcome(event) == CombatAttackResult.Outcome.HIT:
			landed += 1
	_check(landed == 2, "the enemy's two moves landed on the top draws (%d)" % landed)
	var beats: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(beats.earned == ([CombatSchoolSkeleton.EARN_OPPONENT_LANDED] as Array[StringName]) and _ordinary_of(round, PLAYER).size() == 3 and _notes(round, "抢得一拍（讨）") == 1, "the player won one beat (讨) of the blows taken and took three: %s" % str(beats.earned))
	# Nothing lands on the zero draws: nothing begged back, two beats.
	var missed: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(missed.bindings[0], SPICY)
	_npc_beats[ENEMY] = 2
	_advance(missed, 1.0)
	missed.scheduler.choose_attack(_move_with(missed, CombatMoveTags.QUICK).action_id, missed.bindings)
	var dry: CombatSchedulerAdvanceResult = _round(missed)
	_check(missed.scheduler.round_beats_of(PLAYER).earned.is_empty() and _ordinary_of(dry, PLAYER).size() == 2 and _notes(dry, "抢得一拍") == 0, "the enemy's moves missed: nothing won, two beats")
	# An NPC of the school, not struck: two beats from 撮灰手 / 梁上君子.
	var npc: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(npc.bindings[1], SPICY)
	_npc_beats[ENEMY] = 2
	_advance(npc, 1.0)
	var plan: CombatNpcBeatPlan = npc.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 2 and [SPICY_ASH, SPICY_THIEF].has(plan.entry(0).action) and [SPICY_ASH, SPICY_THIEF].has(plan.entry(1).action) and not plan.entry(0).from_line, "not struck: two beats from the pool 撮灰手 / 梁上君子")
	# Struck before its plan: 随棍上身 first, once; the beat after it from the pool.
	var state: CombatSkeletonState = npc.scheduler._skeleton_state(ENEMY)
	state.note_struck(true)
	npc.scheduler._plans.erase(ENEMY)
	npc.scheduler._draw_plan(npc.bindings[1], npc.random, npc.bindings)
	var answering: CombatNpcBeatPlan = npc.scheduler.beat_plan(ENEMY)
	_check(answering != null and answering.size() == 2 and answering.entry(0).action == SPICY_FOLLOW and answering.entry(0).from_line and answering.entry(0).cost == 1 and [SPICY_ASH, SPICY_THIEF].has(answering.entry(1).action) and not answering.entry(1).from_line, "struck: 随棍上身 by the line, then one from the pool (the line answers one blow)")
	# Its read beat, drawn from the pool, meets a blow that landed since: 变招 into 随棍上身.
	state.note_struck(false)
	var read: CombatNpcBeatPlan.Entry = plan.entry(1)
	state.note_struck(true)
	var revised: CombatNpcBeatPlan.Entry = npc.scheduler._revise_entry(npc.bindings[1], read, CombatRoundBeats.new(ENEMY, 2), npc.random, npc.bindings)
	_check(revised != read and revised.action == SPICY_FOLLOW and revised.from_line and revised.confirmed, "a read beat revised on the blow taken: 随棍上身 by the line")
	_check(npc.scheduler._emitted.any(func(event: CombatSchedulerEvent) -> bool: return event.actor_id == ENEMY and event.chat != null and event.chat.lines()[0].template.contains("变招")), "and the log says 变招")
	# Played in a real round: the player's blow lands, the NPC answers it and wins 讨.
	var real: Fixtures.SchedulerFixture = _lethal(_fixture(_modern()))
	_learn(real.bindings[1], SPICY)
	_npc_beats[ENEMY] = 2
	_advance(real, 1.0)
	real.scheduler.choose_attack(_move_with(real, CombatMoveTags.QUICK).action_id, real.bindings)
	var fought: CombatSchedulerAdvanceResult = _round(real)
	var theirs: Array[CombatSchedulerEvent] = _ordinary_of(fought, ENEMY)
	var moves: Array[StringName] = []
	for event: CombatSchedulerEvent in theirs:
		var move: CombatActionDefinition = CombatEncounterScheduler._struck_move(event.resolution)
		moves.append(&"" if move == null else move.action_id)
	_check(real.scheduler.round_beats_of(ENEMY).earned == ([CombatSchoolSkeleton.EARN_OPPONENT_LANDED] as Array[StringName]) and theirs.size() == 3, "the player's blows landed: the enemy begged one back (讨) and took three: %s" % str(moves))
	_check(moves.has(SPICY_FOLLOW), "and answered a blow with 随棍上身: %s" % str(moves))
	# A lesson's guide who takes the blows (瓢儿张): it dodges and parries nothing; another guide
	# keeps its guard.
	var lesson: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(lesson.bindings[1], SPICY)
	_check(lesson.scheduler.configure_lesson(ENEMY, func(_index: int) -> String: return "", true), "a lesson set up whose guide takes the blows")
	lesson.scheduler._fill_modifiers(lesson.bindings)
	var open: CombatRoundModifiers.Fighter = lesson.scheduler._modifiers.read(ENEMY)
	_check(open.dodge_percent == -100 and open.parry_percent == -100, "the guide's dodge and parry at −100%%: %d %d" % [open.dodge_percent, open.parry_percent])
	var guarded: Fixtures.SchedulerFixture = _fixture(_modern())
	guarded.scheduler.configure_lesson(ENEMY, func(_index: int) -> String: return "")
	guarded.scheduler._fill_modifiers(guarded.bindings)
	_check(guarded.scheduler._modifiers.read(ENEMY).dodge_percent > -100, "another guide keeps its guard")
	# Played on draws of 1 (each gate's roll just above a power of 1): the player's blow lands on
	# the open guide, which begs a hand back; the guide that keeps its guard dodges it.
	var taking: Fixtures.SchedulerFixture = _lethal(_fixture(_modern()))
	taking.random = OneRandom.new()
	_learn(taking.bindings[1], SPICY)
	_npc_beats[ENEMY] = 2
	taking.scheduler.configure_lesson(ENEMY, func(_index: int) -> String: return "", true)
	_advance(taking, 1.0)
	taking.scheduler.choose_attack(_move_with(taking, CombatMoveTags.QUICK).action_id, taking.bindings)
	var taken: CombatSchedulerAdvanceResult = _round(taking)
	var mine: Array[CombatSchedulerEvent] = _ordinary_of(taken, PLAYER)
	_check(not mine.is_empty() and _base_outcome(mine[0]) == CombatAttackResult.Outcome.HIT and taking.scheduler.round_beats_of(ENEMY).earned == ([CombatSchoolSkeleton.EARN_OPPONENT_LANDED] as Array[StringName]), "the player's blow landed on the open guide; it won 讨: %s %s %s" % [mine.map(func(e: CombatSchedulerEvent) -> int: return _base_outcome(e)), taking.scheduler.round_beats_of(ENEMY).earned, taking.scheduler.round_beats_of(PLAYER).spent])
	var kept: Fixtures.SchedulerFixture = _lethal(_fixture(_modern()))
	kept.random = OneRandom.new()
	_learn(kept.bindings[1], SPICY)
	_npc_beats[ENEMY] = 2
	kept.scheduler.configure_lesson(ENEMY, func(_index: int) -> String: return "")
	_advance(kept, 1.0)
	kept.scheduler.choose_attack(_move_with(kept, CombatMoveTags.QUICK).action_id, kept.bindings)
	var guarded_round: Array[CombatSchedulerEvent] = _ordinary_of(_round(kept), PLAYER)
	_check(not guarded_round.is_empty() and _base_outcome(guarded_round[0]) != CombatAttackResult.Outcome.HIT, "the same draws on a guide that keeps its guard: dodged or parried")


## 铁盾剑法's move named `name` (its full action ID).
static func _shield(name: String) -> StringName:
	for move: CombatActionDefinition in GameContent.catalog().skill(SHIELD).action_set().actions():
		if String(move.action_id).ends_with("/" + name):
			return move.action_id
	return &""


## 师娘彩蛋 番坊 T1 (DECISIONS「铁盾会的打法：挡」): a 铁盾剑法 fighter wins 挡 once a round when an
## enemy's move comes at it while it holds a 守 move (盾墙, 回盾) — landed or missed — never
## without one, never by its own blows; it stands guarded until its own next beat (a riposte is
## none) or a blow that finds no 守; an NPC of the school answers with 盾下一剑 (its line) once,
## else draws from 墙 and 锋, and a blow met on its shield between its beats turns its read beat
## into 盾下一剑 (变招). The other schools earn as they did.
func _test_shield_dang() -> void:
	var wall: StringName = _shield("dun-qiang")
	var back: StringName = _shield("hui-dun")
	var side: StringName = _shield("ce-ci")
	var short: StringName = _shield("duan-feng")
	var under: StringName = _shield("dun-xia-yi-jian")
	var pool: Array[StringName] = [wall, back, side, short]
	var skill: SkillDefinition = GameContent.catalog().skill(SHIELD)
	var skeleton: CombatSchoolSkeleton = skill.skeleton
	_check(skeleton != null and skeleton.earn == CombatSchoolSkeleton.EARN_OWN_GUARD_MET and skeleton.label() == "挡" and skeleton.style_word == "立盾" and skeleton.style_line.begins_with("盾举在前") and not skeleton.style_line.contains("拍") and not skeleton.tracks_close and skeleton.locks.is_empty() and skeleton.interrupts_tag.is_empty(), "铁盾剑法's skeleton: 挡 by a blow met on a 守, 立盾, no state, no lock")
	_check(skeleton.npc_when == CombatSchoolSkeleton.WHEN_OWN_LAST_GUARDED and skeleton.npc_do == under and skeleton.npc_else_pool == pool and skeleton.npc_else_cooldown.is_empty() and skeleton.line_spent_by_own_beat(), "the line: 盾下一剑 once a blow was met on the shield, else 盾墙 / 回盾 / 侧刺 / 短锋")
	_check(CombatSchoolSkeleton.EARN_HINTS.get(CombatSchoolSkeleton.EARN_OWN_GUARD_MET, "") == "举盾挡下得 1 拍" and CombatSchoolSkeleton.EARN_LABELS.get(CombatSchoolSkeleton.EARN_OWN_GUARD_MET, "") == "挡", "the dashed slot's hint and the beat's word")
	_check(skill.groups == (["墙", "锋", "撞"] as Array[String]), "铁盾剑法's groups: 墙 / 锋 / 撞: %s" % [skill.groups])
	var grouped: Dictionary[String, Array] = {}
	for move: CombatActionDefinition in skill.action_set().actions():
		grouped.get_or_add(move.group, []).append(move.tag)
	_check(grouped.get("墙", []) == [CombatMoveTags.GUARD, CombatMoveTags.GUARD] and grouped.get("锋", []) == [CombatMoveTags.QUICK, CombatMoveTags.QUICK] and grouped.get("撞", []) == [CombatMoveTags.HEAVY, CombatMoveTags.HEAVY] and grouped.get("", []) == [CombatMoveTags.FEINT], "墙 the two guards, 锋 the two quicks, 撞 the two heavies, 连刺 alone: %s" % [grouped])
	# The rule: a 守 held as the blow comes, landed or not; nothing else.
	_check(skeleton.earns_on_opponent_attack(true, CombatMoveTags.GUARD) and skeleton.earns_on_opponent_attack(false, CombatMoveTags.GUARD), "挡: a blow at a 守, landed or missed")
	for tag: StringName in [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, &""]:
		_check(not skeleton.earns_on_opponent_attack(true, tag) and not skeleton.earns_on_opponent_attack(false, tag), "no 守 held (%s): nothing" % tag)
	_check(not skeleton.earns_on_own_attack(true, true, true) and not skeleton.earns_on_own_attack(false, false, false), "never by its own blows")
	var fonxan: CombatSchoolSkeleton = GameContent.catalog().skill(FONXAN).skeleton
	var spicy: CombatSchoolSkeleton = GameContent.catalog().skill(SPICY).skeleton
	_check(fonxan.earns_on_opponent_attack(false, CombatMoveTags.GUARD) and not fonxan.earns_on_opponent_attack(true, CombatMoveTags.GUARD) and spicy.earns_on_opponent_attack(true, CombatMoveTags.GUARD) and not spicy.earns_on_opponent_attack(false, CombatMoveTags.GUARD), "隙 and 讨 earn as before, whatever the victim holds")
	# The state.
	var tracker := CombatSkeletonState.new()
	tracker.note_struck(false, true)
	_check(tracker.guarded and not tracker.struck, "a blow missed a raised shield: guarded, not struck")
	tracker.note_attack(back, CombatMoveTags.GUARD, false, false, false)
	_check(tracker.guarded, "a riposte is no beat of its own: still guarded")
	tracker.note_attack(under, CombatMoveTags.HEAVY, true, false)
	_check(not tracker.guarded, "its own beat answers it: guarded no more")
	tracker.note_struck(true, true)
	tracker.note_move(&"perform/x")
	_check(not tracker.guarded, "a perform played as its beat answers it too")
	tracker.note_struck(true, true)
	tracker.note_struck(true, false)
	_check(not tracker.guarded and tracker.struck, "the next blow found no 守: guarded no more")
	# The player raises the shield (盾墙) and the enemy's first move comes: one hand (挡), landed
	# (top draws) or missed (zero draws).
	for lethal: bool in [true, false]:
		var f: Fixtures.SchedulerFixture = _fixture(_modern())
		if lethal:
			_lethal(f)
		_learn(f.bindings[0], SHIELD)
		_npc_beats[ENEMY] = 2
		_advance(f, 1.0)
		f.scheduler.choose_attack(wall, f.bindings)
		var first: CombatSchedulerAdvanceResult = _advance(f, 1.0)
		var theirs: Array[CombatSchedulerEvent] = _ordinary_of(first, ENEMY)
		var outcome: int = -1 if theirs.is_empty() else _base_outcome(theirs[0])
		_check(not theirs.is_empty() and (outcome == CombatAttackResult.Outcome.HIT) == lethal, "%s: the enemy's first move came at the raised shield (%d)" % ["top draws" if lethal else "zero draws", outcome])
		_check(f.scheduler.round_beats_of(PLAYER).earned == ([CombatSchoolSkeleton.EARN_OWN_GUARD_MET] as Array[StringName]) and _notes(first, "抢得一拍（挡）") == 1, "%s: the player won one hand (挡): %s" % ["landed" if lethal else "missed", f.scheduler.round_beats_of(PLAYER).earned])
		_check(f.scheduler._skeleton_state(PLAYER).guarded, "and stands guarded until its next beat")
		# Cap 1: the shield raised again, the enemy's second move at it wins nothing more.
		f.scheduler.choose_attack(back, f.bindings)
		var second: CombatSchedulerAdvanceResult = _advance(f, 1.0)
		_check(_ordinary_of(second, ENEMY).size() == 1 and f.scheduler.round_beats_of(PLAYER).earned.size() == 1 and _notes(second, "抢得一拍") == 0, "%s: the second blow at the shield wins nothing more (cap 1)" % ("landed" if lethal else "missed"))
		var rest: CombatSchedulerAdvanceResult = _round(f)
		_check(_ordinary_of(first, PLAYER).size() + _ordinary_of(second, PLAYER).size() + _ordinary_of(rest, PLAYER).size() == 3, "and the player took three moves")
	# No shield raised (侧刺): the enemy's move at it wins nothing.
	var plain: Fixtures.SchedulerFixture = _lethal(_fixture(_modern()))
	_learn(plain.bindings[0], SHIELD)
	_npc_beats[ENEMY] = 2
	_advance(plain, 1.0)
	plain.scheduler.choose_attack(side, plain.bindings)
	var bare: CombatSchedulerAdvanceResult = _advance(plain, 1.0)
	_check(_ordinary_of(bare, ENEMY).size() == 1 and plain.scheduler.round_beats_of(PLAYER).earned.is_empty() and _notes(bare, "抢得一拍") == 0 and not plain.scheduler._skeleton_state(PLAYER).guarded, "no shield raised (侧刺): the enemy's move wins the player nothing")
	# An NPC of the school, its shield never met: two beats from 墙 and 锋.
	var npc: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(npc.bindings[1], SHIELD)
	_npc_beats[ENEMY] = 2
	_advance(npc, 1.0)
	var plan: CombatNpcBeatPlan = npc.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 2 and pool.has(plan.entry(0).action) and pool.has(plan.entry(1).action) and not plan.entry(0).from_line, "not guarded: two beats from 盾墙 / 回盾 / 侧刺 / 短锋")
	# A blow met on its shield before its plan: 盾下一剑 (two hands) by the line.
	var state: CombatSkeletonState = npc.scheduler._skeleton_state(ENEMY)
	state.note_struck(false, true)
	npc.scheduler._plans.erase(ENEMY)
	npc.scheduler._draw_plan(npc.bindings[1], npc.random, npc.bindings)
	var answering: CombatNpcBeatPlan = npc.scheduler.beat_plan(ENEMY)
	_check(answering != null and answering.size() == 1 and answering.entry(0).action == under and answering.entry(0).from_line and answering.entry(0).cost == 2, "guarded: 盾下一剑 by the line, both hands")
	# Its read beat meets a blow on its shield since: 变招 into 盾下一剑.
	state.note_struck(false, false)
	var read: CombatNpcBeatPlan.Entry = plan.entry(1)
	state.note_struck(false, true)
	var revised: CombatNpcBeatPlan.Entry = npc.scheduler._revise_entry(npc.bindings[1], read, CombatRoundBeats.new(ENEMY, 2), npc.random, npc.bindings)
	_check(revised != read and revised.action == under and revised.from_line and revised.confirmed, "a read beat revised on the blow met on the shield: 盾下一剑 by the line")
	# Played in a real round: the NPC's settled first beat is 盾墙; the player's blow comes at it
	# (landed or missed) and the NPC wins 挡.
	for lethal: bool in [true, false]:
		var real: Fixtures.SchedulerFixture = _fixture(_modern())
		if lethal:
			_lethal(real)
		_learn(real.bindings[1], SHIELD)
		_npc_beats[ENEMY] = 2
		_advance(real, 1.0)
		var raised := CombatNpcBeatPlan.new(ENEMY)
		raised.append(CombatNpcBeatPlan.Entry.new(wall, CombatMoveTags.GUARD, 1, null, true))
		raised.append(CombatNpcBeatPlan.Entry.new(side, CombatMoveTags.QUICK, 1, null, false))
		real.scheduler._plans[ENEMY] = raised
		real.scheduler.choose_attack(_move_with(real, CombatMoveTags.QUICK).action_id, real.bindings)
		var fought: CombatSchedulerAdvanceResult = _advance(real, 1.0)
		var mine: Array[CombatSchedulerEvent] = _ordinary_of(fought, PLAYER)
		_check(not mine.is_empty() and (_base_outcome(mine[0]) == CombatAttackResult.Outcome.HIT) == lethal and real.scheduler.round_beats_of(ENEMY).earned == ([CombatSchoolSkeleton.EARN_OWN_GUARD_MET] as Array[StringName]), "%s: the player's blow at the NPC's raised 盾墙 won it 挡: %s" % ["landed" if lethal else "missed", real.scheduler.round_beats_of(ENEMY).earned])


## 鬼笠刀法's move named `name` (its full action ID).
static func _ghost(name: String) -> StringName:
	for move: CombatActionDefinition in GameContent.catalog().skill(GHOST).action_set().actions():
		if String(move.action_id).ends_with("/" + name):
			return move.action_id
	return &""


## The move an ordinary beat's event struck with, &"" none.
static func _struck_id(event: CombatSchedulerEvent) -> StringName:
	var move: CombatActionDefinition = null if event == null or event.resolution == null else CombatEncounterScheduler._struck_move(event.resolution)
	return &"" if move == null else move.action_id


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): a 鬼笠刀法 fighter may hold its blade (按刀): the
## beat strikes nothing and costs one hand, and the next round begins with one hand more (蓄) —
## one round only, never two, and no more than the round's cap of one (a second hold in a round
## is refused). Only a 蓄 school is offered it, never under 自动. An NPC of the school holds its
## first beat, then the round after opens with 一刀 by its line and the rest from 出鞘; its line
## is never revised in the round it held.
func _test_ghost_hat_xu() -> void:
	var draw: StringName = _ghost("ba-dao")
	var sweep: StringName = _ghost("heng-sao")
	var chop: StringName = _ghost("xia-pi")
	var sheathe: StringName = _ghost("na-dao")
	var step: StringName = _ghost("tui-bu")
	var one_cut: StringName = _ghost("yi-dao")
	var skill: SkillDefinition = GameContent.catalog().skill(GHOST)
	var skeleton: CombatSchoolSkeleton = skill.skeleton
	_check(skeleton != null and skeleton.earn == CombatSchoolSkeleton.EARN_HELD_BEAT and skeleton.holds() and skeleton.label() == "蓄" and skeleton.style_word == "按刀" and skeleton.style_line.begins_with("刀不急着出") and not skeleton.style_line.contains("拍") and not skeleton.tracks_close and skeleton.locks.is_empty() and skeleton.interrupts_tag.is_empty(), "鬼笠刀法's skeleton: 蓄 by a held blade, 按刀, no state, no lock")
	_check(skeleton.npc_when == CombatSchoolSkeleton.WHEN_OWN_HELD and skeleton.npc_do == one_cut and skeleton.npc_else_pool == ([draw, step] as Array[StringName]) and skeleton.line_spent_by_own_beat() and skeleton.line_reads_next_round(), "the line: 一刀 the round after a hold, else 拔刀 / 退步; read for the next round")
	_check(CombatSchoolSkeleton.EARN_HINTS.get(CombatSchoolSkeleton.EARN_HELD_BEAT, "") == "按刀一拍，下回合多 1 拍" and CombatSchoolSkeleton.EARN_LABELS.get(CombatSchoolSkeleton.EARN_HELD_BEAT, "") == "蓄", "the dashed slot's hint and the beat's word")
	_check(skill.groups == (["出鞘", "斩", "收"] as Array[String]), "鬼笠刀法's groups: 出鞘 / 斩 / 收: %s" % [skill.groups])
	var grouped: Dictionary[String, Array] = {}
	for move: CombatActionDefinition in skill.action_set().actions():
		grouped.get_or_add(move.group, []).append(move.action_id)
	_check(grouped.get("出鞘", []) == [draw, step] and grouped.get("斩", []) == [chop, one_cut] and grouped.get("收", []) == [sweep, sheathe] and not grouped.has(""), "出鞘 拔刀 退步, 斩 下劈 一刀, 收 横扫 纳刀: %s" % [grouped])
	var cut: CombatActionDefinition = null
	for move: CombatActionDefinition in skill.action_set().actions():
		if move.action_id == one_cut:
			cut = move
	_check(cut != null and cut.tag == CombatMoveTags.HEAVY and cut.damage_percent == 110, "一刀 stays a 重 of 110")
	for others: StringName in [FONXAN, LIUH, SPICY, SHIELD]:
		_check(not GameContent.catalog().skill(others).skeleton.holds(), "%s does not hold its blade" % others)
	_check(not skeleton.earns_on_opponent_attack(true, CombatMoveTags.GUARD) and not skeleton.earns_on_opponent_attack(false, &"") and not skeleton.earns_on_own_attack(true, true, true), "蓄 is won by no blow")
	var errors: Array[String] = []
	var bad := ContentRecordReader.new({"earn": "opponent_missed", "npc_if": {"when": "own_held", "do": "a"}}, "skeleton", errors)
	CombatSchoolSkeleton.from_record(bad, &"x", "x/", [&"x/a"] as Array[StringName])
	_check(not errors.is_empty(), "own_held on a school that does not hold is refused: %s" % errors)
	# The state: a hold is due the round after, gone the round after that.
	var tracker := CombatSkeletonState.new()
	tracker.note_hold()
	_check(tracker.held_round and not tracker.held_due, "a hold: held this round")
	tracker.new_round()
	_check(not tracker.held_round and tracker.held_due, "the next round: due")
	tracker.note_attack(sweep, CombatMoveTags.FEINT, false, false, false)
	_check(tracker.held_due, "a riposte is no beat of its own: still due")
	tracker.note_attack(one_cut, CombatMoveTags.HEAVY, true, false)
	_check(not tracker.held_due, "its own beat spends it")
	tracker.note_hold()
	tracker.new_round()
	tracker.new_round()
	_check(not tracker.held_round and not tracker.held_due, "never two rounds on")
	# The player holds: no blow, one hand; the next round three hands, the one after two.
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[0], GHOST)
	_advance(f, 1.0)
	_check(f.scheduler.hold_offered(f.bindings) and f.scheduler.hold_reason(f.bindings).is_empty(), "a 蓄 player is offered 按刀")
	_check(f.scheduler.hold_blade(f.bindings), "按刀 taken")
	var held: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	var mine: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(_ordinary_of(held, PLAYER).is_empty() and _notes(held, "按着不出") == 1 and mine.spent.size() == 1 and mine.spent[0] == CombatBeatRules.COST_HOLD and mine.remaining == 1 and mine.earned.is_empty(), "the held beat strikes nothing, costs a hand and wins nothing now: %s" % [mine.spent])
	_check(f.scheduler._skeleton_state(PLAYER).held_round and f.scheduler.hold_reason(f.bindings) == "已按刀" and not f.scheduler.hold_blade(f.bindings), "a second hold this round is refused (已按刀)")
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	_round(f)
	var preview: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(not f.scheduler.round_running() and preview.remaining == 3 and preview.earned == ([CombatSchoolSkeleton.EARN_HELD_BEAT] as Array[StringName]), "between rounds the round to come shows three hands: %d %s" % [preview.remaining, preview.earned])
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var next: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	mine = f.scheduler.round_beats_of(PLAYER)
	_check(mine.earned == ([CombatSchoolSkeleton.EARN_HELD_BEAT] as Array[StringName]) and mine.base == 2 and _notes(next, "抢得一拍（蓄）") == 1, "the next round begins with the hand (蓄): %s" % [mine.earned])
	# Hold again in it: the hand of this hold comes next round, still one (cap 1).
	f.scheduler.hold_blade(f.bindings)
	_advance(f, 1.0)
	var rest: CombatSchedulerAdvanceResult = _round(f)
	mine = f.scheduler.round_beats_of(PLAYER)
	_check(mine.spent.size() == 3 and mine.spent[1] == CombatBeatRules.COST_HOLD and mine.earned.size() == 1, "three hands, one of them held: %s" % [mine.spent])
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	_round(f)
	mine = f.scheduler.round_beats_of(PLAYER)
	_check(mine.earned.size() == 1 and mine.spent.size() == 3, "the round after a hold: one hand more, no more (cap 1): %s" % [mine.earned])
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	_round(f)
	mine = f.scheduler.round_beats_of(PLAYER)
	_check(mine.earned.is_empty() and mine.spent.size() == 2, "the round after that: two hands — the hand never carries two rounds: %s" % [mine.spent])
	_check(rest != null, "rounds ran")
	# Not offered: another school, or under 自动.
	var other: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(other.bindings[0], SHIELD)
	_advance(other, 1.0)
	_check(not other.scheduler.hold_offered(other.bindings) and not other.scheduler.hold_blade(other.bindings), "another school is not offered 按刀")
	var auto: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(auto.bindings[0], GHOST)
	BattlePace.manual_turns = false
	_check(not auto.scheduler.hold_offered(auto.bindings), "nor under 自动")
	BattlePace.manual_turns = true
	# An NPC of one hand: it stands a whole round with its blade held, then 一刀 with two.
	var npc: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(npc.bindings[1], GHOST)
	_advance(npc, 1.0)
	var plan: CombatNpcBeatPlan = npc.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 1 and plan.entry(0).is_hold() and plan.tags() == ([CombatBeatRules.COST_HOLD] as Array[StringName]) and npc.scheduler.next_move(ENEMY, npc.bindings) == null, "one hand, nothing held yet: it plans to hold its blade")
	npc.scheduler.choose_attack(_move_with(npc, CombatMoveTags.QUICK).action_id, npc.bindings)
	var stood: CombatSchedulerAdvanceResult = _round(npc)
	_check(_ordinary_of(stood, ENEMY).is_empty() and _notes(stood, "按着不出") == 1 and npc.scheduler.round_beats_of(ENEMY).spent == ([CombatBeatRules.COST_HOLD] as Array[StringName]), "it stood the round with its blade held")
	plan = npc.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 1 and plan.entry(0).action == one_cut and plan.entry(0).from_line and plan.entry(0).cost == 2, "its next round: 一刀 by the line, both hands of it")
	var coming: CombatRoundBeats = npc.scheduler.beats_now(ENEMY, npc.bindings)
	_check(coming != null and coming.remaining == 2 and coming.earned == ([CombatSchoolSkeleton.EARN_HELD_BEAT] as Array[StringName]), "between rounds its hands show the held one: 2")
	npc.scheduler.choose_attack(_move_with(npc, CombatMoveTags.QUICK).action_id, npc.bindings)
	var struck: CombatSchedulerAdvanceResult = _round(npc)
	var theirs: Array[CombatSchedulerEvent] = _ordinary_of(struck, ENEMY)
	_check(npc.scheduler.round_beats_of(ENEMY).earned == ([CombatSchoolSkeleton.EARN_HELD_BEAT] as Array[StringName]) and theirs.size() == 1 and _struck_id(theirs[0]) == one_cut, "the round after: one hand won (蓄) and 一刀 struck: %s" % [npc.scheduler.round_beats_of(ENEMY).spent])
	plan = npc.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 1 and plan.entry(0).is_hold(), "and then it holds again")
	# A round whose held hand it waited out (held_due still set as the next is drawn): the next
	# round brings no hand, so it holds again, no 一刀 planned on a hand that will not come.
	var waited: CombatSkeletonState = npc.scheduler._skeleton_state(ENEMY)
	waited.held_round = false
	waited.held_due = true
	npc.scheduler._draw_plan(npc.bindings[1], npc.random, npc.bindings)
	plan = npc.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 1 and plan.entry(0).is_hold(), "a held hand waited out: the next round holds again, no 一刀 on a hand that will not come")
	# No plan at all (the fight opened before it was fighting): its first beat still holds.
	var bare: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(bare.bindings[1], GHOST)
	_advance(bare, 1.0)
	bare.scheduler._plans.erase(ENEMY)
	bare.scheduler.choose_attack(_move_with(bare, CombatMoveTags.QUICK).action_id, bare.bindings)
	var unplanned: CombatSchedulerAdvanceResult = _round(bare)
	_check(_ordinary_of(unplanned, ENEMY).is_empty() and bare.scheduler.round_beats_of(ENEMY).spent == ([CombatBeatRules.COST_HOLD] as Array[StringName]), "no plan drawn: its first beat holds all the same: %s" % [bare.scheduler.round_beats_of(ENEMY).spent])
	plan = bare.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 1 and plan.entry(0).action == one_cut, "and the round after is 一刀")
	# An NPC of two hands: hold + 出鞘, then 一刀 + 出鞘 with three.
	var pair: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(pair.bindings[1], GHOST)
	_npc_beats[ENEMY] = 2
	_advance(pair, 1.0)
	plan = pair.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 2 and plan.entry(0).is_hold() and [draw, step].has(plan.entry(1).action) and not plan.entry(1).confirmed, "two hands: hold, then one from 出鞘")
	# Its read beat is not turned into 一刀 by the hold of this round (the line is next round's).
	var read: CombatNpcBeatPlan.Entry = plan.entry(1)
	pair.scheduler._skeleton_state(ENEMY).note_hold()
	var kept: CombatNpcBeatPlan.Entry = pair.scheduler._revise_entry(pair.bindings[1], read, CombatRoundBeats.new(ENEMY, 2), pair.random, pair.bindings)
	_check(kept == read, "its read beat stays as drawn in the round it held")
	pair.scheduler._skeleton_state(ENEMY).held_round = false
	pair.scheduler.choose_attack(_move_with(pair, CombatMoveTags.QUICK).action_id, pair.bindings)
	_round(pair)
	plan = pair.scheduler.beat_plan(ENEMY)
	_check(plan != null and plan.size() == 2 and plan.entry(0).action == one_cut and plan.entry(0).from_line and [draw, step].has(plan.entry(1).action), "after the hold: 一刀 and one from 出鞘, three hands planned")
	pair.scheduler.choose_attack(_move_with(pair, CombatMoveTags.QUICK).action_id, pair.bindings)
	var three: CombatSchedulerAdvanceResult = _round(pair)
	var blows: Array[CombatSchedulerEvent] = _ordinary_of(three, ENEMY)
	_check(blows.size() == 2 and _struck_id(blows[0]) == one_cut and [draw, step].has(_struck_id(blows[1])) and pair.scheduler.round_beats_of(ENEMY).spent.size() == 2 and pair.scheduler.round_beats_of(ENEMY).remaining == 0, "the round after: 一刀 then a 出鞘 cut, three hands spent: %s" % [pair.scheduler.round_beats_of(ENEMY).spent])


## The settled first beat of an NPC's plan never changes after it is shown, whatever the
## player does before it comes.
func _test_settled_beat_holds() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[1], FONXAN)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	var plan: CombatNpcBeatPlan = f.scheduler.beat_plan(ENEMY)
	var shown: StringName = plan.first().action
	_check(not plan.first().from_line and not plan.first().is_perform(), "nothing happened yet: its first beat is a drawn move, %s" % shown)
	# The player's 重 misses on the first beat: the line's `when` now holds, but the shown
	# beat is settled; only its read beat may change.
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	var theirs: Array[CombatSchedulerEvent] = _ordinary_of(round, ENEMY)
	_check(not theirs.is_empty() and theirs[0].resolution.forward_result != null and theirs[0].resolution.forward_result.selected_action_id == shown, "its first beat is the move shown, not 封")
	var next: CombatNpcBeatPlan = f.scheduler.beat_plan(ENEMY)
	_check(next != null and not next.is_empty() and next.first().from_line and next.first().confirmed and [COUNTER, QUICK_SWORD].has(next.first().action), "the round after, the line's beat (封, or 峰回路转 while 封 rests) is its settled first: %s" % (next.first().action if next != null and not next.is_empty() else &"-"))


## 战斗拍数 B: point one, resolve one. The player's order is one beat: it and the enemy's
## first beat resolve, then the round waits on the player's next beat (WAITING_FOR_PLAYER,
## the round running, the clock still); the next order goes on from there at once; a 重
## costing more than is left is 拍不够 and refused; the round closes when every beat is
## spent and the next waits afresh. 自动 fills the rest in; 经典 is one order, one round.
func _test_point_one_resolve_one() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	_check(_advance(f, 1.0).outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER and not f.scheduler.round_running(), "the fight waits for the first order, no round running")
	var preview: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(preview != null and preview.base == 2 and preview.remaining == 2 and preview.spent.is_empty(), "between rounds the beats to come: 2 of 2")
	_check(f.scheduler.unaffordable_moves(f.bindings).is_empty() and f.scheduler.unaffordable_move_reason(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings).is_empty(), "with two beats a 重 is affordable")
	var cycle: int = f.scheduler.logical_cycle
	_check(f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings), "the first order")
	var first: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(first.outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER and first.cycles_processed == 1 and f.scheduler.round_running(), "the round began (one cycle) and waits mid-way: %d" % first.outcome)
	_check(_beat_actors(first) == ([PLAYER, ENEMY] as Array[StringName]), "the player's beat, then the enemy's first, then the wait: %s" % str(_beat_actors(first)))
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.player_choice().is_empty(), "waiting on the player's second beat, the order spent")
	var mine: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(mine.remaining == 1 and mine.spent == ([CombatMoveTags.QUICK] as Array[StringName]) and mine == f.scheduler.round_beats_of(PLAYER), "one beat left, the 快 spent: the round running's beats")
	_check(f.scheduler.beats_now(ENEMY, f.bindings).remaining == 1, "the enemy has its second beat still")
	var heavy: CombatActionDefinition = _move_with(f, CombatMoveTags.HEAVY)
	_check(f.scheduler.unaffordable_move_reason(heavy.action_id, f.bindings) == "拍不够" and f.scheduler.unaffordable_moves(f.bindings).has(heavy.action_id) and not f.scheduler.choose_attack(heavy.action_id, f.bindings), "a 重 (2) with one beat left: 拍不够, refused")
	_check(f.scheduler.unaffordable_action_reason(&"perform/qa", f.bindings) == "拍不够" and f.scheduler.unaffordable_action_reason(CombatBeatRules.COST_EXERT, f.bindings).is_empty() and f.scheduler.unaffordable_action_reason(&"", f.bindings).is_empty(), "an order of 2 is 拍不够 too; one of 1 is not; one of nothing never")
	var held: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(held.outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER and held.events().is_empty() and f.scheduler.logical_cycle == cycle + 1, "time does not move while it waits")
	var feint: CombatActionDefinition = _move_with(f, CombatMoveTags.QUICK)
	_check(feint != null and f.scheduler.choose_attack(feint.action_id, f.bindings) and not f.scheduler.waiting_for_player(f.bindings), "the second order, taken at once")
	var rest: CombatSchedulerAdvanceResult = _advance(f, 0.0)
	_check(rest.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _beat_actors(rest) == ([PLAYER, ENEMY] as Array[StringName]) and not f.scheduler.round_running(), "the round goes on without the clock: the player's second beat, the enemy's second, the round done: %s" % str(_beat_actors(rest)))
	var ordered: CombatSingleAttackExecutionResult = _ordinary_of(rest, PLAYER)[0].resolution.forward_result
	_check(ordered != null and ordered.selected_action_id == feint.action_id and not ordered.action_selection_result.random_attempted, "the second beat is the move ordered, no draw")
	_check(f.scheduler.round_beats_of(PLAYER).spent == ([CombatMoveTags.QUICK, CombatMoveTags.QUICK] as Array[StringName]) and f.scheduler.round_beats_of(PLAYER).remaining == 0, "the round's beats: 快 then 快")
	_check(f.scheduler.logical_cycle == cycle + 1 and f.scheduler.waiting_for_player(f.bindings) and f.scheduler.beats_now(PLAYER, f.bindings).remaining == 2, "one cycle for the whole round; the next waits afresh with two beats")
	# A 重 as the first order spends the round in one: no mid-way wait.
	_check(f.scheduler.choose_attack(heavy.action_id, f.bindings), "a 重 ordered with two beats")
	var whole: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(whole.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(whole, PLAYER).size() == 1 and not f.scheduler.round_running(), "the 重 took both beats: the round ran through")
	# 自动 mid-way: the rest is drawn (包 A's rule), the show need not wait.
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	_check(_advance(f, 1.0).outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER, "waits mid-way again")
	BattlePace.manual_turns = false
	var auto: CombatSchedulerAdvanceResult = _advance(f, 0.0)
	BattlePace.manual_turns = true
	_check(auto.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(auto, PLAYER).size() == 1 and _ordinary_of(auto, PLAYER)[0].resolution.forward_result.action_selection_result.selected_action.tag != CombatMoveTags.HEAVY and not f.scheduler.round_running(), "改为自动 mid-way: the second beat drawn from what one beat affords, the round done")
	_check(f.scheduler.waiting_for_player(f.bindings), "back on 手动 the next round waits")
	# 经典: one order, one round, never a wait mid-way.
	var es2: Fixtures.SchedulerFixture = _fixture(CombatBeatRules.classic())
	_advance(es2, 1.0)
	es2.scheduler.choose_attack(_move_with(es2, CombatMoveTags.QUICK).action_id, es2.bindings)
	var classic: CombatSchedulerAdvanceResult = _advance(es2, 1.0)
	_check(classic.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and not es2.scheduler.round_running() and es2.scheduler.beats_now(PLAYER, es2.bindings) == es2.scheduler.round_beats_of(PLAYER), "经典: the order's round ran whole; beats_now is the round that ran")
	_check(not es2.scheduler.yield_round(es2.bindings) and es2.scheduler.unaffordable_moves(es2.bindings).is_empty(), "经典 has no 收势 and nothing 拍不够")


## 收势: mid-way the beats left are given up (struck, not spent) and the enemies go on;
## between rounds the whole round; a beat won after it (封山's 隙) still comes to the player.
func _test_yield() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	_advance(f, 1.0)
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.yield_round(f.bindings) and not f.scheduler.waiting_for_player(f.bindings), "收势 mid-way: no longer waiting")
	var rest: CombatSchedulerAdvanceResult = _advance(f, 0.0)
	_check(_beat_actors(rest) == ([ENEMY] as Array[StringName]) and not f.scheduler.round_running(), "the enemy's second beat alone, the round done: %s" % str(_beat_actors(rest)))
	var mine: CombatRoundBeats = f.scheduler.round_beats_of(PLAYER)
	_check(mine.spent == ([CombatMoveTags.QUICK] as Array[StringName]) and mine.yielded == 1 and mine.remaining == 0, "the 快 spent, one beat given up")
	# Between rounds: the round runs without the player's beats.
	_check(f.scheduler.waiting_for_player(f.bindings) and f.scheduler.yield_round(f.bindings), "收势 between rounds")
	_check(f.scheduler.beats_now(PLAYER, f.bindings).yielded == 2 and f.scheduler.beats_now(PLAYER, f.bindings).remaining == 0, "the preview shows the round given up")
	_check(f.scheduler.unaffordable_move_reason(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings) == "已收势", "the moves say 已收势 until the round plays")
	var passed: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(passed.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(passed, PLAYER).is_empty() and _ordinary_of(passed, ENEMY).size() == 2 and f.scheduler.round_beats_of(PLAYER).yielded == 2, "the enemy's two beats, none of the player's")
	# 封山 waits for 隙: 收势, the enemy misses, the won beat comes and waits for the order.
	var sword: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(sword.bindings[0], FONXAN)
	_npc_beats[ENEMY] = 2
	_advance(sword, 1.0)
	sword.scheduler.yield_round(sword.bindings)
	var baited: CombatSchedulerAdvanceResult = _advance(sword, 1.0)
	_check(baited.outcome == CombatSchedulerAdvanceResult.Outcome.WAITING_FOR_PLAYER and sword.scheduler.round_running() and _notes(baited, "抢得一拍（隙）") == 1, "the enemy's miss won 隙 after 收势: the won beat waits for the order")
	var won: CombatRoundBeats = sword.scheduler.beats_now(PLAYER, sword.bindings)
	_check(won.yielded == 2 and won.earned.size() == 1 and won.remaining == 1, "two given up, one won, one to spend")
	sword.scheduler.choose_attack(_move_with(sword, CombatMoveTags.QUICK).action_id, sword.bindings)
	var struck: CombatSchedulerAdvanceResult = _advance(sword, 0.0)
	_check(_ordinary_of(struck, PLAYER).size() == 1 and not sword.scheduler.round_running() and sword.scheduler.round_beats_of(PLAYER).spent == ([CombatMoveTags.QUICK] as Array[StringName]), "the won beat struck with the 快; the round done")


## An order outside the moves costs its beats: a perform queued between rounds is charged
## to the round it opens (2 here: the player's beats gone), a stance changed likewise; a
## perform mid-way comes off the round running.
func _test_orders_cost_beats() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	f.scheduler.note_stance_change(f.bindings)
	var preview: CombatRoundBeats = f.scheduler.beats_now(PLAYER, f.bindings)
	_check(preview.spent == ([CombatBeatRules.COST_STANCE] as Array[StringName]) and preview.remaining == 1, "a stance changed between rounds: one beat of the round to come")
	_check(f.scheduler.unaffordable_move_reason(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings) == "拍不够", "so a 重 cannot be ordered")
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(round.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(round, PLAYER).size() == 1 and f.scheduler.round_beats_of(PLAYER).spent == ([CombatBeatRules.COST_STANCE, CombatMoveTags.QUICK] as Array[StringName]), "the round: the stance's beat, the 快, done")
	# A perform queued between rounds (perform/qa costs 2): the round opens on it and the
	# player's beats are gone; the enemy acts.
	_check(f.scheduler.player_tactics().submit(CombatTacticalRequest.new(&"qa-1", ID, PLAYER, &"perform.qa", CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted(), "the perform queued")
	f.scheduler.open_round()
	var spent: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(spent.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(spent, PLAYER).is_empty() and _ordinary_of(spent, ENEMY).size() == 2, "the perform took both beats: the enemy's round alone: %s" % str(_beat_actors(spent)))
	_check(f.scheduler.round_beats_of(PLAYER).spent == ([&"perform/qa"] as Array[StringName]) and f.scheduler.round_beats_of(PLAYER).remaining == 0, "charged as perform/qa")
	# Mid-way (a fresh fight: the perform above still cools down): a 快, then a perform of 2
	# with one beat left takes the rest (no debt).
	var g: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	_advance(g, 1.0)
	g.scheduler.choose_attack(_move_with(g, CombatMoveTags.QUICK).action_id, g.bindings)
	_advance(g, 1.0)
	_check(g.scheduler.player_tactics().submit(CombatTacticalRequest.new(&"qa-2", ID, PLAYER, &"perform.qa", CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, g.bindings).accepted() and not g.scheduler.waiting_for_player(g.bindings), "queued mid-way: not waiting (the boundary runs it)")
	var after: CombatSchedulerAdvanceResult = _advance(g, 0.0)
	_check(after.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(after, PLAYER).is_empty() and not g.scheduler.round_running() and g.scheduler.round_beats_of(PLAYER).spent == ([CombatMoveTags.QUICK, &"perform/qa"] as Array[StringName]), "the perform ran and took the beat left; the round done: %s" % str(g.scheduler.round_beats_of(PLAYER).spent))
	_check(CombatEncounterScheduler.cost_key_of(CombatTacticalRequest.Category.INTERNAL_FORCE, &"exert.recover") == CombatBeatRules.COST_EXERT and CombatEncounterScheduler.cost_key_of(CombatTacticalRequest.Category.TACTICAL_DEFENSE, CombatSurrenderTacticalPolicy.ACTION_ID).is_empty() and CombatEncounterScheduler.cost_key_of(CombatTacticalRequest.Category.FLEE, CombatFleeTacticalPolicy.ACTION_ID) == CombatBeatRules.COST_FLEE and CombatEncounterScheduler.cost_key_of(CombatTacticalRequest.Category.MARTIAL_SPECIAL, &"perform.counterattack") == COUNTER, "the keys: exert, nothing for 投降, flee, perform/<id>")


## 战斗拍数 C (DECISIONS「战斗拍数 C」): a perform's own busy counts into the beats it cost —
## the beats paid count the busy down, so it loses max(cost, busy) beats, never the sum: the
## player's perform of 2 leaving busy 3 keeps busy 1 (paid by the next round's first beat);
## the NPC's 封 as a beat (2) leaves no busy at all (counterattack.c's 1). ES2's busy by
## rounds keeps the busy whole.
func _test_special_busy_in_cost() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	_check(f.scheduler.player_tactics().submit(CombatTacticalRequest.new(&"busy-1", ID, PLAYER, &"perform.busyqa", CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, f.bindings).accepted(), "the busy perform queued")
	f.scheduler.open_round()
	var spent: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	_check(spent.outcome == CombatSchedulerAdvanceResult.Outcome.ADVANCED and _ordinary_of(spent, PLAYER).is_empty() and f.scheduler.round_beats_of(PLAYER).spent == ([&"perform/busyqa"] as Array[StringName]), "it ran and took the round's two beats")
	_check(f.bindings[0].busy.busy_value == 1, "its busy 3 less the 2 beats paid: 1 left (%d)" % f.bindings[0].busy.busy_value)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var next: Array[CombatSchedulerEvent] = _ordinary_of(_round(f), PLAYER)
	_check(next.size() == 2 and next[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and next[1].resolution.outcome != CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and not f.bindings[0].busy.is_busy(), "the next round: its first beat pays the busy left, the second acts — three beats lost in all, max(2, 3)")
	# The NPC's 封 as a beat: counterattack.c's own busy 1 goes with the two beats it cost.
	var g: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(g.bindings[1], FONXAN)
	_npc_beats[ENEMY] = 2
	_advance(g, 1.0)
	g.scheduler.choose_attack(_move_with(g, CombatMoveTags.HEAVY).action_id, g.bindings)
	var round: CombatSchedulerAdvanceResult = _round(g)
	var ran: bool = round.events().any(func(event: CombatSchedulerEvent) -> bool: return event.actor_id == ENEMY and event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null and event.chat.special_label() == "「封」字诀")
	_check(ran and g.scheduler.round_beats_of(ENEMY).spent.back() == COUNTER and not g.bindings[1].busy.is_busy(), "封 as its beat: its own busy 1 counted into the 2 it cost, none left")
	# ES2's busy by rounds: nothing of this.
	var es2: Fixtures.SchedulerFixture = _fixture(_modern(true, 1, false))
	_npc_beats[ENEMY] = 2
	_advance(es2, 1.0)
	es2.scheduler.player_tactics().submit(CombatTacticalRequest.new(&"busy-2", ID, PLAYER, &"perform.busyqa", CombatTacticalRequest.Category.MARTIAL_SPECIAL), true, ID, es2.bindings)
	es2.scheduler.open_round()
	_advance(es2, 1.0)
	_check(es2.bindings[0].busy.busy_value == 3, "busy by rounds: the busy stays whole (%d)" % es2.bindings[0].busy.busy_value)


## 战斗拍数 C: an NPC's chat() special costs its beats as the player's orders do — off the
## round running while it has beats left, else off its next round; a perform's own busy counts
## into them; a surrender costs nothing.
func _test_npc_special_costs() -> void:
	_check(CombatEncounterScheduler.npc_special_key(NpcSpecialAction.new(NpcSpecialAction.Kind.PERFORM, &"sword", &"counterattack")) == COUNTER and CombatEncounterScheduler.npc_special_key(NpcSpecialAction.new(NpcSpecialAction.Kind.CAST, &"", &"bolt")) == CombatBeatRules.COST_CAST and CombatEncounterScheduler.npc_special_key(NpcSpecialAction.new(NpcSpecialAction.Kind.EXERT, &"", &"recover")) == CombatBeatRules.COST_EXERT and CombatEncounterScheduler.npc_special_key(NpcSpecialAction.new()).is_empty(), "the keys: perform/<id>, cast, exert, nothing for a surrender")
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	# Between rounds (its chat() ran after its last beat): charged to its next round; the
	# busy 封 leaves it (1) goes with the beats.
	f.bindings[1].busy.start_busy(1)
	f.scheduler._charge_npc_special(f.bindings[1], NpcSpecialAction.new(NpcSpecialAction.Kind.PERFORM, &"sword", &"counterattack"))
	_check(not f.bindings[1].busy.is_busy(), "its own busy 1 counted into the 2 beats")
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	_check(_ordinary_of(round, ENEMY).is_empty() and f.scheduler.round_beats_of(ENEMY).spent == ([COUNTER] as Array[StringName]) and _ordinary_of(round, PLAYER).size() == 2, "the next round: 封 took its two beats, the player's round alone: %s" % str(_beat_actors(round)))
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var after: CombatSchedulerAdvanceResult = _round(f)
	_check(_ordinary_of(after, ENEMY).size() == 2, "the round after: its beats are its own again")
	# A cast between rounds (cost 1): one beat of its next round.
	f.scheduler._charge_npc_special(f.bindings[1], NpcSpecialAction.new(NpcSpecialAction.Kind.CAST, &"", &"bolt"))
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var cast: CombatSchedulerAdvanceResult = _round(f)
	_check(_ordinary_of(cast, ENEMY).size() == 1 and f.scheduler.round_beats_of(ENEMY).spent[0] == CombatBeatRules.COST_CAST, "a cast: one beat of the round to come: %s" % str(f.scheduler.round_beats_of(ENEMY).spent))
	# ES2's one beat: no charge.
	var es2: Fixtures.SchedulerFixture = _fixture(CombatBeatRules.classic())
	_advance(es2, 1.0)
	es2.scheduler._charge_npc_special(es2.bindings[1], NpcSpecialAction.new(NpcSpecialAction.Kind.PERFORM, &"sword", &"counterattack"))
	es2.scheduler.choose_attack(_move_with(es2, CombatMoveTags.QUICK).action_id, es2.bindings)
	_check(_ordinary_of(_round(es2), ENEMY).size() == 1, "经典: the special is a command, the beat is its own")


## The battle panel asks through one CombatEncounterRead a frame (the bindings, the player's
## moves, their beats and their school read once): it answers what the scheduler answers move
## by move, with a lock in force, with a beat already spent, and in ES2's one beat.
func _test_one_read() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern())
	_learn(f.bindings[0], LIUH)
	_learn(f.bindings[1], LIUH)
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	_check(_read_matches(f, "apart") and CombatEncounterRead.new(f.scheduler, f.bindings).locked_moves().get(HEAVY_FIST, "") == "够不着", "one read, a lock in force: 荒山虎吟 够不着, as move by move")
	f.scheduler.note_stance_change(f.bindings)
	var short: Dictionary[StringName, String] = CombatEncounterRead.new(f.scheduler, f.bindings).unaffordable_moves()
	_check(_read_matches(f, "a beat spent") and short.get(HEAVY_FIST, "") == "拍不够" and not short.has(QUICK_FIST), "one read, a beat spent on the stance: the 重 拍不够, the 快 not: %s" % str(short))
	f.scheduler.choose_attack(QUICK_FIST, f.bindings)
	_advance(f, 1.0)
	_check(_read_matches(f, "mid-round"), "one read with the round running")
	var classic: Fixtures.SchedulerFixture = _fixture(CombatBeatRules.classic())
	_learn(classic.bindings[0], LIUH)
	_advance(classic, 1.0)
	var es2 := CombatEncounterRead.new(classic.scheduler, classic.bindings)
	_check(_read_matches(classic, "one beat") and es2.locked_moves().is_empty() and es2.unaffordable_moves().is_empty() and es2.skeleton(PLAYER) == null, "ES2's one beat: nothing locked, nothing short, no skeleton")
	var none := CombatEncounterRead.new()
	_check(none.bindings().is_empty() and none.player_moves().is_empty() and none.locked_moves().is_empty() and none.unaffordable_moves().is_empty() and none.move_cost(null) == 1 and none.beats_now(PLAYER) == null and none.next_move(ENEMY) == null and none.skeleton(PLAYER) == null, "without a fight: nothing, and a move costs 1")


## Whether a read of `f` answers what the scheduler's own queries answer, one by one.
func _read_matches(f: Fixtures.SchedulerFixture, label: String) -> bool:
	var read := CombatEncounterRead.new(f.scheduler, f.bindings)
	var moves: Array[CombatActionDefinition] = f.scheduler.player_moves(f.bindings)
	# The action set is built afresh for each asking: the same moves by ID, and the read's own
	# kept (the very array) for its later questions.
	var same: bool = _ids(read.player_moves()) == _ids(moves) and is_same(read.player_moves(), read.player_moves()) and not moves.is_empty()
	var locked: Dictionary[StringName, String] = {}
	var short: Dictionary[StringName, String] = {}
	for move: CombatActionDefinition in moves:
		var lock: String = f.scheduler.locked_move_reason(move.action_id, f.bindings)
		if not lock.is_empty():
			locked[move.action_id] = lock
		var reason: String = f.scheduler.unaffordable_move_reason(move.action_id, f.bindings)
		if not reason.is_empty():
			short[move.action_id] = reason
		same = same and read.move_cost(move) == f.scheduler.beat_rules().cost_of_tag(move.tag)
	same = same and read.locked_moves() == locked and f.scheduler.locked_moves(f.bindings) == locked
	same = same and read.unaffordable_moves() == short and f.scheduler.unaffordable_moves(f.bindings) == short
	for id: StringName in [PLAYER, ENEMY]:
		var mine: CombatRoundBeats = read.beats_now(id)
		var theirs: CombatRoundBeats = f.scheduler.beats_now(id, f.bindings)
		same = same and (mine == null) == (theirs == null) and (mine == null or (mine.remaining == theirs.remaining and mine.spent == theirs.spent))
		same = same and read.skeleton(id) == f.scheduler.school_skeleton(id, f.bindings)
	var coming: CombatActionDefinition = read.next_move(ENEMY)
	var asked: CombatActionDefinition = f.scheduler.next_move(ENEMY, f.bindings)
	same = same and (coming == null) == (asked == null) and (coming == null or coming.action_id == asked.action_id)
	if not same:
		_failures.append("the read differs from the queries (%s): locked %s / %s, short %s / %s" % [label, str(read.locked_moves()), str(locked), str(read.unaffordable_moves()), str(short)])
	return same


static func _ids(moves: Array[CombatActionDefinition]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for move: CombatActionDefinition in moves:
		ids.append(move.action_id)
	return ids


func _check(ok: bool, label: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append("combat beats: " + label)


## A fight to the death (kill_ob() both ways): a landed blow does not end a friendly fight.
func _lethal(f: Fixtures.SchedulerFixture) -> Fixtures.SchedulerFixture:
	f.random = TopRandom.new()
	f.bindings[0].relationship.mark_lethal_target(ENEMY)
	f.bindings[1].relationship.mark_lethal_target(PLAYER)
	return f


func _base_outcome(event: CombatSchedulerEvent) -> int:
	var forward: CombatSingleAttackExecutionResult = event.resolution.forward_result
	if forward == null or forward.ordinary_attack_result == null or not forward.ordinary_attack_result.has_base_result:
		return -1
	return forward.ordinary_attack_result.base_result.outcome


## 战斗拍数 E (DECISIONS「战斗拍数 E · 重招」): a 重 that lands throws its victim off balance —
## their nearest beat is lost (this round's, or the next round's first when none is left), one
## already busy keeps their busy; at 0 (and in ES2's one beat) nothing.
func _test_heavy_stagger() -> void:
	var f: Fixtures.SchedulerFixture = _lethal(_fixture(_modern().with_heavy(1, 30)))
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings)
	var round: CombatSchedulerAdvanceResult = _round(f)
	var mine: Array[CombatSchedulerEvent] = _ordinary_of(round, PLAYER)
	var theirs: Array[CombatSchedulerEvent] = _ordinary_of(round, ENEMY)
	_check(mine.size() == 1 and _base_outcome(mine[0]) == CombatAttackResult.Outcome.HIT, "the player's 重 landed on the top draws")
	_check(_notes(round, "失衡") == 1, "the log says the enemy lost its balance")
	_check(theirs.size() == 1 and theirs[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and not f.bindings[1].busy.is_busy(), "the enemy's one beat this round was lost to it, the busy spent: %s %s busy %d life %d kee %d/%d out %d kinds %s" % [str(_beat_actors(round)), str(theirs.map(func(e: CombatSchedulerEvent) -> int: return e.resolution.outcome)), f.bindings[1].busy.busy_value, f.bindings[1].life_status, f.bindings[1].state.vitality.current, f.bindings[1].state.vitality.maximum, round.outcome, str(round.events().map(func(e: CombatSchedulerEvent) -> String: return "%d:%s:%d" % [e.kind, e.actor_id, e.skip_reason]))])
	_check(f.scheduler.round_beats_of(ENEMY).spent == ([CombatEncounterScheduler.SPENT_BUSY] as Array[StringName]), "spent on busy")
	# A 快 landing throws nobody.
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	var quick: CombatSchedulerAdvanceResult = _round(f)
	_check(_notes(quick, "失衡") == 0 and _ordinary_of(quick, ENEMY).any(func(event: CombatSchedulerEvent) -> bool: return event.resolution.outcome != CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED), "a 快 that lands: the enemy keeps its beat")
	# Two beats against the player's 重: the first is lost, the second acts.
	var boss: Fixtures.SchedulerFixture = _lethal(_fixture(_modern().with_heavy(1, 30)))
	_npc_beats[ENEMY] = 2
	_advance(boss, 1.0)
	boss.scheduler.choose_attack(_move_with(boss, CombatMoveTags.HEAVY).action_id, boss.bindings)
	var two: Array[CombatSchedulerEvent] = _ordinary_of(_round(boss), ENEMY)
	_check(two.size() == 2 and two[0].resolution.outcome == CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED and two[1].resolution.outcome != CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED, "a 头目 of two beats loses the first, acts on the second")
	# Already busy: the busy stands, not stretched or cut.
	var busy: Fixtures.SchedulerFixture = _lethal(_fixture(_modern().with_heavy(1, 30)))
	_npc_beats[ENEMY] = 2
	busy.bindings[1].busy.start_busy(3)
	_advance(busy, 1.0)
	busy.scheduler.choose_attack(_move_with(busy, CombatMoveTags.HEAVY).action_id, busy.bindings)
	var held: CombatSchedulerAdvanceResult = _round(busy)
	_check(_notes(held, "失衡") == 0 and busy.bindings[1].busy.busy_value == 1, "one already busy keeps their busy (3 − 2 beats = 1)")
	# The knob at 0: the 重 lands, the enemy keeps its beat.
	var off: Fixtures.SchedulerFixture = _lethal(_fixture(_modern()))
	_advance(off, 1.0)
	off.scheduler.choose_attack(_move_with(off, CombatMoveTags.HEAVY).action_id, off.bindings)
	var kept: CombatSchedulerAdvanceResult = _round(off)
	_check(_notes(kept, "失衡") == 0 and _ordinary_of(kept, ENEMY).size() == 1 and _ordinary_of(kept, ENEMY)[0].resolution.outcome != CombatSliceOpportunityResult.Outcome.BUSY_ADVANCED, "stagger_beats 0: nothing lost")
	# ES2's one beat: never, whatever the knob.
	var es2: Fixtures.SchedulerFixture = _lethal(_fixture(CombatBeatRules.classic().with_heavy(1, 30)))
	_advance(es2, 1.0)
	es2.scheduler.choose_attack(_move_with(es2, CombatMoveTags.HEAVY).action_id, es2.bindings)
	_check(_notes(_round(es2), "失衡") == 0 and not es2.bindings[1].busy.is_busy(), "one beat a round: no 失衡")


## 战斗拍数 E: a 重 dodged leaves the striker open (露空) — the next blow at them finds their
## dodge exposed_percent lower — and the blow uses it up.
func _test_heavy_exposed() -> void:
	var dodge_at: Array[int] = []
	for exposed: int in [30, 0]:
		var f: Fixtures.SchedulerFixture = _fixture(_modern().with_heavy(1, exposed))
		_advance(f, 1.0)
		f.scheduler.choose_attack(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings)
		var first: CombatSchedulerAdvanceResult = _advance(f, 1.0)
		var mine: Array[CombatSchedulerEvent] = _ordinary_of(first, PLAYER)
		_check(mine.size() == 1 and _base_outcome(mine[0]) == CombatAttackResult.Outcome.DODGE, "the player's 重 was dodged on the zero draws (%d)" % exposed)
		_check(_notes(first, "露出了破绽") == (1 if exposed > 0 else 0), "露空 %d: said so only with the knob" % exposed)
		var theirs: Array[CombatSchedulerEvent] = _ordinary_of(first, ENEMY)
		if theirs.is_empty():
			theirs = _ordinary_of(_round(f), ENEMY)
		var forward: CombatSingleAttackExecutionResult = null if theirs.is_empty() else theirs[0].resolution.forward_result
		dodge_at.append(-1 if forward == null or forward.ordinary_attack_result == null or not forward.ordinary_attack_result.has_base_result else forward.ordinary_attack_result.base_result.calculation.dodge_power)
		_check(not f.scheduler.exposed(PLAYER), "the enemy's blow used the opening up (%d)" % exposed)
	_check(dodge_at.size() == 2 and dodge_at[1] > 0 and dodge_at[0] < dodge_at[1], "the player's dodge against that blow: %s (open, then not)" % str(dodge_at))


func _test_afterimage() -> void:
	var f: Fixtures.SchedulerFixture = _lethal(_fixture(_modern().with_heavy(1, 30)))
	_advance(f, 1.0)
	var report := SpecialReport.new(ENEMY)
	report.shadow_beats = 2
	f.scheduler._open_by(report)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings)
	var first: CombatSchedulerAdvanceResult = _advance(f, 1.0)
	var mine: Array[CombatSchedulerEvent] = _ordinary_of(first, PLAYER)
	_check(mine.size() == 1 and _base_outcome(mine[0]) == CombatAttackResult.Outcome.DODGE, "留形 takes a heavy that would have hit")
	_check(_notes(first, "打散了那道影子") == 1 and _notes(first, "露出了破绽") == 1 and f.scheduler._images.is_empty(), "one shadow spent, normal heavy miss")
	f.scheduler._open_by(report)
	f.scheduler._age_images(f.bindings[1], 1)
	f.scheduler._age_images(f.bindings[0], 1)
	_check(f.scheduler._images.get(ENEMY, 0) == 1, "only opposing beats count")
	f.scheduler._age_images(f.bindings[0], 1)
	_check(f.scheduler._images.is_empty(), "unused shadow expires")


## 战斗拍数 E: a 头目 of two beats striking twice while the player's 重 took their beats: the log
## says 「趁你收招，连出两手」 once; not when the 重 threw it off balance (its first beat lost), nor
## after a 快.
func _test_combo_note() -> void:
	var f: Fixtures.SchedulerFixture = _fixture(_modern().with_heavy(1, 30))
	_npc_beats[ENEMY] = 2
	_advance(f, 1.0)
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.HEAVY).action_id, f.bindings)
	var missed: CombatSchedulerAdvanceResult = _round(f)
	_check(_notes(missed, "趁你收招，连出两手") == 1 and _ordinary_of(missed, ENEMY).size() == 2, "the 重 missed, he struck twice: said once")
	f.scheduler.choose_attack(_move_with(f, CombatMoveTags.QUICK).action_id, f.bindings)
	_check(_notes(_round(f), "趁你收招") == 0, "after a 快: nothing said")
	var thrown: Fixtures.SchedulerFixture = _lethal(_fixture(_modern().with_heavy(1, 30)))
	_npc_beats[ENEMY] = 2
	_advance(thrown, 1.0)
	thrown.scheduler.choose_attack(_move_with(thrown, CombatMoveTags.HEAVY).action_id, thrown.bindings)
	_check(_notes(_round(thrown), "趁你收招") == 0, "the 重 threw him off balance: his first beat lost, no 连出")
