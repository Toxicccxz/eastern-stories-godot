extends RefCounted

## 界面重做 3 (DECISIONS「界面样式」): the world's surfaces in GameTheme. 山水行笺 with a portrait,
## names in the pixel face and the objective in ink; the E prompt at his feet,
## clear of the player and of the name over his head; a said line on paper;
## the interaction popup its own board (DECISIONS「交互窗口」: the frame bare,
## he stands in it, his name once on the paper with his whole title under it, the fight
## forecast's word on its plate), its actions cloth bookmarks, the open one marked; a page's
## heading its bookmark's word; the goods a ledger's lines; a dangerous choice in dark lacquer,
## its buttons under the question, the two named over it; 打听 on the paper; a frame's long
## title cut at its front; the popup closing a conversation still in the box.

var assertions: int = 0
var failures: Array[String] = []

const WAITER_POINT: StringName = &"snow.inn.main_floor.inn.waiter.1"
const Finance := preload("res://tests/runtime/snow_finance_test.gd")


func check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)


func run_all(tree: SceneTree) -> Dictionary:
	_test_theme()
	_test_words()
	await _test_world(tree)
	await _test_battle(tree)
	return {"assertions": assertions, "failures": failures}


## 界面重做 4: the battle's interface in the same theme (no BattleVisualTheme of its own): its
## worded buttons strokes of the interface's brush, a risky order asked in dark lacquer, its
## colours the palette's.
func _test_battle(tree: SceneTree) -> void:
	check(not ResourceLoader.exists("res://presentation/battle/battle_visual_theme.gd"), "no battle theme of its own")
	var hud := BattleHud.new()
	hud.theme = GameTheme.shared()
	tree.root.add_child(hud)
	await tree.process_frame
	check(hud.finish_button.get_theme_stylebox("normal") is BrushBox and hud.spare_button.get_theme_stylebox("hover") is BrushBox, "了结 / 放过 are strokes of the brush every screen's buttons are")
	check(BattleHudPaint.INK == UiPalette.STROKE_DEEP, "the interface's ink is the palette's")
	hud.deck.confirm_text = func(_id: StringName) -> PackedStringArray: return PackedStringArray(["天邪虎啸会让所有人对你下杀手。", "确定"])
	hud.deck.choose_action(&"roar")
	check(hud.deck.is_asking() and hud.deck.prompt.confirm_button.theme_type_variation == &"DangerButton", "a risky action is asked in dark lacquer")
	hud.queue_free()
	await tree.process_frame


func _test_theme() -> void:
	var theme: GameTheme = GameTheme.shared()
	for variation: StringName in [&"HudCard", &"HudCardTouch", &"PaperPanel", &"BannerPanel", &"VerdictGood", &"VerdictEven", &"VerdictBad", &"PaperLabel", &"NameLabel", &"PlaceCaption"]:
		check(theme.is_type_variation(variation, theme.get_type_variation_base(variation)), "%s is a variation" % variation)
	check(GameTheme.verdict_plate(CombatForecast.Verdict.SURE_WIN) == &"VerdictGood" and GameTheme.verdict_plate(CombatForecast.Verdict.EVEN) == &"VerdictEven" and GameTheme.verdict_plate(CombatForecast.Verdict.SURE_LOSS) == &"VerdictBad", "a win honey, a loss vermilion, tea between")
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 9
	GameTheme.dress_bar(bar, UiPalette.LACQUER)
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
	check(fill != null and fill.corner_radius_top_left == 0 and fill.border_width_bottom == 3 and fill.bg_color == UiPalette.LACQUER, "a bar is square, its fill a block with a side")
	bar.free()


## The name said once: a page's heading and 查看's first line drop it when the title has it.
func _test_words() -> void:
	check(SharedGameplayLayout.page_heading("店小二 · 购买", "店小二") == "购买", "店小二 · 购买 under 店小二 is 购买")
	check(SharedGameplayLayout.page_heading("给予 · 店小二", "店小二") == "给予 · 店小二" and SharedGameplayLayout.page_heading("请确认", "店小二") == "请确认", "other headings stay")
	check(InteractionPanel.without_name_line("店小二\n这位店小二正笑咪咪地忙著。", "店小二") == "这位店小二正笑咪咪地忙著。", "查看 opens on him, not his name")
	check(InteractionPanel.without_name_line("店小二正笑咪咪地忙著。\n别的。", "店小二") == "店小二正笑咪咪地忙著。\n别的。", "a sentence that names him stays")
	# A title too long for its row loses its front, from where a part begins, never its name.
	var chars: Callable = func(text: String) -> float: return float(text.length())
	check(SharedGameplayLayout.fitted_title(LONG_TITLE, 20.0, chars) == LONG_TITLE, "a title that fits stays whole")
	check(SharedGameplayLayout.fitted_title(LONG_TITLE, 17.0, chars) == "「镇国大将军」严廷殷", "one too long drops its title whole, no …, not half a word: %s" % SharedGameplayLayout.fitted_title(LONG_TITLE, 17.0, chars))
	check(SharedGameplayLayout.fitted_title(LONG_TITLE, 9.0, chars) == "严廷殷", "shorter still, the name alone: %s" % SharedGameplayLayout.fitted_title(LONG_TITLE, 9.0, chars))
	check(SharedGameplayLayout.fitted_title("很长很长的名字", 4.0, chars) == "…的名字", "no part fits: its end after …")
	check(SharedGameplayLayout.fitted_title("门房 刘安禄", 5.0, chars) == "刘安禄", "a title before a space goes the same way")


## 天驼关 canyon.camp8's general: a family title and a nickname before the name.
const LONG_TITLE: String = "天邪派第十六代弟子「镇国大将军」严廷殷"
const LONG_NAME: String = "严廷殷"
## The window the world runs in here (人物外观 D's smoke shots).
const WINDOW := Vector2i(1920, 1080)


## The project's own size, which the window stretches.
static func _base_size() -> Vector2i:
	return Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")), int(ProjectSettings.get_setting("display/window/size/viewport_height")))


## The popup's title too long for its row beside the forecast's plate (人物外观 D's smoke at
## 1920×1080: the plate covered half of 严廷殷): at every 界面缩放, scaled as the game scales it
## (whole pixel steps), the plate sits after the text, inside the row, and the name shows
## whole; the whole title is the hover. A short one stays as it was.
func _test_long_title(tree: SceneTree, layout: SharedGameplayLayout, short_title: String) -> void:
	var title: Label = layout.frame_title
	var font: Font = title.get_theme_font("font")
	var font_size: int = title.get_theme_font_size("font_size")
	var original_size: Vector2i = tree.root.size
	var original_factor: float = tree.root.content_scale_factor
	layout.set_title(LONG_TITLE)
	layout.set_badge(CombatForecast.verdict_word(CombatForecast.Verdict.SURE_LOSS), CombatForecast.Verdict.SURE_LOSS, "")
	var cut: int = 0
	for window: Vector2i in [WINDOW, Vector2i(2560, 1440)]:
		for percent: int in ApplicationUiScale.PERCENTS:
			tree.root.size = window
			tree.root.content_scale_factor = ApplicationUiScale.pixel_factor(percent, window, _base_size())
			for i: int in 4:
				await tree.process_frame
			var at: String = "%dx%d at %d%%" % [window.x, window.y, percent]
			var shown: String = title.text
			var text_end: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var plate := Rect2(layout.frame_badge.position, layout.frame_badge.size)
			check(shown.ends_with(LONG_NAME) and text_end <= title.size.x, "%s: the name ends the title, whole in its row: %s (%.0f of %.0f)" % [at, shown, text_end, title.size.x])
			check(layout.frame_badge.visible and plate.position.x >= text_end and plate.end.x <= title.size.x + 0.5, "%s: the plate after the text, inside the row: text to %.0f, plate %s, row %.0f" % [at, text_end, plate, title.size.x])
			check(shown == LONG_TITLE or (LONG_TITLE.ends_with(shown) and title.tooltip_text == LONG_TITLE), "%s: cut at its front, the whole title the hover: %s" % [at, shown])
			check(plate.position == plate.position.round(), "%s: the plate on whole pixels" % at)
			cut += 1 if shown != LONG_TITLE else 0
	check(cut > 0, "the rows are narrow enough to cut it somewhere (the case is tested)")
	tree.root.size = original_size
	tree.root.content_scale_factor = original_factor
	layout.set_title(short_title)
	for i: int in 4:
		await tree.process_frame
	var short_end: float = font.get_string_size(short_title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	check(title.text == short_title and title.tooltip_text.is_empty() and is_equal_approx(layout.frame_badge.position.x, roundf(short_end + SharedGameplayLayout.BADGE_GAP)), "a short title whole, the plate just after it: %s at %.0f" % [title.text, layout.frame_badge.position.x])


func _test_buys(session: WorldSessionController, shop: VendorPanel) -> void:
	var purse: MoneyInventoryContext = Finance.session_context(session)
	Finance.add_money(purse, CurrencyDenomination.Value.COIN, 30, &"test.coins")
	var row: LedgerRow = shop.row_of("dumpling")
	row.grab_focus()
	row.pressed.emit()
	row.pressed.emit()
	var spent: ActionFeedback = ActionFeedback.of(shop.purse)
	var mark: ActionFeedback = ActionFeedback.of(row)
	check(row.has_focus() and row.aside == "身上已有 2" and mark != null and mark.success, "two real purchases: the same row stays open and shows delivery")
	check(spent != null and spent.amount == -30 and Finance.amount(purse, CurrencyDenomination.Value.COIN) == 0, "two debits share one purse figure")
	row.pressed.emit()
	mark = ActionFeedback.of(row)
	check(row.has_focus() and mark != null and not mark.success and ActionFeedback.of(shop.purse) == null, "not enough money: refusal on the line, no debit")
	shop.row_of("wineskin").pressed.emit()
	check(ActionFeedback.of(row) == null and ActionFeedback.of(shop.row_of("wineskin")) != null, "a different request moves the stroke to its own line")
	# TEST-ONLY: a missing allocator fails after the money was taken.
	Finance.add_money(purse, CurrencyDenomination.Value.COIN, 15, &"test.last")
	var failed: VendorPurchaseResult = VendorPurchaseService.buy(TestContent.waiter(), "dumpling", GameContent.catalog(), purse, session.food_collection(), session.liquid_collection(), null, session.player_runtime().maximum_encumbrance)
	shop.show_purchase(failed, "包子")
	mark = ActionFeedback.of(row)
	spent = ActionFeedback.of(shop.purse)
	check(failed.paid and not failed.delivered and mark != null and not mark.success and spent != null and spent.amount == -15, "paid but not delivered: a debit without a success stroke")


func _test_world(tree: SceneTree) -> void:
	# Bubbles and the dialogue box are the feel's (suites run with it off).
	TestFeel.use()
	# A real window (the headless one is 64×64), 界面缩放 100% as the game scales it.
	var original_size: Vector2i = tree.root.size
	var original_factor: float = tree.root.content_scale_factor
	tree.root.size = WINDOW
	tree.root.content_scale_factor = ApplicationUiScale.pixel_factor(ApplicationUiScale.DEFAULT, WINDOW, _base_size())
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	check(session.configure_source_entry("界面", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await tree.process_frame
	await tree.process_frame
	var hud: SharedGameplayUI = session.shared_ui()
	var layout: SharedGameplayLayout = hud._presentation_layout
	var map: WorldMapController = session.active_map() as WorldMapController
	session.set_process(false) # TEST-ONLY: nobody wanders while the player is placed
	check(layout.overlay.theme == GameTheme.shared() and layout.bar.get_theme_stylebox("panel") is StyleBoxEmpty, "the HUD keeps the game theme under its painted paper")
	var portrait := hud.player_bust()
	check(portrait != null and layout._portrait == portrait and layout._heading.is_ancestor_of(hud.player_name), "the card carries this player's portrait beside the name")
	check(hud.player_name.get_theme_font("font") == GameTheme.text_font() and hud.player_objective.get_theme_color("font_color") == HudArt.PEN, "the name in the pixel face, the objective in ink on paper")
	check(hud.view_overlay._room_title.get_theme_font("font") == GameTheme.text_font(), "the arrival slip uses the same face for a place name")
	var waiter: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.spawn_point_id == WAITER_POINT:
			waiter = npc
	check(waiter != null, "the waiter in the Inn")
	if waiter == null:
		session.queue_free()
		tree.root.size = original_size
		tree.root.content_scale_factor = original_factor
		TestFeel.restore()
		return
	var body: Node2D = map.runtime_body_for_character(waiter.character_id)
	map.runtime_player_body().global_position = body.global_position + Vector2(0, 50)
	await tree.physics_frame
	await tree.physics_frame
	hud.refresh_exploration()
	hud.focus_marker._process(0.2)
	var prompt: Control = hud.focus_marker.get_node("FocusPrompt") as Control
	var feet: Vector2 = map.screen_position(hud.focus_marker.focus().at())
	var prompt_rect := hud.focus_marker.prompt_rect()
	var key := prompt.find_children("*", "TextureRect", true, false)[0] as TextureRect
	var words := hud.focus_marker._prompt_text
	var text_height := words.get_theme_font_size("font_size") * words.get_global_transform().get_scale().y
	check(is_equal_approx(key.get_global_rect().size.y, 24.0) and is_equal_approx(text_height, 16.0), "the key and words shrink together on the world prompt")
	check(prompt_rect.size.x <= 84.0 and prompt_rect.size.y <= 31.0 and prompt_rect.encloses(key.get_global_rect()) and prompt_rect.encloses(words.get_global_rect()), "the smaller stroke fits the key and words: %s" % prompt_rect)
	var offset := (prompt_rect.get_center() - feet).abs()
	check(minf(offset.x, offset.y) < 0.5, "the visible stroke stays centred under or beside the waiter: %s" % offset)
	var player_rect: Rect2 = hud.focus_marker.player_rect(map)
	check(prompt.visible and (prompt.get_theme_stylebox("panel") as BrushBox).tint == UiPalette.STROKE_INK and prompt_rect.end.y > feet.y and not prompt_rect.grow(-1.0).intersects(player_rect), "the E prompt at his feet (not over his name), clear of the player south of him, on a stroke of ink: %s, feet %s, player %s" % [prompt_rect, feet, player_rect])
	# The session walks the waiter after the voxel view but before the HUD in the same frame.
	var view := map.get_node("MapView") as WorldVoxelView
	var stood := body.global_position
	var player_at := map.player_body.global_position
	body.global_position += Vector2(4.0, -3.0)
	map.player_body.global_position += Vector2(4.0, -3.0)
	hud.focus_marker._process(0.001)
	check(hud.focus_marker._marked_at.distance_to(feet) < 0.01 and prompt.position == prompt_rect.position, "the prompt waits for the displayed waiter")
	check(hud.focus_marker.player_rect(map) == player_rect, "the prompt avoids the displayed player even when led between updates")
	view._sync_actors(0.016)
	hud.focus_marker._process(0.001)
	var shown := map.screen_position(body.global_position)
	check(shown.distance_to(feet) > 1.0 and hud.focus_marker._marked_at.distance_to(shown) < 0.01, "the prompt follows the next displayed stride without waiting for a target refresh")
	var pixels: Vector2 = tree.root.get_final_transform() * prompt.position
	check(pixels.distance_to(pixels.round()) < 0.001, "the prompt aligns to screen pixels at the current UI scale")
	body.global_position = stood
	map.player_body.global_position = player_at
	view._sync_actors(0.016)
	hud.focus_marker._process(0.001)
	hud.speech_bubbles.say(waiter, ["店小二说道：客官里边请。"])
	var bubble: PanelContainer = hud.speech_bubbles.panel_of(waiter.character_id)
	check(bubble != null and bubble.theme_type_variation == &"PaperPanel" and hud.speech_bubbles.text_of(waiter.character_id) == "客官里边请。", "what he says is on paper")
	hud.speech_bubbles.forget(waiter.character_id)

	check(hud.interact() and hud.interaction_open(), "E opens his popup")
	var name: String = waiter.definition().short_name()
	var panel: InteractionPanel = hud.interaction_panel
	var heading: Label = panel.find_child("Heading", true, false) as Label
	check(heading.get_theme_font("font") == GameTheme.brush_font() and InteractionPanel.name_font("商玦") == GameTheme.text_font(), "a page's title in the brush hand; a name with a letter that face lacks in the pixel face, whole")
	var kind: Label = panel.find_child("Kind", true, false) as Label
	check(layout.frame.theme_type_variation == &"BarePanel" and not layout.frame_title.is_visible_in_tree() and panel.form() == InteractionPanel.Form.PERSON and panel.portrait() != null, "the popup is its own board: the frame bare, no title row, he stands in it")
	check(panel._name == waiter.definition().display_name and heading.text == "查看" and (kind.text == name) == (name != waiter.definition().display_name), "his name signed on the scroll, once; the page titled 查看, his whole title under it when it says more: %s / %s" % [heading.text, kind.text])
	check((panel.find_child("Paper", true, false) as Control).theme == PaperTheme.shared(), "what is on the paper is in the paper's theme")
	var outlook: CombatOutlook = map.combat_outlook(waiter)
	if outlook.forecast != null:
		check(panel.badge_word() == CombatForecast.verdict_word(outlook.forecast.verdict), "the forecast's word on the board's plate: %s" % panel.badge_word())
		check(layout.frame_badge.visible and layout.frame_badge_text.text == CombatForecast.verdict_word(outlook.forecast.verdict) and layout.frame_badge.theme_type_variation == GameTheme.verdict_plate(outlook.forecast.verdict) and not layout.frame_badge.tooltip_text.is_empty(), "the forecast's word beside it: %s" % layout.frame_badge_text.text)
	check(not hud.interaction_panel.look_text().begins_with(name + "\n"), "查看 does not open with his name again: %s" % hud.interaction_panel.look_text().left(30))
	var look: Button = panel.button_of("查看")
	var buy: Button = panel.button_of("购买")
	check(look is InteractionPanel.Bookmark and look.button_pressed and buy is InteractionPanel.Bookmark and not buy.button_pressed and (buy as InteractionPanel.Bookmark).accent, "his actions stand in a column, 查看 the first and the marked one, the shop's own among them")
	check(panel.press("购买") and buy.button_pressed and not look.button_pressed and panel.current() == "购买", "购买's bookmark marked while its page shows")
	check(heading.text == "购买", "its heading is the bookmark's word, without his name: %s" % heading.text)
	var page: Control = layout.page()
	check(page is PanelContainer and page.has_theme_stylebox_override("panel") and page.get_theme_stylebox("panel") is StyleBoxEmpty, "the shop has the paper for its box")
	var goods: Array[Node] = page.find_children("*", "Button", true, false).filter(func(node: Node) -> bool: return node is LedgerRow)
	check(not goods.is_empty() and goods.all(func(node: Node) -> bool: return (node as LedgerRow).ledger and not (node as LedgerRow).title.is_empty() and not (node as LedgerRow).figure.is_empty() and not (node as LedgerRow).act.is_empty()), "the goods are a ledger's lines: a name, a price, what pressing does")
	check((page as VendorPanel).purse.visible and (page as VendorPanel).feedback.get_index() < (page as VendorPanel).goods_rows.get_index(), "the purse and what the last purchase did are over the goods")
	_test_buys(session, page as VendorPanel)
	hud.dismiss_current_panel()
	check(ActionFeedback.of((page as VendorPanel).purse) == null, "closing the shop clears its receipt")
	check(not buy.button_pressed and look.button_pressed and goods.all(func(node: Node) -> bool: return not is_instance_valid(node) or not (node as LedgerRow).ledger), "back on 查看: its bookmark marked, the goods off the paper")
	# 攻击: dark lacquer, the buttons under the question from its left.
	check(hud.interaction_panel.press("攻击") and hud.is_asking(), "攻击 asks first")
	check(hud.confirm_prompt.confirm_button.theme_type_variation == &"DangerButton" and (hud.confirm_prompt.find_child("Actions", false, false) as HFlowContainer).alignment == FlowContainer.ALIGNMENT_BEGIN, "确定攻击 is dark lacquer, under the question")
	check(panel.versus_shown() == [session.player_runtime().facts.display_name, waiter.definition().display_name] and hud.confirm_prompt.cancel_button.theme_type_variation == &"QuietButton", "the two named over the question; 取消 a thin line: %s" % [panel.versus_shown()])
	hud.confirm_prompt.cancel_button.pressed.emit()
	await tree.process_frame
	check(hud.confirm_prompt.cancel_button.theme_type_variation == &"QuietButton" and panel.versus_shown().is_empty(), "off the paper: the button it was, the two gone")
	hud.dismiss_current_panel()
	await tree.process_frame
	# 打听 on the paper: the topics a list's lines, the popup stays.
	hud.interact()
	check(panel.press("打听") and hud.interaction_open() and not hud.dialogue_box.is_open() and panel.current() == "打听", "打听: the conversation on the paper")
	var topics: Array[Node] = hud.ask._ask_topics.get_children()
	check(not topics.is_empty() and topics.all(func(node: Node) -> bool: return (node as Button).theme_type_variation == &"RowButton"), "the topics are lines of the page")
	(topics[0] as Button).pressed.emit()
	await tree.process_frame
	check(hud.interaction_open() and hud.ask._ask_answer_box.visible and not hud.ask._ask_answer.text.is_empty() and not hud.ask._ask_answer.text.begins_with("你向"), "the answer written under them (not ask.c's own line), the popup still open: %s" % hud.ask._ask_answer.text.left(30))
	# A topic asked after a question (ask_confirm: the question takes the page): 取消 goes
	# back to the topics; 问 writes the answer on the paper as any other, the popup open.
	var asked_topic: String = String((topics[0] as Button).get_meta(&"topic"))
	hud.questions.ask_first("真要问吗？", "问", hud.ask._ask_now.bind(asked_topic), map.can_ask_selected, hud.ask._back_to_paper, asked_topic)
	await tree.process_frame
	check(hud.is_asking() and hud.interaction_open() and hud.ask.shown_panel() == null, "a question before a topic takes the page")
	hud.confirm_prompt.cancel_button.pressed.emit()
	await tree.process_frame
	check(not hud.is_asking() and hud.interaction_open() and hud.ask.shown_panel() != null and panel.current() == "打听", "取消: the topics again, not 查看")
	hud.questions.ask_first("真要问吗？", "问", hud.ask._ask_now.bind(asked_topic), map.can_ask_selected, hud.ask._back_to_paper, asked_topic)
	await tree.process_frame
	hud.confirm_prompt.confirm_button.pressed.emit()
	await tree.process_frame
	check(hud.interaction_open() and hud.ask.shown_panel() != null and panel.current() == "打听" and hud.ask._ask_answer_box.visible and not hud.ask._ask_answer.text.is_empty(), "问: the answer on the paper, the popup still open: %s" % hud.ask._ask_answer.text)
	hud.dismiss_current_panel()
	hud.dismiss_current_panel()
	await tree.process_frame
	check(not hud.interaction_open(), "Esc twice: 查看, then the world")
	# A frame's own title (a panel that is not the popup): cut at its front, never the name.
	var bare := VBoxContainer.new()
	hud.add_child(bare)
	layout.open_panel(name, bare)
	await tree.process_frame
	check(layout.frame.theme_type_variation == &"MenuWindow" and layout.frame_title.is_visible_in_tree() and layout.frame_title.text == name and layout.frame_title.theme_type_variation == &"TitleLabel", "another panel: the menu's window, its title in voxel letters")
	await _test_long_title(tree, layout, name)
	layout.close_frame()
	bare.queue_free()
	await tree.process_frame
	# 打听 without the popup is the box's; then his popup: the box closes first, one window.
	# What is in reach is read again a moment after a window closes.
	var reached: bool = false
	for i: int in 120:
		reached = hud.nearby.choose(waiter.character_id)
		if reached:
			break
		await tree.process_frame
	check(reached, "the waiter is in reach again once the window is closed")
	# No frame between: with the box up, what is in reach is let go at the next refresh.
	hud.ask.open_ask()
	check(hud.dialogue_box.is_open() and hud.dialogue_box.hosting() and not hud.interaction_open(), "打听 outside the popup: the conversation in the box")
	var plate: Control = hud.dialogue_box.get_node("NamePlate") as Control
	check(plate.visible and (plate.get_theme_stylebox("panel") as BrushBox).tint == UiPalette.STROKE_INK and plate.global_position.y < (hud.dialogue_box.get_node("Box") as Control).global_position.y, "his name on a stroke of ink over the box's edge")
	var again: bool = hud.interact()
	check(hud.interaction_open() and not hud.dialogue_box.is_open(), "his popup again: the box closed, one window and one Esc (interact %s, target %s, popup %s, box %s)" % [again, "none" if hud.nearby.target() == null else String(hud.nearby.target().id), hud.interaction_open(), hud.dialogue_box.is_open()])
	hud.dismiss_current_panel()
	session.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	tree.root.content_scale_factor = original_factor
	TestFeel.restore()
