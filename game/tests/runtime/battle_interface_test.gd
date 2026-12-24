extends RefCounted

## 战斗决策层 2 (DECISIONS「战斗界面」): the battle cards, the short battle lines and the
## buttons as the player reads them — the 气 bar's four bands and its 裂痕, the one-word tags
## and their hover, what the player's card and an enemy's each show, the forecast's word after
## an enemy's name, a blow's short form over ES2's line, a move's hover line, and the keys
## walking the two rows of buttons. Rules are not touched: every value here is a projection.
const Martial := preload("res://tests/runtime/snow_martial_progression_test.gd")
const Narration := preload("res://tests/runtime/battle_narration_test.gd")
const Draws := preload("res://tests/support/scripted_combat_random_source.gd")

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_bands_and_crack(tree)
	_player_card(tree)
	_enemy_card(tree)
	_summaries()
	_move_hover_and_focus(tree)
	_marquee(tree)
	await _beats_panel(tree)
	_chain_strip(tree)
	_stamps_and_style_word(tree)
	_hold_plaque(tree)
	_folded_beats()
	await _mode_looks_and_one_size(tree)
	return {"assertions": assertions, "failures": failures}


## status_msg()'s bands: over 80 unhurt, over 60 轻伤, over 20 重伤, 20 and under 濒死.
func _bands_and_crack(tree: SceneTree) -> void:
	var Band := BattleVitalityBar.Band
	check(BattleVitalityBar.band(81, 100) == Band.UNHURT and BattleVitalityBar.band(100, 100) == Band.UNHURT, "81 and 100 of 100: unhurt")
	check(BattleVitalityBar.band(80, 100) == Band.LIGHT and BattleVitalityBar.band(61, 100) == Band.LIGHT, "80 and 61: 轻伤")
	check(BattleVitalityBar.band(60, 100) == Band.HEAVY and BattleVitalityBar.band(21, 100) == Band.HEAVY, "60 and 21: 重伤")
	check(BattleVitalityBar.band(20, 100) == Band.DYING and BattleVitalityBar.band(0, 100) == Band.DYING, "20 and 0: 濒死")
	check(BattleVitalityBar.band(0, 0) == Band.UNHURT, "no maximum (a cast with no numbers): unhurt")
	check(BattleVitalityBar.band_color(81, 100) != BattleVitalityBar.band_color(80, 100) and BattleVitalityBar.band_color(61, 100) != BattleVitalityBar.band_color(60, 100) and BattleVitalityBar.band_color(21, 100) != BattleVitalityBar.band_color(20, 100), "each band its own colour")
	check(BattleVitalityBar.band_word(100) == "无碍" and BattleVitalityBar.band_word(70) == "受伤不轻" and BattleVitalityBar.band_word(50) == "伤势沉重" and BattleVitalityBar.band_word(10) == "濒死", "the four words")
	var bar := BattleVitalityBar.new()
	tree.root.add_child(bar)
	bar.max_value = 100
	bar.effective = 84
	bar.value = 83
	check(is_equal_approx(bar.crack_from(), 0.84), "the crack starts at the effective 气: %.2f" % bar.crack_from())
	check(bar.fill_color() == BattleVitalityBar.BAND_COLORS[Band.UNHURT], "83 of 100 fills in the unhurt colour")
	bar.effective = 100
	check(is_equal_approx(bar.crack_from(), 1.0), "no wound: no crack")
	bar.value = 15
	check(bar.fill_color() == BattleVitalityBar.BAND_COLORS[Band.DYING], "15 of 100 fills red")
	bar.free()


## The player's card: every track, 加力 / 法力 / 灵力 each as the numbers' rule says, no 起手
## line, nothing about being a target; the hover tells the numbers (DECISIONS「数值用到才出现」).
func _player_card(tree: SceneTree) -> void:
	var card := BattleParticipantCard.new()
	tree.root.add_child(card)
	var me: BattleParticipantProjection = _one(&"p", "雪工", false, true, false, 83, 84, 100, 0, 0, 0, 3)
	card.present(me, &"p", &"n")
	check(card._title.text == "雪工 · 你", "the player's card: name · 你: " + card._title.text)
	check(card._primary.text == "气 83/100" and card._secondary.visible and card._secondary.text == "精 50/50 · 神 50/50", "气 on its line, 精 · 神 on the player's: %s | %s" % [card._primary.text, card._secondary.text])
	check(card._powers.visible and card._powers.text == "内力 40/60", "nothing used: 内力 alone: " + card._powers.text)
	check(card.status_text().is_empty() and not card._intent.visible, "nothing to tag, no 起手 line: '%s'" % card.status_text())
	var hover: String = card.target_button.tooltip_text
	check(not hover.contains("选为目标") and card.modulate == Color.WHITE, "not a target, not dimmed: '%s'" % hover)
	check(hover.begins_with("气 83 / 有效 84 / 最大 100：") and hover.contains("精 50 / 有效 50 / 最大 50：") and hover.contains("神 50 / 有效 50 / 最大 50：") and hover.contains("内力：") and not hover.contains("法力"), "the hover tells each number: " + hover)
	check(card._vitality.effective == 84.0 and card._vitality.max_value == 100.0 and card.vitality_shown() == 83.0, "the bar: 83 of 100, the crack from 84")
	me.show_enforce = true
	card.present(me, &"p", &"n")
	check(card._powers.text == "内力 40/60 · 加力 3" and card.target_button.tooltip_text.contains("加力："), "加力 once it is set: " + card._powers.text)
	me.show_enforce = false
	me.show_mana = true
	card.present(me, &"p", &"n")
	check(card._powers.text == "内力 40/60 · 法力 0/0" and not card.target_button.tooltip_text.contains("灵力："), "法力 and 灵力 are two lines: " + card._powers.text)
	me.show_mana = false
	me.show_atman = true
	card.present(me, &"p", &"n")
	check(card._powers.text == "内力 40/60 · 灵力 0/0", "灵力 alone: " + card._powers.text)
	# A banner must keep the whole resource and the amount added to each blow.
	me._force = BattleResourceProjection.new(249, 265, 265)
	me.show_enforce = true
	card.custom_minimum_size.x = float(BattleArena.data()["panels"]["compact_width"])
	card.set_panel(BattlePresentationController.PANEL_STYLE, 0)
	card.present(me, &"p", &"n")
	var font: Font = card._powers.get_theme_font("font")
	var px: int = card._powers.get_theme_font_size("font_size")
	var room: float = card.custom_minimum_size.x - card.get_theme_stylebox("panel").get_minimum_size().x
	check(card._powers.text.replace("\n", " · ") == "内力 249/265 · 加力 3 · 灵力 0/0", "all powers retained on the short banner")
	for line: String in card._powers.text.split("\n"):
		check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room, "banner keeps whole values: " + line)
	card.free()


## An enemy's card: the 气 bar and its line, the name with the forecast's word, the tags
## and the 起手 / 要出 line; the gold border is the target, a dimmed card cannot be picked.
func _enemy_card(tree: SceneTree) -> void:
	var card := BattleParticipantCard.new()
	tree.root.add_child(card)
	var dog: BattleParticipantProjection = _one(&"n", "野狗", true, true, true, 40, 70, 100, 0, 2)
	dog.strength = CombatForecast.Verdict.FAVOURED
	dog.strength_line = "占优：你比它强一些。"
	dog.conditions = [ConditionIds.SNAKE_POISON, ConditionIds.DRUNK]
	dog.next_move_tag = CombatMoveTags.HEAVY
	dog.telegraph = "「封」字诀"
	card.present(dog, &"p", &"n")
	check(card._title.text == "野狗 · 占优", "the forecast's word after the name: " + card._title.text)
	check(not card._secondary.visible and not card._powers.visible and card._primary.text == "气 40/100", "an enemy: only 气: " + card._primary.text)
	check(card.status_text() == "忙 2 · 毒 · …+1", "two tags on the card, the rest folded: " + card.status_text())
	check(card._intent.visible and card._intent.text == "起手：重 · 要出 「封」字诀", "起手 / 要出 on their own line: " + card._intent.text)
	var hover: String = card.target_button.tooltip_text
	check(hover.begins_with("选为目标：野狗\n占优：你比它强一些。\n还有：醉") and hover.contains("蛇毒：") and hover.contains("醉了：") and hover.contains(CombatMoveTags.description(CombatMoveTags.HEAVY)) and hover.contains("破绽：快招可破。\n气 40 / 有效 70 / 最大 100："), "the hover explains the word, every tag, the move's weakness and 气's numbers: " + hover)
	# 识招 (战斗决策层 4): a move not read yet is 「？」; one who will guard says 守势.
	dog.next_move_known = false
	card.present(dog, &"p", &"n")
	check(card._intent.text == "起手：？ · 要出 「封」字诀" and card.target_button.tooltip_text.contains("还没看熟这一招。") and not card.target_button.tooltip_text.contains("破绽"), "not watched enough: 起手：？, no weakness told: " + card._intent.text)
	dog.next_move_guard = true
	card.present(dog, &"p", &"n")
	check(card._intent.text == "起手：守势 · 要出 「封」字诀" and card.target_button.tooltip_text.contains("打空了就反击"), "fight()'s gate failed: 起手：守势, the riposte explained: " + card._intent.text)
	dog.next_move_guard = false
	dog.next_move_known = true
	card.present(dog, &"p", &"n")
	check(card._intent.text == "起手：重 · 要出 「封」字诀", "read again")
	check((card.get_theme_stylebox("panel") as StyleBoxFlat).border_color == BattleParticipantCard.GOLD and card.modulate == Color.WHITE, "the current target: gold, not dimmed")
	check(card._vitality.fill_color() == BattleVitalityBar.BAND_COLORS[BattleVitalityBar.Band.HEAVY] and is_equal_approx(card._vitality.crack_from(), 0.7), "40 of 100 fills orange, the crack from 70")
	# Not the target: the ordinary border. Not targetable (dead): dimmed, 死亡, no 对手 word.
	var other: BattleParticipantProjection = _one(&"m", "疯狗", true, false, false, 0, 50, 100, 0, 0, CombatSliceLifeStatus.Value.DEAD)
	card.present(other, &"p", &"n")
	check(card._title.text == "疯狗 · 对手", "no forecast read: 对手")
	check((card.get_theme_stylebox("panel") as StyleBoxFlat).border_color != BattleParticipantCard.GOLD and card.modulate == BattleParticipantCard.DIM, "not the target, cannot be picked: ordinary border, dimmed")
	check(card.status_text() == "死亡" and card.target_button.tooltip_text.begins_with("气 0 / 有效 50 / 最大 100：") and card._intent.visible and card._intent.text.is_empty(), "死亡 alone; only 气 to hover; the 起手 line kept (empty) so the card does not jump: '%s'" % card.status_text())
	# One who fell and is held: 昏迷 and when they come to; the choice shows, so not dimmed.
	var held: BattleParticipantProjection = _one(&"k", "工匠", true, false, false, 0, 50, 100, 0, 0, CombatSliceLifeStatus.Value.UNCONSCIOUS, 0, BattleKnockoutProjection.new(3, false, false))
	card.present(held, &"p", &"n")
	check(card.status_text() == "昏迷 · 约 3 秒后醒来" and card.modulate == Color.WHITE and card.choice_row.visible, "held: 昏迷 · 约 3 秒后醒来, the choice, not dimmed: " + card.status_text())
	# Cannot act for no tagged reason (a 困 spell): 无法行动.
	var bound: BattleParticipantProjection = _one(&"b", "弟子", true, false, true, 50, 50, 100)
	card.present(bound, &"p", &"n")
	check(card.status_text() == "无法行动", "no tag says why: 无法行动: " + card.status_text())
	# The word and its line: the fight's verdict with its reason; in a 切磋 the spar's (who lands first).
	var forecast := CombatForecast.new()
	forecast.verdict = CombatForecast.Verdict.UNFAVOURED
	forecast.reason = CombatForecast.Reason.WEAPON_PARRY
	forecast.spar_verdict = CombatForecast.Verdict.FAVOURED
	var fight: BattleStrength = BattleStrength.of(forecast, "他")
	var spar: BattleStrength = BattleStrength.of(forecast, "他", true)
	check(fight.verdict == CombatForecast.Verdict.UNFAVOURED and fight.word() == "吃亏" and fight.line == "吃亏：他比你强，打起来要吃亏。他有兵刃在手，你空手难以近身。", "a fight: the verdict, the reason: " + fight.line)
	check(spar.verdict == CombatForecast.Verdict.FAVOURED and spar.word() == "占优" and spar.line == "切磋占优：你多半先打中他。", "a 切磋: the spar's verdict and line: " + spar.line)
	card.present(bound, &"p", &"n", &"b")
	check(card.status_text() == "已排定目标 · 无法行动", "the planned action's target reads a tag: " + card.status_text())
	card.free()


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
	var word: String = BattleVitalityBar.band_word(status.ratio)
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


## A move's hover: its ES2 line as the player would read it, then its tag; the keys walk
## the decision row left and right, down to the quick actions and back up to the chosen move.
func _move_hover_and_focus(tree: SceneTree) -> void:
	var first := CombatActionDefinition.new(&"es2:test/a", 0, 0, &"瘀伤", &"a", "$N使一招「古松挂月」，对准$n的$l「呼」地一拳", "", &"", CombatMoveTags.QUICK, "古松挂月")
	var second := CombatActionDefinition.new(&"es2:test/b", 0, 0, &"瘀伤", &"b", "$N挥动$w，斩向$n的$l", "", &"", CombatMoveTags.HEAVY, "斩")
	check(BattleActionPanel.move_tooltip(first) == "你使一招「古松挂月」，对准对手的要害「呼」地一拳！\n" + CombatMoveTags.description(CombatMoveTags.QUICK), "the hover: ES2's line for 你, then the tag: " + BattleActionPanel.move_tooltip(first))
	check(BattleActionPanel.move_tooltip(second).begins_with("你挥动兵刃，斩向对手的要害！\n"), "$w reads 兵刃 before a weapon is known: " + BattleActionPanel.move_tooltip(second))
	var panel := BattleActionPanel.new()
	tree.root.add_child(panel)
	var actions: Array[CombatTacticalActionInfo] = [
		CombatTacticalActionInfo.new(CombatFleeTacticalPolicy.ACTION_ID, CombatTacticalRequest.Category.FLEE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(CombatSurrenderTacticalPolicy.ACTION_ID, CombatTacticalRequest.Category.FLEE, CombatTacticalRequest.TargetRule.NONE),
	]
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100)], actions)
	projection.moves = [first, second]
	projection.turns_offered = true
	projection.manual = true
	projection.waiting = true
	projection.stances_offered = true
	projection.chosen_action_id = &"es2:test/b"
	panel.present(projection)
	var a: Button = panel.move_buttons[&"es2:test/a"]
	var b: Button = panel.move_buttons[&"es2:test/b"]
	var attack: Button = panel.stance_buttons[CombatStance.Value.ATTACK]
	var guard: Button = panel.stance_buttons[CombatStance.Value.GUARD]
	var evade: Button = panel.stance_buttons[CombatStance.Value.EVADE]
	var flee: Button = panel.first_action_button()
	var surrender: Button = panel.action_buttons[CombatSurrenderTacticalPolicy.ACTION_ID]
	check(a.tooltip_text == BattleActionPanel.move_tooltip(first) and panel.move_title(&"es2:test/a") == "古松挂月" and panel.move_sub(&"es2:test/a") == "快", "the button carries the hover, the name over the tag (no beats: the tag alone): %s / %s" % [panel.move_title(&"es2:test/a"), panel.move_sub(&"es2:test/a")])
	check(a.get_node_or_null(a.focus_neighbor_right) == b and b.get_node_or_null(b.focus_neighbor_left) == a and b.focus_neighbor_right.is_empty(), "left and right between the moves; the last move ends the row")
	check(a.get_node_or_null(a.focus_neighbor_left) == attack and attack.get_node_or_null(attack.focus_neighbor_right) == a, "left from the first move to the stance column, right from a stance to the first move")
	check(attack.get_node_or_null(attack.focus_neighbor_bottom) == guard and guard.get_node_or_null(guard.focus_neighbor_bottom) == evade and evade.get_node_or_null(evade.focus_neighbor_top) == guard and attack.focus_neighbor_top.is_empty(), "the stances walk up and down their column")
	check(a.focus_neighbor_bottom.is_empty() and b.focus_neighbor_bottom.is_empty() and FocusZone.container_of(a) == panel.move_row().get_parent(), "down from the move row: its zone gives the order straight below at the press (pad_walk_battle_test)")
	check(flee.get_node_or_null(flee.focus_neighbor_top) == b and panel.first_move_button() == b, "up from an order to the chosen move, which is where the focus lands when the fight waits")
	var manual: Button = panel.manual_button
	check(flee.get_node_or_null(flee.focus_neighbor_right) == surrender and surrender.get_node_or_null(surrender.focus_neighbor_left) == flee and surrender.get_node_or_null(surrender.focus_neighbor_right) == manual, "along the orders to 改为自动 at their end; no 收势 without the beats")
	check(manual.get_node_or_null(manual.focus_neighbor_right) == manual and manual.get_node_or_null(manual.focus_neighbor_left) == surrender and manual.get_node_or_null(manual.focus_neighbor_top) == b and flee.focus_neighbor_bottom.is_empty(), "改为自动 ends the orders' row, up to the chosen move; nothing below the orders")
	check(not panel.strip_row.visible and not panel.yield_button.visible, "ES2's one beat: no strip, no 收势")
	check((attack.get_node("Cost") as Label).text == "当前" and (guard.get_node("Cost") as Label).text.is_empty(), "a stance without a beat charge doesn't invent one")
	projection.chosen_action_id = &""
	panel.present(projection)
	check(panel.first_move_button() == a, "nothing chosen: the first move")
	check(a.find_child("Title", true, false) is MarqueeLabel, "the move's name is a marquee line")
	panel.free()


## A move name too long for its button runs like a marquee while it is pointed at (DECISIONS「各语言
## 的对白」): not pointed at, cut at its start with an ellipsis and still; pointed at, it moves until
## its end shows and comes back, never cut; a line that fits stays whole, centred and still.
func _marquee(tree: SceneTree) -> void:
	var line := MarqueeLabel.new()
	tree.root.add_child(line)
	line.set_process(false)
	line.label.add_theme_font_size_override(&"font_size", 18)
	line.size = Vector2(80.0, 24.0)
	line.label.text = "Peaks Turn, Paths Wind"
	line._process(5.0)
	check(line.overflowing() and is_zero_approx(line.offset()) and line.label.clip_text and line.label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "a long name nobody points at: cut with an ellipsis, still")
	line.active = true
	line._process(0.0)
	check(is_zero_approx(line.offset()), "pointed at: it starts at its start")
	check(not line.label.clip_text and line.label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, "pointed at: never cut with an ellipsis")
	var moved: float = 0.0
	for step: int in 40:
		line._process(0.25)
		moved = maxf(moved, line.offset())
	var hidden: float = line.label.get_theme_font(&"font").get_string_size(line.label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x - line.size.x
	check(moved >= hidden - 1.0, "it moves until its end shows: %.0f of %.0f" % [moved, hidden])
	line._process(0.6)
	line.active = false
	line._process(0.25)
	check(is_zero_approx(line.offset()) and line.label.clip_text, "pointed away mid-slide: back at its start, cut again")
	line.label.text = "Jab"
	line._process(0.25)
	check(not line.overflowing() and is_zero_approx(line.offset()) and not line.label.clip_text and line.label.size.x == line.size.x and line.label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "a name that fits: whole, centred, still")
	line.free()


## 战斗拍数 B / 战斗界面第二轮: the panel with the beats — the moves in columns by tag (快 / 重 /
## 虚 / 守), each sub line the tag with its price and never a verdict on the target's move, a
## locked or unaffordable move dimmed with why in the same place (the order never changes),
## the strip (还剩 N 手, the slots as a timeline — spent, won, given up — the dashed slot while a
## beat can be won, the sentence: 他起手, a beat's result, what a pointed move would take), the
## ring (the target's move ringed, the pointed tag lit), the 运功 menu, 收势, the panel's
## height, and the keys' hover (FocusTip) on a dimmed move.
func _beats_panel(tree: SceneTree) -> void:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var moves: Array[CombatActionDefinition] = []
	var names: Array[String] = ["峰回路转", "空山鸟语", "御风而行", "旭日东升", "金光泻地", "童子引路", "柳暗花明", "空谷秋鸿"]
	var tags: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.FEINT, CombatMoveTags.GUARD, CombatMoveTags.GUARD]
	var groups: Array[String] = ["逐", "逐", "逐", "逐", "引", "引", "守", "守"]
	for index: int in names.size():
		moves.append(CombatActionDefinition.new(StringName("es2:test/%d" % index), 0, 0, &"刺伤", StringName("m%d" % index), "$N使一招「%s」" % names[index], "", &"", tags[index], names[index], groups[index]))
	var panel := BattleActionPanel.new()
	tree.root.add_child(panel)
	var recover: StringName = CombatExertTacticalPolicy.action_id_for(&"recover")
	var refresh: StringName = CombatExertTacticalPolicy.action_id_for(&"refresh")
	var actions: Array[CombatTacticalActionInfo] = [
		CombatTacticalActionInfo.new(CombatFleeTacticalPolicy.ACTION_ID, CombatTacticalRequest.Category.FLEE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(CombatSurrenderTacticalPolicy.ACTION_ID, CombatTacticalRequest.Category.TACTICAL_DEFENSE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(recover, CombatTacticalRequest.Category.INTERNAL_FORCE, CombatTacticalRequest.TargetRule.NONE),
		CombatTacticalActionInfo.new(refresh, CombatTacticalRequest.Category.INTERNAL_FORCE, CombatTacticalRequest.TargetRule.NONE, true, "内力不够"),
		CombatTacticalActionInfo.new(&"perform.counterattack", CombatTacticalRequest.Category.MARTIAL_SPECIAL, CombatTacticalRequest.TargetRule.CURRENT_HOSTILE),
	]
	var foe: BattleParticipantProjection = _one(&"n", "店小二", true, true, true, 80, 80, 100)
	foe.beats = CombatRoundBeats.new(&"n", 2)
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100), foe], actions)
	projection.moves = moves
	projection.turns_offered = true
	projection.manual = true
	projection.waiting = true
	projection.stances_offered = true
	projection.beat_rules = rules
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.round_running = false
	projection.opponent_tag = CombatMoveTags.GUARD
	projection.player_earn = CombatSchoolSkeleton.EARN_OPPONENT_MISSED
	for move: CombatActionDefinition in moves:
		projection.move_costs[move.action_id] = rules.cost_of_tag(move.tag)
	projection.action_costs = {&"perform.counterattack": 2, CombatFleeTacticalPolicy.ACTION_ID: 1, CombatSurrenderTacticalPolicy.ACTION_ID: 0, recover: 1, refresh: 1}
	projection.action_beats = {&"perform.counterattack": 2, CombatFleeTacticalPolicy.ACTION_ID: 1, CombatSurrenderTacticalPolicy.ACTION_ID: 0, recover: 2, refresh: 2}
	panel.present(projection)
	var order: Array[StringName] = panel.move_order()
	check(order == ([&"es2:test/0", &"es2:test/2", &"es2:test/1", &"es2:test/3", &"es2:test/4", &"es2:test/5", &"es2:test/6", &"es2:test/7"] as Array[StringName]), "the moves stand in columns by tag (快 / 重 / 虚 / 守), each column in the set's order: %s" % str(order))
	check(panel.column_tags() == ([CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.GUARD] as Array[StringName]), "four columns, no empty 平")
	var lead: Button = panel.move_buttons[&"es2:test/0"]
	check(lead.get_node_or_null(lead.focus_neighbor_right) == panel.move_buttons[&"es2:test/2"] and panel.move_buttons[&"es2:test/2"].get_node_or_null(panel.move_buttons[&"es2:test/2"].focus_neighbor_right) == panel.move_buttons[&"es2:test/1"] and panel.stance_buttons[CombatStance.Value.ATTACK].get_node_or_null(panel.stance_buttons[CombatStance.Value.ATTACK].focus_neighbor_right) == lead, "the keys walk the columns as laid out, the stances enter at the head")
	check(panel._move_ridges[&"es2:test/0"].color == BattleBeatChips.COLORS[CombatMoveTags.QUICK] and panel._move_ridges[&"es2:test/4"].color == BattleBeatChips.COLORS[CombatMoveTags.FEINT], "each column its tag's colour")
	check(panel.move_sub(&"es2:test/0") == "快 · 1 拍" and panel.move_sub(&"es2:test/6") == "守 · 1 拍" and panel.move_sub(&"es2:test/1") == "重 · 2 拍" and panel.move_sub(&"es2:test/4") == "虚 · 1 拍", "the sub lines say the tag and its price, never 克他这招 against the target's 守: %s | %s | %s" % [panel.move_sub(&"es2:test/4"), panel.move_sub(&"es2:test/6"), panel.move_sub(&"es2:test/1")])
	check(BattleActionPanel.sub_line(CombatMoveTags.QUICK, 1, true) == "快 · 1 拍" and BattleActionPanel.sub_line(CombatMoveTags.QUICK, 1, false) == "快", "sub_line: the price with the beats, the tag alone without")
	check(panel.strip_row.visible and panel.chips.slots() == ([&"", &""] as Array[StringName]) and panel._left_word.text == "还剩 2 拍" and panel.yield_button.visible and not panel.yield_button.disabled, "the strip: 还剩 2 拍 and two free slots; 收势 offered while the fight waits")
	check(panel.chips.earnable() and panel.chips.earn_hint() == "对方打空得 1 拍", "封山's dashed slot says how a third is won: " + panel.chips.earn_hint())
	check(panel.strip_text.text == "他起手：守" and panel.ring.visible and panel.ring.marked() == CombatMoveTags.GUARD and panel.ring.lit().is_empty(), "the sentence names the target's next move, the ring rings it and lights nothing: " + panel.strip_text.text)
	foe.next_move_guard = true
	foe.next_move_known = false
	projection.opponent_tag = &""
	panel.present(projection)
	check(panel.strip_text.text == "他起手：守势" and panel.ring._guarding, "the card and the strip both show guarding even before the move is recognised")
	foe.next_move_guard = false
	panel.present(projection)
	check(panel.strip_text.text == "他起手：？" and not panel.ring._guarding, "without the stance the unseen tag stays unknown")
	foe.next_move_known = true
	projection.opponent_tag = CombatMoveTags.GUARD
	panel.present(projection)
	# Pointing: the ghost over the slots and the sentence; the ring lights the tag's arrows.
	panel._point(&"es2:test/1")
	check(panel.chips.preview() == [2, true] and panel.strip_text.text == "空山鸟语占 2 拍，出完你这回合没拍了，他连出 2 拍" and panel.ring.lit() == CombatMoveTags.HEAVY, "a 重 pointed at: two slots ghosted, what it costs, the ring lights 重: " + panel.strip_text.text)
	# 战斗观感 C: the button pointed at says what its tag does to his opening (重 beats 守), and only it.
	var heavy_plaque := panel.move_buttons[&"es2:test/1"] as BattleMovePlaque
	var quick_plaque := panel.move_buttons[&"es2:test/0"] as BattleMovePlaque
	check(heavy_plaque != null and heavy_plaque.pointed() and heavy_plaque.verdict == 1 and panel.ring.verdict() == 1 and not quick_plaque.pointed() and quick_plaque.verdict == 0, "the 重 pointed at beats his 守: 克 on it and on the ring, nothing on the others")
	panel._unpoint(&"es2:test/1")
	check(panel.chips.preview() == [0, true] and panel.strip_text.text == "他起手：守" and panel.ring.lit().is_empty(), "pointing away clears it")
	check(not heavy_plaque.pointed() and heavy_plaque.verdict == 0 and panel.ring.verdict() == 0, "and the 克 with it")
	panel._point(&"es2:test/4")
	check((panel.move_buttons[&"es2:test/4"] as BattleMovePlaque).verdict == -1 and panel.ring.verdict() == -1, "a 虚 against his 守: 怕")
	panel._unpoint(&"es2:test/4")
	check(BattleCounterRing.verdict_of(CombatMoveTags.QUICK, CombatMoveTags.GUARD) == 0 and BattleCounterRing.verdict_of(CombatMoveTags.QUICK, &"") == 0 and BattleCounterRing.verdict_of(&"", CombatMoveTags.GUARD) == 0, "neither beats the other, or one is not known: no verdict")
	panel._point(&"es2:test/4")
	check(panel.strip_text.text == "金光泻地占 1 拍，出完还剩 1 拍", "a 1-手 move: " + panel.strip_text.text)
	panel._unpoint(&"es2:test/4")
	panel.focus_quietly(panel.move_buttons[&"es2:test/1"])
	check(panel.strip_text.text == "他起手：守" and panel.chips.preview() == [0, true], "the battle's own focus on a move points at nothing: " + panel.strip_text.text)
	panel.move_buttons[&"es2:test/1"].release_focus()
	panel._point(&"es2:test/0")
	panel._move_pressed(&"es2:test/0")
	check(panel.strip_text.text == "他起手：守" and panel.chips.preview() == [0, true], "pressing the move clears the pointing")
	# 节拍填格: the feel off, a move taken fills its slot when the record shows it (no effect);
	# on, its beat flies from its button and fills the slot now, the count following once it is full.
	check(not panel.fill_beat(&"es2:test/1") and panel.chips.pending_count() == 0 and not panel.beat_fill.playing(), "the feel off: no fill, nothing held")
	TestFeel.use()
	check(panel.fill_beat(&"es2:test/1") and panel.chips.pending_count() == 2 and panel.beat_fill.playing(), "a 重 taken: its two slots held, the fill playing")
	# 飞牌盖印: the button is the hollow its plaque left while it flies, whole again once it has landed.
	heavy_plaque._process(0.2)
	check(heavy_plaque.gone() == 1.0, "the plaque is away from its button: %s" % heavy_plaque.gone())
	heavy_plaque._process(1.0)
	check(heavy_plaque.gone() == 0.0, "and back once the stamp has settled")
	check(panel._left_word.text == "还剩 2 拍", "while it fills the count waits: " + panel._left_word.text)
	# The 重 resolves the next frame and closes the round: the strip waits for the fill.
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.last_round_beats = CombatRoundBeats.new(&"p", 2)
	projection.last_round_beats.spend(CombatMoveTags.HEAVY, 2)
	panel.present(projection)
	check(panel.chips.pending_count() == 2 and panel.chips._shown_slots() == ([CombatMoveTags.HEAVY, CombatMoveTags.HEAVY] as Array[StringName]) and panel._left_word.text == "还剩 2 拍", "the round closed under the fill: the two slots still filling, the count still 2: " + panel._left_word.text)
	panel.beat_fill.advance(1.0)
	check(not panel.beat_fill.playing() and panel.chips.pending_count() == 0 and panel.chips.slots() == ([&"", &""] as Array[StringName]) and panel._left_word.text == "还剩 2 拍", "full: the new round shows, fresh slots: " + panel._left_word.text)
	# A beat the record has not caught up with when the fill is full: held, the count less it.
	check(panel.fill_beat(&"es2:test/0") and panel.chips.pending_count() == 1, "a 快 taken: one slot held")
	panel.beat_fill.advance(1.0)
	check(panel.chips.pending_count() == 1 and panel._left_word.text == "还剩 1 拍", "full before the record: still held, the count less it: " + panel._left_word.text)
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	projection.round_running = true
	projection.waiting = false
	panel.present(projection)
	check(panel.chips.pending_count() == 0 and panel.chips.slots() == ([CombatMoveTags.QUICK, &""] as Array[StringName]) and panel._left_word.text == "还剩 1 拍", "the record has it: the record's slot: " + panel._left_word.text)
	TestFeel.restore()
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.last_round_beats = null
	projection.round_running = false
	projection.waiting = true
	panel.present(projection)
	check(panel.chips.slots() == ([&"", &""] as Array[StringName]) and panel._left_word.text == "还剩 2 拍", "a new round: fresh slots")
	# The orders: the perform with its price, the exerts in one 运功 menu, 逃跑 and 投降 small at the end.
	var row: Array[String] = []
	for child: Node in panel._actions.get_children():
		if (child as Button).visible:
			row.append((child as Button).text)
	check(row == ["封字诀", "运功", "逃跑", "投降"], "the order row: the perform by its own word, 运功, then 逃跑 and 投降: %s" % str(row))
	check(panel.exert_items() == ([recover, refresh] as Array[StringName]) and not panel.exert_menu.disabled and panel.exert_menu.get_popup().is_item_disabled(1) and panel.exert_menu.get_popup().get_item_text(0) == "运功恢复气 · 2 拍", "both exerts in the menu, each with the beats it takes in all, the one that cannot run greyed: %s" % panel.exert_menu.get_popup().get_item_text(0))
	check(panel.exert_menu.get_popup().get_item_tooltip(0).ends_with("一共占 2 拍：出手 1 拍，之后自己还要忙 1 拍。"), "its hover says how much of that is the busy after it: %s" % panel.exert_menu.get_popup().get_item_tooltip(0))
	var counter: Label = panel.action_buttons[&"perform.counterattack"].get_node("Cost") as Label
	var surrender: Label = panel.action_buttons[CombatSurrenderTacticalPolicy.ACTION_ID].get_node("Cost") as Label
	check(counter.text == "2拍" and surrender.text.is_empty() and panel.action_buttons[CombatSurrenderTacticalPolicy.ACTION_ID].theme_type_variation == &"ChipButton" and panel.first_action_button() == panel.action_buttons[&"perform.counterattack"], "an order's price in its corner; 投降 costs nothing and reads small; the first action is the row's first (the perform), not 逃跑")
	var chosen: Array[StringName] = []
	panel.action_requested.connect(func(id: StringName) -> void: chosen.append(id))
	panel._exert_chosen(0)
	panel._exert_chosen(1)
	check(chosen == ([recover] as Array[StringName]), "a 运功 item asks for its exert; a greyed one does nothing: %s" % str(chosen))
	check(BattleActionPanel.pointed_line("「玄羽乱舞」", 1, 2, -1, 2) == "「玄羽乱舞」占 2 拍，出完你这回合没拍了", "玄羽乱舞 is priced 1 and takes 2 in all (its busy): " + BattleActionPanel.pointed_line("「玄羽乱舞」", 1, 2, -1, 2))
	check(BattleActionPanel.pointed_line("施法「紫光」", 1, 2, 2, 3) == "施法「紫光」占 3 拍，出完你这回合没拍了，他连出 2 拍；下回合起还要忙 1 拍", "a bolt takes 3: this round's two and one of the next: " + BattleActionPanel.pointed_line("施法「紫光」", 1, 2, 2, 3))
	check(BattleActionPanel.pointed_line("施法「紫光」", 1, 1, 2, 3) == "施法「紫光」占 3 拍，出完你这回合没拍了，他连出 2 拍；下回合起还要忙 2 拍", "on the round's last beat two of the next: " + BattleActionPanel.pointed_line("施法「紫光」", 1, 1, 2, 3))
	check(BattleActionPanel.pointed_line("恢复气", 1, 3, 2, 2) == "恢复气占 2 拍，出完还剩 1 拍", "with a won beat one is left: " + BattleActionPanel.pointed_line("恢复气", 1, 3, 2, 2))
	check(BattleActionPanel.result_line(CombatEncounterScheduler.SPENT_BUSY, CombatMoveTags.GUARD) == "这一拍你在忙", "a beat lost to busy reads as such")
	check(BattleActionPanel.pointed_line("「封」字诀", 2, 2, -1, 2) == "「封」字诀占 2 拍，出完你这回合没拍了", "a busy within the price is not mentioned")
	check(panel._queue.text == "等你出招", "the last row: 等你出招 alone: " + panel._queue.text)
	check(panel.get_combined_minimum_size().y <= 240.0 and panel.get_combined_minimum_size().x <= 1256.0, "eight moves, the orders and the ring fit 1280×720's panel: %s" % panel.get_combined_minimum_size())
	# Mid-round: a 虚 spent against his 守 (被克 on the ring), one beat left, the 重 moves 拍不够
	# and a 荒山-style lock 够不着: dimmed in place, the row's order the same.
	projection.round_running = true
	projection.player_beats.spend(CombatMoveTags.FEINT, 1, CombatMoveTags.GUARD, -1) # The resolver's record: his 守 countered it.
	projection.opponent_tag = CombatMoveTags.FEINT
	projection.unaffordable_moves = {&"es2:test/1": "拍不够", &"es2:test/3": "拍不够"}
	projection.locked_moves = {&"es2:test/2": "够不着"}
	panel.present(projection)
	check(panel.move_order() == order, "the order never changes")
	var heavy: Button = panel.move_buttons[&"es2:test/1"]
	var locked: Button = panel.move_buttons[&"es2:test/2"]
	check(heavy.disabled and panel.move_sub(&"es2:test/1") == "拍不够" and heavy.tooltip_text == "拍不够" and locked.disabled and panel.move_sub(&"es2:test/2") == "够不着" and not panel.move_buttons[&"es2:test/0"].disabled, "the 重 dimmed 拍不够, the locked one 够不着, the 快 bright")
	check(panel.chips.slots() == ([CombatMoveTags.FEINT, &""] as Array[StringName]) and panel._left_word.text == "还剩 1 拍", "the first slot took the 虚's colour, one left")
	check(panel.strip_text.text == "你出虚，对上他的守 · 被克　他起手：虚", "the beat's result as the resolver recorded it, then his next: " + panel.strip_text.text)
	# 战斗拍数 E: his beats spent and one left to the player — the sentence says so.
	foe.beats.spend(CombatMoveTags.QUICK, 1)
	foe.beats.spend(CombatMoveTags.QUICK, 1)
	panel.present(projection)
	check(panel.strip_text.text == "你出虚，对上他的守 · 被克　他没拍了，你还有 1 拍　他起手：虚", "he has no move left this round, the player one: " + panel.strip_text.text)
	foe.beats = CombatRoundBeats.new(&"n", 2)
	panel.present(projection)
	panel._point(&"es2:test/1")
	check(panel.chips.preview() == [2, false] and panel.strip_text.text == "不够：空山鸟语要 2 拍，你还剩 1 拍", "a 重 with one left: the ghost red, the sentence says why: " + panel.strip_text.text)
	panel._unpoint(&"es2:test/1")
	check(panel.first_move_button() == panel.move_buttons[&"es2:test/0"], "the focus lands on the first move the player may press")
	# A 守 against his 虚 and a beat won: a third slot, gold-edged, from 隙; no dashed slot then.
	projection.player_beats.spend(CombatMoveTags.GUARD, 1, CombatMoveTags.FEINT, 1)
	projection.player_beats.earn(CombatSchoolSkeleton.EARN_OPPONENT_MISSED, 1)
	projection.opponent_tag = CombatMoveTags.QUICK
	panel.present(projection)
	check(panel.chips.slots() == ([CombatMoveTags.FEINT, CombatMoveTags.GUARD, &""] as Array[StringName]) and panel.chips._earned == ([CombatSchoolSkeleton.EARN_OPPONENT_MISSED] as Array[StringName]) and not panel.chips.sliding() and not panel.chips.earnable(), "the won slot joins the groove (the feel off: no slide), the dashed one goes")
	check(panel.strip_text.text == "你出守，对上他的虚 · 克！ · 多一拍（隙）　他起手：快", "克 and the beat won: " + panel.strip_text.text)
	projection.player_beats.yield_rest()
	projection.waiting = false
	panel.present(projection)
	check(panel.chips.slots() == ([CombatMoveTags.FEINT, CombatMoveTags.GUARD, BattleBeatChips.YIELDED] as Array[StringName]) and panel.yield_button.disabled and panel._left_word.text == "没拍了", "收势: the slot left struck through; nothing to give up while the round plays")
	# Between rounds: fresh slots, the dashed one back.
	projection.round_running = false
	projection.waiting = true
	projection.last_round_beats = projection.player_beats
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	panel.present(projection)
	check(panel.chips.slots() == ([&"", &""] as Array[StringName]) and panel.chips.earnable() and panel._left_word.text == "还剩 2 拍", "a new round: fresh slots, the dashed one back")
	# The keys' hover: a dimmed move walked to tells why (FocusTip).
	projection.round_running = true
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	panel.present(projection)
	var support := PadSupport.new()
	tree.root.add_child(support)
	var tip: FocusTip = support.focus_tip
	await tree.process_frame
	panel.move_buttons[&"es2:test/2"].grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.physical_keycode = KEY_RIGHT
	key.pressed = true
	Input.parse_input_event(key)
	await tree.process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await tree.process_frame
	tip._process(FocusTip.DELAY_SECONDS)
	check(tree.root.gui_get_focus_owner() == heavy and tip.panel.visible and tip._text.text == "拍不够", "right from the last 快 lands on the dimmed 重 and the keys' hover says 拍不够: '%s'" % tip._text.text)
	support.free()
	projection.beat_rules = CombatBeatRules.new(2, {CombatBeatRules.COST_STANCE: 2})
	projection.stance = CombatStance.Value.GUARD
	panel.present(projection)
	var attack_caption: Label = panel.stance_buttons[CombatStance.Value.ATTACK].get_node("Cost")
	var guard_caption: Label = panel.stance_buttons[CombatStance.Value.GUARD].get_node("Cost")
	check(attack_caption.text == "耗2拍" and guard_caption.text == "当前", "the active mark follows the stance and the others use the configured change price")
	panel.set_compact(true)
	check(attack_caption.text == "耗2拍" and guard_caption.text == "当前姿态", "the stance heading survives a resize without waiting for another order")
	await _closed_up(tree, panel, heavy)
	panel.free()


## DECISIONS「战斗一排」: closed up the flow bar is no row of its own. Its stamp heads the
## strip's row (which leaves the moves' column for the panel's whole width), what its stop is
## about leads the strip's sentence, the count stands after the slots and gives its room to a
## long sentence; the full layout takes everything back.
func _one_row(tree: SceneTree, panel: BattleActionPanel, heavy: Button) -> void:
	var bar := BattleFlowBar.new()
	tree.root.add_child(bar)
	bar.shown = true
	panel.host_flow(bar)
	await tree.process_frame
	var row: HBoxContainer = panel.strip_row
	check(bar.lent() and not bar.visible and panel.flow_parts == bar and row.get_parent() == panel._rows.get_parent() and row.get_index() == 0, "one row: the strip's row heads the board, the bar is hidden")
	check(bar._seal.get_parent() == row and bar._seal.get_index() == 0 and bar._order.get_parent() == row and bar._cycle.get_parent() == row and bar._order.get_index() > panel.strip_text.get_index() and bar._cycle.get_index() > bar._order.get_index(), "one row: the stamp first; the turn order and the preference after the sentence")
	check(panel.chips.get_index() < panel._left_word.get_index() and panel._left_word.get_index() < panel.strip_text.get_index() and panel.manual_button.get_index() > bar._cycle.get_index(), "one row: the slots, the count, the sentence; 全自动 at its end")
	var plain: String = panel.strip_text.text
	check(plain.ends_with("他起手：快") and not plain.contains("重招"), "one row: a plain stop adds nothing to the sentence: " + plain)
	bar.strip_note = "商人 · 重招 → 雪工"
	panel.flow_changed()
	check(panel.strip_text.text == "商人 · 重招 → 雪工　" + plain, "one row: what the stop is about leads the sentence: " + panel.strip_text.text)
	# The sentence first: the count stands while the words have their room, and gives it up.
	var font: Font = panel.strip_text.get_theme_font("font")
	var px: int = panel.strip_text.get_theme_font_size("font_size")
	panel.size.x = 1280.0
	for frame: int in 3:
		await tree.process_frame
	check(panel._left_word.visible and font.get_string_size(panel.strip_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= panel.strip_text.size.x, "one row, wide: the count and the whole sentence (%d wide)" % int(panel.strip_text.size.x))
	var fixed: float = row.size.x - panel.strip_text.size.x - panel._left_word.size.x
	panel.size.x = panel.size.x - row.size.x + fixed + font.get_string_size(panel.strip_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 8.0
	for frame: int in 3:
		await tree.process_frame
	check(not panel._left_word.visible and font.get_string_size(panel.strip_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= panel.strip_text.size.x + 0.5, "one row, no room for both: the count goes, the sentence stands whole (%d in %d)" % [int(font.get_string_size(panel.strip_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x), int(panel.strip_text.size.x)])
	var slots_at: float = panel.chips.position.x
	bar.strip_note = ""
	panel.flow_changed()
	await tree.process_frame
	check(panel._left_word.visible and is_equal_approx(panel.chips.position.x, slots_at), "one row: the count is back with the short sentence, the slots where they were")
	# The full layout: the bar takes its pieces back, the strip its place and its count first.
	panel.set_compact(false)
	panel.host_flow(bar)
	await tree.process_frame
	check(not bar.lent() and panel.flow_parts == null and bar._seal.get_parent() == bar and bar._seal.get_index() == 0 and bar._lock.get_index() == 2 and bar._order.get_index() == 3 and not bar._cycle.visible, "full: the bar has its pieces back in their order")
	check(row.get_parent() == panel.decision_area and row.get_index() == 0 and panel._left_word.get_index() == 0 and panel._left_word.visible and panel.manual_button.get_parent() == panel._orders, "full: the strip in the moves' column, the count before the slots")
	bar.free()
	panel.set_compact(true)
	panel.size.x = 0.0
	await tree.process_frame


## DECISIONS「小屏战斗排法」: closed up nothing is set in a smaller face. The moves stand in two
## rows of one-line plaques, a price is lozenges, there is no counter ring, and the move pointed
## at has its card over the panel (its whole name, tag and price, why it is dimmed, its lines);
## the full layout comes back whole.
func _closed_up(tree: SceneTree, panel: BattleActionPanel, heavy: Button) -> void:
	tree.root.gui_release_focus()
	panel.position.y = 320.0
	await tree.process_frame
	var attack: Button = panel.stance_buttons[CombatStance.Value.ATTACK]
	var guard: Button = panel.stance_buttons[CombatStance.Value.GUARD]
	check(panel.move_rows() == 2 and panel.stance_column.visible and attack.get_parent() == panel.stance_column, "closed up: the moves in two rows, the stances in their column")
	check(not (attack.get_node("Cost") as Label).visible and int(attack.get_meta(BattleActionPanel.PIPS, 0)) == 2 and int(guard.get_meta(BattleActionPanel.PIPS, 0)) == 0, "a stance's price is two lozenges, the one held has none")
	var wrong: Array[String] = []
	for id: StringName in panel.move_buttons:
		var plaque := panel.move_buttons[id] as BattleMovePlaque
		var sub := plaque.find_child("Sub", true, false) as Control
		if not plaque.single_line or not plaque.tooltip_text.is_empty() or sub.is_visible_in_tree() or plaque.custom_minimum_size != BattleActionPanel.COMPACT_MOVE_SIZE:
			wrong.append(String(id))
	check(wrong.is_empty(), "every move a one-line plaque without a hover of its own: %s" % [wrong])
	var small: Array[String] = []
	for node: Node in panel.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or not (control is Label or control is Button):
			continue
		# (This suite runs without the game's theme: a face the panel sets itself is an override.)
		if control.has_theme_font_size_override("font_size") and control.get_theme_font_size("font_size") < GameTheme.BODY_SIZE and not String(control.get("text")).is_empty():
			small.append("%s '%s'" % [control.name, control.get("text")])
	check(small.is_empty(), "no word of the panel in a face under %d: %s" % [GameTheme.BODY_SIZE, small])
	check(not panel.ring.visible and not panel.card.shown(), "no counter ring; no card while nothing is pointed at")
	await _one_row(tree, panel, heavy)
	heavy.grab_focus()
	await tree.process_frame
	var id: StringName = panel.move_buttons.find_key(heavy)
	check(panel.card.shown() and panel.card.title() == panel.move_title(id), "the move pointed at has its card: '%s'" % panel.card.title())
	check(panel.card._reason.visible and panel.card._reason.text == "拍不够" and panel.card._sub.text == "重 · 2 拍", "the card says its tag and price and why it cannot be pressed: %s / %s" % [panel.card._sub.text, panel.card._reason.text])
	for frame: int in 12:
		await tree.process_frame
	check(panel.card.get_global_rect().end.y <= panel.get_global_rect().position.y and panel.card.position.y >= 0.0 and panel.card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "open, the card stands above the panel and takes no mouse: %s over %s" % [panel.card.get_global_rect(), panel.get_global_rect().position.y])
	var other: Button = panel.move_buttons[&"es2:test/0"]
	other.grab_focus()
	await tree.process_frame
	check(panel.card.shown() and panel.card.title() == panel.move_title(&"es2:test/0") and not panel.card._reason.visible and panel.card._text.text == BattleActionPanel.move_tooltip(panel._projection.moves[0]), "the next move's card at once, with its own lines")
	other.release_focus()
	await tree.process_frame
	check(not panel.card.shown(), "nothing pointed at: the card is put away")
	heavy.grab_focus()
	await tree.process_frame
	panel.set_compact(false)
	await tree.process_frame
	check(not panel.card.shown() and panel.move_rows() == 1 and heavy.tooltip_text == "拍不够" and not (heavy as BattleMovePlaque).single_line and (attack.get_node("Cost") as Label).visible, "the full layout back: one row, two-line plaques with their hovers, captions, no card")
	# The orders too long for their room: 逃跑 and 投降 behind 「…」, in the same face; back when they fit.
	var flee: Button = panel.action_buttons[CombatFleeTacticalPolicy.ACTION_ID]
	var surrender: Button = panel.action_buttons[CombatSurrenderTacticalPolicy.ACTION_ID]
	var row := panel._orders.get_parent() as Control
	for closed: bool in [true, false]:
		panel.set_compact(closed)
		panel.size = Vector2(1280, panel.get_combined_minimum_size().y)
		# (The slip turns with the panel's width: the row has its room a few frames later.)
		for frame: int in 6:
			await tree.process_frame
		check(flee.visible and surrender.visible and not panel.fold_menu.visible and panel._orders_need() <= row.size.x, "%s: the orders fit their row (%d in %d), 逃跑 and 投降 on their own buttons" % ["closed up" if closed else "full", panel._orders_need(), row.size.x])
		var needed: float = panel._orders_need()
		var first: Button = panel.first_action_button()
		var was: float = first.custom_minimum_size.x
		first.custom_minimum_size.x = first.size.x + row.size.x - needed + 40.0
		panel.present(panel._projection)
		await tree.process_frame
		var popup: PopupMenu = panel.fold_menu.get_popup()
		check(not flee.visible and not surrender.visible and panel.fold_menu.visible and popup.item_count == 2 and popup.get_item_text(0).begins_with(panel.catalog.label_for(CombatFleeTacticalPolicy.ACTION_ID)), "%s, 40 short: both behind 「…」, 运功 still its own (%d in %d)" % ["closed up" if closed else "full", panel._orders_need(), row.size.x])
		check(not panel.fold_menu.has_theme_font_size_override("font_size") and not first.has_theme_font_size_override("font_size") and panel._orders_need() <= row.size.x, "the row keeps its face and fits, its status words whole (%d in %d)" % [panel._orders_need(), row.size.x])
		check(panel._orders_line().has(panel.fold_menu) and not panel._orders_line().has(flee), "the keys walk to 「…」, not to what it holds")
		panel.fold_menu.grab_focus()
		panel.present(panel._projection)
		await tree.process_frame
		check(panel.fold_menu.has_focus(), "refreshing the orders keeps focus on 「…」 until the player confirms")
		# At the bottom of the screen Godot would clamp the list under the opening click.
		var previous_y: float = panel.position.y
		panel.position.y += tree.root.get_visible_rect().end.y - panel.fold_menu.get_global_rect().end.y
		panel.fold_menu.show_popup()
		for frame: int in 3:
			panel.present(panel._projection)
			await tree.process_frame
		check(panel.menu_open(), "refreshing the orders leaves the list open for mouse and pad selection")
		check(popup.position.y + popup.size.y <= panel.fold_menu.get_global_rect().position.y, "the list opens above 「…」 so a release cannot choose a command")
		popup.hide()
		panel.position.y = previous_y
		var asked: Array[StringName] = []
		var note := func(id: StringName) -> void: asked.append(id)
		panel.action_requested.connect(note)
		popup.id_pressed.emit(0)
		panel.action_requested.disconnect(note)
		check(asked == ([CombatFleeTacticalPolicy.ACTION_ID] as Array[StringName]) or panel.is_asking(), "its first item is 逃跑: %s" % [asked])
		if panel.is_asking():
			panel.prompt.cancel()
			await tree.process_frame
		# Longer still: the exerts go behind 「…」 too, before 逃跑 and 投降; 运功's own button is not shown.
		first.custom_minimum_size.x += 120.0
		panel.present(panel._projection)
		await tree.process_frame
		check(not panel.exert_menu.visible and popup.item_count == 4 and popup.get_item_text(0).begins_with(panel.catalog.label_for(panel.exert_items()[0])) and popup.is_item_disabled(1) and popup.get_item_tooltip(1) == "内力不够", "%s, 160 short: the exerts behind 「…」 as well, greyed with why: %d items" % ["closed up" if closed else "full", popup.item_count])
		first.custom_minimum_size.x -= 120.0
		panel.present(panel._projection)
		await tree.process_frame
		check(panel.exert_menu.visible and popup.item_count == 2 and panel.fold_menu.visible, "the row can unfold 运功 alone again")
		first.custom_minimum_size.x = was
		panel.present(panel._projection)
		await tree.process_frame
		check(flee.visible and panel.exert_menu.visible and not panel.fold_menu.visible, "the row fits again: 逃跑 and 运功 back on their own buttons (%d in %d)" % [panel._orders_need(), row.size.x])


## 师娘彩蛋第二批 Z1 (DECISIONS「春风快意刀 · 连」): a 连 school's dashed slot says how a third
## is won; a move pointed at after the round's first beat says whether it links (换了招: what
## is left counts the hand it wins) or not (同一招); the cap reached, nothing is said.
func _chain_strip(tree: SceneTree) -> void:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var moves: Array[CombatActionDefinition] = []
	var names: Array[String] = ["远山伴人痴", "春风拂人醉", "飞花逐人香", "彩蝶灼人衣"]
	var tags: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.GUARD]
	var groups: Array[String] = ["撩", "劈", "撩", "护"]
	for index: int in names.size():
		moves.append(CombatActionDefinition.new(StringName("es2:chain/%d" % index), 0, 0, &"割伤", StringName("c%d" % index), "$N使一招「%s」" % names[index], "", &"", tags[index], names[index], groups[index]))
	var panel := BattleActionPanel.new()
	tree.root.add_child(panel)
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
	panel.present(projection)
	check(panel.chips.earnable() and panel.chips.earn_hint() == "换招连打得 1 拍", "春风快意刀's dashed slot: " + panel.chips.earn_hint())
	panel._point(&"es2:chain/0")
	check(panel.strip_text.text == "远山伴人痴占 1 拍，出完还剩 1 拍", "the round's first beat: nothing to link from: " + panel.strip_text.text)
	panel._unpoint(&"es2:chain/0")
	# One beat played (远山伴人痴), one left.
	projection.round_running = true
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	projection.player_chain_last = &"es2:chain/0"
	panel.present(projection)
	panel._point(&"es2:chain/2")
	check(panel.strip_text.text == "飞花逐人香占 1 拍，出完还剩 1 拍；换了招，多得 1 拍（连）", "another move links: what is left counts the hand it wins: " + panel.strip_text.text)
	panel._unpoint(&"es2:chain/2")
	panel._point(&"es2:chain/0")
	check(panel.strip_text.text == "远山伴人痴占 1 拍，出完你这回合没拍了，他连出 2 拍；同一招，连不上", "the same move again links nothing: " + panel.strip_text.text)
	panel._unpoint(&"es2:chain/0")
	panel._point(&"es2:chain/1")
	check(panel.strip_text.text == "不够：春风拂人醉要 2 拍，你还剩 1 拍", "a move the hand left cannot pay says only that (the hand it would win comes after it is paid): " + panel.strip_text.text)
	panel._unpoint(&"es2:chain/1")
	# The 连 won: the cap reached, nothing more to say.
	projection.player_beats.earn(CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE, rules.earned_beat_cap)
	projection.player_chain_last = &"es2:chain/2"
	panel.present(projection)
	panel._point(&"es2:chain/3")
	check(not panel.chips.earnable() and not panel.strip_text.text.contains("（连）") and not panel.strip_text.text.contains("连不上"), "the cap reached: no dashed slot, no word of 连: " + panel.strip_text.text)
	panel._unpoint(&"es2:chain/3")
	# A school of another way never says it.
	projection.player_earn = CombatSchoolSkeleton.EARN_OPPONENT_MISSED
	projection.player_beats = CombatRoundBeats.new(&"p", 2)
	projection.player_beats.spend(CombatMoveTags.QUICK, 1)
	projection.player_chain_last = &"es2:chain/0"
	panel.present(projection)
	panel._point(&"es2:chain/2")
	check(not panel.strip_text.text.contains("（连）") and not panel.strip_text.text.contains("连不上"), "封山 pointing at another move: no 连: " + panel.strip_text.text)
	panel.free()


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


## An enemy's card with the beats: the plan's seals (the settled beat's word, ？ for each
## read beat; the perform's word, 守 for 守势, ？ unread), the 打法词 after the forecast's word
## once known, the beats left while the round runs.
func _stamps_and_style_word(tree: SceneTree) -> void:
	var card := BattleParticipantCard.new()
	tree.root.add_child(card)
	var dog: BattleParticipantProjection = _one(&"n", "柳绘心", true, true, true, 90, 100, 100)
	dog.strength = CombatForecast.Verdict.UNFAVOURED
	dog.next_move_tag = CombatMoveTags.HEAVY
	dog.beat_plan_tags = [CombatMoveTags.HEAVY, CombatMoveTags.QUICK]
	dog.beat_plan_confirmed = 1
	card.present(dog, &"p", &"n")
	check(card.stamps.first_text() == "重" and card.stamps.read_count() == 1 and card.stamps.first_settled(), "the first seal 重, solid, one ？ after it: %s / %d" % [card.stamps.first_text(), card.stamps.read_count()])
	dog.beat_plan_confirmed = 0
	card.present(dog, &"p", &"n")
	check(card.stamps.first_text() == "重" and not card.stamps.first_settled(), "the settled beat taken, the read one left: a hollow seal")
	dog.beat_plan_confirmed = 1
	check(card._title.text == "柳绘心 · 吃亏", "no 打法词 before the 见识录 knows it")
	dog.style_word = "候隙"
	dog.round_running = true
	dog.beats = CombatRoundBeats.new(&"n", 2)
	card.present(dog, &"p", &"n")
	check(card._title.text == "柳绘心 · 吃亏 · 候隙" and card.status_text() == "剩 2 拍", "the 打法词 after the word; the beats left while the round runs: %s | %s" % [card._title.text, card.status_text()])
	dog.beats.spend(CombatMoveTags.HEAVY, 2)
	card.present(dog, &"p", &"n")
	check(card.status_text().is_empty(), "none left: nothing said")
	dog.next_move_known = false
	card.present(dog, &"p", &"n")
	check(card.stamps.first_text() == "？", "not read: ？ on the first seal")
	dog.next_move_known = true
	dog.next_move_guard = true
	card.present(dog, &"p", &"n")
	check(card.stamps.first_text() == "守", "守势: 守")
	dog.next_move_guard = false
	dog.beat_plan_tags = [&""]
	dog.telegraph = "「封」字诀"
	card.present(dog, &"p", &"n")
	check(card.stamps.first_text() == "封" and card.stamps.read_count() == 0, "a perform planned: its 「」 word, nothing after")
	dog.beat_plan_tags = []
	card.present(dog, &"p", &"n")
	check(card.stamps.first_text().is_empty(), "no plan: no seal")
	check(BattleParticipantCard.stamp_word(dog).is_empty(), "stamp_word of no plan")
	card.free()


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): a 蓄 school's panel has 按刀 — a plaque of the
## panel's wood before 收势, its price in the corner, greyed with why (已按刀) and pressed into
## hold_requested; the dashed slot says how the hand comes; another school has none. The slot
## a hold spent reads 按, and an enemy that will hold shows 按 on its seal and 起手：按刀.
func _hold_plaque(tree: SceneTree) -> void:
	var rules: CombatBeatRules = GameContent.catalog().pacing().beat_rules()
	var moves: Array[CombatActionDefinition] = []
	var tags: Array[StringName] = [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.FEINT, CombatMoveTags.GUARD]
	for index: int in tags.size():
		moves.append(CombatActionDefinition.new(StringName("es2:hold/%d" % index), 0, 0, &"割伤", StringName("h%d" % index), "$N一刀", "", &"", tags[index], "刀%d" % index, ""))
	var panel := BattleActionPanel.new()
	tree.root.add_child(panel)
	var foe: BattleParticipantProjection = _one(&"n", "浪人", true, true, true, 80, 80, 100)
	var projection := BattlePresentationProjection.new(&"e", CombatEncounterMode.Value.LETHAL, &"p", &"n", [_one(&"p", "雪工", false, true, false, 80, 80, 100), foe], [])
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
	panel.present(projection)
	var hold: Button = panel.hold_button
	var cost: Label = hold.get_node("Cost") as Label
	check(hold.visible and not hold.disabled and hold.text == "按刀" and cost.text == "1拍" and hold.tooltip_text.contains("下一回合开始时多一拍") and hold.get_parent() == panel.yield_button.get_parent() and hold.get_index() == panel.yield_button.get_index() - 1, "按刀 stands before 收势, 1 拍 in its corner, saying what it does: %s" % hold.tooltip_text)
	check(hold.get_theme_stylebox(&"normal") is BrushBox and (hold.get_theme_stylebox(&"normal") as BrushBox).tint == BattleMovePlaque.STROKE, "a stroke of the panel's ink")
	check(panel.chips.earnable() and panel.chips.earn_hint() == "按刀一拍，下回合多 1 拍", "the dashed slot says how 蓄's hand comes: " + panel.chips.earn_hint())
	var pressed: Array[int] = [0]
	panel.hold_requested.connect(func() -> void: pressed[0] += 1)
	hold.pressed.emit()
	check(pressed[0] == 1, "pressing it asks to hold")
	projection.hold_reason = "已按刀"
	projection.round_running = true
	projection.player_beats.spend(CombatBeatRules.COST_HOLD, 1)
	panel.present(projection)
	check(hold.visible and hold.disabled and hold.tooltip_text == "已按刀" and panel.chips.slots()[0] == CombatBeatRules.COST_HOLD, "held this round: greyed with why; the slot it spent reads 按: %s" % [panel.chips.slots()])
	check(BattleBeatChips.glyph_of(CombatBeatRules.COST_HOLD) == "按" and BattleBeatChips.color_of(CombatBeatRules.COST_HOLD) == BattleBeatChips.COLORS[CombatBeatRules.COST_HOLD], "the held slot: 按 in steel grey")
	projection.hold_reason = ""
	projection.waiting = false
	panel.present(projection)
	check(hold.disabled, "nothing to press while the round plays")
	projection.hold_offered = false
	projection.player_earn = CombatSchoolSkeleton.EARN_OPPONENT_MISSED
	projection.waiting = true
	panel.present(projection)
	check(not hold.visible and panel.yield_button.visible, "another school: no 按刀, 收势 as ever")
	panel.free()
	# An enemy that will hold its blade next: 按 on its seal, 起手：按刀.
	var card := BattleParticipantCard.new()
	tree.root.add_child(card)
	var ronin: BattleParticipantProjection = _one(&"n", "浪人", true, true, true, 90, 100, 100)
	ronin.beat_plan_tags = [CombatBeatRules.COST_HOLD, CombatMoveTags.QUICK]
	ronin.beat_plan_confirmed = 1
	card.present(ronin, &"p", &"n")
	check(card.stamps.first_text() == "按" and card.stamps.read_count() == 1 and card._intent.text == "起手：按刀" and card.target_button.tooltip_text.contains("下一回合多出一拍"), "the seal 按, then one ？; 起手：按刀 with what it means: %s | %s" % [card.stamps.first_text(), card._intent.text])
	card.free()


## One participant with 气 current/effective/maximum, 精 and 神 50, 内力 40/60, mana `mana`,
## busy `busy` beats, CombatSliceLifeStatus `life`, enforce's `factor`, held for `knockout`.
## 战斗演出 A (DECISIONS「战斗演出 A」): the mode's word, line and shade; every card one
## height — the player's 精 · 神 and 内力 rows are an enemy's 预判 and 起手, and
## 了结 / 放过 lie over the lower rows without growing the card.
func _mode_looks_and_one_size(tree: SceneTree) -> void:
	var spar: BattleModeLook = BattleModeLook.of(CombatEncounterMode.Value.SPAR)
	var lethal: BattleModeLook = BattleModeLook.of(CombatEncounterMode.Value.LETHAL)
	var lesson: BattleModeLook = BattleModeLook.of(CombatEncounterMode.Value.LESSON)
	check(spar.title == "切磋" and spar.motto == "点到为止" and spar.scrim == UiPalette.SCRIM_SPAR and spar.accent == UiPalette.OURS and not spar.outlined, "切磋: 点到为止, the light shade, our side's brass")
	check(lethal.title == "死斗" and lethal.motto == "生死各安天命" and lethal.scrim == UiPalette.SCRIM_LETHAL and lethal.accent == UiPalette.LACQUER and lethal.outlined, "死斗: 生死各安天命, the blood-dark shade, lacquer")
	check(lesson.title == "拆招" and lesson.motto == "三合为限" and lesson.scrim == UiPalette.SCRIM_SPAR and lesson.accent == UiPalette.GOLD, "拆招: 三合为限, gold")
	check(BattleModeLook.of(CombatEncounterMode.Value.SCRIPTED).title == "交手" and BattleModeLook.of(CombatEncounterMode.Value.SCRIPTED).motto.is_empty(), "a story fight: 交手, no line")
	check(UiPalette.SCRIM_SPAR.a < UiPalette.SCRIM_LETHAL.a, "the 切磋 shade is the lighter")
	var row := HBoxContainer.new()
	tree.root.add_child(row)
	var me := BattleParticipantCard.new()
	var dog := BattleParticipantCard.new()
	var held := BattleParticipantCard.new()
	for card: BattleParticipantCard in [me, dog, held]:
		row.add_child(card)
		card.custom_minimum_size = Vector2(300, 150)
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	me.present(_one(&"p", "雪工", false, true, false, 83, 84, 100, 0, 0, 0, 3), &"p", &"n")
	var enemy: BattleParticipantProjection = _one(&"n", "野狗", true, true, true, 40, 70, 100)
	enemy.next_move_tag = CombatMoveTags.HEAVY
	dog.present(enemy, &"p", &"n")
	held.present(_one(&"k", "工匠", true, false, false, 0, 50, 100, 0, 0, CombatSliceLifeStatus.Value.UNCONSCIOUS, 0, BattleKnockoutProjection.new(3, false, false)), &"p", &"n")
	await tree.process_frame
	await tree.process_frame
	check(is_equal_approx(me.size.y, dog.size.y) and is_equal_approx(dog.size.y, held.size.y), "the player's, an enemy's and a held card are one height: %s %s %s" % [me.size.y, dog.size.y, held.size.y])
	check(dog._forecast.visible and dog._forecast.text == "深浅未明" and not dog._secondary.visible and dog._intent.visible, "an enemy's 预判 row: nothing foreseen, 深浅未明; its 起手 row")
	check(me._secondary.visible and me._powers.visible and not me._forecast.visible and not me._intent.visible, "the player's: 精 · 神 and 内力 in those rows")
	check(held.choice_row.visible and is_equal_approx(held._status.modulate.a, BattleParticipantCard.CHOICE_DIM) and is_equal_approx(held._title.modulate.a, 1.0), "了结 / 放过 over the lower rows, which dim; the name stays")
	var helper := BattleParticipantCard.new()
	row.add_child(helper)
	helper.present(_one(&"h", "天将", false, true, false, 90, 90, 100), &"p", &"n")
	check(helper._secondary.visible and helper._powers.visible and helper._title.text == "天将 · 参战", "a helper's card as the player's: 精 · 神 and 内力")
	row.free()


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
