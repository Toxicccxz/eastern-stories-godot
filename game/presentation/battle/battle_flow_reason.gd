class_name BattleFlowReason
extends RefCounted

## What 连战 (CombatBattleFlow) is at, in words: the stamp's word (交锋 / 候招 / 危机 / 得拍 …), the
## sentence beside it, whether it is an alarm, whether the stop is about something (a plain hint
## is not: the stamp's word says as much), and the art it reminds of when that alone is what it
## says. One reading for whoever shows it (the seal beside 「战」, BattleHudDeck).

## `flow.reason`, or RUNNING / SETTLING / WAITING when the fight is not stopped for a reason.
const RUNNING: StringName = &"running"
const SETTLING: StringName = &"settling"
const WAITING: StringName = &"waiting"
const ART: StringName = &"art"

var key: StringName = WAITING
var stamp: String = ""
var note: String = ""
var alarm: bool = false
var about: bool = false
## The art's name when the stamp reads 绝学 (the reminder is all the stop says), else "".
var art: String = ""
## The one a stop is about (the strong move or the 绝招 coming, the opening shown), &"" when it is
## about nobody else.
var who_id: StringName = &""


static func of(p: BattlePresentationProjection, flow: CombatBattleFlow) -> BattleFlowReason:
	var told := BattleFlowReason.new()
	var foe: BattleParticipantProjection = p.participant(flow.actor_id)
	var who: String = foe.fighter_name() if foe != null else TranslationServer.translate("对手")
	var victim: BattleParticipantProjection = p.participant(flow.victim_id)
	var to: String = " → " + victim.fighter_name() if victim != null else ""
	told.key = RUNNING
	told.stamp = TranslationServer.translate("交锋")
	told.note = TranslationServer.translate("随时接管，在下一拍选招。")
	if flow.takeover:
		told.key = &"takeover"
		told.stamp = TranslationServer.translate("接管")
		told.note = TranslationServer.translate("等这一招落定。")
	elif not flow.waiting and not flow.running:
		told.key = SETTLING
		told.note = TranslationServer.translate("等这一招落定。")
	elif not flow.running:
		told.key = WAITING if flow.reason.is_empty() else flow.reason
		told.stamp = TranslationServer.translate("候招")
		told.note = TranslationServer.translate("点招出手，或继续交锋。")
		match flow.reason:
			&"opening":
				told.stamp = TranslationServer.translate("起势")
				told.note = TranslationServer.translate("点「开战」连续过招，也可直接点招。")
			&"special", &"heavy":
				told.alarm = true
				told.stamp = TranslationServer.translate("危机")
				var move: String = TranslationServer.translate("重招") if flow.reason == &"heavy" else TranslationServer.translate("蓄势")
				if flow.reason == &"special" and foe != null and not foe.telegraph.is_empty():
					move = foe.telegraph
				told.note = who + " · " + move + to
				told.about = true
			&"earned":
				told.stamp = TranslationServer.translate("得拍")
				told.note = TranslationServer.translate("赢得一拍，趁势出招。")
				told.about = true
			&"full":
				# TRANSLATORS: the 连战 bar's stamp when the move a 鬼笠馆 fighter held back (按刀) has come: this round they have one more.
				told.stamp = TranslationServer.translate("蓄满")
				# TRANSLATORS: the 连战 bar's note under 蓄满: the held move has come; the player chooses this round's moves (or lets 连战 go on).
				told.note = TranslationServer.translate("按着的那一拍到了，这一回合怎么出由你定。")
				told.about = true
			&"low":
				told.stamp = TranslationServer.translate("危急")
				told.note = TranslationServer.translate("精、气或神告急。")
				told.about = true
				told.alarm = true
			&"exposed":
				told.stamp = TranslationServer.translate("破绽")
				told.note = TranslationServer.translate("%s 露出破绽。") % who
				told.about = true
			&"target":
				told.stamp = TranslationServer.translate("换敌")
				told.note = TranslationServer.translate("选下一位对手。")
				told.about = true
			&"school":
				told.stamp = TranslationServer.translate("追招")
				told.note = TranslationServer.translate("有招可接，趁现在。")
				told.about = true
			&"held":
				told.alarm = true
				# TRANSLATORS: the 连战 bar's stamp when the player is held by an enemy (off balance, sealed, trapped) and has a move that answers it.
				told.stamp = TranslationServer.translate("受制")
				# TRANSLATORS: the 连战 bar's note under 受制: the player may answer the hold with the one move that is lit (寂识·止念, once a fight) or let it pass with 收势.
				told.note = TranslationServer.translate("被制住了：出手解开，或收势硬挨。")
				told.about = true
			&"blocked":
				told.note = TranslationServer.translate("没有可用的普通招式。")
				told.about = true
			&"takeover":
				told.stamp = TranslationServer.translate("接管")
		if told.about and flow.reason in [&"special", &"heavy", &"exposed"] and foe != null:
			told.who_id = flow.actor_id
		if not flow.manual and not flow.reminder.is_empty():
			var art_name: String = BattleActionPresentationCatalog.art_name(flow.reminder)
			var ready: String = TranslationServer.translate("{art}可用").format({"art": art_name})
			if not told.about:
				told.stamp = TranslationServer.translate("绝学")
				told.art = art_name
				told.key = ART
			told.note = told.note + " · " + ready if told.about else ready
			told.about = true
		if flow.manual and flow.reason in [&"choose", &"opening", &"takeover", &""]:
			told.note = TranslationServer.translate("逐拍手动")
	return told
