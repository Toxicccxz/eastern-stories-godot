class_name BattleWords
extends RefCounted

## 战斗界面重做: the sentences a fight says to the player, each written here once with its note
## for the translators; whichever part of the interface (BattleHud) shows one asks here. (While
## two interfaces stood side by side each had a copy, and #707 changed only one of them.)
##
## Words only: who says which of them when stays with the part that shows it.

# ---------------------------------------------------------------- 了结 / 放过

## DECISIONS「了结 / 放过」: the player's choice for one who fell.
# TRANSLATORS: the battle card of one who fell while the player was killing them: the button that kills them with the next blow.
const FINISH: String = "了结"
# TRANSLATORS: the battle card of one who fell: the button that lets them live (the player's side strikes them no more).
const SPARE: String = "放过"


## 了结 on its button, marked with what killing this one means (朱鸿雪's task, the player's own
## master).
static func finish_label(knockout: BattleKnockoutProjection) -> String:
	var marks := PackedStringArray()
	if knockout != null and knockout.quest_target:
		# TRANSLATORS: on the 了结 button: killing them does the task 朱鸿雪 gave.
		marks.append(TranslationServer.translate("任务目标"))
	if knockout != null and knockout.own_master:
		# TRANSLATORS: on the 了结 button: they are the player's own master (killing them leaves the family).
		marks.append(TranslationServer.translate("弑师"))
	if marks.is_empty():
		return TranslationServer.translate(FINISH)
	# TRANSLATORS: the 了结 button with what killing them means: {marks} is 任务目标 and/or 弑师.
	return TranslationServer.translate("了结（{marks}）").format({"marks": TranslationServer.translate("、").join(marks)})


static func finish_hover(name: String) -> String:
	# TRANSLATORS: hover on 了结: {name} lies unconscious; the next blow of the player's side (theirs or what they called) kills them.
	return TranslationServer.translate("了结{name}：下一招就会要了{name}的命。").format({"name": name})


static func spare_label() -> String:
	return TranslationServer.translate(SPARE)


## 放过's hover (退场的话): one who leaves when spared is not said to come to there.
static func spare_hover(name: String, leaves: bool) -> String:
	if leaves:
		# TRANSLATORS: hover on 放过 for one who leaves when spared: nobody on the player's side strikes {name} again; once this fight is over {name} goes and does not come back.
		return TranslationServer.translate("放{name}一条生路：你这一方不再出手，打完这一仗{name}就走，不再回来。").format({"name": name})
	# TRANSLATORS: hover on 放过: nobody on the player's side strikes {name} again; they lie there and come to on their own.
	return TranslationServer.translate("放{name}一条生路：你这一方不再出手，{name}昏在原地，到时自己醒来。").format({"name": name})


# ---------------------------------------------------------------- 起手

## What an enemy is about to do, each as [what is said of it, then what its hover adds].

static func intent_hold() -> PackedStringArray:
	return PackedStringArray([
		# TRANSLATORS: an enemy's card: it will hold its blade on its next move (鬼笠刀法's 按刀: no blow; one more move next round).
		TranslationServer.translate("起手：按刀"),
		# TRANSLATORS: hover of 起手：按刀.
		TranslationServer.translate("按刀：这一拍不出刀，下一回合多出一拍。"),
	])


static func intent_guard() -> PackedStringArray:
	return PackedStringArray([
		# TRANSLATORS: an enemy's card: it will guard on its next beat (combatd.c fight()'s courage gate) instead of a move.
		TranslationServer.translate("起手：守势"),
		# TRANSLATORS: hover of 起手：守势: a guarding fighter ripostes when the other misses.
		TranslationServer.translate("守势：它在等你打空，打空了就反击。"),
	])


static func intent_unread() -> PackedStringArray:
	return PackedStringArray([
		# TRANSLATORS: an enemy's card: its next move's tag is not read yet (识招: not watched enough).
		TranslationServer.translate("起手：？"),
		# TRANSLATORS: hover of 起手：？.
		TranslationServer.translate("还没看熟这一招。"),
	])


## A move of `tag` read: the tag, what such a move is, and the tag that beats it.
static func intent_tag(tag: StringName) -> PackedStringArray:
	var lines := PackedStringArray([
		# TRANSLATORS: an enemy's card: the tag of the move it will use next (起手式): 快 / 重 / 虚 / 守.
		TranslationServer.translate("起手：%s") % CombatMoveTags.label(tag),
		CombatMoveTags.description(tag),
	])
	var weakness: StringName = MoveRecognition.weakness(tag)
	if not weakness.is_empty():
		# TRANSLATORS: hover of 起手：<tag>: the tag on the counter ring that beats it ({tag} 快 / 重 / 虚 / 守).
		lines.append(TranslationServer.translate("破绽：{tag}招可破。").format({"tag": CombatMoveTags.label(weakness)}))
	return lines


## The one word on the seal of what `value` does next: the perform's 「」 word (「封」字诀 → 封)
## when the settled beat is one, 按 for a hold of the blade, 守 for 守势, ？ for a move not
## read, else the move's tag ("" no plan).
static func plan_word(value: BattleParticipantProjection) -> String:
	if value.beat_plan_tags.is_empty():
		return ""
	if value.holds_next():
		# TRANSLATORS: the one character on an enemy's plan seal when it will hold its blade next (按刀).
		return TranslationServer.translate("按")
	if value.beat_plan_tags[0].is_empty() and not value.telegraph.is_empty():
		var name: String = CombatActionDefinition.name_in(value.telegraph)
		return name.left(1) if not name.is_empty() else TranslationServer.translate("绝")
	if value.next_move_guard:
		return TranslationServer.translate("守")
	if not value.next_move_known:
		return TranslationServer.translate("？")
	return CombatMoveTags.label(value.beat_plan_tags[0])


## The one-character seal where the player's move beats the other's (克) or is beaten by it (怕).
static func verdict_word(verdict: int) -> String:
	# TRANSLATORS: the one-character seal where the player's move beats the other's (克) or is beaten by it (怕).
	return TranslationServer.translate("克") if verdict > 0 else TranslationServer.translate("怕")


static func telegraph(move: String) -> String:
	# TRANSLATORS: an enemy's card: the special it announced for its next move ({move} carries its own 「」 when it has one).
	return TranslationServer.translate("要出 {move}").format({"move": move})


## Every line of what `value` does next, as its seal's hover says them: what it is, what that
## means, then a special it announced ([] no plan). A special planned for the settled beat is
## told by its announcement alone.
static func intent_lines(value: BattleParticipantProjection) -> PackedStringArray:
	var lines := PackedStringArray()
	if value.beat_plan_tags.is_empty():
		return lines
	if value.holds_next():
		lines = intent_hold()
	elif value.beat_plan_tags[0].is_empty() and not value.telegraph.is_empty():
		pass
	elif value.next_move_guard:
		lines = intent_guard()
	elif not value.next_move_known:
		lines = intent_unread()
	else:
		lines = intent_tag(value.beat_plan_tags[0])
	if not value.telegraph.is_empty():
		lines.append(telegraph(value.telegraph))
	return lines


# ---------------------------------------------------------------- 人

static func pick_line(name: String) -> String:
	return TranslationServer.translate("选为目标：%s") % name


## Said of the one a planned order is for, when that is not the current target.
static func planned_target() -> String:
	return TranslationServer.translate("已排定目标")


static func power_line(stat_id: StringName) -> String:
	# TRANSLATORS: a battle card's hover: {name} 内力 / 加力 / 法力 / 灵力, then what it is.
	return TranslationServer.translate("{name}：{hint}").format({"name": StatCell.stat_name(stat_id), "hint": StatCell.stat_hint(stat_id)})


static func track_line(stat_id: StringName, track: BattleResourceProjection) -> String:
	# TRANSLATORS: a battle card's hover: {name} 气 / 精 / 神, its three numbers (当前 / 有效 / 最大), then what it is.
	return TranslationServer.translate("{name} {current} / 有效 {effective} / 最大 {maximum}：{hint}").format({
		"name": StatCell.stat_name(stat_id), "current": track.current, "effective": track.effective,
		"maximum": track.maximum, "hint": StatCell.stat_hint(stat_id),
	})


## One lying there: what 放过 does to them in a word, or when they come to.
static func downed_line(knockout: BattleKnockoutProjection) -> String:
	if knockout.leaves:
		# TRANSLATORS: a battle card's tag for one lying there whom 放过 sends away for good, in place of 约 N 秒后醒来. Keep it short.
		return TranslationServer.translate("放过后会离开")
	return TranslationServer.translate("约 {n} 秒后醒来").format({"n": knockout.revive_seconds})


# ---------------------------------------------------------------- 拍和数

static func beats_left(left: int) -> String:
	# TRANSLATORS: an enemy's card: the beats it still has this round.
	return TranslationServer.translate("剩 %d 拍") % left


static func force_line(force: int, most: int) -> String:
	# TRANSLATORS: the player's battle card: 内力, current/maximum.
	return TranslationServer.translate("内力 {force}/{max_force}").format({"force": force, "max_force": most})


## An order's small print: the beats it takes ("" none).
static func beats_short(cost: int) -> String:
	# TRANSLATORS: an order button's small print, in beats (拍) this round.
	return TranslationServer.translate("%d拍") % cost if cost > 0 else ""


## A kind of move or order with what it costs: 快 · 2 拍.
static func tag_cost(tag: String, cost: int) -> String:
	# TRANSLATORS: a move button's sub line: {tag} the move's tag, {cost} its price in moves (拍) this round.
	return TranslationServer.translate("{tag} · {cost} 拍").format({"tag": tag, "cost": cost})


## What an order that leaves the player busy takes in all.
static func takes_line(all: int, cost: int) -> String:
	# TRANSLATORS: hover of a battle order (an inner-force use, a spell, a special move) that keeps the player busy after it: it takes {all} moves (拍) in all, {cost} to do it and {busy} more in which the player can do nothing.
	return TranslationServer.translate("一共占 {all} 拍：出手 {cost} 拍，之后自己还要忙 {busy} 拍。").format({"all": all, "cost": cost, "busy": all - cost})


# ---------------------------------------------------------------- 招和命令

## The two kinds of order by their names.
# TRANSLATORS: the battle panel's one button for every 运功 (exert) the player can do; it opens a list.
const EXERT: String = "运功"
# TRANSLATORS: the title over the card of one who used a special move the game has no name for; the kind's name on a special move's slip.
const SPECIAL: String = "绝招"


static func unaimed_special() -> String:
	return TranslationServer.translate("尚未指定对手，绝招可能打向其他人。")


static func exert_hover() -> String:
	# TRANSLATORS: hover of the battle panel's 运功 button.
	return TranslationServer.translate("运功：选一项内功的用法。")


# TRANSLATORS: the battle panel's button that gives up the moves left this round (the enemies act, the next round waits for you).
const YIELD: String = "收势"
# TRANSLATORS: hover of 收势.
const YIELD_HOVER: String = "放弃这一回合剩下的拍，让对手出招；赢来的拍照样归你。"
# TRANSLATORS: the battle panel's button of 鬼笠刀法 (蓄): hold the blade this move, strike nothing, and have one more move next round.
const HOLD: String = "按刀"
const CANCEL_PLANNED: String = "取消已排定的操作"


static func hold_hover() -> String:
	# TRANSLATORS: hover of 按刀 (鬼笠刀法's 蓄).
	return TranslationServer.translate("这一拍按着刀不出，什么也不打；下一回合开始时多一拍。只算一回合，不往后攒。")


static func enforce_label(factor: int) -> String:
	# TRANSLATORS: the battle panel: enforce.c's force_factor now, as hp.c shows it.
	return TranslationServer.translate("加力 +%d") % factor


## The order that waits to run, and whom it is for.
static func planned_line(action: String, target: String) -> String:
	return TranslationServer.translate("{action} · 目标：{target}").format({"action": action, "target": target})


## Under the stance in use (`heading`: where these words are the column's heading too), and
## what changing it costs ("" nothing).
static func stance_held(heading: bool = true) -> String:
	# TRANSLATORS: under the stance in use (short screen / full layout) and the charge to switch.
	return TranslationServer.translate("当前姿态") if heading else TranslationServer.translate("当前")


static func stance_price(price: int) -> String:
	return TranslationServer.translate("耗%d拍") % price if price > 0 else ""


## The switch between the player's turns and ES2's auto-fight: what a press does (`manual`:
## the fight waits for the player now), and what that means.
static func manual_label(manual: bool) -> String:
	# TRANSLATORS: the battle panel's switch between the player's turns and ES2's auto-fight: the text names what pressing it does.
	return TranslationServer.translate("全自动") if manual else TranslationServer.translate("改为手动")


static func manual_hover(manual: bool) -> String:
	return TranslationServer.translate("全自动会自行出招，遇到危机也不停。") if manual else TranslationServer.translate("切回手动，在下一拍选招。")


# ---------------------------------------------------------------- 连战

static func strategy_title() -> String:
	# TRANSLATORS: which moves to pick automatically in continuous combat. Switching is free.
	return TranslationServer.translate("连战选招")


## 连战's three preferences, by CombatBattleFlow's strategy.
static func strategy_labels() -> Array[String]:
	return [TranslationServer.translate("抢攻"), TranslationServer.translate("稳守"), TranslationServer.translate("应变")]


static func strategy_notes() -> Array[String]:
	return [
		TranslationServer.translate("有破绽就打重招，遇重招先用快招。"),
		TranslationServer.translate("优先守招应敌，见破绽再追打。"),
		TranslationServer.translate("看清起手就克制，平时偏用快、虚。"),
	]


## Under what only steers 连战's own choices.
static func free_note() -> String:
	return TranslationServer.translate("仅影响自动选招，切换不耗拍。")


static func holds_label() -> String:
	# TRANSLATORS: a switch on the 连战 (continuous combat) bar, shown to a 鬼笠馆 fighter: on, 连战 holds the blade (按刀) for them in a round with no held move. Keep it short (a chip).
	return TranslationServer.translate("蓄势", "连战")


static func holds_hover() -> String:
	# TRANSLATORS: hover of the 蓄势 switch on the 连战 bar. 按刀 = holding one move back this round to get one more next round (鬼笠馆's way).
	return TranslationServer.translate("各偏好分别记住开关，抢攻默认关。开启后只在首拍按刀，应变会优先克招、打断或趁虚而入。蓄满时停下，点继续优先出重招。")


# ---------------------------------------------------------------- beats spent, moves pointed at

## The one character on a beat spent on an order.
const BEAT_GLYPHS: Dictionary[StringName, String] = {
	CombatBeatRules.COST_STANCE: "势", CombatBeatRules.COST_EXERT: "功", CombatBeatRules.COST_ITEM: "物",
	CombatBeatRules.COST_FLEE: "逃", CombatBeatRules.COST_CAST: "法",
	# TRANSLATORS: the one character on a battle slot spent holding the blade (按刀, 鬼笠刀法).
	CombatBeatRules.COST_HOLD: "按",
}


## The one character of a spent beat: a tag's, a perform's first, an order's.
static func beat_glyph(key: StringName) -> String:
	var function_id: StringName = CombatBeatRules.perform_of(key)
	if not function_id.is_empty():
		var perform: PerformFunction = SpecialFunctions.perform(function_id)
		var label: String = "" if perform == null else TranslationServer.translate(perform.label)
		var name: String = CombatActionDefinition.name_in(label)
		return name.left(1) if not name.is_empty() else TranslationServer.translate("绝")
	if BEAT_GLYPHS.has(key):
		return TranslationServer.translate(BEAT_GLYPHS[key])
	return CombatMoveTags.label(CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key)


## The line for the beat `index` of `beats`: what it went on, and what its blow met on the ring
## and the verdict as the resolver recorded them when it was struck (CombatRoundBeats.against /
## rings / read) — the strip never works the ring out itself (自动 runs a round between two looks).
static func beat_line(beats: CombatRoundBeats, index: int) -> String:
	var against: StringName = beats.against[index] if index < beats.against.size() else &""
	var ring: int = beats.rings[index] if index < beats.rings.size() else 0
	var read: bool = beats.read[index] if index < beats.read.size() else true
	return result_line(beats.spent[index], against, ring, read)


## 「你出虚，对上他的守 · 克！」: a beat the player spent on `key` against the target's move
## `before` (&"" none: no verdict), `ring` the resolver's verdict (1 克, -1 被克, 0 平); a move the
## player did not read (`read` false: its card said 「起手：？」) is not named — 「你出虚 · 克！」
## (review 2026-11-19). A perform or an order by its name alone.
static func result_line(key: StringName, before: StringName, ring: int = 0, read: bool = true) -> String:
	if key == CombatEncounterScheduler.SPENT_BUSY:
		# TRANSLATORS: the battle strip after a beat the player lost to being busy.
		return TranslationServer.translate("这一拍你在忙")
	if key == CombatEncounterScheduler.SPENT_WAIT:
		# TRANSLATORS: the battle strip after a beat the player let pass.
		return TranslationServer.translate("这一拍你停了")
	if not CombatMoveTags.ALL.has(key):
		var word: String = spent_word(key)
		# TRANSLATORS: the battle strip after a beat that was no move ({action}: a perform's name, 功, 势).
		return TranslationServer.translate("你出了{action}").format({"action": word})
	var mine: String = CombatMoveTags.label(key)
	if before.is_empty():
		# TRANSLATORS: the battle strip after a beat: the player's move's tag, the target's unknown.
		return TranslationServer.translate("你出{mine}").format({"mine": mine})
	var verdict: String = TranslationServer.translate("平")
	if ring > 0:
		# TRANSLATORS: the battle strip's verdict after a beat: the player's move beat the target's on the ring.
		verdict = TranslationServer.translate("克！")
	elif ring < 0:
		# TRANSLATORS: the battle strip's verdict after a beat: the target's move beat the player's on the ring.
		verdict = TranslationServer.translate("被克")
	if not read:
		# TRANSLATORS: the battle strip after a beat whose opponent move the player has not learned to read: {mine} the player's tag, {verdict} 克！/ 被克 / 平.
		return TranslationServer.translate("你出{mine} · {verdict}").format({"mine": mine, "verdict": verdict})
	# TRANSLATORS: the battle strip after a beat: {mine} the player's tag, {theirs} the target's move it met, {verdict} 克！/ 被克 / 平.
	return TranslationServer.translate("你出{mine}，对上他的{theirs} · {verdict}").format({"mine": mine, "theirs": CombatMoveTags.label(before), "verdict": verdict})


## 快→虚→封's words: what a spent beat went on (busy and waits as 忙 / 停).
static func spent_word(key: StringName) -> String:
	match key:
		CombatEncounterScheduler.SPENT_BUSY:
			return TranslationServer.translate("忙")
		CombatEncounterScheduler.SPENT_WAIT:
			return TranslationServer.translate("停")
	var function_id: StringName = CombatBeatRules.perform_of(key)
	if not function_id.is_empty():
		var perform: PerformFunction = SpecialFunctions.perform(function_id)
		return TranslationServer.translate(BattleWords.SPECIAL) if perform == null else TranslationServer.translate(perform.label)
	if BEAT_GLYPHS.has(key):
		return TranslationServer.translate(BEAT_GLYPHS[key])
	return CombatMoveTags.label(CombatMoveTags.NONE if key == CombatBeatRules.COST_PLAIN else key)


## The sentence for a move or action `name` costing `cost` with `left` 拍 left, the target
## holding `theirs` this round (-1 unknown). One that keeps the player busy after it takes
## `takes` in all: that is the number told, and what is left over for the rounds to come is said
## after. `links` (_pointed_links()): 1 the move changes the last one and wins 连 — what is left
## after it counts the hand it wins, and the sentence says so; -1 the same move again, which
## links nothing.
static func pointed_line(name: String, cost: int, left: int, theirs: int, takes: int = 0, links: int = 0) -> String:
	var affordable: bool = cost <= left
	var line: String = _pointed_cost(name, cost, left + (1 if links > 0 and affordable else 0), theirs, maxi(cost, takes))
	if affordable and takes > left:
		# TRANSLATORS: the battle strip, after what an order takes this round: the player is still busy for {more} moves (拍) from the next round on.
		line += TranslationServer.translate("；下回合起还要忙 {more} 拍").format({"more": takes - left})
	if links > 0 and affordable:
		# TRANSLATORS: the battle strip, after what a move costs: it changes the player's last move, so their school (春风快意刀) wins one more move (拍) by it: 连 the word for that.
		line += TranslationServer.translate("；换了招，多得 1 拍（连）")
	elif links < 0 and affordable:
		# TRANSLATORS: the battle strip, after what a move costs: it is the same move as the player's last, so their school's chain (连) wins nothing.
		line += TranslationServer.translate("；同一招，连不上")
	return line


## `takes`: the beats it takes in all, never fewer than its price.
static func _pointed_cost(name: String, cost: int, left: int, theirs: int, takes: int) -> String:
	if cost > left:
		# TRANSLATORS: the battle strip, pointing at a move the moves left cannot pay: {name}, its price, what is left.
		return TranslationServer.translate("不够：{name}要 {cost} 拍，你还剩 {left} 拍").format({"name": name, "cost": cost, "left": left})
	var after: int = maxi(0, left - takes)
	if after > 0:
		# TRANSLATORS: the battle strip, pointing at a move: {name} takes {cost} moves (拍), {after} left after it.
		return TranslationServer.translate("{name}占 {cost} 拍，出完还剩 {after} 拍").format({"name": name, "cost": takes, "after": after})
	if theirs >= 2:
		# TRANSLATORS: the battle strip, pointing at a move that takes the player's last moves while the target still has {theirs} this round.
		return TranslationServer.translate("{name}占 {cost} 拍，出完你这回合没拍了，他连出 {theirs} 拍").format({"name": name, "cost": takes, "theirs": theirs})
	# TRANSLATORS: the battle strip, pointing at a move that takes the player's last moves this round.
	return TranslationServer.translate("{name}占 {cost} 拍，出完你这回合没拍了").format({"name": name, "cost": takes})


## DECISIONS「战斗界面」: the hover of a move button — the move's own ES2 line as the player
## would read it ($N 你, $n 对手, $l 要害, $w 兵刃), then what its tag does.
## An attack's own line with its "！" (combatd.c), `action` in the player's language.
static func cry(action: String) -> String:
	# TRANSLATORS: combatd.c: an attack's own line ({action}, e.g. $N用爪子往$n的$l一抓) and its "！".
	return TranslationServer.translate("{action}！").format({"action": action})


static func move_tooltip(move: CombatActionDefinition) -> String:
	var line: String = move_line(move)
	var tag: String = CombatMoveTags.description(move.tag)
	return tag if line.is_empty() else "%s\n%s" % [line, tag]


## The move's own line alone ("" it has none): all that is said of one whose tag is not read.
static func move_line(move: CombatActionDefinition) -> String:
	if move.legacy_action_text.is_empty():
		return ""
	var action: String = MessageGrammar.resolve(TranslationServer.translate(move.legacy_action_text), MessageGrammar.you(), MessageGrammar.other())
	# TRANSLATORS: the words standing for the one hit, the limb and the weapon in a move's hover line (no one is hit yet).
	var line: String = (cry(action)
		.replace("$N", TranslationServer.translate("你")).replace("$P", TranslationServer.translate("你"))
		.replace("$n", TranslationServer.translate("对手")).replace("$p", TranslationServer.translate("对手"))
		.replace("$l", TranslationServer.translate("要害")).replace("$w", TranslationServer.translate("兵刃")))
	return MessageGrammar.capitalize(line)


## 「快 · 1 拍」; without the beats the tag alone.
static func sub_line(tag: StringName, cost: int, beats_shown: bool) -> String:
	var label: String = CombatMoveTags.label(tag)
	if not beats_shown:
		return label
	return BattleWords.tag_cost(label, cost)


# ---------------------------------------------------------------- over the fight

# TRANSLATORS: the stamp over one who fell unconscious in a fight.
const STAMP_UNCONSCIOUS: String = "倒"
# TRANSLATORS: the stamp over one who died in a fight.
const STAMP_DEAD: String = "亡"
# TRANSLATORS: the word floating off a fighter who dodged a blow.
const FLOAT_DODGE: String = "闪"
# TRANSLATORS: the word floating off a fighter who parried a blow.
const FLOAT_PARRY: String = "挡"
# TRANSLATORS: the word floating off a fighter when a blow landed but drew no 气.
const FLOAT_NOTHING: String = "无伤"
