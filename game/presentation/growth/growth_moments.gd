class_name GrowthMoments
extends CanvasLayer

## 成长时刻 (DECISIONS「练功演出」): a gain of the player's marked for a moment — a banner in the
## interface's own face (MomentBanner, a short paper scroll) near the top of the screen with its words (the skill and its level, 习得, 拜入, 任务完成, 获得),
## a sound, and on the player's own figure an art of light (growth.json `moments`). What was
## gained is read off the player's state (GrowthWatch) every check_seconds, whatever gave it.
## One at a time, the others waiting their turn; during a fight they wait for its end (its own
## show has the screen). One a fight or a scene cuts short before it could be read has its turn
## again after. Over every window (a level gained in the menu is seen there too).
## Presentation only: it takes no input, holds nothing and changes nothing; with the feel's
## growth_moment_ms at 0 nothing is looked at or shown.

const Person = preload("res://presentation/voxel/actors/voxel_person.gd")

## Over the menu (60), the shared frame's dialogs (61) and a training run's band (62); under the
## touch controls (90) and the shell (100).
const LAYER: int = 63
## The gap between one moment and the next.
const GAP: float = 0.15
## How long the screen has been free before a moment takes it: not between two lines of a scene.
const SETTLE: float = 0.3
## The story's things are looked for every this many looks (the pack is put together for it).
const ITEMS_EVERY: int = 4
# TRANSLATORS: 成长时刻, a skill gained a level: {skill} its name, {level} the level now.
const TEXT_SKILL_LEVEL: String = "{skill}　{level} 级"
# TRANSLATORS: 成长时刻, a skill learned for the first time: {skill} its name.
const TEXT_SKILL_LEARNED: String = "习得　{skill}"
# TRANSLATORS: 成长时刻, a master or an elder taught the player one of an art's finishing moves (a 绝招): {perform} its name.
const TEXT_PERFORM_TAUGHT: String = "学会绝招　{perform}"
# TRANSLATORS: 成长时刻, the maximum of 内力 / 法力 / 灵力 raised: {power} which, {value} the maximum now.
const TEXT_MAXIMUM_UP: String = "{power}上限　{value}"
# TRANSLATORS: 成长时刻, the player became a family's pupil: {family} the family.
const TEXT_APPRENTICED: String = "拜入　{family}"
# TRANSLATORS: 成长时刻, the player took a master who has no family: {master} the master.
const TEXT_MASTER: String = "拜师　{master}"
# TRANSLATORS: Quest scroll, the first time a quest enters the journal.
const TEXT_QUEST_STARTED: String = "任务开启　{title}"
# TRANSLATORS: Quest scroll, a new step on an existing quest.
const TEXT_QUEST_UPDATED: String = "任务更新　{title}"
# TRANSLATORS: Quest scroll, a quest cut short.
const TEXT_QUEST_LAPSED: String = "任务中止　{title}"
# TRANSLATORS: 成长时刻, a quest ended: {title} its name.
const TEXT_QUEST_DONE: String = "任务完成　{title}"
# TRANSLATORS: 成长时刻, a thing a story turns on came into the player's hands: {item} its name.
const TEXT_KEY_ITEM: String = "获得　{item}"
const POWER_NAMES: Dictionary[StringName, String] = {
	GrowthWatch.INNER_FORCE: "内力", GrowthWatch.MANA: "法力", GrowthWatch.ATMAN: "灵力",
}

var watch := GrowthWatch.new()
var banner: MomentBanner
var quest_banner: QuestBanner
## Each moment shown so far, as [kind, text] (tests, kits), newest last.
var shown: Array[Array] = []
var _session: WorldSessionController
var _queue: Array[GrowthWatch.Moment] = []
## Already announced on a panel. Only the destination still needs to be read on the map.
var _objectives: Array[GrowthWatch.Moment] = []
var _current_quest: GrowthWatch.Moment
## The one whose scroll is up (or was last).
var _current: GrowthWatch.Moment
var _showing_objective: bool = false
var _wait: float = 0.0
var _busy: float = 0.0
## Seconds since something else last had the screen (_may_show()).
var _free: float = SETTLE
var _looks: int = 0
## Whose state was looked at last: another one (a journey loaded) is taken in afresh.
var _state: CharacterState
var _key_items: Array[StringName] = []
var _effects: Array[Node] = []
## The bow the figure makes now (BattleDuelTake.act()), and the pose it was last given for it: it is stood down
## only while it still has it.
var _bow: BattleDuelTake.Part
var _posed: VoxelFightPose
var _rng := RandomNumberGenerator.new()


func configure(session: WorldSessionController) -> void:
	_session = session


func _ready() -> void:
	layer = LAYER
	# It goes on under the pause, unseen (see _process): a moment begun is not left standing
	# over 系统.
	process_mode = Node.PROCESS_MODE_ALWAYS
	banner = MomentBanner.new()
	banner.name = "Banner"
	add_child(banner)
	banner.stamped.connect(_stamped)
	quest_banner = QuestBanner.new()
	add_child(quest_banner)


func _exit_tree() -> void:
	GrowthFx.clear(_effects)


## Nothing gained is looked for while this is set: a settled run's show tells it in one look, at
## its own moment (TrainingProgress).
var held: bool = false
## Skills whose learning the next look tells however many were learned at once: the ones the master
## has just gone through (TrainingProgress).
var gone_through: Array[StringName] = []
## Skills the master will go through when the run is shown (TrainingProgress): their learning is told
## then, not while the run rests in the world on the way.
var waiting_for: Array[StringName] = []


func _process(delta: float) -> void:
	# Under the pause (系统, the shell's windows) nothing of it is seen or begun.
	var paused: bool = get_tree().paused
	if visible == paused:
		visible = not paused
	if paused or not _on():
		return
	if not _objectives.is_empty() and not ObjectiveHints.shown:
		_objectives.clear()
	_free = _free + delta if _may_show() else 0.0
	if quest_banner.visible:
		_advance_quest(delta)
	elif banner.visible:
		if _may_show():
			_fit_hud(banner)
			banner.advance(delta)
		else:
			_cut_short(banner)
	_bend(delta)
	_wait -= delta
	if _wait <= 0.0 and not held:
		look_now()
	_busy = maxf(0.0, _busy - delta)
	if _busy > 0.0 or (_queue.is_empty() and _objectives.is_empty()) or _free < SETTLE:
		return
	var next: int = _next_up()
	if next >= 0:
		_show(_queue.pop_at(next))
	elif not _reading():
		_show(_objectives.pop_front(), true)


## The first in the queue that may be told now (-1 none): a 绝招 taught waits for an open window to be
## shut, since its gold tile is stamped into a row there is no room for over one.
func _next_up() -> int:
	var hud := _session.shared_ui()
	# Finish a scroll already on screen, but don't start another while the player
	# scrolls through their first 打听 answer with a clue (DECISIONS「新手提示」).
	if not _queue.is_empty() and hud.tips != null and hud.tips.awaiting_answer_clue():
		return -1
	var covered: bool = hud.frame_seen() or hud.menu.is_presented()
	return _queue.find_custom(func(moment: GrowthWatch.Moment) -> bool: return not covered or moment.kind != GrowthWatch.PERFORM_TAUGHT)


## A fight, a scene or a spoken line has taken the screen from `scroll`. Unless it had been up
## long enough to read, what it told goes first in the queue again (a newer word of the same thing
## already waiting replaces it, as ever).
func _cut_short(scroll: PaperScroll) -> void:
	var unread: bool = not scroll.was_read()
	scroll.hide()
	_busy = 0.0
	_current_quest = null
	if not unread or _current == null:
		return
	if _showing_objective:
		_objectives.push_front(_current)
		return
	var later: Array[GrowthWatch.Moment] = _queue
	_queue = []
	var most := int(GrowthFx.moments().get("queue", 4))
	_enqueue(_current, most)
	for moment: GrowthWatch.Moment in later:
		_enqueue(moment, most)


func _advance_quest(delta: float) -> void:
	if not _may_show():
		_cut_short(quest_banner)
		return
	var reading := _reading()
	if _showing_objective and (reading or not ObjectiveHints.shown or not _queue.is_empty()):
		# A destination only gets one turn. A new panel or a new gain takes priority.
		quest_banner.hide()
		_busy = 0.0
		return
	if reading or (not ObjectiveHints.shown and _current_quest != null):
		if quest_banner.shorten() and _current_quest != null:
			_remember(_current_quest)
	elif quest_banner.compact and _objectives.has(_current_quest):
		# Leaving mid-notice: go straight to the destination without first folding.
		quest_banner.hide()
		_busy = 0.0
		return
	_fit_hud(quest_banner)
	quest_banner.advance(delta)


func _fit_hud(scroll: PaperScroll) -> void:
	var hud := _session.shared_ui()
	var card_right := hud.card_rect().end.x if hud.visible and not hud.menu.is_presented() else 0.0
	scroll.fit_hud(card_right, hud.frame_rect().position.y if hud.frame_seen() else 0.0)


func paper_rect() -> Rect2:
	if not visible or not is_node_ready():
		return Rect2()
	return quest_banner.paper_rect() if quest_banner.visible else banner.paper_rect()


## A scroll is up, or the next one takes the screen in a moment: what would dim the whole screen (a
## guide's step, TipCoach) lets it be read first. One that waits for a fight, a scene or a window to
## end does not count.
func has_screen() -> bool:
	if not is_node_ready() or not visible or not _on():
		return false
	if quest_banner.visible or banner.visible:
		return true
	return _may_show() and (_next_up() >= 0 or (not _objectives.is_empty() and not _reading()))


## Going back from 打听 to 查看 is still inside the same window.
func _reading() -> bool:
	var hud := _session.shared_ui()
	return hud.panel_open() or hud.menu.is_presented() or hud.dialogue_box.is_open() or (is_instance_valid(hud.rest_overlay) and hud.rest_overlay.shown())


func _remember(moment: GrowthWatch.Moment) -> void:
	if not ObjectiveHints.shown:
		return
	_objectives.append(moment)
	if _objectives.size() > maxi(1, int(GrowthFx.moments().get("queue", 4))):
		_objectives.pop_front()


## Whether moments are shown at all now: the feel asks for them and a journey is under way.
func _on() -> bool:
	return _session != null and _session.is_initialized() and _session.player_runtime() != null and GameContent.catalog().pacing().feel.growth_moment_seconds > 0.0


## The player's state looked at now (a continuous run that just ended on a gain does not wait
## for the next look): what was gained joins the queue.
func look_now() -> void:
	if not _on():
		return
	var data: Dictionary = GrowthFx.moments()
	_wait = maxf(0.05, float(data.get("check_seconds", 0.25)))
	var state: CharacterState = _session.player_runtime().state
	if state != _state:
		_state = state
		take_in()
	if _looks % ITEMS_EVERY == 0 or watch.journal_changed(state):
		_key_items = _held_key_items()
	_looks += 1
	for moment: GrowthWatch.Moment in watch.look(state, _key_items, int(data.get("bulk", 3)), GameContent.catalog().journal_chains(), taught_performs(state), gone_through, waiting_for):
		_enqueue(moment, int(data.get("queue", 4)))
	gone_through = []


## The 绝招 a story's lesson has given `state` (SkillDefinition.perform_when) in arts it has learned:
## id -> the skill.
static func taught_performs(state: CharacterState) -> Dictionary[StringName, StringName]:
	var out: Dictionary[StringName, StringName] = {}
	for skill_id: StringName in state.skills.raw_skill_ids():
		var skill: SkillDefinition = GameContent.catalog().skill(skill_id)
		if skill == null or skill.perform_when.is_empty() or (state.skills.raw_level(skill_id) <= 0 and state.skills.learned_progress(skill_id) <= 0):
			continue
		for perform_id: StringName in skill.perform_when:
			if skill.performs(perform_id, state):
				out[perform_id] = skill_id
	return out


## What the player is now is taken in afresh and nothing waits: a state made over by hand (the
## 试战台's fighter) is no gain.
func take_in() -> void:
	watch.reset()
	_queue.clear()
	_objectives.clear()
	_current_quest = null
	_current = null
	_showing_objective = false
	_looks = 0
	_busy = 0.0
	if is_instance_valid(quest_banner):
		quest_banner.hide()
	if is_instance_valid(banner):
		banner.hide()


## The story's things in the player's pack now (items.json `quest`), by definition id.
func _held_key_items() -> Array[StringName]:
	var held: Array[StringName] = []
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
		if content != null and content.quest_item and not held.has(row.item_definition_id):
			held.append(row.item_definition_id)
	return held


## `moment` waits its turn. The same skill's level told twice keeps the later; past `most`, the
## oldest small one makes way (else the oldest).
func _enqueue(moment: GrowthWatch.Moment, most: int) -> void:
	if not GrowthFx.moments().get("kinds", {}).has(String(moment.kind)):
		return
	if GrowthWatch.QUEST_KINDS.has(moment.kind):
		# An update supersedes the old destination, and a terminal result cancels it.
		for index: int in _objectives.size():
			if _objectives[index].subject == moment.subject and _objectives[index].chain == moment.chain:
				_objectives.remove_at(index)
				break
		if _current_quest != null and _current_quest.subject == moment.subject and _current_quest.chain == moment.chain:
			if quest_banner.visible:
				quest_banner.hide()
				_busy = 0.0
			_current_quest = null
	for index: int in _queue.size():
		var pending := _queue[index]
		if pending.subject != moment.subject or pending.chain != moment.chain:
			continue
		if GrowthWatch.QUEST_KINDS.has(moment.kind) and GrowthWatch.QUEST_KINDS.has(pending.kind):
			# Keep the opening heading, but show only the most recent destination.
			if pending.kind == GrowthWatch.QUEST_STARTED and moment.kind == GrowthWatch.QUEST_UPDATED:
				moment.kind = pending.kind
		elif pending.kind != moment.kind:
			continue
		_queue[index] = moment
		return
	_queue.append(moment)
	while _queue.size() > maxi(1, most):
		var drop: int = 0
		for index: int in _queue.size():
			if _tier_of(_queue[index].kind) == "small":
				drop = index
				break
		_queue.remove_at(drop)


## How many wait (tests).
func waiting() -> int:
	return _queue.size()


static func _tier_of(kind: StringName) -> String:
	return String(GrowthFx.moments().get("kinds", {}).get(String(kind), {}).get("tier", "small"))


## A moment may be shown now: the player is up, and nothing else has the screen — no fight (its
## panel still up over its last lines is the fight still), no scene or fade holding the
## presentation, no closing pages, no guide's step with the screen dimmed (it would be read in the
## dark: it has its turn once the step is done).
func _may_show() -> bool:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	if player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or player.relationship.is_fighting():
		return false
	var fights: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	if fights != null and fights.has_active_encounter():
		return false
	var hud: SharedGameplayUI = _session.shared_ui()
	if hud != null and hud.tips != null and hud.tips.guiding():
		return false
	return not _session.battle_panel_shown() and not _session.presentation_frozen() and not _session.epilogue_running()


## The words of `moment`, in the shown language, finished as it shows a filled line (a name's
## case or article, a particle).
static func text_of(moment: GrowthWatch.Moment) -> String:
	return ShownText.of(_words_of(moment))


static func _words_of(moment: GrowthWatch.Moment) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	match moment.kind:
		GrowthWatch.SKILL_LEVEL, GrowthWatch.SKILL_LEARNED:
			var skill: SkillDefinition = catalog.skill(moment.subject)
			var name: String = _t(skill.display_name) if skill != null else String(moment.subject)
			if moment.kind == GrowthWatch.SKILL_LEARNED:
				return _t(TEXT_SKILL_LEARNED).format({"skill": name})
			return _t(TEXT_SKILL_LEVEL).format({"skill": name, "level": moment.value})
		GrowthWatch.PERFORM_TAUGHT:
			var perform: PerformFunction = SpecialFunctions.perform(moment.subject)
			return _t(TEXT_PERFORM_TAUGHT).format({"perform": _t(perform.label)}) if perform != null else ""
		GrowthWatch.MAXIMUM_UP:
			return _t(TEXT_MAXIMUM_UP).format({"power": _t(POWER_NAMES.get(moment.subject, "")), "value": moment.value})
		GrowthWatch.APPRENTICED:
			var family: FamilyDefinition = catalog.family(moment.family_id) if not moment.family_id.is_empty() else null
			if family != null and not family.display_name.is_empty():
				return _t(TEXT_APPRENTICED).format({"family": _t(family.display_name)})
			return _t(TEXT_MASTER).format({"master": _t(moment.master_name)})
		GrowthWatch.QUEST_STARTED, GrowthWatch.QUEST_UPDATED, GrowthWatch.QUEST_DONE, GrowthWatch.QUEST_LAPSED:
			var quest := catalog.story_quest(moment.subject)
			if moment.chain == null and quest == null:
				return ""
			var title := moment.chain.title if moment.chain != null else quest.title
			var heading: String = {
				GrowthWatch.QUEST_STARTED: TEXT_QUEST_STARTED, GrowthWatch.QUEST_UPDATED: TEXT_QUEST_UPDATED,
				GrowthWatch.QUEST_DONE: TEXT_QUEST_DONE, GrowthWatch.QUEST_LAPSED: TEXT_QUEST_LAPSED,
			}[moment.kind]
			return _t(heading).format({"title": _t(title)})
		GrowthWatch.KEY_ITEM:
			var item: ItemContentDefinition = catalog.item(moment.subject)
			return _t(TEXT_KEY_ITEM).format({"item": _t(item.display_name)}) if item != null else ""
	return ""


func _show(moment: GrowthWatch.Moment, objective_only: bool = false) -> void:
	var data: Dictionary = GrowthFx.moments()
	var look: Dictionary = data.get("kinds", {}).get(String(moment.kind), {})
	var tier: Dictionary = data.get("tiers", {}).get(String(look.get("tier", "small")), {})
	var seconds: float = float(tier.get("seconds", 1.0)) * GameContent.catalog().pacing().feel.growth_moment_seconds
	var text: String = text_of(moment)
	if text.is_empty() or seconds <= 0.0:
		return
	var accent := Color(String(look.get("accent", "d9a441")))
	_current = moment
	if GrowthWatch.QUEST_KINDS.has(moment.kind):
		if not _show_quest(moment, text, accent, seconds, look, objective_only):
			return
		if objective_only:
			# The gain, its sound and the figure's reaction were already shown.
			_busy = seconds + GAP
			return
	else:
		_showing_objective = false
		_fit_hud(banner)
		banner.present(text, moment.kind, accent, seconds, int(tier.get("font", 36)), row_of(moment, _session.player_runtime().state), moment.subject if moment.kind == GrowthWatch.PERFORM_TAUGHT else &"")
	shown.append([moment.kind, text])
	_busy = seconds + GAP
	var sound := StringName(String(look.get("sound", "")))
	# (A gold tile sounds as it is stamped into its row, _stamped().)
	if not sound.is_empty() and not (banner.visible and banner.stamping()):
		BattleSounds.cue(sound, float(look.get("pitch", 1.0)), float(look.get("db", 0.0)))
	var model: Node3D = _figure()
	if model == null:
		return
	_effects = GrowthFx.live(_effects)
	_effects.append_array(GrowthFx.play(self, model, String(look.get("art", "")), Color(String(look.get("colour", "ffd98a"))), seconds * 0.9, data.get("light", {}), _rng))
	var person: Person = model as Person
	var pose: String = String(look.get("pose", ""))
	if person != null and not VoxelFightPose.act(pose).is_empty() and not person.fighting and not person.sitting and not person.walking:
		person.take_guard("")
		_bow = BattleDuelTake.act(&"", person, person.position, pose, seconds * 0.9)
		# (From how it stands at ease, not from a guard.)
		_bow.keys[0][1] = VoxelFightPose.named(&"rest")
		_bend(0.0)


## The row a scroll carries (DECISIONS「跟师父学」): the moves of an art first learned, and those of the
## one a 绝招 was taught in with its gold tile at the end; none for anything else.
static func row_of(moment: GrowthWatch.Moment, state: CharacterState) -> Array[BattleMoveRow.Piece]:
	var catalog: ContentCatalog = GameContent.catalog()
	match moment.kind:
		GrowthWatch.SKILL_LEARNED:
			var skill: SkillDefinition = catalog.skill(moment.subject)
			if TrainingLeg.has_form(skill):
				return TrainingMoves.of(skill, state, catalog).pieces
		GrowthWatch.PERFORM_TAUGHT:
			return TrainingMoves.with_perform(catalog.skill(moment.skill_id), state, catalog, moment.subject)
	return []


func _stamped() -> void:
	if _current == null:
		return
	var look: Dictionary = GrowthFx.moments().get("kinds", {}).get(String(_current.kind), {})
	var sound := StringName(String(look.get("sound", "")))
	if not sound.is_empty():
		BattleSounds.cue(sound, float(look.get("pitch", 1.0)), float(look.get("db", 0.0)))


## Resolve the objective when the queue reaches this scroll. The player can
## keep talking, change language or turn hints off during another moment.
func _show_quest(moment: GrowthWatch.Moment, text: String, accent: Color, seconds: float, look: Dictionary, objective_only: bool) -> bool:
	var hud := _session.shared_ui()
	var line: String
	var next: String = ""
	var row := hud.player_objective
	if moment.chain != null:
		line = moment.chain.line
		var advice := JournalLog.advice_of(_state, moment.chain)
		if advice != null:
			next = advice.text
		if hud.player_advice.is_visible_in_tree():
			row = hud.player_advice
	else:
		var quest := GameContent.catalog().story_quest(moment.subject)
		line = quest.line
		if StoryQuestLog.is_active(_state, quest):
			var step := StoryQuestLog.current_step(_state, quest)
			if step != null:
				next = step.objective
	var detail := ShownText.of(_t(next)) if ObjectiveHints.shown else ""
	if objective_only and detail.is_empty():
		return false
	_current_quest = moment if not detail.is_empty() and moment.kind in [GrowthWatch.QUEST_STARTED, GrowthWatch.QUEST_UPDATED] else null
	_showing_objective = objective_only
	var brief := _reading()
	if brief and _current_quest != null:
		_remember(moment)
	_fit_hud(quest_banner)
	quest_banner.present(_t(StoryQuestDefinition.LINE_TITLES[line]), text, detail, accent, seconds, row, StringName(look.get("fold_sound", "")), brief)
	return true


## The bow goes on by `delta`; over, the figure stands at ease again.
func _bend(delta: float) -> void:
	if _bow == null:
		return
	var person: Person = _bow.person if _bow.here() else null
	# Something else has the figure meanwhile (a fight, a training run begun at once): its guard
	# is theirs.
	if person == null or (_bow.at > 0.0 and not person.holds(_posed)):
		_bow.gone = true
		_bow = null
		return
	if not _on() or not _may_show() or person.walking or person.sitting:
		_bow.let_go()
		_bow = null
		person.stand_down()
		return
	_bow.at += delta
	_bow.show(_bow.at, Vector3.INF)
	_posed = person.fight_pose
	if _bow.over():
		_bow.let_go()
		_bow = null
		person.stand_down()


## The player's figure on the map shown now, unless a fight has placed the figures (null then).
func _figure() -> Node3D:
	var map: Node = _session.active_map()
	var view: WorldVoxelView = map.get_node_or_null(^"MapView") as WorldVoxelView if map != null else null
	if view == null or view.placing():
		return null
	var actor: Node3D = view.actors.get(_session.player_runtime().character_id)
	return actor.get_child(0) as Node3D if actor != null and actor.get_child_count() > 0 else null


static func _t(text: String) -> String:
	return TranslationServer.translate(text) if not text.is_empty() else ""
