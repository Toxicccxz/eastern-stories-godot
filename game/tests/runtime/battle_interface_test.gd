extends RefCounted

## 战斗决策层 2 (DECISIONS「战斗界面 · 图画」): what the fight's interface says, as the player
## reads it — the 气's four bands, a blow's short form over ES2's line, a move's lines and what
## pointing at it would take (拍不够, the busy after an order, 春风快意刀's 连), the seal of what
## the other does next and its lines, 鬼笠刀法's 按刀, the later beats of one actor folded into
## one line, the modes' words. Rules are not touched: every value here is a projection.
const Martial := preload("res://tests/runtime/snow_martial_progression_test.gd")
const Narration := preload("res://tests/runtime/battle_narration_test.gd")
const Draws := preload("res://tests/support/scripted_combat_random_source.gd")

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_bands()
	_summaries()
	_move_lines()
	_beat_words()
	await _chain_slip(tree)
	await _seal_and_style_word(tree)
	await _hold_medal(tree)
	_folded_beats()
	_mode_looks()
	return {"assertions": assertions, "failures": failures}


## status_msg()'s bands: over 80 unhurt, over 60 轻伤, over 20 重伤, 20 and under 濒死.
func _bands() -> void:
	var Band := BattleWound.Band
	check(BattleWound.band(81, 100) == Band.UNHURT and BattleWound.band(100, 100) == Band.UNHURT, "81 and 100 of 100: unhurt")
	check(BattleWound.band(80, 100) == Band.LIGHT and BattleWound.band(61, 100) == Band.LIGHT, "80 and 61: 轻伤")
	check(BattleWound.band(60, 100) == Band.HEAVY and BattleWound.band(21, 100) == Band.HEAVY, "60 and 21: 重伤")
	check(BattleWound.band(20, 100) == Band.DYING and BattleWound.band(0, 100) == Band.DYING, "20 and 0: 濒死")
	check(BattleWound.band(0, 0) == Band.UNHURT, "no maximum (a cast with no numbers): unhurt")
	check(BattleWound.band_color(81, 100) != BattleWound.band_color(80, 100) and BattleWound.band_color(61, 100) != BattleWound.band_color(60, 100) and BattleWound.band_color(21, 100) != BattleWound.band_color(20, 100), "each band its own colour")
	check(BattleWound.band_word(100) == "无碍" and BattleWound.band_word(70) == "受伤不轻" and BattleWound.band_word(50) == "伤势沉重" and BattleWound.band_word(10) == "濒死", "the four words")


## A blow's short form beside ES2's line: who · move → whom −N · the band's word, or
## 闪开了 / 挡开了; the log prints both, the line's own text is unchanged.
func _summaries() -> void:
	var actor := Martial.binding(&"actor")
	var target := Martial.binding(&"target")
	actor.relationship.add_opponent(&"target")
	target.relationship.add_opponent(&"actor")
	var forward := Martial.execute(actor, target, Narration.Pattern.new(), true)
	var base: CombatAttackResult = forward.ordinary_attack_result.base_result
	check(base.outcome == CombatAttackResult.Outcome.HIT, "fixture hits")
	var cast := Narration._cast(&"actor", &"actor", "学徒", CharacterState.GENDER_MALE, &"target", "对手", CharacterState.GENDER_FEMALE)
	var lines: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(0)).attack_chain(forward, null, cast)
	var damage: int = base.resource_mutation.requested_damage
	var status: CombatStatusReportBoundaryResult = forward.ordinary_attack_result.status_report_result
	var word: String = BattleWound.band_word(status.ratio)
	check(lines.size() >= 2 and lines[1].summary == "学徒 · 荒山虎吟 → 对手 −%d · %s" % [damage, word], "the hit's short form: " + (lines[1].summary if lines.size() >= 2 else ""))
	check(lines.size() >= 2 and lines[1].text == Es2CombatMessages.damage_message(damage, "瘀伤").replace("$N", "学徒").replace("$p", "她").replace("$n", "对手").replace("$l", "右脚") and lines[1].damage == damage, "ES2's line stays as it was")
	check(lines.size() >= 2 and lines[1].log_rich_text().begins_with(lines[1].summary_rich_text() + "\n[color=#8b959e]") and lines[1].log_rich_text().contains(lines[1].text + "（-%d）" % damage), "the log: the short form, then ES2's line with its damage grey under it")
	check(lines.size() >= 3 and not lines[0].has_summary and not lines[2].has_summary and lines[0].log_rich_text() == lines[0].rich_text(), "the action line and the status line have no short form")
	var dodge := Martial.execute(Martial.binding(&"actor"), Martial.binding(&"target"), Draws.new([0, 0, 0]))
	var dodged: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(1)).attack_chain(dodge, null, cast)
	check(dodged.size() == 2 and dodged[1].summary == "学徒 · 古松挂月 → 对手 · 闪开了", "a dodge: " + (dodged[1].summary if dodged.size() == 2 else ""))
	var armed := Martial.binding(&"actor")
	armed.state.equipment.wield(Martial.sword(), false)
	var parry := Martial.execute(armed, Martial.binding(&"target"), Narration.Pattern.new([0, 0, -1, 0]))
	var parried: Array[BattleNarrationLine] = BattleNarrator.new(Narration._seeded(3)).attack_chain(parry, null, cast)
	check(parried.size() == 2 and parried[1].summary.begins_with("学徒 · ") and parried[1].summary.ends_with(" → 对手 · 挡开了"), "a parry: " + (parried[1].summary if parried.size() == 2 else ""))
	# A beast's verb reads its name; the player's own name stands for the player.
	var beast := Narration._cast(&"p", &"n", "野狗", CharacterState.GENDER_ANIMAL_MALE, &"p", "雪工", CharacterState.GENDER_FEMALE)
	check(BattleNarrator.summary(&"n", &"p", BeastCombatActionDefinitions.bite(), CombatAttackResult.Outcome.HIT, 17, 70, beast) == "野狗 · 咬 → 雪工 −17 · 受伤不轻", "the beast's bite by name, the player by theirs")
	check(BattleNarrator.summary(&"n", &"p", BeastCombatActionDefinitions.bite(), CombatAttackResult.Outcome.HIT, 0, -1, beast) == "野狗 · 咬 → 雪工 · 没伤到", "a hit that took nothing")
	check(BattleNarrator.summary(&"n", &"p", BeastCombatActionDefinitions.bite(), CombatAttackResult.Outcome.HIT, 9, -1, beast) == "野狗 · 咬 → 雪工 −9", "a blow without a status line: the number alone")
	check(BattleNarrator.move_name(BeastCombatActionDefinitions.default_action()) == "default", "a move without a name reads its id's last part")


## A move's lines on its slip: its ES2 line as the player would read it, then what its tag
## does; under its name the tag with its price, the tag alone in a fight without beats.
func _move_lines() -> void:
	var first := CombatActionDefinition.new(&"es2:test/a", 0, 0, &"瘀伤", &"a", "$N使一招「古松挂月」，对准$n的$l「呼」地一拳", "", &"", CombatMoveTags.QUICK, "古松挂月")
	var second := CombatActionDefinition.new(&"es2:test/b", 0, 0, &"瘀伤", &"b", "$N挥动$w，斩向$n的$l", "", &"", CombatMoveTags.HEAVY, "斩")
	check(BattleWords.move_tooltip(first) == "你使一招「古松挂月」，对准对手的要害「呼」地一拳！\n" + CombatMoveTags.description(CombatMoveTags.QUICK), "ES2's line for 你, then the tag: " + BattleWords.move_tooltip(first))
	check(BattleWords.move_tooltip(second).begins_with("你挥动兵刃，斩向对手的要害！\n"), "$w reads 兵刃 before a weapon is known: " + BattleWords.move_tooltip(second))
	check(BattleWords.sub_line(CombatMoveTags.QUICK, 1, true) == "快 · 1 拍" and BattleWords.sub_line(CombatMoveTags.QUICK, 1, false) == "快", "under the name: the price with the beats, the tag alone without")


## 战斗拍数 B: what a beat went on and met, and what pointing at a move or an order would take —
## its price, what is left, the other's beats, the busy it leaves for the rounds to come.
func _beat_words() -> void:
	check(BattleWords.pointed_line("空山鸟语", 2, 2, 2) == "空山鸟语占 2 拍，出完你这回合没拍了，他连出 2 拍", "a 重 with two left, his two to come: " + BattleWords.pointed_line("空山鸟语", 2, 2, 2))
	check(BattleWords.pointed_line("金光泻地", 1, 2, 2) == "金光泻地占 1 拍，出完还剩 1 拍", "a 1-拍 move: " + BattleWords.pointed_line("金光泻地", 1, 2, 2))
	check(BattleWords.pointed_line("空山鸟语", 2, 1, 2) == "不够：空山鸟语要 2 拍，你还剩 1 拍", "a 重 with one left says why: " + BattleWords.pointed_line("空山鸟语", 2, 1, 2))
	check(BattleWords.pointed_line("「玄羽乱舞」", 1, 2, -1, 2) == "「玄羽乱舞」占 2 拍，出完你这回合没拍了", "玄羽乱舞 is priced 1 and takes 2 in all (its busy): " + BattleWords.pointed_line("「玄羽乱舞」", 1, 2, -1, 2))
	check(BattleWords.pointed_line("施法「紫光」", 1, 2, 2, 3) == "施法「紫光」占 3 拍，出完你这回合没拍了，他连出 2 拍；下回合起还要忙 1 拍", "a bolt takes 3: this round's two and one of the next: " + BattleWords.pointed_line("施法「紫光」", 1, 2, 2, 3))
	check(BattleWords.pointed_line("施法「紫光」", 1, 1, 2, 3) == "施法「紫光」占 3 拍，出完你这回合没拍了，他连出 2 拍；下回合起还要忙 2 拍", "on the round's last beat two of the next: " + BattleWords.pointed_line("施法「紫光」", 1, 1, 2, 3))
	check(BattleWords.pointed_line("恢复气", 1, 3, 2, 2) == "恢复气占 2 拍，出完还剩 1 拍", "with a won beat one is left: " + BattleWords.pointed_line("恢复气", 1, 3, 2, 2))
	check(BattleWords.pointed_line("「封」字诀", 2, 2, -1, 2) == "「封」字诀占 2 拍，出完你这回合没拍了", "a busy within the price is not mentioned")
	check(BattleWords.takes_line(2, 1) == "一共占 2 拍：出手 1 拍，之后自己还要忙 1 拍。", "an order's hover says how much of what it takes is the busy after it: " + BattleWords.takes_line(2, 1))
	check(BattleWords.result_line(CombatEncounterScheduler.SPENT_BUSY, CombatMoveTags.GUARD) == "这一拍你在忙" and BattleWords.result_line(CombatEncounterScheduler.SPENT_WAIT, &"") == "这一拍你停了", "a beat lost to busy, a beat let pass")
	check(BattleWords.result_line(CombatMoveTags.FEINT, CombatMoveTags.GUARD, -1) == "你出虚，对上他的守 · 被克" and BattleWords.result_line(CombatMoveTags.GUARD, CombatMoveTags.FEINT, 1) == "你出守，对上他的虚 · 克！" and BattleWords.result_line(CombatMoveTags.QUICK, CombatMoveTags.QUICK, 0) == "你出快，对上他的快 · 平", "a beat's result as the resolver recorded it: 被克, 克！, 平")
	check(BattleWords.result_line(CombatMoveTags.FEINT, CombatMoveTags.GUARD, 1, false) == "你出虚 · 克！" and BattleWords.result_line(CombatMoveTags.FEINT, &"") == "你出虚", "a move not read is not named; nothing met: no verdict")
	check(BattleWords.beat_glyph(CombatBeatRules.COST_HOLD) == "按" and BattleWords.beat_glyph(CombatMoveTags.HEAVY) == "重" and BattleWords.spent_word(CombatEncounterScheduler.SPENT_BUSY) == "忙" and BattleWords.spent_word(CombatEncounterScheduler.SPENT_WAIT) == "停", "the one word of a spent beat: 按, 重, 忙, 停")
	check(BattleWords.beats_left(2) == "剩 2 拍", "the beats someone still has: " + BattleWords.beats_left(2))


## A fight's interface alone (no session), showing `projection`.
func _hud(tree: SceneTree, projection: BattlePresentationProjection) -> BattleHud:
	var hud := BattleHud.new()
	hud.deck.catalog = BattleActionPresentationCatalog.new()
	tree.root.add_child(hud)
	await tree.process_frame
	hud.present(projection, CombatBattleFlow.new())
	return hud


## What the slip of the move `id` says once it has been pointed at for a moment ("" no slip).
func _slip(hud: BattleHud, id: StringName) -> String:
	hud.deck.move_buttons[id].mouse_entered.emit()
	hud._process(0.016)
	hud._process(BattleHudPaint.seconds("slip_ms", 500.0) + 0.1)
	hud._process(0.016)
	var said: String = hud.card._text.text if hud.card.shown() else ""
	hud.deck.move_buttons[id].mouse_exited.emit()
	hud._process(0.016)
	return said


## What the row of beats under the player's portrait says when pointed at.
func _beats_said(hud: BattleHud) -> String:
	return (hud.mine._tips[&"beats"] as Control).tooltip_text


## 师娘彩蛋第二批 Z1 (DECISIONS「春风快意刀 · 连」): a 连 school's dashed beat says how a third
## is won; a move pointed at after the round's first beat says whether it links (换了招: what
## is left counts the hand it wins) or not (同一招); the cap reached, nothing is said.
func _chain_slip(tree: SceneTree) -> void:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var moves: Array[CombatActionDefinition] = []
	var names: Array[String] = ["远山伴人痴", "春风拂人醉", "飞花逐人香", "彩蝶灼人衣"]
	var tags: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.GUARD]
	var groups: Array[String] = ["撩", "劈", "撩", "护"]
	for index: int in names.size():
		moves.append(CombatActionDefinition.new(StringName("es2:chain/%d" % index), 0, 0, &"割伤", StringName("c%d" % index), "$N使一招「%s」" % names[index], "", &"", tags[index], names[index], groups[index]))
	var foe: BattleParticipantProjection = _one(&"n", "土匪", true, true, true, 80, 80, 100)
	foe.beats = CombatRoundBeats.new(&"n", 2)
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100), foe], [])
	projection.moves = moves
	projection.turns_offered = true
	projection.manual = true
	projection.waiting = true
	projection.beat_rules = rules
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.player_earn = CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE
	for move: CombatActionDefinition in moves:
		projection.move_costs[move.action_id] = rules.cost_of_tag(move.tag)
	var hud: BattleHud = await _hud(tree, projection)
	check(hud.mine.earnable and _beats_said(hud).contains("换招连打得 1 拍"), "春风快意刀's dashed beat says how a third is won: " + _beats_said(hud))
	var said: String = _slip(hud, &"es2:chain/0")
	check(said.ends_with("远山伴人痴占 1 拍，出完还剩 1 拍") and said.begins_with(BattleWords.move_tooltip(moves[0])), "the round's first beat: the move's lines, then what it takes; nothing to link from: " + said)
	# One beat played (远山伴人痴), one left.
	projection.round_running = true
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	projection.player_chain_last = &"es2:chain/0"
	hud.present(projection, CombatBattleFlow.new())
	said = _slip(hud, &"es2:chain/2")
	check(said.ends_with("飞花逐人香占 1 拍，出完还剩 1 拍；换了招，多得 1 拍（连）"), "another move links: what is left counts the hand it wins: " + said)
	said = _slip(hud, &"es2:chain/0")
	check(said.ends_with("远山伴人痴占 1 拍，出完你这回合没拍了，他连出 2 拍；同一招，连不上"), "the same move again links nothing: " + said)
	said = _slip(hud, &"es2:chain/1")
	check(said.ends_with("不够：春风拂人醉要 2 拍，你还剩 1 拍"), "a move the hand left cannot pay says only that (the hand it would win comes after it is paid): " + said)
	# The 连 won: the cap reached, nothing more to say.
	projection.player_beats.earn(CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE, rules.earned_beat_cap)
	projection.player_chain_last = &"es2:chain/2"
	hud.present(projection, CombatBattleFlow.new())
	said = _slip(hud, &"es2:chain/3")
	check(not hud.mine.earnable and not said.is_empty() and not said.contains("（连）") and not said.contains("连不上"), "the cap reached: no dashed beat, no word of 连: " + said)
	# A school of another way never says it.
	projection.player_earn = CombatSchoolSkeleton.EARN_OPPONENT_MISSED
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	projection.player_chain_last = &"es2:chain/0"
	hud.present(projection, CombatBattleFlow.new())
	said = _slip(hud, &"es2:chain/2")
	check(not said.is_empty() and not said.contains("（连）") and not said.contains("连不上") and _beats_said(hud).contains("对方打空得 1 拍"), "封山 pointing at another move: no 连; its own way on the dashed beat: " + said)
	hud.free()


## 战斗拍数 B: the strip folds an actor's later beats of the round told together — two or
## more blows beyond the first beat become 「野狗又出两招 −12 闪」 standing for every line of
## those beats; a single later beat, and anyone's first beat, are told as they are.
func _folded_beats() -> void:
	var cast := BattlePresentationProjection.new(&"e", -1, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100), _one(&"n", "野狗", true, true, true, 50, 50, 100)])
	var first := BattleNarrationLine.new("野狗咬了你。", 9, ColoredLine.PLAIN, "野狗 · 咬 → 雪工 −9").with_blow(&"n", &"p", "咬", CombatAttackResult.Outcome.HIT, 0).with_beat(1, &"n")
	var action := BattleNarrationLine.new("野狗张口又咬！").with_beat(2, &"n")
	var second := BattleNarrationLine.new("野狗咬了你。", 12, ColoredLine.PLAIN, "野狗 · 咬 → 雪工 −12").with_blow(&"n", &"p", "咬", CombatAttackResult.Outcome.HIT, 0).with_beat(2, &"n")
	var status := BattleNarrationLine.new("( 你受了点轻伤。 )").with_beat(2, &"n")
	var third := BattleNarrationLine.new("你闪开了。").with_blow(&"n", &"p", "咬", CombatAttackResult.Outcome.DODGE, -1).with_beat(3, &"n")
	var mine := BattleNarrationLine.new("你踢了野狗。", 5, ColoredLine.PLAIN, "雪工 · 踢 → 野狗 −5").with_blow(&"p", &"n", "踢", CombatAttackResult.Outcome.HIT, 0).with_beat(2, &"p")
	var folded: Array[BattleNarrationLine] = BattlePresentationController.fold_beats([first, action, second, status, third, mine], cast)
	check(folded.size() == 3 and folded[0] == first and folded[2] == mine, "the first beat and a single later beat of another stay: %d lines" % folded.size())
	check(folded.size() == 3 and folded[1].is_folded and folded[1].text == "野狗又出两招 −12 闪" and folded[1].folded.size() == 4 and folded[1].beat_index == 2 and not folded[1].has_blow, "the dog's second and third beats fold into one line standing for their four: '%s'" % (folded[1].text if folded.size() == 3 else ""))
	check(action.actor_id == &"n" and not action.has_blow, "a beat's action line carries the actor without becoming a blow")
	var lone: Array[BattleNarrationLine] = BattlePresentationController.fold_beats([first, action, second, status], cast)
	check(lone.size() == 4 and not lone[1].is_folded, "one later beat alone is told as it is")


## The seal of what the other does next (the settled beat's word; the perform's word, 守 for
## 守势, a sign for a move not read) with its lines, the 打法词 with their name once known, the
## beats they have left while the round runs.
func _seal_and_style_word(tree: SceneTree) -> void:
	var dog: BattleParticipantProjection = _one(&"n", "柳绘心", true, true, true, 90, 100, 100)
	dog.strength = CombatForecast.Verdict.UNFAVOURED
	dog.next_move_tag = CombatMoveTags.HEAVY
	dog.beat_plan_tags = [CombatMoveTags.HEAVY, CombatMoveTags.QUICK]
	dog.beat_plan_confirmed = 1
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100), dog], [])
	projection.beat_rules = GameContent.catalog().pacing().beat_rules()
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	var hud: BattleHud = await _hud(tree, projection)
	var face: Control = hud.theirs._tips[&"face"]
	var forecast: Control = hud.theirs._tips[&"forecast"]
	check(hud.under.seal_wanted and hud.under.seal_word == "重" and hud.under.seal_sign == BattlePictures.tag_sign(CombatMoveTags.HEAVY) and hud._seal_tip.tooltip_text.begins_with("起手：重\n") and hud._seal_tip.tooltip_text.contains("破绽："), "the seal 重, saying what such a move is and what breaks it: " + hud._seal_tip.tooltip_text)
	check(face.tooltip_text == "柳绘心" and forecast.visible and forecast.tooltip_text == CombatForecast.verdict_word(CombatForecast.Verdict.UNFAVOURED), "their name on the portrait, the forecast's word on its seal; no 打法词 before the 见识录 knows it: %s | %s" % [face.tooltip_text, forecast.tooltip_text])
	dog.style_word = "候隙"
	dog.round_running = true
	dog.beats = CombatRoundBeats.new(&"n", 2)
	hud.present(projection, CombatBattleFlow.new())
	var beats: Control = hud.theirs._tips[&"beats"]
	check(face.tooltip_text == "柳绘心\n候隙" and beats.visible and beats.tooltip_text == "剩 2 拍", "the 打法词 under the name; the beats left while the round runs: %s | %s" % [face.tooltip_text, beats.tooltip_text])
	check(BattleHudCrowd.said_of(dog, false, false)[0].begins_with("柳绘心 · 候隙") and BattleHudCrowd.said_of(dog, false, false).has("剩 2 拍"), "the same on the bar over their head in a fight of many: %s" % [BattleHudCrowd.said_of(dog, false, false)])
	dog.beats.spend(CombatMoveTags.HEAVY, 2)
	hud.present(projection, CombatBattleFlow.new())
	check(not beats.tooltip_text.contains("剩") and not BattleHudCrowd.said_of(dog, false, false).has("剩 0 拍"), "none left: nothing said of it: " + beats.tooltip_text)
	dog.next_move_known = false
	hud.present(projection, CombatBattleFlow.new())
	check(hud.under.seal_word.is_empty() and hud.under.seal_sign == BattlePictures.unread_sign() and BattleWords.plan_word(dog) == "？" and hud._seal_tip.tooltip_text.begins_with("起手：？"), "not read: the sign of a move not read, 起手：？: " + hud._seal_tip.tooltip_text)
	dog.next_move_known = true
	dog.next_move_guard = true
	hud.present(projection, CombatBattleFlow.new())
	check(hud.under.seal_word == "守" and hud._seal_tip.tooltip_text.begins_with("起手：守势"), "守势: 守: " + hud._seal_tip.tooltip_text)
	dog.next_move_guard = false
	dog.beat_plan_tags = [&""]
	dog.telegraph = "「封」字诀"
	hud.present(projection, CombatBattleFlow.new())
	check(hud.under.seal_word == "封" and hud._seal_tip.tooltip_text == "要出 「封」字诀", "a perform planned: its 「」 word, told by its announcement alone: " + hud._seal_tip.tooltip_text)
	dog.beat_plan_tags = []
	hud.present(projection, CombatBattleFlow.new())
	check(not hud.under.seal_wanted and BattleWords.plan_word(dog).is_empty() and BattleWords.intent_lines(dog).is_empty(), "no plan: no seal, no word")
	hud.free()


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): a 蓄 school's deck has 按刀 — a medal with
## its price, saying what it does, greyed with why (已按刀) and pressed into hold_requested; the
## dashed beat says how the hand comes; another school has none. The beat a hold spent reads 按,
## and an enemy that will hold shows 按 on its seal and 起手：按刀.
func _hold_medal(tree: SceneTree) -> void:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var moves: Array[CombatActionDefinition] = []
	var tags: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.GUARD]
	for index: int in tags.size():
		moves.append(CombatActionDefinition.new(StringName("es2:hold/%d" % index), 0, 0, &"割伤", StringName("h%d" % index), "$N一刀", "", &"", tags[index], "刀%d" % index, ""))
	var ronin: BattleParticipantProjection = _one(&"n", "浪人", true, true, true, 80, 80, 100)
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100), ronin], [])
	projection.moves = moves
	projection.turns_offered = true
	projection.manual = true
	projection.waiting = true
	projection.beat_rules = rules
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.player_earn = CombatSchoolSkeleton.EARN_HELD_BEAT
	projection.hold_offered = true
	projection.hold_cost = rules.cost_of_action(CombatBeatRules.COST_HOLD)
	for move: CombatActionDefinition in moves:
		projection.move_costs[move.action_id] = rules.cost_of_tag(move.tag)
	var hud: BattleHud = await _hud(tree, projection)
	var deck: BattleHudDeck = hud.deck
	var hold: Button = deck.hold_button
	check(hold != null and deck.yield_button != null, "按刀 stands with 收势")
	if hold == null:
		hud.free()
		return
	var slot: BattleHudDeck.Slot = deck.slot_of(BattleHudDeck.HOLD_ID)
	check(hold.visible and not hold.disabled and slot.badge == "1" and hold.tooltip_text.begins_with("按刀\n") and hold.tooltip_text.contains("下一回合开始时多一拍"), "按刀: 1 拍 on its medal, saying what it does: %s" % hold.tooltip_text)
	check(hud.mine.earnable and _beats_said(hud).contains("按刀一拍，下回合多 1 拍"), "the dashed beat says how 蓄's hand comes: " + _beats_said(hud))
	var pressed: Array[int] = [0]
	deck.hold_requested.connect(func() -> void: pressed[0] += 1)
	hold.pressed.emit()
	check(pressed[0] == 1, "pressing it asks to hold")
	projection.hold_reason = "已按刀"
	projection.round_running = true
	projection.player_beats.spend(CombatBeatRules.COST_HOLD, 1)
	hud.present(projection, CombatBattleFlow.new())
	check(hold.visible and hold.disabled and hold.tooltip_text == "按刀\n已按刀" and hud.mine.record_slots()[0] == CombatBeatRules.COST_HOLD, "held this round: greyed with why; the beat it spent is the hold's: %s" % [hud.mine.record_slots()])
	projection.hold_reason = ""
	projection.waiting = false
	hud.present(projection, CombatBattleFlow.new())
	check(hold.disabled, "nothing to press while the round plays")
	projection.hold_offered = false
	projection.player_earn = CombatSchoolSkeleton.EARN_OPPONENT_MISSED
	projection.waiting = true
	hud.present(projection, CombatBattleFlow.new())
	check(deck.hold_button == null and deck.yield_button != null and deck.yield_button.visible, "another school: no 按刀, 收势 as ever")
	# An enemy that will hold its blade next: 按 on its seal, 起手：按刀.
	ronin.beat_plan_tags = [CombatBeatRules.COST_HOLD, CombatMoveTags.QUICK]
	ronin.beat_plan_confirmed = 1
	hud.present(projection, CombatBattleFlow.new())
	check(hud.under.seal_word == "按" and hud.under.seal_sign == &"sign:order.hold" and hud._seal_tip.tooltip_text.begins_with("起手：按刀") and hud._seal_tip.tooltip_text.contains("下一回合多出一拍"), "the seal 按; 起手：按刀 with what it means: %s | %s" % [hud.under.seal_word, hud._seal_tip.tooltip_text])
	hud.free()


## 战斗演出 A (DECISIONS「战斗演出 A」): each mode's word, line, shade and colour.
func _mode_looks() -> void:
	var spar: BattleModeLook = BattleModeLook.of(CombatEncounterMode.Value.SPAR)
	var lethal: BattleModeLook = BattleModeLook.of(CombatEncounterMode.Value.LETHAL)
	var lesson: BattleModeLook = BattleModeLook.of(CombatEncounterMode.Value.LESSON)
	check(spar.title == "切磋" and spar.motto == "点到为止" and spar.scrim == UiPalette.SCRIM_SPAR and spar.accent == UiPalette.OURS and not spar.outlined, "切磋: 点到为止, the light shade, our side's brass")
	check(lethal.title == "死斗" and lethal.motto == "生死各安天命" and lethal.scrim == UiPalette.SCRIM_LETHAL and lethal.accent == UiPalette.LACQUER and lethal.outlined, "死斗: 生死各安天命, the blood-dark shade, lacquer")
	check(lesson.title == "拆招" and lesson.motto == "三合为限" and lesson.scrim == UiPalette.SCRIM_SPAR and lesson.accent == UiPalette.GOLD, "拆招: 三合为限, gold")
	check(BattleModeLook.of(CombatEncounterMode.Value.SCRIPTED).title == "交手" and BattleModeLook.of(CombatEncounterMode.Value.SCRIPTED).motto.is_empty(), "a story fight: 交手, no line")
	check(UiPalette.SCRIM_SPAR.a < UiPalette.SCRIM_LETHAL.a, "the 切磋 shade is the lighter")


## One participant with 气 current/effective/maximum, 精 and 神 50, 内力 40/60, mana `mana`,
## busy `busy` beats, CombatSliceLifeStatus `life`, enforce's `factor`, held for `knockout`.
static func _one(
	id: StringName, name: String, hostile: bool, available: bool, targetable: bool, kee: int, eff_kee: int, max_kee: int,
	mana: int = 0, busy: int = 0, life: int = 0, factor: int = 0, knockout: BattleKnockoutProjection = null,
) -> BattleParticipantProjection:
	return BattleParticipantProjection.new(
		id, name, &"side", hostile, &"", BattleResourceProjection.new(kee, eff_kee, max_kee),
		BattleResourceProjection.new(50, 50, 50), BattleResourceProjection.new(50, 50, 50),
		BattleResourceProjection.new(40, 60, 60), BattleResourceProjection.new(mana, mana, mana),
		BattleResourceProjection.new(0, 0, 0), busy, life, 0, available, targetable,
		CharacterState.GENDER_FEMALE if not hostile else CharacterState.GENDER_ANIMAL_MALE, &"", factor, knockout,
	)


func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append("battle interface: " + label)
