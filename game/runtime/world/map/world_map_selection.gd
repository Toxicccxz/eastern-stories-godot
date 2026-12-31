class_name WorldMapSelection
extends RefCounted
## What the player has selected (an NPC, a landmark, a corpse or a floor item) and the
## verbs on it: 查看, 攻击, 切磋, 打听, 转述, 说话, the context button and interact.
## Code moved from WorldMapController as it was; the map is `_map`.

## How near a thing must be for the HUD to offer its actions (owner, 2026-10-11): about
## a shop counter's reach. Doors and room services keep their own authored reach.
const NEARBY_REACH: float = 96.0
# TRANSLATORS: native (A2): 攻击 on one of the 武馆's 木人 (training dummies), which are for sparring only.
const SPAR_ONLY: String = "木人是武馆拆招用的，只能切磋，打坏了还得赔。"
## 战斗拍数 D: a guide spars its rounds with one whose eff_kee is at least this share of max_kee.
const LESSON_KEE_PERCENT: int = 70
# TRANSLATORS: a guide's refusal of 拆招 to a hurt player, when its data has none.
const LESSON_REFUSE_HURT: String = "你身上带着伤，先养好了再来拆招。"
# TRANSLATORS: a guide's refusal of 拆招 to another family's member, when its data has none.
const LESSON_REFUSE_FAMILY: String = "你是别派的弟子，我不便指点。"
# TRANSLATORS: a guide taking the player on for 拆招, when its data has none.
const LESSON_ACCEPT: String = "来，拆三回合，点到为止。"

var _map: WorldMapController
var selected_target: WorldInteractionTarget
var selected_landmark_available: bool = false

# The map's authorities, read as the controller reads them.
var session: WorldSessionController:
	get: return _map.session
var player_body: WorldCharacterBody2D:
	get: return _map.player_body
var _player: WorldPlayerRuntimeState:
	get: return _map.player_runtime()
var _world_interaction_random: WorldInteractionRandomSource:
	get: return _map.world_interaction_random_source()


func _init(controller: WorldMapController) -> void:
	_map = controller


func selected_interaction_target() -> WorldInteractionTarget:
	return selected_target


func selected_character_id() -> StringName:
	if selected_target == null or selected_target.kind != WorldInteractionTarget.Kind.CHARACTER:
		return &""
	return selected_target.target_id


func selected_npc() -> NpcRuntimeState:
	return _map.npcs.find_resident_npc(selected_character_id())


## A click or tap on an NPC in reach interacts with it (DECISIONS「说话和交互」), as E / A
## on it would; one out of reach does nothing.
func on_npc_selection_requested(character_id: StringName) -> void:
	on_thing_clicked(character_id)


## A click or tap on a landmark, a corpse or a floor item in reach does the same.
func on_thing_clicked(id: StringName) -> void:
	if _map.gameplay_open() and _map.hud() != null:
		_map.hud().interact_with(id)


func select_npc(character_id: StringName) -> bool:
	if not _map.gameplay_open() or session == null:
		return false
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(character_id)
	# name.c id() fails for one the player cannot see (a ghost): present() finds nothing.
	if npc == null or not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD or not _map.player_sees(npc):
		return false
	selected_target = WorldInteractionTarget.character(character_id)
	_map.hud().set_selected_target(npc)
	return true


func select_landmark(landmark_id: StringName) -> bool:
	if not _map.gameplay_open() or session == null or not _map.landmark_areas.has(landmark_id):
		return false
	var landmark: WorldLandmarkDefinition = GameContent.catalog().landmark(landmark_id)
	selected_target = WorldInteractionTarget.landmark(landmark_id)
	selected_landmark_available = _map.landmark_available(landmark)
	_map.hud().set_selected_landmark(landmark, selected_landmark_available)
	return true


func inspect_selected() -> bool:
	if not _map.gameplay_open() or session == null or selected_target == null:
		return false
	match selected_target.kind:
		WorldInteractionTarget.Kind.ITEM:
			var floor_view: WorldFloorItemView = _map.floor_items.selected_floor_item()
			if floor_view != null:
				var floor_content: ItemContentDefinition = _map.floor_items.floor_item_content(floor_view)
				if floor_content == null or not _map.floor_items.floor_item_in_player_zone(floor_view):
					return false
				_map.hud().show_item_inspection(floor_content.display_name, floor_content.shown_description())
				return true
			var corpse: CorpseState = _map.corpses.find_corpse(selected_target.target_id)
			if corpse == null or not _map.corpses.corpse_is_live_in_world(corpse):
				return false
			_map.hud().show_corpse_inspection(_map.corpses.corpse_name(corpse), _map.corpses.corpse_content_count(corpse), _map.corpses.corpse_long(corpse))
			return true
		WorldInteractionTarget.Kind.LANDMARK:
			var landmark: WorldLandmarkDefinition = GameContent.catalog().landmark(selected_target.target_id)
			var policy: WorldLandmarkPolicy = null if landmark == null else WorldLandmarkPolicies.create(landmark.policy)
			if policy == null:
				return false
			# look <item>: item_desc may be a function (house3.c's web calls a spider in).
			_map.hud().show_landmark_inspection(landmark, policy.look(_map, landmark))
			return true
	var npc: NpcRuntimeState = selected_npc()
	if npc == null or not npc.exists_in_map:
		return false
	var gender: StringName = npc.character_state.gender
	_map.hud().show_inspection(
		npc.definition(), FamilyRelation.of_npc(_player.state, npc.definition(), gender), gender,
		_map.combat_outlook(npc).shown(TranslationServer.translate(Es2CombatMessages.pronoun(gender))),
		"" if npc.mood() == null else npc.mood().title,
	)
	_map.hostilities.look_berserk(npc)
	return true


func attack_selected() -> CombatSliceInitiationResult:
	var target: NpcRuntimeState = selected_npc() if _map.gameplay_open() else null
	if target == null:
		return CombatSliceInitiationResult.new()
	# DECISIONS「不能动手的人」: one the story will not let the player fight answers 攻击 with its
	# own line (`fight_deferred`) and nothing starts: no fight, no hostility, no time.
	var refusal: String = target.definition().dealings().fight_refusal()
	if not refusal.is_empty():
		_map.hud().append_log_lines([tr(refusal)])
		return CombatSliceInitiationResult.new()
	# kill.c checks the attacker's room, which in ES2 is also the target's.
	var catalog: ContentCatalog = GameContent.catalog()
	if catalog.zone_forbids_fighting(_player.world_location().zone_id) or catalog.zone_forbids_fighting(target.world_location().zone_id):
		_map.hud().append_log_lines([tr("这里不准战斗。")])
		return CombatSliceInitiationResult.new()
	# present(arg, environment(me)): an NPC selected before it walked away is not here.
	if not target.world_location().shares_combat_location(_player.world_location()):
		_map.hud().append_log_lines([tr("这里没有这个人。")])
		return CombatSliceInitiationResult.new()
	# A2: the 武馆's 木人 are for sparring only.
	if target.definition().spar_only():
		_map.hud().append_log_lines([tr(SPAR_ONLY)])
		return CombatSliceInitiationResult.new()
	# DECISIONS「主线卡死点」: one the story keeps, lying unconscious, is not to be finished.
	if target.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and _map.story_keeps(target.character_id):
		# TRANSLATORS: the player tries to attack {npc}, who lies unconscious and whom a step of the 任务 page still needs.
		_map.hud().append_log_lines([tr("{npc}已经倒了。{npc}还有用，留{npc}一条命。").format({"npc": tr(target.definition().display_name)})])
		return CombatSliceInitiationResult.new()
	# cmds/std/kill.c: $N对著$n喝道：「<rude>！今日不是你死就是我活！」, then
	# obj->kill_ob(me) warns the player (_map.hostilities.announce_fight()).
	var shout: String = tr("你对著{npc}喝道：「{rude}！今日不是你死就是我活！」").format({
		"npc": tr(target.definition().display_name),
		"rude": tr(RankWords.query_rude(target.character_state.gender, target.age, target.definition().class_id)),
	})
	# An NPC's own kill_ob() that answers otherwise (oldman.c: his ghost story, then gone).
	var hooks: NpcHooks = target.definition().hooks()
	if hooks != null and hooks.has_kill_ob():
		var told: Array[ColoredLine] = [ColoredLine.new(shout)]
		for line: NpcLine in hooks.kill_ob_lines:
			told.append(line.colored(target.definition().display_name, ""))
		_map.hud().append_colored_lines(told)
		_map.npcs.vanish(target)
		return CombatSliceInitiationResult.new()
	return _map.hostilities.initiate_lethal_combat(_player.character_id, target.character_id, [shout])


## cmds/std/fight.c for the selected NPC: ask a speaking character to spar; it
## accepts or refuses (NpcSparConsent). Beasts are not asked (no button).
func spar_selected() -> CombatSliceInitiationResult:
	var target: NpcRuntimeState = selected_npc() if _map.gameplay_open() else null
	if target == null or not target.definition().can_speak() or not GameContent.catalog().ladder.may_ask(_player.state, target.definition()):
		return CombatSliceInitiationResult.new()
	var catalog: ContentCatalog = GameContent.catalog()
	var name: String = tr(target.definition().display_name)
	if catalog.zone_forbids_fighting(_player.world_location().zone_id):
		_map.hud().append_log_lines([tr("这里禁止战斗。")])
		return CombatSliceInitiationResult.new()
	# present(arg, environment(me)): only someone in the same place can be asked.
	if not target.world_location().shares_combat_location(_player.world_location()):
		_map.hud().append_log_lines([tr("你想攻击谁？")])
		return CombatSliceInitiationResult.new()
	if target.relationship.has_opponent(_player.character_id):
		_map.hud().append_log_lines([tr("加油！加油！加油！")])
		return CombatSliceInitiationResult.new()
	if target.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		_map.hud().append_log_lines([tr("%s已经无法战斗了。") % name])
		return CombatSliceInitiationResult.new()
	var player_state: CharacterState = _player.state
	var lines: Array[String] = [tr("你对著{npc}说道：{self}{name}，领教{respect}的高招！").format({
		"npc": name, "self": tr(RankWords.query_self(player_state.gender, _player.facts.age, player_state.affiliation.class_id)),
		"name": _player.facts.display_name,
		"respect": tr(RankWords.query_respect(target.character_state.gender, target.age, target.definition().class_id, target.definition().rank_respect)),
	})]
	var consent: NpcSparConsent = spar_consent(target, true)
	var result := CombatSliceInitiationResult.new()
	if consent.accepted:
		var participants: Array[CombatSliceCharacterBinding] = _map.combat_lifecycle.build_participants()
		var player_binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(participants, _player.character_id)
		var target_binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(participants, target.character_id)
		result = (
			# accept_fight() answered with kill_ob(): the NPC hunts the challenger.
			session.combat_encounter_coordinator().start_production(target_binding, player_binding, CombatTriggerCause.Value.NPC_AGGRESSION, true)
			if consent.kill
			else session.combat_encounter_coordinator().start_production(player_binding, target_binding, CombatTriggerCause.Value.PLAYER_SPAR)
		)
	var started: bool = result.outcome == CombatSliceInitiationResult.Outcome.COMPLETED
	if consent.accepted and not started:
		# Accepted, yet this encounter model cannot hold the fight (e.g. someone
		# else's fight marks): say no rather than accept into nothing.
		if OS.is_debug_build():
			push_warning("Spar with %s accepted but not started: %s" % [target.character_id, CombatSliceInitiationResult.Outcome.find_key(result.outcome)])
	else:
		for line: NpcSparConsent.Line in consent.lines:
			var text: String = tr(line.text).replace("$RESPECT", tr(consent.respect)).replace("$SELF", tr(consent.npc_self))
			lines.append(NpcLine.acting(name, text) if line.emote else tr("{npc}说道：{line}").format({"npc": name, "line": text}))
	if not started:
		lines.append(tr("看起来%s并不想跟你较量。") % name)
	elif not consent.kill and spar_is_armed(target) and not GameContent.catalog().ladder.invited(player_state, target.definition().definition_id):
		# combatd.c wounds on `is_killing || weapon`: unlike a bare-handed spar, a
		# blade draws blood. Native hint; ES2 says nothing here.
		lines.append(tr("刀剑无眼，持兵刃比试可能真的受伤。"))
	if started:
		_map.hostilities.announce_fight(lines)
	else:
		_map.hud().append_log_lines(lines)
	return result


## 战斗拍数 D (DECISIONS「战斗拍数 D」): the school guided by the selected NPC (families.json
## `guides`), null for anyone else.
func selected_guide() -> FamilyDefinition.SchoolGuide:
	var target: NpcRuntimeState = selected_npc()
	var guide: FamilyDefinition.SchoolGuide = null if target == null else GameContent.catalog().guide_of_npc(target.definition().definition_id)
	# 师娘彩蛋第二批 Z2: a guide with a `when` is none to one it does not hold for.
	if guide != null and _player != null and not guide.offered_to(_player.state):
		return null
	return guide


## Why the guide will not spar its three rounds with the player now ("" when it will): the
## player is hurt (eff_kee under LESSON_KEE_PERCENT, as the guide reads it), or of another
## family than the guide's and its master's; the guide's own words.
func lesson_refusal(target: NpcRuntimeState, guide: FamilyDefinition.SchoolGuide) -> String:
	if target == null or guide == null or _player == null:
		return ""
	# 师娘彩蛋 花紫会 H2: a lesson given in one place only (七娘's boat), and a goal failed tonight.
	if not guide.at_zone.is_empty() and target.world_location().zone_id != guide.at_zone:
		return guide.refuse_elsewhere
	if guide.has_goal() and _player.state.marks.get(guide.fail_mark, 0) != 0:
		return guide.refuse_again
	if _kee_percent(_player.state) < LESSON_KEE_PERCENT:
		return guide.refuse_hurt if not guide.refuse_hurt.is_empty() else LESSON_REFUSE_HURT
	# A lesson whose blows draw kee asks for the kee too, not only that no wound holds it down.
	var vitality: CharacterResourceState = _player.state.vitality
	if guide.has_goal() and vitality.maximum > 0 and vitality.current * 100 < vitality.maximum * LESSON_KEE_PERCENT:
		return guide.refuse_hurt if not guide.refuse_hurt.is_empty() else LESSON_REFUSE_HURT
	var own: StringName = _player.state.family.family_id
	if own.is_empty():
		return ""
	var catalog: ContentCatalog = GameContent.catalog()
	var theirs: Array[StringName] = []
	for npc: NpcDefinition in [target.definition(), catalog.npc(guide.master_id)]:
		if npc != null and npc.teaching() != null and not npc.teaching().family_id.is_empty():
			theirs.append(npc.teaching().family_id)
	if theirs.has(own):
		return ""
	return guide.refuse_family if not guide.refuse_family.is_empty() else LESSON_REFUSE_FAMILY


## Whether a guide's 拆招 is offered at all: only with more than one beat a round (ES2's one beat
## has nothing to point out).
func lessons_offered() -> bool:
	return GameContent.catalog().pacing().beat_rules().round_beats > 1


## 拆招 with the selected guide: three harmless rounds (CombatEncounterCoordinator.start_lesson),
## opened as a spar is, or the guide's refusal said.
func lesson_selected() -> CombatSliceInitiationResult:
	var target: NpcRuntimeState = selected_npc() if _map.gameplay_open() else null
	var guide: FamilyDefinition.SchoolGuide = selected_guide()
	if target == null or guide == null or not lessons_offered() or not target.definition().can_speak() or target.definition().dealings().is_fight_deferred():
		return CombatSliceInitiationResult.new()
	var name: String = tr(target.definition().display_name)
	if GameContent.catalog().zone_forbids_fighting(_player.world_location().zone_id):
		_map.hud().append_log_lines([tr("这里禁止战斗。")])
		return CombatSliceInitiationResult.new()
	if not target.world_location().shares_combat_location(_player.world_location()) or target.relationship.has_opponent(_player.character_id):
		return CombatSliceInitiationResult.new()
	if target.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		_map.hud().append_log_lines([tr("%s已经无法战斗了。") % name])
		return CombatSliceInitiationResult.new()
	var skill: SkillDefinition = GameContent.catalog().skill(guide.skill_id)
	# TRANSLATORS: the player asks a school's guide for three rounds of 拆招: {npc} the guide, {skill} the school.
	var lines: Array[String] = [tr("你向{npc}讨教{skill}，请{npc}拆几招给你看。").format({"npc": name, "skill": tr(skill.display_name) if skill != null else String(guide.skill_id)})]
	if not guide.row.is_empty():
		# TRANSLATORS: the player asks a guide for a trial named by its own row (七娘's 讨三手): {npc} the guide, {row} the trial's name.
		lines = [tr("你向{npc}请教「{row}」。").format({"npc": name, "row": tr(guide.row)})]
	var refusal: String = lesson_refusal(target, guide)
	if not refusal.is_empty():
		lines.append(tr("{npc}说道：{line}").format({"npc": name, "line": CombatInsights.fill(refusal, GameContent.catalog().npc(guide.master_id))}))
		_map.hud().append_log_lines(lines)
		return CombatSliceInitiationResult.new()
	var participants: Array[CombatSliceCharacterBinding] = _map.combat_lifecycle.build_participants()
	var player_binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(participants, _player.character_id)
	var target_binding: CombatSliceCharacterBinding = CombatSliceProjectionBuilder.find_binding(participants, target.character_id)
	var result: CombatSliceInitiationResult = session.combat_encounter_coordinator().start_lesson(player_binding, target_binding, guide)
	if result.outcome != CombatSliceInitiationResult.Outcome.COMPLETED:
		lines.append(tr("看起来%s并不想跟你较量。") % name)
		_map.hud().append_log_lines(lines)
		return result
	var accept: String = guide.accept if not guide.accept.is_empty() else LESSON_ACCEPT
	lines.append(tr("{npc}说道：{line}").format({"npc": name, "line": CombatInsights.fill(accept, GameContent.catalog().npc(guide.master_id))}))
	_map.hostilities.announce_fight(lines)
	return result


## fight.c's answer `target` gives the player now: NpcSparConsent.decide() draws
## nothing, so the HUD can know it before asking. `asked`: the spar itself, where an
## attitude that is a function (kid2.c) is drawn from the world-interaction stream.
func spar_consent(target: NpcRuntimeState, asked: bool = false) -> NpcSparConsent:
	var player_state: CharacterState = _player.state
	var attitude: int = -1
	var roll: NpcRandomText = target.definition().attitude_roll()
	if asked and roll != null:
		attitude = NpcContentRecords.attitude_of(String(roll.pick(_world_interaction_random.legacy_random(roll.bound))))
	return NpcSparConsent.decide(target, NpcSparConsent.Challenger.new(
		player_state.gender, _player.facts.age, player_state.affiliation.class_id, player_state.family.family_id, player_state.marks,
	), attitude, GameContent.catalog().ladder.invited(player_state, target.definition().definition_id))


func selected_spar_risk() -> WorldMapController.SparRisk:
	var target: NpcRuntimeState = selected_npc() if _map.gameplay_open() else null
	if (
		target == null or not target.definition().can_speak() or not GameContent.catalog().ladder.may_ask(_player.state, target.definition())
		or GameContent.catalog().zone_forbids_fighting(_player.world_location().zone_id)
		or not target.world_location().shares_combat_location(_player.world_location())
		or target.relationship.has_opponent(_player.character_id)
		or target.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE
	):
		return WorldMapController.SparRisk.NONE
	var consent: NpcSparConsent = spar_consent(target)
	if not consent.accepted:
		return WorldMapController.SparRisk.NONE
	if consent.kill:
		return WorldMapController.SparRisk.DEADLY
	if GameContent.catalog().ladder.invited(_player.state, target.definition().definition_id):
		return WorldMapController.SparRisk.NONE
	if spar_is_armed(target):
		return WorldMapController.SparRisk.ARMED
	return WorldMapController.SparRisk.STRONGER if selected_spar_stronger() else WorldMapController.SparRisk.NONE


## The selected NPC is clearly stronger than the player (RelativeStrength).
func selected_spar_stronger() -> bool:
	var target: NpcRuntimeState = selected_npc()
	return target != null and _player != null and RelativeStrength.clearly_stronger(
		_player.state.progression.combat_experience, target.character_state.progression.combat_experience,
	)


## attack_selected() would start a fight (none of kill.c's refusals).
func selected_attack_starts() -> bool:
	var target: NpcRuntimeState = selected_npc() if _map.gameplay_open() else null
	var catalog: ContentCatalog = GameContent.catalog()
	return (
		target != null and not target.definition().dealings().is_fight_deferred()
		and not target.definition().spar_only()
		and not catalog.zone_forbids_fighting(_player.world_location().zone_id)
		and not catalog.zone_forbids_fighting(target.world_location().zone_id)
		and target.world_location().shares_combat_location(_player.world_location())
	)


## Whether a spar with `target` is fought with a weapon in hand (the player's or
## its): combatd.c then wounds as in a fight to the death.
func spar_is_armed(target: NpcRuntimeState) -> bool:
	return target != null and _player != null and (
		not _player.state.equipment.is_primary_hand_empty() or not target.character_state.equipment.is_primary_hand_empty()
	)


## cmds/std/ask.c: the selected NPC can be asked when it speaks and is here
## (present()); a beast gets no 打听, as it gets no 切磋.
func can_ask_selected() -> bool:
	return can_ask(selected_npc())


## can_ask_selected() for any NPC (the HUD's nearby groups).
func can_ask(npc: NpcRuntimeState) -> bool:
	var target: NpcRuntimeState = npc if _map.gameplay_open() else null
	return (
		target != null and target.definition().can_speak() and target.exists_in_map
		and target.life_status != CharacterRuntimeLifeStatus.Value.DEAD
		and _player != null and target.world_location().shares_combat_location(_player.world_location())
	)


## The selected NPC when it is in the player's place (present()), alive: one an exert
## that names its target works on (lifeheal.c), awake or not.
func selected_npc_here() -> NpcRuntimeState:
	return npc_here(selected_npc())


## selected_npc_here() for any NPC: the NPC when it is in the player's place, else null.
func npc_here(npc: NpcRuntimeState) -> NpcRuntimeState:
	var target: NpcRuntimeState = npc if _map.gameplay_open() else null
	if (
		target == null or not target.exists_in_map or target.life_status == CharacterRuntimeLifeStatus.Value.DEAD
		or _player == null or not target.world_location().shares_combat_location(_player.world_location())
	):
		return null
	return target


## eff_kee * 100 / max_kee (herbalist.c heal_me()).
@warning_ignore("integer_division")
static func _kee_percent(state: CharacterState) -> int:
	return 0 if state.vitality.maximum <= 0 else state.vitality.effective * 100 / state.vitality.maximum


## What the selected NPC can be asked about, in ES2's listing order (NpcInquiry): every
## topic ask.c takes, 这里, 名字 and 传闻 among them. The 打听 list shows shown_topics().
func ask_topics_selected() -> Array[String]:
	var topics: Array[String] = []
	if can_ask_selected():
		topics = NpcInquiry.topics(selected_npc().definition(), selected_npc().forgotten_topics(), _player.state.marks)
	return topics


## The 打听 list (DECISIONS「打听话题」): the topics `npc` has an answer of its own to now (not
## ask.c's 没听说过 or 名字's and 这里's set lines), those that lead somewhere first (LEADS), then
## those with hearsay the 见识录 lacks (LORE), then the ones not yet heard as they would be
## answered now, then those heard already (SPENT), each kept in ES2's order. Empty when it
## cannot be asked.
func shown_topics(npc: NpcRuntimeState) -> Array[Array]:
	var leads: Array[Array] = []
	var lore: Array[Array] = []
	var fresh: Array[Array] = []
	var spent: Array[Array] = []
	if not can_ask(npc):
		return leads
	var definition: NpcDefinition = npc.definition()
	var asker: NpcInquiry.Asker = _asker()
	for topic: String in NpcInquiry.topics(definition, npc.forgotten_topics(), _player.state.marks):
		if not NpcInquiry.answers_now(definition, topic, asker, npc.flags(), npc.forgotten_topics()):
			continue
		match topic_standing(npc, topic, asker):
			NpcInquiry.Standing.LEADS:
				leads.append([topic, NpcInquiry.Standing.LEADS])
			NpcInquiry.Standing.LORE:
				lore.append([topic, NpcInquiry.Standing.LORE])
			NpcInquiry.Standing.SPENT:
				spent.append([topic, NpcInquiry.Standing.SPENT])
			_:
				fresh.append([topic, NpcInquiry.Standing.FRESH])
	return leads + lore + fresh + spent


## Whether shown_topics(`npc`) would list anything (without judging how each stands).
func has_topics(npc: NpcRuntimeState) -> bool:
	if not can_ask(npc):
		return false
	var asker: NpcInquiry.Asker = _asker()
	for topic: String in NpcInquiry.topics(npc.definition(), npc.forgotten_topics(), _player.state.marks):
		if NpcInquiry.answers_now(npc.definition(), topic, asker, npc.flags(), npc.forgotten_topics()):
			return true
	return false


## shown_topics() of the selected NPC.
func shown_topics_selected() -> Array[Array]:
	return shown_topics(selected_npc()) if can_ask_selected() else []


## How `topic` of `npc` stands for the player now (NpcInquiry.Standing): its answer moves
## something on, or a quest step or a 任务 page entry waits for it (LEADS); it tells a school's
## hearsay the 见识录 lacks, or a line a chain of hearsay on the 任务 page waits for (LORE;
## DECISIONS「志怪甲」); heard before and answered the same way now (SPENT); else FRESH. One lying unconscious answers nothing: FRESH.
func topic_standing(npc: NpcRuntimeState, topic: String, asker: NpcInquiry.Asker = null) -> NpcInquiry.Standing:
	if npc == null or _player == null or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		return NpcInquiry.Standing.FRESH
	var definition: NpcDefinition = npc.definition()
	var who: NpcInquiry.Asker = _asker() if asker == null else asker
	var key: String = NpcInquiry.asked_key(definition, topic)
	var catalog: ContentCatalog = GameContent.catalog()
	if (
		NpcInquiry.moves_on(definition, topic, who, npc.flags(), _player.temp_marks, _map.floor_items.violates_unique, npc.forgotten_topics())
		or StoryQuestLog.waits_for_heard(_player.state, definition.definition_id, key, catalog.story_quests())
		or JournalLog.waits_for_heard(_player.state, definition.definition_id, key, catalog.journal_chains())
	):
		return NpcInquiry.Standing.LEADS
	var hearsay: String = NpcInquiry.hearsay_now(definition, topic, who, npc.flags(), npc.forgotten_topics())
	if not hearsay.is_empty() and not CombatInsights.has_heard(_player.state, hearsay):
		return NpcInquiry.Standing.LORE
	if JournalLog.waits_for_heard(_player.state, definition.definition_id, key, catalog.journal_chains(), true):
		return NpcInquiry.Standing.LORE
	var heard: int = int(_player.state.asked_topics.get(NpcInquiry.heard_key(definition, topic), 0))
	if heard != 0 and heard == NpcInquiry.answer_id_of(definition, topic, who, npc.flags(), npc.forgotten_topics()):
		return NpcInquiry.Standing.SPENT
	return NpcInquiry.Standing.FRESH


## The player as ask.c's asker: rankd.c's facts, how hurt they are, their marks and what they carry.
func _asker() -> NpcInquiry.Asker:
	var asker := NpcInquiry.Asker.new(_player.state.gender, _player.facts.age, _player.state.affiliation.class_id, _kee_percent(_player.state), _player.state.marks, _player.state.progression.combat_experience, _map.acts.facts().carried)
	asker.family_id = _player.state.family.family_id
	asker.thief = CrimeRecord.thief(_player.state)
	# DECISIONS「志怪甲」: a rule's `asker_when`, judged as the player stands now.
	asker.holds = session.quest_condition_test() if session != null else Callable()
	return asker


## ask <npc> about <topic> on the selected NPC; its lines go to the log too. What
## the answer does happens here: marks on the player (d/green's set_temp() flags) and
## an item the NPC hands over (give.c; one the player cannot carry lands at their feet).
func ask_selected(topic: String) -> Array[String]:
	if not ask_topics_selected().has(topic):
		return []
	var target: NpcRuntimeState = selected_npc()
	var zone: ZoneDefinition = GameContent.catalog().zone(target.world_location().zone_id)
	var asker: NpcInquiry.Asker = _asker()
	var answer: NpcInquiry.Answer = NpcInquiry.answer(
		target.definition(), target.character_state.gender, target.age,
		target.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE,
		asker,
		topic, "" if zone == null else zone.display_name, _world_interaction_random, _map.floor_items.violates_unique,
		target.forgotten_topics(), target.flags(),
	)
	if answer.vendor_list:
		_vendor_list(target, answer)
	for forgotten: String in answer.forgets:
		target.forget_topic(forgotten)
	for mark: String in answer.marks:
		_player.state.marks[mark] = 1
	# DECISIONS「问话给头衔」: set("title") by a word (晚月 A: 蓝止萍 makes one 晚月庄护法).
	if not answer.title.is_empty():
		_player.take_title(answer.title)
	# DECISIONS「问话清偷窃记录」: the record of caught steals wiped by a word (花紫会 B: 认了二十三个结).
	if answer.pardons_thief:
		CrimeRecord.add_thief(_player.state, -CrimeRecord.thief(_player.state))
	# 战斗拍数 D: the town's hearsay and a guide's 打法 heard go on the 见识录.
	if answer.answered and target.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
		CombatInsights.heard(_player.state, answer.hearsay)
	# What was said goes on the 任务 page (an NPC out cold, or one that does not know, says nothing).
	var heard: Array[JournalLog.Fresh] = []
	var quests_heard: Array[StoryQuestLog.Fresh] = []
	if answer.answered and target.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
		# A quick question can precede the first greeting and the journal tick. Record
		# the meeting before the answer, while this speaker is still present.
		_map.npc_life.meet(target)
		heard = JournalLog.heard_entries(_player.state, target.definition().definition_id, NpcInquiry.asked_key(target.definition(), topic), GameContent.catalog().journal_chains())
		quests_heard = StoryQuestLog.heard(_player.state, target.definition().definition_id, NpcInquiry.asked_key(target.definition(), topic), GameContent.catalog().story_quests())
	for temp: String in answer.temps:
		_player.temp_marks[temp] = 1
	if not answer.hands_over.is_empty():
		_hand_over(target, answer)
	# DECISIONS「收走」: what the answer takes from the asker, before what it gives.
	for taken_id: StringName in answer.takes:
		_map.acts.take_from_player(taken_id)
	# captain.c tell_story(): call_out("make_stage", 2, who, 0).
	if answer.make != null:
		_map.npc_life.start_making(target, answer.make)
	if not answer.gives.is_empty():
		var content: ItemContentDefinition = GameContent.catalog().item(answer.gives)
		var given: StringName = &"" if content == null else _map.floor_items.give_new_item_to_player(answer.gives)
		if not given.is_empty():
			# give.c to the receiver: "<npc>给你一<unit><name>。"
			answer.say(tr("{npc}给你{item}。").format({"npc": tr(target.definition().display_name), "item": HeldItemFacts.one_unit(content)}))
			var at_feet: String = _map.floor_items.at_feet_line(given, content)
			if not at_feet.is_empty():
				answer.say(at_feet)
			if not answer.mark_on_give.is_empty():
				_player.state.marks[answer.mark_on_give] = 1
	# The answer is read in the dialogue box: lit in 消息 as there (DECISIONS「关键信息高亮」).
	_map.hud().append_read_lines(answer.lines)
	# What was recorded of the answer, after the answer itself.
	session.tell_journal(heard)
	session.tell_quests(quests_heard)
	# guard.c ask_me(): the NPC turns (its mood: title, nickname, applies, a blade book in
	# hand) and kill_ob()s the asker.
	if not answer.mood.is_empty():
		var hooks: NpcHooks = target.definition().hooks()
		if hooks != null and hooks.moods.has(answer.mood):
			var mood: NpcMood = hooks.moods[answer.mood]
			target.put_in_mood(mood)
			for item_id: StringName in mood.carry:
				_map.floor_items.give_new_item_to(target, item_id)
	if answer.attacks:
		_map.npc_kills_player(target)
	# 主线 第五章: an answer that is a leave-taking (陈显祖's 走吧): gone for good, as an act's `leave`.
	if answer.leaves:
		_map.npcs.leave_for_good(target)
	# 天邪 A: another in the room goes with the answer (the spy slipping away while the wrong man is held).
	if not answer.also_leaves.is_empty():
		var going: NpcRuntimeState = _map.npcs.first_npc_in_zone(answer.also_leaves, target.world_location().zone_id, true)
		if going != null:
			_map.npcs.leave_for_good(going)
		else:
			# Nobody of them standing in the room (knocked down, away): their spawn's `until` takes them next time.
			push_warning("also_leaves: no '%s' standing beside %s" % [answer.also_leaves, target.definition().definition_id])
	# 晚月 B (DECISIONS「演完回屋」): the answer changes who is on the stage, judged in front of the player.
	if answer.restage and session != null:
		WorldStoryPresence.stage(session, _map)
	# DECISIONS「打听话题」: heard, the topic is remembered with the answer it would get now that the
	# answer is done (its marks set, its gift carried): asked again for that, it shows dimmed — the
	# 好了好了 that follows a told story is not news. An answer that differs later shows again.
	if answer.answered and target.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
		var now: int = NpcInquiry.answer_id_of(target.definition(), topic, _asker(), target.flags(), target.forgotten_topics())
		var heard_key: String = NpcInquiry.heard_key(target.definition(), topic)
		if now != 0:
			_player.state.asked_topics[heard_key] = now
		else:
			_player.state.asked_topics.erase(heard_key)
	# 终章 C: an answer that ends the story (DECISIONS「结局讲述」).
	if not answer.epilogue.is_empty():
		session.play_epilogue(answer.epilogue)
	if _map.hud().inventory_is_open():
		_map.hud().show_inventory(session.player_inventory_rows())
	return answer.texts()


## feature/vendor.c get_vendor_list(): the goods and their prices (price_string()), as
## `list` writes them; an NPC that sells nothing writes nothing.
func _vendor_list(npc: NpcRuntimeState, answer: NpcInquiry.Answer) -> void:
	var vendor: VendorDefinition = GameContent.catalog().vendor(npc.definition().dealings().vendor_id)
	if vendor == null:
		return
	answer.say(tr("你可以购买下列这些东西："))
	for key: String in vendor.goods_keys():
		var content: ItemContentDefinition = GameContent.catalog().item(vendor.item_definition_id(key))
		if content != null:
			answer.say(tr("{item}：{price}").format({"item": tr(content.display_name), "price": VendorService.price_string(vendor.price(key, content))}))


## command("give <it> to <player>") within an answer: the NPC's own carried item of that
## kind, give.c's line to the receiver, then what it says after (or, with none left,
## what it says instead).
func _hand_over(npc: NpcRuntimeState, answer: NpcInquiry.Answer) -> void:
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, npc.character_id)
	var carried: StringName = &""
	for item_id: StringName in _map.inventory_state().direct_children(holder):
		var item: ItemInstance = _map.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == answer.hands_over:
			carried = item_id
			break
	var content: ItemContentDefinition = GameContent.catalog().item(answer.hands_over)
	var npc_owner := ItemLifecycleOwnerContext.new(npc.character_id, npc.character_state.equipment, npc.armor)
	var authorities := ItemHandlingService.Authorities.new(
		MoneyInventoryContext.new(npc_owner, _map.inventory_state(), _map.stack_collection(), _map.item_instance_index()),
		_map.food_collection(), _map.liquid_collection(), _map.item_id_allocator(),
	)
	var player_owner := ItemLifecycleOwnerContext.new(_player.character_id, _player.state.equipment, _player.armor)
	var held: int = 0 if carried.is_empty() else (_map.stack_collection().stack_state(carried).amount if _map.stack_collection().has_stack(carried) else 1)
	var moved: StringName = &"" if carried.is_empty() else ItemHandlingService.npc_hands_over(
		carried, answer.hands_over_amount, player_owner, _player.maximum_encumbrance, authorities,
	)
	if content == null or carried.is_empty():
		answer.lines.append_array(answer.after_empty)
		return
	# What goes: `amount` of them, or all he had when that was fewer (0: the whole
	# object, give.c's 一<unit><name>).
	var amount: int = 0 if answer.hands_over_amount <= 0 else mini(answer.hands_over_amount, held)
	var item_text: String = HeldItemFacts.one_unit(content)
	if amount == 2:
		# TRANSLATORS: two of a stack (两枚棋子): {unit} its measure word, {item} its name.
		item_text = tr("两{unit}{item}").format({"unit": tr(content.base_unit), "item": tr(content.display_name)})
	elif amount > 0:
		item_text = HeldItemFacts.counted(content, amount)
	if moved.is_empty():
		# DECISIONS「拿不动就说拿不动」: he has it, the player cannot carry it — said so, and it
		# stays his (give.c told only the giver); what he says is what he says having none to give.
		# TRANSLATORS: an NPC would hand the player {item} but the player carries too much.
		answer.say(tr("{npc}想给你{item}，可你身上的东西太多，拿不动了。").format({"npc": tr(npc.definition().display_name), "item": item_text}))
		answer.lines.append_array(answer.after_empty)
		return
	# give.c to the receiver: "<npc>给你<amount><unit><name>。"
	answer.say(tr("{npc}给你{item}。").format({"npc": tr(npc.definition().display_name), "item": item_text}))
	answer.lines.append_array(answer.after)


## The lines the player can say beside the selected NPC that it answers (relay_say():
## oldman2.c's 必有妖孽); the UI offers them as 接话 instead of typing `say`.
func relay_phrases_selected() -> Array[String]:
	var phrases: Array[String] = []
	if can_ask_selected():
		phrases = selected_npc().definition().talk().relay_phrases()
	return phrases


## cmds/std/say.c beside the selected NPC, then its relay_say(). Badly hurt (kee below
## max_kee / 5) the player's words come out broken up ("必有妖孽 ..."), which the NPC
## does not take for its phrase. An unconscious NPC answers nothing.
@warning_ignore("integer_division")
func say_beside_selected(phrase: String) -> Array[String]:
	if not relay_phrases_selected().has(phrase):
		return []
	var target: NpcRuntimeState = selected_npc()
	var said: String = tr(phrase)
	var vitality: CharacterResourceState = _player.state.vitality
	if vitality.current < vitality.maximum / 5:
		said = said.replace(" ", " ... ") + " ..."
	var lines: Array[ColoredLine] = [ColoredLine.new(tr("你说道：%s") % said)]
	if said == tr(phrase) and target.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
		var respect: String = RankWords.query_respect(_player.state.gender, _player.facts.age, _player.state.affiliation.class_id)
		for line: NpcLine in target.definition().talk().relay_answer(phrase):
			lines.append(line.colored(target.definition().display_name, respect))
	_map.hud().append_colored_lines(lines)
	return ColoredLine.texts(lines)


## The selected NPC's 剃度 when the player can kneel before it now (the kneel command
## daemon/class/bonze/master.c's init() adds): its ask_for_join() marked them and it is
## here and awake. 默认 (DECISIONS 山烟寺 B): ES2's add_action also shaved one before a
## master lying unconscious, whose say does nothing; here he must be awake.
func ordination_selected() -> NpcOrdination:
	return ordination_for(selected_npc()) if can_ask_selected() else null


## ordination_selected() for any NPC that can be asked.
func ordination_for(target: NpcRuntimeState) -> NpcOrdination:
	if not can_ask(target):
		return null
	var ordination: NpcOrdination = null if target == null else target.definition().ordination()
	if ordination == null or target.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or _player.temp_marks.get(ordination.temp, 0) == 0:
		return null
	return ordination


## kneel before the selected NPC (do_kneel()): its lines, its say with the new name,
## then the player's 法名 and class; the temp is gone. The lines go to the log too.
func kneel_selected() -> Array[String]:
	var ordination: NpcOrdination = ordination_selected()
	if ordination == null:
		return []
	var npc: String = tr(selected_npc().definition().display_name)
	var lines: Array[ColoredLine] = []
	for line: String in ordination.lines:
		# TRANSLATORS: message_vision(): the one kneeling, for the $N of a 剃度 line.
		lines.append(ColoredLine.new(MessageGrammar.fill(tr(line), MessageGrammar.you(), tr("你"), MessageGrammar.other(selected_npc().character_state.gender), npc), ordination.color))
	var dharma_name: String = ordination.dharma_name(_player.facts.display_name, _world_interaction_random.legacy_random)
	lines.append(ColoredLine.new(tr("{npc}说道：{line}").format({"npc": npc, "line": NpcTalk.line(ordination.say).format({"name": dharma_name})})))
	_player.temp_marks.erase(ordination.temp)
	_player.take_name(dharma_name)
	_player.state.affiliation.class_id = ordination.class_id
	_map.player_body.refresh_label()
	_map.hud().append_colored_lines(lines)
	return ColoredLine.texts(lines)


## What the context button offers here: the nearest door or service in reach (a door
## when equally near), so beside 李火狮 by the school gate it is his lessons.
func interaction_title() -> String:
	var target: Variant = _context_target()
	if target is WorldService:
		return (target as WorldService).context_title()
	if target is StringName:
		var name_text: String = tr(GameContent.catalog().door(target).display_name)
		return (tr("关闭%s") if _map.doors_by_id[target].is_open() else tr("打开%s")) % name_text
	return ""


func interact() -> void:
	if ExplorationPresentationBlocker.is_blocked(_map.get_tree()):
		return
	var target: Variant = _context_target()
	if target is WorldService:
		(target as WorldService).interact()
	elif target is StringName:
		if _map.doors_by_id[target].is_open():
			_map.close_door(target)
		else:
			_map.open_door(target)


## Where `thing` is for the ring and the prompt (`title`) over it.
func focus_of(thing: WorldNearbyThing, title: String) -> WorldFocus:
	match thing.kind:
		WorldNearbyThing.Kind.SCENIC:
			return WorldFocus.new(title, thing, null, _map.scenic_position(thing.scenic))
		WorldNearbyThing.Kind.OUTLOOK:
			return WorldFocus.new(title, thing, _map.resolve_spawn_marker(thing.id))
		WorldNearbyThing.Kind.PASSER:
			return WorldFocus.new(title, thing, _map.traffic.body_for(thing.id))
		WorldNearbyThing.Kind.NPC:
			return WorldFocus.new(title, thing, _map.npcs.runtime_body_for_character(thing.id))
		WorldNearbyThing.Kind.CORPSE:
			return WorldFocus.new(title, thing, _map.corpses.corpse_view_for(thing.id))
		WorldNearbyThing.Kind.ITEM:
			return WorldFocus.new(title, thing, _map.floor_items.floor_item_view(thing.id))
		WorldNearbyThing.Kind.LANDMARK:
			return WorldFocus.new(title, thing, _map.landmark_areas[thing.id])
		WorldNearbyThing.Kind.DOOR:
			return WorldFocus.new(title, thing, _map.doors_by_id[thing.id].wall_shape())
	return WorldFocus.new(title, thing, null, thing.services[0].anchor())


## A door's id or a WorldService, or null.
func _context_target() -> Variant:
	var best: Variant = null
	var nearest: float = INF
	var at: Vector2 = player_body.global_position
	for door_id: StringName in _map.doors_by_id:
		if _map.can_operate_door(door_id) and at.distance_to(_map.doors_by_id[door_id].wall_shape().global_position) < nearest:
			best = door_id
			nearest = at.distance_to(_map.doors_by_id[door_id].wall_shape().global_position)
	for candidate: WorldService in _map.service_nodes:
		if not candidate.context_title().is_empty() and at.distance_to(candidate.anchor()) < nearest:
			best = candidate
			nearest = at.distance_to(candidate.anchor())
	return best


## Back/Escape on a service panel. False when no service claims `content`.
func dismiss_panel(content: Control) -> bool:
	for candidate: WorldService in _map.service_nodes:
		if candidate.dismiss(content):
			return true
	return false


## What is within the player's reach, nearest first (owner, 2026-10-11): living NPCs in
## the player's place within NEARBY_REACH (and the constable leading the player, wherever
## he is) with the services they offer from their body,
## corpses and floor items there, landmarks near or touched, and the doors and room
## services whose own reach the player stands in. Empty outside open gameplay.
func nearby() -> Array[WorldNearbyThing]:
	var found: Array[WorldNearbyThing] = []
	if not _map.gameplay_open() or session == null or _player == null or player_body == null or _map.scenic_rest != null:
		return found
	var at: Vector2 = player_body.global_position
	var location: WorldLocationState = _player.world_location()
	var by_npc: Dictionary[StringName, WorldNearbyThing] = {}
	for npc: NpcRuntimeState in _map.npcs.npc_runtimes():
		var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(npc.character_id)
		# The constable leading the player (yamen_po.c) is at hand wherever he walks: his
		# 行贿 is offered from the catch on (he caught them anywhere in the room).
		var leading: bool = body != null and _map.patrols.can_bribe(npc)
		var near: bool = (
			body != null and npc_here(npc) != null and _map.player_sees(npc)
			and at.distance_to(body.global_position) <= NEARBY_REACH
		)
		if not near and not leading:
			continue
		var thing := WorldNearbyThing.new(WorldNearbyThing.Kind.NPC, npc.character_id, npc.definition().display_name, at.distance_to(body.global_position))
		thing.npc = npc
		thing.bribe_only = not near
		by_npc[npc.character_id] = thing
		found.append(thing)
	for service: WorldService in _map.service_nodes:
		if service.context_title().is_empty():
			continue
		var keeper: NpcRuntimeState = (service as NpcService).npc if service is NpcService else null
		if keeper != null:
			if by_npc.has(keeper.character_id):
				by_npc[keeper.character_id].services.append(service)
			continue
		var room_service := WorldNearbyThing.new(WorldNearbyThing.Kind.SERVICE, service.service_id(), service.display_name(), at.distance_to(service.anchor()))
		room_service.services.append(service)
		found.append(room_service)
	for door_id: StringName in _map.doors_by_id:
		if _map.can_operate_door(door_id):
			found.append(WorldNearbyThing.new(WorldNearbyThing.Kind.DOOR, door_id, GameContent.catalog().door(door_id).display_name,
				at.distance_to(_map.doors_by_id[door_id].wall_shape().global_position)))
	for corpse: CorpseState in _map.corpses.corpse_states():
		var view: CombatSliceCorpseView = _map.corpses.corpse_view_for(corpse.corpse_item_instance_id)
		if view == null or not _map.corpses.corpse_is_live_in_world(corpse) or not _map.corpses.corpse_in_location(corpse, location):
			continue
		if at.distance_to(view.global_position) <= NEARBY_REACH or view.is_body_in_loot_range(player_body):
			found.append(WorldNearbyThing.new(WorldNearbyThing.Kind.CORPSE, corpse.corpse_item_instance_id, _map.corpses.corpse_name(corpse), at.distance_to(view.global_position)))
	for item_id: StringName in _map.floor_items.floor_item_ids():
		var floor_view: WorldFloorItemView = _map.floor_items.floor_item_view(item_id)
		if floor_view != null and floor_view.is_body_in_reach(player_body) and _map.floor_items.floor_item_in_player_zone(floor_view):
			found.append(WorldNearbyThing.new(WorldNearbyThing.Kind.ITEM, item_id, floor_view.display_name, at.distance_to(floor_view.global_position)))
	for landmark_id: StringName in _map.landmark_areas:
		var landmark: WorldLandmarkDefinition = GameContent.catalog().landmark(landmark_id)
		if landmark == null or not _map.landmark_available(landmark):
			continue
		var gap: float = distance_to_area(_map.landmark_areas[landmark_id], at)
		if gap <= NEARBY_REACH:
			found.append(WorldNearbyThing.new(WorldNearbyThing.Kind.LANDMARK, landmark_id, landmark.display_name, gap))
	var spot: WorldOutlook = WorldOutlook.at_zone(location.zone_id)
	if spot != null:
		var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(spot.point)
		if marker != null and at.distance_to(marker.global_position) <= NEARBY_REACH:
			found.append(WorldNearbyThing.new(WorldNearbyThing.Kind.OUTLOOK, spot.point, spot.title, at.distance_to(marker.global_position)))
	var scenic := _map.scenic_spot()
	if scenic != null:
		var seat := WorldNearbyThing.new(WorldNearbyThing.Kind.SCENIC, scenic.id, scenic.title, at.distance_to(_map.scenic_position(scenic)))
		seat.scenic = scenic
		found.append(seat)
	_map.traffic.nearby(found)
	found.sort_custom(func(a: WorldNearbyThing, b: WorldNearbyThing) -> bool: return a.distance < b.distance)
	return found


## How far `point` is from a landmark's area (0 inside it).
static func distance_to_area(area: Area2D, point: Vector2) -> float:
	var collision: CollisionShape2D = area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var rectangle: RectangleShape2D = null if collision == null or collision.disabled else collision.shape as RectangleShape2D
	if rectangle == null:
		return area.global_position.distance_to(point)
	var local: Vector2 = collision.to_local(point)
	var half: Vector2 = rectangle.size / 2.0
	return Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.y) - half.y, 0.0)).length()
