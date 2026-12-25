extends RefCounted

## 战斗决策层 3 (DECISIONS「战斗演出」): what the show is told — the blow behind a line (who,
## whom, the move, the outcome, the band the status line names), a special's title, the art a
## cast or an exert carries and whether it landed. No session: lines alone. Rules untouched.
## (How the interface plays them: battle_hud_test, battle_scene_show_test.)
const Martial := preload("res://tests/runtime/snow_martial_progression_test.gd")
const Narration := preload("res://tests/runtime/battle_narration_test.gd")
const Draws := preload("res://tests/support/scripted_combat_random_source.gd")
const Outcome := CombatAttackResult.Outcome

var assertions: int = 0
var failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary[String, Variant]:
	_feel_keys()
	_blow_behind_a_line()
	_arts_of_the_player()
	return {"assertions": assertions, "failures": failures}


## pacing.json carries the four durations; left out they are 0.
func _feel_keys() -> void:
	var feel: FeelDefinition = TestFeel.production
	var seconds: Array[float] = [feel.move_title_seconds, feel.special_title_seconds, feel.fall_seconds, feel.end_stamp_seconds]
	check(seconds == [0.7, 1.1, 0.35, 0.6], "pacing.json: the four durations: %s" % [seconds])
	var off := FeelDefinition.new()
	check(off.move_title_seconds == 0.0 and off.fall_seconds == 0.0 and off.end_stamp_seconds == 0.0, "left out: 0")


## The narrator marks a blow's own line with who, whom, the move, the outcome and the band;
## the action line and the status line carry none; a special's first line carries its name.
func _blow_behind_a_line() -> void:
	var actor := Martial.binding(&"actor")
	var target := Martial.binding(&"target")
	actor.relationship.add_opponent(&"target")
	target.relationship.add_opponent(&"actor")
	var forward := Martial.execute(actor, target, Narration.Pattern.new(), true)
	var cast := Narration._cast(&"actor", &"actor", "学徒", CharacterState.GENDER_MALE, &"target", "对手", CharacterState.GENDER_FEMALE)
	var lines: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(0)).attack_chain(forward, null, cast)
	var status: CombatStatusReportBoundaryResult = forward.ordinary_attack_result.status_report_result
	check(lines.size() >= 3 and not lines[0].has_blow and not lines[2].has_blow, "the action line and the status line are no blow")
	var hit: BattleNarrationLine = lines[1] if lines.size() >= 2 else BattleNarrationLine.new()
	check(hit.has_blow and hit.actor_id == &"actor" and hit.target_id == &"target" and hit.move == "荒山虎吟" and hit.outcome == Outcome.HIT, "the hit: who, whom, the move, HIT: %s %s %s %d" % [hit.actor_id, hit.target_id, hit.move, hit.outcome])
	check(hit.band == BattleWound.band_of_ratio(status.ratio) and hit.has_damage, "the band of the status line, the damage")
	check(not hit.is_special and hit.special_title.is_empty(), "an ordinary blow opens no special")
	var dodge := Martial.execute(Martial.binding(&"actor"), Martial.binding(&"target"), Draws.new([0, 0, 0]))
	var dodged: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(1)).attack_chain(dodge, null, cast)
	check(dodged.size() == 2 and dodged[1].has_blow and dodged[1].outcome == Outcome.DODGE and dodged[1].band == -1 and not dodged[1].has_damage, "a dodge: DODGE, no band, no damage")
	# A special: its first line names it — the caller's label, else the 「」 in the line, else 绝招.
	var report := SpecialReport.new(&"actor", [VisionLine.new("$N使出「封」字诀，剑光如网！", &"actor", &"target"), VisionLine.new("$n退了一步。", &"actor", &"target")])
	var special: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(2)).special(report, cast)
	check(special.size() == 2 and special[0].is_special and special[0].actor_id == &"actor" and special[0].special_title == "「封」" and not special[1].is_special, "the special's first line: its 「」 name: '%s'" % (special[0].special_title if not special.is_empty() else ""))
	var labelled: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(2)).special(report, cast, "傲雪冬梅")
	check(labelled[0].special_title == "傲雪冬梅", "the caller's label wins: " + labelled[0].special_title)
	var unnamed: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(2)).special(SpecialReport.new(&"actor", [VisionLine.new("$N运起内力。", &"actor")]), cast)
	check(unnamed[0].special_title == "绝招", "no name anywhere: 绝招")
	check(BattleNarrator.special_title("", "「封」字诀 and 「网」") == "「封」" and BattleNarrator.special_title("", "「」") == "绝招", "the first 「」, never an empty one")
	# 战斗运功 (DECISIONS「战斗运功」): an NPC's spell told through opportunity() — its first line
	# carries the art, aimed at the one its lines name, home when the chat hurt them.
	var spell_lines: Array[VisionLine] = [VisionLine.new("$N口中喃喃地念著咒文，左手一挥，手中聚起一团青光射向$n！", &"actor", &"target"), VisionLine.new("结果「嗤」地一声，青光从$p身上透体而过！", &"actor", &"target")]
	var hurt: Array[StringName] = [&"target"]
	var nobody: Array[StringName] = []
	var nether := NpcSpecialAction.new(NpcSpecialAction.Kind.CAST, &"", &"netherbolt")
	var home := CombatSchedulerEvent.new(1, 1, 0.0, CombatSchedulerEvent.Kind.NPC_CHAT, CombatSchedulerEvent.SkipReason.NONE, &"actor", &"", null, 0, CombatNpcChatResult.new(spell_lines, hurt).with_special_action(nether))
	var bolt: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(3)).opportunity(home, cast)
	check(bolt.size() == 2 and bolt[0].art == &"cast/netherbolt" and bolt[0].actor_id == &"actor" and bolt[0].art_target == &"target" and bolt[0].art_landed and bolt[1].art.is_empty(), "an NPC's bolt that went home: its first line carries the art, aimed, landed")
	check(not bolt[0].is_special, "run without a name announced: no title, the art all the same")
	var wide := CombatSchedulerEvent.new(2, 1, 0.0, CombatSchedulerEvent.Kind.NPC_CHAT, CombatSchedulerEvent.SkipReason.NONE, &"actor", &"", null, 0, CombatNpcChatResult.new(spell_lines, nobody).with_special_action(nether).with_special_label("青光"))
	var missed: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(3)).opportunity(wide, cast)
	check(missed[0].art == &"cast/netherbolt" and not missed[0].art_landed and missed[0].is_special and missed[0].special_title == "青光", "one that missed, announced: named, not landed")
	var plain := CombatSchedulerEvent.new(3, 1, 0.0, CombatSchedulerEvent.Kind.NPC_CHAT, CombatSchedulerEvent.SkipReason.NONE, &"actor", &"", null, 0, CombatNpcChatResult.new(spell_lines, nobody))
	check(BattleNarrator.new(Narration._seeded(3)).opportunity(plain, cast)[0].art.is_empty(), "a chat that ran no special: no art")
	var counter := CombatSchedulerEvent.new(4, 1, 0.0, CombatSchedulerEvent.Kind.NPC_CHAT, CombatSchedulerEvent.SkipReason.NONE, &"actor", &"", null, 0, CombatNpcChatResult.new(spell_lines, nobody).with_special_action(NpcSpecialAction.new(NpcSpecialAction.Kind.PERFORM, &"sword", &"counterattack")))
	check(BattleNarrator.new(Narration._seeded(3)).opportunity(counter, cast)[0].art.is_empty(), "a perform: no art (its blows show it)")


## 战斗运功 (DECISIONS「战斗运功」): the player's own exert or spell as the fight resolved it,
## through the reader — whom its art is aimed at, whether it took, which form of the spell it was.
func _arts_of_the_player() -> void:
	var cast := Narration._cast(&"actor", &"actor", "学徒", CharacterState.GENDER_MALE, &"target", "对手", CharacterState.GENDER_FEMALE)
	var reader := BattleFeedbackReader.new(Narration._seeded(4))
	var applied: int = CombatTacticalExecutionResult.Outcome.APPLIED
	var nobody: Array[StringName] = []
	var hurt: Array[StringName] = [&"target"]
	var no_attacks: Array[SpecialAttack] = []
	var no_lines: Array[ColoredLine] = []
	# An exert names nobody in its request: the fight's resolved target is the one.
	var gaze_lines: Array[ColoredLine] = [ColoredLine.new("你眼神忽然发出异光，双瞳犹如两把利刃般盯著对手！"), ColoredLine.new("对手被你的目光所摄，不自禁地打了个寒噤。")]
	var gazed: Array[BattleNarrationLine] = reader._tactical(_resolved(CombatExertTacticalPolicy.action_id_for(&"chillgaze"), CombatTacticalRequest.Category.INTERNAL_FORCE, &"target", CombatTacticalExecutionResult.new(applied, &"chillgaze", gaze_lines)), cast)
	check(gazed.size() == 2 and gazed[0].art == &"exert/chillgaze" and gazed[0].art_target == &"target" and gazed[0].is_special and gazed[1].art.is_empty(), "意寒睨: aimed at the one the fight resolved it against (%s)" % (gazed[0].art_target if not gazed.is_empty() else &"?"))
	var own: Array[BattleNarrationLine] = reader._tactical(_resolved(CombatExertTacticalPolicy.action_id_for(&"recover"), CombatTacticalRequest.Category.INTERNAL_FORCE, &"actor", CombatTacticalExecutionResult.new(applied, &"recover", gaze_lines)), cast)
	check(own[0].art == &"exert/recover" and own[0].art_target.is_empty(), "one resolved against oneself: aimed at nobody")
	var failed: Array[BattleNarrationLine] = reader._tactical(_resolved(CombatExertTacticalPolicy.action_id_for(&"recover"), CombatTacticalRequest.Category.INTERNAL_FORCE, &"", CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.FAILED, &"recover", gaze_lines)), cast)
	check(not failed.is_empty() and failed[0].art.is_empty(), "an exert that failed: no art")
	# A bolt picks its own target: its lines name it; home when it hurt them.
	var flash: Array[VisionLine] = [VisionLine.new("$N口中喃喃地念著咒文，左手一挥，手中聚起一团青光射向$n！", &"actor", &"target"), VisionLine.new("结果「嗤」地一声，青光从$p身上透体而过！", &"actor", &"target")]
	var bolt_id: StringName = CombatCastTacticalPolicy.action_id_for(&"netherbolt")
	var home: Array[BattleNarrationLine] = reader._tactical(_resolved(bolt_id, CombatTacticalRequest.Category.SPELL, &"", CombatTacticalExecutionResult.new(applied, &"netherbolt", no_lines, SpecialReport.new(&"actor", flash, no_attacks, hurt))), cast)
	check(home[0].art == &"cast/netherbolt" and home[0].art_target == &"target" and home[0].art_landed, "a bolt that went home: aimed by its lines, landed")
	var wide: Array[BattleNarrationLine] = reader._tactical(_resolved(bolt_id, CombatTacticalRequest.Category.SPELL, &"", CombatTacticalExecutionResult.new(applied, &"netherbolt", no_lines, SpecialReport.new(&"actor", flash, no_attacks, nobody))), cast)
	check(wide[0].art_target == &"target" and not wide[0].art_landed, "one that missed: aimed, not landed")
	var fizzled: Array[VisionLine] = [VisionLine.new("你失败了。", &"actor")]
	var none: Array[BattleNarrationLine] = reader._tactical(_resolved(bolt_id, CombatTacticalRequest.Category.SPELL, &"target", CombatTacticalExecutionResult.new(applied, &"netherbolt", no_lines, SpecialReport.new(&"actor", fizzled, no_attacks, nobody))), cast)
	check(none[0].art == &"cast/netherbolt" and none[0].art_target.is_empty() and not none[0].art_landed, "one whose words failed: aimed at nobody (the scene shows none)")
	# 召天将 took when someone came.
	var chant: Array[VisionLine] = [VisionLine.new("$N喃喃地念了几句咒语。", &"actor")]
	var came: Array[StringName] = [&"guard"]
	var summon_id: StringName = CombatCastTacticalPolicy.action_id_for(&"invocation")
	var summoned: Array[BattleNarrationLine] = reader._tactical(_resolved(summon_id, CombatTacticalRequest.Category.SPELL, &"", CombatTacticalExecutionResult.new(applied, &"invocation", no_lines, SpecialReport.new(&"actor", chant, no_attacks, nobody)).with_allies(came)), cast)
	var unheard: Array[BattleNarrationLine] = reader._tactical(_resolved(summon_id, CombatTacticalRequest.Category.SPELL, &"", CombatTacticalExecutionResult.new(applied, &"invocation", no_lines, SpecialReport.new(&"actor", chant, no_attacks, nobody))), cast)
	check(summoned[0].art == &"cast/invocation" and summoned[0].art_landed and not unheard[0].art_landed, "召天将: took when someone came")
	# 遁 at oneself is its own form, and took when it carried the caster away; 困 is the spell's plain one.
	var away: Array[BattleNarrationLine] = reader._tactical(_resolved(CombatCastTacticalPolicy.action_id_for(&"dun", true), CombatTacticalRequest.Category.SPELL, &"actor", CombatTacticalExecutionResult.new(CombatTacticalExecutionResult.Outcome.DISENGAGED, &"dun", no_lines, SpecialReport.new(&"actor", chant, no_attacks, nobody)).with_departure(DunSpell.DESTINATION)), cast)
	var stayed: Array[BattleNarrationLine] = reader._tactical(_resolved(CombatCastTacticalPolicy.action_id_for(&"dun", true), CombatTacticalRequest.Category.SPELL, &"actor", CombatTacticalExecutionResult.new(applied, &"dun", no_lines, SpecialReport.new(&"actor", fizzled, no_attacks, nobody))), cast)
	check(away[0].art == &"cast/dun_self" and away[0].art_landed and stayed[0].art == &"cast/dun_self" and not stayed[0].art_landed, "遁: its own form; took only when it carried the caster away")
	check(BattleNarrator.action_art(CombatCastTacticalPolicy.action_id_for(&"dun")) == &"cast/dun" and BattleNarrator.action_art(CombatCastTacticalPolicy.action_id_for(&"netherbolt", true)) == &"cast/netherbolt" and BattleNarrator.action_art(&"flee").is_empty(), "困 is 遁's plain form; a spell with no form for oneself keeps its one art; running away has none")


static func _resolved(action_id: StringName, category: int, resolved_target: StringName, execution: CombatTacticalExecutionResult) -> CombatTacticalEvent:
	var request := CombatTacticalRequest.new(&"request", &"encounter", &"actor", action_id, category)
	return CombatTacticalEvent.new(1, CombatTacticalEvent.Kind.RESOLVED, CombatQueuedAction.new(request, 1, resolved_target), CombatTacticalResult.Code.ACCEPTED, execution)


func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append("battle stagecraft: " + label)
