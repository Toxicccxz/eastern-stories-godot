class_name BattleActionPresentationCatalog
extends Resource

## Labels are presentation only. Metadata never registers or enables an action.
@export var action_ids: Array[StringName] = [CombatFleeTacticalPolicy.ACTION_ID, CombatSurrenderTacticalPolicy.ACTION_ID, CombatKillTacticalPolicy.ACTION_ID]
@export var labels: Array[String] = ["逃跑", "投降", "攻击"]


## A stop names the move, without the action button's verb.
static func art_name(order: StringName) -> String:
	var move: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(order))
	if move != null:
		return TranslationServer.translate(move.label)
	var spell: CastFunction = SpecialFunctions.cast(CombatCastTacticalPolicy.function_for(order))
	if spell != null:
		return TranslationServer.translate(spell.label)
	return TranslationServer.translate(ExertFunctions.LABELS[CombatExertTacticalPolicy.function_for(order)])


func label_for(action_id: StringName, eye_refund: int = 0) -> String:
	var index: int = action_ids.find(action_id)
	if index >= 0 and index < labels.size() and not labels[index].strip_edges().is_empty():
		return tr(labels[index])
	var settle: NpcSettle = _settle_of(action_id)
	if settle != null:
		return tr(settle.label)
	var function_id: StringName = CombatExertTacticalPolicy.function_for(action_id)
	if ExertFunctions.LABELS.has(function_id):
		# TRANSLATORS: a battle button: exert.c with one of its functions ({function}, e.g. 恢复气).
		return tr("运功{function}").format({"function": tr(ExertFunctions.LABELS[function_id])})
	var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(action_id))
	if perform != null:
		# TRANSLATORS: a battle button: perform.c with one of its actions ({action}, e.g. 「封」字诀).
		return tr("使出{action}").format({"action": tr(perform.label)})
	var conjure := SpecialFunctions.conjure(CombatConjureTacticalPolicy.function_for(action_id))
	if conjure != null:
		return tr(conjure.label)
	var spell: CastFunction = SpecialFunctions.cast(CombatCastTacticalPolicy.function_for(action_id))
	if spell != null:
		if spell.id == CharacterState.ASTRAL_VISION and eye_refund > 0:
			return tr("收眼")
		var name: String = spell.self_label if CombatCastTacticalPolicy.is_self(action_id) else spell.label
		# TRANSLATORS: a battle button: cast.c with one of the player's spells ({spell}, e.g. 遁 or 召天将).
		return tr("施法「{spell}」").format({"spell": tr(String(spell.id) if name.is_empty() else name)})
	return String(action_id) # Honest semantic-ID fallback for a registered action.


## What an exert or a spell does and costs, for its button's hover (owner, modern fixes
## II); "" for the others. The numbers are the files' own. 运功疗伤 has none: it is greyed
## in every fight with heal.c's own line.
func tooltip_for(action_id: StringName, eye_refund: int = 0) -> String:
	var label: String = label_for(action_id, eye_refund)
	var what: String = ""
	match CombatExertTacticalPolicy.function_for(action_id):
		&"recover", &"refresh", &"regenerate":
			# TRANSLATORS: hover of 运功恢复气/神/精 (recover.c …): {force} internal power brings {track} back.
			what = tr("用 {force} 点内力恢复{track}").format({
				"force": RestoreExertFunction.COST,
				"track": tr({&"recover": "气", &"refresh": "神", &"regenerate": "精"}[CombatExertTacticalPolicy.function_for(action_id)]),
			})
		&"concentrate":
			# TRANSLATORS: hover of 运功灵神诀 (谷衣心法's concentrate.c): {force} internal power and {sen} sen bring mana back.
			what = tr("用 {force} 点内力和 {sen} 点神恢复法力").format({"force": ConcentrateExertFunction.COST, "sen": ConcentrateExertFunction.SEN_COST})
		&"powerup":
			# TRANSLATORS: hover of 运功提升战斗力 (powerup.c): {force} internal power; attack and dodge rise for a while, and bellicosity.
			what = tr("用 {force} 点内力，一段时间内攻击和闪避提升，杀气也随之上升").format({"force": PowerupExertFunction.COST})
		&"powerfade":
			# TRANSLATORS: hover of 运功压制杀气 (powerfade.c): {force} internal power and {sen} sen lower bellicosity; in a fight one may faint.
			what = tr("用 {force} 点内力和 {sen} 点神压下杀气，战斗中可能昏倒").format({"force": PowerfadeExertFunction.COST, "sen": PowerfadeExertFunction.COST})
		&"roar":
			# TRANSLATORS: hover of 运功天邪虎啸 (roar.c): {force} internal power and {kee} kee; the roar hurts everyone else in the room who cannot withstand it.
			what = tr("用 {force} 点内力和 {kee} 点气长啸，在场受不住的人都会受伤").format({"force": RoarExertFunction.COST, "kee": RoarExertFunction.KEE_COST})
		&"focused_roar":
			var costs: Dictionary = GameContent.catalog().skill(&"celestial").exert_numbers[&"focused_roar"]
			# TRANSLATORS: hover of 运功束啸, a roar drawn into one line at one opponent; what it takes in moves (拍) is said on the line below.
			what = tr("等对手蓄势再啸。双方比内功，胜则震神，打断正在蓄势的绝招并让对手丢一拍。耗 {force} 内力、{kee} 气。被守住只退一半内力。").format({"force": costs["force"], "kee": RoarExertFunction.KEE_COST})
		&"chillgaze":
			# TRANSLATORS: hover of 运功意寒睨 (chillgaze.c): {force} internal power and {sen} sen; the gaze hurts the target's gin, unless they look away.
			what = tr("用 {force} 点内力和 {sen} 点神以目光摄住对手，伤其精（对手可能避开）").format({"force": ChillgazeExertFunction.COST, "sen": ChillgazeExertFunction.SEN_COST})
	var conjure: ConjureFunction = SpecialFunctions.conjure(CombatConjureTacticalPolicy.function_for(action_id))
	if conjure != null and not conjure.hint(GameContent.catalog()).is_empty():
		what = conjure.hint(GameContent.catalog())
	var spell_id: StringName = CombatCastTacticalPolicy.function_for(action_id)
	if spell_id == &"dun" and CombatCastTacticalPolicy.is_self(action_id):
		# TRANSLATORS: hover of 施法「遁」 (dun.c at oneself): out of the fight to {region}{room} (雪亭镇城隍庙); {mana} mana; it can fail.
		what = tr("脱离战斗，回到{region}{room}（{mana} 法力，可能失败）").format({
			"region": _region_of(DunSpell.DESTINATION), "room": _room_title(DunSpell.DESTINATION), "mana": DunSpell.SELF_MANA_COST,
		})
	elif spell_id == &"dun":
		# TRANSLATORS: hover of 施法「困」 (dun.c at an enemy): the enemy is held for a while; {mana} mana; it can fail; one who leaps free leaves the caster busy for one move (拍).
		what = tr("困住对手，让对方一段时间无法出手（{mana} 法力，可能失败；被他挣脱，自己还要忙 1 拍）").format({"mana": DunSpell.MANA_COST})
	elif spell_id == &"afterimage":
		what = tr("看准重招再留影。敌方接下来 {beats} 拍内，影子替你接下第一记打向你的普通重招，令出手者露空。逾时影散。耗 {mana} 法力、{sen} 神。").format(GameContent.catalog().skill(AfterimageSpell.SKILL).cast_numbers[spell_id])
	elif spell_id == &"saveme":
		# TRANSLATORS: hover of 施法「召天将」 (saveme.c): a heavenly soldier comes to fight on the player's side; {mana} mana; it can fail.
		what = tr("召来一名天将相助（{mana} 法力，可能失败）").format({"mana": SavemeSpell.MANA_COST})
	elif spell_id == &"invocation":
		# TRANSLATORS: hover of 施法「召护法」 (invocation.c): a heavenly soldier or a ghost guard comes to fight on the player's side; {mana} mana and {sen} sen; it can fail.
		what = tr("召来一名天将或阴鬼卒相助（{mana} 法力、{sen} 神，可能失败）").format({"mana": InvocationSpell.MANA_COST, "sen": InvocationSpell.SEN_COST})
	elif spell_id == CharacterState.ASTRAL_VISION and eye_refund > 0:
		return close_eyes_hint(eye_refund)
	elif spell_id == &"astral_vision":
		# TRANSLATORS: hover of 施法「阴阳眼」 (astral_vision.c): ghosts can be seen for as many seconds as the player's effective 基本咒文; {mana} mana and {sen} sen.
		what = tr("开眼见鬼，持续秒数等于有效咒文等级。耗 {mana} 法力、{sen} 神。学过收眼诀后可提前收眼，按余时回神，自然失效不返。").format({"mana": AstralVisionSpell.MANA_COST, "sen": AstralVisionSpell.SEN_COST})
	elif SpecialFunctions.cast(spell_id) is BoltSpell:
		var bolt: BoltSpell = SpecialFunctions.cast(spell_id) as BoltSpell
		var hurts: String = {BoltSpell.Track.GIN: tr("吸取对方的精"), BoltSpell.Track.SEN: tr("伤对方的神"), BoltSpell.Track.KEE: tr("伤对方的气")}[bolt.track]
		# TRANSLATORS: hover of 施法「紫光」「白光」「青光」 (the bolts of 茅山道术): {hurts} what a hit does (吸取对方的精); {mana} mana and {sen} sen; it can fail, and then the caster is not kept busy after it.
		what = tr("{hurts}（{mana} 法力、{sen} 神，可能失败；失败时自己不忙）").format({"hurts": hurts, "mana": BoltSpell.MANA_COST, "sen": bolt.sen_cost})
	var perform: PerformFunction = SpecialFunctions.perform(CombatPerformTacticalPolicy.function_for(action_id))
	if perform != null:
		what = perform_hint(perform, GameContent.catalog())
	if _settle_of(action_id) != null:
		what = tr(_settle_of(action_id).hint)
	if action_id == CombatKillTacticalPolicy.ACTION_ID:
		# TRANSLATORS: hover of 攻击 (kill.c) for a player standing by in a fight they are not in (their zombie's): they join it, and the one they attack kills back.
		what = tr("你也上去和对手性命相搏，对手会反过来对你下杀手")
	if what.is_empty():
		return ""
	# TRANSLATORS: a battle button's hover: {action} its label (施法「遁」), {what} what it does.
	return tr("{action}：{what}").format({"action": label, "what": what})


static func perform_hint(move: PerformFunction, catalog: ContentCatalog) -> String:
	var hint: String = move.hint(catalog)
	if move.on_earned_hand:
		return hint + "\n" + TranslationServer.translate("只用赢来的拍，无需等冷却。")
	if not move.reminder_skill.is_empty() or move.answers_heavy_miss or not move.in_busy_of.is_empty():
		var pacing: PacingDefinition = catalog.pacing()
		var rounds: int = pacing.decision_rules().perform_cooldown_rounds
		var beats: int = 0 if move.costs_no_hand or not move.in_busy_of.is_empty() else pacing.beat_rules().cost_of_action(CombatBeatRules.perform_key(move.id))
		return hint + "\n" + TranslationServer.translate("耗拍 {beats} · 冷却 {rounds} 回合").format({"beats": beats, "rounds": rounds})
	return hint


static func close_eyes_hint(refund: int) -> String:
	return TranslationServer.translate("主动收眼，不耗法力。按余时最多回 {sen} 点神，自然失效不返。").format({"sen": refund})


## The settle (还瓜钱) a battle button is for, or null.
static func _settle_of(action_id: StringName) -> NpcSettle:
	var definition_id: StringName = CombatSettleTacticalPolicy.definition_for(action_id)
	var npc: NpcDefinition = null if definition_id.is_empty() else GameContent.catalog().npc(definition_id)
	return null if npc == null else npc.dealings().settle


static func _room_title(room_id: StringName) -> String:
	var room: RoomDefinition = GameContent.catalog().room(room_id)
	return "" if room == null else TranslationServer.translate(room.short)


static func _region_of(room_id: StringName) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var zone: ZoneDefinition = catalog.zone_of_room(room_id)
	var map: MapDefinition = null if zone == null else catalog.map(zone.map_id)
	var region: RegionDefinition = null if map == null else catalog.region(map.region_id)
	return "" if region == null else TranslationServer.translate(region.display_name)
