class_name PlayerLifeOverlay
extends CanvasLayer

## Shows the player's unconsciousness and the death card. Reads the session's
## PlayerLifeFlow; it can go on from the card (继续: to 阴间) or, where the shell has an
## autosave of this character, go back to it (回到上次自动存档; DECISIONS「减轻死亡」). The
## return to life (d/death's reincarnate()) is told as a short notice.
## Native (前两小时 A/B; DECISIONS「开场卡片」「新手链与当前目标」): the same card shows a
## text the game puts up (the opening scroll or a 拜师 notice) with 继续, world
## time held under it (hold_world_time) until the player goes on; a death takes its place.
const DeathCard := preload("res://ui/world/death/death_card.gd")
const OpeningScroll := preload("res://ui/world/opening_scroll.gd")
const Roll := preload("res://ui/world/martial_scroll.gd")
const REVIVED_NOTICE_SECONDS: float = 4.0
## Each line past the first two of that notice keeps it up this much longer.
const NOTICE_LINE_SECONDS: float = 1.5
## Basic skill names follow cmds/std/enable.c valid_types.
const SKILL_NAMES: Dictionary[StringName, String] = {
	&"unarmed": "基本拳脚", &"sword": "基本剑法", &"parry": "基本招架",
	&"dodge": "基本轻功", &"force": "基本内功", &"liuh-ken": "柳家拳",
}
const CARD_HOLD: StringName = &"card"
## A story card's text is wider than a short notice.
const CARD_WIDTH: float = 700.0
const NOTICE_WIDTH: float = 340.0
## Room the card leaves round it on the screen (owner 2026-11-22: the opening card ran off a
## phone's screen): it narrows to the screen, and a text taller than what is left scrolls.
const SCREEN_MARGIN: float = 24.0

var _session: WorldSessionController
var _dim: ColorRect
var _panel: PanelContainer
var _text: Label
## The text's scroll: as tall as the text, or as the screen allows (the right stick, PgUp /
## PgDn and the wheel scroll it).
var _scroll: ScrollContainer
## What the scroll was last fitted to (_fit runs every frame; the text is measured on change).
var _fitted: Array = []
var _continue: Button
var _death: DeathCard
var _last_phase: PlayerLifeFlow.Phase = PlayerLifeFlow.Phase.NONE
var _notice: String = ""
var _notice_remaining: float = 0.0
var _reincarnations_told: int = -1
## Real seconds since the player fell unconscious: the screen goes dark over pacing.json's
## dim_fade_ms (DECISIONS「响应性」), not at once.
var _dark_for: float = 0.0
## The cards waiting (show_card()), the one shown first.
var _cards: Array[Card] = []
var _opening: OpeningScroll
var _card_held: bool = false
## The card's panel showed last frame: hidden under the shell's pause and shown again, 继续
## takes the focus back (the pause's own focus went with it).
var _panel_was_shown: bool = false
## Someone who attacks on sight stood by the corpse as the death card came up (WorldLeftBehind;
## looked at once, not every frame: it reads every map).
var _corpse_guarded: bool = false
## The corpse holds something (what the player wields and wears stays on them).
var _corpse_holds: bool = true


class Card:
	var text: String
	var opening: OpeningDefinition

	func _init(value: String, story: OpeningDefinition = null) -> void:
		text = value
		opening = story


func configure(session: WorldSessionController) -> void:
	_session = session


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = UiPalette.SCRIM
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(320, 0)
	# The slip the game's questions are asked on (DECISIONS「纸笺与小处」), its words in ink.
	_dim.theme = GameTheme.shared()
	_panel.add_theme_stylebox_override("panel", HudArt.margins(34, 26, 34, 28))
	_panel.draw.connect(func() -> void: HudArt.slip(_panel))
	center.add_child(_panel)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	_panel.add_child(rows)
	_scroll = ScrollContainer.new()
	_scroll.name = "TextScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	Roll.scroll_bar(_scroll.get_v_scroll_bar())
	rows.add_child(_scroll)
	_text = Label.new()
	_text.name = "LifeText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(NOTICE_WIDTH, 0)
	Roll.lettering(_text)
	_text.add_theme_constant_override("line_spacing", 6)
	_scroll.add_child(_text)
	_continue = Button.new()
	_continue.name = "Continue"
	_continue.text = "继续"
	_continue.theme_type_variation = &"PrimaryButton"
	_continue.custom_minimum_size = Vector2(146, 46)
	_continue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue.pressed.connect(go_on)
	rows.add_child(_continue)
	visible = false


func text() -> String:
	if visible and _death != null:
		return _death.summary
	if visible and _opening != null:
		return OpeningDefinition.card_text(_cards[0].opening)
	return _text.text if visible else ""


## Puts `card_text` up with 继续 once nothing else covers the world; several wait in turn.
func show_card(card_text: String) -> void:
	if not card_text.strip_edges().is_empty():
		_cards.append(Card.new(card_text))


## A card of the game's own (not a death) is up.
func card_shown() -> bool:
	return _card_held


## A card is up or waits its turn (show_card() puts it up a frame later).
func cards_waiting() -> bool:
	return not _cards.is_empty()


## The card up is New Game's opening scroll.
func opening_shown() -> bool:
	return _opening != null


func _process(delta: float) -> void:
	if _session == null or not _session.is_initialized():
		visible = false
		return
	var flow: PlayerLifeFlow = _session.player_life_flow()
	if _reincarnations_told < 0:
		_reincarnations_told = _session.reincarnations()
	var death_card_up: bool = _last_phase == PlayerLifeFlow.Phase.DEATH_SEQUENCE
	var woke: bool = flow.phase == PlayerLifeFlow.Phase.NONE and _last_phase == PlayerLifeFlow.Phase.UNCONSCIOUS
	var reincarnated: bool = _session.reincarnations() != _reincarnations_told
	_reincarnations_told = _session.reincarnations()
	if woke or reincarnated:
		_notice = tr("慢慢地你终於又有了知觉....") if woke else _revived_notice(flow)
		# A longer word after the return to life (what waits where) stays a little longer.
		_notice_remaining = REVIVED_NOTICE_SECONDS + NOTICE_LINE_SECONDS * maxi(_notice.count("\n") - 1, 0)
		# The defeat heading no longer describes the player.
		if _session.shared_ui() != null:
			_session.shared_ui().show_combat_result(_notice)
	_dark_for = _dark_for + delta if flow.phase == PlayerLifeFlow.Phase.UNCONSCIOUS and _last_phase == PlayerLifeFlow.Phase.UNCONSCIOUS else 0.0
	_last_phase = flow.phase
	var fade: float = GameContent.catalog().pacing().dim_fade_seconds
	_dim.modulate.a = clampf(_dark_for / fade, 0.0, 1.0) if flow.phase == PlayerLifeFlow.Phase.UNCONSCIOUS and fade > 0.0 else 1.0
	# A fall or a death puts the card away (its hold would stop nothing: world_time_held()
	# ends with the player's ACTIVE status) and it comes back once the player is up.
	if flow.phase != PlayerLifeFlow.Phase.NONE:
		_release_card()
	if _death != null and flow.phase != PlayerLifeFlow.Phase.DEATH_SEQUENCE:
		_death.hide()
		_death.queue_free()
		_death = null
	match flow.phase:
		PlayerLifeFlow.Phase.UNCONSCIOUS:
			var fighting: bool = _session.combat_encounter_coordinator() != null and _session.combat_encounter_coordinator().has_active_encounter()
			if flow.wakes_quickly() and not fighting and flow.revive_remaining_seconds > 0.0:
				# A quick wake (A9): the screen fades to black while the world lives the delay.
				_show(tr("你的眼前一黑，接著什麽也不知道了...."), false, true)
				_dim.color.a = lerpf(0.72, 1.0, flow.revive_progress())
			else:
				var wake: String = tr("（约 %d 秒后醒来）") % ceili(flow.revive_remaining_seconds) if flow.revive_remaining_seconds > 0.0 else tr("（仍然昏迷不醒……）")
				# TRANSLATORS: unconsciousness; {wake} says when the player comes to.
				_show(tr("你的眼前一黑，接著什麽也不知道了....\n\n{wake}").format({"wake": wake}), false, true)
		PlayerLifeFlow.Phase.DEATH_SEQUENCE:
			if not death_card_up:
				_panel.hide()
				_death = DeathCard.new()
				_dim.add_child(_death)
				_death.autosave.visible = _shell_autosave() != null
				_death.proceed.pressed.connect(go_on)
				_death.autosave.pressed.connect(return_to_autosave)
				_corpse_guarded = WorldLeftBehind.corpse_guarded(_session, flow.corpse_item_instance_id)
				_corpse_holds = WorldLeftBehind.corpses(_session).any(func(place: WorldLeftBehind.Place) -> bool: return place.id == flow.corpse_item_instance_id)
			visible = true
			_death.fill(_death_report(flow))
			_present(_death, _death.proceed, true, true, _death.autosave)
			if _death.visible:
				_dim.color.a = 0.0
		_:
			if _session.opening_card_due():
				_session.take_opening_card()
				_cards.append(Card.new("", GameContent.catalog().opening()))
			if not _cards.is_empty():
				_show_card(_cards[0])
				return
			_notice_remaining -= delta
			if _notice_remaining > 0.0:
				_show(_notice, false, false)
			else:
				visible = false


## A blocking screen dims the world and takes its clicks; the short notice
## after coming back does neither.
func _show(value: String, can_continue: bool, blocking: bool, width: float = NOTICE_WIDTH) -> void:
	visible = true
	if _text.text != value:
		_text.text = value
		_scroll.scroll_vertical = 0
	# A word or two stands in the middle of its slip; what is read line by line begins at the left.
	var short: bool = not can_continue and (blocking or not value.contains("\n"))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if short else HORIZONTAL_ALIGNMENT_LEFT
	_continue.visible = can_continue
	_fit(width)
	_present(_panel, _continue, can_continue, blocking)


func _present(panel: Control, proceed: Button, can_continue: bool, blocking: bool, back: Button = null) -> void:
	# The shell's question over the card stands alone.
	panel.visible = _world_has_focus()
	var reappeared: bool = panel.visible and not _panel_was_shown
	_panel_was_shown = panel.visible
	# Keys and pad answer 继续 with Enter / A (owner, gamepad support): the controls under
	# the dim are out of reach. The shell's question over the card keeps the keys. A card
	# takes the focus as it comes up, back from the pause, or when nothing has it; not every
	# frame (the menu opened over it keeps its own).
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var wanted: bool = blocking or (_card_held and (reappeared or focused == null) and not _menu_open())
	# On the death card 回到上次自动存档 takes it when it is there (DECISIONS「死前存档」): 继续 is
	# chosen, not pressed by a reflex.
	if can_continue and wanted and is_inside_tree() and _world_has_focus() and focused != proceed and (back == null or focused != back):
		(back if back != null and back.visible else proceed).grab_focus()
	_dim.color.a = 0.72 if blocking else 0.0
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP if blocking else Control.MOUSE_FILTER_IGNORE


## The game's own card: wider, with 继续, world time held while it is up.
func _show_card(card: Card) -> void:
	# The focus goes to 继续 once, as the card comes up: the pause panel over it keeps its own.
	var first: bool = not _card_held
	if card.opening != null:
		if first:
			_panel.hide()
			_opening = OpeningScroll.new()
			_dim.add_child(_opening)
			_opening.fill(card.opening, _continue.text)
			_opening.proceed.pressed.connect(go_on)
			# The title still covers the first frames of play. Only the animation waits
			# for it, so a quick Enter can go on immediately as before.
			# Use only CanvasLayer here. Loading the title script from the session
			# cycles back into the session scene on a cold Continue (S5B).
			var shell: Node = _shell()
			var title := shell.get_node_or_null(^"TitleScreen") as CanvasLayer if shell != null else null
			if title != null and title.visible:
				title.visibility_changed.connect(_opening.unfold, CONNECT_ONE_SHOT)
			else:
				_opening.unfold()
		visible = true
		_present(_opening, _opening.proceed, true, first)
	else:
		_show(card.text, true, first, CARD_WIDTH)
	_dim.color.a = 0.72
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	if first:
		_card_held = true
		_session.hold_world_time(CARD_HOLD)


## The text `width` wide, or narrower to leave SCREEN_MARGIN on each side; its scroll as tall
## as the text, or as the screen leaves above the buttons.
func _fit(width: float) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	var key: Array = [_text.text, width, screen, _continue.visible]
	if key == _fitted:
		return
	_fitted = key
	var frame: StyleBox = _panel.get_theme_stylebox(&"panel")
	var sides: Vector2 = Vector2(frame.get_margin(SIDE_LEFT) + frame.get_margin(SIDE_RIGHT), frame.get_margin(SIDE_TOP) + frame.get_margin(SIDE_BOTTOM))
	var shown: float = floorf(clampf(screen.x - SCREEN_MARGIN * 2.0 - sides.x, 160.0, width))
	_text.custom_minimum_size.x = shown
	_panel.custom_minimum_size.x = 0.0
	var below: float = _continue.get_combined_minimum_size().y + 12.0 if _continue.visible else 0.0
	var room: float = maxf(screen.y - SCREEN_MARGIN * 2.0 - sides.y - below, 80.0)
	_scroll.custom_minimum_size = Vector2(shown, minf(_text_height(shown), room))


## How tall `_text` is wrapped `width` wide.
func _text_height(width: float) -> float:
	var font: Font = _text.get_theme_font(&"font")
	var size: int = _text.get_theme_font_size(&"font_size")
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var paragraph := TextParagraph.new()
	paragraph.break_flags = flags
	paragraph.width = width
	paragraph.add_string(_text.text, font, size)
	var lines: int = paragraph.get_line_count()
	return ceilf(paragraph.get_size().y + maxi(lines - 1, 0) * _text.get_theme_constant(&"line_spacing")) + 2.0


func _release_card() -> void:
	if _opening != null:
		_opening.hide()
		_opening.queue_free()
		_opening = null
	if _card_held:
		_card_held = false
		_session.release_world_time(CARD_HOLD)


## Where the short notice stands on the screen while it shows (waking, a return to life); else empty.
func notice_rect() -> Rect2:
	return _panel.get_global_rect() if visible and _panel.visible and not is_blocking() and not _card_held else Rect2()


## Whether the dimmed screen covers the world (unconscious, dead).
func is_blocking() -> bool:
	return visible and _dim.mouse_filter == Control.MOUSE_FILTER_STOP


func _death_report(flow: PlayerLifeFlow) -> DeathCard.Report:
	var report := DeathCard.Report.new()
	var result: PlayerDeathResult = flow.death_result
	if result != null and result.penalized:
		if result.combat_experience_lost > 0:
			report.stats[tr("实战经验")] = "-%d" % result.combat_experience_lost
		if result.potential_lost > 0:
			report.stats[tr("潜能")] = "-%d" % result.potential_lost
		if result.bellicosity_lost > 0:
			report.stats[tr("杀气")] = tr("清零")
		for change: SkillDeathPenaltyChange in result.skill_changes:
			var skill_name: String = tr(SKILL_NAMES[change.skill_id]) if SKILL_NAMES.has(change.skill_id) else String(change.skill_id)
			if change.progress_cleared:
				report.skills.append(tr("%s 学习进度清空") % skill_name)
			elif change.level_after < 0:
				report.skills.append(tr("%s 失传") % skill_name)
			else:
				report.skills.append(tr("{skill} {before}→{after}").format({"skill": skill_name, "before": change.level_before, "after": change.level_after}))
		if result.enabled_skills_cleared > 0:
			report.disabled = tr("已启用的特殊武功全部取消启用")
	if not flow.corpse_place.is_empty():
		var corpse: StringName = flow.corpse_item_instance_id
		if corpse.is_empty() or _session.inventory_state().is_registered(corpse):
			var keeps: bool = GameContent.catalog().pacing().death_keeps_equipped
			if keeps and not _corpse_holds:
				# TRANSLATORS: the death card (DECISIONS「死后留在身上」): the wielded weapon and worn things stay on the player, nothing else was carried.
				report.belongings = tr("兵器和身上穿的还在你身上；尸体上没有留下东西。")
			elif keeps:
				# TRANSLATORS: the death card (DECISIONS「死后留在身上」): the wielded weapon and worn things stay on the player; money and the bag lie with the corpse at the place named above.
				report.belongings = tr("兵器和身上穿的还在你身上；钱和背包里的东西留在尸体上。")
				report.place = flow.corpse_place
			else:
				report.belongings = tr("你的尸体和随身物品留在：%s") % flow.corpse_place
			if _corpse_guarded and _corpse_holds:
				# TRANSLATORS: the death card: someone who attacks on sight stands where the corpse lies (DECISIONS「死前存档」).
				report.warning = tr("尸体旁还守着见人就打的对手，回去取东西要先过他这一关。")
			if _session.corpse_waits(corpse):
				report.waits = tr("尸体不会腐烂，等你回去取。")
		elif _session.corpse_scattered(corpse):
			# The bones scattered (obj/corpse.c decay(3)): what it held lies there.
			report.belongings = tr("你的尸体已经化成骨灰，随身物品散落在：%s") % flow.corpse_place
		else:
			# The corpse is gone (化尸粉); the dead do not see how.
			report.belongings = tr("你的尸体已经不在了。")
	return report


## Back at the temple: where each corpse with things in it lies and who waits apart, read from the
## world (WorldLeftBehind; DECISIONS「减轻死亡」「尸体和走散的同伴」), and how to get 精气神 back.
func _revived_notice(_flow: PlayerLifeFlow) -> String:
	var lines: Array[String] = [tr("一阵浓雾散去，你发现自己站在雪亭镇的城隍庙里。")]
	for place: WorldLeftBehind.Place in WorldLeftBehind.all(_session):
		lines.append(WorldLeftBehind.line(_session, place))
	# TRANSLATORS: after the return to life: 精, 气 and 神 are at 1 (damage.c die()); 歇到回满 is the button on the 武学 page (DECISIONS「歇到回满」).
	lines.append(tr("精、气、神都只剩 1：在武学页按「歇到回满」，养足了再上路。"))
	return "\n".join(lines)


## The shell the game runs under (GameMenu.HOST_GROUP), or null in a world of its own.
func _shell() -> Node:
	var host: Node = get_tree().get_first_node_in_group(GameMenu.HOST_GROUP) if is_inside_tree() else null
	return host if host != null and host.has_method(&"request_return_to_autosave") else null


## The game menu is up over the card (opened from it with M / Start).
func _menu_open() -> bool:
	var ui: SharedGameplayUI = _session.shared_ui() if _session != null else null
	return ui != null and ui.menu != null and ui.menu.is_presented()


func _world_has_focus() -> bool:
	var shell: Node = _shell()
	return shell == null or shell.world_has_focus()


## The autosave the card can go back to, if any.
func _shell_autosave() -> GameSaveSlotSummary:
	var shell: Node = _shell()
	return null if shell == null else shell.autosave_to_return_to()


## 回到上次自动存档: the shell asks first, and loads it over this world.
func return_to_autosave() -> void:
	var shell: Node = _shell()
	if shell != null:
		shell.request_return_to_autosave()


## 继续: the card shown goes away (the next waits its turn), or the dead go on to 阴间.
func go_on() -> void:
	if _session == null:
		return
	# A card waiting (shown, or not yet: the frame after show_card()) goes first.
	if not _cards.is_empty():
		_cards.pop_front()
		if _card_held:
			_release_card()
			if _cards.is_empty():
				visible = false
		return
	_session.continue_after_death()
