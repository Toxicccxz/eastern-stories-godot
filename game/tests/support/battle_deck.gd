extends RefCounted

## TEST SUPPORT: what the suites ask of a fight's interface (BattleHud) as a player would use
## it — an order found by its name, opened from where it stands (a 绝招's tile, the 运功 fan,
## the 「…」 list) and pressed, a question answered — and whether its parts stand inside a window.


## The order whose name on the screen is `label` (&"": none offered now).
static func id_of(ui: BattlePresentationController, label: String) -> StringName:
	for info: CombatTacticalActionInfo in ui.current_projection().actions():
		if ui.action_catalog.label_for(info.action_id, ui.hud.deck.eye_refund) == label or ui.hud.deck.short_label(info.action_id) == label:
			return info.action_id
	return &""


## The button of the order `id`, shown: the 运功 fan or the 「…」 list is opened for one that
## stands in it (null: not offered).
static func shown(ui: BattlePresentationController, id: StringName) -> Button:
	var deck: BattleHudDeck = ui.hud.deck
	var button: Button = deck.action_buttons.get(id)
	if button == null:
		return null
	# (A word of the list is shown with the list; a tile of the fan with the fan.)
	var word: bool = button is BattleHudDeck.Word
	var slot: BattleHudDeck.Slot = deck.slot_of(id)
	var folded: bool = (word and not deck._more_open) or (not word and slot != null and slot.kind == BattleHudDeck.Kind.EXERT and not deck._fan_open)
	var opener: Button = deck.more_button if word else deck.exert_button
	if folded and opener != null:
		opener.pressed.emit()
	return button


## Presses the order `id` as the player would; a question it asks first (逃跑, 投降, a deadly
## 绝招) is answered yes. False: not offered, or greyed.
static func press(ui: BattlePresentationController, id: StringName) -> bool:
	var button: Button = shown(ui, id)
	if button == null or button.disabled:
		return false
	button.pressed.emit()
	if ui.hud.deck.is_asking():
		ui.hud.deck.prompt.confirm_button.pressed.emit()
	return true


## The same by the order's name.
static func press_label(ui: BattlePresentationController, label: String) -> bool:
	var id: StringName = id_of(ui, label)
	return not id.is_empty() and press(ui, id)


## The part of the interface that reaches outside `window` ("" none): the two plates, the
## deck's foot, each of its buttons that is shown.
static func outside(ui: BattlePresentationController, window: Rect2) -> String:
	var hud: BattleHud = ui.hud
	var parts: Dictionary[String, Rect2] = {
		"the player's plate": hud.tip_part(&"fight_self")[0],
		"the other's plate": hud.tip_part(&"fight_foe")[0],
		"the deck": hud.deck.foot_rect(),
	}
	for button: Button in [hud.deck.flow_button, hud.deck.log_button, hud.deck.speed_button, hud.deck.more_button, hud.deck.exert_button, hud.deck.cancel_button]:
		if button != null and button.is_visible_in_tree():
			parts[String(button.name)] = button.get_global_rect()
	for part: String in parts:
		if parts[part].has_area() and not window.grow(0.5).encloses(parts[part]):
			return "%s %s outside %s" % [part, parts[part], window]
	return ""
