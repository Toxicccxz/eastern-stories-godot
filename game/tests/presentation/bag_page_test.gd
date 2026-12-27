extends RefCounted

## 背包页 (DECISIONS「背包页」): the cloth's parts from left to right (the rail, the list with
## the 钱袋 under it, the tag, 在身) on the owner's screen; the body gone and the tag laid
## across on a 1280×720 window, the rail's patches on one line; a row's seal in place of its
## slot's words; the tag's kind line and tiles (▲ ▼ against what is on); a place on the body
## reading what is in it without taking the keys; the ring on the place of the thing read; one
## row down at a time; a mark only in one square character. TEST-ONLY rows, made here.

const PanelScene := preload("res://scenes/ui/player_inventory_panel.tscn")

## The page in the menu on a 1920×1080 screen (1440×810 logical) and in a 1280×720 window (960×540).
const OWNER_PAGE := Vector2(1312, 626)
const WINDOW_PAGE := Vector2(825, 360)

const SWORD: StringName = &"es2:obj/longsword"
const HAT: StringName = &"es2:d/choyin/obj/hat"
const CAKE: StringName = &"es2:d/choyin/npc/obj/cake"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_marks()
	_test_labels()
	var panel: PlayerInventoryPanel = PanelScene.instantiate()
	tree.root.add_child(panel)
	panel.set_burden(56)
	panel.size = OWNER_PAGE
	panel.show_inventory(_rows())
	await _settle(tree)
	_test_owner_layout(panel)
	_test_rows(panel)
	_test_tag(panel)
	await _test_places(tree, panel)
	await _test_keys(tree, panel)
	_test_one_row_down(panel)
	_test_moving(panel)
	panel.size = WINDOW_PAGE
	await _settle(tree)
	_test_window_layout(panel)
	panel.size = OWNER_PAGE
	await _settle(tree)
	_check(panel.cloth.figure.visible and not panel.cloth.rail_short and not panel.inspect_well.head.visible, "the window grown again: the page as it was")
	panel.show_inventory([])
	await _settle(tree)
	_check(panel.empty_label.visible and not panel.row_scroll.visible and not panel.inspect_well.visible, "nothing carried: the section's line, no tag")
	_check(panel.cloth.figure.visible and panel.cloth.figure.worn_in(&"head") == null, "nothing on: the body stands with its places empty")
	panel.queue_free()
	await tree.process_frame
	await _test_actions(tree)
	return {"assertions": _count, "failures": _failures}


## Real item commands through the chips. TEST-ONLY provisions and money, enough room to
## eat and drink, and a full stomach for the refusal. No clock advances between presses.
func _test_actions(tree: SceneTree) -> void:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	session.configure_source_entry("行囊", CharacterState.GENDER_MALE)
	tree.root.add_child(session)
	await _settle(tree)
	var map := session.active_map() as WorldMapController
	var ui: SharedGameplayUI = session.shared_ui()
	var panel: PlayerInventoryPanel = ui.inventory_panel
	var food: StringName = map.give_new_item_to_player(TestContent.DUMPLING_ITEM_ID)
	var skin: StringName = map.give_new_item_to_player(TestContent.WINESKIN_ITEM_ID)
	var bag: StringName = map.give_new_item_to_player(&"es2:d/choyin/npc/obj/silk_bag")
	var silver: StringName = map.give_new_item_to_player(TestContent.SILVER_ITEM_ID)
	var coins: StringName = map.give_new_item_to_player(TestContent.COIN_ITEM_ID)
	CombinedStackService.set_amount(session.stack_collection(), session.inventory_state(), silver, 10)
	CombinedStackService.set_amount(session.stack_collection(), session.inventory_state(), coins, 10)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	player.state.recovery.food = 0
	player.state.recovery.water = 0
	ui.open_supplies()
	await _settle(tree)
	panel.select_item(skin)
	_press(panel, "Drink")
	_check(panel.supplies.last_liquid != null and panel.supplies.last_liquid.succeeded() and ActionFeedback.of(panel.inspect_well) == null, "still menus: a drink works without a mark")
	TestFeel.use()
	_press(panel, "Drink")
	_check(_delta(panel) == -1 and panel.selected_item() == skin, "a drink shows portions, independent of the water gained")
	panel.select_item(food)
	_check(_delta(panel) == 0, "reading the dumpling clears the wineskin's count")
	_press(panel, "Eat")
	_press(panel, "Eat")
	_check(_delta(panel) == -2 and panel.action_rows.find_child("Eat", true, false).has_focus(), "two bites count together across rebuilds, the keys still on 吃一份")
	ui.open_inventory()
	_check(_delta(panel) == -2, "a passive refresh never repeats the second bite")
	player.state.recovery.food = CharacterRecovery.maximum_food_capacity(player.body_facts.body_weight)
	_press(panel, "Eat")
	var refused: ActionFeedback = ActionFeedback.of(panel.row_buttons.get(food))
	_check(_delta(panel) == 0 and refused != null and not refused.success and panel.selected_item() == food and not panel.use_feedback.text.is_empty(), "too full: the refusal takes the count's place and keeps the words")
	player.state.recovery.food = 0
	_press(panel, "Eat")
	var finished: ActionFeedback = ActionFeedback.of(panel.section_buttons[panel.current_section()])
	_check(finished != null and finished.success and not panel.row_buttons.has(food) and _delta(panel) == 0 and panel.selected_item() == skin and panel.focus_target().has_focus(), "eaten up: the section changed, no loss on the next thing, back on its row")
	panel.select_item(PlayerInventoryPanel.PURSE)
	var boxes: Array[Node] = panel.action_rows.find_children("Amount", "SpinBox", true, false)
	if boxes.size() == 2:
		(boxes[1] as SpinBox).value = 2
	_press(panel, "PutCarried", 1)
	var puts: Array[Node] = panel.action_rows.find_children("PutCarried", "Button", true, false)
	boxes = panel.action_rows.find_children("Amount", "SpinBox", true, false)
	_check(puts.size() == 2 and puts[1].has_focus() and boxes.size() == 2 and int((boxes[1] as SpinBox).value) == 2 and _delta(panel) == -2, "two coins into the bag: keep this coin's chip and the chosen amount")
	if boxes.size() == 2:
		(boxes[0] as SpinBox).value = 3
	_press(panel, "PutCarried", 0)
	_check(_delta(panel) == -3, "three of another coin are never counted as five")
	panel.select_item(bag)
	_press(panel, "TakeOut")
	var taken: ActionFeedback = ActionFeedback.of(panel.row_buttons.get(bag))
	_check(taken != null and taken.success and panel.selected_item() == bag and panel.focus_target().has_focus() and _delta(panel) == 0, "取出: the bag changed, the removed chip does not turn into another command")
	panel.close_inventory()
	_check(ActionFeedback.of(panel.inspect_well) == null and taken != null and not taken.is_processing(), "closing stops the marks")
	TestFeel.restore()
	_test_outfit(ui, map)
	session.queue_free()
	await _settle(tree)


## The same player seen through the bag's rows and the scroll's equipment references.
func _test_outfit(ui: SharedGameplayUI, map: WorldMapController) -> void:
	var sword: StringName = map.give_new_item_to_player(SWORD)
	var hat: StringName = map.give_new_item_to_player(HAT)
	var panel: PlayerInventoryPanel = ui.inventory_panel
	var figure: BagFigure = panel.cloth.figure
	ui.open_inventory()
	var original: PackedByteArray = figure.figure_art.texture.get_image().get_data()
	panel.select_item(sword)
	_check(figure.figure_art.texture.get_image().get_data() == original, "reading the sword leaves it in the bag")
	_press(panel, "Equip")
	var armed: PackedByteArray = figure.figure_art.texture.get_image().get_data()
	_check(armed != original and figure.worn_in(BagFigure.PRIMARY) != null, "wielding changes the picture immediately")
	panel.select_item(hat)
	_press(panel, "Equip")
	var crowned: PackedByteArray = figure.figure_art.texture.get_image().get_data()
	_check(crowned != armed and figure.worn_in(&"head") != null, "wearing the crown changes the armed picture")
	ui.open_character()
	_check(ui.character_sheet.portrait.figure_art.texture.get_image().get_data() == crowned, "the scroll shows the same sword and crown")
	ui.open_inventory()
	panel.select_item(hat)
	_press(panel, "Equip")
	_check(figure.figure_art.texture.get_image().get_data() == armed, "taking off the crown leaves the sword")
	panel.select_item(sword)
	_press(panel, "Equip")
	_check(figure.figure_art.texture.get_image().get_data() == original, "putting the sword away restores the starting picture")
	ui.open_character()
	_check(ui.character_sheet.portrait.figure_art.texture.get_image().get_data() == original, "the scroll keeps no stale equipment")


func _press(panel: PlayerInventoryPanel, chip: String, index: int = 0) -> void:
	var buttons: Array[Node] = panel.action_rows.find_children(chip, "Button", true, false)
	if buttons.size() <= index:
		_check(false, "missing %s on %s" % [chip, panel.selected_item()])
		return
	var button := buttons[index] as Button
	FocusNav.give(button)
	button.pressed.emit()


func _delta(panel: PlayerInventoryPanel) -> int:
	var mark: ActionFeedback = ActionFeedback.of(panel.inspect_well)
	return 0 if mark == null else mark.amount


## A sword in the bag and a 军刀 in hand, a hat on and one in the bag, a cake.
func _rows() -> Array[PlayerInventoryRowProjection]:
	var slot := PlayerInventoryRowProjection.EquipmentSlot
	return [
		PlayerInventoryRowProjection.new(&"t:sword", SWORD, "长剑", "一把长剑。", 1, &"weapon", slot.NONE, &"sword", 25, 0, true, false, &"", null, false, false, -2),
		PlayerInventoryRowProjection.new(&"t:blade", SWORD, "军刀", "一把军刀。", 1, &"weapon", slot.PRIMARY, &"blade", 14, 0, false, true, &"", null, false, false, -1),
		PlayerInventoryRowProjection.new(&"t:hat", HAT, "玉带冠", "一顶帽冠。", 1, &"armor", slot.WORN, &"", 0, 0, false, false, &"head", ArmorNumericModifiers.new(2), false, true),
		PlayerInventoryRowProjection.new(&"t:cap", HAT, "旧帽", "一顶旧帽。", 1, &"armor", slot.NONE, &"", 0, 0, false, false, &"head", ArmorNumericModifiers.new(5, 0, 0, 0, -1), true, false),
		PlayerInventoryRowProjection.new(&"t:cake", CAKE, "烧饼", "一块烧饼。", 3, &"food"),
	]


func _test_marks() -> void:
	_check(BagCloth.one_square("头") and BagCloth.one_square("着") and BagCloth.one_square("착"), "one character of a script written in squares is a mark")
	_check(not BagCloth.one_square("Head") and not BagCloth.one_square("H") and not BagCloth.one_square("") and not BagCloth.one_square("头部"), "a word, a Latin letter, nothing: no mark")
	var marks: Dictionary[String, bool] = {}
	for key: StringName in BagFigure.LEFT + BagFigure.RIGHT:
		var mark: String = BagFigure.mark_of(key)
		_check(BagCloth.one_square(mark), "%s has its mark in the source language: %s" % [key, mark])
		marks[mark] = true
	_check(marks.size() == 14 and BagFigure.mark_of(&"none").is_empty(), "fourteen places, a mark each")


func _test_labels() -> void:
	var rows: Array[PlayerInventoryRowProjection] = _rows()
	_check(PlayerInventoryPanel.carried_label(rows[1]) == "军刀" and PlayerInventoryPanel.row_label(rows[1]) == "军刀 · 主手", "the 背包's row names the thing; a list without seals says how it is on")
	_check(PlayerInventoryPanel.carried_label(rows[4]) == "烧饼 ×3" and PlayerInventoryPanel.row_label(rows[4]) == "烧饼 ×3", "a stack with its amount")
	_check(BagFigure.place_of(rows[0]) == BagFigure.PRIMARY and BagFigure.place_of(rows[3]) == &"head" and BagFigure.place_of(rows[4]).is_empty() and BagFigure.place_of(null).is_empty(), "the place a thing is in or would be put")


func _test_owner_layout(panel: PlayerInventoryPanel) -> void:
	var cloth: BagCloth = panel.cloth
	var rail: Rect2 = cloth.rail.get_rect()
	var list: Rect2 = cloth.list_scroll.get_rect()
	var tag: Rect2 = cloth.tag.get_rect()
	var figure: Rect2 = cloth.figure.get_rect()
	_check(cloth.figure.visible and rail.end.x <= list.position.x and list.end.x < tag.position.x and tag.end.x < figure.position.x and figure.end.x <= cloth.size.x, "the rail, the list, the tag, the body from left to right: %s %s %s %s" % [rail, list, tag, figure])
	var purse: Rect2 = cloth.purse.get_rect()
	_check(purse.position.y >= list.end.y and is_equal_approx(purse.position.x, rail.position.x) and is_equal_approx(purse.end.x, list.end.x), "the 钱袋 under the rail and the list: %s" % purse)
	_check(not cloth.rail_short and panel.section_buttons[0].text == "全部\n5" and rail.end.y <= purse.position.y, "the rail's patches at two lines, whole above the 钱袋: %s" % panel.section_buttons[0].text)
	_check(not cloth.tag.head.visible and cloth.tag.model_mount.get_parent() == cloth.tag.body and cloth.tag.names.get_parent() == cloth.tag.body, "the thing over its name on a high page")
	_check(tag.size.x <= BagCloth.TAG_MOST + 0.5 and tag.size.x >= BagCloth.TAG_LEAST, "the tag within its widths: %s" % tag.size.x)
	_check(panel.burden_label.is_visible_in_tree() and panel.burden_label.text == "负重 56%" and cloth.figure.is_ancestor_of(panel.burden_label), "the 负重 at the body's foot")
	_check(not cloth.burden_note.visible, "the 负重 once: at the body's foot")
	for place: BagFigure.Place in cloth.figure.places.values():
		_check(Rect2(Vector2.ZERO, cloth.figure.size).encloses(place.get_rect()) and place.size.x >= BagFigure.CELL_LEAST and is_equal_approx(place.size.x, place.size.y), "%s inside the body's patch, square" % place.name)


func _test_rows(panel: PlayerInventoryPanel) -> void:
	_check(panel.row_container.get_child_count() == 5 and panel.listed_rows()[0].item_instance_id == &"t:blade" and panel.listed_rows()[1].item_instance_id == &"t:hat", "what is on first: in hand, then worn")
	var held: Button = panel.row_buttons[&"t:blade"]
	var worn: Button = panel.row_buttons[&"t:hat"]
	var off: Button = panel.row_buttons[&"t:sword"]
	_check(held.text == "军刀" and held.tooltip_text == "主手" and worn.tooltip_text == "已穿戴" and off.tooltip_text.is_empty(), "a row on says how in its hint, not in its name: %s | %s" % [held.text, held.tooltip_text])
	_check(held.get_theme_stylebox(&"normal").content_margin_right == PlayerInventoryPanel.SEAL_ROOM and off.get_theme_stylebox(&"normal").content_margin_right < PlayerInventoryPanel.SEAL_ROOM, "the name of what is on stops short of its seal")
	_check(held.draw.get_connections().size() == 1 and off.draw.get_connections().is_empty(), "a seal only on what is on")
	for row: Node in panel.row_container.get_children():
		var button := row as Button
		_check(button.theme_type_variation == &"BagRowButton" and button.pressed.get_connections().size() == 1, "%s: a row on the cloth, pressed once" % button.name)


func _test_tag(panel: PlayerInventoryPanel) -> void:
	var tag: BagTag = panel.inspect_well
	panel.select_item(&"t:sword")
	_check(tag.visible and tag.title.text == "长剑" and tag.kind.text == "武器 · 剑", "the tag's name and kind: %s | %s" % [tag.title.text, tag.kind.text])
	_check(tag.tiles.said() == (["伤害 25 ▲11", "轻功 -2 ▼1"] as Array[String]), "a weapon's tiles against the one in hand: %s" % [tag.tiles.said()])
	_check(panel.compare_label.visible and panel.compare_label.get_theme_color(&"font_color") == UiPalette.INK_BETTER, "the comparison in ink that reads on paper")
	_check(panel.inspection_display() == "长剑\n武器 · 剑\n伤害 25 ▲11\n轻功 -2 ▼1\n" + panel.compare_label.text + "\n一把长剑。", "the tag read as lines, from its top: " + panel.inspection_display())
	panel.select_item(&"t:blade")
	_check(tag.kind.text == "武器 · 刀 · 主手" and tag.tiles.said() == (["伤害 14", "轻功 -1"] as Array[String]) and not panel.compare_label.visible, "the one in hand: its numbers alone: %s | %s" % [tag.kind.text, tag.tiles.said()])
	panel.select_item(&"t:cap")
	_check(tag.kind.text == "防具 · 头部" and tag.tiles.said() == (["防护 +5 ▲3", "轻功 -1 ▼1"] as Array[String]), "armour against the one worn in its place: %s" % [tag.tiles.said()])
	panel.select_item(&"t:hat")
	_check(tag.kind.text == "防具 · 头部 · 已穿戴" and tag.tiles.said() == (["防护 +2"] as Array[String]), "what is worn: %s | %s" % [tag.kind.text, tag.tiles.said()])
	panel.select_item(&"t:cake")
	_check(tag.kind.text == "食物 · ×3" and not tag.tiles.visible and tag.tiles.get_minimum_size().y == 0.0, "no numbers: no tiles: " + tag.kind.text)
	_check(panel.action_rows.find_child("Drop", true, false) is Button and tag.is_ancestor_of(panel.action_rows) and tag.scroll.follow_focus, "what can be done with it on the tag; the keys bring it in sight")
	# The name twice the body's size while it stands on one line.
	tag._arrange()
	_check(tag.title.get_theme_font_size(&"font_size") == GameTheme.BODY_SIZE * 2, "a short name large: %d" % tag.title.get_theme_font_size(&"font_size"))
	tag.retitle("一个长得一行写不下、只好写小一点的名字啊啊啊啊啊啊啊啊", UiPalette.INK)
	tag._arrange()
	_check(tag.title.get_theme_font_size(&"font_size") == GameTheme.BODY_SIZE, "a long one at the body's size")
	panel.select_item(&"t:sword")


func _test_places(tree: SceneTree, panel: PlayerInventoryPanel) -> void:
	var figure: BagFigure = panel.cloth.figure
	_check(figure.places.size() == 14 and figure.worn_in(BagFigure.PRIMARY).item_instance_id == &"t:blade" and figure.worn_in(&"head").item_instance_id == &"t:hat" and figure.worn_in(&"waist") == null, "what is on, by place")
	var head: BagFigure.Place = figure.places[&"head"]
	var hand: BagFigure.Place = figure.places[BagFigure.PRIMARY]
	_check(head.tooltip_text == "玉带冠 · 头部" and figure.places[&"waist"].tooltip_text == "腰部" and hand.tooltip_text == "军刀 · 主手", "a place's hint: the thing and the place, or the place: " + head.tooltip_text)
	# The ring follows the thing read (a row picked, not only a rebuilt page).
	panel.select_item(&"t:sword")
	_check(not head.read and not hand.read, "a thing not on: no place ringed")
	panel.select_item(&"t:hat")
	_check(head.read and not hand.read, "the thing read is on: its place ringed")
	panel.select_item(&"t:blade")
	_check(hand.read and not head.read, "another read: the ring moves")
	# A place read keeps the keys.
	panel.select_item(&"t:cake")
	head.grab_focus()
	await tree.process_frame
	_check(panel.selected_item() == &"t:hat" and head.has_focus() and panel.row_buttons[&"t:hat"].button_pressed and panel.inspect_well.title.text == "玉带冠", "the keys on a place: the thing in it is read, the keys stay")
	_check(figure.heading.text == "在身 · 头部", "the heading names the place the keys are on: " + figure.heading.text)
	figure.places[&"waist"].grab_focus()
	await tree.process_frame
	_check(panel.selected_item() == &"t:hat" and figure.heading.text == "在身 · 腰部", "an empty place reads nothing")
	# From a section that does not list it: 全部 shows it.
	panel.show_section(InventorySections.Section.SUPPLIES)
	_check(panel.current_section() == InventorySections.Section.SUPPLIES and not panel.row_buttons.has(&"t:blade"), "补给 lists no weapon")
	hand.pressed.emit()
	await tree.process_frame
	_check(panel.current_section() == InventorySections.Section.ALL and panel.selected_item() == &"t:blade" and panel.row_buttons[&"t:blade"].button_pressed, "a place read from another section: 全部, the thing read")
	tree.root.gui_release_focus()
	await tree.process_frame
	_check(figure.heading.text == "在身", "the keys gone: the heading alone")


## Keys and pad: the rail, the list, the tag's actions, the body, from left to right; up and
## down stay in the column they are in.
func _test_keys(tree: SceneTree, panel: PlayerInventoryPanel) -> void:
	panel.show_section(InventorySections.Section.GEAR)
	panel.select_item(&"t:sword")
	await _settle(tree)
	var row: Button = panel.row_buttons[&"t:sword"]
	_check(row.find_valid_focus_neighbor(SIDE_LEFT) == panel.section_buttons[InventorySections.Section.GEAR], "left from a row: the section it is listed under")
	var chips: Array[Node] = panel.action_rows.find_children("*", "Button", true, false)
	_check(chips.size() == 2 and row.find_valid_focus_neighbor(SIDE_RIGHT) == chips[0], "right from the row read: its first action")
	# DECISIONS「手柄焦点区」: the actions on a line go one to the next; the first's left is the row read.
	_check(chips[0].find_valid_focus_neighbor(SIDE_LEFT) == row and chips[0].find_valid_focus_neighbor(SIDE_RIGHT) == chips[1] and chips[1].find_valid_focus_neighbor(SIDE_LEFT) == chips[0], "along the actions' line; left from the first: the row read")
	for chip: Button in chips:
		for side: Side in [SIDE_TOP, SIDE_BOTTOM]:
			_check(chip.find_valid_focus_neighbor(side) == chip, "%s: one line of actions, up and down stay" % chip.name)
	var figure: BagFigure = panel.cloth.figure
	var head: BagFigure.Place = figure.places[&"head"]
	var feet: BagFigure.Place = figure.places[&"feet"]
	_check((chips[1] as Button).find_valid_focus_neighbor(SIDE_RIGHT) == head, "right from the last action: the body, at its top (the sword is not on)")
	_check(head.find_valid_focus_neighbor(SIDE_TOP) == head and head.find_valid_focus_neighbor(SIDE_BOTTOM) == figure.places[&"neck"] and head.find_valid_focus_neighbor(SIDE_RIGHT) == figure.places[BagFigure.PRIMARY], "the body's places: down the column, across to the other")
	_check(feet.find_valid_focus_neighbor(SIDE_BOTTOM) == feet and feet.find_valid_focus_neighbor(SIDE_RIGHT) == feet and feet.find_valid_focus_neighbor(SIDE_LEFT) == figure.places[&"boots"], "and no further than the body's edge")
	_check(head.find_valid_focus_neighbor(SIDE_LEFT) == chips[0] and figure.places[&"boots"].find_valid_focus_neighbor(SIDE_LEFT) == chips[0], "left from the body: the tag's first action")
	var gear: Button = panel.section_buttons[InventorySections.Section.GEAR]
	_check(panel.section_buttons[0].find_valid_focus_neighbor(SIDE_RIGHT) == row and gear.find_valid_focus_neighbor(SIDE_RIGHT) == row, "right from the rail: the row read")
	_check(panel.purse_button.find_valid_focus_neighbor(SIDE_LEFT) == gear, "left from the 钱袋: the section shown")
	panel.show_section(InventorySections.Section.ALL)
	panel.select_item(&"t:sword")


func _test_one_row_down(panel: PlayerInventoryPanel) -> void:
	panel.select_item(PlayerInventoryPanel.PURSE)
	_check(panel.purse_button.button_pressed and panel.inspect_well.title.text == "钱袋" and panel.inspect_well.kind.text == "钱币", "the 钱袋 read on the tag")
	panel.cloth.figure.place_read.emit(&"head")
	_check(not panel.purse_button.button_pressed and panel.row_buttons[&"t:hat"].button_pressed, "a place read after the 钱袋: the 钱袋 comes up")
	panel.select_item(PlayerInventoryPanel.PURSE)
	panel.show_section(InventorySections.Section.GEAR)
	_check(panel.purse_button.button_pressed and _down(panel) == 1, "another section while the 钱袋 is read: it stays the one down")
	panel.show_section(InventorySections.Section.ALL)
	panel.select_item(&"t:sword")
	_check(not panel.purse_button.button_pressed and _down(panel) == 1, "one row down at a time")


func _down(panel: PlayerInventoryPanel) -> int:
	var down: int = 1 if panel.purse_button.button_pressed else 0
	for button: Button in panel.row_buttons.values():
		if button.button_pressed:
			down += 1
	return down


## What moves (TestFeel.use(): the suites keep the menu still): the opening brings every row,
## however many; a thing flies and lands, and closing the page leaves nothing in the air; the
## tag swings when another thing is hung on it and when the page opens again, and settles
## whatever the frame's length.
func _test_moving(panel: PlayerInventoryPanel) -> void:
	var cloth: BagCloth = panel.cloth
	var picture := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var place: BagFigure.Place = cloth.figure.places[&"head"]
	cloth.fly(picture, Vector2(10, 10), Vector2(200, 100), place)
	_check(not cloth._over.flying() and not cloth.is_processing(), "the menu kept still: nothing flies")
	TestFeel.use()
	var many: Array[PlayerInventoryRowProjection] = _rows()
	for index: int in 80:
		many.append(PlayerInventoryRowProjection.new(StringName("t:more%d" % index), CAKE, "烧饼", "一块烧饼。", 1, &"food"))
	panel.close_inventory()
	panel.show_inventory(many)
	cloth._process(0.01)
	var last: Control = cloth.rows.get_child(cloth.rows.get_child_count() - 1)
	_check(cloth.is_processing() and cloth.rows.get_child_count() == 85 and is_zero_approx(last.modulate.a) and is_zero_approx(cloth.tag.modulate.a), "the page opens: nothing on the cloth yet")
	_check(cloth.tag.is_processing(), "opened again: the tag swings")
	for step: int in 40:
		cloth._process(0.05)
	_check(not cloth.is_processing() and cloth.rows.get_children().all(func(row: Node) -> bool: return is_equal_approx((row as Control).modulate.a, 1.0)) and is_equal_approx(cloth.tag.modulate.a, 1.0), "open: every row is there, the last of eighty-five too")
	panel.show_section(InventorySections.Section.SUPPLIES)
	cloth._arrange()
	_check(cloth.rows.get_child_count() == 81 and cloth.rows.get_children().all(func(row: Node) -> bool: return is_equal_approx((row as Control).modulate.a, 1.0)), "rows listed after the opening are there at once")
	# A thing flies to its place and lands.
	cloth.fly(picture, Vector2(10, 10), Vector2(200, 100), place)
	_check(cloth._over.flying() and cloth.is_processing(), "a thing put on flies")
	cloth._process(BagCloth.FLIGHT * 0.5)
	_check(cloth._over.flying() and not place.is_processing(), "half way: still in the air")
	cloth._process(BagCloth.FLIGHT)
	_check(not cloth._over.flying() and place.is_processing() and not cloth.is_processing(), "it lands: its place flashes, the page is still again")
	cloth.fly(null, Vector2.ZERO, Vector2.ONE, null)
	_check(not cloth._over.flying(), "no picture: nothing flies")
	cloth.fly(picture, Vector2(10, 10), Vector2(200, 100), place)
	panel.close_inventory()
	_check(not cloth._over.flying() and not cloth.is_processing(), "the page closed mid-flight: nothing left in the air")
	panel.show_inventory(many)
	_check(not cloth._over.flying(), "nor on the next opening")
	# The tag: another thing hung swings it; a long frame does not throw it round.
	var tag: BagTag = cloth.tag
	for step: int in 400:
		tag._process(0.05)
	_check(not tag.is_processing() and is_zero_approx(tag.rotation), "the tag settles")
	panel.select_item(&"t:sword")
	panel.select_item(&"t:hat")
	tag._process(0.03)
	var swing_speed: float = tag._swing_speed
	panel.select_item(&"t:cap")
	_check(tag.is_processing() and is_equal_approx(tag._swing_speed, swing_speed) and panel.selected_item() == &"t:cap", "the next row reads at once without kicking a swinging tag again")
	var widest: float = 0.0
	for step: int in 400:
		tag._process(0.25)
		widest = maxf(widest, absf(tag.rotation))
	_check(not tag.is_processing() and is_zero_approx(tag.rotation) and widest < 0.1, "frames a quarter of a second long: it still settles, never thrown round (%.3f)" % widest)
	panel.select_item(PlayerInventoryPanel.PURSE)
	_check(tag.is_processing(), "the 钱袋 read: the tag swings too")
	tag._process(0.03)
	_check(not is_zero_approx(tag.rotation), "the tag is still swinging")
	panel.close_inventory()
	_check(not tag.is_processing() and is_zero_approx(tag.rotation), "leaving mid-swing leaves the next page straight")
	TestFeel.restore()
	panel.show_inventory(_rows())
	cloth._arrange()
	panel.select_item(&"t:sword")
	_check(not cloth.is_processing() and cloth.rows.get_children().all(func(row: Node) -> bool: return is_equal_approx((row as Control).modulate.a, 1.0)), "the menu still again: the page is there at once")


func _test_window_layout(panel: PlayerInventoryPanel) -> void:
	var cloth: BagCloth = panel.cloth
	_check(not cloth.figure.visible, "a 1280×720 window: no room for the body beside the tag")
	var note: Rect2 = cloth.burden_note.get_rect()
	_check(cloth.burden_note.visible and cloth.burden_note.text == "负重 56%" and note.position.x >= cloth.purse.get_rect().end.x and note.end.x <= cloth.list_scroll.get_rect().end.x + 0.5 and absf(note.get_center().y - cloth.purse.get_rect().get_center().y) <= 1.0, "the 负重 at the end of the 钱袋's row instead: %s" % note)
	_check(cloth.rail_short and panel.section_buttons[0].text == "全部 5", "the rail's patches on one line: " + panel.section_buttons[0].text)
	var rail: Rect2 = cloth.rail.get_rect()
	var purse: Rect2 = cloth.purse.get_rect()
	_check(rail.end.y <= purse.position.y, "the rail whole above the 钱袋: %s over %s" % [rail, purse])
	var tag: BagTag = cloth.tag
	_check(tag.head.visible and tag.model_mount.get_parent() == tag.head and tag.names.get_parent() == tag.head, "the thing beside its name on a low page")
	_check(tag.model_view.custom_minimum_size.x <= BagTag.ACROSS_MODEL.y, "and smaller: %s" % tag.model_view.custom_minimum_size)
	var drop := panel.action_rows.find_child("Drop", true, false) as Button
	_check(drop != null and tag.scroll.get_global_rect().grow(1.0).encloses(drop.get_global_rect()), "what can be done with it in sight without scrolling: %s in %s" % [drop.get_global_rect() if drop != null else Rect2(), tag.scroll.get_global_rect()])
	_check(cloth.tag.get_rect().end.x <= cloth.size.x and cloth.list_scroll.get_rect().end.x < cloth.tag.get_rect().position.x, "the tag beside the list, on the cloth")


func _settle(tree: SceneTree) -> void:
	for i: int in 4:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
