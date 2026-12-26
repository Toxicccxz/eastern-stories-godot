class_name SharedUiStatusCard
extends RefCounted
## The status card at the top left: the player's name and place, 精/气/神 as bars, the
## conditions line, and the refresh that shows the context buttons there is something
## for. Code moved from SharedGameplayUI as it was; the HUD is `_ui`.


var _ui: SharedGameplayUI
## Names the player's shown conditions (蛇毒) on the HUD.
var _conditions: ConditionSystem = ConditionSystem.new()

# The HUD's authorities, read as SharedGameplayUI reads them.
var _presentation_layout: SharedGameplayLayout:
	get: return _ui._presentation_layout
var _player: WorldPlayerRuntimeState:
	get: return _ui._player
var _bound_map: WorldResidentMapController:
	get: return _ui._bound_map


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


func update_vitality(
	resource: CharacterResourceState,
	bar: ProgressBar,
	text_label: Label,
) -> void:
	_update_bar(resource, bar)
	text_label.text = "%d / %d / %d" % [
		resource.current,
		resource.effective,
		resource.maximum,
	]


## The card's 精/气/神: bars, and 精 and 神 current, 气 current/effective.
func update_player_vitals(state: CharacterState) -> void:
	_update_bar(state.essence, _ui.player_essence, &"essence")
	_update_bar(state.vitality, _ui.player_vitality, &"vitality")
	_update_bar(state.spirit, _ui.player_spirit, &"spirit")
	_ui.player_essence_text.text = str(state.essence.current)
	_ui.player_vitality_value.text = "%d/%d" % [state.vitality.current, state.vitality.effective]
	_ui.player_spirit_text.text = str(state.spirit.current)


## A resource's bar: current out of maximum; the tooltip has all three, and the player's own
## bars the number's line (DECISIONS「数值用到才出现」; a pad reads it on the 角色 page).
func _update_bar(resource: CharacterResourceState, bar: ProgressBar, stat_id: StringName = &"") -> void:
	bar.min_value = 0.0
	bar.max_value = float(maxi(resource.maximum, 1))
	bar.value = float(clampi(resource.current, 0, maxi(resource.maximum, 1)))
	var stroke := bar.get_node_or_null(^"Stroke") as VitalBar
	if stroke != null:
		stroke.show_track(resource.current, resource.effective, resource.maximum, not stat_id.is_empty())
	# TRANSLATORS: a resource bar's tooltip: current / effective / maximum.
	var numbers: String = tr("当前 {current} / 有效 {effective} / 最大 {maximum}").format({
		"current": resource.current, "effective": resource.effective, "maximum": resource.maximum,
	})
	bar.tooltip_text = numbers if stat_id.is_empty() else "%s\n%s" % [StatCell.stat_hint(stat_id), numbers]


func refresh_exploration() -> void:
	var state: CharacterState = _player.state
	_presentation_layout.show_portrait(state.gender)
	_ui.player_name.text = _player.facts.display_name
	_ui.world_title.text = tr(location_name())
	update_player_vitals(state)
	_show_conditions(state)
	refresh_needs(state)
	refresh_objective(state)
	refresh_hour()
	_ui.waits.refresh()
	# What is in reach, one group each (owner, 2026-10-11); the selected thing's own
	# buttons and the context button stay off the card.
	_ui.nearby.refresh()
	_ui.message_log.collect_feedback()
	_ui.message_log.describe_new_zone()
	_ui.message_log.refresh_toasts()
	_presentation_layout.fit_bar()


## The conditions line: their pictures, then their names (蛇毒); the pictures' hover says what each
## does.
func _show_conditions(state: CharacterState) -> void:
	var line: Label = _ui.player_vitality_text
	var ids: Array[StringName] = ConditionSigns.of(state)
	# TRANSLATORS: between two conditions on the HUD (蛇毒).
	line.text = tr("、").join(ConditionSigns.names(ids, _conditions))
	line.visible = not line.text.is_empty()
	var before: float = _ui.player_conditions.wide()
	_ui.player_conditions.show_conditions(ids)
	var wide: float = _ui.player_conditions.wide()
	if wide == before:
		return
	line.add_theme_stylebox_override("normal", HudArt.margins(31 if wide <= 0.0 else 37 + roundi(wide), 1, 10, 0))
	line.custom_minimum_size.y = 0.0 if wide <= 0.0 else ConditionSigns.ROUND + 2.0


## 口渴 / 饿了 (DECISIONS「口渴和饿」): a word each while the player's water or food is low, in red
## once it is gone; the hover has the number and what comes of it. Neither while their school feeds
## them (a rest at home: 师门管茶饭), when all of it comes back.
func refresh_needs(state: CharacterState) -> void:
	var rows: Dictionary[StringName, Label] = {Supplies.WATER: _ui.player_thirst, Supplies.FOOD: _ui.player_hunger}
	var fed: bool = _ui._session != null and _ui._session.rest_fed()
	for supply: StringName in rows:
		var how: Supplies.Level = Supplies.Level.ENOUGH if fed else Supplies.level(state, supply, _player.body_facts.body_weight)
		var label: Label = rows[supply]
		label.visible = how != Supplies.Level.ENOUGH
		if not label.visible:
			continue
		label.text = Supplies.word(supply, how)
		HudArt.tint(label, HudArt.RED if how == Supplies.Level.OUT else HudArt.PEN)
		label.tooltip_text = "%s %d\n%s" % [StatCell.stat_name(supply), state.recovery.water if supply == Supplies.WATER else state.recovery.food, StatCell.stat_hint(supply)]
	_ui.player_needs.visible = _ui.player_thirst.visible or _ui.player_hunger.visible


## The 目标 row (前两小时 A; 任务系统, owner Q1) while 目标提示 is on: the tracked quest's
## current step, with a guide chain's next step as 建议 under it; without a quest the guide
## chain's step is the 目标. Off, nothing.
func refresh_objective(state: CharacterState) -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: String = StoryQuestLog.objective(state, catalog.story_quests()) if ObjectiveHints.shown else ""
	var guide: String = JournalLog.objective(state, catalog.journal_chains()) if ObjectiveHints.shown else ""
	var objective: String = quest if not quest.is_empty() else guide
	var advice: String = guide if not quest.is_empty() else ""
	# TRANSLATORS: the status card's objective row (前两小时 A): {next} a guide chain's next step.
	_ui.player_objective.text = "" if objective.is_empty() else tr("目标：{next}").format({"next": tr(objective)})
	_ui.player_objective.visible = not objective.is_empty()
	# Far too much for them yet: said in red under it (DECISIONS「目标标出适合的经验」).
	var target: StoryQuestDefinition.Target = null if quest.is_empty() else StoryQuestLog.target(state, catalog.story_quests())
	var suits: int = 0 if target == null else MapAtlas.beyond(catalog, state, target.map_id)
	_ui.player_danger.text = "" if suits == 0 else tr("适合经验 {exp} 上下").format({"exp": suits})
	_ui.player_danger.visible = suits > 0
	# TRANSLATORS: the status card's advice row (任务系统): {next} a guide chain's next step while a quest holds 目标.
	_ui.player_advice.text = "" if advice.is_empty() else tr("建议：{next}").format({"next": tr(advice)})
	_ui.player_advice.visible = not advice.is_empty()


## The 时辰 row (DECISIONS「一直白天只改画面」): while the 昼夜 setting holds day or night the
## light no longer tells the hour, so the card does; following the game's time, no row.
func refresh_hour() -> void:
	if _ui.player_time == null:
		return
	var session: WorldSessionController = _ui._session
	var phase: DayPhaseDefinition = null if session == null or session.day_clock() == null else session.day_clock().phase()
	var shown: bool = DayNightPreference.mode != DayNightPreference.Value.FOLLOW and phase != null
	# TRANSLATORS: the HUD's hour row while the 昼夜 setting holds the light: {phase} 夜晚, 正午 ….
	_ui.player_time.text = tr("时辰：{phase}").format({"phase": tr(phase.name)}) if shown else ""
	_ui.player_time.visible = shown


func current_zone() -> ZoneDefinition:
	return null if _player == null else GameContent.catalog().zone(_player.world_location().zone_id)


## `zone`'s text as the player reads it now (ZoneDefinition.description_for() their marks), as authored.
func room_description(zone: ZoneDefinition) -> String:
	if zone == null:
		return ""
	return zone.description if _player == null else zone.description_for(_player.state.marks, _player.state.roads)


## The current zone's name, as authored.
func location_name() -> String:
	var zone: ZoneDefinition = current_zone()
	return "" if zone == null else zone.display_name
