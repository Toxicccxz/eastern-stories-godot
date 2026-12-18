class_name BattleNarrator
extends RefCounted

## Turns committed combat results into ES2's lines (combatd.c do_attack() and
## fight()), as message_vision() shows them to the player. It never touches the
## combat random source: winner and guard lines use Core's draws, and the dodge
## and parry line is picked here because it only changes the words (DECISIONS).
var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	_rng = rng


## The lines one resolved combat opportunity printed, in do_attack() order, or what
## an NPC's chat() or a timed special's end said or did.
func opportunity(event: CombatSchedulerEvent, cast: BattlePresentationProjection) -> Array[BattleNarrationLine]:
	var lines: Array[BattleNarrationLine] = []
	if event.kind == CombatSchedulerEvent.Kind.NPC_CHAT and event.chat != null:
		if event.chat.special() != null:
			lines = special(event.chat.special(), cast, event.chat.special_label())
		else:
			lines = seen(event.chat.lines(), cast)
			# A special that attacked nobody (柳绘心's 「封」字诀 seen through): still her special,
			# titled on her card by the name she announced (DECISIONS「战斗内容」).
			if not lines.is_empty() and not event.chat.special_label().is_empty():
				lines[0].with_special(event.actor_id, event.chat.special_label())
		# 战斗运功: an exert or a spell shows in the scene.
		var art: StringName = npc_art(event.chat.special_action())
		if not lines.is_empty() and not art.is_empty():
			# It took: it hurt the one it was aimed at, or it brought someone (召天将).
			var aim: StringName = aimed(event.chat.lines(), event.actor_id)
			lines[0].with_art(event.actor_id, art, aim, (not aim.is_empty() and event.chat.damaged(aim)) or not event.chat.joins().is_empty())
		return lines
	if event.kind == CombatSchedulerEvent.Kind.SPECIAL_EFFECT_ENDED and event.special != null:
		return special(event.special, cast)
	if event.kind != CombatSchedulerEvent.Kind.ORDINARY_OPPORTUNITY_RESOLVED or event.resolution == null:
		return lines
	var result: CombatSliceOpportunityResult = event.resolution
	if result.outcome == CombatSliceOpportunityResult.Outcome.ENTERED_GUARDING:
		var decision: CombatFightDecisionResult = result.fight_decision_result
		if decision != null and decision.has_guard_presentation_index:
			lines.append(BattleNarrationLine.new(vision(
				tr(Es2CombatMessages.GUARD[decision.guard_presentation_index]), event.actor_id, event.target_id, cast)))
		return lines
	# combatd.c fight(): the player cannot see the one they fight (a ghost) and loses the turn
	# without a word; owner (乔阴 plan Q3): a native line says so.
	if (
		result.outcome == CombatSliceOpportunityResult.Outcome.FIGHT_NO_ACTION and event.actor_id == cast.player_id
		and result.fight_decision_result != null
		and result.fight_decision_result.outcome == CombatFightDecisionResult.Outcome.TARGET_NOT_PERCEIVED
	):
		# TRANSLATORS: the player's turn passes: the one they fight is unseen (a ghost).
		lines.append(BattleNarrationLine.new(tr("你看不见对手，无从下手。")))
		return lines
	if result.forward_result == null:
		return lines
	return attack_chain(result.forward_result, result.chain_result, cast, result.post_action_lines(), result.reverse_post_action_lines())


## One forward do_attack() and, when the victim answers, the riposte line and
## the counter (`chain`'s reverse attack; null when there is none). `told` and
## `reverse_told` are what the player sees of each attack's post_action (throw_weapon,
## bash_weapon), printed after that attack, before the riposte (combatd.c).
func attack_chain(
	forward: CombatSingleAttackExecutionResult, chain: CombatAttackChainResult, cast: BattlePresentationProjection,
	told: Array[ColoredLine] = [], reverse_told: Array[ColoredLine] = [],
) -> Array[BattleNarrationLine]:
	var lines: Array[BattleNarrationLine] = []
	if not forward.post_action_reached:
		return lines # Only an aborting fight stops short; its abort line tells it.
	_attack(lines, forward.ordinary_attack_result, _selected(forward.action_selection_result),
		forward.post_action_weapon_present, forward.post_action_weapon_id, forward.post_relationship_result, cast)
	for line: ColoredLine in told:
		lines.append(BattleNarrationLine.new(line.text, -1, line.color))
	if not forward.has_riposte_request:
		return lines
	# The riposte request runs from the victim back at the attacker.
	var request: CombatRiposteRequest = forward.riposte_request
	if request.attack_type == CombatAttackType.Value.QUICK:
		lines.append(BattleNarrationLine.new(vision(tr(Es2CombatMessages.QUICK_COUNTER), request.victim_id, &"", cast)))
	else:
		lines.append(BattleNarrationLine.new(vision(tr(Es2CombatMessages.RIPOSTE_COUNTER), request.attacker_id, request.victim_id, cast)))
	if chain != null and chain.reverse_execution_reached:
		_attack(lines, chain.reverse_ordinary_result, _selected(chain.reverse_action_selection_result),
			chain.reverse_weapon_present, chain.reverse_weapon_profile_id, chain.reverse_relationship_result, cast)
		for line: ColoredLine in reverse_told:
			lines.append(BattleNarrationLine.new(line.text, -1, line.color))
	return lines


## One do_attack(): the action, how it ended, then report_status() and
## winner_msg after a blow that drew kee.
func _attack(
	lines: Array[BattleNarrationLine], ordinary: CombatOrdinaryAttackResult, action: CombatActionDefinition,
	armed: bool, weapon_id: StringName, relationship: CombatPostRelationshipResult,
	cast: BattlePresentationProjection,
) -> void:
	if ordinary == null or not ordinary.has_base_result or action == null:
		return
	var base: CombatAttackResult = ordinary.base_result
	if base.outcome not in [CombatAttackResult.Outcome.DODGE, CombatAttackResult.Outcome.PARRY, CombatAttackResult.Outcome.HIT]:
		return
	var me: StringName = base.attacker_id
	var victim: StringName = base.defender_id
	var limb: String = String(base.calculation.selected_limb)
	var weapon: String = _weapon_name(armed, weapon_id)
	if base.calculation.hit_condition_applied and victim == cast.player_id:
		# hit_ob() tell_object()s the victim at once, before do_attack() prints its result.
		var hit: NpcHitCondition = base.calculation.hit_condition
		lines.append(BattleNarrationLine.new(tr(hit.message), -1, hit.color))
	if not action.legacy_action_text.is_empty():
		# TRANSLATORS: combatd.c: an attack's own line ({action}, e.g. $N用爪子往$n的$l一抓) and its "！".
		lines.append(BattleNarrationLine.new(vision(
			_limb_and_weapon(tr("{action}！").format({"action": tr(action.legacy_action_text)}), limb, weapon), me, victim, cast)))
	if base.has_standard_force_result and base.standard_force_result.outcome == StandardForceHitResult.Outcome.REFLECTION:
		# combatd.c adds the force hit's line before the damage line.
		lines.append(BattleNarrationLine.new(vision(
			tr(Es2CombatMessages.force_reflection_message(base.standard_force_result.reflection_mutation.requested_wound)), me, victim, cast)))
	if base.calculation.force_wound > 0 and base.calculation.force_hit_wound != null:
		# iceforce.c hit_ob() returns its line in place of the force hit's number.
		lines.append(BattleNarrationLine.new(vision(tr(base.calculation.force_hit_wound.message), me, victim, cast)))
	if not base.calculation.martial_message.is_empty():
		# spicyclaw.c hit_ob() returns its line after the force hit's.
		lines.append(BattleNarrationLine.new(vision(_limb_and_weapon(tr(base.calculation.martial_message), limb, weapon), me, victim, cast)))
	if base.calculation.weapon_bane != null:
		# sword.c hit_ob() returns its line at the weapon's turn, after the martial art's.
		var bane: WeaponGhostBane = base.calculation.weapon_bane
		lines.append(BattleNarrationLine.new(vision(tr(bane.line), me, victim, cast), -1, bane.color))
	var damage: int = -1
	var outcome: String
	match base.outcome:
		CombatAttackResult.Outcome.DODGE:
			var participant: BattleParticipantProjection = cast.participant(victim)
			outcome = _pick(Es2CombatMessages.dodge_messages(&"" if participant == null else participant.dodge_skill_id))
		CombatAttackResult.Outcome.PARRY:
			outcome = _pick(Es2CombatMessages.parry_messages(armed))
		CombatAttackResult.Outcome.HIT:
			damage = base.resource_mutation.requested_damage
			outcome = Es2CombatMessages.damage_message(damage, String(action.damage_type))
	var type: String = tr(Es2CombatMessages.damage_type_word(String(action.damage_type)))
	var status: CombatStatusReportBoundaryResult = ordinary.status_report_result if damage > 0 else null
	if status != null and status.outcome != CombatStatusReportBoundaryResult.Outcome.VALIDATED:
		status = null
	# DECISIONS「战斗界面」: the blow's line carries its short form (who · move → whom −N · wound).
	# Without a report_status (the blow felled them: their state tells it), the band is read
	# off the victim's 气 as the cast projects it now, when the cast has numbers.
	var ratio: int = -1 if status == null else status.ratio
	var struck: BattleParticipantProjection = cast.participant(victim)
	if ratio < 0 and damage > 0 and struck != null and struck.vitality != null and struck.vitality.maximum > 0:
		@warning_ignore("integer_division")
		ratio = struck.vitality.current * 100 / struck.vitality.maximum
	# DECISIONS「战斗演出」: the same line carries the blow for the cards' show.
	lines.append(BattleNarrationLine.new(
		vision(_limb_and_weapon(tr(outcome).format({"type": type}), limb, weapon), me, victim, cast), damage if damage > 0 else -1,
		ColoredLine.PLAIN, summary(me, victim, action, base.outcome, damage, ratio, cast),
	).with_blow(me, victim, shown_move_name(action), base.outcome, BattleVitalityBar.band_of_ratio(ratio) if ratio >= 0 and damage > 0 else -1).with_ring(action.tag, base.calculation.ring).with_arms(_weapon_skill(armed, weapon_id), String(action.damage_type)))
	if damage <= 0:
		return
	if status != null:
		var words: String = (
			Es2CombatMessages.effective_status_message(status.ratio)
			if status.value_source == CombatStatusReportBoundaryResult.ValueSource.EFFECTIVE_VITALITY
			else Es2CombatMessages.status_message(status.ratio)
		)
		# TRANSLATORS: combatd.c: how the one hit looks now ({status}, e.g. 受伤不轻，看起来状况并不太好。).
		lines.append(BattleNarrationLine.new(vision(tr("( $N{status} )").format({"status": tr(words)}), victim, &"", cast)))
	if relationship != null and relationship.has_winner_presentation_index:
		lines.append(BattleNarrationLine.new(vision(
			tr(Es2CombatMessages.WINNER[relationship.winner_presentation_index]), me, victim, cast)))


## The short form of one do_attack() (DECISIONS「战斗界面」): who, the move
## (CombatActionDefinition.display_name), whom, then −damage and the status_msg() band's
## word (`status_ratio`, -1 for none), or 闪开了 / 挡开了 / 没伤到.
static func summary(
	me: StringName, victim: StringName, action: CombatActionDefinition, outcome: int,
	damage: int, status_ratio: int, cast: BattlePresentationProjection,
) -> String:
	var parts: Dictionary = {
		"who": _t(cast.display_name(me)), "move": shown_move_name(action),
		"whom": _t(cast.display_name(victim)), "damage": damage,
	}
	match outcome:
		CombatAttackResult.Outcome.DODGE:
			# TRANSLATORS: a blow's short form: {who} used {move} on {whom}, who dodged.
			return _t("{who} · {move} → {whom} · 闪开了").format(parts)
		CombatAttackResult.Outcome.PARRY:
			# TRANSLATORS: a blow's short form: {whom} parried.
			return _t("{who} · {move} → {whom} · 挡开了").format(parts)
	if damage <= 0:
		# TRANSLATORS: a blow's short form: it landed but took no 气.
		return _t("{who} · {move} → {whom} · 没伤到").format(parts)
	if status_ratio < 0:
		# TRANSLATORS: a blow's short form: it took {damage} 气 (no status line followed).
		return _t("{who} · {move} → {whom} −{damage}").format(parts)
	parts["wound"] = BattleVitalityBar.band_word(status_ratio)
	# TRANSLATORS: a blow's short form: it took {damage} 气 and {whom} now reads {wound} (无碍 / 受伤不轻 / 伤势沉重 / 濒死).
	return _t("{who} · {move} → {whom} −{damage} · {wound}").format(parts)


## The move's name for the short form: the data's name (the 「」 in its text, 咬 / 抓 for a
## beast), else the last part of its id.
static func move_name(action: CombatActionDefinition) -> String:
	if action == null:
		return ""
	if not action.display_name.is_empty():
		return action.display_name
	var id: String = String(action.action_id)
	return id.get_slice("/", id.get_slice_count("/") - 1)


## The move's name in the shown language (its button, its title over the fighter, the short form).
## A name the data gives (咬, 抓) has its own translation; a name taken from the 「」 of the move's
## text has none, so it is taken from the same text in the shown language: the first thing quoted
## there ("Peaks Turn, Paths Wind," → Peaks Turn, Paths Wind; «Тропа вьётся меж пиков»; “봉회로전”).
## The Chinese name where the translated text quotes nothing (繁體 quotes it too: 「峰回路轉」).
static func shown_move_name(action: CombatActionDefinition) -> String:
	var name: String = move_name(action)
	var shown: String = _t(name)
	if action == null or shown != name or action.legacy_action_text.is_empty():
		return shown
	# The text as shown: in the source language (or untranslated) it is the text the name came from.
	var text: String = TranslationServer.translate(action.legacy_action_text)
	if text == action.legacy_action_text:
		return shown
	var quoted: String = quoted_in(text)
	return shown if quoted.is_empty() else quoted


## The first thing `text` quotes, in any of the marks the shown languages quote with; its own
## closing comma or stop left off. "" when it quotes nothing.
static func quoted_in(text: String) -> String:
	var best: int = -1
	var found: String = ""
	for pair: Array in [["「", "」"], ["『", "』"], ["“", "”"], ["«", "»"], ["\"", "\""], ["‘", "’"]]:  # NO_TRANSLATE: quote marks
		var start: int = text.find(pair[0])
		if start < 0 or (best >= 0 and start > best):
			continue
		var end: int = text.find(pair[1], start + 1)
		if end > start + 1:
			best = start
			found = text.substr(start + 1, end - start - 1)
	return found.strip_edges().trim_suffix(",").trim_suffix(".").trim_suffix("，").strip_edges()  # NO_TRANSLATE: punctuation


## A special file's lines with its attacks where it made them, each told as an
## ordinary do_attack() is. DECISIONS「战斗演出」: its first line opens the special on the
## attacker's card — named `label` (the player's own perform / spell / exert), else by the
## 「」 in that line, else 绝招.
func special(report: SpecialReport, cast: BattlePresentationProjection, label: String = "") -> Array[BattleNarrationLine]:
	var lines: Array[BattleNarrationLine] = []
	var said: Array[VisionLine] = report.lines()
	var attacks: Array[SpecialAttack] = report.attacks()
	var next: int = 0
	for index: int in range(said.size() + 1):
		while next < attacks.size() and attacks[next].line_index <= index:
			var attack: SpecialAttack = attacks[next]
			if attack.attacked():
				var blows: Array[BattleNarrationLine] = attack_chain(attack.forward, attack.chain, cast, attack.told, attack.reverse_told)
				# 战斗拍数 C: a special's blows sound and show as a special's.
				for blow: BattleNarrationLine in blows:
					if blow.has_blow and blow.actor_id == report.me_id:
						blow.with_special_blow()
				lines.append_array(blows)
			elif attack.guard_index >= 0:
				# fight() guarded instead (hasten.c): its guard_msg.
				lines.append(BattleNarrationLine.new(vision(tr(Es2CombatMessages.GUARD[attack.guard_index]), attack.attacker_id, attack.victim_id, cast)))
			next += 1
		if index < said.size():
			lines.append_array(seen([said[index]], cast))
	if not lines.is_empty():
		lines[0].with_special(report.me_id, special_title(label, lines[0].text))
	return lines


## 战斗运功 (DECISIONS「战斗运功」): the name of the art an exert function or a spell shows in
## the scene (battle_stage.json `arts`): "exert/<function>", "cast/<spell>".
static func art_key(kind: String, function_id: StringName) -> StringName:
	return &"" if function_id.is_empty() else StringName("%s/%s" % [kind, function_id])


## The art of the special an NPC ran: its exert function's or its spell's; a perform has none
## (its blows show it), nor has a surrender.
static func npc_art(action: NpcSpecialAction) -> StringName:
	if action == null:
		return &""
	match action.kind:
		NpcSpecialAction.Kind.EXERT:
			return art_key("exert", action.function_id)
		NpcSpecialAction.Kind.CAST:
			return art_key("cast", action.function_id)
	return &""


## The art of the player's action `action_id`: an exert's or a spell's (a spell cast at
## oneself that has a form of its own for it — 遁 beside 困 — is "cast/<spell>_self"), &"" for
## any other.
static func action_art(action_id: StringName) -> StringName:
	var exert: StringName = CombatExertTacticalPolicy.function_for(action_id)
	if ExertFunctions.has(exert):
		return art_key("exert", exert)
	var conjure := CombatConjureTacticalPolicy.function_for(action_id)
	if not conjure.is_empty():
		return art_key("conjure", conjure)
	var spell_id: StringName = CombatCastTacticalPolicy.function_for(action_id)
	var spell: CastFunction = SpecialFunctions.cast(spell_id)
	if spell != null:
		return art_key("cast", StringName("%s_self" % spell_id) if CombatCastTacticalPolicy.is_self(action_id) and not spell.self_label.is_empty() else spell_id)
	return &""


## Whom a special's lines are aimed at: the first $n that is not `actor_id` itself, &"" none.
static func aimed(lines: Array[VisionLine], actor_id: StringName) -> StringName:
	for line: VisionLine in lines:
		if not line.target_id.is_empty() and line.target_id != actor_id:
			return line.target_id
	return &""


## The name a special shows on the card: `label` when the caller knows it, else the first
## 「」 in its opening line, else 绝招.
static func special_title(label: String, first_line: String) -> String:
	if not label.is_empty():
		return label
	var open: int = first_line.find("「")
	var close: int = first_line.find("」", open + 1)
	if open >= 0 and close > open + 1:
		return first_line.substr(open, close - open + 1)
	# TRANSLATORS: the title over the card of one who used a special move the game has no name for.
	return _t("绝招")


## message_vision() lines (VisionLine) as the player sees them: a line said or a
## special's, in its colour; report_status() worded by combatd.c status_msg().
static func seen(vision_lines: Array[VisionLine], cast: BattlePresentationProjection) -> Array[BattleNarrationLine]:
	var lines: Array[BattleNarrationLine] = []
	for line: VisionLine in vision_lines:
		if line.is_status():
			lines.append(BattleNarrationLine.new(vision(tr_status(line.status_ratio), line.actor_id, &"", cast)))
			continue
		var text: String = _t(line.template).strip_edges()
		if not line.slots.is_empty():
			var slots: Dictionary = {}
			for key: String in line.slots:
				slots[key] = _t(line.slots[key])
			text = text.format(slots)
		if not line.actor_name.is_empty():
			text = text.replace("$N", _t(line.actor_name))
		var told := BattleNarrationLine.new(vision(text, line.actor_id, line.target_id, cast), -1, line.color)
		# 练功 四: a line come back to its actor, as written (nobody says it).
		if line.cue == VisionLine.CUE_ECHO:
			told.with_cue(BattleNarrationLine.CUE_ECHO, line.actor_id)
		# 战斗拍数 C: the scheduler's note of a beat won (「$N抢得一拍（隙）！」) cues the show; 战斗拍数
		# E: its notes of 失衡 and 露空 too. By the line's own cue: its words are another language's
		# by now (read by their Chinese beginning, no other language had the show).
		elif line.cue == VisionLine.CUE_EARNED:
			told.with_cue(BattleNarrationLine.CUE_EARNED)
		elif line.cue == VisionLine.CUE_STAGGER:
			told.with_cue(BattleNarrationLine.CUE_STAGGER)
		elif line.cue == VisionLine.CUE_EXPOSED:
			told.with_cue(BattleNarrationLine.CUE_EXPOSED)
		lines.append(told)
	return lines


## combatd.c report_status(): ( $N<status> ), the template _attack() tells a blow's with.
static func tr_status(ratio: int) -> String:
	return _t("( $N{status} )").format({"status": _t(Es2CombatMessages.status_message(ratio))})


func _pick(messages: Array[String]) -> String:
	return messages[_rng.randi_range(0, messages.size() - 1)]


static func _selected(selection: CombatActionSelectionResult) -> CombatActionDefinition:
	return null if selection == null or not selection.succeeded else selection.selected_action


## do_attack(): $w is the weapon's name, else the action's own "weapon" word,
## else it stays as written. No ported action has a "weapon" word (human.c,
## beast.c and liuh-ken.c set none), so an unarmed $w stays.
## 战斗演出 C: the weapon's skill (sword, blade, whip …), &"" bare-handed or unknown.
static func _weapon_skill(armed: bool, weapon_id: StringName) -> StringName:
	if not armed:
		return &""
	var item: ItemContentDefinition = GameContent.catalog().item(weapon_id)
	return &"" if item == null else item.weapon_skill_type


static func _weapon_name(armed: bool, weapon_id: StringName) -> String:
	if not armed:
		return ""
	var item: ItemContentDefinition = GameContent.catalog().item(weapon_id)
	return "" if item == null else item.display_name


## `limb` and `weapon` as authored; they go in translated.
static func _limb_and_weapon(text: String, limb: String, weapon: String) -> String:
	text = text.replace("$l", _t(limb))
	return text if weapon.is_empty() else text.replace("$w", _t(weapon))


## adm/simul_efun/message.c message_vision(msg, me, you) as the player sees it:
## as me, as you, or as someone else in the room. `message` is already in the shown
## language; the names, 你 and the pronouns go in translated.
## An English line's grammar forms (MessageGrammar) go first; a sentence it opens with "you"
## or a name in lower case comes out capitalised.
static func vision(message: String, me: StringName, you: StringName, cast: BattlePresentationProjection) -> String:
	var viewer: StringName = cast.player_id
	var target: MessageGrammar.Role = null if you.is_empty() else MessageGrammar.Role.new(viewer == you, cast.gender(you), _t(cast.display_name(you)))
	message = MessageGrammar.resolve(message, MessageGrammar.Role.new(viewer == me, cast.gender(me), _t(cast.display_name(me))), target)
	return MessageGrammar.capitalize(_filled(message, me, you, cast))


static func _filled(message: String, me: StringName, you: StringName, cast: BattlePresentationProjection) -> String:
	var viewer: StringName = cast.player_id
	var my_name: String = _t(cast.display_name(me))
	# TRANSLATORS: message_vision(): the player, for $N/$n/$P/$p in the ES2 combat lines.
	var player: String = _t("你")
	if viewer == me:
		message = message.replace("$P", player).replace("$N", player)
		if not you.is_empty():
			message = message.replace("$p", _t(Es2CombatMessages.pronoun(cast.gender(you)))).replace("$n", _t(cast.display_name(you)))
		return message
	if not you.is_empty() and viewer == you:
		return (message.replace("$P", _t(Es2CombatMessages.pronoun(cast.gender(me)))).replace("$p", player)
			.replace("$N", my_name).replace("$n", player))
	message = message.replace("$P", my_name).replace("$N", my_name)
	if not you.is_empty():
		var your_name: String = _t(cast.display_name(you))
		message = message.replace("$p", your_name).replace("$n", your_name)
	return message


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
